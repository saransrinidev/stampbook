-- StampBook database setup (Supabase Auth)
-- Run this once in Supabase: SQL Editor -> New query -> paste -> Run
--
-- PREREQUISITE: In Supabase Dashboard -> Authentication -> Sign In / Up ->
-- Email, turn OFF "Confirm email". Usernames map to synthetic emails
-- (<username>@stampbook.app) that have no real inbox.
--
-- NOTE: this resets all tables (fresh start). Run it only on a clean project.

drop table if exists public.friend_requests cascade;
drop table if exists public.friends cascade;
drop table if exists public.thread_photos cascade;
drop table if exists public.stamp_threads cascade;
drop table if exists public.stamps cascade;
drop table if exists public.auth_attempts cascade;
drop table if exists public.users cascade;
drop trigger if exists on_auth_user_created on auth.users;
drop function if exists public.handle_new_user();

create extension if not exists pgcrypto;

-- ─── Users (profile table, keyed to Supabase Auth) ────────────────────────────
create table public.users (
  id uuid primary key references auth.users(id) on delete cascade,
  username text unique not null,
  recovery_code_hash text,
  security_question text,
  security_answer_hash text,
  created_at timestamptz not null default now()
);

alter table public.users enable row level security;

-- Creates a profile row whenever a Supabase Auth user signs up.
create or replace function public.handle_new_user()
returns trigger
language plpgsql security definer
set search_path = public
as $$
begin
  insert into public.users (id, username)
  values (new.id, new.raw_user_meta_data ->> 'username');
  return new;
end $$;

create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

-- Ensures a profile row exists for the current user. Idempotent; also fixes
-- accounts created before this schema existed (or after a schema reset).
create or replace function public.ensure_user_profile()
returns void
language plpgsql security definer
as $$
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  insert into public.users (id, username)
  values (
    auth.uid(),
    coalesce(auth.jwt() -> 'user_metadata' ->> 'username', '')
  )
  on conflict (id) do nothing;
end $$;

-- ─── Rate limiting (brute-force protection) ────────────────────────────────────
-- Failed auth attempts are recorded here and enforced per identifier (username)
-- and per client IP. Applies to login, recovery code, security question, and
-- security answer. Internal helpers are not callable by clients directly.

create table public.auth_attempts (
  id uuid primary key default gen_random_uuid(),
  attempt_type text not null,
  identifier text not null,
  ip text,
  attempted_at timestamptz not null default now()
);

create index auth_attempts_lookup_idx
  on public.auth_attempts (attempt_type, identifier, attempted_at);

alter table public.auth_attempts enable row level security;

-- The caller's IP, read from PostgREST request headers (available in Supabase).
-- Falls back to null when the setting is unavailable.
create or replace function public.client_ip()
returns text
language plpgsql stable
as $$
declare v_headers jsonb;
declare v_ip text;
begin
  begin
    v_headers := current_setting('request.headers', true)::jsonb;
  exception when others then
    return null;
  end;
  v_ip := nullif(trim(coalesce(v_headers ->> 'x-forwarded-for', '')), '');
  if v_ip is null then
    v_ip := nullif(trim(coalesce(v_headers ->> 'x-real-ip', '')), '');
  end if;
  if v_ip is null then
    return null;
  end if;
  -- x-forwarded-for can be a comma-separated chain; take the first entry.
  return split_part(v_ip, ',', 1);
end $$;

-- Records a failed attempt for an identifier.
create or replace function public.record_attempt(p_type text, p_identifier text)
returns void
language plpgsql security definer
as $$
begin
  insert into public.auth_attempts (attempt_type, identifier, ip)
  values (p_type, lower(trim(p_identifier)), public.client_ip());
end $$;

-- Clears recorded attempts for an identifier (after a successful auth).
create or replace function public.clear_attempts(p_type text, p_identifier text)
returns void
language plpgsql security definer
as $$
begin
  delete from public.auth_attempts
  where attempt_type = p_type and identifier = lower(trim(p_identifier));
end $$;

