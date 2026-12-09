const weekdayKeys = ['daily_login_sunday','daily_login_monday','daily_login_tuesday','daily_login_wednesday','daily_login_thursday','daily_login_friday','daily_login_saturday'] as const;

function zonedMidnightUtc(dateKey: string, timeZone: string): string {
  const [year, month, day] = dateKey.split('-').map(Number);
  const target = Date.UTC(year, month - 1, day, 0, 0, 0);
  let guess = target;
  const formatter = new Intl.DateTimeFormat('en-CA', {
    timeZone, year: 'numeric', month: '2-digit', day: '2-digit',
    hour: '2-digit', minute: '2-digit', second: '2-digit', hourCycle: 'h23',
  });
  for (let attempt = 0; attempt < 3; attempt += 1) {
    const parts = Object.fromEntries(formatter.formatToParts(new Date(guess)).map(part => [part.type, part.value]));
    const represented = Date.UTC(Number(parts.year), Number(parts.month) - 1, Number(parts.day),
      Number(parts.hour), Number(parts.minute), Number(parts.second));
    const adjustment = target - represented;
    guess += adjustment;
    if (adjustment === 0) break;
  }
  return new Date(guess).toISOString();
}

export function getDailyLoginCalendar(timeZone: string, now = new Date()) {
  let validZone = timeZone || 'UTC';
  try { new Intl.DateTimeFormat('en', { timeZone: validZone }).format(now); }
  catch { validZone = 'UTC'; }
  const parts = Object.fromEntries(new Intl.DateTimeFormat('en-CA', {
    timeZone: validZone, year: 'numeric', month: '2-digit', day: '2-digit',
  }).formatToParts(now).map(part => [part.type, part.value]));
  const dateKey = `${parts.year}-${parts.month}-${parts.day}`;
  const [year, month, day] = dateKey.split('-').map(Number);
  const next = new Date(Date.UTC(year, month - 1, day + 1));
  const nextKey = next.toISOString().slice(0, 10);
  const weekday = new Date(Date.UTC(year, month - 1, day, 12)).getUTCDay();
  return {
    dateKey,
    settingKey: weekdayKeys[weekday],
    startUtc: zonedMidnightUtc(dateKey, validZone),
    endUtc: zonedMidnightUtc(nextKey, validZone),
    timeZone: validZone,
  };
}
