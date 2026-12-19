import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const migration = readFileSync(
  path.join(root, 'supabase/migrations/20261219183700_paid_coin_orders_require_gateway_transaction_id.sql'),
  'utf8',
);

test('paid coin orders must carry a non-empty gateway transaction ID', () => {
  assert.match(migration, /status\s*<>\s*'paid'/i);
  assert.match(migration, /nullif\(btrim\(gateway_transaction_id\),\s*''\)\s+is\s+not\s+null/i);
  assert.match(migration, /validate constraint coin_purchase_orders_paid_requires_gateway_id/i);
});

test('pending and failed orders are not required to have a gateway transaction ID', () => {
  assert.match(migration, /status\s*<>\s*'paid'\s+or/i);
  assert.doesNotMatch(migration, /alter column gateway_transaction_id set not null/i);
});
