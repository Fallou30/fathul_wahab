-- Phase 2 : annonces, notifications, planning annuel des dahiras, rappels.
-- À exécuter APRÈS 0002, une seule fois.

-- Les commissions de départ portent leur nom dans les trois langues.
alter table public.commissions add column key text unique, add column name_ar text, add column name_wo text;
update public.commissions c set key = v.key, name_ar = v.ar, name_wo = v.wo
from (values
  ('Culturelle', 'culture', 'اللجنة الثقافية', 'Aada'),
  ('Sociale', 'social', 'اللجنة الاجتماعية', 'Mbiri askan wi'),
  ('Organisation', 'organisation', 'لجنة التنظيم', 'Kurelu waajal'),
  ('Finances', 'finances', 'لجنة المالية', 'Mbiri xaalis'),
  ('Communication', 'communication', 'لجنة الإعلام', 'Yégle yi')
) as v(name, key, ar, wo) where c.name = v.name;

alter table public.profiles drop constraint profiles_permissions_check;
alter table public.profiles add constraint profiles_permissions_check check (permissions <@ array[
  'manage_members', 'manage_commissions', 'manage_announcements', 'manage_planning']);

create table public.announcements (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null default auth.uid() references public.profiles (id),
  commission_id uuid references public.commissions (id) on delete cascade,
  title_fr text not null check (length(trim(title_fr)) > 1),
  body_fr text not null default '',
  title_ar text not null default '',
  body_ar text not null default '',
  title_wo text not null default '',
  body_wo text not null default '',
  event_at timestamptz,
  place text not null default '',
  created_at timestamptz not null default now()
);

create table public.event_responses (
  announcement_id uuid references public.announcements (id) on delete cascade,
  member_id uuid default auth.uid() references public.profiles (id) on delete cascade,
  coming boolean not null,
  primary key (announcement_id, member_id)
);

create table public.notifications (
  id bigint generated always as identity primary key,
  member_id uuid not null references public.profiles (id) on delete cascade,
  kind text not null,
  data jsonb not null default '{}',
  dedupe text,
  read_at timestamptz,
  created_at timestamptz not null default now(),
  unique (member_id, dedupe)
);

create table public.host_preferences (
  member_id uuid primary key default auth.uid() references public.profiles (id) on delete cascade,
  available boolean not null default false,
  address text not null default ''
);

create table public.hosting (
  day date primary key check (extract(isodow from day) = 4),
  host_id uuid references public.profiles (id) on delete set null,
  published boolean not null default false,
  skipped boolean not null default false,
  confirmed boolean not null default false,
  swap_requested boolean not null default false
);

