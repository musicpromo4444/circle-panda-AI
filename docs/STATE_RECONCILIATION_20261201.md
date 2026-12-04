# Circle Panda release-state reconciliation — 2026-12-01

## Verified repository and database state

- GitHub default branch: `main`, head `1bcb0fbbd605082c3769494eb652461d450ee60e` at inspection.
- Supabase project: `chcyncvieekjousgzlrg` (Circle Panda Rebuilt), ACTIVE_HEALTHY, Postgres 17.11.
- Live migration ledger: 158 entries, latest `20261117080355`.
- Repository main: 165 migration SQL files.
- Ten repository migration sources are not in the live ledger. Do not apply them as a blind batch: review each migration against the deployed frontend, dependencies, and current live schema first.
- The repo had a duplicate migration version `20261129203000` assigned to both `daily_sponsor_quiz` and `remove_profile_avatar`. Supabase migration tracking uses version IDs, so distinct files sharing a version cannot both be recorded independently. The avatar-removal migration was renamed to `20261129203100` in this branch. Its SQL is unchanged.

## Pending repository migrations (snapshot)

```
20261129195000_profile_cosmetics_and_panda_secrets
20261129203000_daily_sponsor_quiz
20261129203100_remove_profile_avatar (renamed to resolve duplicate version)
20261129210000_complete_panda_secret_profile
20261129211000_secure_authenticated_secret_sending
20261129212000_profile_blocked_users_controls
20261129220000_fix_daily_sponsor_quiz_option_order
20261129230000_require_correct_daily_activity_answers
20261129233000_recover_failed_view_once_media_open
20261129235000_validate_group_message_payloads
```

## Outstanding release dependencies

- PR #4 (secure messaging write path) remains open/draft; current `main` sends group messages with direct table INSERT while DMs call `send_dm_message`. Do not revoke direct message INSERT until both paths are deployed.
- PR #7 (Daily Activities reward security) remains open/draft. Current live schema is behind the late-November main migrations; migration rollout needs a reviewed frontend/schema sequence.
- PR #8 (rollout checker) and PR #9 (security audit) remain open/draft; these are documentation/verification aids, not deployment.
- Live authenticated acceptance tests require real test accounts and must verify messaging, BC charge/idempotency, group membership/closure, view-once, and daily rewards.

## Safe next steps

1. Reconcile PR branches against current main; avoid merging stale branches with large App.tsx conflicts.
2. Resolve migration timestamp uniqueness and run repository CI.
3. Review the ten pending SQL sources and compare to live schema with read-only catalog queries.
4. Roll out frontend and migrations in dependency order only after acceptance checks and backups/recovery plan are ready.
5. Keep live database unchanged during this reconciliation.

This note is a state snapshot, not a claim that pending migrations are deployed or that E2E tests have passed.
