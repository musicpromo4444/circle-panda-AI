import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const source = readFileSync(path.join(root, 'src/components/VipCallControls.tsx'), 'utf8');
const start = source.slice(source.indexOf('async function start('), source.indexOf('async function accept('));

test('device permission is acquired before a server-side call is created', () => {
  assert.ok(start.indexOf('const stream=await media(type)') >= 0);
  assert.ok(start.indexOf('const stream=await media(type)') < start.indexOf("rpc('start_vip_private_call'"));
});

test('failed call setup releases any acquired local media tracks', () => {
  assert.match(start, /catch\(e\)\{cleanup\(\);setStatus\('idle'\)/);
});
