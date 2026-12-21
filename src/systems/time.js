// Time system (owner: SYS life): the world clock (BALANCE.realSecondsPerGameMinute per game
// minute), day start / end, seasons, weekdays, weather for today + tomorrow, pass-out at 02:00,
// sleep() -> next morning (crop growth, animal products, pet finds, daily resets, autosave).
// Public API (G.systems.time): now() daylight() isNight() sleep({passedOut}) advance(minutes)
//   calendar(day) fmt(min) weekdayName(i) seasonName(i) isSleeping()
// Events: time:hour {hour}, day:start {day}, sleep {day, passedOut}, weather {kind}.
// Interaction handlers: door, bed.
// Clock state lives in state.world {day, min, season, year, weather, tomorrow} (schema v1).
import { G } from '../G.js';
import { events } from '../core/events.js';
import { log } from '../core/log.js';
import { BALANCE } from '../data/balance.js';
import { TIME_TUNING } from '../data/schedules.js';
import { onInteract } from './interact.js';
import { t, tr } from '../i18n/i18n.js';
import { calendar, hourOf, fmtClock, daylightAt, isNightAt, rollWeather, addMinutes, nextDay, restFraction, isWet, SEASONS } from './life/clock.js';

let acc = 0, sleeping = false, lastWarn = -1;
const hourBuf = [];
const NOW = { day: 1, min: 360, hour: 6, season: 0, seasonName: 'spring', year: 1, weekday: 0, dayOfSeason: 1, weather: 'sun', tomorrow: 'sun' };
const W = () => G.state?.world;

function ensureWorld(state) {
  const w = state.world || (state.world = {});
  w.day = Math.max(1, w.day | 0 || 1);
  if (typeof w.min !== 'number' || !isFinite(w.min)) w.min = BALANCE.dayStartMin;
  const cal = calendar(w.day); w.season = cal.season; w.year = cal.year;
  const seed = state.seed >>> 0;
  if (!w.weather) w.weather = rollWeather(seed, w.day);
  if (!w.tomorrow) w.tomorrow = rollWeather(seed, w.day + 1);
  return w;
}
export function now() {
  const w = W(); if (!w) return NOW;
  if (NOW.day !== w.day) {
    const c = calendar(w.day);
    NOW.season = c.season; NOW.seasonName = c.seasonName; NOW.year = c.year; NOW.weekday = c.weekday; NOW.dayOfSeason = c.dayOfSeason;
  }
  NOW.day = w.day; NOW.min = w.min; NOW.hour = hourOf(w.min); NOW.weather = w.weather || 'sun'; NOW.tomorrow = w.tomorrow || 'sun';
  return NOW;
}
export const daylight = () => daylightAt(W()?.min ?? 720);
export const isNight = () => isNightAt(W()?.min ?? 720);
export const weekdayName = i => t('life.wd' + (((i | 0) % 7 + 7) % 7));
export const seasonName = i => t('season.' + SEASONS[(((i | 0) % 4) + 4) % 4]);

// Advance the clock by `minutes` (fires time:hour for each hour crossed; triggers the pass-out).
export function advance(minutes) {
  const w = W(); if (!w || sleeping || !(minutes > 0)) return;
  const hours = addMinutes(w, minutes, hourBuf);
  for (let i = 0; i < hours.length; i++) onHour(hours[i]);
  if (w.min >= BALANCE.dayEndMin) { w.min = BALANCE.dayEndMin; passOut(); }
}
function onHour(hour) {
  events.emit('time:hour', { hour });
  const w = W();
  if (hour === 0 && lastWarn !== w.day * 10) { lastWarn = w.day * 10; G.ui?.toast?.(t('life.late_midnight'), { kind: 'warn', ms: 3200 }); }
  if (hour === 1 && lastWarn !== w.day * 10 + 1) { lastWarn = w.day * 10 + 1; G.ui?.toast?.(t('life.late_one'), { kind: 'warn', ms: 3600 }); G.audio?.sfx?.('ui_error', { vol: 0.4 }); }
}
function passOut() {
  if (sleeping) return;
  const p = G.player;
  if (p && G.zone) { G.particles?.emit('dust', p.x, p.y, { n: 6 }); G.camera?.shake?.(0.2); }
  sleep({ passedOut: true });
}

