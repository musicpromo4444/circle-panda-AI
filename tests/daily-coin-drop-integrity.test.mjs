import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const coinDropSql = readFileSync(
  path.join(root, 'supabase/migrations/20261022174703_daily_coin_drop_server_economy.sql'),
  'utf8',
);
const activitySql = readFileSync(
  path.join(root, 'supabase/migrations/20261022182751_recover_daily_activity_attempts_and_validate_coin_drop.sql'),
  'utf8',
);
const feature = readFileSync(
  path.join(root, 'src/components/DailyActivitiesFeature.tsx'),
  'utf8',
);

test('Coin Drop sessions are unique per member and activity day', () => {
  assert.match(coinDropSql, /unique\s*\(user_id,\s*cycle_start_date,\s*day_number\)/i);
  assert.match(coinDropSql, /on conflict\s*\(user_id,\s*cycle_start_date,\s*day_number\)\s*do nothing/i);
});

test('Coin Drop actions are owned, serialized, bounded, and time-limited', () => {
  assert.match(coinDropSql, /where id\s*=\s*p_session_id and user_id\s*=\s*v_uid for update/i);
  assert.match(coinDropSql, /not v_row\.active or v_row\.completed_at is not null/i);
  assert.match(coinDropSql, /now\(\)\s*>=\s*v_row\.ends_at/i);
  assert.match(coinDropSql, /v_row\.action_count\s*>=\s*180/i);
  assert.match(coinDropSql, /interval '200 milliseconds'/i);
});

test('Coin Drop wallet deltas are capped by the available balance and ledgered', () => {
  assert.match(coinDropSql, /greatest\(-v_balance,\s*v_delta\)/i);
  assert.match(coinDropSql, /update public\.wallet_accounts set bc_balance\s*=\s*bc_balance\s*\+\s*v_actual_delta/i);
  assert.match(coinDropSql, /'daily_game:coin_drop',\s*p_session_id/i);
});

test('finishing Coin Drop is retry-safe and only succeeds after its timer', () => {
  assert.match(coinDropSql, /if v_row\.completed_at is not null then[\s\S]*?return jsonb_build_object\('score',v_row\.score,'earned_bc',v_earned,'completed_at',v_row\.completed_at\)/i);
  assert.match(coinDropSql, /if now\(\)<v_row\.ends_at then raise exception/i);
  assert.match(coinDropSql, /set active=false,completed_at=now\(\)/i);
});

test('the daily BC completion reward requires a finished Coin Drop session', () => {
  assert.match(activitySql, /where d\.user_id=v_uid and d\.cycle_start_date=v_start and d\.day_number=v_day[\s\S]*?d\.completed_at is not null and d\.active=false/i);
  assert.match(activitySql, /Finish the full Coin Drop round before claiming the activity reward/i);
});

test('the client uses server-side Coin Drop actions and refreshes wallet state', () => {
  assert.match(feature, /rpc\('start_daily_coin_drop'\)/);
  assert.match(feature, /rpc\('daily_coin_drop_action'/);
  assert.match(feature, /rpc\('finish_daily_coin_drop'/);
  assert.match(feature, /circle-panda-wallet-updated/);
});
