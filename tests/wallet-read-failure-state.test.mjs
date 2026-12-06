import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const source = await readFile(new URL('../src/App.tsx', import.meta.url), 'utf8');
const start = source.indexOf('function WalletFeature(');
const end = source.indexOf('\ntype GroupRow', start);
assert.ok(start >= 0 && end > start, 'WalletFeature component must exist');
const wallet = source.slice(start, end);

test('wallet read failures are represented explicitly', () => {
  assert.match(wallet, /const \[loadError, setLoadError\] = useState\(false\)/);
  assert.match(wallet, /setLoadError\(true\)/);
  assert.match(wallet, /setNotice\('Your wallet could not be verified\./);
});

test('wallet snapshot errors are checked before applying partial data', () => {
  const errorCheck = wallet.indexOf('const error = walletResult.error || xpResult.error');
  const firstBalanceWrite = wallet.indexOf('setBcBalance(');
  assert.ok(errorCheck >= 0, 'all wallet snapshot read errors must be checked');
  assert.ok(firstBalanceWrite > errorCheck, 'no partial/default balance should be applied before the complete snapshot succeeds');
  assert.match(wallet, /if \(error\) \{[\s\S]*?setLoadError\(true\);[\s\S]*?return;/);
});

test('unverified wallet state is hidden behind an explicit retry action', () => {
  assert.match(wallet, /if \(loadError\) return <section[\s\S]*?role="alert"/);
  assert.match(wallet, /Your balances and history are hidden/);
  assert.match(wallet, /onClick=\{\(\) => void load\(\)\}/);
});

test('wallet component remains read-only for account balances and transactions', () => {
  assert.doesNotMatch(wallet, /\.from\(['"]wallet_accounts['"]\)\.(insert|upsert|update|delete)\(/);
  assert.doesNotMatch(wallet, /\.from\(['"]wallet_transactions['"]\)\.(insert|upsert|update|delete)\(/);
});
