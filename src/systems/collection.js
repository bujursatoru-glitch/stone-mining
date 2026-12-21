// Collection: ore book entries (first found date/zone/floor, count, best specimen quality) and
// museum donations with predictable milestone rewards (PRD 6, 10; brief §9).
// state.collection[id] = {d, s, y, z, f, deep, n, q}  ·  state.museum = [itemId, ...]
import { G } from '../G.js';
import { events } from '../core/events.js';
import { ITEMS } from '../data/items.js';
import { ZONES, ZONE_IDS } from '../data/zones.js';
import { RECIPES } from '../data/recipes.js';
import { TOOLS, FACILITIES } from '../data/tools.js';
import { MUSEUM_MILESTONES, SPECIAL_NODES } from '../data/mine-tuning.js';
import { inventory as defaultInv } from './inventory.js';
import economy from './economy.js';
import { t, tr } from '../i18n/i18n.js';

const BOOK_CATS = ['ore', 'fossil', 'relic', 'geode'];
const MUSEUM_CATS = ['ore', 'fossil', 'relic'];
const ORDER = ['common', 'uncommon', 'rare', 'epic', 'legendary', 'mythic'];
export const BOOK_IDS = Object.keys(ITEMS).filter(id => BOOK_CATS.includes(ITEMS[id].cat))
  .sort((a, b) => BOOK_CATS.indexOf(ITEMS[a].cat) - BOOK_CATS.indexOf(ITEMS[b].cat) || ORDER.indexOf(ITEMS[a].rarity) - ORDER.indexOf(ITEMS[b].rarity));
export const MUSEUM_IDS = BOOK_IDS.filter(id => MUSEUM_CATS.includes(ITEMS[id].cat));

// Where an item can be found: [{zone, f0, f1, w}] from zone ore tables + special nodes' drop tables.
const locCache = new Map();
export function locations(id) {
  let l = locCache.get(id); if (l) return l; l = [];
  for (const z of ZONE_IDS) for (const [oid, w, f0, f1] of ZONES[z].ores) {
    if (oid === id || (SPECIAL_NODES[oid]?.drops || []).some(d => d[0] === id)) l.push({ zone: z, f0, f1, w });
  }
  locCache.set(id, l); return l;
}
// What an item is used for: [{kind:'recipe'|'upgrade', id, q}]
const useCache = new Map();
export function uses(id) {
  let u = useCache.get(id); if (u) return u; u = [];
  for (const rid in RECIPES) if (RECIPES[rid].in[id]) u.push({ kind: 'recipe', id: rid, out: RECIPES[rid].out[0], q: RECIPES[rid].in[id] });
  for (const [set, kind] of [[TOOLS, 'tool'], [FACILITIES, 'facility']]) for (const key in set) set[key].levels.forEach((L, lv) => { const q = L.cost?.items?.[id]; if (q) u.push({ kind, id: key, level: lv, q }); });
  useCache.set(id, u); return u;
}

