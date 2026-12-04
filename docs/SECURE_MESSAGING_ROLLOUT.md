# Secure messaging rollout

This release gate complements PR #4 (Route messaging writes through secure server RPCs). It is deliberately read-only and does not replace the implementation or the authenticated two-account acceptance tests.

## Safe rollout order

1. Reconcile and review the secure messaging frontend so direct-message and group-message sends call `send_dm_message` and `send_group_message`, respectively.
2. Deploy that frontend before changing database write privileges. Older browser bundles may still attempt direct inserts.
3. Run `docs/secure-messaging-rollout-gate.sql` against Supabase project `chcyncvieekjousgzlrg`.
4. Apply `20261114082500_require_secure_message_rpc_writes` only after the matching frontend is deployed and the migration has been reviewed.
5. Run the gate again. Authenticated and anonymous direct INSERT/UPDATE/DELETE privileges on `public.messages` should all be false. Both send RPCs should exist, be executable by authenticated callers, and not executable by anon or PUBLIC. Review each function's security mode and `search_path` setting against its reviewed migration definition.
6. Run authenticated two-account acceptance tests before production promotion.

## Acceptance cases

- A member can send a direct text message to an eligible conversation member.
- A member can send a group text message only while they are an eligible member and group sending is enabled.
- Blocked users, non-members, closed groups, paused groups, and users outside applicable VIP eligibility cannot send.
- Replaying the same idempotency key does not double-charge BC or create duplicate messages.
- Insufficient BC produces a clear failure and no message.
- Replies, media, and view-once behaviour remain intact; view-once access is still enforced by the existing claim flow.
- Unread counters and realtime updates remain correct after sends and read-state changes.

## Current live evidence

A read-only privilege check on 2026-12-04 found authenticated direct INSERT, UPDATE, and DELETE privileges still present on `public.messages`. Therefore the secure-write migration must not be applied until the matching frontend is deployed. This gate does not revoke privileges or modify any live state.

Supabase references: [RLS](https://supabase.com/docs/guides/database/postgres/row-level-security), [Database Functions](https://supabase.com/docs/guides/database/functions).
