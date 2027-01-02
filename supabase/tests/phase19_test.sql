reset role;
set role authenticated;
set test.uid = '00000000-0000-0000-0000-000000000001';
do $$
declare y int := extract(year from current_date)::int + 4; d date; other date;
begin
  select day into d from planning(y) where not skipped order by day limit 1;
  other := d + 1;
  perform postpone_dahira(d, other);
  assert is_dahira(other) and not is_dahira(d);
  perform cancel_dahira(other);
  assert not is_dahira(other);
  perform tidy();
end $$;
select expect_denied($q$ select delete_planning(extract(year from current_date)::int) $q$);
reset role;
set test.uid = '';
\echo 'TESTS REPORTS OK'
