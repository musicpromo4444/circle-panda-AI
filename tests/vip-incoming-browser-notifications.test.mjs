import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const source = readFileSync(new URL('../src/components/VipCallControls.tsx', import.meta.url), 'utf8');

test('incoming VIP calls notify only when browser permission was already granted', () => {
  assert.match(source, /Notification\.permission\s*!==\s*'granted'/);
  assert.doesNotMatch(source, /Notification\.requestPermission/);
});

test('background call notifications are deduplicated and focus the app on click', () => {
  assert.match(source, /notifiedCallIdsRef\.current\.has\(call\.id\)/);
  assert.match(source, /document\.visibilityState\s*===\s*'visible'/);
  assert.match(source, /notification\.onclick\s*=\s*\(\)\s*=>\s*\{window\.focus\(\)/);
});
