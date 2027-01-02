-- Tout membre peut accueillir, sauf s'il se déclare indisponible.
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
      left join host_preferences hp on hp.member_id = p.id
    where p.status = 'accepted' and coalesce(hp.available, true)
      and not coalesce(extract(month from d)::int = any (hp.blocked_months), false)
    order by (select max(day) from hosting where host_id = p.id) nulls first,
             (select count(*) from hosting where host_id = p.id), p.full_name, p.id
    limit 1;
    continue when h is null;
    insert into hosting (day, host_id) values (d, h);
    n := n + 1;
  end loop;
  return n;
end $$;

-- Les huit prochaines semaines sont attribuées et publiées sans intervention.
create function public.ensure_planning() returns void
language plpgsql security definer set search_path = public as $$
declare d date; h uuid;
begin
  if not is_accepted() then return; end if;
  perform pg_advisory_xact_lock(hashtext('ensure_planning'));
  for d in select g::date from generate_series(current_date::timestamp, current_date + interval '56 days', '1 day') g
           where extract(isodow from g) = dahira_weekday() and not exists (select 1 from hosting where day = g::date)
           order by 1
  loop
    select p.id into h from profiles p
      left join host_preferences hp on hp.member_id = p.id
    where p.status = 'accepted' and coalesce(hp.available, true)
      and not coalesce(extract(month from d)::int = any (hp.blocked_months), false)
    order by (select max(day) from hosting where host_id = p.id) nulls first,
             (select count(*) from hosting where host_id = p.id), p.full_name, p.id
    limit 1;
    continue when h is null;
    insert into hosting (day, host_id, published) values (d, h, true) on conflict do nothing;
    insert into notifications (member_id, kind, data, dedupe)
    values (h, 'host_assigned', jsonb_build_object('date', d), 'assigned:' || d)
    on conflict (member_id, dedupe) do nothing;
  end loop;
end $$;
revoke execute on function public.ensure_planning() from public, anon;
grant execute on function public.ensure_planning() to authenticated;

-- Un admin des membres corrige les informations personnelles d'un membre.
create function public.admin_update_profile(p_member uuid, p_full_name text, p_phone text,
    p_neighbourhood text, p_gender text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not has_permission('manage_members')
     or exists (select 1 from profiles where id = p_member and is_super_admin
                and p_member <> auth.uid()) then
    raise exception 'not_allowed';
  end if;
  if length(trim(p_full_name)) < 2 then raise exception 'required'; end if;
  update profiles set full_name = trim(p_full_name), phone = trim(p_phone),
    neighbourhood = trim(p_neighbourhood), gender = nullif(p_gender, '')
  where id = p_member;
end $$;
revoke execute on function public.admin_update_profile(uuid, text, text, text, text) from public, anon;
grant execute on function public.admin_update_profile(uuid, text, text, text, text) to authenticated;
