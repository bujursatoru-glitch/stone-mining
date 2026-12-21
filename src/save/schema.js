// Save schema v1: creation, validation/repair and migration. Pure functions (unit-tested).
import { BALANCE } from '../data/balance.js';
import { ITEMS } from '../data/items.js';
import { TOOLS, FACILITIES } from '../data/tools.js';
import { ZONES } from '../data/zones.js';

export const SAVE_VERSION = 1;

export function newGame({ name = 'Penambang', slot = 1, look = null, seed = Date.now() >>> 0 } = {}) {
  const B = BALANCE.start;
  return {
    v: SAVE_VERSION, slot, name: String(name).slice(0, 16), created: Date.now(), savedAt: 0, playtime: 0, seed,
    player: { zone: 'greenhaven', x: null, y: null, dir: 'down', hp: B.hp, hpMax: B.hp, st: B.st, stMax: B.st, xp: 0, look: look || { hair: 0, hairColor: 0, outfit: 0, skin: 2 } },
    coins: B.coins,
    inv: { slots: Array(TOOLS.backpack.levels[0].slots).fill(null) }, keyItems: {},
    sel: 0,
    storage: { home: [], chests: {} },
    tools: { pickaxe: 0, backpack: 0, lantern: 0, sword: 0, hoe: 0, can: 0, boots: 0 },
    fac: { lift: 0, furnace: 0, workshop: 0, home: 0, coop: 0, barn: 0, greenhouse: 0 },
    world: { day: 1, min: BALANCE.dayStartMin, season: 0, year: 1, weather: 'sun', tomorrow: 'sun' },
    zones: { unlocked: ['greenhaven'], visited: [], mines: {} },
    farm: { tiles: {} }, placed: [], animals: [], pets: [],
    npcs: {}, quests: { active: {}, done: [], daily: { day: 0, list: [] } },
    collection: {}, museum: [], flags: {}, seen: [], ach: [],
    furnace: [], econ: { week: 0, demand: {}, tx: 0, pity: 0 }, buffs: [],
    nodes: {}, stats: { mined: 0, sold: 0, earned: 0, spent: 0, crafted: 0, harvested: 0, kills: 0, deaths: 0, steps: 0 },
    metrics: { firstUpgradeAt: null, trips: 0, bagFull: 0, upgrades: 0 },
  };
}

const isObj = v => v && typeof v === 'object' && !Array.isArray(v);
const num = (v, d, min = -Infinity, max = Infinity) => (typeof v === 'number' && isFinite(v)) ? Math.min(max, Math.max(min, v)) : d;

