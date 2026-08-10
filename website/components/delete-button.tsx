"use client";

import { useActionState } from "react";

export default function DeleteButton({
  action,
  fields,
  confirmMessage,
  label = "Delete",
}: {
  action: (formData: FormData) => Promise<void>;
  fields: { name: string; value: string }[];
  confirmMessage: string;
  label?: string;
}) {
  const [, formAction, pending] = useActionState(
    async (_: void, formData: FormData) => {
      if (confirm(confirmMessage)) {
        await action(formData);
      }
    },
    undefined,
  );

  return (
    <form action={formAction}>
      {fields.map((field) => (
        <input
          key={field.name}
          type="hidden"
          name={field.name}
          value={field.value}
        />
      ))}
      <button
        type="submit"
        disabled={pending}
        className="rounded-md px-2 py-1 text-xs font-medium text-red-600 transition-colors hover:bg-red-50 disabled:opacity-50 dark:text-red-400 dark:hover:bg-red-950"
      >
        {label}
      </button>
    </form>
  );
}
