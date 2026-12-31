# user_xp write-access preflight

This is an operator-run, read-only integration check for the designated Circle Panda Supabase project (`chcyncvieekjousgzlrg`). It is not a migration and does not change grants, policies, XP totals, or trigger behavior.

## Why this gate exists

The live `public.user_xp` table has RLS enabled and an owner-scoped authenticated SELECT policy, but authenticated still has table-level INSERT, UPDATE, and DELETE privileges. Those ACLs should not be removed until all legitimate XP writers are accounted for.

## Verified backend dependencies

A live catalog inspection found these SECURITY DEFINER functions referencing `user_xp`:

- `award_xp_for_activity(uuid, text, uuid)`: writes XP totals and level names based on configured activity rewards.
- `claim_economy_reward_internal(text)`: updates daily-login XP while processing a wallet reward claim.
- `handle_new_user()`: initializes a new account's XP row.

The live trigger inventory also includes `log_activity_and_reward()` on feed posts, comments, events, group membership, and messages. Its complete call chain must be included in the writer review. Auth user creation invokes `handle_new_user()` through the Auth schema trigger, which is not listed by a public-schema-only trigger query.

No direct browser write path was established by the code-search result in this review. That is not proof that none exists: the full source tree and all feature branches must be searched before a privilege change.

## Safe rollout criteria

Before preparing a migration to revoke authenticated INSERT/UPDATE/DELETE:

1. Search the complete merged frontend and Edge Functions for every `user_xp` insert/update/delete and any generic table-write helper that can target it.
2. Trace every function and trigger that writes XP, including indirect calls from `log_activity_and_reward()`.
3. Verify each server-side writer has a narrow authorization boundary, a fixed/empty search path where appropriate, and correct execute grants.
4. Confirm authenticated users only need owner-scoped SELECT for the XP display.
5. Test signup initialization, daily-login reward, activity XP, VIP exclusions, retries/idempotency, and XP level calculation with real authenticated test accounts.
6. Only then propose a reviewed migration revoking the three direct mutation privileges. Do not apply it as part of this audit.

## Current live evidence

On 2026-12-07, the live read-only ACL check returned:

- RLS enabled; owner-scoped SELECT policy for authenticated users.
- Authenticated INSERT, UPDATE, DELETE privileges: present.
- Anonymous INSERT, UPDATE, DELETE privileges: absent.
- Known XP writers: `award_xp_for_activity`, `claim_economy_reward_internal`, and `handle_new_user`.

This is a security-hardening opportunity, not evidence that an exploit occurred. No live permissions or XP data were changed.
