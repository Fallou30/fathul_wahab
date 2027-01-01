reset role;
set role authenticated;
set test.uid = '60000000-0000-0000-0000-000000000001';
insert into posts (file_path, file_name) values ('a/b.jpg', 'b.jpg');
insert into posts (body) values ('سلام');
do $$ begin
  insert into posts (body) values ('');
  raise exception 'publication vide acceptée';
exception when check_violation then null;
end $$;
reset role;
set test.uid = '';
\echo 'TESTS PUBLICATIONS FICHIERS OK'
