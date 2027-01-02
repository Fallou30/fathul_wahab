-- Collecteurs de sass : un par catégorie, qui ne voit et ne confirme que les siens.
create table public.campaign_collectors (
  campaign_id uuid not null references public.campaigns (id) on delete cascade,
  category_id uuid not null references public.categories (id) on delete cascade,
  member_id uuid not null references public.profiles (id) on delete cascade,
  phone text not null check (length(trim(phone)) >= 6),
  primary key (campaign_id, category_id)
);
alter table public.campaign_collectors enable row level security;
revoke all on public.campaign_collectors from anon, authenticated;
grant select, insert, update, delete on public.campaign_collectors to authenticated;
create policy campaign_collectors_all on public.campaign_collectors for all to authenticated
  using (public.can_treasure()) with check (public.can_treasure());

create function public.is_sass_collector(p_campaign uuid, p_member uuid, p_collector uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from campaign_collectors c
    join category_members m on m.category_id = c.category_id and m.member_id = p_member
    join campaign_dues d on d.campaign_id = c.campaign_id and d.member_id = p_member
    where c.campaign_id = p_campaign and c.member_id = p_collector)
$$;

-- Les collecteurs auxquels le membre connecté peut envoyer ce sass.
create function public.my_sass_collectors(p_campaign uuid)
returns table (member_id uuid, full_name text, phone text, gender text)
language sql stable security definer set search_path = public as $$
  select distinct c.member_id, p.full_name, c.phone, p.gender
  from campaign_collectors c join profiles p on p.id = c.member_id
  where c.campaign_id = p_campaign and is_accepted()
    and is_sass_collector(p_campaign, auth.uid(), c.member_id)
$$;

-- Les personnes dont le collecteur connecté est chargé.
create function public.my_sass_members()
returns table (campaign_id uuid, title text, member_id uuid, full_name text,
               due int, paid bigint, pending bigint)
language sql stable security definer set search_path = public as $$
  select k.id, k.title, p.id, p.full_name, d.amount,
    coalesce((select sum(amount) from payments y where y.campaign_id = k.id
              and y.member_id = p.id and y.status = 'confirmed'), 0),
    coalesce((select sum(amount) from payments y where y.campaign_id = k.id
              and y.member_id = p.id and y.status = 'pending'), 0)
  from campaigns k
  join campaign_dues d on d.campaign_id = k.id
  join profiles p on p.id = d.member_id
  where not k.closed and is_accepted() and is_sass_collector(k.id, p.id, auth.uid())
  order by k.title, p.full_name
$$;

create function public.notify_sass(p_campaign uuid, p_message text, p_unpaid boolean)
returns int language plpgsql security definer set search_path = public as $$
declare sent int;
begin
  if length(trim(p_message)) not between 2 and 300 then raise exception 'required'; end if;
  insert into notifications (member_id, kind, data)
  select member_id, 'sass_message', jsonb_build_object('title_fr', title || ' : ' || trim(p_message))
  from my_sass_members()
  where campaign_id = p_campaign and member_id <> auth.uid() and (not p_unpaid or paid < due);
  get diagnostics sent = row_count;
  return sent;
end $$;

create policy payments_read_collector on public.payments for select to authenticated
  using (collector_id = auth.uid() and public.is_accepted());

-- Le collecteur remet l'argent au trésorier, qui seul confirme.
create policy handovers_read_own on public.handovers for select to authenticated
  using (collector_id = auth.uid());
create policy handovers_add_sass on public.handovers for insert to authenticated
  with check (collector_id = auth.uid() and exists (select 1 from public.campaign_collectors c
    where c.campaign_id = handovers.campaign_id and c.member_id = auth.uid()));
-- La politique précédente doit pouvoir lire les affectations du collecteur.
create policy campaign_collectors_own on public.campaign_collectors for select to authenticated
  using (member_id = auth.uid());

create or replace function public.declare_payment(p_request uuid, p_campaign uuid, p_amount int,
    p_method text, p_reference text, p_collector uuid default null) returns void
