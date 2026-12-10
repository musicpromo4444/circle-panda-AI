import test from 'node:test';
import assert from 'node:assert/strict';
import { getDailyLoginCalendar } from '../src/lib/dailyLoginCalendar.mjs';

test('daily login calendar follows the saved timezone rather than UTC', () => {
  const now = new Date('2026-12-09T01:30:00.000Z');
  const nairobi = getDailyLoginCalendar('Africa/Lagos', now);
  assert.equal(nairobi.dateKey, '2026-12-09');
  assert.equal(nairobi.settingKey, 'daily_login_wednesday');
  assert.equal(nairobi.startUtc, '2026-12-08T23:00:00.000Z');
  assert.equal(nairobi.endUtc, '2026-12-09T23:00:00.000Z');
});

test('daily login window handles daylight-saving transitions', () => {
  const before = getDailyLoginCalendar('America/New_York', new Date('2026-03-08T12:00:00.000Z'));
  assert.equal(before.startUtc, '2026-03-08T05:00:00.000Z');
  assert.equal(before.endUtc, '2026-03-09T04:00:00.000Z');
});

test('invalid saved timezone falls back to UTC consistently', () => {
  const calendar = getDailyLoginCalendar('Not/A_Real_Zone', new Date('2026-12-09T01:30:00.000Z'));
  assert.equal(calendar.timeZone, 'UTC');
  assert.equal(calendar.startUtc, '2026-12-09T00:00:00.000Z');
  assert.equal(calendar.endUtc, '2026-12-10T00:00:00.000Z');
});
