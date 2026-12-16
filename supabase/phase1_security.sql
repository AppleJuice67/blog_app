-- Phase 1: author-only security. Run in the Supabase SQL editor, in order.
-- STEP 0: create the author account first (Authentication > Users > Add user,
-- tick "Auto Confirm User"), then paste its UUID below in step 1.

-- 1. One place that defines the author -------------------------------------
create or replace function public.owner_id() returns uuid
  language sql immutable as $$ select 'PASTE-REAL-UUID-HERE'::uuid $$;
create or replace function public.is_owner() returns boolean
  language sql stable as $$ select auth.uid() = public.owner_id() $$;
grant execute on function public.owner_id(), public.is_owner() to anon, authenticated;

-- 2. Remove the old, too-open policies on our tables and our two buckets -----
do $$ declare p record; begin
  for p in select schemaname, tablename, policyname from pg_policies
    where (schemaname = 'public' and tablename in
           ('posts','post_images','profiles','comments','comment_images','post_interactions'))
       or (schemaname = 'storage' and tablename = 'objects'
           and (coalesce(qual,'') || coalesce(with_check,'')) ~ '(post-images|comment-images)')
  loop
    execute format('drop policy %I on %I.%I', p.policyname, p.schemaname, p.tablename);
  end loop;
end $$;

-- 3. Row Level Security on everywhere ---------------------------------------
alter table public.posts             enable row level security;
alter table public.post_images       enable row level security;
alter table public.profiles          enable row level security;
alter table public.comments          enable row level security;
alter table public.comment_images    enable row level security;
alter table public.post_interactions enable row level security;

-- 4. Posts and images: everyone reads, only the author writes ---------------
create policy "posts read"          on public.posts for select to anon, authenticated using (true);
create policy "posts owner insert"  on public.posts for insert to authenticated with check (public.is_owner());
create policy "posts owner update"  on public.posts for update to authenticated using (public.is_owner()) with check (public.is_owner());
create policy "posts owner delete"  on public.posts for delete to authenticated using (public.is_owner());

create policy "images read"         on public.post_images for select to anon, authenticated using (true);
create policy "images owner insert" on public.post_images for insert to authenticated with check (public.is_owner());
create policy "images owner update" on public.post_images for update to authenticated using (public.is_owner()) with check (public.is_owner());
create policy "images owner delete" on public.post_images for delete to authenticated using (public.is_owner());

-- 5. Profiles: visitors see only the author's profile; only the author edits it
create policy "profile read author" on public.profiles for select to anon, authenticated using (id = public.owner_id());
create policy "profile owner write" on public.profiles for all to authenticated using (public.is_owner()) with check (public.is_owner());

-- 6. Comments and reactions: no policies at all = closed to every API caller.

-- 7. Storage: public files still load by URL; only the author can change them
create policy "post-images owner insert" on storage.objects for insert to authenticated
  with check (bucket_id = 'post-images' and public.is_owner());
create policy "post-images owner update" on storage.objects for update to authenticated
  using (bucket_id = 'post-images' and public.is_owner());
create policy "post-images owner delete" on storage.objects for delete to authenticated
  using (bucket_id = 'post-images' and public.is_owner());
create policy "post-images owner select" on storage.objects for select to authenticated
  using (bucket_id = 'post-images' and public.is_owner());
-- comment-images: intentionally no policies (locked).

-- 8. Optional: 5 MB cap and image-only uploads
update storage.buckets set file_size_limit = 5242880,
  allowed_mime_types = array['image/jpeg','image/png','image/webp']
where id = 'post-images';
