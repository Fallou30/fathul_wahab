-- À exécuter une fois dans Supabase (SQL Editor), après 0005_voix.sql.
insert into storage.buckets (id, name, public, file_size_limit)
values ('voices', 'voices', false, 2097152) on conflict (id) do nothing;
create policy voices_read on storage.objects for select to authenticated
  using (bucket_id = 'voices' and exists (select 1 from public.voice_clips v where v.path = name));
create policy voices_add on storage.objects for insert to authenticated
  with check (bucket_id = 'voices' and public.is_accepted()
    and (storage.foldername(name))[1] = auth.uid()::text);
