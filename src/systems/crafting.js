// Crafting: furnace smelting jobs (in-game minutes, parallel slots from the furnace level),
// instant workshop & kitchen recipes, eating food (HP/stamina/buffs), geode cracking and
// night automation (auto smelter, ore sorter). Pure factory makeCrafting() is unit-tested.
import { G } from '../G.js';
import { events } from '../core/events.js';
import { ITEMS } from '../data/items.js';
import { FACILITIES } from '../data/tools.js';
import { RECIPES, STATIONS, AUTOMATION, MAX_BUFFS } from '../data/recipes.js';
import { GEODE } from '../data/mine-tuning.js';
import { inventory as defaultInv, containerSlots, qty } from './inventory.js';
import economy from './economy.js';
import { absMinutes } from './upgrades.js';
import { rollLoot, rng } from './mine-drops.js';
import { t, tr } from '../i18n/i18n.js';

const objIn = r => Object.entries(r.in).map(([id, q]) => ({ id, q }));

export function makeCrafting(getState = () => G.state, inv = defaultInv, econ = economy) {
  const S = getState;
  const fac = key => S().fac?.[key] | 0;
  const condMet = c => {
    if (!c) return true; const s = S();
    if (c.flag && !s.flags?.[c.flag]) return false;
    if (c.visited && !(s.zones?.visited || []).includes(c.visited)) return false;
    if (c.fac && fac(c.fac[0]) < c.fac[1]) return false;
    return true;
  };
  const hiddenBy = c => { if (!c) return false; const s = S(); if (c.flag && s.flags?.[c.flag]) return true; if (c.fac && fac(c.fac[0]) >= c.fac[1]) return true; return false; };
  const furnaceList = () => { const s = S(); return Array.isArray(s.furnace) ? s.furnace : (s.furnace = []); };
  const api = {
    lastError: null,
    stations: () => Object.keys(STATIONS),
    stationName: st => tr(STATIONS[st]?.name) || st,
    recipe: id => RECIPES[id] || null,
    visible(r) {
      r = typeof r === 'string' ? RECIPES[r] : r; if (!r) return false;
      if (hiddenBy(r.hideIf)) return false;
      if (r.once && inv.count(r.out[0]) > 0) return false;
      return true;
    },
    unlocked(r) { r = typeof r === 'string' ? RECIPES[r] : r; return !!r && (!r.fac || fac(r.fac[0]) >= r.fac[1]) && condMet(r.req); },
    // For the crafting screen: [{id, station, out:{id,q}, in:[{id,q,have}], time, locked, need:{fac,level}, can, reason}]
    recipes(station) {
      const out = [];
      for (const id in RECIPES) {
        const r = RECIPES[id]; if (r.station !== station || !api.visible(r)) continue;
        const chk = api.canCraft(id, 1);
        out.push({
          id, station, out: { id: r.out[0], q: r.out[1] }, in: objIn(r).map(e => ({ ...e, have: inv.count(e.id) })),
          time: r.time ? Math.ceil(r.time / api.furnaceSpeed()) : 0, locked: !api.unlocked(r), need: r.fac ? { fac: r.fac[0], level: r.fac[1] } : null,
          can: chk.ok, reason: chk.reason, name: tr(ITEMS[r.out[0]]?.name),
        });
      }
      return out;
    },
    // {ok, reason: null|'unknown'|'locked'|'hidden'|'missing'|'space'|'slots', missing:[{id,q}]}
    canCraft(id, q = 1) {
      const r = RECIPES[id]; q = Math.max(1, qty(q));
      if (!r) return { ok: false, reason: 'unknown', missing: [] };
      if (!api.visible(r)) return { ok: false, reason: 'hidden', missing: [] };
      if (!api.unlocked(r)) return { ok: false, reason: 'locked', missing: [] };
      const missing = []; for (const iid in r.in) { const need = r.in[iid] * q, h = inv.count(iid); if (h < need) missing.push({ id: iid, q: need - h }); }
      if (missing.length) return { ok: false, reason: 'missing', missing };
      if (r.station === 'furnace') { if (api.freeSlots() <= 0) return { ok: false, reason: 'slots', missing }; }
      else if (inv.space(r.out[0]) < r.out[1] * q) return { ok: false, reason: 'space', missing };
      return { ok: true, reason: null, missing };
    },
    // How many times a recipe can be made from the bag right now (for qty pickers).
    maxCraftable(id) { const r = RECIPES[id]; if (!r) return 0; let m = 999; for (const iid in r.in) m = Math.min(m, Math.floor(inv.count(iid) / r.in[iid])); return Math.max(0, m); },
    // Workshop / kitchen: instant. Furnace recipes start a smelting job. Returns units made/started.
    craft(id, q = 1, { tx } = {}) {
      api.lastError = null; const r = RECIPES[id];
      if (!Number.isFinite(Number(q ?? 1))) { api.lastError = 'qty'; return 0; } q = Math.max(1, qty(q));
      if (!r) { api.lastError = 'unknown'; return 0; }
      if (r.station === 'furnace') return api.startSmelt(id, q, { tx }) ? q : 0;
      if (tx != null && !econ.txValid(tx)) { api.lastError = 'stale'; return 0; }
      if (r.once) q = 1;
      const chk = api.canCraft(id, q); if (!chk.ok) { api.lastError = chk.reason; return 0; }
      const req = {}; for (const iid in r.in) req[iid] = r.in[iid] * q;
      G.txLock = (G.txLock || 0) + 1;
      try {
        if (!inv.removeMany(req, { reason: 'craft' })) { api.lastError = 'missing'; return 0; }
        const added = inv.add(r.out[0], r.out[1] * q, { source: 'craft' });
        if (added < r.out[1] * q) { // never lose materials: roll back
          if (added) inv.remove(r.out[0], added, { reason: 'rollback' });
          for (const iid in req) inv.add(iid, req[iid], { silent: true });
          api.lastError = 'space'; return 0;
        }
        const s = S(); (s.stats || (s.stats = {})).crafted = (s.stats.crafted || 0) + q;
        if (r.setFlag && !s.flags?.[r.setFlag]) { (s.flags || (s.flags = {}))[r.setFlag] = true; events.emit('flag', { name: r.setFlag, value: true }); }
        econ.logTx?.('craft', id, q, 0);
      } finally { G.txLock = Math.max(0, (G.txLock || 0) - 1); }
      events.emit('craft:done', { recipe: id, q, out: r.out[0], n: r.out[1] * q });
      return q;
    },
    // --- furnace -------------------------------------------------------------------------------
    furnaceLevel: () => fac('furnace'),
    furnaceSlots: () => FACILITIES.furnace.levels[Math.min(FACILITIES.furnace.levels.length - 1, fac('furnace'))].slots || 1,
    furnaceSpeed: () => FACILITIES.furnace.levels[Math.min(FACILITIES.furnace.levels.length - 1, fac('furnace'))].speed || 1,
    freeSlots: () => api.furnaceSlots() - furnaceList().length,
    now: () => absMinutes(S()),
    // [{i, recipe, out, q, done, got, ready (collectable now), progress 0..1, remain (minutes), end}]
    furnaceJobs() {
      const now = api.now();
      return furnaceList().map((j, i) => {
        const r = RECIPES[j.r]; const total = j.u * j.q; const el = Math.max(0, now - j.s);
        const done = Math.min(j.q, Math.floor(el / j.u + 1e-9));
        return { i, recipe: j.r, out: r ? r.out[0] : null, q: j.q, done, got: j.got | 0, ready: done - (j.got | 0), progress: Math.min(1, el / total), remain: Math.max(0, Math.ceil(j.s + total - now)), end: j.s + total };
      });
    },
    readyCount() { let n = 0; for (const j of api.furnaceJobs()) n += j.ready * (RECIPES[j.recipe]?.out[1] || 1); return n; },
    startSmelt(id, q = 1, { tx } = {}) {
      api.lastError = null; const r = RECIPES[id];
      if (!Number.isFinite(Number(q ?? 1))) { api.lastError = 'qty'; return false; } q = Math.max(1, qty(q));
      if (!r || r.station !== 'furnace') { api.lastError = 'unknown'; return false; }
      if (tx != null && !econ.txValid(tx)) { api.lastError = 'stale'; return false; }
      const chk = api.canCraft(id, q); if (!chk.ok) { api.lastError = chk.reason; return false; }
      const req = {}; for (const iid in r.in) req[iid] = r.in[iid] * q;
      G.txLock = (G.txLock || 0) + 1;
      try {
        if (!inv.removeMany(req, { reason: 'smelt' })) { api.lastError = 'missing'; return false; }
        furnaceList().push({ r: id, q, s: api.now(), u: r.time / api.furnaceSpeed(), got: 0 });
        econ.logTx?.('smelt', id, q, 0);
      } finally { G.txLock = Math.max(0, (G.txLock || 0) - 1); }
      events.emit('smelt:start', { recipe: id, q });
      return true;
    },
    // Collect finished bars (all jobs, or job i). Partial if the bag is full. Returns [{id,q}].
    collect(i = null) {
      const list = furnaceList(); const got = []; const jobs = api.furnaceJobs();
      G.txLock = (G.txLock || 0) + 1;
      try {
        for (const j of jobs) {
          if (i != null && j.i !== i) continue;
          if (j.ready <= 0) continue;
          const r = RECIPES[j.recipe]; if (!r) continue;
          const per = r.out[1]; const want = j.ready * per;
          const added = inv.add(r.out[0], want, { source: 'furnace' });
          const units = Math.floor(added / per);
          if (added % per) inv.remove(r.out[0], added % per, { reason: 'rollback' });
          if (units > 0) { list[j.i].got = (list[j.i].got | 0) + units; const e = got.find(x => x.id === r.out[0]); if (e) e.q += units * per; else got.push({ id: r.out[0], q: units * per }); }
          if (units < j.ready) api.lastError = 'space';
        }
        // remove fully collected jobs
        for (let k = list.length - 1; k >= 0; k--) if ((list[k].got | 0) >= list[k].q) list.splice(k, 1);
      } finally { G.txLock = Math.max(0, (G.txLock || 0) - 1); }
      for (const g of got) events.emit('smelt:done', { id: g.id, q: g.q });
      return got;
    },
    // Cancel a job that has not finished: returns the inputs of unfinished units (space permitting).
    cancel(i) {
      const list = furnaceList(); const j = api.furnaceJobs()[i]; if (!j) return false;
      const r = RECIPES[j.recipe]; const left = j.q - j.done; if (left <= 0) return false;
      for (const iid in r.in) if (inv.space(iid) < r.in[iid] * left) { api.lastError = 'space'; return false; }
      api.collect(i);
      G.txLock = (G.txLock || 0) + 1;
      try {
        for (const iid in r.in) inv.add(iid, r.in[iid] * left, { source: 'refund' });
        const job = list[j.i]; if (job) { job.q = j.done; if ((job.got | 0) >= job.q) list.splice(j.i, 1); }
      } finally { G.txLock = Math.max(0, (G.txLock || 0) - 1); }
      return true;
    },
    // --- food ----------------------------------------------------------------------------------
    // Eat one food item from the bag: restores HP/stamina and applies its timed buff.
    eat(id) {
      api.lastError = null; const d = ITEMS[id]; const f = d?.food;
      if (!f) { api.lastError = 'not_food'; return false; }
      const s = S(), p = s.player;
      if ((f.hp || 0) + (f.st || 0) > 0 && p.hp >= p.hpMax && p.st >= p.stMax && !f.buff) { api.lastError = 'full'; return false; }
      if (!inv.remove(id, 1, { reason: 'eat' })) { api.lastError = 'missing'; return false; }
      p.hp = Math.min(p.hpMax, p.hp + (f.hp || 0)); p.st = Math.min(p.stMax, p.st + (f.st || 0));
      if (f.buff) {
        const b = Array.isArray(s.buffs) ? s.buffs : (s.buffs = []);
        const now = absMinutes(s);
        for (let k = b.length - 1; k >= 0; k--) if (!b[k] || b[k].until <= now || b[k].id === f.buff.id) b.splice(k, 1);
        while (b.length >= MAX_BUFFS) b.shift();
        b.push({ id: f.buff.id, mult: f.buff.mult || 0, add: f.buff.add || 0, until: now + f.buff.min, src: id });
      }
      events.emit('food:eaten', { id, hp: f.hp || 0, st: f.st || 0, buff: f.buff?.id || null });
      return true;
    },
    // --- geodes --------------------------------------------------------------------------------
    geodeFee: id => GEODE.fee[id] ?? null,
    // Crack one geode (fee in coins). r: optional rng. Returns {id, q} or null (lastError).
    crackGeode(id, r = null) {
      api.lastError = null; const loot = GEODE.loot[id];
      if (!loot) { api.lastError = 'not_geode'; return null; }
      if (inv.count(id) < 1) { api.lastError = 'missing'; return null; }
      const fee = GEODE.fee[id] || 0;
      if ((S().coins | 0) < fee) { api.lastError = 'coins'; return null; }
      const rr = r || rng((S().seed ^ ((S().stats?.geodes | 0) * 2654435761) ^ (api.now() * 7)) >>> 0);
      const res = rollLoot(loot, rr);
      // the slot freed by the geode guarantees space unless the stack was larger than 1
      if (inv.space(res.id) < res.q && inv.count(id) > 1) { api.lastError = 'space'; return null; }
      G.txLock = (G.txLock || 0) + 1;
      try {
        if (!econ.spendCoins(fee, 'geode')) { api.lastError = 'coins'; return null; }
        inv.remove(id, 1, { reason: 'geode' });
        const added = inv.add(res.id, res.q, { source: 'geode' });
        if (added < res.q) { if (added) inv.remove(res.id, added, { reason: 'rollback' }); inv.add(id, 1, { silent: true }); econ.addCoins(fee, 'refund'); api.lastError = 'space'; return null; }
        const s = S(); (s.stats || (s.stats = {})).geodes = (s.stats.geodes | 0) + 1;
        econ.logTx?.('geode', id, 1, -fee);
      } finally { G.txLock = Math.max(0, (G.txLock || 0) - 1); }
      events.emit('geode:cracked', { geode: id, id: res.id, q: res.q });
      return res;
    },
  };
  return api;
}

