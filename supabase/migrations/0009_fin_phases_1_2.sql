-- Fin des phases 1 et 2. À exécuter après 0008, une seule fois.

-- ===== Profil : photo, cellule souhaitée, numéro visible, e-mails désactivés par défaut =====
alter table public.profiles alter column notify_email set default false;
update public.profiles set notify_email = false;
alter table public.profiles
  add column photo_path text,
  add column phone_visible boolean not null default false,
  add column wanted_cell uuid references public.cells (id) on delete set null,
  add constraint own_photo check (photo_path is null or photo_path like id::text || '/%');
grant update (photo_path, phone_visible) on public.profiles to authenticated;

create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into profiles (id, email, full_name, phone, neighbourhood, consent_at, wanted_cell)
  values (
    new.id,
    -- Les membres inscrits par le bureau sans e-mail ont une adresse technique, non affichée.
    case when new.email like '%@fathoulwahab.invalid' then '' else coalesce(new.email, '') end,
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    coalesce(new.raw_user_meta_data ->> 'phone', ''),
    coalesce(new.raw_user_meta_data ->> 'neighbourhood', ''),
    case when new.raw_user_meta_data ->> 'consent' = 'true' then now() end,
    (select id from cells where id::text = new.raw_user_meta_data ->> 'wanted_cell')
  );
  return new;
end $$;

-- Noms des cellules, pour le formulaire d'adhésion (avant connexion).
create function public.cell_names() returns table (id uuid, name text)
language sql stable security definer set search_path = public as $$
  select c.id, c.name from cells c order by c.name
$$;

create or replace function public.decide_membership(member uuid, new_status text, reason text default null)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not has_permission('manage_members') then raise exception 'not_allowed'; end if;
  if new_status not in ('accepted', 'rejected', 'suspended') then raise exception 'bad_status'; end if;
  if member = auth.uid() then raise exception 'not_on_yourself'; end if;
  update profiles set status = new_status,
    rejection_reason = case when new_status = 'rejected' then reason end,
    cell_id = case when new_status = 'accepted' then coalesce(cell_id, wanted_cell) else cell_id end
  where id = member and (not is_super_admin or is_super_admin());
  if not found then raise exception 'not_allowed'; end if;
  insert into journal (actor, action, target) values (auth.uid(), 'membership:' || new_status, member);
end $$;

drop function public.member_directory();
create function public.member_directory()
returns table (id uuid, full_name text, neighbourhood text, phone text, photo_path text)
language sql stable security definer set search_path = public as $$
  select p.id, p.full_name, p.neighbourhood,
         case when p.phone_visible then p.phone else '' end, p.photo_path
  from profiles p
  where p.status = 'accepted' and public.is_accepted()
  order by p.full_name
$$;

-- ===== Suppression de compte =====
alter table public.announcements drop constraint announcements_author_id_fkey;
alter table public.announcements alter column author_id drop not null;
alter table public.announcements add constraint announcements_author_id_fkey
  foreign key (author_id) references public.profiles (id) on delete set null;

create function public.delete_my_account() returns void
language plpgsql security definer set search_path = public as $$
begin
  if is_super_admin() and not exists (select 1 from profiles
      where is_super_admin and status = 'accepted' and id <> auth.uid()) then
    raise exception 'last_super_admin';
  end if;
  delete from auth.users where id = auth.uid();
end $$;

