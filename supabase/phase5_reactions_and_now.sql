-- Phase 5: story hearts and the "now" note.
-- ADDITIVE ONLY: creates two new tables and three small functions.
-- It does not touch posts, post_images, profiles, storage or any existing
-- policy, and it deletes nothing. Safe to run more than once.
-- Run it yourself in the Supabase dashboard: SQL editor > New query.

-- 1. Hearts ------------------------------------------------------------------
-- One row = one device hearted one story. Visitors never touch this table
-- directly: it has Row Level Security on and NO policies, so the API refuses
-- every direct read and write. They can only call the two functions below.
create table if not exists public.story_reactions (
  post_id    bigint not null references public.posts(id) on delete cascade,
  device_id  text   not null check (char_length(device_id) between 16 and 64),
  created_at timestamptz not null default now(),
  primary key (post_id, device_id)
);
alter table public.story_reactions enable row level security;
revoke all on public.story_reactions from anon, authenticated;

-- Reads the heart count for a story, and whether this device hearted it.
create or replace function public.reaction_info(p_post_id bigint, p_device text)
returns json
language sql stable security definer set search_path = public
as $$
  select json_build_object(
    'count', (select count(*) from public.story_reactions where post_id = p_post_id),
    'mine',  exists (select 1 from public.story_reactions
                     where post_id = p_post_id and device_id = p_device)
  );
$$;

-- Adds this device's heart, or takes it back if it was already there.
-- Refuses stories that turned reactions off, and brakes site-wide spam.
create or replace function public.toggle_reaction(p_post_id bigint, p_device text)
returns json
language plpgsql security definer set search_path = public
as $$
begin
  if p_device is null or char_length(p_device) not between 16 and 64 then
    raise exception 'invalid device';
  end if;
  if not exists (select 1 from public.posts
                 where id = p_post_id and coalesce(allow_reactions, true)) then
    raise exception 'reactions are closed for this story';
  end if;

  delete from public.story_reactions
   where post_id = p_post_id and device_id = p_device;

  if not found then
    if (select count(*) from public.story_reactions
         where created_at > now() - interval '1 minute') >= 120 then
      raise exception 'too many hearts right now, try again shortly';
    end if;
    insert into public.story_reactions (post_id, device_id)
    values (p_post_id, p_device);
  end if;

  return public.reaction_info(p_post_id, p_device);
end;
$$;

revoke all on function public.reaction_info(bigint, text)   from public;
revoke all on function public.toggle_reaction(bigint, text) from public;
grant execute on function public.reaction_info(bigint, text)   to anon, authenticated;
grant execute on function public.toggle_reaction(bigint, text) to anon, authenticated;

-- 2. The "now" note ----------------------------------------------------------
-- A single short line about what you are working on. Everyone can read it;
-- only the author (is_owner) can write it. At most one row ever exists.
create table if not exists public.now_note (
  id         smallint primary key default 1 check (id = 1),
  body       text not null default '' check (char_length(body) <= 280),
  updated_at timestamptz not null default now()
);
alter table public.now_note enable row level security;

drop policy if exists "now read"         on public.now_note;
drop policy if exists "now owner insert" on public.now_note;
drop policy if exists "now owner update" on public.now_note;

create policy "now read" on public.now_note
  for select to anon, authenticated using (true);
create policy "now owner insert" on public.now_note
  for insert to authenticated with check (public.is_owner());
create policy "now owner update" on public.now_note
  for update to authenticated
  using (public.is_owner()) with check (public.is_owner());
-- No delete policy: nobody can delete the row through the API.

-- To undo everything in this file (only if you ever want to):
--   drop function if exists public.toggle_reaction(bigint, text);
--   drop function if exists public.reaction_info(bigint, text);
--   drop table if exists public.story_reactions;
--   drop table if exists public.now_note;