-- Counts failures within a window, per identifier or per caller IP.
create or replace function public.attempt_count(
  p_type text,
  p_identifier text,
  p_window interval,
  p_scope text default 'identifier'
)
returns int
language plpgsql security definer
as $$
declare v_count int;
begin
  if p_scope = 'ip' then
    select count(*) into v_count
    from public.auth_attempts
    where attempt_type = p_type
      and ip = public.client_ip()
      and attempted_at > now() - p_window;
  else
    select count(*) into v_count
    from public.auth_attempts
    where attempt_type = p_type
      and identifier = lower(trim(p_identifier))
      and attempted_at > now() - p_window;
  end if;
  return coalesce(v_count, 0);
end $$;

-- Raises an exception when too many attempts happened. Identifier is capped at
-- p_max; the IP is capped higher so a single host cannot lock out many users.
create or replace function public.enforce_rate_limit(
  p_type text,
  p_identifier text,
  p_max int,
  p_window interval
)
returns void
language plpgsql security definer
as $$
begin
  if public.attempt_count(p_type, p_identifier, p_window, 'identifier') >= p_max then
    raise exception 'Too many attempts. Please try again later.';
  end if;
  if public.attempt_count(p_type, p_identifier, p_window, 'ip') >= p_max * 5 then
    raise exception 'Too many attempts. Please try again later.';
  end if;
end $$;

-- Login guard used by the app around Supabase Auth sign-in.
create or replace function public.check_login_rate_limit(p_username text)
returns void
language plpgsql security definer
as $$
begin
  perform public.enforce_rate_limit('login', p_username, 5, interval '15 minutes');
end $$;

create or replace function public.record_login_failure(p_username text)
returns void
language plpgsql security definer
as $$
begin
  perform public.record_attempt('login', p_username);
end $$;

create or replace function public.clear_login_failures(p_username text)
returns void
language plpgsql security definer
as $$
begin
  perform public.clear_attempts('login', p_username);
end $$;

-- Internal helpers must only run via the security definer wrappers above.
revoke execute on function public.client_ip() from public;
revoke execute on function public.record_attempt(text, text) from public;
revoke execute on function public.clear_attempts(text, text) from public;
revoke execute on function public.attempt_count(text, text, interval, text) from public;
revoke execute on function public.enforce_rate_limit(text, text, int, interval) from public;

-- ─── Stamps (one row per collected country) ────────────────────────────────────
create table public.stamps (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  country text not null,
  city text,
  region text,
  country_code text,
  latitude double precision,
  longitude double precision,
  memory text not null default '',
  created_at timestamptz not null default now()
);

alter table public.stamps enable row level security;

-- ─── Stamp threads (one memory entry per visit) ───────────────────────────────
create table public.stamp_threads (
  id uuid primary key default gen_random_uuid(),
  stamp_id uuid not null references public.stamps(id) on delete cascade,
  user_id uuid not null references public.users(id) on delete cascade,
  memory text not null default '',
  created_at timestamptz not null default now()
);

alter table public.stamp_threads enable row level security;

-- ─── Auth helper functions ─────────────────────────────────────────────────────
-- All functions are security definer: the app talks only to these, never the
-- tables directly. User identity always comes from auth.uid() (the JWT), never
-- from a client-supplied id.

-- Generates a random 12-char mixed-case alphanumeric recovery code.
create or replace function public.generate_recovery_code()
returns text
language plpgsql
as $$
declare v_code text := '';
declare i int;
declare v_char int;
begin
  for i in 1..12 loop
    v_char := floor(random() * 62)::int;
    v_code := v_code || case
      when v_char < 10 then chr(48 + v_char)
      when v_char < 36 then chr(65 + v_char - 10)
      else chr(97 + v_char - 36)
    end;
  end loop;
  return v_code;
end $$;

