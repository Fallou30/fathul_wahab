reset role;
insert into auth.users (id, email, raw_user_meta_data)
select ('9a000000-0000-0000-0000-00000000000' || n)::uuid, 'part' || n || '@x.sn',
  jsonb_build_object('full_name', 'Part ' || n, 'phone', '+22177000008' || n,
                     'neighbourhood', 'A', 'consent', 'true')
from generate_series(1, 4) n;
update profiles set status = 'accepted' where id::text like '9a000000%';
update profiles set duties = array['treasurer'] where id = '9a000000-0000-0000-0000-000000000001';
insert into categories (id, name) values ('9b000000-0000-0000-0000-000000000001', 'Parts test');
insert into category_members (category_id, member_id)
select '9b000000-0000-0000-0000-000000000001', ('9a000000-0000-0000-0000-00000000000' || n)::uuid
from generate_series(2, 4) n;

set role authenticated;
set test.uid = '9a000000-0000-0000-0000-000000000001';
select create_category_sass('Sass parts', '', 'event', '', null, null, null,
  '{"9b000000-0000-0000-0000-000000000001": 1000}');
set test.uid = '9a000000-0000-0000-0000-000000000002';
do $$ begin
  assert (select amount = 1000 and expected = 3 from campaign_summary() where title = 'Sass parts');
end $$;
set test.uid = '9a000000-0000-0000-0000-000000000001';
do $$ begin
  perform record_payment(gen_random_uuid(), '9a000000-0000-0000-0000-000000000001',
    (select id from campaigns where title = 'Sass parts'), 100, 'cash');
  raise exception 'paiement sans part accepté';
exception when raise_exception then
  if sqlerrm <> 'not_allowed' then raise; end if;
end $$;
reset role;
set test.uid = '';
\echo 'TESTS PARTS PAR CATEGORIE OK'
