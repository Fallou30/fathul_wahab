-- Page « Le dahira » : sections et albums (photos, vidéos, audios), gérés par les admins.
create table public.about_sections (
  id uuid primary key default gen_random_uuid(),
  title text not null check (length(trim(title)) > 1),
  body text not null default '',
  public boolean not null default false,
  position int not null default 100,
  created_at timestamptz not null default now()
);
create table public.about_media (
  id uuid primary key default gen_random_uuid(),
  section_id uuid not null references public.about_sections (id) on delete cascade,
  path text not null,
  name text not null,
  caption text not null default ''
);
alter table public.about_sections enable row level security;
alter table public.about_media enable row level security;
create policy about_public on public.about_sections for select to anon using (public);
create policy about_read on public.about_sections for select to authenticated using (public or is_accepted());
create policy about_manage on public.about_sections for all to authenticated using (is_admin()) with check (is_admin());
create policy media_public on public.about_media for select to anon, authenticated
  using (exists (select 1 from about_sections s where s.id = section_id));
create policy media_manage on public.about_media for all to authenticated using (is_admin()) with check (is_admin());
grant select on public.about_sections, public.about_media to anon;
grant select, insert, update, delete on public.about_sections, public.about_media to authenticated;

do $$ begin
  if to_regclass('storage.objects') is not null then
    insert into storage.buckets (id, name, public, file_size_limit) values ('about', 'about', false, 52428800)
    on conflict (id) do nothing;
    create policy about_files_read on storage.objects for select to anon, authenticated
      using (bucket_id = 'about' and exists (select 1 from public.about_media m where m.path = objects.name));
    create policy about_files_manage on storage.objects for all to authenticated
      using (bucket_id = 'about' and public.is_admin())
      with check (bucket_id = 'about' and public.is_admin());
  end if;
end $$;

insert into public.about_sections (title, body, public, position) values
('Dahira Fathoul Wahab de Pire', E'Fondé en 2004, notre dahira a eu l’honneur de recevoir de Serigne Saliou son nom : Fathoul Wahab (فتح الوهاب), « l’ouverture accordée par Al-Wahhab », Celui qui donne sans compter.\n\nNous servons notre guide, Cheikh Ahmadou Bamba Khadimou Rassoul (Serigne Touba), en suivant l’exemple de Mame Cheikh Ibrahima Fall : dévouement, discipline, courage et travail.\n\nNotre dahira n’est pas un lieu de divertissement mais une école de spiritualité, d’éducation et de formation du disciple. Foi, travail, discipline, solidarité et respect guident notre engagement.\n\nLa foi dans le cœur, le travail dans les actes et le service sur la voie de Khadimou Rassoul.', true, 1),
('Notre jeudi', E'Chaque jeudi, chez un membre, après la prière de Takussan (Asr). La sonorisation, installée à l’avance, diffuse les khassidas de Serigne Touba.\n\n1. 18 h : Kourel 2, jusqu’à l’approche de la prière de Timis (Maghrib).\n2. Prière, puis Kourel 1.\n3. Prière de Guéwé (Icha), puis fin du Kourel 1.\n4. Waxtaan (causerie) de la commission culturelle sur un thème.\n5. Annonces et remerciements à l’hôte.', true, 2),
('Nos grands rendez-vous', E'Thiant du 20e jour du Ramadan : il célèbre la rencontre de Cheikh Ahmadou Bamba et de Cheikh Ibrahima Fall, et l’allégeance de ce dernier, tournant de l’histoire du mouridisme.\n\nLaylatoul Qadr : sa date varie selon le jour où le jeûne a commencé.\n\nGamou : célébré avec Miftahoul Khouyour (Santhie), Nourou Darayni et d’autres membres de Nouroul Mahahidi, chez Serigne Moustapha Guèye Khassida.', true, 3),
('Fédération Safinatoul Amane', E'Notre dahira est membre de la fédération des dahiras de Pire, Safinatoul Amane, fondée en 2014 et baptisée par Serigne Sidi Mokhtar Mbacké. Elle réunit plus de 14 dahiras mourides, qui se retrouvent chaque mois chez l’un d’eux.', true, 4);
