import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const sql = readFileSync(new URL('../docs/user-xp-write-access-preflight.sql', import.meta.url), 'utf8');
const guide = readFileSync(new URL('../docs/USER_XP_WRITE_ACCESS_PREFLIGHT.md', import.meta.url), 'utf8');

test('user_xp preflight is read-only and contains no mutation statements', () => {
  const statements = sql.split(';').map((part) => part.replace(/^\\s*--.*$/gm, '').trim()).filter(Boolean);
  assert.ok(statements.length >= 5);
  for (const statement of statements) {
    assert.match(statement, /^select\\b/i, statement.slice(0, 100));
    assert.doesNotMatch(statement, /\\b(insert|update|delete|truncate|alter|drop|create|grant|revoke|comment)\\b/i);
  }
});

test('preflight checks RLS, owner policies, and authenticated versus anonymous mutation ACLs', () => {
  assert.match(sql, /relrowsecurity/i);
  assert.match(sql, /pg_policy/i);
  assert.match(sql, /pg_get_expr\\(polqual/i);
  assert.match(sql, /has_table_privilege\\('authenticated'/i);
  assert.match(sql, /has_table_privilege\\('anon'/i);
  for (const privilege of ['INSERT', 'UPDATE', 'DELETE']) {
    assert.ok(sql.includes("'" + privilege + "'"));
  }
});

test('preflight inventories function and trigger writer dependencies before any future revoke', () => {
  assert.match(sql, /pg_get_functiondef\\(p\\.oid\\).*user_xp/is);
  assert.match(sql, /pg_trigger/i);
  assert.match(sql, /pg_get_triggerdef/i);
  assert.match(guide, /award_xp_for_activity/);
  assert.match(guide, /claim_economy_reward_internal/);
  assert.match(guide, /handle_new_user/);
  assert.match(guide, /log_activity_and_reward/);
});

test('operator guide forbids privilege changes until the full writer chain is reviewed', () => {
  assert.match(guide, /Do not apply it as part of this audit/i);
  assert.match(guide, /complete call chain/i);
  assert.match(guide, /real authenticated test accounts/i);
});
