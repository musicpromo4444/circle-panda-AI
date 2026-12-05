-- Wallet balances and ledger entries are server-controlled.
-- The application reads these rows directly, but all mutations must flow through
-- trusted SECURITY DEFINER RPCs/triggers or the service role.
revoke insert, update, delete on table public.wallet_accounts
  from public, anon, authenticated;

revoke insert, update, delete on table public.wallet_transactions
  from public, anon, authenticated;

-- Preserve the intended read-only client access.
grant select on table public.wallet_accounts to authenticated;
grant select on table public.wallet_transactions to authenticated;
