import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const migration = readFileSync(
  path.join(root, 'supabase/migrations/20261215194321_expire_unanswered_vip_calls.sql'),
  'utf8',
);

test('unanswered ringing calls expire after sixty seconds before a new call is checked', () => {
  assert.match(migration, /status = 'missed'[\s\S]*created_at < pg_catalog\.now\(\) - interval '60 seconds'/i);
  assert.ok(migration.indexOf("status = 'missed'") < migration.indexOf("c.status in ('ringing','active')"));
  assert.match(migration, /set status = 'missed', ended_at = pg_catalog\.now\(\)/i);
});

test('incoming-call polling also cleans up stale ringing calls for the recipient', () => {
  assert.match(migration, /where recipient_id = auth\.uid\(\)[\s\S]*status = 'ringing'[\s\S]*interval '60 seconds'/i);
  assert.match(migration, /create or replace function public\.get_my_incoming_vip_calls\(\)[\s\S]*language plpgsql[\s\S]*volatile/i);
  assert.match(migration, /and c\.status in \('ringing','active'\)/i);
});

test('call creation keeps two-person, active-VIP and concurrency guards', () => {
  assert.match(migration, /v_member_count <> 2/i);
  assert.match(migration, /p\.id = v_uid[\s\S]*p\.vip_expires_at > pg_catalog\.now\(\)/i);
  assert.match(migration, /p\.id = v_other[\s\S]*p\.vip_expires_at > pg_catalog\.now\(\)/i);
  assert.match(migration, /pg_advisory_xact_lock[\s\S]*hashtextextended\(p_thread_id::text, 0\)/i);
});

test('both RPCs remain authenticated-only', () => {
  assert.match(migration, /revoke all on function public\.start_vip_private_call\(uuid,text\) from public, anon/i);
  assert.match(migration, /grant execute on function public\.start_vip_private_call\(uuid,text\) to authenticated/i);
  assert.match(migration, /revoke all on function public\.get_my_incoming_vip_calls\(\) from public, anon/i);
  assert.match(migration, /grant execute on function public\.get_my_incoming_vip_calls\(\) to authenticated/i);
});
