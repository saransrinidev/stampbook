-- StampBook migration: dedupe captures by REGION instead of country.
--
-- Before: find_stamp(p_country) matched country, so two cities in the same
-- country were merged into one stamp.
-- After:  find_stamp(p_region) matches the stamp's region (e.g. "Tamil Nadu"),
-- falling back to country when region is null. A new region = a new stamp;
-- the same region = a thread on the existing stamp.
--
-- Run this once in Supabase: SQL Editor -> New query -> paste -> Run.
-- This is non-destructive (the only prior artifact is the old find_stamp
-- function, which is dropped and recreated).

-- The parameter name changes (p_country -> p_region), so the old function must
-- be dropped before CREATE OR REPLACE (Postgres disallows renaming params).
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
