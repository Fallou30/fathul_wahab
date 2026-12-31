-- Rôles de chaque acteur et cellules. À exécuter APRÈS 0001, une seule fois.

create table public.cells (
  id uuid primary key default gen_random_uuid(),
  name text not null unique check (length(trim(name)) > 1),
  leader_id uuid references public.profiles (id) on delete set null
);

alter table public.profiles
  add column cell_id uuid references public.cells (id) on delete set null,
  add column duties text[] not null default '{}'
    check (duties <@ array['dieuwrigne', 'treasurer', 'collector', 'auditor']);

create function public.has_duty(d text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles
    where id = auth.uid() and status = 'accepted' and d = any (duties))
$$;

create function public.set_duties(member uuid, new_duties text[])
returns void language plpgsql security definer set search_path = public as $$
begin
  if not is_super_admin() then raise exception 'not_allowed'; end if;
  update profiles set duties = coalesce(new_duties, '{}')
  where id = member and status = 'accepted';
  if not found then raise exception 'not_allowed'; end if;
  insert into journal (actor, action, target) values (auth.uid(), 'set_duties', member);
end $$;

create function public.set_cell(member uuid, cell uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not has_permission('manage_members') then raise exception 'not_allowed'; end if;
  update profiles set cell_id = cell where id = member and status = 'accepted';
  if not found then raise exception 'not_allowed'; end if;
  insert into journal (actor, action, target) values (auth.uid(), 'set_cell', member);
end $$;

-- Un responsable de cellule voit le téléphone des membres de SA cellule seulement.
create function public.my_cell_members()
returns table (id uuid, full_name text, phone text, neighbourhood text, cell_name text)
language sql stable security definer set search_path = public as $$
  select p.id, p.full_name, p.phone, p.neighbourhood, c.name
  from profiles p join cells c on c.id = p.cell_id
  where c.leader_id = auth.uid() and p.status = 'accepted' and public.is_accepted()
  order by c.name, p.full_name
$$;

alter table public.cells enable row level security;
revoke all on public.cells from anon, authenticated;
grant select, insert, update, delete on public.cells to authenticated;
create policy cells_read on public.cells for select to authenticated
  using (public.is_accepted());
create policy cells_write on public.cells for all to authenticated
  using (public.has_permission('manage_members'))
  with check (public.has_permission('manage_members'));

-- Le dieuwrigne du dahira consulte toutes les fiches, sans les modifier.
drop policy profiles_read on public.profiles;
create policy profiles_read on public.profiles for select to authenticated
  using (id = auth.uid() or public.has_permission('manage_members')
         or public.has_duty('dieuwrigne'));

revoke execute on function
  public.has_duty(text), public.set_duties(uuid, text[]), public.set_cell(uuid, uuid),
  public.my_cell_members() from public, anon;
grant execute on function
  public.has_duty(text), public.set_duties(uuid, text[]), public.set_cell(uuid, uuid),
  public.my_cell_members() to authenticated;
