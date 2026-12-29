import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const migration = readFileSync(new URL('../supabase/migrations/20261225185422_secure_paginated_wallet_transaction_history.sql', import.meta.url), 'utf8');
const app = readFileSync(new URL('../src/App.tsx', import.meta.url), 'utf8');

test('wallet history RPC is scoped to the authenticated member', () => {
  assert.match(migration, /auth\\.uid\\(\\) is not null/i);
  assert.match(migration, /wt\\.user_id = \\(select auth\\.uid\\(\\)\\)/i);
  assert.match(migration, /revoke all on function .* from public, anon/i);
  assert.match(migration, /grant execute .* to authenticated/i);
});

test('wallet history uses stable keyset pagination and bounded page sizes', () => {
  assert.match(migration, /\\(wt\\.created_at, wt\\.id\\) < \\(p_before_created_at, p_before_id\\)/i);
  assert.match(migration, /least\\(coalesce\\(p_limit, 20\\), 50\\)/i);
  assert.match(migration, /wallet_transactions_user_created_id_idx/i);
});

test('wallet UI loads an initial page and can append later pages', () => {
  assert.match(app, /rpc\\('get_my_wallet_transactions'/);
  assert.match(app, /p_before_created_at: last\\.created_at, p_before_id: last\\.id/);
  assert.match(app, /Load more activity/);
});
