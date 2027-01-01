-- Collecte liée à un programme annuel, et sass avec un montant total par catégorie.
alter table public.campaigns
  add column program_id uuid references public.programs (id) on delete set null,
  add column by_category boolean not null default false;
grant insert (program_id) on public.campaigns to authenticated;
alter table public.campaigns drop constraint campaigns_amount_check_kind;
alter table public.campaigns
  add constraint campaigns_amount_check_kind
    check ((kind = 'sass' and not by_category) = (amount is not null)),
  add constraint campaigns_by_category_sass check (not by_category or kind = 'sass');

-- La part de chacun est figée à la création : un nouveau membre ne change pas celle des autres.
create table public.campaign_dues (
  campaign_id uuid not null references public.campaigns (id) on delete cascade,
  member_id uuid not null references public.profiles (id) on delete cascade,
  amount int not null check (amount > 0),
  primary key (campaign_id, member_id)
);
alter table public.campaign_dues enable row level security;
revoke all on public.campaign_dues from anon, authenticated;
grant select on public.campaign_dues to authenticated;
create policy dues_read on public.campaign_dues for select to authenticated
  using (member_id = auth.uid() or public.can_audit());

drop policy campaigns_read on public.campaigns;
create policy campaigns_read on public.campaigns for select to authenticated
  using (public.can_audit()
    or (not by_category and public.in_campaign(commission_id, cell_id, duty, gender, category_id))
    or exists (select 1 from public.campaign_dues d
               where d.campaign_id = id and d.member_id = auth.uid()));

-- Seules les personnes qui ont une part peuvent payer ce sass.
create function public.check_due() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if exists (select 1 from campaigns c where c.id = new.campaign_id and c.by_category)
     and not exists (select 1 from campaign_dues d
                     where d.campaign_id = new.campaign_id and d.member_id = new.member_id) then
    raise exception 'not_allowed';
  end if;
  return new;
end $$;
create trigger payments_due before insert on public.payments
  for each row execute function public.check_due();

create or replace function public.notify_campaign() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.by_category then return new; end if; -- prévenus une fois les parts calculées
  insert into notifications (member_id, kind, data)
  select a, 'campaign', jsonb_build_object('title_fr', new.title)
  from campaign_people(new.commission_id, new.cell_id, new.duty, new.gender, new.category_id) a
  where a is distinct from auth.uid();
  return new;
end $$;

-- p_shares : {"id de catégorie": montant total}
create function public.create_category_sass(p_title text, p_details text, p_purpose text,
    p_beneficiary text, p_due date, p_program uuid, p_sex text, p_shares jsonb) returns void
language plpgsql security definer set search_path = public as $$
declare new_id uuid; share record; people uuid[];
begin
  if not can_treasure() then raise exception 'not_allowed'; end if;
  insert into campaigns (title, details, kind, purpose, beneficiary, due, program_id, gender, by_category)
  values (p_title, p_details, 'sass', p_purpose, p_beneficiary, p_due, p_program, p_sex, true)
  returning id into new_id;
  for share in select key::uuid as category, value::int as total from jsonb_each_text(p_shares) loop
    select array_agg(m.member_id) into people
    from category_members m join profiles p on p.id = m.member_id
    where m.category_id = share.category and p.status = 'accepted'
      and (p_sex is null or p.gender = p_sex);
    if people is null or share.total < 1 then raise exception 'empty_category'; end if;
    -- Arrondi au franc supérieur. Un membre de deux catégories paie les deux parts.
    insert into campaign_dues (campaign_id, member_id, amount)
    select new_id, m, ceil(share.total::numeric / cardinality(people)) from unnest(people) m
    on conflict (campaign_id, member_id)
      do update set amount = campaign_dues.amount + excluded.amount;
  end loop;
  if not exists (select 1 from campaign_dues where campaign_id = new_id) then
    raise exception 'empty_category';
  end if;
  update campaigns set goal = (select sum((value)::int) from jsonb_each_text(p_shares))
  where id = new_id;
  insert into notifications (member_id, kind, data)
  select member_id, 'campaign', jsonb_build_object('title_fr', p_title)
  from campaign_dues where campaign_id = new_id and member_id is distinct from auth.uid();
end $$;

drop function public.campaign_summary();
create function public.campaign_summary()
returns table (id uuid, title text, details text, kind text, purpose text, goal int, amount int,
               due date, beneficiary text, closed boolean, collected bigint, spent bigint,
               my_paid bigint, my_pending bigint, payers bigint, expected bigint, program_id uuid)
language sql stable security definer set search_path = public as $$
  select c.id, c.title, c.details, c.kind, c.purpose, c.goal,
    coalesce((select d.amount from campaign_dues d
              where d.campaign_id = c.id and d.member_id = auth.uid()), c.amount),
    c.due, c.beneficiary, c.closed,
    coalesce((select sum(p.amount) from payments p
              where p.campaign_id = c.id and p.status = 'confirmed'), 0),
    coalesce((select sum(e.amount) from expenses e
              where e.campaign_id = c.id and not e.cancelled), 0),
    coalesce((select sum(p.amount) from payments p
              where p.campaign_id = c.id and p.status = 'confirmed' and p.member_id = auth.uid()), 0),
    coalesce((select sum(p.amount) from payments p
              where p.campaign_id = c.id and p.status = 'pending' and p.member_id = auth.uid()), 0),
    (select count(distinct p.member_id) from payments p
     where p.campaign_id = c.id and p.status = 'confirmed'),
    case when c.by_category
      then (select count(*) from campaign_dues d where d.campaign_id = c.id)
      else (select count(*) from campaign_people(c.commission_id, c.cell_id, c.duty, c.gender, c.category_id))
    end,
    c.program_id
  from campaigns c
  where public.can_audit()
     or (not c.by_category
         and public.in_campaign(c.commission_id, c.cell_id, c.duty, c.gender, c.category_id))
     or exists (select 1 from campaign_dues d where d.campaign_id = c.id and d.member_id = auth.uid())
  order by c.closed, c.created_at desc
$$;

revoke execute on function public.check_due(), public.campaign_summary(),
  public.create_category_sass(text, text, text, text, date, uuid, text, jsonb) from public, anon;
grant execute on function public.campaign_summary(),
  public.create_category_sass(text, text, text, text, date, uuid, text, jsonb) to authenticated;
