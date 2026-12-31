alter table profiles add column if not exists avatar text check(length(avatar)<300 and avatar like 'https://bukkvcalvrdzfggttjak.supabase.co/storage/v1/object/public/avatars/%');
grant insert(avatar), update(avatar) on profiles to authenticated;
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
 values('avatars','avatars',true,200000,array['image/jpeg']) on conflict(id) do nothing;
drop policy if exists own_photo on storage.objects;
create policy own_photo on storage.objects for all to authenticated
 using(bucket_id='avatars' and (storage.foldername(name))[1]=auth.uid()::text)
 with check(bucket_id='avatars' and (storage.foldername(name))[1]=auth.uid()::text);
