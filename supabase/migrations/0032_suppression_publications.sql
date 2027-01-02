-- L'auteur et tous les admins peuvent supprimer une publication.
drop policy posts_delete on public.posts;
create policy posts_delete on public.posts for delete to authenticated
  using (is_accepted() and (author_id = auth.uid() or is_admin()));

do $$ begin
  if to_regclass('storage.objects') is not null then
    drop policy if exists posts_files_delete on storage.objects;
    create policy posts_files_delete on storage.objects for delete to authenticated
      using (bucket_id = 'posts' and ((storage.foldername(name))[1] = auth.uid()::text
        or public.is_admin()));
  end if;
end $$;
