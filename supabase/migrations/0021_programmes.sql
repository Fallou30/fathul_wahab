-- Programmes annuels et remplacement du fichier d'une publication.
-- À exécuter après 0020, une seule fois.
create table public.programs (
  id uuid primary key default gen_random_uuid(),
  name_fr text not null check (length(trim(name_fr)) > 1),
  name_ar text not null default '',
  name_wo text not null default '',
  -- Quand, dans l'année (calendrier musulman le plus souvent).
  period_fr text not null default '',
  period_ar text not null default '',
  period_wo text not null default '',
  day date, -- la date de cette année, quand elle est connue
  image_path text,
  rank bigint generated always as identity
);
alter table public.programs enable row level security;
create policy programs_read on public.programs for select to authenticated using (is_accepted());
create policy programs_manage on public.programs for all to authenticated
  using (can_post()) with check (can_post());
grant select, insert, update, delete on public.programs to authenticated;

insert into public.programs (name_fr, name_ar, name_wo, period_fr, period_ar, period_wo) values
  ('Thiant du 20e jour du Ramadan', 'ثيانت اليوم العشرين من رمضان',
   'Thiant ñaar-fukki fanu koor gi', '20 Ramadan', '20 رمضان', '20 fan ci koor'),
  ('Laylatoul Qadr', 'ليلة القدر', 'Laylatul Qadr', 'Ramadan', 'رمضان', 'Weeru koor'),
  ('Gamou (Mawlid)', 'المولد النبوي الشريف', 'Gàmmu', '12 Rabi al-awwal', '12 ربيع الأول',
   '12 fan ci weeru Gàmmu');

grant update (file_path, file_name) on public.posts to authenticated;

-- Fichiers (le stockage n'existe pas dans la base de test).
do $$ begin
  if to_regclass('storage.objects') is null then return; end if;
  insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
  values ('programs', 'programs', false, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
  on conflict (id) do nothing;
  create policy programs_files_read on storage.objects for select to authenticated
    using (bucket_id = 'programs' and public.is_accepted());
  create policy programs_files_add on storage.objects for insert to authenticated
    with check (bucket_id = 'programs' and public.can_post());
  create policy programs_files_delete on storage.objects for delete to authenticated
    using (bucket_id = 'programs' and public.can_post());
  -- Pour effacer l'ancien fichier d'une publication remplacé par un autre.
  create policy posts_files_own on storage.objects for select to authenticated
    using (bucket_id = 'posts' and ((storage.foldername(name))[1] = auth.uid()::text
      or public.has_permission('manage_announcements')));
end $$;
