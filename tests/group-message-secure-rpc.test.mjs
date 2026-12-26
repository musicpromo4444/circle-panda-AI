import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const source = await readFile(new URL('../src/App.tsx', import.meta.url), 'utf8');
const start = source.indexOf('  async function sendGroupMessage(');
const end = source.indexOf('\n  async function deleteGroupMessage(', start);
assert.ok(start >= 0 && end > start, 'group send handler must exist');
const handler = source.slice(start, end);

test('group chat sends through the server-authorized RPC, never direct message INSERT', () => {
  assert.match(handler, /supabase\.rpc\('send_group_message'/);
  assert.doesNotMatch(handler, /from\('messages'\)\.insert/);
  assert.match(handler, /p_group_id:\s*openGroupId/);
  assert.match(handler, /p_reply_to_id:/);
  assert.match(handler, /p_view_once:/);
  assert.match(handler, /p_media_path:/);
});

test('group send retries retain the idempotency key for an unchanged draft', () => {
  assert.match(source, /pendingGroupSend\s*=\s*useRef/);
  assert.match(handler, /pending\.key/);
  assert.match(handler, /pending\.signature !== signature/);
  assert.match(handler, /pendingGroupSend\.current = null/);
});

test('uploaded media path is reused on retry instead of uploading a duplicate object', () => {
  assert.match(handler, /groupMediaFile && !pending\.uploadedPath/);
  assert.match(handler, /pending\.uploadedPath =/);
  assert.doesNotMatch(handler, /storage\.from\('group-media'\)\.remove/);
});
