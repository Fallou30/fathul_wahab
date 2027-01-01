-- Programmes annuels.
reset role;
insert into auth.users (id, email, raw_user_meta_data) values
  ('c0000000-0000-0000-0000-000000000001', 'p-admin@x.sn',
   '{"full_name":"Programme Admin","phone":"+221770000121","neighbourhood":"A","consent":"true"}'),
  ('c0000000-0000-0000-0000-000000000002', 'p-membre@x.sn',
   '{"full_name":"Programme Membre","phone":"+221770000122","neighbourhood":"A","consent":"true"}');
update profiles set status = 'accepted' where id::text like 'c0000000%';
update profiles set permissions = array['manage_announcements']
  where id = 'c0000000-0000-0000-0000-000000000001';

set role authenticated;
set test.uid = 'c0000000-0000-0000-0000-000000000001';
insert into programs (name_fr, day) values ('Programme test', current_date);
update programs set day = current_date + 1 where name_fr = 'Programme test';
insert into posts (body) values ('fichier à remplacer');
update posts set file_path = 'c/1.jpg', file_name = '1.jpg' where body = 'fichier à remplacer';

set test.uid = 'c0000000-0000-0000-0000-000000000002';
update programs set name_fr = 'pirate' where name_fr = 'Programme test';
delete from programs where name_fr = 'Programme test';
do $$ begin
  assert (select count(*) from programs) = 4, 'lecture par un membre';
  assert (select day = current_date + 1 from programs where name_fr = 'Programme test');
  assert (select file_path = 'c/1.jpg' from posts where body = 'fichier à remplacer');
  begin
    insert into programs (name_fr) values ('interdit');
    assert false, 'un membre ne crée pas de programme';
  exception when insufficient_privilege then null;
  end;
end $$;
reset role;
set test.uid = '';
\echo 'TESTS PROGRAMMES OK'
