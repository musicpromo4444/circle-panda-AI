# Daily Activities administrator role verification

The administrator-only Daily Activities view reads the signed-in user's own `public.user_roles` row. The database is the authorization boundary: the browser never supplies an authority-bearing role value to a write RPC.

## Frontend behavior

- A positive `role = 'admin'` row enables the admin-only controls.
- A missing row leaves admin controls hidden.
- A role-query error explicitly keeps admin controls hidden and displays a retry-oriented error message. A transient database/network failure is not silently presented as an ordinary non-admin account.
- Campaign creation, schedule changes, and other privileged writes remain server-validated by their existing authenticated administrator RPCs. Hiding controls is UX only, not authorization.

## Backend contract

- Read: `public.user_roles`, filtered by the authenticated user ID and `role = 'admin'`.
- Required database protection: RLS enabled; authenticated SELECT restricted to the caller's own `user_id`; no anonymous SELECT grant.
- Privileged mutations continue through their existing RPCs, which independently check `auth.uid()` against the administrator role. No browser-supplied user ID is trusted for authorization.

## Rollout

No migration is introduced because this change relies on the existing role table/RLS and existing privileged RPCs. The new error state is covered by source-contract tests; a live authenticated admin/non-admin browser test remains required.
