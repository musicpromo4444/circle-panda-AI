# Wallet read-failure behavior

## Change
The Wallet screen now treats its balance, XP, transaction history, economy settings, package list, and administrator-role reads as one verified snapshot. If any read fails, the screen does not render default zero values or a misleading empty history. It displays a retry state and keeps stored data untouched.

## Backend contract
- `wallet_accounts` and `wallet_transactions` are read through the authenticated Supabase client under their existing RLS policies.
- `user_xp` and `economy_settings` remain read-only in this feature.
- Coin packages are loaded through `get_coin_packages`.
- Balance-changing operations remain server-owned; this UI does not write directly to wallet tables.
- No schema or permission change is required.

## Verification
The live project `chcyncvieekjousgzlrg` was inspected read-only. RLS is enabled on `wallet_accounts`, `wallet_transactions`, `user_xp`, and `economy_settings`. Authenticated has SELECT on the first, second, and fourth; `user_xp` currently has broader table grants and requires a separate call-site and policy audit before any privilege change.

Run `npm test` and `npm run build` before merging. Authenticated multi-account wallet testing and payment-provider verification remain separate acceptance gates.
