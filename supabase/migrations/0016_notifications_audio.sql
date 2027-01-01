-- Accueil : chacun n'est prévenu que de sa prochaine date, au plus 2 mois avant.
create table public.host_notified (
  member_id uuid not null references public.profiles (id) on delete cascade,
  day date not null,
  primary key (member_id, day)
);
alter table public.host_notified enable row level security;

create or replace function public.only_next_host() returns trigger
language plpgsql security definer set search_path = public as $$
declare d date := (new.data->>'date')::date;
begin
  if d > current_date + interval '2 months' or d is distinct from
    (select min(day) from hosting
     where host_id = new.member_id and not skipped and day >= current_date)
  then return null; end if;
  if new.kind = 'host_assigned' then
    -- Retenu à part : effacer la notification ne la fait pas revenir.
    insert into host_notified values (new.member_id, d) on conflict do nothing;
    if not found then return null; end if;
  end if;
  return new;
end $$;

create or replace function public.notify_next_host() returns void
language sql security definer set search_path = public as $$
  insert into notifications (member_id, kind, data, dedupe)
  select distinct on (host_id) host_id, 'host_assigned',
    jsonb_build_object('date', day), 'assigned:' || day
  from hosting where published and not skipped and host_id is not null and day >= current_date
  order by host_id, day
  on conflict (member_id, dedupe) do nothing
$$;

-- Si l'hôte d'une date change, il pourra être prévenu de nouveau plus tard.
create function public.forget_host() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  delete from host_notified where member_id = old.host_id and day = old.day;
  delete from notifications where member_id = old.host_id and dedupe = 'assigned:' || old.day;
  return new;
end $$;
create trigger forget_host after update of host_id on public.hosting
  for each row when (old.host_id is distinct from new.host_id)
  execute function public.forget_host();

-- Nettoyage des dates annoncées trop tôt, puis mémoire de celles déjà envoyées.
delete from public.notifications n where kind = 'host_assigned'
  and (data->>'date')::date is distinct from (select min(day) from public.hosting h
    where h.host_id = n.member_id and not skipped and day >= current_date);
delete from public.notifications where kind = 'host_assigned'
  and (data->>'date')::date > current_date + interval '2 months';
insert into public.host_notified
select member_id, (data->>'date')::date from public.notifications where kind = 'host_assigned'
on conflict do nothing;

-- Chacun peut effacer ses notifications.
grant delete on public.notifications to authenticated;
create policy notif_remove on public.notifications for delete to authenticated
  using (member_id = auth.uid());

-- Tous les admins gèrent les audios.
create function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and status = 'accepted'
    and (is_super_admin or cardinality(permissions) > 0))
$$;
create or replace function public.can_record(k text) returns boolean
language sql stable set search_path = public as $$
  select is_admin() or case when k like 'ann:%'
    then exists (select 1 from announcements a where 'ann:' || a.id = k and a.author_id = auth.uid())
    else has_duty('dieuwrigne') end
$$;
grant delete on public.voice_clips to authenticated;
create policy voice_remove on public.voice_clips for delete to authenticated
  using (can_record(key));
