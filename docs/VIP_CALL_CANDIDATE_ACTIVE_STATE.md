# VIP private-call candidate access

The December 10 VIP call hardening requires both participants to have active VIP membership for signaling. The live `get_vip_call_candidates(uuid)` definition was missing the call-state predicate used by candidate writes, offer/answer writes, and incoming-call discovery.

This migration aligns candidate reads with those paths:

- caller must be authenticated and belong to the call;
- call must still be `ringing` or `active`;
- both caller and recipient must have active VIP membership;
- candidate rows remain ordered by creation time.

Ended/declined call cleanup is intentionally unaffected; the separate `end_vip_private_call` path remains responsible for ending calls. No existing candidate rows are deleted.

## Rollout

This migration is committed for review but is not applied to the live database in this change. Apply it after reviewing the PR, then verify with authenticated caller/recipient sessions that candidate reads work while ringing/active and fail after a call is ended or either VIP membership expires.
