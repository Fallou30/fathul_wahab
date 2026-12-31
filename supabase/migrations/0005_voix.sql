-- Messages vocaux : 'thursday', 'host_reminder'... pour les rappels, 'ann:<id>' pour une annonce.
create table public.voice_clips (
  key text primary key,
  path text not null,
  author_id uuid not null default auth.uid() references public.profiles (id) on delete cascade
);
alter table public.voice_clips enable row level security;

create function public.can_record(k text) returns boolean
language sql stable set search_path = public as $$
  select case when k like 'ann:%'
    then exists (select 1 from announcements a where 'ann:' || a.id = k and a.author_id = auth.uid())
    else has_permission('manage_announcements') or has_duty('dieuwrigne') end
$$;

create policy voice_read on public.voice_clips for select to authenticated using (
  is_accepted() and (key not like 'ann:%'
    or exists (select 1 from announcements a where 'ann:' || a.id = key)));
create policy voice_add on public.voice_clips for insert to authenticated
  with check (can_record(key) and author_id = auth.uid());
create policy voice_change on public.voice_clips for update to authenticated
  using (can_record(key)) with check (can_record(key) and author_id = auth.uid());
grant select, insert, update on public.voice_clips to authenticated;
