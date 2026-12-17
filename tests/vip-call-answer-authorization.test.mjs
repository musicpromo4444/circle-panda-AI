import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const migration = readFileSync(
  path.join(root, 'supabase/migrations/20261217195000_make_vip_call_answer_atomic_and_authorized.sql'),
  'utf8',
);

test('only the authenticated recipient can atomically accept a live call', () => {
  assert.match(migration, /c\.recipient_id = auth\.uid\(\)/i);
  assert.match(migration, /c\.status in \('ringing', 'active'\)/i);
  assert.match(migration, /set answer = p_answer,[\s\S]*status = 'active'/i);
  assert.match(migration, /if not found then[\s\S]*raise exception/i);
});

test('acceptance requires both caller and recipient to retain active VIP', () => {
  assert.match(migration, /p\.id = c\.caller_id[\s\S]*p\.is_vip = true[\s\S]*p\.vip_expires_at > pg_catalog\.now\(\)/i);
  assert.match(migration, /p\.id = c\.recipient_id[\s\S]*p\.is_vip = true[\s\S]*p\.vip_expires_at > pg_catalog\.now\(\)/i);
});

test('missing SDP answer is rejected and accepted_at is set only on acceptance', () => {
  assert.match(migration, /if p_answer is null[\s\S]*A call answer is required/i);
  assert.match(migration, /accepted_at = coalesce\(c\.accepted_at, pg_catalog\.now\(\)\)/i);
});

test('answer RPC remains unavailable to anonymous and public roles', () => {
  assert.match(migration, /revoke all on function public\.set_vip_call_answer\(uuid,jsonb\) from public, anon/i);
  assert.match(migration, /grant execute on function public\.set_vip_call_answer\(uuid,jsonb\) to authenticated/i);
});
