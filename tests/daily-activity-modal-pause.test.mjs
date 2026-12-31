import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const source = await readFile(new URL('../src/components/DailyActivitiesFeature.tsx', import.meta.url), 'utf8');

test('closing a daily activity modal pauses its local game timer', () => {
  const closeHandler = source.match(/className="daily-game-close"[\s\S]*?onClick=\{\(\)=>\{([^}]*)\}\}/);
  assert.ok(closeHandler, 'daily activity close handler should exist');
  assert.match(closeHandler[1], /setGameActive\(false\)/);
  assert.match(closeHandler[1], /setSelected\(null\)/);
  assert.ok(
    closeHandler[1].indexOf('setGameActive(false)') < closeHandler[1].indexOf('setSelected(null)'),
    'pause the timer before unmounting the active activity state'
  );
});

test('Coin Drop resumes from the server-owned remaining time', () => {
  assert.match(source, /rpc\('start_daily_coin_drop'\)/);
  assert.match(source, /setGameSeconds\(Number\(session\.seconds_remaining\?\?60\)\)/);
});
