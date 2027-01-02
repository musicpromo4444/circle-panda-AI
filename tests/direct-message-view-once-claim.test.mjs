import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const sql = readFileSync(new URL('../supabase/migrations/20270102151100_atomic_direct_message_view_once_claim.sql', import.meta.url), 'utf8').toLowerCase();

test('one-time claims are unique per message and recipient', () => {
  assert.match(sql, /primary key\s*\(message_id, user_id\)/);
  assert.match(sql, /on conflict\s*\(message_id, user_id\) do nothing/);
  assert.match(sql, /return v_inserted = 1/);
});

test('only authenticated conversation recipients can claim one-time direct or dating media', () => {
  assert.match(sql, /auth\.uid\(\)/);
  assert.match(sql, /conversation_type in \('direct', 'dating'\)/);
  assert.match(sql, /conversation_members cm/);
  assert.match(sql, /v_sender = v_uid/);
  assert.match(sql, /coalesce\(v_view_once, false\)/);
});

test('claim records are private and RPC execution is authenticated-only', () => {
  assert.match(sql, /enable row level security/);
  assert.match(sql, /grant select on table public\\.direct_message_media_views to authenticated/);
  assert.match(sql, /using \\(user_id = \\(select auth\\.uid\\(\\)\\)\\)/);
  assert.match(sql, /revoke all on table public\.direct_message_media_views from public, anon, authenticated/);
  assert.match(sql, /revoke all on function public\.claim_direct_message_media_view_once\(uuid\) from public, anon/);
  assert.match(sql, /grant execute on function public\.claim_direct_message_media_view_once\(uuid\) to authenticated/);
});

test('storage reads of one-time media require a successful recipient claim', () => {
  assert.match(sql, /for select to authenticated/);
  assert.match(sql, /join public\.direct_message_media_views v on v\.message_id = m\.id/);
  assert.match(sql, /m\.view_once = true/);
  assert.match(sql, /v\.user_id = \(select auth\.uid\(\)\)/);
  assert.match(sql, /m\.sender_id <> \(select auth\.uid\(\)\)/);
});

test('migration documents short-lived signed URL requirement', () => {
  assert.match(sql, /60 second/);
});
