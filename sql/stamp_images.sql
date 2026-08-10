-- StampBook: stamp image art per Indian region
-- Run this once in Supabase: SQL Editor -> New query -> paste -> Run
--
-- The admin panel uploads a decorative stamp image per Indian state / union
-- territory. The Flutter app reads this table (public select) and shows the
-- matching image on the stamp cards in "My Stamps".

create table if not exists public.stamp_images (
  region text primary key,
  storage_path text not null,
  created_at timestamptz not null default now()
);

alter table public.stamp_images enable row level security;

-- Anyone (the app's anon key) may read which regions have art. The app builds
-- the public storage URL from storage_path itself. Writes are admin-only via
-- the service role key, which bypasses RLS.
drop policy if exists "stamp_images_public_read" on public.stamp_images;
create policy "stamp_images_public_read"
on public.stamp_images for select
using (true);

-- Public storage bucket holding the stamp artwork.
insert into storage.buckets (id, name, public)
values ('stamp-images', 'stamp-images', true)
on conflict (id) do update set public = true;

-- Allow the app's anon key to create signed URLs for the artwork, mirroring the
-- thread-photos bucket policies. Not required for public URLs, but needed if
-- the app ever switches to signed URL access.
drop policy if exists "stamp_images_public_select" on storage.objects;
create policy "stamp_images_public_select"
on storage.objects for select
using (bucket_id = 'stamp-images');
