"use client";

import { useActionState } from "react";

import { uploadStampImage } from "@/app/actions";
import { INDIA_REGIONS, MAX_STAMP_IMAGE_BYTES } from "@/lib/india-regions";

function formatBytes(bytes: number) {
  return (bytes / (1024 * 1024)).toFixed(1) + " MB";
}

export default function StampImageUploadForm() {
  const [state, action, pending] = useActionState(uploadStampImage, undefined);

  return (
    <form
      action={action}
      className="flex flex-col gap-4 rounded-xl border border-zinc-200 bg-white dark:border-zinc-800 dark:bg-zinc-900 p-5"
    >
      <div>
        <h2 className="text-base font-semibold tracking-tight text-zinc-900 dark:text-zinc-100">
          Upload a stamp image
        </h2>
        <p className="mt-1 text-sm text-zinc-500 dark:text-zinc-400">
          Pick an Indian region and upload its stamp artwork. It will appear on
          that region&apos;s stamp cards in the app.
        </p>
      </div>

      <div className="grid gap-4 sm:grid-cols-2">
        <div>
          <label
            htmlFor="region"
            className="mb-1.5 block text-sm font-medium text-zinc-700 dark:text-zinc-200"
          >
            Region
          </label>
          <select
            id="region"
            name="region"
            required
            defaultValue=""
            className="w-full rounded-lg border border-zinc-300 bg-white dark:border-zinc-700 dark:bg-zinc-800 px-3 py-2 text-sm text-zinc-900 outline-none focus:border-zinc-500 focus:ring-2 focus:ring-zinc-200"
          >
            <option value="" disabled>
              Select a state / union territory…
            </option>
            {INDIA_REGIONS.map((region) => (
              <option key={region} value={region}>
                {region}
              </option>
            ))}
          </select>
        </div>

        <div>
          <label
            htmlFor="image"
            className="mb-1.5 block text-sm font-medium text-zinc-700 dark:text-zinc-200"
          >
            Image
          </label>
          <input
            id="image"
            name="image"
            type="file"
            accept=".png,.jpg,.jpeg,.webp"
            required
            className="block w-full cursor-pointer rounded-lg border border-zinc-300 bg-white dark:border-zinc-700 dark:bg-zinc-800 text-sm text-zinc-700 file:mr-3 file:rounded-l-lg file:border-0 file:bg-zinc-100 dark:bg-zinc-700 file:px-3 file:py-2 file:text-sm file:font-medium file:text-zinc-700 hover:file:bg-zinc-200"
          />
        </div>
      </div>

      <p className="text-xs leading-relaxed text-zinc-500 dark:text-zinc-400">
        Requirements: PNG, JPEG or WebP · square (1:1) recommended · up to{" "}
        {formatBytes(MAX_STAMP_IMAGE_BYTES)} · a 512×512 image works well.
      </p>

      {state?.error && (
        <p className="rounded-md bg-red-50 dark:bg-red-950 px-3 py-2 text-sm text-red-700 dark:text-red-400">
          {state.error}
        </p>
      )}
      {state?.ok && (
        <p className="rounded-md bg-green-50 dark:bg-green-950 px-3 py-2 text-sm text-green-700 dark:text-green-400">
          Stamp image uploaded.
        </p>
      )}

      <button
        type="submit"
        disabled={pending}
        className="self-start rounded-lg bg-zinc-900 px-4 dark:bg-zinc-100 dark:text-zinc-900 py-2 text-sm font-medium text-white transition-colors hover:bg-zinc-700 disabled:opacity-50"
      >
        {pending ? "Uploading…" : "Upload"}
      </button>
    </form>
  );
}
