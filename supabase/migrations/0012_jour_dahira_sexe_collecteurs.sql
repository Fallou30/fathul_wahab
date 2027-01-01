-- Jour du dahira réglable, présences partagées, sexe des membres, collecteurs, sass et adiya.
-- À exécuter après 0011, une seule fois.

-- ===== Jour du dahira (1 = lundi … 7 = dimanche, jeudi par défaut) =====
alter table public.money_settings
  add column dahira_weekday int not null default 4 check (dahira_weekday between 1 and 7);

create function public.dahira_weekday() returns int
language sql stable security definer set search_path = public as $$
  select dahira_weekday from money_settings
$$;

-- Le prochain jour du dahira à partir de d (d compris). Garde son ancien nom.
create or replace function public.next_thursday(d date) returns date
language sql stable security definer set search_path = public as $$
  select d + ((dahira_weekday() - extract(isodow from d)::int + 7) % 7)
$$;

alter table public.attendance drop constraint attendance_day_check;
alter table public.hosting drop constraint hosting_day_check;

create or replace function public.generate_planning(y int) returns int
language plpgsql security definer set search_path = public as $$
declare d date; h uuid; n int := 0;
begin
  if not can_plan() then raise exception 'not_allowed'; end if;
  delete from hosting where extract(year from day) = y and not published and not skipped;
  for d in select g::date from generate_series(make_date(y, 1, 1), make_date(y, 12, 31), '1 day') g
           where extract(isodow from g) = dahira_weekday() and g::date >= current_date
             and not exists (select 1 from hosting where day = g::date)
           order by 1
  loop
    select p.id into h from profiles p
      join host_preferences hp on hp.member_id = p.id and hp.available
    where p.status = 'accepted'
      and not (extract(month from d)::int = any (hp.blocked_months))
    order by (select max(day) from hosting where host_id = p.id) nulls first,
             (select count(*) from hosting where host_id = p.id), p.full_name, p.id
    limit 1;
    continue when h is null;
    insert into hosting (day, host_id) values (d, h);
    n := n + 1;
  end loop;
  return n;
end $$;

-- Le rappel « n'oubliez pas » part la veille du jour choisi.
update public.reminder_rules
set title_fr = 'Demain dahira : n''oubliez pas vos 100 francs.',
    title_ar = 'غدا الدائرة: لا تنسوا 100 فرنك.',
    title_wo = 'Suba la daayira : bul fàtte sa 100 F.'
where clip = 'thursday' and title_fr like 'Demain jeudi%';

create function public.move_reminder() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  update reminder_rules set weekday = (new.dahira_weekday + 5) % 7 + 1 where clip = 'thursday';
  return new;
end $$;
create trigger money_day_changed after update of dahira_weekday on public.money_settings
  for each row when (old.dahira_weekday <> new.dahira_weekday)
  execute function public.move_reminder();

-- ===== Présences : personnes désignées, empêchement, qui a noté =====
create table public.attendance_takers (
  member_id uuid primary key references public.profiles (id) on delete cascade
);
alter table public.attendance_takers enable row level security;
revoke all on public.attendance_takers from anon, authenticated;
grant select, insert, delete on public.attendance_takers to authenticated;
create policy takers_read on public.attendance_takers for select to authenticated
  using (public.is_accepted());
create policy takers_write on public.attendance_takers for all to authenticated
  using (public.has_permission('manage_members') or public.has_duty('dieuwrigne'))
  with check (public.has_permission('manage_members') or public.has_duty('dieuwrigne'));

