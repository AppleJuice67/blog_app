-- Phase 4 (OPTIONAL, NOT RUN): pinned story.
-- Review first. Adds one column; nothing is deleted or rewritten.
-- Run it yourself in the Supabase SQL editor.

-- 1) The new column. Existing stories stay unpinned.
alter table public.posts
  add column if not exists is_pinned boolean not null default false;

-- 2) Only one story can be pinned at a time.
create unique index if not exists posts_one_pinned
  on public.posts (is_pinned) where is_pinned;

-- 3) Check: your owner-only write policies from phase1_security.sql apply to
--    whole rows, so they already cover the new column. This should list the
--    same insert/update/delete policies as before (no new ones needed):
select policyname, cmd from pg_policies
 where schemaname = 'public' and tablename = 'posts' order by cmd;

-- Undo, if you ever want it:
--   drop index if exists posts_one_pinned;
--   alter table public.posts drop column if exists is_pinned;
