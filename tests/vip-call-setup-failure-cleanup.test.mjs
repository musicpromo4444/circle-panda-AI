import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const source = readFileSync(new URL('../src/components/VipCallControls.tsx', import.meta.url), 'utf8');

test('failed VIP call setup ends a server call that was already created', () => {
  const start = source.slice(source.indexOf('async function start('), source.indexOf('async function accept('));
  assert.match(start, /const createdCallId=callIdRef\.current/);
  assert.match(start, /end_vip_private_call/);
  assert.match(start, /p_status:'ended'/);
  assert.ok(start.indexOf('end_vip_private_call') < start.indexOf("callIdRef.current='';"));
});

test('failed VIP call setup still releases local media and resets UI state', () => {
  const start = source.slice(source.indexOf('async function start('), source.indexOf('async function accept('));
  assert.match(start, /cleanup\(\);setActive\(null\);setStatus\('idle'\)/);
});
