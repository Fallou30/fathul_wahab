reset role;
set role authenticated;
set test.uid = '00000000-0000-0000-0000-000000000001';
do $$
declare y int := extract(year from current_date)::int + 4; first int; second int;
begin
  first := generate_planning(y);
  second := generate_planning(y, 1);
  assert first = second and (select count(*) from planning(y)) = second;
end $$;
reset role;
set test.uid = '';
\echo 'TESTS PROPOSITIONS OK'