create function public.delete_member(member uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not has_permission('manage_members') or member = auth.uid() then raise exception 'not_allowed'; end if;
  if not is_super_admin() and exists (select 1 from profiles where id = member and is_super_admin) then
    raise exception 'not_allowed';
  end if;
  delete from auth.users where id = member;
  insert into journal (actor, action, target) values (auth.uid(), 'delete_member', member);
end $$;

-- ===== Accueil des dahiras : le bureau peut fixer la disponibilité =====
alter table public.host_preferences add column locked boolean not null default false;

create function public.guard_host_preferences() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if can_plan() then return new; end if;
  if tg_op = 'INSERT' then
    new.locked := false;
  else
    new.locked := old.locked;
    if old.locked then
      new.available := old.available;
      new.blocked_months := old.blocked_months;
    end if;
  end if;
  return new;
end $$;
create trigger guard_host_preferences before insert or update on public.host_preferences
  for each row execute function public.guard_host_preferences();

create function public.get_hosting(member uuid)
returns table (available boolean, address text, blocked_months int[], locked boolean)
language sql stable security definer set search_path = public as $$
  select h.available, h.address, h.blocked_months, h.locked from host_preferences h
  where h.member_id = member and can_plan()
$$;

create function public.set_hosting(member uuid, is_available boolean, months int[],
                                   host_address text, is_locked boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not can_plan() then raise exception 'not_allowed'; end if;
  insert into host_preferences (member_id, available, blocked_months, address, locked)
  values (member, is_available, coalesce(months, '{}'), coalesce(host_address, ''), is_locked)
  on conflict (member_id) do update set available = excluded.available,
    blocked_months = excluded.blocked_months, address = excluded.address, locked = excluded.locked;
  insert into journal (actor, action, target) values (auth.uid(), 'set_hosting', member);
end $$;

-- ===== Annonces : validation, urgence, répétition =====
alter table public.announcements
  add column status text not null default 'published'
    check (status in ('pending', 'published', 'rejected')),
  add column rejection_reason text,
  add column urgent boolean not null default false,
  add column repeats text not null default '' check (repeats in ('', 'weekly', 'monthly'));

-- Valident : le dieuwrigne du dahira et les administrateurs des annonces.
create function public.can_approve() returns boolean
language sql stable security definer set search_path = public as $$
  select has_permission('manage_announcements') or has_duty('dieuwrigne')
$$;

create function public.set_announcement_status() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.rejection_reason := null;
  if can_approve() then
    new.status := 'published';
  else
    new.status := 'pending';
    new.urgent := false;
  end if;
  return new;
end $$;
create trigger set_announcement_status before insert on public.announcements
  for each row execute function public.set_announcement_status();

create or replace function public.notify_announcement() returns trigger
language plpgsql security definer set search_path = public as $$
declare titles jsonb := jsonb_build_object('title_fr', new.title_fr, 'title_ar', new.title_ar,
                                          'title_wo', new.title_wo, 'urgent', new.urgent);
begin
  if new.status = 'published' then
    insert into notifications (member_id, kind, data)
    select a, 'announcement', titles from audience(new.commission_id, new.cell_id, new.duty) a
    where a is distinct from new.author_id;
  elsif new.status = 'pending' then
    insert into notifications (member_id, kind, data)
    select p.id, 'approval', titles from profiles p
    where p.status = 'accepted' and p.id is distinct from new.author_id
      and (p.is_super_admin or 'manage_announcements' = any (p.permissions)
           or 'dieuwrigne' = any (p.duties));
  elsif new.author_id is not null then
    insert into notifications (member_id, kind, data) values (new.author_id, 'rejected', titles);
  end if;
  return new;
end $$;
create trigger on_announcement_decided after update of status on public.announcements
  for each row when (old.status is distinct from new.status)
  execute function public.notify_announcement();

create function public.decide_announcement(announcement uuid, approve boolean, reason text default null)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not can_approve() then raise exception 'not_allowed'; end if;
  update announcements set status = case when approve then 'published' else 'rejected' end,
    rejection_reason = case when not approve then reason end
  where id = announcement and status = 'pending';
  if not found then raise exception 'not_pending'; end if;
  insert into journal (actor, action, target)
  values (auth.uid(), case when approve then 'approve' else 'reject' end, announcement);
end $$;

drop policy ann_read on public.announcements;
create policy ann_read on public.announcements for select to authenticated
  using ((status = 'published' and public.can_read_to(commission_id, cell_id, duty))
         or (author_id = auth.uid() and public.is_accepted()) or public.can_approve());

-- ===== Rappels réglables =====
create table public.reminder_rules (
  id uuid primary key default gen_random_uuid(),
  weekday int not null check (weekday between 1 and 7),
  hour int not null check (hour between 0 and 23),
  title_fr text not null check (length(trim(title_fr)) > 1),
  title_ar text not null default '',
  title_wo text not null default '',
  commission_id uuid references public.commissions (id) on delete cascade,
  cell_id uuid references public.cells (id) on delete cascade,
  duty text check (duty in ('dieuwrigne', 'treasurer', 'collector', 'auditor')),
  enabled boolean not null default true,
  skip_without_dahira boolean not null default false,
  paused_until date,
  clip text,
  constraint one_audience check (num_nonnulls(commission_id, cell_id, duty) <= 1)
);
alter table public.reminder_rules enable row level security;
revoke all on public.reminder_rules from anon, authenticated;
grant select, insert, update, delete on public.reminder_rules to authenticated;
create policy rules_manage on public.reminder_rules for all to authenticated
  using (public.can_approve()) with check (public.can_approve());

insert into public.reminder_rules (weekday, hour, title_fr, title_ar, title_wo, skip_without_dahira, clip)
values (3, 18, 'Demain jeudi : n''oubliez pas vos 100 francs.', 'غدا الخميس: لا تنسوا 100 فرنك.',
        'Suba alxamis : bul fàtte sa 100 F.', true, 'thursday');

-- Lancée chaque heure par pg_cron. Sans heure donnée, tout ce qui est dû part.
drop function public.run_reminders(date);
create function public.run_reminders(today date default current_date, hr int default 23)
returns void language plpgsql security definer set search_path = public as $$
declare a record; step interval;
begin
  -- Événements répétés : passer à la prochaine date et redemander les réponses.
  for a in select id, event_at, repeats from announcements
           where repeats <> '' and status = 'published' and event_at::date < today loop
    step := case a.repeats when 'weekly' then interval '7 days' else interval '1 month' end;
    while a.event_at::date < today loop a.event_at := a.event_at + step; end loop;
    update announcements set event_at = a.event_at where id = a.id;
    delete from event_responses where announcement_id = a.id;
  end loop;

  if hr >= 9 then
    insert into notifications (member_id, kind, data, dedupe)
    select host_id, 'host_reminder', jsonb_build_object('date', day),
           'host:' || day || ':' || (day - today)
    from hosting where published and not skipped and host_id is not null
      and day - today in (30, 7, 1)
    on conflict (member_id, dedupe) do nothing;

    insert into notifications (member_id, kind, data, dedupe)
    select m, 'event_reminder', jsonb_build_object('title_fr', n.title_fr, 'title_ar', n.title_ar,
             'title_wo', n.title_wo, 'urgent', n.urgent),
           'event:' || n.id || ':' || n.event_at::date
    from announcements n cross join lateral audience(n.commission_id, n.cell_id, n.duty) m
    where n.status = 'published' and n.event_at::date = today + 1
    on conflict (member_id, dedupe) do nothing;
  end if;

  insert into notifications (member_id, kind, data, dedupe)
  select m, 'rule', jsonb_build_object('title_fr', r.title_fr, 'title_ar', r.title_ar,
           'title_wo', r.title_wo, 'clip', coalesce(r.clip, 'rule:' || r.id)),
         'rule:' || r.id || ':' || today
  from reminder_rules r cross join lateral audience(r.commission_id, r.cell_id, r.duty) m
  where r.enabled and r.weekday = extract(isodow from today) and hr >= r.hour
    and (r.paused_until is null or r.paused_until < today)
    and not (r.skip_without_dahira
             and exists (select 1 from hosting where day = today + 1 and skipped))
  on conflict (member_id, dedupe) do nothing;
end $$;

-- Passe le programme existant à une exécution par heure (Dakar = UTC).
do $$ begin
  if exists (select 1 from pg_namespace where nspname = 'cron') then
    perform cron.schedule('fw-rappels', '0 * * * *',
      'select public.run_reminders(current_date, extract(hour from now())::int)');
  end if;
end $$;

revoke execute on function
  public.cell_names(), public.member_directory(), public.delete_my_account(),
  public.delete_member(uuid), public.guard_host_preferences(), public.get_hosting(uuid),
  public.set_hosting(uuid, boolean, int[], text, boolean), public.can_approve(),
  public.set_announcement_status(), public.decide_announcement(uuid, boolean, text),
  public.run_reminders(date, int) from public, anon, authenticated;
grant execute on function public.cell_names() to anon, authenticated;
grant execute on function
  public.member_directory(), public.delete_my_account(), public.delete_member(uuid),
  public.get_hosting(uuid), public.set_hosting(uuid, boolean, int[], text, boolean),
  public.can_approve(), public.decide_announcement(uuid, boolean, text) to authenticated;
