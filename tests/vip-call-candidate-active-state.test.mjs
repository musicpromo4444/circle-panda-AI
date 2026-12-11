import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const sql = readFileSync(new URL('../supabase/migrations/20261211153000_require_active_call_for_candidate_reads.sql', import.meta.url), 'utf8');

test('candidate reads require an authenticated call participant', () => {
  assert.match(sql, /auth\.uid\(\) is null or not exists/i);
  assert.match(sql, /c\.caller_id\s*=\s*auth\.uid\(\) or c\.recipient_id\s*=\s*auth\.uid\(\)/i);
});

test('candidate reads are limited to ringing or active calls', () => {
  assert.match(sql, /c\.status in \('ringing','active'\)/i);
});

test('both participants must retain active VIP membership', () => {
  assert.equal((sql.match(/p\.is_vip\s*=\s*true/g) || []).length, 2);
  assert.equal((sql.match(/p\.vip_expires_at is null or p\.vip_expires_at\s*>\s*pg_catalog\.now\(\)/g) || []).length, 2);
});

test('migration preserves candidate ordering and performs no direct table writes', () => {
  assert.match(sql, /order by cc\.created_at asc/i);
  assert.doesNotMatch(sql, /\b(insert into|update public\.|delete from)\b/i);
});
