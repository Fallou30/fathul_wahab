reset role;
set role authenticated;
set test.uid = '9a000000-0000-0000-0000-000000000001';
insert into categories (name) values ('Catégorie du trésorier');
insert into voice_clips (key, path)
select 'campaign:' || id, 'x/y.m4a' from campaigns where title = 'Sass parts';
reset role;
set test.uid = '';
\echo 'TESTS VOCAL COLLECTE OK'
