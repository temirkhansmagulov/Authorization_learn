-- Run this once in Supabase: SQL Editor -> New query -> paste -> Run.
-- It creates two tables and Row Level Security (RLS) rules so that
-- every user can only read and change THEIR OWN rows.

-- 1. Profiles: one row per user ------------------------------------------
create table if not exists public.profiles (
  id           uuid primary key references auth.users(id) on delete cascade,
  display_name text check (char_length(display_name) <= 50),
  bio          text check (char_length(bio) <= 300),
  accent       text not null default '#2f5bea' check (accent ~ '^#[0-9a-fA-F]{6}$'),
  updated_at   timestamptz not null default now()
);

alter table public.profiles enable row level security;

create policy "profiles: read own"   on public.profiles for select using (auth.uid() = id);
create policy "profiles: insert own" on public.profiles for insert with check (auth.uid() = id);
create policy "profiles: update own" on public.profiles for update using (auth.uid() = id) with check (auth.uid() = id);

-- 2. Notes: many rows per user -------------------------------------------
create table if not exists public.notes (
  id         bigint generated always as identity primary key,
  user_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  body       text not null check (char_length(body) between 1 and 2000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists notes_user_id_idx on public.notes (user_id, created_at desc);

alter table public.notes enable row level security;

create policy "notes: read own"   on public.notes for select using (auth.uid() = user_id);
create policy "notes: insert own" on public.notes for insert with check (auth.uid() = user_id);
create policy "notes: update own" on public.notes for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "notes: delete own" on public.notes for delete using (auth.uid() = user_id);

-- 3. Table privileges ----------------------------------------------------
-- Postgres has TWO layers: GRANT decides whether the "authenticated" role may
-- touch the table at all; RLS (above) then decides WHICH ROWS it may touch.
-- Newer Supabase projects don't grant this automatically, so do it explicitly.
-- (Nothing is granted to "anon", so logged-out visitors get nothing.)
grant usage on schema public to authenticated;
grant select, insert, update on public.profiles to authenticated;
grant select, insert, update, delete on public.notes to authenticated;
grant usage, select on all sequences in schema public to authenticated;