-- Generates and stores a recovery code for the current user, returning the
-- plaintext once (the app shows it to the user at signup).
create or replace function public.create_recovery_code()
returns text
language plpgsql security definer
as $$
declare v_code text;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  v_code := public.generate_recovery_code();
  update public.users
  set recovery_code_hash = crypt(v_code, gen_salt('bf'))
  where id = auth.uid();
  if not found then
    raise exception 'User not found';
  end if;
  return v_code;
end $$;

-- Store the user's own security question + answer (answer hashed, case-insensitive).
create or replace function public.set_recovery_details(
  p_question text,
  p_answer text
)
returns void
language plpgsql security definer
as $$
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  update public.users
  set security_question = p_question,
      security_answer_hash = crypt(lower(trim(p_answer)), gen_salt('bf'))
  where id = auth.uid();
end $$;

-- Fetch a user's security question by username.
create or replace function public.get_security_question(p_username text)
returns text
language plpgsql security definer
as $$
declare v_question text;
begin
  perform public.enforce_rate_limit('security_question', p_username, 5, interval '15 minutes');
  select security_question into v_question
  from public.users
  where lower(username) = lower(p_username);
  if v_question is null then
    raise exception 'No security question found for that username';
  end if;
  return v_question;
end $$;

-- Reset password using the recovery code (updates the Supabase Auth password).
create or replace function public.reset_password_with_code(
  p_username text,
  p_code text,
  p_new_password text
)
returns void
language plpgsql security definer
as $$
declare v_user_id uuid;
begin
  perform public.enforce_rate_limit('recovery_code', p_username, 5, interval '15 minutes');
  select id into v_user_id
  from public.users
  where lower(username) = lower(p_username);
  if v_user_id is null then
    raise exception 'No user found with that username';
  end if;
  if not exists (
    select 1 from public.users
    where id = v_user_id
      and recovery_code_hash is not null
      and recovery_code_hash = crypt(p_code, recovery_code_hash)
  ) then
    perform public.record_attempt('recovery_code', p_username);
    raise exception 'Invalid recovery code';
  end if;
  update auth.users set encrypted_password = crypt(p_new_password, gen_salt('bf'))
  where id = v_user_id;
  perform public.clear_attempts('recovery_code', p_username);
end $$;

-- Reset password using the security question answer.
create or replace function public.reset_password_with_answer(
  p_username text,
  p_answer text,
  p_new_password text
)
returns void
language plpgsql security definer
as $$
declare v_user_id uuid;
begin
  perform public.enforce_rate_limit('security_answer', p_username, 5, interval '15 minutes');
  select id into v_user_id
  from public.users
  where lower(username) = lower(p_username);
  if v_user_id is null then
    raise exception 'No user found with that username';
  end if;
  if not exists (
    select 1 from public.users
    where id = v_user_id
      and security_answer_hash is not null
      and security_answer_hash = crypt(lower(trim(p_answer)), security_answer_hash)
  ) then
    perform public.record_attempt('security_answer', p_username);
    raise exception 'Incorrect security answer';
  end if;
  update auth.users set encrypted_password = crypt(p_new_password, gen_salt('bf'))
  where id = v_user_id;
  perform public.clear_attempts('security_answer', p_username);
end $$;

-- ─── Stamp functions ───────────────────────────────────────────────────────────

-- Returns the current user's stamps as jsonb including a thread_count per stamp.
drop function if exists public.list_stamps();

create or replace function public.list_stamps()
returns jsonb
language plpgsql security definer
as $$
declare v_result jsonb;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'id', s.id,
        'country', s.country,
        'city', s.city,
        'region', s.region,
        'country_code', s.country_code,
        'latitude', s.latitude,
        'longitude', s.longitude,
        'memory', s.memory,
        'created_at', s.created_at,
        'thread_count', (select count(*) from public.stamp_threads t where t.stamp_id = s.id)
      )
      order by s.created_at desc
    ),
    '[]'::jsonb
  ) into v_result
  from public.stamps s
  where s.user_id = auth.uid();
  return v_result;
end $$;

