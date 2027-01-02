-- Le montant d'une catégorie est ce que paie CHAQUE membre ; l'objectif se calcule.
-- Un adiya peut solliciter des diayanté, avec ou sans montant.
alter table public.campaigns drop constraint campaigns_by_category_sass;
alter table public.campaign_dues alter column amount drop not null;

create table public.campaign_groups (
  campaign_id uuid not null references public.campaigns (id) on delete cascade,
  category_id uuid not null references public.categories (id) on delete cascade,
  amount int not null, goal bigint not null,
  primary key (campaign_id, category_id)
);
alter table public.campaign_groups enable row level security;
revoke all on public.campaign_groups from anon, authenticated;
grant select on public.campaign_groups to authenticated;
create policy groups_read on public.campaign_groups for select to authenticated
  using (exists (select 1 from public.campaigns c where c.id = campaign_id));

create or replace function public.create_category_sass(p_title text, p_details text, p_purpose text,
    p_beneficiary text, p_due date, p_program uuid, p_sex text, p_shares jsonb) returns uuid
language plpgsql security definer set search_path = public as $$
declare new_id uuid; share record; people uuid[]; total bigint;
begin
  if not can_treasure() then raise exception 'not_allowed'; end if;
  insert into campaigns (title, details, kind, purpose, beneficiary, due, program_id, gender, by_category)
  values (p_title, p_details, 'sass', p_purpose, p_beneficiary, p_due, p_program, p_sex, true)
  returning id into new_id;
  for share in select key::uuid as category, value::int as each from jsonb_each_text(p_shares) loop
    select array_agg(m.member_id) into people
    from category_members m join profiles p on p.id = m.member_id
    where m.category_id = share.category and p.status = 'accepted'
      and (p_sex is null or p.gender = p_sex);
    if people is null or share.each < 1 then raise exception 'empty_category'; end if;
    insert into campaign_groups values
      (new_id, share.category, share.each, share.each::bigint * cardinality(people));
    -- Un membre de deux catégories paie les deux montants.
    insert into campaign_dues (campaign_id, member_id, amount)
    select new_id, m, share.each from unnest(people) m
    on conflict (campaign_id, member_id)
      do update set amount = campaign_dues.amount + excluded.amount;
  end loop;
  select sum(goal) into total from campaign_groups where campaign_id = new_id;
  if total is null then raise exception 'empty_category'; end if;
  update campaigns set goal = total where id = new_id;
  insert into notifications (member_id, kind, data)
  select d.member_id, 'campaign', jsonb_build_object('title_fr', p_title
    || '. Ta part : ' || d.amount || ' F. '
    || (select string_agg(c.name || ' : objectif ' || g.goal || ' F', ', ')
        from campaign_groups g join categories c on c.id = g.category_id
        join category_members m on m.category_id = g.category_id and m.member_id = d.member_id
        where g.campaign_id = new_id)
    || '. Objectif total : ' || total || ' F')
  from campaign_dues d where d.campaign_id = new_id;
  return new_id;
end $$;

-- p_people : {"id de membre": montant, ou 0 pour ne rien préciser}
create function public.create_solicitation(p_title text, p_details text, p_due date,
    p_program uuid, p_goal int, p_people jsonb) returns uuid
language plpgsql security definer set search_path = public as $$
declare new_id uuid;
begin
  if not can_treasure() then raise exception 'not_allowed'; end if;
  if p_people = '{}'::jsonb then raise exception 'nobody'; end if;
  insert into campaigns (title, details, kind, purpose, due, program_id, goal, by_category)
  values (p_title, p_details, 'adiya', 'event', p_due, p_program,
    coalesce(p_goal, nullif((select sum(value::int) from jsonb_each_text(p_people)), 0)), true)
  returning id into new_id;
  insert into campaign_dues (campaign_id, member_id, amount)
  select new_id, key::uuid, nullif(value::int, 0) from jsonb_each_text(p_people);
  insert into notifications (member_id, kind, data)
  select member_id, 'campaign', jsonb_build_object('title_fr', p_title
    || '. Tu es sollicité comme diayanté' || coalesce(' : ' || amount || ' F', ''))
  from campaign_dues where campaign_id = new_id;
  return new_id;
end $$;

create or replace function public.notify_campaign() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.by_category then return new; end if; -- prévenus une fois les parts calculées
  insert into notifications (member_id, kind, data)
  select a, 'campaign', jsonb_build_object('title_fr', new.title
    || coalesce('. Ta part : ' || new.amount || ' F. Objectif total : '
         || coalesce(new.goal, new.amount * count(*) over ()) || ' F',
       coalesce('. Objectif total : ' || new.goal || ' F', '')))
  from campaign_people(new.commission_id, new.cell_id, new.duty, new.gender, new.category_id) a;
  return new;
end $$;

-- Les collectes ouvertes qui concernent le membre connecté.
create function public.my_obligations()
returns table (id uuid, title text, due int, paid bigint, pending bigint,
               goal bigint, collected bigint, groups text)
language sql stable security definer set search_path = public as $$
  select s.id, s.title, s.amount, s.my_paid, s.my_pending,
    coalesce(s.goal, s.amount::bigint * s.expected), s.collected,
    (select string_agg(c.name || ' : ' || g.goal || ' F', ', ')
     from campaign_groups g join categories c on c.id = g.category_id
     join category_members m on m.category_id = g.category_id and m.member_id = auth.uid()
     where g.campaign_id = s.id)
  from campaign_summary() s join campaigns k on k.id = s.id
  where not s.closed and is_accepted()
    and case when k.by_category
      then exists (select 1 from campaign_dues d where d.campaign_id = k.id and d.member_id = auth.uid())
      else in_campaign(k.commission_id, k.cell_id, k.duty, k.gender, k.category_id) end
$$;

revoke execute on function public.my_obligations(),
  public.create_solicitation(text, text, date, uuid, int, jsonb) from public, anon;
grant execute on function public.my_obligations(),
  public.create_solicitation(text, text, date, uuid, int, jsonb) to authenticated;
