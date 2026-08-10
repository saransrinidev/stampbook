import "server-only";

import { cache } from "react";
import { cookies } from "next/headers";
import { redirect } from "next/navigation";

import { decrypt } from "@/lib/session";

const adminUserIds = (process.env.ADMIN_USER_IDS ?? "")
  .split(",")
  .map((id) => id.trim())
  .filter(Boolean);

export const verifySession = cache(async () => {
  const cookie = (await cookies()).get("session")?.value;
  const session = await decrypt(cookie);

  if (!session?.userId) {
    return null;
  }

  return { userId: session.userId };
});

export async function requireAdmin() {
  const session = await verifySession();
  if (!session || !adminUserIds.includes(session.userId)) {
    redirect("/login");
  }
  return session;
}

export async function isAdmin() {
  const session = await verifySession();
  return Boolean(session && adminUserIds.includes(session.userId));
}
