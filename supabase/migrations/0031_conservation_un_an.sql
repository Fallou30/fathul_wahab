-- Annonces et publications gardées un an. Les paiements, dépenses et collectes ne sont jamais effacés.

-- Fichiers à retirer du stockage : la base ne peut pas les effacer elle-même.
create table public.file_trash (
  bucket text not null,
  path text not null,
  primary key (bucket, path)
);
alter table public.file_trash enable row level security;
create policy trash_read on public.file_trash for select to authenticated
  using (public.has_permission('manage_announcements'));
create policy trash_done on public.file_trash for delete to authenticated
  using (public.has_permission('manage_announcements'));
grant select, delete on public.file_trash to authenticated;

create function public.trash_announcement() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  -- Le même fichier peut servir à plusieurs annonces répétées.
  insert into file_trash select 'attachments', old.attachment_path
  where old.attachment_path is not null and not exists
    (select 1 from announcements where attachment_path = old.attachment_path)
  on conflict do nothing;
  insert into file_trash select 'voices', path from voice_clips where key = 'ann:' || old.id
  on conflict do nothing;
  delete from voice_clips where key = 'ann:' || old.id;
  return old;
end $$;
create trigger trash_announcement after delete on public.announcements
  for each row execute function public.trash_announcement();

create function public.trash_post() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into file_trash select 'posts', old.file_path
  where old.file_path is not null and not exists
    (select 1 from posts where file_path = old.file_path)
  on conflict do nothing;
  return old;
end $$;
create trigger trash_post after delete on public.posts
  for each row execute function public.trash_post();

create or replace function public.tidy() returns void
language sql security definer set search_path = public as $$
  delete from notifications where created_at < now() - interval '90 days' and is_accepted();
  delete from announcements where is_accepted() and created_at < now() - interval '1 year'
    and (event_at is null or event_at < now() - interval '1 year');
  -- Une publication sans date de fin est voulue permanente : on la garde.
  delete from posts where is_accepted() and created_at < now() - interval '1 year'
    and expires_at < now();
$$;

do $$ begin
  if to_regclass('storage.objects') is not null then
    create policy trash_files_read on storage.objects for select to authenticated
      using (public.has_permission('manage_announcements') and exists
        (select 1 from public.file_trash t where t.bucket = bucket_id and t.path = objects.name));
    create policy trash_files_delete on storage.objects for delete to authenticated
      using (public.has_permission('manage_announcements') and exists
        (select 1 from public.file_trash t where t.bucket = bucket_id and t.path = objects.name));
  end if;
end $$;
