# Circle Panda XP writer-chain findings

Scope: designated Supabase project `chcyncvieekjousgzlrg` only. This is an operator review, not a migration.

## Verified live functions

Read-only catalog inspection on 2026-12-10 confirmed four public functions reference XP writes:

| Function | Security mode | Search path | Purpose |
|---|---|---|---|
| `award_xp_for_activity(uuid,text,uuid)` | SECURITY DEFINER | Empty | Configured activity XP and level recalculation |
| `claim_economy_reward_internal(text)` | SECURITY DEFINER | Empty | Daily-login XP adjustment during reward claim |
| `handle_new_user()` | SECURITY DEFINER | Empty | Initial Novice XP row at signup |
| `log_activity_and_reward()` | SECURITY DEFINER | Empty | Activity event deduplication, first-activity reward and XP delegation |

All four are owned by `postgres`. Their security-definer mode and empty search path were verified in the live catalog.

## Verified trigger entry points

The live trigger inventory showed `log_activity_and_reward` attached to:

- `event_attendees`
- `events`
- `feed_posts`
- `group_members`
- `messages`
- `post_comments`

These triggers are part of the XP write path and must continue to execute after any browser-role privilege reduction.

## Important distinction

The daily-login function updates `user_xp` directly inside `claim_economy_reward_internal`; it does not delegate that adjustment to `award_xp_for_activity`. Any privilege change must preserve both paths.

The signup trigger also inserts the initial XP row. A migration that only grants execution to the activity-award function would therefore be incomplete.

## Safe next steps before a permission migration

1. Search every public function, trigger and Edge Function for all references to `user_xp`, not only the four confirmed functions above.
2. Inspect the exact trigger on `auth.users` for `handle_new_user` and confirm it remains installed.
3. Inspect all RLS policies and column/table grants on `user_xp`.
4. Verify all client code uses reads only and no direct insert/update/delete.
5. Test signup, daily-login XP, activity XP, VIP exclusions and level thresholds against a non-production database.
6. Only then prepare a narrowly scoped revoke migration, preserving trusted server-side writers.

No grants, functions, triggers, XP rows or other production data were changed in this review.
