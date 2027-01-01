-- Publications façon statut : fichier et légende, sans titre obligatoire.
alter table public.posts
  drop constraint posts_title_check,
  alter column title set default '',
  alter column kind set default 'event',
  add column file_path text,
  add column file_name text,
  add constraint posts_not_empty
    check (title <> '' or body <> '' or link <> '' or file_path is not null);
