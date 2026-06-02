-- Run this in Supabase SQL Editor.
--
-- The Flutter app uploads item images to:
--   bucket: item-images
--   object name: items/{auth.uid()}/{timestamp}_{fileName}
--
-- Your current error:
--   StorageException: new row violates row-level security policy
--
-- means storage.objects has no INSERT policy that allows that authenticated
-- user to create this object row. This script fixes that policy.

drop policy if exists "Authenticated users can read item images"
on storage.objects;

drop policy if exists "Users can upload their own item images"
on storage.objects;

drop policy if exists "Users can update their own item images"
on storage.objects;

drop policy if exists "Users can delete their own item images"
on storage.objects;

drop policy if exists "Anyone can read available items"
on public.items;

drop policy if exists "Users can create their own items"
on public.items;

drop policy if exists "Users can update their own items"
on public.items;

create policy "Authenticated users can read item images"
on storage.objects
for select
to authenticated
using (bucket_id = 'item-images');

create policy "Users can upload their own item images"
on storage.objects
for insert
to authenticated
with check (
  bucket_id = 'item-images'
  and name like ('items/' || auth.uid()::text || '/%')
);

create policy "Users can update their own item images"
on storage.objects
for update
to authenticated
using (
  bucket_id = 'item-images'
  and name like ('items/' || auth.uid()::text || '/%')
)
with check (
  bucket_id = 'item-images'
  and name like ('items/' || auth.uid()::text || '/%')
);

create policy "Users can delete their own item images"
on storage.objects
for delete
to authenticated
using (
  bucket_id = 'item-images'
  and name like ('items/' || auth.uid()::text || '/%')
);

create policy "Anyone can read available items"
on public.items
for select
to authenticated
using (true);

create policy "Users can create their own items"
on public.items
for insert
to authenticated
with check (owner_id = auth.uid());

create policy "Users can update their own items"
on public.items
for update
to authenticated
using (owner_id = auth.uid())
with check (owner_id = auth.uid());
