import { getStats } from "@/lib/data";

const cards = [
  { key: "users", label: "Users" },
  { key: "stamps", label: "Stamps" },
  { key: "threads", label: "Memory threads" },
  { key: "photos", label: "Photos" },
  { key: "authAttempts", label: "Auth attempts" },
  { key: "pendingRequests", label: "Pending friend requests" },
] as const;

export default async function DashboardPage() {
  const stats = await getStats();

  return (
    <div>
      <h1 className="mb-6 text-2xl font-semibold tracking-tight text-zinc-900 dark:text-zinc-100">
        Dashboard
      </h1>
      <div className="grid grid-cols-2 gap-4 md:grid-cols-3">
        {cards.map((card) => (
          <div
            key={card.key}
            className="rounded-xl border border-zinc-200 bg-white p-5 dark:border-zinc-800 dark:bg-zinc-900"
          >
            <p className="text-sm font-medium text-zinc-500 dark:text-zinc-400">
              {card.label}
            </p>
            <p className="mt-2 text-3xl font-semibold text-zinc-900 dark:text-zinc-100">
              {stats[card.key]}
            </p>
          </div>
        ))}
      </div>
    </div>
  );
}
