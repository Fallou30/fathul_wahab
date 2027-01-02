-- Sections déplaçables, médias en haut ou en bas, légendes, place de Laylatoul Qadr.
alter table public.about_sections add column kind text not null default 'text'
  check (kind in ('text', 'qadr'));
alter table public.about_media add column top boolean not null default false;

-- Les légendes qui n'étaient que le nom du fichier sont retirées.
update public.about_media set caption = '' where caption = split_part(name, '.', 1);

-- Laylatoul Qadr juste après les programmes.
update public.about_sections set position = position * 10;
insert into public.about_sections (title, public, position, kind)
values ('Laylatoul Qadr', true, 35, 'qadr');
