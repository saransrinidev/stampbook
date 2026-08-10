import { deleteUser } from "@/app/actions";
import { listUsers } from "@/lib/data";
import DeleteButton from "@/components/delete-button";

export const dynamic = "force-dynamic";

function formatDate(value: string) {
  return new Date(value).toLocaleString();
}

export default async function UsersPage() {
  const users = await listUsers();

  return (
    <div>
      <h1 className="mb-6 text-2xl font-semibold tracking-tight text-zinc-900 dark:text-zinc-100">
        Users
      </h1>
      <div className="overflow-x-auto rounded-xl border border-zinc-200 bg-white dark:border-zinc-800 dark:bg-zinc-900">
        <table className="min-w-full divide-y divide-zinc-200 text-sm dark:divide-zinc-800">
          <thead className="bg-zinc-50 dark:bg-zinc-800/50">
            <tr className="text-left text-xs font-medium uppercase tracking-wider text-zinc-500 dark:text-zinc-400">
              <th className="px-4 py-3">Username</th>
              <th className="px-4 py-3">Joined</th>
              <th className="px-4 py-3">Stamps</th>
              <th className="px-4 py-3">Threads</th>
              <th className="px-4 py-3">Photos</th>
              <th className="px-4 py-3">Friends</th>
              <th className="px-4 py-3"></th>
            </tr>
          </thead>
          <tbody className="divide-y divide-zinc-100 dark:divide-zinc-800">
            {users.length === 0 && (
              <tr>
                <td colSpan={7} className="px-4 py-8 text-center text-zinc-400 dark:text-zinc-500">
                  No users yet.
                </td>
              </tr>
            )}
            {users.map((user) => (
              <tr key={user.id} className="hover:bg-zinc-50 dark:hover:bg-zinc-800/50">
                <td className="px-4 py-3 font-medium text-zinc-900 dark:text-zinc-100">
                  {user.username}
                </td>
                <td className="px-4 py-3 text-zinc-500 dark:text-zinc-400">
                  {formatDate(user.created_at)}
                </td>
                <td className="px-4 py-3 text-zinc-600 dark:text-zinc-300">{user.stamps}</td>
                <td className="px-4 py-3 text-zinc-600 dark:text-zinc-300">{user.threads}</td>
                <td className="px-4 py-3 text-zinc-600 dark:text-zinc-300">{user.photos}</td>
                <td className="px-4 py-3 text-zinc-600 dark:text-zinc-300">{user.friends}</td>
                <td className="px-4 py-3 text-right">
                  <DeleteButton
                    action={deleteUser}
                    confirmMessage={`Delete user "${user.username}"? This removes their account, stamps, threads, photos, and friendships.`}
                    fields={[{ name: "id", value: user.id }]}
                  />
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}
