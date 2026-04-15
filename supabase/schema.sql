-- MemoVoice — Supabase Schema
-- Run this entire file in the Supabase SQL Editor once.
-- Dashboard → SQL Editor → New Query → paste → Run

-- ── voice_notes ───────────────────────────────────────────────────────────────

create table if not exists public.voice_notes (
  id                   uuid         primary key,
  user_id              uuid         references auth.users(id) on delete cascade not null,
  transcript           text         not null default '',
  summary              text         not null default '',
  category             text         not null default 'PERSONAL',
  tags                 jsonb        not null default '[]'::jsonb,
  actions              jsonb        not null default '[]'::jsonb,
  folder_path          text         not null default 'Uncategorized',
  created_at           timestamptz  not null,
  updated_at           timestamptz  not null,
  audio_length_seconds integer      not null default 0,
  audio_file_path      text,
  is_favorite          boolean      not null default false
);

-- Row Level Security: users only see their own notes
alter table public.voice_notes enable row level security;

create policy "Users can manage own notes"
  on public.voice_notes
  for all
  using  (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- Index for fast user queries
create index if not exists voice_notes_user_id_idx
  on public.voice_notes (user_id, created_at desc);

-- ── folders ───────────────────────────────────────────────────────────────────

create table if not exists public.folders (
  id          uuid         primary key,
  user_id     uuid         references auth.users(id) on delete cascade not null,
  name        text         not null,
  parent_path text         not null default '',
  created_at  timestamptz  not null
);

alter table public.folders enable row level security;

create policy "Users can manage own folders"
  on public.folders
  for all
  using  (auth.uid() = user_id)
  with check (auth.uid() = user_id);
