-- Une nouvelle publication prévient les membres (pas son auteur).
create function public.notify_post() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into notifications (member_id, kind, data, dedupe)
  select id, 'new_post', jsonb_build_object('title_fr', new.title), 'post:' || new.id
  from profiles where status = 'accepted' and id <> new.author_id
  on conflict (member_id, dedupe) do nothing;
  return new;
end $$;
create trigger notify_post after insert on public.posts
  for each row execute function public.notify_post();