-- Returns an existing stamp for the current user + region (case-insensitive),
-- or null. Regions are the dedup key: a capture in the same region merges into
-- the existing stamp as a thread; a different region creates a new stamp.
-- Falls back to matching country when a stamp has no region recorded.
-- Returns jsonb so a missing stamp is reliably JSON null (a NULL composite type
-- can be serialized as "{}" by PostgREST).
drop function if exists public.find_stamp(text);
create or replace function public.find_stamp(p_region text)
returns jsonb
language plpgsql security definer
as $$
declare v_stamp public.stamps;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  select * into v_stamp from public.stamps
    where user_id = auth.uid() and lower(coalesce(region, country)) = lower(p_region)
    limit 1;
  if v_stamp.id is null then
    return null;
  end if;
  return jsonb_build_object(
    'id', v_stamp.id,
    'country', v_stamp.country,
    'city', v_stamp.city,
    'region', v_stamp.region,
    'country_code', v_stamp.country_code,
    'latitude', v_stamp.latitude,
    'longitude', v_stamp.longitude,
    'memory', v_stamp.memory,
    'created_at', v_stamp.created_at,
    'thread_count', (select count(*) from public.stamp_threads t where t.stamp_id = v_stamp.id)
  );
end $$;

create or replace function public.add_stamp(
  p_country text,
  p_city text,
  p_region text,
  p_country_code text,
  p_latitude double precision,
  p_longitude double precision
)
returns public.stamps
language plpgsql security definer
as $$
declare v_stamp public.stamps;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  insert into public.stamps (
    user_id, country, city, region, country_code, latitude, longitude
  ) values (
    auth.uid(), p_country, p_city, p_region, p_country_code, p_latitude, p_longitude
  )
  returning * into v_stamp;
  return v_stamp;
end $$;

-- ─── Thread functions ─────────────────────────────────────────────────────────

create or replace function public.add_thread(p_stamp_id uuid, p_memory text)
returns public.stamp_threads
language plpgsql security definer
as $$
declare v_thread public.stamp_threads;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  if not exists (
    select 1 from public.stamps where id = p_stamp_id and user_id = auth.uid()
  ) then
    raise exception 'Stamp not found for this user';
  end if;
  insert into public.stamp_threads (stamp_id, user_id, memory)
  values (p_stamp_id, auth.uid(), p_memory)
  returning * into v_thread;
  return v_thread;
end $$;

create or replace function public.list_threads(p_stamp_id uuid)
returns setof public.stamp_threads
language plpgsql security definer
as $$
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  if not exists (
    select 1 from public.stamps where id = p_stamp_id and user_id = auth.uid()
  ) then
    raise exception 'Stamp not found for this user';
  end if;
  return query select * from public.stamp_threads
    where stamp_id = p_stamp_id
    order by created_at desc;
end $$;

create or replace function public.update_thread(p_id uuid, p_memory text)
returns void
language plpgsql security definer
as $$
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  update public.stamp_threads set memory = p_memory
  where id = p_id and user_id = auth.uid();
end $$;

create or replace function public.delete_thread(p_id uuid)
returns void
language plpgsql security definer
as $$
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  delete from public.stamp_threads where id = p_id and user_id = auth.uid();
end $$;

-- Deletes a stamp and (via on delete cascade) all of its threads.
create or replace function public.delete_stamp(p_id uuid)
returns void
language plpgsql security definer
as $$
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  delete from public.stamps where id = p_id and user_id = auth.uid();
end $$;

-- ─── Thread photos (max 3 per thread) ─────────────────────────────────────────
create table public.thread_photos (
  id uuid primary key default gen_random_uuid(),
  thread_id uuid not null references public.stamp_threads(id) on delete cascade,
  user_id uuid not null references public.users(id) on delete cascade,
  storage_path text not null,
  created_at timestamptz not null default now()
);

alter table public.thread_photos enable row level security;

-- True when the two users are friends (either direction). Security definer so it
-- can also be used from storage RLS policies on the thread-photos bucket. It is
-- declared before the storage policies below that reference it.
create or replace function public.is_friend(p_a uuid, p_b uuid)
returns boolean
language plpgsql security definer stable
as $$
begin
  return exists (
    select 1 from public.friends
    where (user_id = p_a and friend_id = p_b)
       or (user_id = p_b and friend_id = p_a)
  );
