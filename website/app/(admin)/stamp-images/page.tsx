import { deleteStampImage } from "@/app/actions";
import DeleteButton from "@/components/delete-button";
import { listStampImages } from "@/lib/data";
import { INDIA_REGIONS } from "@/lib/india-regions";
import StampImageUploadForm from "./upload-form";

export const dynamic = "force-dynamic";

const SUPABASE_URL = process.env.NEXT_PUBLIC_SUPABASE_URL;

function stampImageUrl(storagePath: string) {
  return `${SUPABASE_URL}/storage/v1/object/public/stamp-images/${storagePath}`;
}

export default async function StampImagesPage() {
  const rows = await listStampImages();
  const byRegion = new Map(rows.map((row) => [row.region, row]));

  return (
    <div className="flex flex-col gap-8">
      <section>
        <h1 className="mb-6 text-2xl font-semibold tracking-tight text-zinc-900 dark:text-zinc-100">
          Stamp images by region
        </h1>
        <StampImageUploadForm />
      </section>

      <section>
        <div className="mb-4 flex items-baseline justify-between">
          <h2 className="text-xl font-semibold tracking-tight text-zinc-900 dark:text-zinc-100">
            Regions
          </h2>
          <p className="text-sm text-zinc-500 dark:text-zinc-400 dark:text-zinc-500">
            {byRegion.size} of {INDIA_REGIONS.length} uploaded
          </p>
        </div>

        <div className="grid grid-cols-2 gap-4 sm:grid-cols-3 lg:grid-cols-4">
          {INDIA_REGIONS.map((region) => {
            const row = byRegion.get(region);
            return (
              <div
                key={region}
                className="flex flex-col overflow-hidden rounded-xl border border-zinc-200 bg-white dark:border-zinc-800 dark:bg-zinc-900"
              >
                <div className="aspect-square w-full bg-zinc-50 dark:bg-zinc-800/50">
                  {row ? (
                    // eslint-disable-next-line @next/next/no-img-element
                    <img
                      src={stampImageUrl(row.storage_path)}
                      alt={`${region} stamp`}
                      className="h-full w-full object-cover"
                    />
                  ) : (
                    <div className="flex h-full w-full items-center justify-center text-4xl font-bold text-zinc-200 dark:text-zinc-700">
                      {region.charAt(0)}
                    </div>
                  )}
                </div>
                <div className="flex items-center justify-between gap-2 p-3">
                  <div className="min-w-0">
                    <p className="truncate text-sm font-medium text-zinc-900 dark:text-zinc-100">
                      {region}
                    </p>
                    <p
                      className={`text-xs ${
                        row ? "text-green-600" : "text-zinc-400 dark:text-zinc-500"
                      }`}
                    >
                      {row ? "Uploaded" : "Not uploaded"}
                    </p>
                  </div>
                  {row && (
                    <DeleteButton
                      action={deleteStampImage}
                      label="Remove"
                      confirmMessage={`Remove the stamp image for ${region}?`}
                      fields={[
                        { name: "region", value: region },
                        { name: "path", value: row.storage_path },
                      ]}
                    />
                  )}
                </div>
              </div>
            );
          })}
        </div>
      </section>
    </div>
  );
}
