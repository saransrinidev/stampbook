import { listAuthAttempts } from "@/lib/data";

export const dynamic = "force-dynamic";

function formatDate(value: string) {
  return new Date(value).toLocaleString();
}

export default async function SecurityPage() {
  const attempts = await listAuthAttempts();

  return (
    <div>
      <h1 className="mb-6 text-2xl font-semibold tracking-tight text-zinc-900 dark:text-zinc-100">
        Security — auth attempts
      </h1>
      <div className="overflow-x-auto rounded-xl border border-zinc-200 bg-white dark:border-zinc-800 dark:bg-zinc-900">
        <table className="min-w-full divide-y divide-zinc-200 dark:divide-zinc-800 text-sm">
          <thead className="bg-zinc-50 dark:bg-zinc-800/50">
            <tr className="text-left text-xs font-medium uppercase tracking-wider text-zinc-500 dark:text-zinc-400 dark:text-zinc-500">
              <th className="px-4 py-3">Type</th>
              <th className="px-4 py-3">Identifier</th>
              <th className="px-4 py-3">IP</th>
              <th className="px-4 py-3">Attempted at</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-zinc-100 dark:divide-zinc-800">
            {attempts.length === 0 && (
              <tr>
                <td colSpan={4} className="px-4 py-8 text-center text-zinc-400 dark:text-zinc-500">
                  No recorded auth attempts.
                </td>
              </tr>
            )}
            {attempts.map((attempt) => (
              <tr key={attempt.id} className="hover:bg-zinc-50 dark:hover:bg-zinc-800/50 dark:bg-zinc-800/50">
                <td className="px-4 py-3">
                  <span className="rounded-full bg-zinc-100 dark:bg-zinc-800 px-2 py-0.5 text-xs font-medium text-zinc-700 dark:text-zinc-200">
                    {attempt.attempt_type}
                  </span>
                </td>
                <td className="px-4 py-3 font-mono text-xs text-zinc-700 dark:text-zinc-200">
                  {attempt.identifier}
                </td>
                <td className="px-4 py-3 font-mono text-xs text-zinc-500 dark:text-zinc-400 dark:text-zinc-500">
                  {attempt.ip ?? "—"}
                </td>
                <td className="px-4 py-3 text-zinc-500 dark:text-zinc-400 dark:text-zinc-500">
                  {formatDate(attempt.attempted_at)}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}
