import test from 'node:test';
import assert from 'node:assert/strict';
import {
  calendar, hourOf, fmtClock, daylightAt, isNightAt, rollWeather, isWet,
  addMinutes, nextDay, restFraction, SEASONS, DAYS_PER_SEASON, WEATHER_TABLE,
} from '../../src/systems/life/clock.js';
import { BALANCE } from '../../src/data/balance.js';

test('calendar: day 1 is spring, day 1 of season, year 1, weekday 0', () => {
  const c = calendar(1);
  assert.equal(c.seasonName, 'spring'); assert.equal(c.dayOfSeason, 1);
  assert.equal(c.year, 1); assert.equal(c.weekday, 0); assert.equal(c.season, 0);
});

test('calendar: season and year boundaries', () => {
  const last = calendar(DAYS_PER_SEASON);
  assert.equal(last.seasonName, 'spring'); assert.equal(last.dayOfSeason, DAYS_PER_SEASON);
  const sum = calendar(DAYS_PER_SEASON + 1);
  assert.equal(sum.seasonName, 'summer'); assert.equal(sum.dayOfSeason, 1);
  const yearLen = DAYS_PER_SEASON * SEASONS.length;
  assert.equal(calendar(yearLen).seasonName, 'winter');
  assert.equal(calendar(yearLen).year, 1);
  const y2 = calendar(yearLen + 1);
  assert.equal(y2.year, 2); assert.equal(y2.seasonName, 'spring'); assert.equal(y2.dayOfSeason, 1);
  assert.equal(calendar(8).weekday, 0);
  assert.equal(calendar(0).day, 1, 'clamped to day 1');
});

test('clock formatting and hours past midnight', () => {
  assert.equal(fmtClock(360), '06:00');
  assert.equal(fmtClock(13 * 60 + 5), '13:05');
  assert.equal(fmtClock(1500), '01:00');
  assert.equal(hourOf(1559), 1);
});

test('daylight ramps and night detection', () => {
  assert.equal(daylightAt(12 * 60), 1);
  assert.equal(daylightAt(2 * 60), 0);
  assert.equal(daylightAt(23 * 60), 0);
  const dawn = daylightAt(6 * 60 + 15);
  assert.ok(dawn > 0 && dawn < 1);
  assert.ok(daylightAt(19 * 60) < daylightAt(18 * 60 + 10));
  assert.ok(isNightAt(20 * 60)); assert.ok(isNightAt(1500)); assert.ok(!isNightAt(10 * 60));
});

test('addMinutes reports every hour boundary crossed', () => {
  const w = { day: 1, min: 360 };
  const out = [];
  assert.deepEqual(addMinutes(w, 30, out), []);
  assert.equal(w.min, 390);
  assert.deepEqual(addMinutes(w, 150, out), [7, 8, 9]);
  assert.equal(w.min, 540);
  const w2 = { day: 1, min: 23 * 60 + 50 };
  assert.deepEqual(addMinutes(w2, 20, out), [0], 'midnight reported as hour 0');
  assert.equal(w2.min, 24 * 60 + 10, 'day does not roll on its own');
});

test('a day runs from dayStartMin to dayEndMin (02:00)', () => {
  assert.equal(BALANCE.dayStartMin, 360);
  assert.equal(BALANCE.dayEndMin, 26 * 60);
  const w = { day: 1, min: BALANCE.dayStartMin };
  const hours = addMinutes(w, BALANCE.dayEndMin - BALANCE.dayStartMin, []);
  assert.equal(hours.length, 20);
  assert.equal(hours[hours.length - 1], 2);
});

test('nextDay rolls to the next morning and shifts the forecast', () => {
  const w = { day: 3, min: 1400, season: 0, year: 1, weather: 'sun', tomorrow: 'rain' };
  const r = nextDay(w, 1234);
  assert.equal(r.prevDay, 3); assert.equal(r.day, 4); assert.equal(w.day, 4);
  assert.equal(w.min, BALANCE.dayStartMin);
  assert.equal(w.weather, 'rain', "yesterday's forecast becomes today");
  assert.equal(w.tomorrow, rollWeather(1234, 5));
  assert.equal(r.seasonChanged, false); assert.equal(r.yearChanged, false);
});

test('nextDay detects season and year change', () => {
  const w = { day: DAYS_PER_SEASON, min: 1000 };
  const r = nextDay(w, 1);
  assert.equal(r.seasonChanged, true); assert.equal(w.season, 1); assert.equal(r.cal.seasonName, 'summer');
  const yl = DAYS_PER_SEASON * SEASONS.length;
  const w2 = { day: yl, min: 1000 };
  const r2 = nextDay(w2, 1);
  assert.equal(r2.yearChanged, true); assert.equal(w2.year, 2); assert.equal(w2.season, 0);
});

test('weather is deterministic, seasonal and fair on season openers', () => {
  for (let d = 1; d < 200; d++) assert.equal(rollWeather(99, d), rollWeather(99, d));
  assert.equal(rollWeather(5, 1), 'sun'); assert.equal(rollWeather(5, 2), 'sun');
  assert.equal(rollWeather(5, DAYS_PER_SEASON + 1), 'sun');
  const kinds = new Set();
  for (let d = 3; d <= DAYS_PER_SEASON; d++) {
    const k = rollWeather(42, d); kinds.add(k);
    assert.ok(WEATHER_TABLE.spring.some(e => e[0] === k), k + ' valid in spring');
  }
  assert.ok(kinds.size >= 2, 'weather varies across a season');
  for (let d = DAYS_PER_SEASON * 3 + 2; d <= DAYS_PER_SEASON * 4; d++) assert.notEqual(rollWeather(42, d), 'rain', 'no rain in winter');
  assert.ok(isWet('rain') && isWet('storm') && !isWet('snow') && !isWet('sun'));
});

test('rest fraction: early bed is full, late bed and pass-out are penalised', () => {
  assert.equal(restFraction(22 * 60, false), 1);
  assert.equal(restFraction(24 * 60, false), 1);
  const late = restFraction(25 * 60, false);
  assert.ok(late < 1 && late > 0.7);
  assert.ok(Math.abs(restFraction(26 * 60, false) - 0.7) < 1e-9);
  assert.equal(restFraction(26 * 60, true), 0.55);
});
