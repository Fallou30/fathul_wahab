-- Annonces par cellule ou par rôle, choix des canaux, mois impossibles.
-- À exécuter après 0007, une seule fois.

alter table public.profiles
  add column lang text not null default 'fr' check (lang in ('fr', 'ar', 'wo')),
  add column notify_push boolean not null default true,
  add column notify_email boolean not null default true;
grant update (lang, notify_push, notify_email) on public.profiles to authenticated;

alter table public.announcements
  add column cell_id uuid references public.cells (id) on delete cascade,
  add column duty text check (duty in ('dieuwrigne', 'treasurer', 'collector', 'auditor')),
  add constraint one_audience check (num_nonnulls(commission_id, cell_id, duty) <= 1);

-- Tout le dahira ou un rôle : administrateurs des annonces et dieuwrigne du dahira.
-- Un responsable publie seulement pour SA commission ou SA cellule.
create function public.can_publish_to(c uuid, g uuid, d text) returns boolean
language sql stable security definer set search_path = public as $$
  select has_permission('manage_announcements') or has_duty('dieuwrigne')
    or (c is not null and g is null and d is null and is_commission_head(c))
    or (g is not null and c is null and d is null and is_accepted()
        and exists (select 1 from cells where id = g and leader_id = auth.uid()))
$$;

create function public.can_read_to(c uuid, g uuid, d text) returns boolean
language sql stable security definer set search_path = public as $$
  select is_accepted() and (num_nonnulls(c, g, d) = 0
    or can_publish_to(c, g, d)
    or exists (select 1 from commission_members where commission_id = c and member_id = auth.uid())
    or exists (select 1 from profiles where id = auth.uid() and (cell_id = g or d = any (duties))))
$$;

drop policy ann_read on public.announcements;
drop policy ann_insert on public.announcements;
drop policy ann_delete on public.announcements;
create policy ann_read on public.announcements for select to authenticated
  using (public.can_read_to(commission_id, cell_id, duty));
create policy ann_insert on public.announcements for insert to authenticated
  with check (author_id = auth.uid() and public.can_publish_to(commission_id, cell_id, duty));
create policy ann_delete on public.announcements for delete to authenticated
  using (public.can_publish_to(commission_id, cell_id, duty));

create function public.audience(c uuid, g uuid, d text) returns setof uuid
language sql stable security definer set search_path = public as $$
  select p.id from profiles p where p.status = 'accepted'
    and (c is null or exists (
      select 1 from commission_members m where m.commission_id = c and m.member_id = p.id))
    and (g is null or p.cell_id = g)
    and (d is null or d = any (p.duties))
$$;

create or replace function public.notify_announcement() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into notifications (member_id, kind, data)
  select a, 'announcement', jsonb_build_object(
    'title_fr', new.title_fr, 'title_ar', new.title_ar, 'title_wo', new.title_wo)
  from audience(new.commission_id, new.cell_id, new.duty) a
  where a is distinct from new.author_id;
  return new;
end $$;

create or replace function public.run_reminders(today date default current_date) returns void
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
  from announcements n cross join lateral audience(n.commission_id, n.cell_id, n.duty) a
  where n.event_at::date = today + 1
  on conflict (member_id, dedupe) do nothing;
end $$;

alter table public.host_preferences
  add column blocked_months int[] not null default '{}'
    check (blocked_months <@ array[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]);

-- Comme avant, en sautant les mois impossibles. Un jeudi sans volontaire reste vide.
create or replace function public.generate_planning(y int) returns int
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
        and not (extract(month from d)::int = any (hp.blocked_months))
    where p.status = 'accepted'
    order by (select max(day) from hosting where host_id = p.id) nulls first,
             (select count(*) from hosting where host_id = p.id), p.full_name, p.id
    limit 1;
    continue when h is null;
    insert into hosting (day, host_id) values (d, h);
    n := n + 1;
  end loop;
  return n;
end $$;

revoke execute on function
  public.can_publish_to(uuid, uuid, text), public.can_read_to(uuid, uuid, text),
  public.audience(uuid, uuid, text) from public, anon, authenticated;
grant execute on function
  public.can_publish_to(uuid, uuid, text), public.can_read_to(uuid, uuid, text) to authenticated;