// --- automation (placed machines; state.placed is owned by the life systems: read defensively) ---
const placedCount = type => { const pl = G.state?.placed; if (!Array.isArray(pl)) return 0; let n = 0; for (const p of pl) { const k = p && (p.id ?? p.type ?? p.item ?? p[0]); if (k === type) n++; } return n; };
const homeSize = () => FACILITIES.home.levels[Math.min(FACILITIES.home.levels.length - 1, G.state?.fac?.home | 0)].storage || 0;
function storeIn(box, id, q) {
  const st = ITEMS[id].stack; let left = q;
  for (const b of box) { if (!left) break; if (b && b.id === id && b.q < st) { const m = Math.min(left, st - b.q); b.q += m; left -= m; } }
  for (let k = 0; k < box.length && left; k++) if (!box[k]) { const m = Math.min(left, st); box[k] = { id, q: m, keep: false }; left -= m; }
  return q - left;
}
function runAutoSmelters() {
  const n = placedCount('auto_smelter'); const size = homeSize(); if (!n || !size) return 0;
  const box = containerSlots('home', size); const count = id => box.reduce((a, b) => a + (b && b.id === id ? b.q : 0), 0);
  const take = (id, q) => { for (let k = box.length - 1; k >= 0 && q; k--) { const b = box[k]; if (b && b.id === id) { const m = Math.min(q, b.q); b.q -= m; q -= m; if (!b.q) box[k] = null; } } };
  let budget = n * AUTOMATION.autoSmeltPerNight, made = 0;
  const furnaceLv = G.state.fac?.furnace | 0;
  for (const id in RECIPES) {
    const r = RECIPES[id]; if (r.station !== 'furnace' || (r.fac && furnaceLv < r.fac[1])) continue;
    while (budget > 0) {
      let ok = true; for (const iid in r.in) if (count(iid) < r.in[iid]) { ok = false; break; }
      if (!ok) break;
      for (const iid in r.in) take(iid, r.in[iid]);
      if (storeIn(box, r.out[0], r.out[1]) < r.out[1]) { for (const iid in r.in) storeIn(box, iid, r.in[iid]); budget = 0; break; }
      budget--; made += r.out[1];
    }
  }
  return made;
}
function runOreSorter() {
  if (!placedCount('ore_sorter')) return 0; const size = homeSize(); if (!size) return 0;
  const box = containerSlots('home', size); const bag = G.state.inv.slots; let moved = 0;
  for (let i = 0; i < bag.length; i++) {
    const s = bag[i]; if (!s || s.keep || !AUTOMATION.sorterCats.includes(ITEMS[s.id]?.cat)) continue;
    const m = storeIn(box, s.id, s.q); if (!m) continue;
    s.q -= m; moved += m; if (!s.q) bag[i] = null;
  }
  if (moved) events.emit('inventory:changed');
  return moved;
}

