-- Titres des liens et noms des chaînes.
reset role;
insert into auth.users (id, email, raw_user_meta_data) values
  ('a0000000-0000-0000-0000-000000000001', 't-admin@x.sn',
   '{"full_name":"Titre Admin","phone":"+221770000101","neighbourhood":"A","consent":"true"}'),
  ('a0000000-0000-0000-0000-000000000002', 't-membre@x.sn',
   '{"full_name":"Titre Membre","phone":"+221770000102","neighbourhood":"A","consent":"true"}');
update profiles set status = 'accepted' where id::text like 'a0000000%';
update profiles set permissions = array['manage_announcements']
  where id = 'a0000000-0000-0000-0000-000000000001';

set role authenticated;
set test.uid = 'a0000000-0000-0000-0000-000000000001';
insert into posts (link) values ('https://exemple.sn/titre');
update posts set title = 'Kourel 1' where link = 'https://exemple.sn/titre';
insert into channels (name, url) values ('t.me', 'https://t.me/titre');
update channels set name = 'Canal Telegram Kourel 1' where url = 'https://t.me/titre';

set test.uid = 'a0000000-0000-0000-0000-000000000002';
update posts set title = 'pirate' where link = 'https://exemple.sn/titre';
update channels set name = 'pirate' where url = 'https://t.me/titre';
do $$ begin
  assert (select title = 'Kourel 1' from posts where link = 'https://exemple.sn/titre');
  assert (select name = 'Canal Telegram Kourel 1' from channels where url = 'https://t.me/titre');
end $$;
reset role;
set test.uid = '';
\echo 'TESTS TITRES OK'
