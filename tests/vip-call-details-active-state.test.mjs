import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const sql = await readFile(
  new URL('../supabase/migrations/20261217150000_require_active_state_for_vip_call_details.sql', import.meta.url),
  'utf8',
);

test('VIP call detail lookup only selects ringing or active calls', () => {
  assert.match(sql, /and\s+status\s+in\s*\('ringing',\s*'active'\)/i);
});

test('VIP call detail lookup remains limited to an authenticated participant', () => {
  assert.match(sql, /if\s+auth\.uid\(\)\s+is\s+null/i);
  assert.match(sql, /caller_id\s*=\s*auth\.uid\(\)\s+or\s+recipient_id\s*=\s*auth\.uid\(\)/i);
});

test('both participants must retain active VIP membership', () => {
  assert.equal((sql.match(/p\.is_vip\s*=\s*true/g) ?? []).length, 2);
  assert.equal((sql.match(/p\.vip_expires_at\s+is\s+null/g) ?? []).length, 2);
});

test('RPC execution remains authenticated-only and search path is empty', () => {
  assert.match(sql, /security\s+definer\s+set\s+search_path\s*=\s*''/i);
  assert.match(sql, /revoke\s+all\s+on\s+function\s+public\.get_vip_call\(uuid\)\s+from\s+public,\s*anon/i);
  assert.match(sql, /grant\s+execute\s+on\s+function\s+public\.get_vip_call\(uuid\)\s+to\s+authenticated/i);
});
