reset role;
set role authenticated;
set test.uid = '9a000000-0000-0000-0000-000000000001';
insert into campaign_collectors
select id, '9b000000-0000-0000-0000-000000000001', '9a000000-0000-0000-0000-000000000002', '+221770000000'
from campaigns where title = 'Sass parts';

set test.uid = '9a000000-0000-0000-0000-000000000003';
select declare_payment(gen_random_uuid(), (select id from campaigns where title = 'Sass parts'),
  1000, 'wave', '', '9a000000-0000-0000-0000-000000000002');

set test.uid = '9a000000-0000-0000-0000-000000000002';
do $$ begin
  assert (select count(*) = 3 from my_sass_members());
  perform decide_payment((select id from payments
    where member_id = '9a000000-0000-0000-0000-000000000003'), true, '');
  assert (select paid = 1000 from my_sass_members()
          where member_id = '9a000000-0000-0000-0000-000000000003');
  assert notify_sass((select campaign_id from my_sass_members() limit 1), 'Rappel', true) = 1;
end $$;
insert into handovers (campaign_id, amount)
select campaign_id, 1000 from my_sass_members() limit 1;
reset role;
set test.uid = '';
\echo 'TESTS COLLECTEURS SASS OK'
