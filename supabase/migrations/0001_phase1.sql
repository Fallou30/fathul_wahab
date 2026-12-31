-- Phase 1 : comptes, adhésions, rôles, commissions.
-- À exécuter une fois dans Supabase : SQL Editor > coller > Run.

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  email text not null,
  full_name text not null default '',
  phone text not null default '',
  neighbourhood text not null default '',
  status text not null default 'pending'
    check (status in ('pending', 'accepted', 'rejected', 'suspended')),
  rejection_reason text,
  is_super_admin boolean not null default false,
  admin_title text,
  permissions text[] not null default '{}'
    check (permissions <@ array['manage_members', 'manage_commissions']),
  consent_at timestamptz,
  created_at timestamptz not null default now()
);

create table public.commissions (
  id uuid primary key default gen_random_uuid(),
  name text not null unique check (length(trim(name)) > 1),
  created_at timestamptz not null default now()
);

create table public.commission_members (
  commission_id uuid not null references public.commissions (id) on delete cascade,
  member_id uuid not null references public.profiles (id) on delete cascade,
  role text not null default 'member' check (role in ('head', 'deputy', 'member')),
  primary key (commission_id, member_id)
);

create table public.journal (
  id bigint generated always as identity primary key,
  actor uuid,
  action text not null,
  target uuid,
  created_at timestamptz not null default now()
);

-- Fiche créée automatiquement à l'inscription. Seuls ces champs sont repris :
-- le statut et les droits ne peuvent jamais venir du téléphone.
create function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into profiles (id, email, full_name, phone, neighbourhood, consent_at)
  values (
    new.id,
    coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    coalesce(new.raw_user_meta_data ->> 'phone', ''),
    coalesce(new.raw_user_meta_data ->> 'neighbourhood', ''),
    case when new.raw_user_meta_data ->> 'consent' = 'true' then now() end
  );
  return new;
end $$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

create function public.is_accepted() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and status = 'accepted')
$$;

create function public.is_super_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles
    where id = auth.uid() and status = 'accepted' and is_super_admin)
$$;

create function public.has_permission(p text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles
    where id = auth.uid() and status = 'accepted'
      and (is_super_admin or p = any (permissions)))
$$;

create function public.is_commission_head(c uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select public.is_accepted() and exists (select 1 from commission_members
    where commission_id = c and member_id = auth.uid() and role in ('head', 'deputy'))
$$;

-- Annuaire sans téléphone ni e-mail, pour les membres acceptés.
create function public.member_directory()
returns table (id uuid, full_name text, neighbourhood text)
language sql stable security definer set search_path = public as $$
  select p.id, p.full_name, p.neighbourhood from profiles p
  where p.status = 'accepted' and public.is_accepted()
  order by p.full_name
$$;

create function public.decide_membership(member uuid, new_status text, reason text default null)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not has_permission('manage_members') then raise exception 'not_allowed'; end if;
  if new_status not in ('accepted', 'rejected', 'suspended') then raise exception 'bad_status'; end if;
  if member = auth.uid() then raise exception 'not_on_yourself'; end if;
  update profiles set status = new_status,
    rejection_reason = case when new_status = 'rejected' then reason end
  where id = member and (not is_super_admin or is_super_admin());
  if not found then raise exception 'not_allowed'; end if;
  insert into journal (actor, action, target) values (auth.uid(), 'membership:' || new_status, member);
end $$;

create function public.set_admin(member uuid, title text, perms text[])
returns void language plpgsql security definer set search_path = public as $$
begin
  if not is_super_admin() then raise exception 'not_allowed'; end if;
  update profiles set admin_title = nullif(trim(title), ''), permissions = coalesce(perms, '{}')
  where id = member and status = 'accepted';
  if not found then raise exception 'not_allowed'; end if;
  insert into journal (actor, action, target) values (auth.uid(), 'set_admin', member);
end $$;

alter table public.profiles enable row level security;
alter table public.commissions enable row level security;
alter table public.commission_members enable row level security;
alter table public.journal enable row level security;

revoke all on public.profiles, public.commissions, public.commission_members, public.journal
  from anon, authenticated;
grant select on public.profiles to authenticated;
grant update (full_name, phone, neighbourhood) on public.profiles to authenticated;
grant select, insert, update, delete on public.commissions, public.commission_members to authenticated;
grant select on public.journal to authenticated;

create policy profiles_read on public.profiles for select to authenticated
  using (id = auth.uid() or public.has_permission('manage_members'));
create policy profiles_update_self on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

create policy commissions_read on public.commissions for select to authenticated
  using (public.is_accepted());
create policy commissions_write on public.commissions for all to authenticated
  using (public.has_permission('manage_commissions'))
  with check (public.has_permission('manage_commissions'));

create policy cm_read on public.commission_members for select to authenticated
  using (public.is_accepted());
create policy cm_admin on public.commission_members for all to authenticated
  using (public.has_permission('manage_commissions'))
  with check (public.has_permission('manage_commissions'));
-- Un dieuwrigne ou adjoint ajoute et retire des membres simples de SA commission seulement.
create policy cm_head_add on public.commission_members for insert to authenticated
  with check (public.is_commission_head(commission_id) and role = 'member');
create policy cm_head_remove on public.commission_members for delete to authenticated
  using (public.is_commission_head(commission_id) and role = 'member');

create policy journal_read on public.journal for select to authenticated
  using (public.is_super_admin());

revoke execute on all functions in schema public from public, anon;
grant execute on function
  public.is_accepted(), public.is_super_admin(), public.has_permission(text),
  public.is_commission_head(uuid), public.member_directory(),
  public.decide_membership(uuid, text, text), public.set_admin(uuid, text, text[])
  to authenticated;

insert into public.commissions (name) values
  ('Culturelle'), ('Sociale'), ('Organisation'), ('Finances'), ('Communication');