export function makeCollection(getState = () => G.state, inv = defaultInv, econ = economy) {
  const S = getState;
  const book = () => { const s = S(); return s.collection && typeof s.collection === 'object' ? s.collection : (s.collection = {}); };
  const museum = () => { const s = S(); return Array.isArray(s.museum) ? s.museum : (s.museum = []); };
  const api = {
    BOOK_IDS, MUSEUM_IDS, locations, uses,
    isCollectible: id => BOOK_CATS.includes(ITEMS[id]?.cat),
    museumEligible: id => MUSEUM_CATS.includes(ITEMS[id]?.cat),
    entry: id => book()[id] || null,
    found: id => !!book()[id],
    // Record a find. ctx: {zone, floor, quality, q}. Returns {first, entry} (null if not collectible).
    discover(id, ctx = {}) {
      if (!api.isCollectible(id)) return null;
      const s = S(), b = book(), w = s.world || {};
      let e = b[id]; const first = !e;
      if (!e) e = b[id] = { d: w.day || 1, s: w.season || 0, y: w.year || 1, z: ctx.zone || null, f: ctx.floor || 0, deep: ctx.floor || 0, n: 0, q: 0 };
      e.n += Math.max(1, ctx.q | 0);
      if ((ctx.floor | 0) > (e.deep | 0)) e.deep = ctx.floor | 0;
      if ((ctx.quality | 0) > (e.q | 0)) e.q = ctx.quality | 0;
      events.emit('ore:discovered', { id, rarity: ITEMS[id].rarity, first, quality: ctx.quality | 0 });
      return { first, entry: e };
    },
    donated: id => museum().includes(id),
    // null if donatable, else 'not_eligible' | 'donated' | 'missing'
    donateBlock(id) {
      if (!api.museumEligible(id)) return 'not_eligible';
      if (museum().includes(id)) return 'donated';
      if (inv.count(id) < 1) return 'missing';
      return null;
    },
    donatable() { const out = []; for (const id of MUSEUM_IDS) if (!api.donateBlock(id)) out.push(id); return out; },
    // Donate one specimen. Returns {ok, rewards:[milestone...]} and emits museum:donate.
    donate(id) {
      const block = api.donateBlock(id); if (block) return { ok: false, reason: block, rewards: [] };
      G.txLock = (G.txLock || 0) + 1; const rewards = [];
      try {
        if (!inv.remove(id, 1, { reason: 'donate' })) return { ok: false, reason: 'missing', rewards };
        museum().push(id);
        if (!book()[id]) api.discover(id, { zone: null });
        const n = museum().length; const s = S(); const claimed = s.museumClaimed || (s.museumClaimed = []);
        for (const m of MUSEUM_MILESTONES) {
          if (n < m.n || claimed.includes(m.n)) continue;
          claimed.push(m.n);
          if (m.coins) econ.addCoins(m.coins, 'museum');
          const left = {};
          for (const iid in m.items || {}) { const a = inv.add(iid, m.items[iid], { source: 'museum' }); if (a < m.items[iid]) left[iid] = m.items[iid] - a; }
          // overflow goes to home storage so rewards are never lost
          for (const iid in left) (s.storage.home || (s.storage.home = [])).push({ id: iid, q: left[iid], keep: false });
          if (m.title) (s.flags || (s.flags = {}))['title_' + m.title] = true;
          rewards.push(m);
        }
      } finally { G.txLock = Math.max(0, (G.txLock || 0) - 1); }
      events.emit('museum:donate', { id, total: museum().length, rewards });
      return { ok: true, rewards };
    },
    // Summary for the journal / museum UI.
    progress() {
      const b = book(); let found = 0; for (const id of BOOK_IDS) if (b[id]) found++;
      const donated = museum().length; const claimed = S().museumClaimed || [];
      const ms = MUSEUM_MILESTONES.map(m => ({ n: m.n, coins: m.coins || 0, items: m.items || {}, title: m.title || null, claimed: claimed.includes(m.n), reached: donated >= m.n }));
      return { found, total: BOOK_IDS.length, donated, museumTotal: MUSEUM_IDS.length, milestones: ms, next: ms.find(m => !m.reached) || null };
    },
    // Full book listing: [{id, rarity, cat, found, entry, donated, price, locations, uses}]
    list() {
      const b = book();
      return BOOK_IDS.map(id => ({ id, rarity: ITEMS[id].rarity, cat: ITEMS[id].cat, found: !!b[id], entry: b[id] || null, donated: museum().includes(id), price: ITEMS[id].price, locations: locations(id), uses: uses(id) }));
    },
    // "Day 4 · Spring · Year 1 · Emberdeep F7" for the book.
    foundText(id) {
      const e = book()[id]; if (!e) return '';
      const season = t('season.' + ['spring', 'summer', 'autumn', 'winter'][e.s || 0]);
      const zone = e.z ? (e.z.startsWith('mine:') ? e.z.split(':')[1] : e.z) : null;
      const where = zone && ZONES[zone] ? tr(ZONES[zone].name) + (e.f ? ' · ' + t('hud.floor', { n: e.f }) : '') : '';
      return t('col.found_on', { day: e.d, season, year: e.y }) + (where ? ' — ' + where : '');
    },
  };
  return api;
}

const collection = makeCollection();
Object.assign(collection, {
  id: 'collection',
  init() {
    events.on('museum:donate', ({ id, rewards }) => {
      G.audio?.sfx('chest_open');
      G.ui?.toast?.(t('col.donated', { item: tr(ITEMS[id]?.name) }), { icon: G.atlas?.dataURL?.('i:' + id, 2) || null, rarity: ITEMS[id]?.rarity });
      for (const m of rewards) {
        G.audio?.sfx('quest_done');
        const items = Object.entries(m.items || {}).map(([iid, q]) => q + '× ' + tr(ITEMS[iid]?.name)).join(', ');
        G.ui?.toast?.(t('col.milestone', { n: m.n, coins: m.coins, items }), { icon: G.atlas?.dataURL?.('ui:star', 2) || null, kind: 'good', ms: 4200 });
      }
    });
  },
  start(state) {
    if (!state.collection || typeof state.collection !== 'object' || Array.isArray(state.collection)) state.collection = {};
    if (!Array.isArray(state.museum)) state.museum = [];
    state.museumClaimed ??= [];
  },
});
collection.api = collection;
export default collection;
