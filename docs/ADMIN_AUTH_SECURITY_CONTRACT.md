# Administrator sign-in security contract

Circle Panda has a separate administrator sign-in mode. The browser first authenticates through Supabase Auth, obtains the verified user identity with `auth.getUser()`, and then reads only that user's `user_roles` row for `role = 'admin'`.

## Required fail-closed behavior

- An unavailable/ambiguous Auth identity must not enter the admin area.
- A role-query error signs out the just-authenticated session and reports that verification failed.
- A missing admin row signs out the session and denies access.
- Navigation to the Admin control room happens only after the role query succeeds and returns a row.
- Regular member sign-in does not require an admin role.

## Live database contract checked for project `chcyncvieekjousgzlrg`

Read-only catalog inspection on 2026-12-02 confirmed:

- `public.user_roles` has RLS enabled.
- The authenticated role has SELECT only.
- The only row policy is `users can see their own roles`, with predicate `auth.uid() = user_id`.
- No anon table grant was returned.

The UI's role lookup therefore relies on a user-scoped database policy; it does not trust a client-provided user ID as authority. The application must continue to keep role assignment restricted to trusted administrative/database paths.

## Regression coverage

`tests/admin-auth-fail-closed.test.mjs` checks identity verification, user-scoped role lookup, sign-out on query errors and missing roles, and that Admin navigation occurs only after a positive role result.

These are source-contract tests. They do not substitute for a live authenticated browser test with both an administrator and a normal member.
