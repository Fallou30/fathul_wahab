-- Fichiers des publications (25 Mo au maximum). À exécuter une fois, après 0014.
insert into storage.buckets (id, name, public, file_size_limit)
values ('posts', 'posts', false, 26214400);
-- La lecture suit les règles de la table posts (visiteur : public seulement).
create policy posts_files_read on storage.objects for select to anon, authenticated
  using (bucket_id = 'posts' and exists (select 1 from public.posts p where p.file_path = name));
create policy posts_files_add on storage.objects for insert to authenticated
  with check (bucket_id = 'posts' and public.can_post()
    and (storage.foldername(name))[1] = auth.uid()::text);
create policy posts_files_delete on storage.objects for delete to authenticated
  using (bucket_id = 'posts' and ((storage.foldername(name))[1] = auth.uid()::text
    or public.has_permission('manage_announcements')));
