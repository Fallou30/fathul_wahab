-- Suite de phase2c : 1 super admin, 3 Modou (dieuwrigne), 4 Fatou (responsable Cellule F).
set role authenticated;

set test.uid = '00000000-0000-0000-0000-000000000001';
insert into categories (name) values ('Jeunes');
insert into category_members select id, '00000000-0000-0000-0000-000000000004' from categories;

-- Une tâche est attribuée à une catégorie, faite, puis validée
select create_task('Préparer les nattes', '', 'normal', current_date + 1, 'category',
                   (select id from categories));
set test.uid = '00000000-0000-0000-0000-000000000004';
do $$ begin
  assert (select count(*) from tasks) = 1 and (select count(*) from task_assignees) = 1;
  assert (select count(*) from notifications where kind = 'task') = 1;
end $$;
select expect_denied($q$ select set_task_status((select id from tasks), auth.uid(), 'validated') $q$);
select expect_denied($q$ select create_task('x y', '', 'normal', null, 'category',
  (select id from categories)) $q$);
select expect_denied($q$ insert into categories (name) values ('Autre') $q$);
select set_task_status((select id from tasks), auth.uid(), 'done');
set test.uid = '00000000-0000-0000-0000-000000000001';
select set_task_status((select id from tasks), '00000000-0000-0000-0000-000000000004', 'validated');
set test.uid = '00000000-0000-0000-0000-000000000004';
do $$ begin
  assert (select status from task_assignees) = 'validated';
  assert (select count(*) from notifications where kind = 'task_validated') = 1;
end $$;
select expect_denied($q$ select set_task_status((select id from tasks), auth.uid(), 'todo') $q$);

-- La responsable de cellule confie une tâche à sa cellule et pointe ses présences
select create_task('Tâche de cellule', '', 'high', current_date + 1, 'cell',
                   (select id from cells where name = 'Cellule F'));
insert into attendance values (date_trunc('week', current_date)::date + 3, auth.uid(), true);
select expect_denied($q$ insert into attendance values (date_trunc('week', current_date)::date + 3,
  '00000000-0000-0000-0000-000000000003', true) $q$);
select expect_denied($q$ insert into attendance values (date_trunc('week', current_date)::date + 2,
  auth.uid(), true) $q$);
do $$ begin assert (select count(*) from attendance_members()) = 1; end $$;

reset role;
select run_task_reminders();
select run_task_reminders();
do $$ begin assert (select count(*) from notifications where kind = 'task_due') = 1; end $$;
\echo 'TESTS PHASE 3 OK'
