-- Buckets and file policies. Catalogue images and pickup photos never share a bucket.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('item-photos', 'item-photos', false, 5242880, array['image/jpeg']),
  ('issue-photos', 'issue-photos', false, 5242880, array['image/jpeg']),
  ('catalogue', 'catalogue', true, 2097152, array['image/webp'])
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- First folder of `{order_id}/{x}/{file}.jpg`, or null if the path has another shape.
create function private.photo_order_id(p_name text)
returns uuid
language sql
immutable
set search_path = ''
as $$
  select case when p_name ~ '^([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/){2}[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.jpg$'
              then split_part(p_name, '/', 1)::uuid end;
$$;

create function private.can_upload_item_photo(p_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.orders o
    join public.order_items i on i.order_id = o.id
    where o.id = private.photo_order_id(p_name)
      and i.id::text = split_part(p_name, '/', 2)
      and o.status = 'itemizing'
      and ((o.capture_route = 'door' and private.has_active_job(o.id, 'pickup'))
           or (o.capture_route = 'laundry' and private.has_role('laundry_staff')
               and private.staff_branch() = o.branch_id)));
$$;

create function private.can_upload_issue_photo(p_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.item_issues s
    join public.orders o on o.id = s.order_id
    where o.id = private.photo_order_id(p_name)
      and s.id::text = split_part(p_name, '/', 2)
      and s.decision is null
      and (private.has_active_job(o.id, 'pickup')
           or private.works_in(o.branch_id, 'branch_manager', 'laundry_staff')));
$$;

revoke execute on function private.photo_order_id, private.can_upload_item_photo,
  private.can_upload_issue_photo from public;
grant execute on function private.photo_order_id, private.can_upload_item_photo,
  private.can_upload_issue_photo to authenticated;

-- No update or delete policy exists for pickup or issue photos, so no client can
-- overwrite or remove them.
create policy "upload pickup photos" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'item-photos' and private.can_upload_item_photo(name));
create policy "read pickup photos" on storage.objects
  for select to authenticated
  using (bucket_id = 'item-photos' and private.can_view_items(private.photo_order_id(name)));

create policy "upload issue photos" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'issue-photos' and private.can_upload_issue_photo(name));
create policy "read issue photos" on storage.objects
  for select to authenticated
  using (bucket_id = 'issue-photos' and private.can_view_items(private.photo_order_id(name)));

create policy "owner reads catalogue files" on storage.objects
  for select to authenticated
  using (bucket_id = 'catalogue' and (select private.has_role('owner')));
create policy "owner uploads catalogue images" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'catalogue' and (select private.has_role('owner')));
create policy "owner changes catalogue images" on storage.objects
  for update to authenticated
  using (bucket_id = 'catalogue' and (select private.has_role('owner')))
  with check (bucket_id = 'catalogue' and (select private.has_role('owner')));
create policy "owner deletes catalogue images" on storage.objects
  for delete to authenticated
  using (bucket_id = 'catalogue' and (select private.has_role('owner')));
