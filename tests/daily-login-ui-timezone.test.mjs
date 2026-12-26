import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const app = readFileSync(new URL('../src/App.tsx', import.meta.url), 'utf8');

test('daily reward status is evaluated using the saved profile timezone', () => {
  assert.match(app, /from\('profiles'\)\.select\('timezone'\)/);
  assert.match(app, /getCalendarDateKey\(row\.created_at, timezone\) === todayKey/);
  assert.match(app, /getCalendarDateKey\(row\.created_at, dailyRewardTimezone\) === todayKey/);
  assert.doesNotMatch(app, /utcToday\+'T00:00:00\.000Z'/);
});

test('daily reward calendar and weekday use the same member timezone', () => {
  assert.match(app, /getCalendarDayIndex\(new Date\(\),dailyRewardTimezone\)/);
  assert.match(app, /timeZone:dailyRewardTimezone/);
  assert.match(app, /function getSafeTimeZone\(value: unknown\)/);
  assert.match(app, /catch \{ return 'UTC'; \}/);
});

test('timezone date keys distinguish local calendar days across UTC midnight', () => {
  const dateKey = (value, timeZone) => new Intl.DateTimeFormat('en-CA', {
    timeZone, year: 'numeric', month: '2-digit', day: '2-digit',
  }).format(new Date(value));
  const instant = '2026-12-26T23:30:00.000Z';
  assert.equal(dateKey(instant, 'Africa/Lagos'), '2026-12-27');
  assert.equal(dateKey(instant, 'America/Los_Angeles'), '2026-12-26');
});
