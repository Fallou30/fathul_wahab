-- Image ou PDF joint à une annonce. À exécuter après 0005, une seule fois.
alter table public.announcements
  add column attachment_path text,
  add column attachment_name text;
