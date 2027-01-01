-- Demande d'échange : les organisateurs sont prévenus, peuvent refuser, et le membre
-- connaît la réponse. À exécuter après 0016, une seule fois.

create function public.swap_changed() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.swap_requested and not old.swap_requested then
    insert into notifications (member_id, kind, data, dedupe)
    select p.id, 'swap_request',
      jsonb_build_object('date', new.day,
        'name', (select full_name from profiles where id = new.host_id)),
      'swap:' || new.day || ':' || extract(epoch from clock_timestamp())
    from profiles p
    where p.status = 'accepted' and (p.is_super_admin or 'manage_planning' = any (p.permissions)
      or exists (select 1 from commission_members m join commissions c on c.id = m.commission_id
        where m.member_id = p.id and m.role in ('head', 'deputy') and c.key = 'organisation'));
  elsif old.swap_requested and not new.swap_requested then
    -- La demande est réglée : elle quitte la liste des organisateurs.
    delete from notifications where kind = 'swap_request' and data->>'date' = old.day::text;
    if old.host_id is distinct from new.host_id and old.host_id is not null then
      insert into notifications (member_id, kind, data, dedupe)
      values (old.host_id, 'swap_done', jsonb_build_object('date', old.day),
        'swapdone:' || old.day || ':' || extract(epoch from clock_timestamp()));
    end if;
  end if;
  return new;
end $$;
create trigger swap_changed after update of swap_requested, host_id on public.hosting
  for each row execute function public.swap_changed();

-- Le membre retire sa demande, ou un organisateur la refuse.
create function public.cancel_swap(d date) returns void
language plpgsql security definer set search_path = public as $$
declare host uuid;
begin
  select host_id into host from hosting where day = d and swap_requested;
  if host is null or not is_accepted() or not (host = auth.uid() or can_plan()) then
    raise exception 'not_allowed';
  end if;
  update hosting set swap_requested = false where day = d;
  if host <> auth.uid() then
    insert into notifications (member_id, kind, data, dedupe)
    values (host, 'swap_refused', jsonb_build_object('date', d),
      'refused:' || d || ':' || extract(epoch from clock_timestamp()));
  end if;
end $$;
revoke execute on function public.cancel_swap(date) from public, anon;
grant execute on function public.cancel_swap(date) to authenticated;
