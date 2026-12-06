# Circle Panda AI Rebuild

A rebuild of Circle Panda using React, TypeScript, Vite, and Supabase.

## Project boundaries

- Work only in this repository and the `Circle Panda Rebuilt` Supabase project.
- This rebuild is separate from the old SekuPanda application and database.
- Never commit Supabase service-role keys, Paystack secrets, OAuth secrets, or user passwords.
- Database schema changes belong in `supabase/migrations/` and must be applied only to the rebuild project.

## Supabase project

- Project ref: `chcyncvieekjousgzlrg`
- Region: `eu-west-1`
- API URL: `https://chcyncvieekjousgzlrg.supabase.co`

## Current status

Last checked: **2026-12-06**. The designated database is `ACTIVE_HEALTHY` (PostgreSQL 17.11). The live migration ledger contains **162 applied migrations**. All **78/78 public base tables** have row-level security enabled. The Realtime publication currently contains **23 tables**; Storage has **4 buckets**. This is a live database inventory, not a claim that the repository migration directory has been fully reconciled in this check.

The owner account `circlepandaapp@gmail.com` was not modified in this session. Previously verified owner access remains documented in `BUILD_PROGRESS.md`; re-check it before any future role or VIP changes. The registered Edge Functions are `create-panda-account`, `initialize-coin-purchase`, and `paystack-webhook`.

Recent security work in the repository includes conversation-scoped message idempotency and revoking direct client wallet mutations. The latter commit's GitHub Actions workflow completed successfully (run **#865**). The current security advisor still reports **135 authenticated-callable SECURITY DEFINER functions** and disabled leaked-password protection. A static audit of the 14 `admin_*` SECURITY DEFINER routines found explicit role-check logic in all 14; the remaining warnings need function-by-function review rather than blanket revocation.

The production build is not, by itself, proof that all user journeys or payment integrations have passed acceptance testing. Owner configuration and acceptance gates remain: six BC package NGN prices, Paystack credentials and signed-webhook tests, Google/Apple OAuth credentials, a verifiable rewarded-ad callback, leaked-password protection, authenticated two-account tests, and browser/Android/desktop smoke tests. See [docs/LAUNCH_CHECKLIST.md](docs/LAUNCH_CHECKLIST.md) and [BUILD_PROGRESS.md](BUILD_PROGRESS.md).

## Local development

1. Copy `.env.example` to `.env.local` and set the Supabase URL and publishable/anon key.
2. Run `npm install`.
3. Run `npm test` for release/security contract checks.
4. Run `npm run dev`.
5. Run `npm run build` to type-check and create a production build.

GitHub Actions runs the release/security contract tests and production build on pushes and pull requests.
