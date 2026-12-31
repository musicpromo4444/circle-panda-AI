import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const sql = readFileSync(new URL('../supabase/migrations/20261213153000_validate_dm_media_object_owner.sql', import.meta.url), 'utf8');

test('DM attachment must exist in storage and be owned by auth.uid()', () => {
  assert.match(sql, /from storage\.objects so[\s\S]*so\.name = p_media_path[\s\S]*so\.owner = v_uid[\s\S]*so\.owner_id = v_uid::text/i);
  assert.match(sql, /Attachment must be an uploaded object owned by the sender/);
});

test('ownership validation runs before message insertion', () => {
  assert.ok(sql.indexOf('from storage.objects') < sql.indexOf('insert into public.messages'));
});

test('secure RPC keeps definer search path empty and authenticated-only execution', () => {
  assert.match(sql, /security definer[\s\S]*set search_path = ''/i);
  assert.match(sql, /revoke all on function public\.send_dm_message\(uuid,text,text,text,text\) from public, anon/i);
  assert.match(sql, /grant execute on function public\.send_dm_message\(uuid,text,text,text,text\) to authenticated/i);
});

test('migration does not alter storage policies or delete application data', () => {
  assert.doesNotMatch(sql, /\b(drop policy|create policy|delete from|truncate|drop table)\b/i);
});
