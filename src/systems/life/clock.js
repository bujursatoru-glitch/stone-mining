// Pure calendar / clock / weather maths (unit-tested in tests/unit/time.test.mjs; no DOM).
// World minutes count from midnight of the current day: the day runs 06:00 (360) -> 02:00 (1560).
import { BALANCE } from '../../data/balance.js';
import { hash2 } from '../../core/rng.js';

export const SEASONS = BALANCE.seasons;
export const DAYS_PER_SEASON = BALANCE.seasonDays;
export const WEEK = 7;

// Calendar for an absolute day number (1-based).
export function calendar(day) {
  const d = Math.max(1, day | 0) - 1;
  const seasonIdx = Math.floor(d / DAYS_PER_SEASON) % SEASONS.length;
  return {
    day: d + 1,
    season: seasonIdx,
    seasonName: SEASONS[seasonIdx],
    year: Math.floor(d / (DAYS_PER_SEASON * SEASONS.length)) + 1,
    dayOfSeason: (d % DAYS_PER_SEASON) + 1,
    weekday: d % WEEK,
  };
}
export const hourOf = min => Math.floor(min / 60) % 24;
export const fmtClock = min => String(hourOf(min)).padStart(2, '0') + ':' + String(Math.floor(min % 60)).padStart(2, '0');

// 0 (night) .. 1 (full day): dawn 05:30-07:00, dusk 18:00-20:30, smoothstep ramps.
const sm = t => { t = t < 0 ? 0 : t > 1 ? 1 : t; return t * t * (3 - 2 * t); };
export function daylightAt(min) {
  const h = (((min / 60) % 24) + 24) % 24;
  if (h >= 7 && h < 18) return 1;
  if (h >= 5.5 && h < 7) return sm((h - 5.5) / 1.5);
  if (h >= 18 && h < 20.5) return 1 - sm((h - 18) / 2.5);
  return 0;
}
export const isNightAt = min => min >= 19 * 60 || (min % 1440) < 5 * 60 + 30;

// Weather table per season (weights). Kinds understood by the renderer: sun cloud rain storm snow fog wind.
export const WEATHER_TABLE = {
  spring: [['sun', 50], ['cloud', 20], ['rain', 24], ['storm', 3], ['wind', 3]],
  summer: [['sun', 58], ['cloud', 14], ['rain', 12], ['storm', 12], ['wind', 4]],
  autumn: [['sun', 40], ['cloud', 24], ['rain', 20], ['wind', 10], ['fog', 6]],
  winter: [['sun', 30], ['cloud', 24], ['snow', 36], ['fog', 10]],
};
// Deterministic weather for a given day (same seed + day -> same weather). Season day 1 is always fair.
export function rollWeather(seed, day) {
  const cal = calendar(day);
  if (cal.dayOfSeason === 1 || day <= 2) return cal.seasonName === 'winter' && day > 2 ? 'snow' : 'sun';
  const tbl = WEATHER_TABLE[cal.seasonName] || WEATHER_TABLE.spring;
  let total = 0; for (const e of tbl) total += e[1];
  let x = hash2(day, (seed >>> 0) & 0x7fffffff, 7331) * total;
  for (const e of tbl) { x -= e[1]; if (x <= 0) return e[0]; }
  return tbl[0][0];
}
export const isWet = kind => kind === 'rain' || kind === 'storm';

// Advance a world record {day, min, season, year} by `minutes` without rolling the day:
// returns the list of hour boundaries crossed (for time:hour events).
export function addMinutes(world, minutes, out = []) {
  out.length = 0;
  const before = world.min; world.min = before + minutes;
  const h0 = Math.floor(before / 60), h1 = Math.floor(world.min / 60);
  for (let h = h0 + 1; h <= h1; h++) out.push(h % 24);
  return out;
}
// Roll the world record to the next morning. Returns {prevDay, day, seasonChanged, yearChanged}.
export function nextDay(world, seed) {
  const prevDay = world.day | 0 || 1;
  const prevCal = calendar(prevDay);
  world.day = prevDay + 1;
  const cal = calendar(world.day);
  world.season = cal.season; world.year = cal.year; world.min = BALANCE.dayStartMin;
  world.weather = world.tomorrow || rollWeather(seed, world.day);
  world.tomorrow = rollWeather(seed, world.day + 1);
  return { prevDay, day: world.day, seasonChanged: cal.season !== prevCal.season, yearChanged: cal.year !== prevCal.year, cal };
}
// Sleep quality: stamina restored fraction by the minute you went to bed.
export function restFraction(sleptAtMin, passedOut) {
  if (passedOut) return 0.55;
  if (sleptAtMin <= 24 * 60) return 1;
  // after midnight: lose up to 30% by 02:00
  return 1 - 0.3 * Math.min(1, (sleptAtMin - 1440) / 120);
}
