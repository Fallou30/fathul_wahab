-- Durée et modification des publications. À exécuter après 0017, une seule fois.

-- Les publications déjà en ligne restent (aucune date) ; les nouvelles durent un jour.
alter table public.posts add column expires_at timestamptz;
alter table public.posts alter column expires_at set default now() + interval '1 day';

-- Passé ce délai, seul l'auteur voit encore la ligne ; le fichier suit la même règle.
create policy posts_unexpired on public.posts as restrictive for select to anon, authenticated
  using (expires_at is null or expires_at > now() or author_id = auth.uid());

revoke update on public.posts from anon, authenticated;
grant update (body, link, public, expires_at) on public.posts to authenticated;
create policy posts_edit on public.posts for update to authenticated
  using (public.can_post()
    and (author_id = auth.uid() or public.has_permission('manage_announcements')))
  with check (public.can_post()
    and (author_id = auth.uid() or public.has_permission('manage_announcements')));
