reset role;
set role authenticated;
set test.uid = '9a000000-0000-0000-0000-000000000001';
select create_solicitation('Diayanté test', '', null, null, null,
  '{"9a000000-0000-0000-0000-000000000003": 2000, "9a000000-0000-0000-0000-000000000004": 0}');
insert into campaigns (title, kind, amount) values ('Sass tous', 'sass', 500);
set test.uid = '9a000000-0000-0000-0000-000000000003';
do $$ begin
  assert (select due = 2000 and goal = 2000 from my_obligations() where title = 'Diayanté test');
  assert (select due = 1000 and goal = 3000 from my_obligations() where title = 'Sass parts');
end $$;
reset role;
set test.uid = '';
\echo 'TESTS DIAYANTE OK'
