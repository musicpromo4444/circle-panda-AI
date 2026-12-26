import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const app = readFileSync(new URL('../src/App.tsx', import.meta.url), 'utf8');
const exportStart = app.indexOf('async function exportData()');
const exportEnd = app.indexOf('\n }\n return <section className="feature-panel profile-feature-panel"', exportStart);
assert.ok(exportStart >= 0 && exportEnd > exportStart, 'account export function must be present');
const exportSource = app.slice(exportStart, exportEnd);

test('account export retrieves wallet history through the authenticated paginated RPC', () => {
  assert.match(exportSource, /rpc\('get_my_wallet_transactions'/);
  assert.match(exportSource, /p_limit:50/);
  assert.match(exportSource, /p_before_created_at:walletCursor\?\.created_at\?\?null/);
  assert.match(exportSource, /p_before_id:walletCursor\?\.id\?\?null/);
});

test('account export advances by the last row and stops only on a short page', () => {
  assert.match(exportSource, /if\(page\.length<50\)break/);
  assert.match(exportSource, /walletCursor=\{created_at:last\.created_at,id:last\.id\}/);
});

test('account export fails closed when any wallet page cannot be read', () => {
  assert.match(exportSource, /if\(error\)\{setNotice\('Your export could not include wallet history:'/);
  assert.doesNotMatch(exportSource, /from\('wallet_transactions'\)/);
});
