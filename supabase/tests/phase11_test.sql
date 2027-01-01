-- Aperçus des liens.
reset role;
insert into auth.users (id, email, raw_user_meta_data) values
  ('b0000000-0000-0000-0000-000000000001', 'l-admin@x.sn',
   '{"full_name":"Lien Admin","phone":"+221770000111","neighbourhood":"A","consent":"true"}'),
  ('b0000000-0000-0000-0000-000000000002', 'l-membre@x.sn',
   '{"full_name":"Lien Membre","phone":"+221770000112","neighbourhood":"A","consent":"true"}');
update profiles set status = 'accepted' where id::text like 'b0000000%';
update profiles set permissions = array['manage_announcements']
  where id = 'b0000000-0000-0000-0000-000000000001';

set role authenticated;
set test.uid = 'b0000000-0000-0000-0000-000000000001';
insert into posts (link, link_text) values ('https://exemple.sn/apercu', 'Rencontre');
update posts set link_image = 'https://exemple.sn/a.jpg' where link = 'https://exemple.sn/apercu';
insert into channels (name, url) values ('Apercu', 'https://t.me/apercu');
update channels set link_text = 'Canal' where url = 'https://t.me/apercu';

set test.uid = 'b0000000-0000-0000-0000-000000000002';
update posts set link_text = 'pirate' where link = 'https://exemple.sn/apercu';
do $$ begin
  assert (select link_text = 'Rencontre' and link_image <> '' from posts
    where link = 'https://exemple.sn/apercu');
  assert (select link_text = 'Canal' from channels where url = 'https://t.me/apercu');
end $$;
reset role;
set test.uid = '';
\echo 'TESTS APERCUS OK'
