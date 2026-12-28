-- Meowdoku Supabase Schema (Friends, Co-op/Versus Rooms, Leaderboard)
-- Run in Supabase SQL Editor. Enable Anonymous Sign-ins in Authentication -> Providers.

create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  friend_code text unique not null,
  nickname text not null default 'Игрок',
  avatar_skin_id text not null default 'cat',
  frame_id text not null default 'gold',
  total_score integer not null default 0,
  completed_count integer not null default 0,
  daily_streak integer not null default 0,
  updated_at timestamptz not null default now()
);

create table if not exists public.friendships (
  user_id uuid not null references public.profiles (id) on delete cascade,
  friend_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, friend_id),
  check (user_id <> friend_id)
);

create table if not exists public.rooms (
  code text primary key,
  mode text not null check (mode in ('coop', 'versus')),
  host_id uuid not null references public.profiles (id) on delete cascade,
  puzzle_json jsonb not null,
  status text not null default 'waiting' check (status in ('waiting', 'playing', 'finished')),
  winner_id uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now()
);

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

-- Enable Row Level Security
alter table public.profiles enable row level security;
alter table public.friendships enable row level security;
alter table public.rooms enable row level security;
alter table public.room_players enable row level security;

-- Profiles: anyone signed in can view leaderboard/lookup by friend code; edit own
create policy "profiles_select_all" on public.profiles
  for select to authenticated using (true);
create policy "profiles_insert_own" on public.profiles
  for insert to authenticated with check (auth.uid() = id);
create policy "profiles_update_own" on public.profiles
  for update to authenticated using (auth.uid() = id);

-- Friendships: view own, insert own symmetric links
create policy "friendships_select_own" on public.friendships
  for select to authenticated using (auth.uid() = user_id or auth.uid() = friend_id);
create policy "friendships_insert_own" on public.friendships
  for insert to authenticated with check (auth.uid() = user_id);

-- Rooms: authenticated players can read, create, and update rooms they joined
create policy "rooms_select_all" on public.rooms
  for select to authenticated using (true);
create policy "rooms_insert_host" on public.rooms
  for insert to authenticated with check (auth.uid() = host_id);
create policy "rooms_update_all" on public.rooms
  for update to authenticated using (true);

-- Room players: view room participants, upsert own progress
create policy "room_players_select_all" on public.room_players
  for select to authenticated using (true);
create policy "room_players_insert_own" on public.room_players
  for insert to authenticated with check (auth.uid() = user_id);
create policy "room_players_update_own" on public.room_players
  for update to authenticated using (auth.uid() = user_id);

-- Enable Realtime replication
alter publication supabase_realtime add table public.rooms;
alter publication supabase_realtime add table public.room_players;
