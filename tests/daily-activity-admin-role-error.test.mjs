import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const source = readFileSync(new URL('../src/components/DailyActivitiesFeature.tsx', import.meta.url), 'utf8');

test('admin-only Daily Activities fails closed and explains role lookup failures', () => {
  const start = source.indexOf('if (adminOnly && roleResult.error)');
  const end = source.indexOf('setLoading(false)', start);
  assert.ok(start >= 0 && end > start, 'admin role error branch must exist');
  const branch = source.slice(start, end);
  assert.match(branch, /setIsAdmin\(false\)/);
  assert.match(branch, /setNotice\(['"]Administrator access could not be verified/);
});

test('admin tools remain gated on a positive role result', () => {
  assert.match(source, /setIsAdmin\(adminOnly && Boolean\(roleResult\.data\)\)/);
  assert.match(source, /adminOnly && isAdmin &&/);
});