-- Une personne désignée pointe tout le monde, le jour du dahira seulement.
create or replace function public.can_mark(m uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select is_accepted() and (has_permission('manage_members') or has_duty('dieuwrigne')
    or exists (select 1 from profiles p join cells c on c.id = p.cell_id
               where p.id = m and c.leader_id = auth.uid())
    or (extract(isodow from current_date) = dahira_weekday()
        and exists (select 1 from attendance_takers where member_id = auth.uid())))
$$;

alter table public.attendance
  add column excused boolean not null default false,
  add column marked_by uuid references public.profiles (id) on delete set null;

create function public.stamp_attendance() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' and extract(isodow from new.day) <> dahira_weekday()
     and not exists (select 1 from attendance where day = new.day) then
    raise exception 'not_dahira_day';
  end if;
  if new.present then new.excused := false; end if;
  new.marked_by := auth.uid();
  return new;
end $$;
create trigger attendance_stamp before insert or update on public.attendance
  for each row execute function public.stamp_attendance();

-- Les autres téléphones voient une présence dès qu'elle est notée.
do $$ begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    alter publication supabase_realtime add table public.attendance;
  end if;
end $$;

-- ===== Sexe des membres =====
alter table public.profiles add column gender text not null default '' check (gender in ('', 'm', 'f'));
grant update (gender) on public.profiles to authenticated;

create function public.gender_from_signup() returns trigger
language plpgsql security definer set search_path = public as $$
declare g text;
begin
  select raw_user_meta_data ->> 'gender' into g from auth.users where id = new.id;
  if g in ('m', 'f') then new.gender := g; end if;
  return new;
end $$;
create trigger profiles_gender before insert on public.profiles
  for each row execute function public.gender_from_signup();

create function public.set_gender(member uuid, value text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not has_permission('manage_members') then raise exception 'not_allowed'; end if;
  update profiles set gender = value where id = member;
end $$;

-- ===== Collecteurs : des membres, avec le numéro Wave où leur envoyer =====
create table public.collectors (
  member_id uuid primary key references public.profiles (id) on delete cascade,
  phone text not null check (length(trim(phone)) >= 6)
);
alter table public.collectors enable row level security;
revoke all on public.collectors from anon, authenticated;
grant select, insert, update, delete on public.collectors to authenticated;
create policy collectors_read on public.collectors for select to authenticated
  using (public.is_accepted());
create policy collectors_write on public.collectors for all to authenticated
  using (public.can_treasure()) with check (public.can_treasure());

insert into public.collectors (member_id, phone)
select p.id, coalesce(nullif(s.collector_wave, ''), p.phone)
from public.profiles p cross join public.money_settings s
where 'collector' = any (p.duties) and length(trim(coalesce(nullif(s.collector_wave, ''), p.phone))) >= 6;

create function public.sync_collector_duty() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    update profiles set duties = array_append(duties, 'collector')
    where id = new.member_id and not ('collector' = any (duties));
  else
    update profiles set duties = array_remove(duties, 'collector') where id = old.member_id;
  end if;
  return null;
end $$;
create trigger collectors_duty after insert or delete on public.collectors
  for each row execute function public.sync_collector_duty();

create function public.collector_list()
returns table (member_id uuid, full_name text, phone text)
language sql stable security definer set search_path = public as $$
  select c.member_id, p.full_name, c.phone
  from collectors c join profiles p on p.id = c.member_id
  where p.status = 'accepted' and 'collector' = any (p.duties) and public.is_accepted()
  order by p.full_name
$$;

alter table public.payments
  add column collector_id uuid references public.profiles (id) on delete set null;

-- ===== Le versement est rattaché à une collecte (vide : la collecte du jour du dahira) =====
alter table public.handovers add column campaign_id uuid references public.campaigns (id);
grant insert (campaign_id) on public.handovers to authenticated;
drop policy handovers_confirm on public.handovers;
create policy handovers_confirm on public.handovers for update to authenticated
  using (public.has_duty('treasurer') and confirmed_by is null)
  with check (public.has_duty('treasurer') and confirmed_by = auth.uid());

-- ===== Sass (montant par membre) ou adiya (libre), pour un projet, un évènement ou du social =====
alter table public.campaigns
  add column purpose text not null default 'project' check (purpose in ('project', 'event', 'social')),
  add column gender text check (gender in ('m', 'f')),
  add column category_id uuid references public.categories (id) on delete cascade;
alter table public.campaigns drop constraint campaigns_kind_check;
update public.campaigns set kind = case when amount is null then 'adiya' else 'sass' end;
alter table public.campaigns
  add constraint campaigns_kind_check check (kind in ('sass', 'adiya')),
  add constraint campaigns_amount_check_kind check ((kind = 'sass') = (amount is not null));
alter table public.campaigns drop constraint campaigns_check;
alter table public.campaigns
  add constraint campaigns_one_group check (num_nonnulls(commission_id, cell_id, duty, category_id) <= 1);
grant update (purpose) on public.campaigns to authenticated;

create function public.campaign_people(c uuid, g uuid, d text, sex text, cat uuid) returns setof uuid
language sql stable security definer set search_path = public as $$
  select p.id from profiles p
  where p.id in (select audience(c, g, d))
    and (sex is null or p.gender = sex)
    and (cat is null or exists (
      select 1 from category_members m where m.category_id = cat and m.member_id = p.id))
$$;

create function public.in_campaign(c uuid, g uuid, d text, sex text, cat uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from campaign_people(c, g, d, sex, cat) a where a = auth.uid())
$$;

drop policy campaigns_read on public.campaigns;
create policy campaigns_read on public.campaigns for select to authenticated
  using (public.can_audit()
         or public.in_campaign(commission_id, cell_id, duty, gender, category_id));

create or replace function public.notify_campaign() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into notifications (member_id, kind, data)
  select a, 'campaign', jsonb_build_object('title_fr', new.title)
  from campaign_people(new.commission_id, new.cell_id, new.duty, new.gender, new.category_id) a
  where a is distinct from auth.uid();
  return new;
end $$;

drop function public.declare_payment(uuid, uuid, int, text, text);
create function public.declare_payment(p_request uuid, p_campaign uuid, p_amount int,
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
  if p_campaign is not null or not exists (select 1 from collectors where member_id = p_collector) then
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

-- « Payer » ne s'affiche que le jour du dahira, tant que rien n'est payé ni envoyé.
drop function public.my_weekly();
create function public.my_weekly()
returns table (covered_until date, next_day date, next_covered boolean, pay_today boolean)
language sql stable security definer set search_path = public as $$
  select max(d), next_thursday(current_date),
    coalesce(bool_or(d = next_thursday(current_date)), false),
    next_thursday(current_date) = current_date
      and not coalesce(bool_or(d = current_date), false)
      and not exists (select 1 from payments p where p.member_id = auth.uid()
        and p.campaign_id is null and p.status = 'pending' and p.paid_on = current_date)
  from covered_thursdays(auth.uid()) d where is_accepted()
$$;

drop function public.campaign_summary();
create function public.campaign_summary()
returns table (id uuid, title text, details text, kind text, purpose text, goal int, amount int,
               due date, beneficiary text, closed boolean, collected bigint, spent bigint,
               my_paid bigint, my_pending bigint, payers bigint, expected bigint)
language sql stable security definer set search_path = public as $$
  select c.id, c.title, c.details, c.kind, c.purpose, c.goal, c.amount, c.due, c.beneficiary, c.closed,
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
    (select count(*) from campaign_people(c.commission_id, c.cell_id, c.duty, c.gender, c.category_id))
  from campaigns c
  where public.can_audit()
     or public.in_campaign(c.commission_id, c.cell_id, c.duty, c.gender, c.category_id)
  order by c.closed, c.created_at desc
$$;

drop function public.in_audience(uuid, uuid, text);

revoke execute on function
  public.dahira_weekday(), public.move_reminder(), public.stamp_attendance(),
  public.gender_from_signup(), public.set_gender(uuid, text), public.sync_collector_duty(),
  public.collector_list(), public.campaign_people(uuid, uuid, text, text, uuid),
  public.in_campaign(uuid, uuid, text, text, uuid),
  public.declare_payment(uuid, uuid, int, text, text, uuid), public.my_weekly(),
  public.campaign_summary() from public, anon, authenticated;
grant execute on function
  public.set_gender(uuid, text), public.collector_list(),
  public.in_campaign(uuid, uuid, text, text, uuid),
  public.declare_payment(uuid, uuid, int, text, text, uuid), public.my_weekly(),
  public.campaign_summary() to authenticated;
