import { redirect } from "next/navigation";

import { isAdmin } from "@/lib/dal";

export default async function Home() {
  if (await isAdmin()) {
    redirect("/dashboard");
  }
  redirect("/login");
}
