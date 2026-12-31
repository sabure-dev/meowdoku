-- Meowdoku Supabase Schema (Friends, Co-op/Versus Rooms, Leaderboard)
-- Enable Anonymous Sign-ins in Authentication -> Providers.

create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  friend_code text unique not null,
  nickname text not null default 'Игрок',
  avatar_skin_id text not null default 'cat',
  avatar_b64 text check (avatar_b64 is null or length(avatar_b64) <= 200000),
  frame_id text not null default 'gold',
  total_score integer not null default 0,
  completed_count integer not null default 0,
  daily_streak integer not null default 0,
  updated_at timestamptz not null default now()
);

create index if not exists idx_profiles_score on public.profiles (total_score desc);

create table if not exists public.friendships (
  user_id uuid not null references public.profiles (id) on delete cascade,
  friend_id uuid not null references public.profiles (id) on delete cascade,
  status text not null default 'pending' check (status in ('pending', 'accepted')),
  created_at timestamptz not null default now(),
  primary key (user_id, friend_id),
  check (user_id <> friend_id)
);

create index if not exists idx_friendships_friend on public.friendships (friend_id);

create table if not exists public.rooms (
  code text primary key,
  mode text not null check (mode in ('coop', 'versus')),
  host_id uuid not null references public.profiles (id) on delete cascade,
  puzzle_json jsonb not null,
  campaign_level_id integer,
  status text not null default 'waiting' check (status in ('waiting', 'playing', 'finished')),
  winner_id uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now()
);

create index if not exists idx_rooms_host on public.rooms (host_id);
create index if not exists idx_rooms_winner on public.rooms (winner_id);

create table if not exists public.room_players (
  room_code text not null references public.rooms (code) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  nickname text not null default 'Игрок',
  avatar_skin_id text not null default 'cat',
  frame_id text not null default 'gold',
  found_count integer not null default 0,
  mistakes integer not null default 0,
  elapsed_ms integer,
  finished boolean not null default false,
  joined_at timestamptz not null default now(),
  primary key (room_code, user_id)
);

create index if not exists idx_room_players_user on public.room_players (user_id);

-- Explicit Data API grants
grant select, insert, update on public.profiles to authenticated;
grant select, insert, update, delete on public.friendships to authenticated;
grant select, insert, update on public.rooms to authenticated;
grant select, insert, update on public.room_players to authenticated;

-- Enable Row Level Security
alter table public.profiles enable row level security;
alter table public.friendships enable row level security;
alter table public.rooms enable row level security;
alter table public.room_players enable row level security;

-- Profiles policies
drop policy if exists "profiles_select_all" on public.profiles;
create policy "profiles_select_all" on public.profiles
  for select to authenticated using (true);

drop policy if exists "profiles_insert_own" on public.profiles;
create policy "profiles_insert_own" on public.profiles
  for insert to authenticated
  with check ((select auth.uid()) = id);

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own" on public.profiles
  for update to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

-- Friendships policies
drop policy if exists "friendships_select_own" on public.friendships;
create policy "friendships_select_own" on public.friendships
  for select to authenticated
  using ((select auth.uid()) = user_id or (select auth.uid()) = friend_id);

drop policy if exists "friendships_insert_own" on public.friendships;
create policy "friendships_insert_own" on public.friendships
  for insert to authenticated
  with check ((select auth.uid()) = user_id);

drop policy if exists "friendships_update_recipient" on public.friendships;
create policy "friendships_update_recipient" on public.friendships
  for update to authenticated
  using ((select auth.uid()) = friend_id)
  with check ((select auth.uid()) = friend_id and status = 'accepted');

drop policy if exists "friendships_delete_participant" on public.friendships;
create policy "friendships_delete_participant" on public.friendships
  for delete to authenticated
  using ((select auth.uid()) = user_id or (select auth.uid()) = friend_id);