// --- sleep -------------------------------------------------------------------------------------
const dayCard = { el: null, timer: 0 };
function showDayCard(lines) {
  const root = G.ui?.root; if (!root || typeof document === 'undefined') return;
  if (dayCard.el) dayCard.el.remove();
  const el = document.createElement('div');
  el.setAttribute('role', 'status');
  Object.assign(el.style, {
    position: 'absolute', left: '50%', top: '18%', transform: 'translate(-50%, -8px)', zIndex: 40, pointerEvents: 'none',
    padding: '14px 26px 12px', borderRadius: '10px', textAlign: 'center', color: '#fff4dc', minWidth: '240px',
    background: 'linear-gradient(180deg, rgba(42,28,44,.92), rgba(24,16,30,.92))', border: '2px solid #c8925a',
    boxShadow: '0 0 0 2px #2a1a14, 0 10px 30px rgba(0,0,0,.45)', opacity: '0', transition: 'opacity .5s ease, transform .5s ease',
    font: '600 calc(15px * var(--text-scale, 1)) system-ui, sans-serif', textShadow: '0 2px 0 #1a0f14',
  });
  lines.forEach((ln, i) => {
    const d = document.createElement('div'); d.textContent = ln;
    if (i === 0) Object.assign(d.style, { fontSize: 'calc(22px * var(--text-scale, 1))', color: '#ffd98a', letterSpacing: '.5px', marginBottom: '4px' });
    else Object.assign(d.style, { fontWeight: '500', color: i === 1 ? '#e8dcc8' : '#bfe3b0', marginTop: '2px', fontSize: 'calc(13px * var(--text-scale, 1))' });
    el.append(d);
  });
  root.append(el); dayCard.el = el;
  requestAnimationFrame(() => { el.style.opacity = '1'; el.style.transform = 'translate(-50%, 0)'; });
  clearTimeout(dayCard.timer);
  dayCard.timer = setTimeout(() => { el.style.opacity = '0'; setTimeout(() => el.remove(), 600); if (dayCard.el === el) dayCard.el = null; }, G.settings?.reduceMotion ? 2600 : 3600);
}
const weatherWord = k => t('weather.' + k) || k;

