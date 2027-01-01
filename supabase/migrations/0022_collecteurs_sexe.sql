-- Le sexe du collecteur permet de proposer au membre le bon collecteur par défaut.
drop function public.collector_list();
create function public.collector_list()
returns table (member_id uuid, full_name text, phone text, gender text)
language sql stable security definer set search_path = public as $$
  select c.member_id, p.full_name, c.phone, p.gender
  from collectors c join profiles p on p.id = c.member_id
  where p.status = 'accepted' and 'collector' = any (p.duties) and public.is_accepted()
  order by p.full_name
$$;
revoke all on function public.collector_list() from public, anon;
grant execute on function public.collector_list() to authenticated;