-- Rooms policies (only host or participants may update room status/winner)
drop policy if exists "rooms_select_all" on public.rooms;
create policy "rooms_select_all" on public.rooms
  for select to authenticated using (true);

drop policy if exists "rooms_insert_host" on public.rooms;
create policy "rooms_insert_host" on public.rooms
  for insert to authenticated
  with check ((select auth.uid()) = host_id);

drop policy if exists "rooms_update_all" on public.rooms;
drop policy if exists "rooms_update_participants" on public.rooms;
create policy "rooms_update_participants" on public.rooms
  for update to authenticated
  using (
    (select auth.uid()) = host_id
    or exists (
      select 1 from public.room_players rp
      where rp.room_code = rooms.code
        and rp.user_id = (select auth.uid())
    )
  )
  with check (
    (select auth.uid()) = host_id
    or exists (
      select 1 from public.room_players rp
      where rp.room_code = rooms.code
        and rp.user_id = (select auth.uid())
    )
  );

-- Room players policies
drop policy if exists "room_players_select_all" on public.room_players;
create policy "room_players_select_all" on public.room_players
  for select to authenticated using (true);

drop policy if exists "room_players_insert_own" on public.room_players;
create policy "room_players_insert_own" on public.room_players
  for insert to authenticated
  with check ((select auth.uid()) = user_id);

drop policy if exists "room_players_update_own" on public.room_players;
create policy "room_players_update_own" on public.room_players
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- Enable Realtime replication safely (idempotent)
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'rooms'
  ) then
    alter publication supabase_realtime add table public.rooms;
  end if;
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'room_players'
  ) then
    alter publication supabase_realtime add table public.room_players;
  end if;
end $$;

-- Auto-cleanup stale rooms older than 24 hours (runs hourly via pg_cron).
create extension if not exists pg_cron with schema extensions;
select cron.schedule(
  'cleanup-stale-rooms',
  '0 * * * *',
  $$delete from public.rooms where created_at < now() - interval '24 hours'$$
);

-- Cloud progress backup (safe union/max merge across devices)
create table if not exists public.user_progress (
  id uuid primary key references auth.users (id) on delete cascade,
  payload jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

alter table public.user_progress enable row level security;
revoke all on public.user_progress from anon;
grant select, insert, update on public.user_progress to authenticated;

drop policy if exists "user_progress_select_own" on public.user_progress;
create policy "user_progress_select_own"
  on public.user_progress for select to authenticated
  using ((select auth.uid()) = id);

drop policy if exists "user_progress_insert_own" on public.user_progress;
create policy "user_progress_insert_own"
  on public.user_progress for insert to authenticated
  with check ((select auth.uid()) = id);

drop policy if exists "user_progress_update_own" on public.user_progress;
create policy "user_progress_update_own"
  on public.user_progress for update to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

-- Remote app release metadata for in-app Android update notifications
create table if not exists public.app_releases (
  id bigserial primary key,
  platform text not null default 'android' check (platform in ('android', 'ios', 'web')),
  version_name text not null,
  build_number integer not null check (build_number > 0),
  download_url text not null default '',
  changelog text not null default '',
  is_active boolean not null default true,
  force_update boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists app_releases_platform_build_idx
  on public.app_releases (platform, is_active, build_number desc);

alter table public.app_releases enable row level security;
revoke all on public.app_releases from anon, authenticated;
grant select on public.app_releases to anon, authenticated;

drop policy if exists "Public can read active releases" on public.app_releases;
create policy "Public can read active releases"
  on public.app_releases for select to anon, authenticated
  using (is_active = true);

-- Public read-only Storage bucket for arm64 release APKs (upload via Dashboard only)
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('releases', 'releases', true, 52428800, array['application/vnd.android.package-archive', 'application/octet-stream'])
on conflict (id) do nothing;

drop policy if exists "Public read releases bucket" on storage.objects;
create policy "Public read releases bucket"
  on storage.objects for select to anon, authenticated
  using (bucket_id = 'releases');
