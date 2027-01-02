-- Nombre de membres visés, pour afficher l'objectif d'un sass avant de le publier.
create function public.count_targets(p_commission uuid, p_cell uuid, p_duty text,
    p_gender text, p_category uuid) returns bigint
language sql stable security definer set search_path = public as $$
  select count(*) from campaign_people(p_commission, p_cell, p_duty, p_gender, p_category)
  where can_treasure()
$$;
revoke execute on function public.count_targets(uuid, uuid, text, text, uuid) from public, anon;
grant execute on function public.count_targets(uuid, uuid, text, text, uuid) to authenticated;