// Validate and repair in place. Returns { ok, errors[], state }. ok=false only when the
// state is unusable (not an object / wrong game). Repairs are listed in errors.
export function validate(s) {
  const errors = [];
  if (!isObj(s) || typeof s.v !== 'number') return { ok: false, errors: ['not a save'], state: null };
  const base = newGame({ name: s.name, slot: s.slot });
  for (const k in base) if (!(k in s)) { s[k] = base[k]; errors.push('missing ' + k); }
  for (const k of ['player', 'inv', 'storage', 'tools', 'fac', 'world', 'zones', 'farm', 'npcs', 'quests', 'collection', 'flags', 'econ', 'stats', 'metrics', 'nodes']) {
    if (!isObj(s[k])) { s[k] = base[k]; errors.push('bad ' + k); }
  }
  const p = s.player;
  p.hpMax = num(p.hpMax, base.player.hpMax, 1, 999); p.stMax = num(p.stMax, base.player.stMax, 1, 999);
  p.hp = num(p.hp, p.hpMax, 0, p.hpMax); p.st = num(p.st, p.stMax, 0, p.stMax);
  if (p.hp <= 0) { p.hp = Math.ceil(p.hpMax / 2); errors.push('hp reset'); }
  if (!ZONES[p.zone] && !(typeof p.zone === 'string' && p.zone.length < 64)) { p.zone = 'greenhaven'; p.x = p.y = null; errors.push('bad zone'); }
  s.coins = Math.floor(num(s.coins, 0, 0, 1e9));
  for (const t in base.tools) s.tools[t] = Math.floor(num(s.tools[t], 0, 0, TOOLS[t].levels.length - 1));
  for (const f in base.fac) { const max = FACILITIES[f] ? FACILITIES[f].levels.length - 1 : 3; s.fac[f] = Math.floor(num(s.fac[f], 0, 0, max)); }
  // inventory: correct size for backpack level, valid items, positive integer stacks
  const size = TOOLS.backpack.levels[s.tools.backpack].slots;
  if (!Array.isArray(s.inv.slots)) { s.inv.slots = []; errors.push('inv slots'); }
  const overflow = [];
  s.inv.slots = s.inv.slots.map(sl => {
    if (!sl) return null;
    if (!isObj(sl) || !ITEMS[sl.id]) { errors.push('unknown item'); return null; }
    const q = Math.floor(num(sl.q, 0, 0, 9999)); if (q <= 0) return null;
    return { id: sl.id, q: Math.min(q, ITEMS[sl.id].stack), keep: !!sl.keep };
  });
  while (s.inv.slots.length > size) { const x = s.inv.slots.pop(); if (x) overflow.push(x); }
  while (s.inv.slots.length < size) s.inv.slots.push(null);
  if (overflow.length) { s.storage.home = (Array.isArray(s.storage.home) ? s.storage.home : []).concat(overflow); errors.push('overflow moved to storage'); }
  if (!Array.isArray(s.storage.home)) s.storage.home = [];
  if (!isObj(s.keyItems)) { s.keyItems = {}; errors.push('keyItems'); }
  for (const id in s.keyItems) { if (!ITEMS[id] || !ITEMS[id].key) { delete s.keyItems[id]; errors.push('bad key item'); } else s.keyItems[id] = Math.max(1, Math.floor(num(s.keyItems[id], 1, 1, 999))); }
  s.sel = Math.floor(num(s.sel, 0, 0, size - 1));
  const w = s.world; w.day = Math.floor(num(w.day, 1, 1, 1e6)); w.min = num(w.min, 360, 0, 1680); w.season = Math.floor(num(w.season, 0, 0, 3)); w.year = Math.floor(num(w.year, 1, 1, 9999));
  if (!Array.isArray(s.zones.unlocked) || !s.zones.unlocked.includes('greenhaven')) { s.zones.unlocked = ['greenhaven', ...((Array.isArray(s.zones.unlocked) ? s.zones.unlocked : []).filter(z => ZONES[z] && z !== 'greenhaven'))]; errors.push('unlocked'); }
  if (!isObj(s.zones.mines)) s.zones.mines = {};
  for (const k of ['placed', 'animals', 'pets', 'museum', 'seen', 'ach', 'furnace', 'buffs']) if (!Array.isArray(s[k])) { s[k] = []; errors.push('bad ' + k); }
  if (!isObj(s.quests.active)) s.quests.active = {}; if (!Array.isArray(s.quests.done)) s.quests.done = [];
  s.playtime = num(s.playtime, 0, 0, 1e9);
  return { ok: true, errors, state: s };
}

// Migrations: each entry upgrades from version k to k+1.
const MIGRATIONS = {
  // 1: s => { ...; s.v = 2; return s; },
};
export function migrate(s) {
  if (!isObj(s)) return s;
  let guard = 0;
  while (s.v < SAVE_VERSION && MIGRATIONS[s.v] && guard++ < 50) s = MIGRATIONS[s.v](s);
  return s;
}
// Small checksum for exported saves (detects truncated/edited pastes).
export function checksum(str) { let h = 2166136261; for (let i = 0; i < str.length; i++) { h ^= str.charCodeAt(i); h = Math.imul(h, 16777619); } return (h >>> 0).toString(36); }
export function exportString(state) { const body = JSON.stringify(state); return 'SMSAVE1.' + checksum(body) + '.' + btoa(unescape(encodeURIComponent(body))); }
export function importString(str) {
  const m = /^SMSAVE1\.([0-9a-z]+)\.([A-Za-z0-9+/=]+)$/.exec(String(str).trim());
  if (!m) return { ok: false, error: 'format' };
  let body; try { body = decodeURIComponent(escape(atob(m[2]))); } catch (_) { return { ok: false, error: 'decode' }; }
  if (checksum(body) !== m[1]) return { ok: false, error: 'checksum' };
  let s; try { s = JSON.parse(body); } catch (_) { return { ok: false, error: 'json' }; }
  const r = validate(migrate(s)); return r.ok ? { ok: true, state: r.state, repaired: r.errors } : { ok: false, error: 'invalid' };
}