end $$;

-- Private storage bucket for thread photos. Access is via signed URLs created
-- by the authenticated app user (see the Flutter client).
insert into storage.buckets (id, name, public)
values ('thread-photos', 'thread-photos', false)
on conflict (id) do update set public = false;

-- Owner-only policies: the first path segment of every upload is the owner's
-- user id (e.g. <user-id>/<thread-id>/<timestamp>.jpg).
drop policy if exists "thread_photos_owner_select" on storage.objects;
create policy "thread_photos_owner_select"
on storage.objects for select
using (
  bucket_id = 'thread-photos'
  and auth.uid()::text = (storage.foldername(name))[1]
);

-- Friends of the owner may also read the photo (first path segment is the
-- owner's user id). This lets friends view each other's stamp photos via
-- signed URLs.
drop policy if exists "thread_photos_friend_select" on storage.objects;
create policy "thread_photos_friend_select"
on storage.objects for select
using (
  bucket_id = 'thread-photos'
  and public.is_friend(auth.uid(), (storage.foldername(name))[1]::uuid)
);

drop policy if exists "thread_photos_owner_insert" on storage.objects;
create policy "thread_photos_owner_insert"
on storage.objects for insert
with check (
  bucket_id = 'thread-photos'
  and auth.uid()::text = (storage.foldername(name))[1]
);

drop policy if exists "thread_photos_owner_delete" on storage.objects;
create policy "thread_photos_owner_delete"
on storage.objects for delete
using (
  bucket_id = 'thread-photos'
  and auth.uid()::text = (storage.foldername(name))[1]
);

-- Adds a photo to a thread. Enforces the 3-photo-per-thread limit and that the
-- thread belongs to the calling user.
create or replace function public.add_thread_photo(
  p_thread_id uuid,
  p_storage_path text
)
returns public.thread_photos
language plpgsql security definer
as $$
declare v_photo public.thread_photos;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  if not exists (
    select 1
    from public.stamp_threads t
    join public.stamps s on s.id = t.stamp_id
    where t.id = p_thread_id and s.user_id = auth.uid()
  ) then
    raise exception 'Thread not found for this user';
  end if;
  if (select count(*) from public.thread_photos
      where thread_id = p_thread_id and user_id = auth.uid()) >= 3 then
    raise exception 'Maximum of 3 photos per memory';
  end if;
  insert into public.thread_photos (thread_id, user_id, storage_path)
  values (p_thread_id, auth.uid(), p_storage_path)
  returning * into v_photo;
  return v_photo;
end $$;

create or replace function public.list_thread_photos(p_thread_id uuid)
returns setof public.thread_photos
language plpgsql security definer
as $$
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  if not exists (
    select 1
    from public.stamp_threads t
    join public.stamps s on s.id = t.stamp_id
    where t.id = p_thread_id and s.user_id = auth.uid()
  ) then
    raise exception 'Thread not found for this user';
  end if;
  return query select * from public.thread_photos
    where thread_id = p_thread_id
    order by created_at asc;
end $$;

create or replace function public.delete_thread_photo(p_id uuid)
returns void
language plpgsql security definer
as $$
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  if not exists (
    select 1
    from public.thread_photos p
    join public.stamp_threads t on t.id = p.thread_id
    join public.stamps s on s.id = t.stamp_id
    where p.id = p_id and s.user_id = auth.uid()
  ) then
    raise exception 'Photo not found for this user';
  end if;
  delete from public.thread_photos where id = p_id and user_id = auth.uid();
end $$;

-- Returns every photo across every thread of a stamp, newest first. Used for
-- the per-country photo grid on the stamp detail screen.
create or replace function public.list_stamp_photos(p_stamp_id uuid)
returns setof public.thread_photos
language plpgsql security definer
as $$
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  if not exists (
    select 1 from public.stamps s
    where s.id = p_stamp_id and s.user_id = auth.uid()
  ) then
    raise exception 'Stamp not found for this user';
  end if;
  return query
    select p.*
    from public.thread_photos p
    join public.stamp_threads t on t.id = p.thread_id
    where t.stamp_id = p_stamp_id
    order by p.created_at desc;
end $$;

-- ─── Friends ───────────────────────────────────────────────────────────────────
create table public.friends (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  friend_id uuid not null references public.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (user_id, friend_id)
);

alter table public.friends enable row level security;

-- ─── Friend requests ───────────────────────────────────────────────────────────
create table public.friend_requests (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references public.users(id) on delete cascade,
  receiver_id uuid not null references public.users(id) on delete cascade,
  status text not null default 'pending',
  created_at timestamptz not null default now(),
  unique (sender_id, receiver_id)
);

alter table public.friend_requests enable row level security;

-- Sends a friend request by username. Fails if the target does not exist,
-- is yourself, you are already friends, or a pending request already exists.
create or replace function public.send_friend_request(p_username text)
returns void
language plpgsql security definer
as $$
declare v_receiver_id uuid;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  select id into v_receiver_id
  from public.users
  where lower(username) = lower(trim(p_username));
  if v_receiver_id is null then
    raise exception 'No user found with that username';
  end if;
  if v_receiver_id = auth.uid() then
    raise exception 'You cannot add yourself as a friend';
  end if;
  if exists (
    select 1 from public.friends
    where (user_id = auth.uid() and friend_id = v_receiver_id)
       or (user_id = v_receiver_id and friend_id = auth.uid())
  ) then
    raise exception 'You are already friends with this user';
  end if;
  if exists (
    select 1 from public.friend_requests
    where sender_id = auth.uid() and receiver_id = v_receiver_id
      and status = 'pending'
  ) then
    raise exception 'A friend request is already pending';
  end if;
  -- If a previous request was declined, allow sending a new one.
  delete from public.friend_requests
  where sender_id = auth.uid() and receiver_id = v_receiver_id and status = 'declined';
  insert into public.friend_requests (sender_id, receiver_id, status)
  values (auth.uid(), v_receiver_id, 'pending');
end $$;

-- Lists incoming pending friend requests for the current user.
create or replace function public.list_friend_requests()
returns jsonb
language plpgsql security definer
as $$
declare v_result jsonb;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'request_id', r.id,
        'sender_id', u.id,
        'username', u.username,
        'sent_at', r.created_at
      )
      order by r.created_at desc
    ),
    '[]'::jsonb
  ) into v_result
  from public.friend_requests r
  join public.users u on u.id = r.sender_id
  where r.receiver_id = auth.uid() and r.status = 'pending';
  return v_result;
