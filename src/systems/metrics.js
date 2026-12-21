// Local balance metrics (owner: SYS story) — PRD §20 "analytics without tracking". Nothing leaves the
// device; numbers live in the save (state.metrics) and help spot friction: time to first upgrade,
// mining trip length, inventory-full frequency, upgrade rate, zone progression, deaths, skips.
// Schema keys firstUpgradeAt/upgrades are written by the upgrades system; this module adds its own
// lazily (trips/tripTime/tripMax/tripDeep, bagFull, zoneAt, chapterAt, deaths, skips, sessions, ...).
// API: report() -> summary object · dump() prints it to the console (dev).
import { G } from '../G.js';
import { events } from '../core/events.js';
import { ZONES } from '../data/zones.js';

const trip = { on: false, t0: 0, deep: 0, zone: null };
let bagCd = 0;
const pt = () => Math.round(G.state?.playtime || 0);
function M() {
  const s = G.state; if (!s) return null;
  const m = (s.metrics ??= {});
  m.trips ??= 0; m.bagFull ??= 0; m.upgrades ??= 0; if (m.firstUpgradeAt === undefined) m.firstUpgradeAt = null;
  m.tripTime ??= 0; m.tripMax ??= 0; m.tripDeep ??= 0; m.zoneAt ??= {}; m.chapterAt ??= {}; m.deaths ??= 0; m.skips ??= 0;
  m.sessions ??= 0; m.requests ??= 0; m.talks ??= 0; m.discoveries ??= 0;
  return m;
}
function endTrip() {
  const m = M(); if (!m || !trip.on) return;
  const len = Math.max(0, pt() - trip.t0);
  trip.on = false;
  if (len < 5) return;                          // a peek through the door is not a trip
  m.trips++; m.tripTime += len; if (len > m.tripMax) m.tripMax = len; m.tripDeep += trip.deep;
}

const system = {
  id: 'metrics',
  init() {
    events.on('zone:enter', p => {
      const m = M(); if (!m || !p) return;
      const id = p.id || p.zone?.id || '';
      if (id.startsWith('mine:')) {
        const [, z, f] = id.split(':');
        if (!trip.on) { trip.on = true; trip.t0 = pt(); trip.deep = 0; trip.zone = z; }
        trip.deep = Math.max(trip.deep, +f || 0);
      } else if (trip.on && id !== p.from) endTrip();
      if (ZONES[id] && m.zoneAt[id] == null) m.zoneAt[id] = pt();
    });
    events.on('inventory:full', () => { const m = M(); if (m && bagCd <= 0) { m.bagFull++; bagCd = 20; } });
    events.on('story:chapter', p => { const m = M(); if (m && p?.n && m.chapterAt[p.n] == null) m.chapterAt[p.n] = pt(); });
    events.on('player:defeated', () => { const m = M(); if (m) { m.deaths++; endTrip(); } });
    events.on('cinematic:end', p => { const m = M(); if (m && p?.skipped && !p.replay) m.skips++; });
    events.on('request:done', () => { const m = M(); if (m) m.requests++; });
    events.on('npc:talk', () => { const m = M(); if (m) m.talks++; });
    events.on('ore:discovered', p => { const m = M(); if (m && p?.first) m.discoveries++; });
  },
  start(state) {
    trip.on = false; bagCd = 0;
    const m = M(); if (m) m.sessions++;
    const z = state?.player?.zone || '';
    if (z.startsWith('mine:')) { trip.on = true; trip.t0 = pt(); trip.deep = +z.split(':')[2] || 0; }
  },
  update(dt) { if (bagCd > 0) bagCd -= dt; },
  report() {
    const m = M(); if (!m) return null;
    const hours = Math.max(1 / 60, pt() / 3600);
    const zones = Object.keys(m.zoneAt).sort((a, b) => m.zoneAt[a] - m.zoneAt[b]).map(z => ({ zone: z, at: m.zoneAt[z] }));
    return {
      playtime: pt(), sessions: m.sessions,
      timeToFirstUpgrade: m.firstUpgradeAt, upgrades: m.upgrades, upgradesPerHour: +(m.upgrades / hours).toFixed(2),
      trips: m.trips, avgTripSec: m.trips ? Math.round(m.tripTime / m.trips) : 0, longestTripSec: m.tripMax, avgTripDepth: m.trips ? +(m.tripDeep / m.trips).toFixed(1) : 0,
      bagFull: m.bagFull, bagFullPerHour: +(m.bagFull / hours).toFixed(2),
      zoneProgression: zones, chapterAt: { ...m.chapterAt },
      deaths: m.deaths, cinematicSkips: m.skips, requests: m.requests, talks: m.talks, firstDiscoveries: m.discoveries,
    };
  },
  dump() { const r = system.report(); console.table ? console.table(r) : console.log(r); return r; },
};
export default system;
