-- À exécuter une fois dans Supabase (SQL Editor), après 0009 : photos des membres.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avatars', 'avatars', false, 2097152, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;
create policy avatars_read on storage.objects for select to authenticated
  using (bucket_id = 'avatars'
    and ((storage.foldername(name))[1] = auth.uid()::text or public.is_accepted()));
create policy avatars_add on storage.objects for insert to authenticated
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);
