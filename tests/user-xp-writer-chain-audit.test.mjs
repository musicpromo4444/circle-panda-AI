import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const sql = await readFile(new URL('../docs/user-xp-writer-chain-audit.sql', import.meta.url), 'utf8');
const doc = await readFile(new URL('../docs/USER_XP_WRITER_CHAIN_FINDINGS.md', import.meta.url), 'utf8');

test('XP writer audit remains read-only', () => {
  assert.match(sql, /information_schema\\.role_table_grants/);
  assert.match(sql, /pg_catalog\\.pg_proc/);
  assert.match(sql, /pg_catalog\\.pg_trigger/);
  assert.doesNotMatch(sql, /\\b(?:insert|update|delete|alter|drop|grant|revoke|truncate)\\s+/i);
});

test('audit covers all four verified XP writer functions', () => {
  for (const name of ['award_xp_for_activity', 'claim_economy_reward_internal', 'handle_new_user', 'log_activity_and_reward']) {
    assert.ok(sql.includes(name), 'missing ' + name);
    assert.ok(doc.includes(name), 'documentation missing ' + name);
  }
});

test('audit enumerates indirect activity trigger entry points', () => {
  assert.match(sql, /p\\.proname = 'log_activity_and_reward'/);
  for (const table of ['event_attendees', 'events', 'feed_posts', 'group_members', 'messages', 'post_comments']) {
    assert.ok(doc.includes(table), 'missing trigger source ' + table);
  }
});

test('documentation prohibits premature browser-write revocation', () => {
  assert.match(doc, /before a permission migration/i);
  assert.match(doc, /non-production database/i);
  assert.match(doc, /No grants, functions, triggers, XP rows/);
});
