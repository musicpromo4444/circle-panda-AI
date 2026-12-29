import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const source = readFileSync(new URL('../src/components/VipCallControls.tsx', import.meta.url), 'utf8');

test('VIP calls tolerate brief network disconnections before ending', () => {
  assert.match(source, /pc\.connectionState==='disconnected'/);
  assert.match(source, /window\.setTimeout\([\s\S]*?\},15000\)/);
  assert.match(source, /pcRef\.current===pc&&pc\.connectionState==='disconnected'/);
  assert.match(source, /clearTimeout\(disconnectTimerRef\.current\)/);
});

test('VIP calls clear the disconnect grace timer after reconnection and cleanup', () => {
  assert.match(source, /pc\.connectionState==='connected'[\s\S]*?clearTimeout\(disconnectTimerRef\.current\)/);
  assert.match(source, /function cleanup\(\)[\s\S]*?clearTimeout\(disconnectTimerRef\.current\)/);
});

test('failed or persistently disconnected calls are closed through the authorized end-call RPC', () => {
  assert.match(source, /connectionState==='failed'[\s\S]*?end\('ended',id\)/);
  assert.match(source, /connectionState==='disconnected'[\s\S]*?end\('ended',id\)/);
});
