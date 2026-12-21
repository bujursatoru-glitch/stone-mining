// Mine events (PRD 7): Meteor Shower, Crystal Bloom, Rich Vein Day, Forgotten Cache.
// Deterministic per save seed + day (pure eventFor), fixed for the day once computed
// (stored in state.mining.event), announced each morning, always optional bonuses.
import { G } from '../G.js';
import { events } from '../core/events.js';
import { ZONES, ZONE_IDS } from '../data/zones.js';
import { MINE_EVENTS } from '../data/mine-tuning.js';
import { rng, strSeed } from '../core/rng.js';
import { t, tr } from '../i18n/i18n.js';

export const EVENT_KINDS = Object.keys(MINE_EVENTS.kinds);
// Pure: the event for a given day. zones = unlocked zone ids that have mines; deepest(zone) -> floor.
export function eventFor(seed, day, zones, deepest = () => 1) {
  if (day <= MINE_EVENTS.graceDays) return null;
  const r = rng(strSeed(`mev|${seed >>> 0}|${day}`));
  if (r.next() >= MINE_EVENTS.chance) return null;
  const list = EVENT_KINDS.map(k => [k, MINE_EVENTS.kinds[k].w]);
  const kind = r.weighted(list);
  const mz = zones.filter(z => ZONES[z]?.mine);
  if (!mz.length) return null;
  const zone = kind === 'meteor_shower' ? null : mz[Math.floor(r.next() * mz.length)];
  const ev = { kind, zone, day };
  if (kind === 'forgotten_cache') {
    const max = ZONES[zone].mine.floors; const top = Math.min(max, Math.max(2, (deepest(zone) | 0) + 2));
    ev.floor = r.int(Math.min(2, top), top);
  }
  return ev;
}
export function eventName(ev) { return ev ? tr(MINE_EVENTS.kinds[ev.kind].name) : ''; }
export function eventText(ev) {
  if (!ev) return '';
  const zone = ev.zone ? tr(ZONES[ev.zone].name) : '';
  const lo = ev.floor ? Math.max(1, ev.floor - 1) : 0, hi = ev.floor ? Math.min(ZONES[ev.zone].mine.floors, ev.floor + 1) : 0;
  return t('evt.' + ev.kind + '.desc', { zone, lo, hi });
}

const state = () => G.state;
const mineZones = s => (s.zones?.unlocked || ['greenhaven']).filter(z => ZONES[z]?.mine);
const deepestOf = s => z => s.zones?.mines?.[z]?.deepest || 1;

const mineEvents = {
  id: 'mineEvents',
  // Today's event {kind, zone|null, floor?, day} or null. Fixed for the whole day.
  today() {
    const s = state(); if (!s) return null;
    const m = s.mining || (s.mining = {}); const day = s.world?.day || 1;
    if (!m.event || m.event.day !== day) m.event = { day, ev: eventFor(s.seed || 1, day, mineZones(s), deepestOf(s)) };
    return m.event.ev;
  },
  // Preview of tomorrow (journal / notice board). May change if a new zone unlocks before then.
  forecast() { const s = state(); if (!s) return null; const d = (s.world?.day || 1) + 1; return eventFor(s.seed || 1, d, mineZones(s), deepestOf(s)); },
  // Is the event active for this zone (zone null = any surface for meteor showers).
  active(kind, zoneId = null) {
    const ev = mineEvents.today(); if (!ev || ev.kind !== kind) return null;
    if (ev.zone && zoneId && ev.zone !== zoneId) return null;
    return ev;
  },
  // Luck bonus inside a zone's mines today.
  luck(zoneId) { const ev = mineEvents.today(); if (!ev) return 0; if (ev.zone && ev.zone !== zoneId) return 0; return MINE_EVENTS.luck[ev.kind] || 0; },
  name: eventName, text: eventText,
  announce(force = false) {
    const ev = mineEvents.today(); if (!ev || !G.ui) return;
    const s = state(); const m = s.mining || (s.mining = {});
    if (!force && m.announced === ev.day) return;
    m.announced = ev.day;
    setTimeout(() => {
      G.ui.toast(eventName(ev) + ' — ' + eventText(ev), { icon: G.atlas?.dataURL?.('i:' + MINE_EVENTS.kinds[ev.kind].icon, 2) || null, rarity: 'rare', ms: 5200, kind: 'event' });
      G.audio?.sfx('discover_rare', { vol: 0.6 });
    }, 900);
  },
  init() {
    G.systems['mine-events'] = mineEvents;
    events.on('day:start', () => { if (G.state) { mineEvents.today(); mineEvents.announce(); } });
    events.on('game:start', () => { if (G.state) mineEvents.announce(); });
    events.on('mine:floor', ({ zone, floor }) => {
      const ev = mineEvents.today(); if (!ev || ev.zone !== zone) return;
      const s = state(); const m = s.mining || (s.mining = {});
      if (ev.kind === 'forgotten_cache' && Math.abs(floor - ev.floor) <= 1 && m.cacheHint !== ev.day) {
        m.cacheHint = ev.day; G.ui?.toast?.(t(floor === ev.floor ? 'evt.cache_here' : 'evt.cache_near'), { icon: G.atlas?.dataURL?.('i:ancient_coin', 2) || null, rarity: 'epic', ms: 3600 });
      }
    });
  },
  start(st) { st.mining ??= {}; },
};
export default mineEvents;
