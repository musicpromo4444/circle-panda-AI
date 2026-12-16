import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const migration = readFileSync(
  path.join(root, 'supabase/migrations/20261216184833_keep_vip_call_ringing_until_recipient_accepts.sql'),
  'utf8',
);

test('publishing an offer does not mark an unanswered call active or accepted', () => {
  assert.match(migration, /set offer = p_offer/i);
  assert.doesNotMatch(migration, /set offer\s*=\s*p_offer\s*,\s*status\s*=\s*'active'/i);
  assert.doesNotMatch(migration, /accepted_at\s*=\s*coalesce/i);
});

test('offer updates remain limited to the authenticated caller and live call states', () => {
  assert.match(migration, /c\.caller_id = auth\.uid\(\)/i);
  assert.match(migration, /c\.status in \('ringing','active'\)/i);
  assert.match(migration, /p\.id = c\.caller_id[\s\S]*p\.vip_expires_at > pg_catalog\.now\(\)/i);
  assert.match(migration, /p\.id = c\.recipient_id[\s\S]*p\.vip_expires_at > pg_catalog\.now\(\)/i);
});

test('offer RPC remains authenticated-only and rejects missing offers', () => {
  assert.match(migration, /if auth\.uid\(\) is null/i);
  assert.match(migration, /if p_offer is null/i);
  assert.match(migration, /revoke all on function public\.set_vip_call_offer\(uuid,jsonb\) from public, anon/i);
  assert.match(migration, /grant execute on function public\.set_vip_call_offer\(uuid,jsonb\) to authenticated/i);
});
