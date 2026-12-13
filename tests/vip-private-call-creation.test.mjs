import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const migration = readFileSync(
  path.join(root, 'supabase/migrations/20261213193000_serialize_private_vip_call_creation.sql'),
  'utf8',
);

test('private VIP calls require exactly two conversation members including the caller', () => {
  assert.match(migration, /count\(\*\)[\s\S]*into v_member_count/i);
  assert.match(migration, /v_member_count <> 2/i);
  assert.match(migration, /own\.user_id = v_uid/i);
  assert.match(migration, /Private calls require a two-member conversation/i);
});

test('private VIP call creation serializes active-call checks per conversation', () => {
  assert.match(migration, /pg_advisory_xact_lock/i);
  assert.match(migration, /hashtextextended\(p_thread_id::text, 0\)/i);
  assert.ok(migration.indexOf('pg_advisory_xact_lock') < migration.indexOf("c.status in ('ringing','active')"));
  assert.match(migration, /A call is already active for this conversation/i);
});

test('both participants must have unexpired VIP membership', () => {
  assert.match(migration, /p\.id = v_uid[\s\S]*p\.vip_expires_at > pg_catalog\.now\(\)/i);
  assert.match(migration, /p\.id = v_other[\s\S]*p\.vip_expires_at > pg_catalog\.now\(\)/i);
});

test('RPC remains authenticated-only with a hardened search path', () => {
  assert.match(migration, /security definer[\s\S]*set search_path = ''/i);
  assert.match(migration, /revoke all on function public\.start_vip_private_call\(uuid,text\) from public, anon/i);
  assert.match(migration, /grant execute on function public\.start_vip_private_call\(uuid,text\) to authenticated/i);
});
