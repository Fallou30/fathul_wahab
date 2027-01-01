-- Publications : qui lit, qui publie.
reset role;
insert into auth.users (id, email, raw_user_meta_data) values
  ('60000000-0000-0000-0000-000000000001', 'pub-admin@x.sn',
   '{"full_name":"Pub Admin","phone":"+221770000061","neighbourhood":"A","consent":"true"}'),
  ('60000000-0000-0000-0000-000000000002', 'pub-membre@x.sn',
   '{"full_name":"Pub Membre","phone":"+221770000062","neighbourhood":"A","consent":"true"}');
update profiles set status = 'accepted' where id::text like '60000000%';
update profiles set permissions = array['manage_announcements']
  where id = '60000000-0000-0000-0000-000000000001';

set role authenticated;
set test.uid = '60000000-0000-0000-0000-000000000001';
insert into posts (kind, title, public) values ('video', 'Publique', true);
insert into posts (kind, title) values ('dua', 'Interne');
insert into channels (name, url) values ('Chaîne', 'https://exemple.sn');

set test.uid = '60000000-0000-0000-0000-000000000002';
do $$ begin assert (select count(*) = 2 from posts); end $$;
do $$ begin
  insert into posts (kind, title) values ('video', 'Refus');
  raise exception 'un simple membre a publié';
exception when insufficient_privilege then null;
end $$;
delete from posts;
do $$ begin assert (select count(*) = 2 from posts); end $$;

reset role;
set test.uid = '';
set role anon;
do $$ begin
  assert (select count(*) = 1 from posts), 'le visiteur ne voit que le public';
  assert (select count(*) = 1 from channels);
end $$;
reset role;
\echo 'TESTS PUBLICATIONS OK'