language plpgsql security definer set search_path = public as $$
declare added payments; label jsonb;
begin
  if not is_accepted() or p_method not in ('wave', 'om') then raise exception 'not_allowed'; end if;
  if exists (select 1 from payments where request_id = p_request) then return; end if;
  perform check_payment(p_campaign, p_amount);
  if p_campaign is not null and not exists (select 1 from campaigns c where c.id = p_campaign
      and in_campaign(c.commission_id, c.cell_id, c.duty, c.gender, c.category_id)) then
    raise exception 'not_allowed';
  end if;
  if (p_campaign is null and not exists (select 1 from collectors where member_id = p_collector))
     or (p_campaign is not null and not is_sass_collector(p_campaign, auth.uid(), p_collector)) then
    p_collector := null;
  end if;
  insert into payments (request_id, campaign_id, member_id, amount, method, reference, unit,
                        recorded_by, collector_id)
  select p_request, p_campaign, auth.uid(), p_amount, p_method, coalesce(trim(p_reference), ''),
         weekly_amount, auth.uid(), p_collector
  from money_settings returning * into added;
  label := jsonb_build_object('title_fr',
    (select full_name from profiles where id = auth.uid()) || ' · ' || payment_label(added));
  if p_collector is not null and p_collector <> auth.uid() then
    insert into notifications (member_id, kind, data) values (p_collector, 'payment_declared', label);
  else
    perform notify_money(case when p_campaign is null then 'collector' else 'treasurer' end, label);
  end if;
end $$;

create or replace function public.decide_payment(p_payment uuid, p_ok boolean, p_note text default '') returns void
language plpgsql security definer set search_path = public as $$
declare found_row payments;
begin
  select * into found_row from payments where id = p_payment for update;
  if found_row.id is null
     or not (case when found_row.campaign_id is null then can_collect()
                  else can_treasure() or (found_row.collector_id = auth.uid()
                    and is_sass_collector(found_row.campaign_id, found_row.member_id, auth.uid())) end) then
    raise exception 'not_allowed';
  end if;
  if found_row.status <> 'pending' then return; end if;
  update payments set status = case when p_ok then 'confirmed' else 'rejected' end,
    decided_by = auth.uid(), note = coalesce(p_note, '') where id = p_payment;
  insert into journal (actor, action, target)
  values (auth.uid(), case when p_ok then 'confirm_payment' else 'reject_payment' end,
          found_row.member_id);
  if found_row.member_id <> auth.uid() then
    insert into notifications (member_id, kind, data)
    values (found_row.member_id,
            case when p_ok then 'payment_confirmed' else 'payment_rejected' end,
            jsonb_build_object('title_fr', payment_label(found_row)));
  end if;
end $$;

create or replace function public.record_payment(p_request uuid, p_member uuid, p_campaign uuid, p_amount int,
                                      p_method text, p_day date default current_date) returns void
language plpgsql security definer set search_path = public as $$
declare added payments;
begin
  if not (case when p_campaign is null then can_collect()
               else can_treasure() or is_sass_collector(p_campaign, p_member, auth.uid()) end) then
    raise exception 'not_allowed';
  end if;
  if exists (select 1 from payments where request_id = p_request) then return; end if;
  perform check_payment(p_campaign, p_amount);
  if p_day > current_date or p_day < current_date - 366
     or not exists (select 1 from profiles where id = p_member and status = 'accepted') then
    raise exception 'not_allowed';
  end if;
  insert into payments (request_id, campaign_id, member_id, amount, method, status, unit, paid_on,
                        recorded_by, decided_by)
  select p_request, p_campaign, p_member, p_amount, p_method, 'confirmed', weekly_amount, p_day,
         auth.uid(), auth.uid()
  from money_settings returning * into added;
  if is_sass_collector(p_campaign, p_member, auth.uid()) then
    update payments set collector_id = auth.uid() where id = added.id;
  end if;
  insert into journal (actor, action, target) values (auth.uid(), 'record_payment', p_member);
  if p_member <> auth.uid() then
    insert into notifications (member_id, kind, data)
    values (p_member, 'payment_confirmed', jsonb_build_object('title_fr', payment_label(added)));
  end if;
end $$;

revoke execute on function public.is_sass_collector(uuid, uuid, uuid), public.my_sass_collectors(uuid),
  public.my_sass_members(), public.notify_sass(uuid, text, boolean) from public, anon;
grant execute on function public.my_sass_collectors(uuid), public.my_sass_members(),
  public.notify_sass(uuid, text, boolean) to authenticated;
