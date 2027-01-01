import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const component = readFileSync(new URL('../src/components/VipCallControls.tsx', import.meta.url), 'utf8');
const migration = readFileSync(new URL('../supabase/migrations/20261230193500_add_vip_call_heartbeats.sql', import.meta.url), 'utf8');

test('active VIP call clients send bounded periodic server heartbeats', () => {
  assert.match(component, /heartbeat_vip_private_call/);
  assert.match(component, /\},12000\)/);
  assert.match(component, /clearInterval\(heartbeatTimer\)/);
});

test('heartbeat RPC updates only the authenticated call participant and checks both VIP memberships', () => {
  assert.match(migration, /WHERE c\.id=p_call_id AND \(c\.caller_id=auth\.uid\(\) OR c\.recipient_id=auth\.uid\(\)\)/);
  assert.match(migration, /p\.id=v_call\.caller_id AND p\.is_vip=true/);
  assert.match(migration, /p\.id=v_call\.recipient_id AND p\.is_vip=true/);
  assert.match(migration, /caller_heartbeat_at=v_now/);
  assert.match(migration, /recipient_heartbeat_at=v_now/);
});

test('active calls expire after 45 seconds without the other participant heartbeat', () => {
  assert.equal((migration.match(/interval '45 seconds'/g) ?? []).length, 3);
  assert.match(migration, /status='ended',ended_at=v_now/);
});

test('heartbeat RPC is executable by authenticated users only', () => {
  assert.match(migration, /REVOKE ALL ON FUNCTION public\.heartbeat_vip_private_call\(uuid\) FROM PUBLIC, anon/);
  assert.match(migration, /GRANT EXECUTE ON FUNCTION public\.heartbeat_vip_private_call\(uuid\) TO authenticated/);
});

test('new call attempts lazily expire active calls after both clients disappear', () => {
  assert.match(migration, /CREATE OR REPLACE FUNCTION public\.start_vip_private_call/);
  assert.match(migration, /LEAST\(c\.caller_heartbeat_at,c\.recipient_heartbeat_at\)/);
  assert.match(migration, /c\.status='active'/);
  assert.match(migration, /interval '45 seconds'/);
});

test('heartbeat columns are initialized for both participants on every new call', () => {
  assert.match(migration, /ADD COLUMN caller_heartbeat_at timestamptz NOT NULL DEFAULT pg_catalog\.now\(\)/);
  assert.match(migration, /ADD COLUMN recipient_heartbeat_at timestamptz NOT NULL DEFAULT pg_catalog\.now\(\)/);
});

test('heartbeat expiry does not install or depend on pg_cron', () => {
  assert.doesNotMatch(migration, /CREATE\s+EXTENSION[^;]*pg_cron/i);
  assert.doesNotMatch(migration, /cron\.schedule\s*\(/i);
  assert.match(migration, /LEAST\(c\.caller_heartbeat_at,c\.recipient_heartbeat_at\)/);
});

test('call-start rejects null and unsupported call types before database writes', () => {
  assert.match(migration, /IF p_call_type IS NULL OR p_call_type NOT IN \('voice','video'\) THEN[\s\S]*RAISE EXCEPTION 'Unsupported call type'/);
  assert.ok(migration.indexOf('IF p_call_type IS NULL') < migration.indexOf('INSERT INTO public.vip_private_calls'));
});
