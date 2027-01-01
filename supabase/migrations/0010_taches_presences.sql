-- Phase 3 : catégories de membres, tâches, présences du jeudi. À exécuter après 0009, une seule fois.

alter table public.profiles drop constraint profiles_permissions_check;
alter table public.profiles add constraint profiles_permissions_check check (permissions <@ array[
  'manage_members', 'manage_commissions', 'manage_announcements', 'manage_planning', 'manage_tasks']);

-- ===== Catégories (hommes, femmes, jeunes ou autres) =====
create table public.categories (
  id uuid primary key default gen_random_uuid(),
  name text not null unique check (length(trim(name)) > 1)
);
create table public.category_members (
  category_id uuid references public.categories (id) on delete cascade,
  member_id uuid references public.profiles (id) on delete cascade,
  primary key (category_id, member_id)
);
alter table public.categories enable row level security;
alter table public.category_members enable row level security;
revoke all on public.categories, public.category_members from anon, authenticated;
grant select, insert, update, delete on public.categories, public.category_members to authenticated;
create policy categories_read on public.categories for select to authenticated
  using (public.is_accepted());
create policy categories_write on public.categories for all to authenticated
  using (public.has_permission('manage_members')) with check (public.has_permission('manage_members'));
create policy catm_read on public.category_members for select to authenticated
  using (public.is_accepted());
create policy catm_write on public.category_members for all to authenticated
  using (public.has_permission('manage_members')) with check (public.has_permission('manage_members'));

-- ===== Tâches =====
create table public.tasks (
  id uuid primary key default gen_random_uuid(),
  title text not null check (length(trim(title)) > 1),
  details text not null default '',
  priority text not null default 'normal' check (priority in ('low', 'normal', 'high')),
  due date,
  created_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now()
);
create table public.task_assignees (
  task_id uuid references public.tasks (id) on delete cascade,
  member_id uuid references public.profiles (id) on delete cascade,
  status text not null default 'todo' check (status in ('todo', 'doing', 'done', 'validated')),
  primary key (task_id, member_id)
);

create function public.manages_tasks() returns boolean
language sql stable security definer set search_path = public as $$
  select has_permission('manage_tasks') or has_duty('dieuwrigne')
$$;