-- Qui publie : droit d'administration, dieuwrigne du dahira,
-- ou responsable d'une commission pour SA commission.
create function public.can_publish(c uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select has_permission('manage_announcements') or has_duty('dieuwrigne')
    or (c is not null and is_commission_head(c))
$$;

create function public.can_read_announcement(c uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select is_accepted() and (c is null or can_publish(c) or exists (
    select 1 from commission_members where commission_id = c and member_id = auth.uid()))
$$;

create function public.can_plan() returns boolean
language sql stable security definer set search_path = public as $$
  select has_permission('manage_planning') or exists (
    select 1 from commissions c where c.key = 'organisation' and is_commission_head(c.id))
$$;

create function public.audience(c uuid) returns setof uuid
language sql stable security definer set search_path = public as $$
  select p.id from profiles p where p.status = 'accepted' and (c is null or exists (
    select 1 from commission_members m where m.commission_id = c and m.member_id = p.id))
$$;

create function public.notify_announcement() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into notifications (member_id, kind, data)
  select a, 'announcement', jsonb_build_object(
    'title_fr', new.title_fr, 'title_ar', new.title_ar, 'title_wo', new.title_wo)
  from audience(new.commission_id) a where a is distinct from new.author_id;
  return new;
end $$;
create trigger on_announcement after insert on public.announcements
  for each row execute function public.notify_announcement();

-- Propose un hôte pour chaque jeudi à venir de l'année : d'abord ceux qui n'ont
-- jamais reçu, puis ceux qui ont reçu il y a le plus longtemps.
create function public.generate_planning(y int) returns int
language plpgsql security definer set search_path = public as $$
declare d date; h uuid; n int := 0;
begin
  if not can_plan() then raise exception 'not_allowed'; end if;
  delete from hosting where extract(year from day) = y and not published and not skipped;
  for d in select g::date from generate_series(make_date(y, 1, 1), make_date(y, 12, 31), '1 day') g
           where extract(isodow from g) = 4 and g::date >= current_date
             and not exists (select 1 from hosting where day = g::date)
           order by 1
  loop
    select p.id into h from profiles p
      join host_preferences hp on hp.member_id = p.id and hp.available
    where p.status = 'accepted'
    order by (select max(day) from hosting where host_id = p.id) nulls first,
             (select count(*) from hosting where host_id = p.id), p.full_name, p.id
    limit 1;
    exit when h is null;
    insert into hosting (day, host_id) values (d, h);
    n := n + 1;
  end loop;
  return n;
end $$;

create function public.publish_planning(y int) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not can_plan() then raise exception 'not_allowed'; end if;
  insert into notifications (member_id, kind, data, dedupe)
  select host_id, 'host_assigned', jsonb_build_object('date', day), 'assigned:' || day
  from hosting where extract(year from day) = y and not published and host_id is not null
  on conflict (member_id, dedupe) do nothing;
  update hosting set published = true where extract(year from day) = y;
end $$;

create function public.set_host(d date, member uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not can_plan() then raise exception 'not_allowed'; end if;
  update hosting set host_id = member, confirmed = false, swap_requested = false, skipped = false
  where day = d;
  if not found then raise exception 'unknown_day'; end if;
  insert into notifications (member_id, kind, data, dedupe)
  select member, 'host_assigned', jsonb_build_object('date', d), 'assigned:' || d
  from hosting where day = d and published and member is not null
  on conflict (member_id, dedupe) do nothing;
end $$;

-- Semaine sans dahira : cet hôte et les suivants glissent d'une semaine.
create function public.skip_week(d date) returns void
language plpgsql security definer set search_path = public as $$
declare r record; carry uuid; keep uuid;
begin
  if not can_plan() then raise exception 'not_allowed'; end if;
  select host_id into carry from hosting where day = d and not skipped;
  if not found then raise exception 'unknown_day'; end if;
  update hosting set skipped = true, host_id = null, confirmed = false, swap_requested = false
  where day = d;
  for r in select day, host_id from hosting where day > d and not skipped order by day loop
    keep := r.host_id;
    update hosting set host_id = carry, confirmed = false, swap_requested = false where day = r.day;
    carry := keep;
  end loop;
end $$;

create function public.respond_hosting(d date, swap boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  update hosting set confirmed = not swap, swap_requested = swap
  where day = d and host_id = auth.uid() and published and is_accepted();
  if not found then raise exception 'not_allowed'; end if;
end $$;

create function public.planning(y int)
returns table (day date, host_id uuid, host_name text, address text, published boolean,
               skipped boolean, confirmed boolean, swap_requested boolean)
language sql stable security definer set search_path = public as $$
  select h.day, h.host_id, p.full_name,
         coalesce(nullif(hp.address, ''), p.neighbourhood),
         h.published, h.skipped, h.confirmed, h.swap_requested
  from hosting h
  left join profiles p on p.id = h.host_id
  left join host_preferences hp on hp.member_id = h.host_id
  where extract(year from h.day) = y and is_accepted() and (h.published or can_plan())
  order by h.day
$$;

-- Lancée chaque matin par pg_cron (voir supabase/cron.sql).
create function public.run_reminders(today date default current_date) returns void
language plpgsql security definer set search_path = public as $$
begin
  insert into notifications (member_id, kind, data, dedupe)
  select host_id, 'host_reminder', jsonb_build_object('date', day),
         'host:' || day || ':' || (day - today)
  from hosting where published and not skipped and host_id is not null
    and day - today in (30, 7, 1)
  on conflict (member_id, dedupe) do nothing;

  if extract(isodow from today) = 3 then
    insert into notifications (member_id, kind, dedupe)
    select a, 'thursday', 'thursday:' || today from audience(null) a
    where not exists (select 1 from hosting where day = today + 1 and skipped)
    on conflict (member_id, dedupe) do nothing;
  end if;

  insert into notifications (member_id, kind, data, dedupe)
  select a, 'event_reminder', jsonb_build_object(
           'title_fr', n.title_fr, 'title_ar', n.title_ar, 'title_wo', n.title_wo),
         'event:' || n.id
  from announcements n cross join lateral audience(n.commission_id) a
  where n.event_at::date = today + 1
  on conflict (member_id, dedupe) do nothing;
end $$;

alter table public.announcements enable row level security;
alter table public.event_responses enable row level security;
alter table public.notifications enable row level security;
alter table public.host_preferences enable row level security;
alter table public.hosting enable row level security;
revoke all on public.announcements, public.event_responses, public.notifications,
  public.host_preferences, public.hosting from anon, authenticated;

grant select, insert, delete on public.announcements to authenticated;
grant select, insert, update on public.event_responses, public.host_preferences to authenticated;
grant select on public.notifications to authenticated;
grant update (read_at) on public.notifications to authenticated;

create policy ann_read on public.announcements for select to authenticated
  using (public.can_read_announcement(commission_id));
create policy ann_insert on public.announcements for insert to authenticated
  with check (author_id = auth.uid() and public.can_publish(commission_id));
create policy ann_delete on public.announcements for delete to authenticated
  using (public.can_publish(commission_id));

create policy resp_read on public.event_responses for select to authenticated
  using (public.is_accepted());
create policy resp_add on public.event_responses for insert to authenticated
  with check (member_id = auth.uid() and exists (
    select 1 from announcements a where a.id = announcement_id));
create policy resp_change on public.event_responses for update to authenticated
  using (member_id = auth.uid()) with check (member_id = auth.uid());

create policy notif_read on public.notifications for select to authenticated
  using (member_id = auth.uid() and public.is_accepted());
create policy notif_mark on public.notifications for update to authenticated
  using (member_id = auth.uid()) with check (member_id = auth.uid());

create policy pref_own on public.host_preferences for all to authenticated
  using (member_id = auth.uid() and public.is_accepted())
  with check (member_id = auth.uid() and public.is_accepted());

revoke execute on function
  public.can_publish(uuid), public.can_read_announcement(uuid), public.can_plan(),
  public.audience(uuid), public.notify_announcement(), public.generate_planning(int),
  public.publish_planning(int), public.set_host(date, uuid), public.skip_week(date),
  public.respond_hosting(date, boolean), public.planning(int), public.run_reminders(date)
  from public, anon, authenticated;
grant execute on function
  public.can_publish(uuid), public.can_read_announcement(uuid), public.can_plan(),
  public.generate_planning(int), public.publish_planning(int), public.set_host(date, uuid),
  public.skip_week(date), public.respond_hosting(date, boolean), public.planning(int)
  to authenticated;

-- Notifications en direct dans l'application.
do $$ begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    alter publication supabase_realtime add table public.notifications;
  end if;
end $$;
