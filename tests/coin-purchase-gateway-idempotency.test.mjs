import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const migration = readFileSync(
  path.join(root, 'supabase/migrations/20261218192000_prevent_reusing_paystack_transaction_for_coin_orders.sql'),
  'utf8',
);

test('a Paystack gateway transaction can credit at most one coin purchase order', () => {
  assert.match(migration, /create unique index if not exists coin_purchase_orders_gateway_transaction_id_key/i);
  assert.match(migration, /on public\.coin_purchase_orders\s*\(gateway_transaction_id\)/i);
  assert.match(migration, /where gateway_transaction_id is not null/i);
});

test('orders without a gateway transaction ID remain valid while pending', () => {
  assert.match(migration, /where gateway_transaction_id is not null/i);
  assert.doesNotMatch(migration, /alter table[\s\S]*gateway_transaction_id[\s\S]*not null/i);
});
