# StampBook Admin Website (Next.js)

## Setup

1. Copy `.env.example` to `.env.local` and fill in values.

| Variable | Description |
| --- | --- |
| `NEXT_PUBLIC_SUPABASE_URL` | Supabase project URL (same as the Flutter app's `SUPABASE_URL`) |
| `NEXT_PUBLIC_SUPABASE_ANON_KEY` | Supabase anon/publishable key (used for the admin login) |
| `SUPABASE_SERVICE_ROLE_KEY` | Supabase service role key (server-only; bypasses RLS for admin data) |
| `ADMIN_USER_IDS` | Comma-separated Supabase auth user ids that are allowed to log in |
| `SESSION_SECRET` | Random 32-byte string used to sign the admin session cookie |

Generate a secret:

```bash
openssl rand -base64 32
```

## Run

```bash
npm install
npm run dev
```

The admin panel lives under `/login`, `/users`, `/stamps`, and `/security`.

## How admin auth works

- The admin signs in with Supabase Auth (email/password).
- The resulting user id must be in `ADMIN_USER_IDS` to be granted access.
- A signed, httpOnly session cookie is set. Every data fetch and mutation runs
  through the service-role client on the server, so RLS never blocks the admin
  and secrets never reach the browser.
