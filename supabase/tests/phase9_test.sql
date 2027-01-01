-- Publications : durée et modification.
reset role;
insert into auth.users (id, email, raw_user_meta_data) values
  ('90000000-0000-0000-0000-000000000001', 'd-admin@x.sn',
   '{"full_name":"Duree Admin","phone":"+221770000091","neighbourhood":"A","consent":"true"}'),
  ('90000000-0000-0000-0000-000000000002', 'd-membre@x.sn',
   '{"full_name":"Duree Membre","phone":"+221770000092","neighbourhood":"A","consent":"true"}');
update profiles set status = 'accepted' where id::text like '90000000%';
update profiles set permissions = array['manage_announcements']
  where id = '90000000-0000-0000-0000-000000000001';

set role authenticated;
set test.uid = '90000000-0000-0000-0000-000000000001';
insert into posts (body) values ('duree-defaut');
insert into posts (body, expires_at) values ('duree-finie', now() - interval '1 minute');
update posts set body = 'duree-modifiee' where body = 'duree-defaut';
do $$ begin
  assert (select expires_at - created_at = interval '1 day' from posts where body = 'duree-modifiee');
end $$;

set test.uid = '90000000-0000-0000-0000-000000000002';
update posts set body = 'duree-pirate' where body = 'duree-modifiee';
do $$ begin
  assert (select count(*) = 1 from posts where body like 'duree-%'), 'publication finie visible';
  assert exists (select 1 from posts where body = 'duree-modifiee'), 'modifiée par un simple membre';
end $$;
reset role;
set test.uid = '';
\echo 'TESTS DUREE OK'
