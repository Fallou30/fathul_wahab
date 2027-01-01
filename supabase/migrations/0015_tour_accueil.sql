-- Seul le prochain hôte est prévenu ; les suivants le sont quand leur tour arrive.
create function public.next_hosting_day(today date default current_date) returns date
language sql stable security definer set search_path = public as $$
  select min(day) from hosting
  where published and not skipped and host_id is not null and day >= today
$$;

create function public.only_next_host() returns trigger
language plpgsql security definer set search_path = public as $$
declare d date := (new.data->>'date')::date; n date := next_hosting_day();
begin
  -- publish_planning prévient avant de publier : on compare aussi aux brouillons.
  if n is null or d < n then
    select min(day) into n from hosting
    where not skipped and host_id is not null and day >= current_date;
  end if;
  if d is distinct from n then return null; end if;
  return new;
end $$;
create trigger only_next_host before insert on public.notifications
  for each row when (new.kind in ('host_assigned', 'host_reminder'))
  execute function public.only_next_host();

create function public.notify_next_host() returns void
language sql security definer set search_path = public as $$
  insert into notifications (member_id, kind, data, dedupe)
  select host_id, 'host_assigned', jsonb_build_object('date', day), 'assigned:' || day
  from hosting where day = next_hosting_day()
  on conflict (member_id, dedupe) do nothing
$$;
revoke execute on function public.notify_next_host() from public, anon, authenticated;

-- Demande d'échange : l'hôte de ce jour et le suivant permutent.
create function public.swap_with_next(d date) returns void
language plpgsql security definer set search_path = public as $$
declare a uuid; b uuid; d2 date;
begin
  if not can_plan() then raise exception 'not_allowed'; end if;
  select host_id into a from hosting where day = d and not skipped;
  select day, host_id into d2, b from hosting
  where day > d and not skipped and host_id is not null order by day limit 1;
  if a is null or d2 is null then raise exception 'unknown_day'; end if;
  update hosting set host_id = case when day = d then b else a end,
    confirmed = false, swap_requested = false
  where day in (d, d2);
  perform notify_next_host();
end $$;

-- Chaque matin à 9 h : le dahira passé, on prévient le suivant.
do $$ begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.schedule('next-host', '0 9 * * *', 'select public.notify_next_host()');
  end if;
end $$;