end $$;

-- Accepts a pending friend request. Creates the mutual friendship rows.
create or replace function public.accept_friend_request(p_request_id uuid)
returns void
language plpgsql security definer
as $$
declare v_sender_id uuid;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  select sender_id into v_sender_id
  from public.friend_requests
  where id = p_request_id and receiver_id = auth.uid() and status = 'pending';
  if v_sender_id is null then
    raise exception 'Friend request not found';
  end if;
  insert into public.friends (user_id, friend_id) values (auth.uid(), v_sender_id)
  on conflict (user_id, friend_id) do nothing;
  insert into public.friends (user_id, friend_id) values (v_sender_id, auth.uid())
  on conflict (user_id, friend_id) do nothing;
  update public.friend_requests set status = 'accepted'
  where id = p_request_id;
end $$;

-- Declines a pending friend request.
create or replace function public.decline_friend_request(p_request_id uuid)
returns void
language plpgsql security definer
as $$
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  update public.friend_requests set status = 'declined'
  where id = p_request_id and receiver_id = auth.uid() and status = 'pending';
end $$;

-- Returns the usernames + friend ids of everyone the caller is friends with.
create or replace function public.list_friends()
returns jsonb
language plpgsql security definer
as $$
declare v_result jsonb;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'friend_id', f.friend_id,
        'username', u.username,
        'since', f.created_at
      )
      order by u.username asc
    ),
    '[]'::jsonb
  ) into v_result
  from public.friends f
  join public.users u on u.id = f.friend_id
  where f.user_id = auth.uid();
  return v_result;
