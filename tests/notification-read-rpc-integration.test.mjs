import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const app = readFileSync(new URL('../src/App.tsx', import.meta.url), 'utf8');
const start = app.indexOf('async function markNotificationRead');
const end = app.indexOf('async function openNotification', start);
assert.notEqual(start, -1, 'notification read handlers must exist');
assert.notEqual(end, -1, 'notification handler boundary must exist');
const handlers = app.slice(start, end);

test('single notification read uses the authenticated RPC, not a browser UPDATE', () => {
  assert.match(handlers, /rpc\('mark_notifications_read'/);
  assert.match(handlers, /p_notification_id:\s*notification\.id/);
  assert.doesNotMatch(handlers, /from\('notifications'\)[\s\S]*?\.update\(/);
});

test('mark-all read uses a null target and trusts the server affected-row count', () => {
  assert.match(handlers, /p_notification_id:\s*null/);
  assert.match(handlers, /Number\(changed \?\? 0\)/);
});

test('failed or no-op RPC refreshes persisted notification state', () => {
  assert.match(handlers, /if \(Number\(changed \?\? 0\) < 1\)\s*\{\s*await loadNotifications\(\)/);
  assert.match(handlers, /catch \(error\)[\s\S]*?await loadNotifications\(\)/);
});
