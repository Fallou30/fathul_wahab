-- Échanges : qui est prévenu, qui peut annuler ou refuser.
reset role;
insert into auth.users (id, email, raw_user_meta_data) values
  ('80000000-0000-0000-0000-000000000001', 'sw-org@x.sn',
   '{"full_name":"Organisateur","phone":"+221770000081","neighbourhood":"A","consent":"true"}'),
  ('80000000-0000-0000-0000-000000000002', 'sw-hote@x.sn',
   '{"full_name":"Hote","phone":"+221770000082","neighbourhood":"A","consent":"true"}');
update profiles set status = 'accepted' where id::text like '80000000%';
update profiles set permissions = array['manage_planning']
  where id = '80000000-0000-0000-0000-000000000001';
insert into hosting (day, host_id, published)
  values ('2090-01-05', '80000000-0000-0000-0000-000000000002', true);

create function pg_temp.got(who int, k text) returns bigint language sql as $$
  select count(*) from public.notifications
  where kind = k and member_id = ('80000000-0000-0000-0000-00000000000' || who)::uuid
$$;

set test.uid = '80000000-0000-0000-0000-000000000002';
select respond_hosting('2090-01-05', true);
do $$ begin assert pg_temp.got(1, 'swap_request') = 1, 'organisateur non prévenu'; end $$;
select cancel_swap('2090-01-05');
do $$ begin
  assert pg_temp.got(1, 'swap_request') = 0;
  assert pg_temp.got(2, 'swap_refused') = 0;
end $$;

select respond_hosting('2090-01-05', true);
set test.uid = '80000000-0000-0000-0000-000000000001';
select cancel_swap('2090-01-05');
do $$ begin assert pg_temp.got(2, 'swap_refused') = 1, 'refus non signalé'; end $$;

set test.uid = '80000000-0000-0000-0000-000000000002';
select respond_hosting('2090-01-05', true);
set test.uid = '80000000-0000-0000-0000-000000000001';
select set_host('2090-01-05', '80000000-0000-0000-0000-000000000001');
do $$ begin
  assert pg_temp.got(2, 'swap_done') = 1, 'réponse non signalée';
  assert pg_temp.got(1, 'swap_request') = 0;
end $$;
delete from hosting where day = '2090-01-05';
set test.uid = '';
\echo 'TESTS ECHANGES OK'