end $$;

create or replace function public.remove_friend(p_friend_id uuid)
returns void
language plpgsql security definer
as $$
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  delete from public.friends
  where user_id = auth.uid() and friend_id = p_friend_id;
end $$;

-- ─── Viewing a friend's profile & stamps ───────────────────────────────────────

-- Public profile info for a user (only reachable once you are friends).
create or replace function public.friend_profile(p_friend_id uuid)
returns jsonb
language plpgsql security definer
as $$
declare v_result jsonb;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  if not exists (
    select 1 from public.friends
    where (user_id = auth.uid() and friend_id = p_friend_id)
       or (user_id = p_friend_id and friend_id = auth.uid())
  ) then
    raise exception 'You can only view profiles of your friends';
  end if;
  select jsonb_build_object(
    'friend_id', u.id,
    'username', u.username,
    'member_since', u.created_at
  ) into v_result
  from public.users u
  where u.id = p_friend_id;
  return v_result;
end $$;

-- Stamps for a friend's profile (country/city/region + thread_count + created_at).
create or replace function public.friend_stamps(p_friend_id uuid)
returns jsonb
language plpgsql security definer
as $$
declare v_result jsonb;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  if not exists (
    select 1 from public.friends
    where (user_id = auth.uid() and friend_id = p_friend_id)
       or (user_id = p_friend_id and friend_id = auth.uid())
  ) then
    raise exception 'You can only view stamps of your friends';
  end if;
  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'id', s.id,
        'country', s.country,
        'city', s.city,
        'region', s.region,
        'country_code', s.country_code,
        'latitude', s.latitude,
        'longitude', s.longitude,
        'memory', s.memory,
        'created_at', s.created_at,
        'thread_count', (select count(*) from public.stamp_threads t where t.stamp_id = s.id)
      )
      order by s.created_at desc
    ),
    '[]'::jsonb
  ) into v_result
  from public.stamps s
  where s.user_id = p_friend_id;
  return v_result;
end $$;

-- Memory threads for a stamp owned by a friend of the current user.
create or replace function public.friend_list_threads(p_stamp_id uuid)
returns setof public.stamp_threads
language plpgsql security definer
as $$
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  if not exists (
    select 1 from public.stamps s
    where s.id = p_stamp_id
      and public.is_friend(s.user_id, auth.uid())
  ) then
    raise exception 'Stamp not visible to you';
  end if;
  return query select * from public.stamp_threads
    where stamp_id = p_stamp_id
    order by created_at desc;
end $$;

-- Photos for a thread whose stamp is owned by a friend of the current user.
create or replace function public.friend_list_thread_photos(p_thread_id uuid)
returns setof public.thread_photos
language plpgsql security definer
as $$
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  if not exists (
    select 1 from public.stamp_threads t
    join public.stamps s on s.id = t.stamp_id
    where t.id = p_thread_id
      and public.is_friend(s.user_id, auth.uid())
  ) then
    raise exception 'Thread not visible to you';
  end if;
  return query select * from public.thread_photos
    where thread_id = p_thread_id
    order by created_at asc;
end $$;

-- Every photo across every thread of a friend's stamp, newest first.
create or replace function public.friend_list_stamp_photos(p_stamp_id uuid)
returns setof public.thread_photos
language plpgsql security definer
as $$
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  if not exists (
    select 1 from public.stamps s
    where s.id = p_stamp_id
      and public.is_friend(s.user_id, auth.uid())
  ) then
    raise exception 'Stamp not visible to you';
  end if;
  return query
    select p.*
    from public.thread_photos p
    join public.stamp_threads t on t.id = p.thread_id
    where t.stamp_id = p_stamp_id
    order by p.created_at desc;
end $$;
