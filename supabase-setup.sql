-- Exécutez ce script dans Supabase > SQL Editor.
-- Crée les tables et politiques de base pour le site.
create extension if not exists pgcrypto;

create table if not exists public.public_messages (
  id uuid primary key default gen_random_uuid(),
  display_name text not null check (char_length(display_name) between 1 and 50),
  message text not null check (char_length(message) between 1 and 1000),
  is_visible boolean not null default true,
  created_at timestamptz not null default now()
);

alter table public.public_messages enable row level security;
drop policy if exists "Public can read visible messages" on public.public_messages;
create policy "Public can read visible messages" on public.public_messages
for select using (is_visible = true);
drop policy if exists "Visitors can send messages" on public.public_messages;
create policy "Visitors can send messages" on public.public_messages
for insert to anon, authenticated with check (
  char_length(display_name) between 1 and 50 and
  char_length(message) between 1 and 1000
);

create table if not exists public.gallery_photos (
  id uuid primary key default gen_random_uuid(),
  file_path text not null,
  caption text default '',
  is_published boolean not null default false,
  created_at timestamptz not null default now()
);
alter table public.gallery_photos enable row level security;
drop policy if exists "Public can read published photos" on public.gallery_photos;
create policy "Public can read published photos" on public.gallery_photos
for select using (is_published = true);
drop policy if exists "Admins can manage photos" on public.gallery_photos;
create policy "Admins can manage photos" on public.gallery_photos
for all to authenticated using (true) with check (true);

create table if not exists public.youtube_videos (
  id uuid primary key default gen_random_uuid(),
  youtube_id text not null check (youtube_id ~ '^[A-Za-z0-9_-]{11}$'),
  title text default '',
  is_published boolean not null default false,
  created_at timestamptz not null default now()
);
alter table public.youtube_videos enable row level security;
drop policy if exists "Public can read published videos" on public.youtube_videos;
create policy "Public can read published videos" on public.youtube_videos
for select using (is_published = true);
drop policy if exists "Admins can manage videos" on public.youtube_videos;
create policy "Admins can manage videos" on public.youtube_videos
for all to authenticated using (true) with check (true);

-- Bucket public pour afficher les photos publiées.
insert into storage.buckets (id, name, public)
values ('site-gallery', 'site-gallery', true)
on conflict (id) do update set public = true;

drop policy if exists "Public can view site gallery" on storage.objects;
create policy "Public can view site gallery" on storage.objects
for select using (bucket_id = 'site-gallery');
drop policy if exists "Authenticated users can upload site gallery" on storage.objects;
create policy "Authenticated users can upload site gallery" on storage.objects
for insert to authenticated with check (bucket_id = 'site-gallery');

-- Activez Realtime sur la table de chat si elle n'est pas déjà activée.
do $$
begin
  alter publication supabase_realtime add table public.public_messages;
exception when duplicate_object then null;
when undefined_object then null;
end $$;
