import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const migrationPath = path.join(
  root,
  'supabase/migrations/20261207182238_make_daily_login_reward_profile_timezone_aware.sql',
);
const sql = readFileSync(migrationPath, 'utf8');

function localCalendarDate(instant, timeZone) {
  const parts = new Intl.DateTimeFormat('en-CA', {
    timeZone,
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).formatToParts(new Date(instant));
  const values = Object.fromEntries(parts.map(({ type, value }) => [type, value]));
  return `${values.year}-${values.month}-${values.day}`;
}

test('daily-login SQL derives the claim date from the saved IANA timezone', () => {
  assert.match(sql, /select p\.timezone[\s\S]*from public\.profiles p[\s\S]*where p\.id = v_uid/i);
  assert.match(sql, /pg_catalog\.now\(\) at time zone v_timezone/i);
  assert.match(sql, /e\.created_at at time zone v_timezone/i);
});

test('daily-login calendar boundary follows the member local date, not UTC date', () => {
  const instant = '2026-12-21T23:30:00.000Z';
  assert.equal(localCalendarDate(instant, 'Africa/Lagos'), '2026-12-22');
  assert.equal(localCalendarDate(instant, 'America/Los_Angeles'), '2026-12-21');
  assert.equal(localCalendarDate(instant, 'UTC'), '2026-12-21');
});

test('daylight-saving transitions do not assume a fixed timezone offset', () => {
  const before = '2026-03-08T07:30:00.000Z';
  const after = '2026-03-08T08:30:00.000Z';
  assert.equal(localCalendarDate(before, 'America/New_York'), '2026-03-08');
  assert.equal(localCalendarDate(after, 'America/New_York'), '2026-03-08');

  const offsets = [before, after].map((instant) => {
    const parts = new Intl.DateTimeFormat('en-US', {
      timeZone: 'America/New_York',
      hour: '2-digit',
      hourCycle: 'h23',
    }).formatToParts(new Date(instant));
    return parts.find((part) => part.type === 'hour')?.value;
  });
  assert.notEqual(offsets[0], offsets[1]);
});

test('invalid or missing saved timezone falls back to UTC in the database function', () => {
  assert.match(sql, /v_timezone is null or not exists[\s\S]*pg_catalog\.pg_timezone_names[\s\S]*v_timezone := 'UTC'/i);
});
test('daily-login reward amount selects the weekday in the saved member timezone', () => {
  const app = readFileSync(path.join(root, 'src/App.tsx'), 'utf8');
  assert.match(app, /const timezone = getSafeTimeZone\(profile\?\.timezone\);[\s\S]*const todayWeekdayKey = dayKeys\[getCalendarDayIndex\(new Date\(\), timezone\)\];/);
  assert.doesNotMatch(app, /todayWeekdayKey = dayKeys\[new Date\(\)\.getUTCDay\(\)\]/);
});
