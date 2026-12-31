-- À exécuter une fois dans Supabase (SQL Editor), après 0006_pieces_jointes.sql.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('attachments', 'attachments', false, 5242880,
        array['image/jpeg', 'image/png', 'image/webp', 'application/pdf'])
on conflict (id) do nothing;
-- Un fichier n'est lisible que par ceux qui peuvent lire son annonce.
create policy attachments_read on storage.objects for select to authenticated
  using (bucket_id = 'attachments' and exists (
    select 1 from public.announcements a where a.attachment_path = objects.name));
create policy attachments_add on storage.objects for insert to authenticated
  with check (bucket_id = 'attachments' and public.is_accepted()
    and (storage.foldername(name))[1] = auth.uid()::text);