const crafting = makeCrafting();
let readyNotified = 0;
Object.assign(crafting, {
  id: 'crafting',
  init() {
    events.on('craft:done', ({ recipe, out, n }) => {
      const st = RECIPES[recipe]?.station;
      G.audio?.sfx(st === 'workshop' ? 'anvil' : 'craft');
      G.ui?.toast?.(t('craft.done', { n, item: tr(ITEMS[out]?.name) }), { icon: G.atlas?.dataURL?.('i:' + out, 2) || null, rarity: ITEMS[out]?.rarity, ms: 1800 });
    });
    events.on('smelt:start', () => G.audio?.sfx('furnace'));
    events.on('smelt:done', ({ id, q }) => G.ui?.toast?.(t('craft.smelted', { n: q, item: tr(ITEMS[id]?.name) }), { icon: G.atlas?.dataURL?.('i:' + id, 2) || null, rarity: ITEMS[id]?.rarity }));
    events.on('food:eaten', ({ id, hp, st, buff }) => {
      G.audio?.sfx('eat'); const p = G.player;
      if (p && G.zone) {
        if (st) G.particles?.popup('+' + st + ' ' + t('hud.st'), p.x, p.y - 28, '#7fe08a');
        if (hp) G.particles?.popup('+' + hp + ' ' + t('hud.hp'), p.x, p.y - 38, '#ff8a9a');
        G.particles?.emit('sparkle', p.x, p.y - 12, { color: '#ffe8a0', n: 6 });
      }
      if (buff) G.ui?.toast?.(t('craft.buff.' + buff), { icon: G.atlas?.dataURL?.('i:' + id, 2) || null, ms: 2600 });
    });
    events.on('geode:cracked', ({ id, q }) => {
      G.audio?.sfx('rock_break'); setTimeout(() => G.audio?.sfx(['rare', 'epic', 'legendary', 'mythic'].includes(ITEMS[id]?.rarity) ? 'pickup_rare' : 'pickup'), 180);
      G.systems.collection?.discover?.(id, { zone: G.zone?.id, source: 'geode' });
    });
    events.on('day:start', () => {
      if (!G.state) return;
      const made = runAutoSmelters();
      if (made) G.ui?.toast?.(t('craft.auto_smelt', { n: made }), { icon: G.atlas?.dataURL?.('i:auto_smelter', 2) || null, ms: 3200 });
    });
    events.on('zone:enter', ({ id }) => {
      if (id !== 'home' || !G.state) return;
      const moved = runOreSorter();
      if (moved) G.ui?.toast?.(t('craft.sorted', { n: moved }), { icon: G.atlas?.dataURL?.('i:ore_sorter', 2) || null, ms: 3000 });
    });
  },
  start(state) { if (!Array.isArray(state.furnace)) state.furnace = []; readyNotified = 0; },
  update() {
    // gentle notice when smelting finishes while the player is away (once per batch)
    if (!G.state || (G.frame % 120) !== 0) return;
    const n = crafting.readyCount();
    if (n > readyNotified) { readyNotified = n; if (n) G.ui?.toast?.(t('craft.furnace_ready', { n }), { icon: G.atlas?.dataURL?.('ui:flame', 2) || null, ms: 2600 }); }
    else if (n < readyNotified) readyNotified = n;
  },
});
crafting.api = crafting;
export default crafting;
