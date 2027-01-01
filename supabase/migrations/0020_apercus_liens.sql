-- Aperçu des liens (description et image). À exécuter après 0019, une seule fois.
alter table public.posts
  add column link_text text not null default '',
  add column link_image text not null default ''
    check (link_image = '' or link_image like 'https://%');
alter table public.channels
  add column link_text text not null default '',
  add column link_image text not null default ''
    check (link_image = '' or link_image like 'https://%');
grant update (link_text, link_image) on public.posts, public.channels to authenticated;
