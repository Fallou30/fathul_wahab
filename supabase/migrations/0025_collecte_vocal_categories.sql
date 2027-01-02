-- Vocal d'une collecte, et catégories gérables par le trésorier.
create policy categories_treasurer on public.categories for all to authenticated
  using (public.can_treasure()) with check (public.can_treasure());
create policy catm_treasurer on public.category_members for all to authenticated
  using (public.can_treasure()) with check (public.can_treasure());

create or replace function public.can_record(k text) returns boolean
language sql stable set search_path = public as $$
  select is_admin() or case
    when k like 'ann:%'
      then exists (select 1 from announcements a where 'ann:' || a.id = k and a.author_id = auth.uid())
    when k like 'campaign:%' then can_treasure()
    else has_duty('dieuwrigne') end
$$;

-- Le vocal d'une collecte n'est entendu que par ceux qui voient la collecte.
create policy voice_campaign on public.voice_clips as restrictive for select to authenticated
  using (key not like 'campaign:%'
    or exists (select 1 from public.campaigns c where 'campaign:' || c.id = key));

drop function public.create_category_sass(text, text, text, text, date, uuid, text, jsonb);
create function public.create_category_sass(p_title text, p_details text, p_purpose text,
    p_beneficiary text, p_due date, p_program uuid, p_sex text, p_shares jsonb) returns uuid
language plpgsql security definer set search_path = public as $$
declare new_id uuid; share record; people uuid[];
begin
  if not can_treasure() then raise exception 'not_allowed'; end if;
  insert into campaigns (title, details, kind, purpose, beneficiary, due, program_id, gender, by_category)
  values (p_title, p_details, 'sass', p_purpose, p_beneficiary, p_due, p_program, p_sex, true)
  returning id into new_id;
  for share in select key::uuid as category, value::int as total from jsonb_each_text(p_shares) loop
    select array_agg(m.member_id) into people
    from category_members m join profiles p on p.id = m.member_id
    where m.category_id = share.category and p.status = 'accepted'
      and (p_sex is null or p.gender = p_sex);
    if people is null or share.total < 1 then raise exception 'empty_category'; end if;
    -- Arrondi au franc supérieur. Un membre de deux catégories paie les deux parts.
    insert into campaign_dues (campaign_id, member_id, amount)
    select new_id, m, ceil(share.total::numeric / cardinality(people)) from unnest(people) m
    on conflict (campaign_id, member_id)
      do update set amount = campaign_dues.amount + excluded.amount;
  end loop;
  if not exists (select 1 from campaign_dues where campaign_id = new_id) then
    raise exception 'empty_category';
  end if;
  update campaigns set goal = (select sum((value)::int) from jsonb_each_text(p_shares))
  where id = new_id;
  insert into notifications (member_id, kind, data)
  select member_id, 'campaign', jsonb_build_object('title_fr', p_title)
  from campaign_dues where campaign_id = new_id and member_id is distinct from auth.uid();
  return new_id;
end $$;
revoke execute on function public.create_category_sass(text, text, text, text, date, uuid, text, jsonb) from public, anon;
grant execute on function public.create_category_sass(text, text, text, text, date, uuid, text, jsonb) to authenticated;
