-- Publications (khassida, chants, vidéos, douas, conférences, évènements) et canaux du dahira.
create table public.posts (
  id uuid primary key default gen_random_uuid(),
  kind text not null check (kind in ('event','khassida','chant','video','dua','conference')),
  title text not null check (length(trim(title)) > 1),
  body text not null default '',
  link text not null default '' check (link = '' or link like 'https://%'),
  public boolean not null default false,
  author_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now()
);
create table public.channels (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(trim(name)) > 1),
  url text not null check (url like 'https://%')
);
alter table public.posts enable row level security;
alter table public.channels enable row level security;

-- Bureau des annonces, dieuwrigne, ou responsables de la commission culturelle.
create function public.can_post() returns boolean
language sql stable security definer set search_path = public as $$
  select is_accepted() and (has_permission('manage_announcements') or has_duty('dieuwrigne')
    or exists (select 1 from commission_members m join commissions c on c.id = m.commission_id
      where m.member_id = auth.uid() and m.role in ('head','deputy') and c.name ilike '%cultur%'))
$$;

create policy posts_public on public.posts for select to anon using (public);
create policy posts_read on public.posts for select to authenticated using (public or is_accepted());
create policy posts_add on public.posts for insert to authenticated
  with check (can_post() and author_id = auth.uid());
create policy posts_delete on public.posts for delete to authenticated
  using (can_post() and (author_id = auth.uid() or has_permission('manage_announcements')));
create policy channels_read on public.channels for select to anon, authenticated using (true);
create policy channels_manage on public.channels for all to authenticated
  using (has_permission('manage_announcements'))
  with check (has_permission('manage_announcements'));
grant select on public.posts, public.channels to anon;
grant select, insert, delete on public.posts, public.channels to authenticated;
