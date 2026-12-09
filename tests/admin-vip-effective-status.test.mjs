import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const migration = readFileSync(
  path.join(root, 'supabase/migrations/20261209192500_report_effective_vip_status_in_admin_list.sql'),
  'utf8',
);

test('admin VIP listing reports expired stored memberships as inactive', () => {
  assert.match(migration, /coalesce\(p\.is_vip, false\)[\s\S]*p\.vip_expires_at is null or p\.vip_expires_at > pg_catalog\.now\(\)/i);
  assert.match(migration, /\) as is_vip/i);
  assert.match(migration, /order by[\s\S]*p\.vip_expires_at is null or p\.vip_expires_at > pg_catalog\.now\(\)/i);
});

test('admin VIP listing remains administrator-only and preserves its RPC signature', () => {
  assert.match(migration, /returns table\([\s\S]*user_id uuid[\s\S]*is_vip boolean[\s\S]*vip_expires_at timestamptz/i);
  assert.match(migration, /if auth\.uid\(\) is null or not exists[\s\S]*role = 'admin'/i);
  assert.match(migration, /revoke all on function public\.admin_list_vip_members\(\) from public, anon/i);
  assert.match(migration, /grant execute on function public\.admin_list_vip_members\(\) to authenticated, service_role/i);
});
