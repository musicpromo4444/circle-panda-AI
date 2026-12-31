import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const sql = readFileSync(new URL('../supabase/migrations/20261216160000_private_direct_message_media_storage.sql', import.meta.url), 'utf8').toLowerCase();

test('direct-message media bucket is private and constrained', () => {
  assert.match(sql, /'direct-message-media',[\s\S]*?false[\s\S]*?52428800/);
  assert.match(sql, /allowed_mime_types/);
});

test('uploads are limited to the authenticated sender and their conversation', () => {
  assert.match(sql, /for insert to authenticated/);
  assert.match(sql, /\(storage\.foldername\(name\)\)\[1\] = \(select auth\.uid\(\)\)::text/);
  assert.match(sql, /conversation_type in \('direct','dating'\)/);
});

test('reads require a matching persisted message and conversation membership', () => {
  assert.match(sql, /for select to authenticated/);
  assert.match(sql, /m\.media_path = storage\.objects\.name/);
  assert.match(sql, /cm\.user_id = \(select auth\.uid\(\)\)/);
});

test('general read policy excludes view-once attachments', () => {
  assert.match(sql, /coalesce\(m\.view_once, false\) = false/);
});

test('senders can clean up orphaned uploads but cannot delete persisted message media', () => {
  assert.match(sql, /for delete to authenticated/);
  assert.match(sql, /\(storage\.foldername\(name\)\)\[1\] = \(select auth\.uid\(\)\)::text/);
  assert.match(sql, /and not exists\s*\(\s*select 1\s*from public\.messages m\s*where m\.media_path = storage\.objects\.name\s*\)/);
});

test('no public bucket or public read policy is created', () => {
  assert.doesNotMatch(sql, /values\s*\([\s\S]*?'direct-message-media',[\s\S]*?true/);
  assert.doesNotMatch(sql, /for select to public/);
});