// Sleep until the next morning. opts.passedOut: collapsed at 02:00 (reduced rest + small fee).
export async function sleep({ passedOut = false } = {}) {
  const s = G.state; if (!s || sleeping) return false;
  sleeping = true;
  const prevMode = G.mode; G.mode = 'cinematic';
  const p = G.player; if (p) { p.vx = p.vy = 0; p.act = null; p.tool = null; p.state = 'move'; p.anim?.play?.('idle'); }
  const summary = { passedOut, fee: 0, grew: 0, ripe: 0, withered: 0, products: 0, finds: [], notes: [] };
  try {
    G.audio?.sfx?.('sleep');
    if (G.ui?.fade) await G.ui.fade(1, passedOut ? 900 : 700);
    const w = ensureWorld(s);
    const sleptAt = w.min;
    const atHome = G.zone && (G.zone.saveZone === 'home' || G.zone.id === 'home');
    // the night passes
    const prevWeather = w.weather;
    const r = nextDay(w, s.seed >>> 0);
    const ctx = { prevDay: r.prevDay, day: r.day, season: SEASONS[w.season], seasonChanged: r.seasonChanged, weather: w.weather, prevWeather, summary };
    for (const id of ['farming', 'animals', 'pets', 'npcs']) {
      const sys = G.systems[id];
      try { sys?.night?.(ctx); } catch (e) { log.error('night ' + id, e); }
    }
    // rest
    const pl = s.player;
    pl.st = Math.round(pl.stMax * restFraction(sleptAt, passedOut));
    pl.hp = passedOut ? Math.max(pl.hp, Math.ceil(pl.hpMax * 0.75)) : pl.hpMax;
    if (passedOut && !atHome) {
      const fee = Math.min(TIME_TUNING.passoutCoinMax, Math.floor((s.coins || 0) * TIME_TUNING.passoutCoinPct));
      if (fee > 0) { const eco = G.systems.economy; if (eco?.spendCoins) eco.spendCoins(fee, 'passout'); else s.coins -= fee; summary.fee = fee; }
    }
    events.emit('sleep', { day: r.day, passedOut });
    // wake up at home, next to the bed
    if (!atHome && G.world?.travel) await G.world.travel('home', 'bed', { fade: false, reason: 'sleep' });
    else if (p && G.zone) {
      const sp = G.zone.def.spawns?.bed || G.zone.def.spawns?.default;
      if (sp) { p.x = p.px = sp[0] * 16 + 8; p.y = p.py = sp[1] * 16 + 14; G.camera?.follow?.(p, true); }
    }
    if (G.player) G.player.dir = 'down';
    events.emit('day:start', { day: r.day });
    events.emit('weather', { kind: w.weather });
    G.systems.save?.autosave?.('sleep');
    await new Promise(res => setTimeout(res, 350));
    if (G.ui?.fade) await G.ui.fade(0, 700);
    // morning card
    const c = calendar(r.day);
    const lines = [t('life.morning_title', { wd: weekdayName(c.weekday), d: c.dayOfSeason, season: seasonName(c.season) }),
      t('life.morning_weather', { today: weatherWord(w.weather), tomorrow: weatherWord(w.tomorrow), year: c.year })];
    const bits = [];
    if (summary.ripe) bits.push(t('life.sum_ripe', { n: summary.ripe }));
    if (summary.products) bits.push(t('life.sum_products', { n: summary.products }));
    if (summary.withered) bits.push(t('life.sum_withered', { n: summary.withered }));
    if (r.seasonChanged) bits.push(t('life.sum_season', { season: seasonName(c.season) }));
    if (bits.length) lines.push(bits.join(' · '));
    showDayCard(lines);
    if (passedOut) {
      setTimeout(() => G.ui?.toast?.(summary.fee ? t('life.passout_fee', { n: summary.fee }) : t('life.passout'), { kind: 'warn', ms: 5000 }), 900);
    }
    for (let i = 0; i < summary.notes.length; i++) { const n = summary.notes[i]; setTimeout(() => G.ui?.toast?.(n.text, { icon: n.icon || null, ms: 3600 }), 1600 + i * 900); }
    return true;
  } catch (e) {
    log.error('sleep', e);
    if (G.ui?.fade) G.ui.fade(0, 300);
    return false;
  } finally {
    sleeping = false;
    G.mode = (prevMode === 'cinematic' || prevMode === 'play') ? 'play' : prevMode;
    acc = 0;
  }
}

async function bedFlow() {
  if (sleeping || G.mode !== 'play') return;
  const w = W(); if (!w) return;
  const early = w.min < TIME_TUNING.earliestSleep;
  const body = early ? t('life.bed_body_early', { time: fmtClock(w.min) }) : t('life.bed_body', { time: fmtClock(w.min) });
  const ok = await G.ui.dialog({ title: t('life.bed_title'), body, actions: [{ label: t('life.bed_no'), value: false }, { label: t('life.bed_yes'), value: true, primary: true }], dismiss: false });
  if (ok) sleep();
}

const system = {
  id: 'time',
  init() {
    onInteract('bed', () => bedFlow());
    onInteract('door', (player, prop) => {
      const o = prop.opts || {}; if (!o.to || G.world?.isTraveling?.()) return;
      G.audio?.sfx?.('door', { x: prop.x, y: prop.y });
      G.world.travel(o.to, o.at || 'door');
    });
  },
  start(state) {
    ensureWorld(state); acc = 0; sleeping = false; NOW.day = -1;
  },
  update(dt) {
    if (sleeping || G.mode !== 'play' || G.paused || !G.state) return;
    if (G.world?.isTraveling?.()) return;
    acc += dt;
    const rate = BALANCE.realSecondsPerGameMinute;
    if (acc >= rate) { const m = Math.floor(acc / rate); acc -= m * rate; advance(Math.min(m, 30)); }
  },
  now, daylight, isNight, sleep, advance, calendar, fmt: fmtClock, weekdayName, seasonName, isWet,
  isSleeping: () => sleeping,
  // weather for an arbitrary day (forecast UI)
  forecast: day => rollWeather(G.state?.seed >>> 0, day),
};
export default system;
