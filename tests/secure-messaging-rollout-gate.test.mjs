import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const sql = readFileSync(new URL('../docs/secure-messaging-rollout-gate.sql', import.meta.url), 'utf8').toLowerCase();
const docs = readFileSync(new URL('../docs/SECURE_MESSAGING_ROLLOUT.md', import.meta.url), 'utf8').toLowerCase();

test('messaging rollout gate checks direct browser writes', () => {
  for (const privilege of ['insert', 'update', 'delete']) {
    assert.ok(sql.includes(`has_table_privilege('authenticated', 'public.messages', '${privilege}')`));
    assert.ok(sql.includes(`has_table_privilege('anon', 'public.messages', '${privilege}')`));
  }
});

test('messaging rollout gate checks both server send RPCs and execute grants', () => {
  assert.ok(sql.includes("'send_dm_message'"));
  assert.ok(sql.includes("'send_group_message'"));
  assert.ok(sql.includes("has_function_privilege('authenticated'"));
  assert.ok(sql.includes("has_function_privilege('anon'"));
  assert.ok(sql.includes('proconfig'));
});

test('messaging rollout gate tracks the matching migration', () => {
  assert.ok(sql.includes("'20261114082500'"));
  assert.ok(sql.includes("'require_secure_message_rpc_writes'"));
  assert.ok(docs.includes('frontend first'));
  assert.ok(docs.includes('two-account'));
});

test('messaging rollout gate is read-only', () => {
  const executable = sql.replace(/--[^\n]*/g, '');
  assert.doesNotMatch(executable, /\b(insert\s+into|update\s+\w+|delete\s+from|alter\s+|drop\s+|create\s+|grant\s+|revoke\s+|truncate\s+)\b/i);
});
