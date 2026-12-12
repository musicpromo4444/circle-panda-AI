import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const migration = readFileSync(
  path.join(root, 'supabase/migrations/20261212195500_allow_daily_login_xp_after_vip_expiry.sql'),
  'utf8',
);

test('daily BC reward grants XP to normal and expired-VIP members', () => {
  assert.match(migration, /and coalesce\\(p\\.is_vip,false\\)[\\s\\S]*and \\(p\\.vip_expires_at is null or p\\.vip_expires_at>now\\(\\)\\)/i);
  assert.match(migration, /where ux\\.user_id=v_user_id[\\s\\S]*not exists\\([\\s\\S]*from public\\.profiles p/i);
});

test('permanent and active VIP memberships remain excluded from daily-login XP', () => {
  assert.match(migration, /p\\.vip_expires_at is null or p\\.vip_expires_at>now\\(\\)/i);
});

test('daily BC reward retains authenticated access, wallet row locking, and duplicate-day protection', () => {
  assert.match(migration, /v_user_id uuid := auth\\.uid\\(\\)/i);
  assert.match(migration, /for update/i);
  assert.match(migration, /Daily reward already claimed today/i);
  assert.match(migration, /set search_path to ''/i);
});