-- Suivre et valider : la personne qui a donné la tâche, ou un responsable des tâches.
create function public.supervises_task(t uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select is_accepted() and (manages_tasks()
    or exists (select 1 from tasks where id = t and created_by = auth.uid()))
$$;

create function public.is_assigned(t uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select is_accepted() and exists (
    select 1 from task_assignees where task_id = t and member_id = auth.uid())
$$;

alter table public.tasks enable row level security;
alter table public.task_assignees enable row level security;
revoke all on public.tasks, public.task_assignees from anon, authenticated;
grant select, delete on public.tasks to authenticated;
grant select on public.task_assignees to authenticated;
create policy tasks_read on public.tasks for select to authenticated
  using (public.supervises_task(id) or public.is_assigned(id));
create policy tasks_delete on public.tasks for delete to authenticated
  using (public.supervises_task(id));
create policy assignees_read on public.task_assignees for select to authenticated
  using ((member_id = auth.uid() and public.is_accepted()) or public.supervises_task(task_id));

-- Destinataire : member, cell, category ou commission. Chacun reçoit sa propre ligne à cocher.
create function public.create_task(title text, details text, priority text, due date,
                                   target_kind text, target uuid) returns uuid
language plpgsql security definer set search_path = public as $$
declare new_id uuid; people uuid[]; allowed boolean;
begin
  allowed := manages_tasks();
  if not allowed and is_accepted() then
    allowed := case target_kind
      when 'commission' then is_commission_head(target)
      when 'cell' then exists (select 1 from cells c where c.id = target and c.leader_id = auth.uid())
      when 'member' then exists (
          select 1 from profiles p join cells c on c.id = p.cell_id
          where p.id = target and c.leader_id = auth.uid())
        or exists (select 1 from commission_members m
          where m.member_id = target and is_commission_head(m.commission_id))
      else false end;
  end if;
  if not coalesce(allowed, false) then raise exception 'not_allowed'; end if;

  select coalesce(array_agg(p.id), '{}') into people from profiles p
  where p.status = 'accepted' and case target_kind
    when 'member' then p.id = target
    when 'cell' then p.cell_id = target
    when 'category' then exists (select 1 from category_members m
      where m.category_id = target and m.member_id = p.id)
    when 'commission' then exists (select 1 from commission_members m
      where m.commission_id = target and m.member_id = p.id)
    else false end;
  if cardinality(people) = 0 then raise exception 'nobody'; end if;

  insert into tasks (title, details, priority, due, created_by)
  values (create_task.title, coalesce(create_task.details, ''), create_task.priority,
          create_task.due, auth.uid())
  returning id into new_id;
  insert into task_assignees (task_id, member_id) select new_id, unnest(people);
  insert into notifications (member_id, kind, data)
  select m, 'task', jsonb_build_object('title_fr', create_task.title)
  from unnest(people) m where m <> auth.uid();
  return new_id;
end $$;

-- Le membre avance sa tâche ; seule la personne qui suit peut valider ou rouvrir après validation.
create function public.set_task_status(task uuid, member uuid, new_status text) returns void
language plpgsql security definer set search_path = public as $$
declare current text; name text; owner uuid; boss boolean := supervises_task(task);
begin
  select a.status into current from task_assignees a where a.task_id = task and a.member_id = member;
  if not found then raise exception 'not_allowed'; end if;
  if not boss and not (member = auth.uid() and is_accepted()
      and current <> 'validated' and new_status <> 'validated') then
    raise exception 'not_allowed';
  end if;
  update task_assignees set status = new_status where task_id = task and member_id = member;
  select t.title, t.created_by into name, owner from tasks t where t.id = task;
  if new_status = 'done' and current <> 'done' and owner <> auth.uid() then
    insert into notifications (member_id, kind, data)
    values (owner, 'task_done', jsonb_build_object('title_fr', name));
  elsif new_status = 'validated' and current <> 'validated' and member <> auth.uid() then
    insert into notifications (member_id, kind, data)
    values (member, 'task_validated', jsonb_build_object('title_fr', name));
  end if;
end $$;

-- La veille de l'échéance.
create function public.run_task_reminders(today date default current_date) returns void
language sql security definer set search_path = public as $$
  insert into notifications (member_id, kind, data, dedupe)
  select a.member_id, 'task_due', jsonb_build_object('title_fr', t.title),
         'task:' || t.id || ':' || t.due
  from tasks t join task_assignees a on a.task_id = t.id
  where t.due = today + 1 and a.status in ('todo', 'doing')
  on conflict (member_id, dedupe) do nothing
$$;
do $$ begin
  if exists (select 1 from pg_namespace where nspname = 'cron') then
    perform cron.schedule('fw-taches', '0 9 * * *', 'select public.run_task_reminders()');
  end if;
end $$;

-- ===== Présences au dahira du jeudi =====
create table public.attendance (
  day date not null check (extract(isodow from day) = 4),
  member_id uuid not null references public.profiles (id) on delete cascade,
  present boolean not null,
  primary key (day, member_id)
);

-- Le responsable de cellule pour sa cellule ; dieuwrigne et administrateurs des membres pour tous.
create function public.can_mark(m uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select is_accepted() and (has_permission('manage_members') or has_duty('dieuwrigne')
    or exists (select 1 from profiles p join cells c on c.id = p.cell_id
               where p.id = m and c.leader_id = auth.uid()))
$$;

alter table public.attendance enable row level security;
revoke all on public.attendance from anon, authenticated;
grant select, insert, update on public.attendance to authenticated;
create policy attendance_read on public.attendance for select to authenticated
  using ((member_id = auth.uid() and public.is_accepted()) or public.can_mark(member_id));
create policy attendance_add on public.attendance for insert to authenticated
  with check (public.can_mark(member_id));
create policy attendance_change on public.attendance for update to authenticated
  using (public.can_mark(member_id)) with check (public.can_mark(member_id));

-- La liste des membres qu'on peut pointer, avec le téléphone pour prendre des nouvelles.
create function public.attendance_members()
returns table (id uuid, full_name text, phone text, cell_name text)
language sql stable security definer set search_path = public as $$
  select p.id, p.full_name, p.phone, coalesce(c.name, '')
  from profiles p left join cells c on c.id = p.cell_id
  where p.status = 'accepted' and public.can_mark(p.id)
  order by c.name nulls last, p.full_name
$$;

revoke execute on function
  public.manages_tasks(), public.supervises_task(uuid), public.is_assigned(uuid),
  public.create_task(text, text, text, date, text, uuid),
  public.set_task_status(uuid, uuid, text), public.run_task_reminders(date),
  public.can_mark(uuid), public.attendance_members() from public, anon, authenticated;
grant execute on function
  public.manages_tasks(), public.supervises_task(uuid), public.is_assigned(uuid),
  public.create_task(text, text, text, date, text, uuid),
  public.set_task_status(uuid, uuid, text), public.can_mark(uuid), public.attendance_members()
  to authenticated;
