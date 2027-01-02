-- Plusieurs propositions de planning à comparer avant de publier.
drop function public.generate_planning(int);
create function public.generate_planning(y int, variant int default 0) returns int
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
    -- Variante 0 : le plus ancien d'abord. Les autres mélangent à nombre d'accueils égal.
    order by case when variant = 0
               then (select max(day) from hosting where host_id = p.id) end nulls first,
             (select count(*) from hosting where host_id = p.id),
             case when variant = 0 then p.full_name else md5(p.id::text || variant) end, p.id
    limit 1;
    continue when h is null;
    insert into hosting (day, host_id) values (d, h);
    n := n + 1;
  end loop;
  return n;
end $$;
revoke execute on function public.generate_planning(int, int) from public, anon;
grant execute on function public.generate_planning(int, int) to authenticated;
