"use server";

import { cookies } from "next/headers";
import { revalidatePath } from "next/cache";

import { supabase } from "@/lib/supabase";
import { adminClient } from "@/lib/supabase-admin";
import { encrypt } from "@/lib/session";
import { requireAdmin } from "@/lib/dal";
import {
  isIndiaRegion,
  regionSlug,
  MAX_STAMP_IMAGE_BYTES,
  ACCEPTED_IMAGE_TYPES,
} from "@/lib/india-regions";

export type LoginState =
  | { ok?: boolean; error?: string }
  | undefined;

export async function login(_prev: LoginState, formData: FormData) {
  const email = formData.get("email")?.toString().trim() ?? "";
  const password = formData.get("password")?.toString() ?? "";

  if (!email || !password) {
    return { error: "Email and password are required." };
  }

  const adminUserIds = (process.env.ADMIN_USER_IDS ?? "")
    .split(",")
    .map((id) => id.trim())
    .filter(Boolean);

  const { data, error } = await supabase.auth.signInWithPassword({
    email,
    password,
  });

  if (error || !data.user) {
    return { error: "Invalid email or password." };
  }

  if (!adminUserIds.includes(data.user.id)) {
    await supabase.auth.signOut();
    return { error: "This account is not an admin." };
  }

  const expiresAt = new Date(Date.now() + 7 * 24 * 60 * 60 * 1000);
  const session = await encrypt({ userId: data.user.id, expiresAt });

  const cookieStore = await cookies();
  cookieStore.set("session", session, {
    httpOnly: true,
    secure: process.env.NODE_ENV === "production",
    expires: expiresAt,
    sameSite: "lax",
    path: "/",
  });

  return { ok: true };
}

export async function logout() {
  const cookieStore = await cookies();
  cookieStore.delete("session");
}

export async function deleteUser(formData: FormData) {
  await requireAdmin();
  const id = formData.get("id")?.toString();
  if (!id) return;

  const { error } = await adminClient.auth.admin.deleteUser(id);
  if (error) throw new Error(error.message);

  revalidatePath("/users");
}

export async function deleteStamp(formData: FormData) {
  await requireAdmin();
  const id = formData.get("id")?.toString();
  if (!id) return;

  const { error } = await adminClient.from("stamps").delete().eq("id", id);
  if (error) throw new Error(error.message);

  revalidatePath("/stamps");
}

export async function deleteThread(formData: FormData) {
  await requireAdmin();
  const id = formData.get("id")?.toString();
  if (!id) return;

  const { error } = await adminClient.from("stamp_threads").delete().eq("id", id);
  if (error) throw new Error(error.message);

  revalidatePath("/stamps");
}

export async function deletePhoto(formData: FormData) {
  await requireAdmin();
  const id = formData.get("id")?.toString();
  const storagePath = formData.get("path")?.toString();
  if (!id) return;

  if (storagePath) {
    await adminClient.storage.from("thread-photos").remove([storagePath]);
  }
  const { error } = await adminClient.from("thread_photos").delete().eq("id", id);
  if (error) throw new Error(error.message);

  revalidatePath("/stamps");
}

export type StampImageState =
  | { ok?: boolean; error?: string }
  | undefined;

export async function uploadStampImage(
  _prev: StampImageState,
  formData: FormData,
): Promise<StampImageState> {
  await requireAdmin();

  const region = formData.get("region")?.toString().trim() ?? "";
  const file = formData.get("image");

  if (!isIndiaRegion(region)) {
    return { error: "Pick a valid Indian state or union territory." };
  }
  if (!(file instanceof File) || file.size === 0) {
    return { error: "Choose an image file to upload." };
  }
  if (!ACCEPTED_IMAGE_TYPES.includes(file.type)) {
    return { error: "Only PNG, JPEG, or WebP images are allowed." };
  }
  if (file.size > MAX_STAMP_IMAGE_BYTES) {
    return { error: "Image must be 5 MB or smaller." };
  }

  const ext = file.type === "image/png" ? ".png" : file.type === "image/webp" ? ".webp" : ".jpg";
  const storagePath = `${regionSlug(region)}${ext}`;
  const bytes = new Uint8Array(await file.arrayBuffer());

  const { error: uploadError } = await adminClient.storage
    .from("stamp-images")
    .upload(storagePath, bytes, {
      contentType: file.type,
      upsert: true,
    });
  if (uploadError) {
    return { error: `Upload failed: ${uploadError.message}` };
  }

  const { error: dbError } = await adminClient
    .from("stamp_images")
    .upsert({ region, storage_path: storagePath }, { onConflict: "region" });
  if (dbError) {
    return { error: `Could not save region mapping: ${dbError.message}` };
  }

  revalidatePath("/stamp-images");
  return { ok: true };
}

export async function deleteStampImage(formData: FormData) {
  await requireAdmin();
  const region = formData.get("region")?.toString();
  const storagePath = formData.get("path")?.toString();
  if (!region) return;

  if (storagePath) {
    await adminClient.storage.from("stamp-images").remove([storagePath]);
  }
  const { error } = await adminClient
    .from("stamp_images")
    .delete()
    .eq("region", region);
  if (error) throw new Error(error.message);

  revalidatePath("/stamp-images");
}
