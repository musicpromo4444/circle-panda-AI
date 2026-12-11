import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const migration = readFileSync(
  path.join(root, 'supabase/migrations/20261207192200_make_daily_login_reward_profile_timezone_aware.sql'),
  'utf8',
);

test('daily login reward uses the member timezone and safely falls back to UTC', () => {
  assert.match(migration, /select p\.timezone[\s\S]*from public\.profiles p[\s\S]*where p\.id = v_uid/i);
  assert.match(migration, /pg_catalog\.pg_timezone_names[\s\S]*v_timezone := 'UTC'/i);
  assert.match(migration, /pg_catalog\.now\(\) at time zone v_timezone/i);
});

test('daily login claims serialize per member and reject a second claim on the same local date', () => {
  assert.match(migration, /pg_catalog\.pg_advisory_xact_lock\(pg_catalog\.hashtext\(v_uid::text\)\)/i);
  assert.match(migration, /e\.user_id = v_uid[\s\S]*e\.activity_key = 'daily_login'[\s\S]*\(e\.created_at at time zone v_timezone\)::date = v_today/i);
  assert.match(migration, /'already_claimed_today'/);
});

test('daily login reward remains authenticated-only and delegates XP to the established reward function', () => {
  assert.match(migration, /v_uid\s+uuid\s*:=\s*auth\.uid\(\)/i);
  assert.match(migration, /if v_uid is null then[\s\S]*raise exception 'Sign in is required'/i);
  assert.match(migration, /perform public\.award_xp_for_activity\(v_uid, 'daily_login', v_ref\)/i);
  assert.match(migration, /revoke all on function public\.award_daily_login_xp\(\) from public, anon/i);
  assert.match(migration, /grant execute on function public\.award_daily_login_xp\(\) to authenticated/i);
});
