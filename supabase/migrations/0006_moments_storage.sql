insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'moments',
  'moments',
  false,
  10485760,
  array['image/jpeg','image/png','image/heic','image/webp']
)
on conflict (id) do nothing;

create policy "household members read moment assets"
on storage.objects for select
to authenticated
using (
  bucket_id = 'moments'
  and exists (
    select 1
    from public.household_members hm
    where hm.user_id = auth.uid()
      and hm.household_id::text = (storage.foldername(name))[1]
  )
);

create policy "household members upload moment assets"
on storage.objects for insert
to authenticated
with check (
  bucket_id = 'moments'
  and exists (
    select 1
    from public.household_members hm
    where hm.user_id = auth.uid()
      and hm.household_id::text = (storage.foldername(name))[1]
  )
);

create policy "uploaders update moment assets"
on storage.objects for update
to authenticated
using (
  bucket_id = 'moments'
  and owner_id = auth.uid()::text
)
with check (
  bucket_id = 'moments'
  and owner_id = auth.uid()::text
);

create policy "uploaders delete moment assets"
on storage.objects for delete
to authenticated
using (
  bucket_id = 'moments'
  and owner_id = auth.uid()::text
);
