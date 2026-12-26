import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const sql = await readFile(new URL('../docs/direct-message-media-ownership-preflight.sql', import.meta.url), 'utf8');
const doc = await readFile(new URL('../docs/DIRECT_MESSAGE_MEDIA_OWNERSHIP_PREFLIGHT.md', import.meta.url), 'utf8');

test('direct-message media preflight is read-only', () => {
  assert.match(sql, /pg_get_functiondef/i);
  assert.match(sql, /from storage\.buckets/i);
  assert.match(sql, /from pg_policies/i);
  assert.match(sql, /has_function_privilege/i);
  assert.doesNotMatch(sql, /\b(insert|update|delete|alter|drop|create|grant|revoke)\s+(into|table|policy|function|on|execute)?\b/i);
});

test('preflight checks sender ownership without assuming an unknown path convention', () => {
  assert.match(sql, /contains_media_owner_guard/i);
  assert.match(sql, /auth\\?\.uid|v_uid|sender_id/i);
  assert.match(doc, /Do not apply a speculative path-prefix migration/i);
});

test('documentation distinguishes missing validation from proven file disclosure', () => {
  assert.match(doc, /not proof that another user's private file is currently readable/i);
  assert.match(doc, /actual direct-message bucket/i);
});
