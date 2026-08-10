import "server-only";

import { adminClient } from "@/lib/supabase-admin";

export type UserRow = {
  id: string;
  username: string;
  created_at: string;
  stamps: number;
  threads: number;
  photos: number;
  friends: number;
};

export type StampRow = {
  id: string;
  country: string;
  city: string | null;
  region: string | null;
  country_code: string | null;
  memory: string;
  created_at: string;
  username: string;
  thread_count: number;
};

export type ThreadRow = {
  id: string;
  memory: string;
  created_at: string;
  username: string;
  country: string;
  photo_count: number;
};

export type PhotoRow = {
  id: string;
  storage_path: string;
  created_at: string;
  username: string;
};

export type StampImageRow = {
  region: string;
  storage_path: string;
  created_at: string;
};

export type AuthAttemptRow = {
  id: string;
  attempt_type: string;
  identifier: string;
  ip: string | null;
  attempted_at: string;
};

// PostgREST may return an embedded to-one relation either as an object or a
// one-element array depending on its detected cardinality. Normalize both.
function pick<T>(rows: T[] | T | null | undefined): T | undefined {
  if (Array.isArray(rows)) return rows[0];
  return (rows as T | undefined) ?? undefined;
}

export async function listUsers(): Promise<UserRow[]> {
  const [users, stamps, threads, photos, friends] = await Promise.all([
    adminClient
      .from("users")
      .select("id, username, created_at")
      .order("created_at", { ascending: false })
      .limit(500),
    adminClient.from("stamps").select("user_id, id"),
    adminClient.from("stamp_threads").select("user_id, id"),
    adminClient.from("thread_photos").select("user_id, id"),
    adminClient.from("friends").select("user_id, id"),
  ]);

  const count = (rows: { user_id: string }[] | null, id: string) =>
    rows?.filter((r) => r.user_id === id).length ?? 0;

  return (users.data ?? []).map((u) => ({
    id: u.id,
    username: u.username,
    created_at: u.created_at,
    stamps: count(stamps.data, u.id),
    threads: count(threads.data, u.id),
    photos: count(photos.data, u.id),
    friends: count(friends.data, u.id),
  }));
}

export async function listStamps(): Promise<StampRow[]> {
  const { data, error } = await adminClient
    .from("stamps")
    .select(
      "id, country, city, region, country_code, memory, created_at, users(username)",
    )
    .order("created_at", { ascending: false })
    .limit(500);

  if (error) return [];

  const { data: threadRows } = await adminClient
    .from("stamp_threads")
    .select("stamp_id, id");

  const threadCount = (stampId: string) =>
    threadRows?.filter((t) => t.stamp_id === stampId).length ?? 0;

  return (data ?? []).map((s) => ({
    id: s.id,
    country: s.country,
    city: s.city,
    region: s.region,
    country_code: s.country_code,
    memory: s.memory,
    created_at: s.created_at,
    username: pick<{ username: string }>(s.users)?.username ?? "unknown",
    thread_count: threadCount(s.id),
  }));
}

export async function listThreads(): Promise<ThreadRow[]> {
  const { data, error } = await adminClient
    .from("stamp_threads")
    .select(
      "id, memory, created_at, users(username), stamps(country, id), thread_photos(id)",
    )
    .order("created_at", { ascending: false })
    .limit(500);

  if (error) return [];

  return (data ?? []).map((t) => ({
    id: t.id,
    memory: t.memory,
    created_at: t.created_at,
    username: pick<{ username: string }>(t.users)?.username ?? "unknown",
    country: pick<{ country: string }>(t.stamps)?.country ?? "?",
    photo_count: t.thread_photos?.length ?? 0,
  }));
}

export async function listPhotos(): Promise<PhotoRow[]> {
  const { data, error } = await adminClient
    .from("thread_photos")
    .select("id, storage_path, created_at, users(username)")
    .order("created_at", { ascending: false })
    .limit(500);

  if (error) return [];

  return (data ?? []).map((p) => ({
    id: p.id,
    storage_path: p.storage_path,
    created_at: p.created_at,
    username: pick<{ username: string }>(p.users)?.username ?? "unknown",
  }));
}

export async function listAuthAttempts(): Promise<AuthAttemptRow[]> {
  const { data, error } = await adminClient
    .from("auth_attempts")
    .select("id, attempt_type, identifier, ip, attempted_at")
    .order("attempted_at", { ascending: false })
    .limit(500);

  if (error) return [];

  return (data ?? []).map((a) => ({
    id: a.id,
    attempt_type: a.attempt_type,
    identifier: a.identifier,
    ip: a.ip,
    attempted_at: a.attempted_at,
  }));
}

export async function listStampImages(): Promise<StampImageRow[]> {
  const { data, error } = await adminClient
    .from("stamp_images")
    .select("region, storage_path, created_at")
    .order("created_at", { ascending: false })
    .limit(500);

  if (error) return [];

  return (data ?? []).map((r) => ({
    region: r.region,
    storage_path: r.storage_path,
    created_at: r.created_at,
  }));
}

export async function getStats() {
  const [users, stamps, threads, photos, attempts, pending] = await Promise.all([
    adminClient.from("users").select("id", { count: "exact", head: true }),
    adminClient.from("stamps").select("id", { count: "exact", head: true }),
    adminClient.from("stamp_threads").select("id", { count: "exact", head: true }),
    adminClient.from("thread_photos").select("id", { count: "exact", head: true }),
    adminClient
      .from("auth_attempts")
      .select("id", { count: "exact", head: true }),
    adminClient
      .from("friend_requests")
      .select("id", { count: "exact", head: true })
      .eq("status", "pending"),
  ]);

  return {
    users: users.count ?? 0,
    stamps: stamps.count ?? 0,
    threads: threads.count ?? 0,
    photos: photos.count ?? 0,
    authAttempts: attempts.count ?? 0,
    pendingRequests: pending.count ?? 0,
  };
}
