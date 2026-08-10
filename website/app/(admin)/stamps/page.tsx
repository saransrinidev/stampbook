import { deleteStamp, deleteThread, deletePhoto } from "@/app/actions";
import { listStamps, listThreads, listPhotos } from "@/lib/data";
import DeleteButton from "@/components/delete-button";

export const dynamic = "force-dynamic";

function formatDate(value: string) {
  return new Date(value).toLocaleString();
}

function truncate(text: string, max = 80) {
  if (text.length <= max) return text;
  return text.slice(0, max) + "…";
}

export default async function StampsPage() {
  const [stamps, threads, photos] = await Promise.all([
    listStamps(),
    listThreads(),
    listPhotos(),
  ]);

  return (
    <div className="flex flex-col gap-10">
      <section>
        <h1 className="mb-6 text-2xl font-semibold tracking-tight text-zinc-900 dark:text-zinc-100">
          Stamps
        </h1>
        <div className="overflow-x-auto rounded-xl border border-zinc-200 bg-white dark:border-zinc-800 dark:bg-zinc-900">
          <table className="min-w-full divide-y divide-zinc-200 dark:divide-zinc-800 text-sm">
            <thead className="bg-zinc-50 dark:bg-zinc-800/50">
              <tr className="text-left text-xs font-medium uppercase tracking-wider text-zinc-500 dark:text-zinc-400 dark:text-zinc-500">
                <th className="px-4 py-3">Country</th>
                <th className="px-4 py-3">City / Region</th>
                <th className="px-4 py-3">Owner</th>
                <th className="px-4 py-3">Memory</th>
                <th className="px-4 py-3">Threads</th>
                <th className="px-4 py-3">Created</th>
                <th className="px-4 py-3"></th>
              </tr>
            </thead>
            <tbody className="divide-y divide-zinc-100 dark:divide-zinc-800">
              {stamps.length === 0 && (
                <tr>
                  <td colSpan={7} className="px-4 py-8 text-center text-zinc-400 dark:text-zinc-500">
                    No stamps yet.
                  </td>
                </tr>
              )}
              {stamps.map((stamp) => (
                <tr key={stamp.id} className="hover:bg-zinc-50 dark:hover:bg-zinc-800/50">
                  <td className="px-4 py-3 font-medium text-zinc-900 dark:text-zinc-100">
                    {stamp.country}
                  </td>
                  <td className="px-4 py-3 text-zinc-600 dark:text-zinc-300">
                    {[stamp.city, stamp.region].filter(Boolean).join(", ") || "—"}
                  </td>
                  <td className="px-4 py-3 text-zinc-600 dark:text-zinc-300">{stamp.username}</td>
                  <td className="max-w-56 px-4 py-3 text-zinc-600 dark:text-zinc-300">
                    {truncate(stamp.memory) || "—"}
                  </td>
                  <td className="px-4 py-3 text-zinc-600 dark:text-zinc-300">{stamp.thread_count}</td>
                  <td className="px-4 py-3 text-zinc-500 dark:text-zinc-400 dark:text-zinc-500">
                    {formatDate(stamp.created_at)}
                  </td>
                  <td className="px-4 py-3 text-right">
                    <DeleteButton
                      action={deleteStamp}
                      confirmMessage={`Delete this stamp (${stamp.country}) and all its threads?`}
                      fields={[{ name: "id", value: stamp.id }]}
                    />
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>

      <section>
        <h2 className="mb-4 text-xl font-semibold tracking-tight text-zinc-900 dark:text-zinc-100">
          Memory threads
        </h2>
        <div className="overflow-x-auto rounded-xl border border-zinc-200 bg-white dark:border-zinc-800 dark:bg-zinc-900">
          <table className="min-w-full divide-y divide-zinc-200 dark:divide-zinc-800 text-sm">
            <thead className="bg-zinc-50 dark:bg-zinc-800/50">
              <tr className="text-left text-xs font-medium uppercase tracking-wider text-zinc-500 dark:text-zinc-400 dark:text-zinc-500">
                <th className="px-4 py-3">Country</th>
                <th className="px-4 py-3">Author</th>
                <th className="px-4 py-3">Memory</th>
                <th className="px-4 py-3">Photos</th>
                <th className="px-4 py-3">Created</th>
                <th className="px-4 py-3"></th>
              </tr>
            </thead>
            <tbody className="divide-y divide-zinc-100 dark:divide-zinc-800">
              {threads.length === 0 && (
                <tr>
                  <td colSpan={6} className="px-4 py-8 text-center text-zinc-400 dark:text-zinc-500">
                    No memory threads yet.
                  </td>
                </tr>
              )}
              {threads.map((thread) => (
                <tr key={thread.id} className="hover:bg-zinc-50 dark:hover:bg-zinc-800/50">
                  <td className="px-4 py-3 font-medium text-zinc-900 dark:text-zinc-100">
                    {thread.country}
                  </td>
                  <td className="px-4 py-3 text-zinc-600 dark:text-zinc-300">{thread.username}</td>
                  <td className="max-w-56 px-4 py-3 text-zinc-600 dark:text-zinc-300">
                    {truncate(thread.memory) || "—"}
                  </td>
                  <td className="px-4 py-3 text-zinc-600 dark:text-zinc-300">{thread.photo_count}</td>
                  <td className="px-4 py-3 text-zinc-500 dark:text-zinc-400 dark:text-zinc-500">
                    {formatDate(thread.created_at)}
                  </td>
                  <td className="px-4 py-3 text-right">
                    <DeleteButton
                      action={deleteThread}
                      confirmMessage="Delete this memory thread? Its photos are also removed."
                      fields={[{ name: "id", value: thread.id }]}
                    />
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>

      <section>
        <h2 className="mb-4 text-xl font-semibold tracking-tight text-zinc-900 dark:text-zinc-100">
          Photos
        </h2>
        <div className="overflow-x-auto rounded-xl border border-zinc-200 bg-white dark:border-zinc-800 dark:bg-zinc-900">
          <table className="min-w-full divide-y divide-zinc-200 dark:divide-zinc-800 text-sm">
            <thead className="bg-zinc-50 dark:bg-zinc-800/50">
              <tr className="text-left text-xs font-medium uppercase tracking-wider text-zinc-500 dark:text-zinc-400 dark:text-zinc-500">
                <th className="px-4 py-3">Owner</th>
                <th className="px-4 py-3">Storage path</th>
                <th className="px-4 py-3">Uploaded</th>
                <th className="px-4 py-3"></th>
              </tr>
            </thead>
            <tbody className="divide-y divide-zinc-100 dark:divide-zinc-800">
              {photos.length === 0 && (
                <tr>
                  <td colSpan={4} className="px-4 py-8 text-center text-zinc-400 dark:text-zinc-500">
                    No photos yet.
                  </td>
                </tr>
              )}
              {photos.map((photo) => (
                <tr key={photo.id} className="hover:bg-zinc-50 dark:hover:bg-zinc-800/50">
                  <td className="px-4 py-3 font-medium text-zinc-900 dark:text-zinc-100">
                    {photo.username}
                  </td>
                  <td className="max-w-72 truncate px-4 py-3 font-mono text-xs text-zinc-500 dark:text-zinc-400 dark:text-zinc-500">
                    {photo.storage_path}
                  </td>
                  <td className="px-4 py-3 text-zinc-500 dark:text-zinc-400 dark:text-zinc-500">
                    {formatDate(photo.created_at)}
                  </td>
                  <td className="px-4 py-3 text-right">
                    <DeleteButton
                      action={deletePhoto}
                      confirmMessage="Delete this photo? It is removed from storage too."
                      fields={[
                        { name: "id", value: photo.id },
                        { name: "path", value: photo.storage_path },
                      ]}
                    />
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>
    </div>
  );
}
