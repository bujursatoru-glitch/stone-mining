// Economy: coins, selling (slot / item / sell-all), shops with daily stock, weekly demand.
// Every coin change goes through addCoins/spendCoins; multi-step changes run inside
// G.txLock so autosave never captures half a transaction. Idempotency: each completed
// transaction increments state.econ.tx; callers may pass {tx: economy.token()} so a repeated
// call (double click, replayed event) with the same token is refused — coins are credited once.
// Pure factory makeEconomy(getState, inv) is unit-tested (tests/unit/economy.test.mjs).
import { G } from '../G.js';
import { events } from '../core/events.js';
import { ITEMS } from '../data/items.js';
import { BALANCE } from '../data/balance.js';
import { SHOPS, BUY_MULT, MARKET, SEEDS_BY_SEASON, SEED_STOCK } from '../data/shops.js';
import { strSeed } from '../core/rng.js';
import { inventory as defaultInv } from './inventory.js';
import { t, tr } from '../i18n/i18n.js';

export const weekOf = day => Math.floor((Math.max(1, day | 0) - 1) / MARKET.weekDays);
const noise = key => (strSeed(key) / 4294967296) * 2 - 1;   // deterministic -1..1
// Weekly demand multiplier for an item: always within [1 - demandRange, 1 + demandRange].
export function demandMult(seed, week, id) {
  const cat = ITEMS[id]?.cat || 'misc';
  const v = noise(`dm|${seed >>> 0}|${week}|${id}`) * MARKET.itemShare + noise(`dc|${seed >>> 0}|${week}|${cat}`) * MARKET.catShare;
  const m = 1 + Math.max(-1, Math.min(1, v)) * BALANCE.demandRange;
  return Math.round(m / MARKET.step) * MARKET.step;
}
export const sellable = id => { const d = ITEMS[id]; return !!d && !d.key && !d.protect && d.price > 0; };
export const buyPrice = (entry) => { const d = ITEMS[entry.id]; if (!d) return 0; return entry.price ?? d.buy ?? Math.max(1, Math.round(d.price * BUY_MULT)); };

export function makeEconomy(getState = () => G.state, inv = defaultInv) {
  let busy = 0;          // re-entrancy guard (a handler of 'sell' cannot start another sale)
  const S = getState;
  const econ = () => { const s = S(); const e = s.econ || (s.econ = {}); e.tx ??= 0; e.week ??= 0; e.pity ??= 0; e.stock ??= {}; e.log ??= []; e.demand ??= {}; return e; };
  const day = () => S().world?.day || 1;
  const lock = () => { G.txLock = (G.txLock || 0) + 1; busy++; };
  const unlock = () => { G.txLock = Math.max(0, (G.txLock || 0) - 1); busy--; };
  const record = (kind, id, q, coins) => { const e = econ(); e.tx++; e.log.push([e.tx, kind, id, q, coins, day()]); if (e.log.length > MARKET.logSize) e.log.splice(0, e.log.length - MARKET.logSize); };
  // token check: undefined token = fresh transaction; otherwise it must be exactly the next tx number
  const tokenOk = tx => tx == null || tx === econ().tx + 1;
  const stats = () => S().stats || (S().stats = {});

  const api = {
    lastError: null,
    coins: () => S().coins | 0,
    // Idempotency key for the next transaction (UI: take it when the confirm button is shown).
    token: () => econ().tx + 1,
    txValid: tx => tokenOk(tx),
    // Record a completed non-sale transaction (upgrades, crafting fees) so its token is consumed.
    logTx(kind, id, q, coins) { record(kind, id, q, coins); },
    addCoins(n, reason = 'misc') {
      n = Math.floor(n); if (!(n > 0)) return false;
      const s = S(); s.coins = Math.min(1e9, (s.coins | 0) + n);
      if (reason !== 'refund') stats().earned = (stats().earned || 0) + n;
      events.emit('coins:changed', { delta: n, total: s.coins, reason });
      return true;
    },
    spendCoins(n, reason = 'misc') {
      n = Math.floor(n); if (!(n >= 0)) return false; const s = S();
      if ((s.coins | 0) < n) { api.lastError = 'coins'; return false; }
      if (n === 0) return true;
      s.coins -= n; stats().spent = (stats().spent || 0) + n;
      events.emit('coins:changed', { delta: -n, total: s.coins, reason });
      return true;
    },
    week: () => weekOf(day()),
    nextRefreshDay: () => (weekOf(day()) + 1) * MARKET.weekDays + 1,
    daysToRefresh: () => (weekOf(day()) + 1) * MARKET.weekDays + 1 - day(),
    demand(id, week = weekOf(day())) { return demandMult(S().seed || 1, week, id); },
    // {mult, next, trend} — current multiplier and next week's preview
    demandInfo(id) {
      const w = weekOf(day()), m = api.demand(id, w), n = api.demand(id, w + 1);
      return { mult: m, next: n, trend: n > m + 0.001 ? 'up' : n < m - 0.001 ? 'down' : 'flat' };
    },
    basePrice: id => ITEMS[id]?.price || 0,
    // Current sell price per unit (0 = cannot be sold).
    price(id) { if (!sellable(id)) return 0; return Math.max(1, Math.round(ITEMS[id].price * api.demand(id))); },
    nextPrice(id) { if (!sellable(id)) return 0; return Math.max(1, Math.round(ITEMS[id].price * api.demand(id, weekOf(day()) + 1))); },
    // Why an item / slot cannot be sold: null | 'key' | 'protected' | 'kept' | 'empty' | 'worthless'
    sellBlock(id, slot) {
      const d = ITEMS[id]; if (!d) return 'empty';
      if (d.key) return 'key'; if (d.protect) return 'protected';
      if (slot && slot.keep) return 'kept'; if (!(d.price > 0)) return 'worthless';
      return null;
    },
    // Sell q from bag slot i. opts: {tx, allowKept}. Returns coins credited (0 = refused, see lastError).
    sellSlot(i, q = Infinity, { tx, allowKept = false } = {}) {
      api.lastError = null;
      if (busy) { api.lastError = 'busy'; return 0; }
      if (!tokenOk(tx)) { api.lastError = 'stale'; return 0; }
      const s = inv.slots[i]; if (!s) { api.lastError = 'empty'; return 0; }
      const block = api.sellBlock(s.id, allowKept ? null : s);
      if (block) { api.lastError = block; return 0; }
      q = Math.min(Math.floor(q === Infinity ? s.q : q), s.q); if (!(q > 0)) { api.lastError = 'qty'; return 0; }
      const id = s.id, unit = api.price(id), coins = unit * q;
      lock();
      try {
        const got = inv.takeFromSlot(i, q, { reason: 'sell' });
        if (got !== q) { api.lastError = 'qty'; return 0; }
        api.addCoins(coins, 'sell'); stats().sold = (stats().sold || 0) + q;
        record('sell', id, q, coins);
      } finally { unlock(); }
      api.lastError = null; events.emit('sell', { id, q, coins });
      return coins;
    },
    // Sell q of an item from unkept stacks (kept stacks are never touched). Returns coins.
    sellItem(id, q = Infinity, { tx } = {}) {
      api.lastError = null;
      if (busy) { api.lastError = 'busy'; return 0; }
      if (!tokenOk(tx)) { api.lastError = 'stale'; return 0; }
      const block = api.sellBlock(id); if (block) { api.lastError = block; return 0; }
      let avail = 0; for (const s of inv.slots) if (s && s.id === id && !s.keep) avail += s.q;
      q = Math.min(q === Infinity ? avail : Math.floor(q), avail); if (!(q > 0)) { api.lastError = 'qty'; return 0; }
      const unit = api.price(id), coins = unit * q;
      lock();
      try {
        let left = q; const sl = inv.slots;
        for (let i = sl.length - 1; i >= 0 && left; i--) { const s = sl[i]; if (s && s.id === id && !s.keep) left -= inv.takeFromSlot(i, Math.min(left, s.q), { reason: 'sell' }); }
        api.addCoins(coins, 'sell'); stats().sold = (stats().sold || 0) + q;
        record('sell', id, q, coins);
      } finally { unlock(); }
      api.lastError = null; events.emit('sell', { id, q, coins });
      return coins;
    },
    // Preview of sell-all: {coins, items:[{id,q,coins}], rare: true if rare+ items are included}
    previewSellAll() {
      const map = new Map();
      for (const s of inv.slots) { if (!s || api.sellBlock(s.id, s)) continue; map.set(s.id, (map.get(s.id) || 0) + s.q); }
      const items = []; let coins = 0, rare = false;
      for (const [id, q] of map) { const c = api.price(id) * q; coins += c; items.push({ id, q, coins: c }); if (['rare', 'epic', 'legendary', 'mythic'].includes(ITEMS[id].rarity)) rare = true; }
      items.sort((a, b) => b.coins - a.coins);
      return { coins, items, rare };
    },
    // Sell every unkept, sellable stack (key items, protected items and kept stacks are skipped).
    // opts.maxRarity: only sell up to that rarity (e.g. 'uncommon'). Returns coins credited.
    sellAllUnkept({ tx, maxRarity = null } = {}) {
      api.lastError = null;
      if (busy) { api.lastError = 'busy'; return 0; }
      if (!tokenOk(tx)) { api.lastError = 'stale'; return 0; }
      const order = ['common', 'uncommon', 'rare', 'epic', 'legendary', 'mythic'];
      const cap = maxRarity ? order.indexOf(maxRarity) : 99;
      const sold = new Map(); let coins = 0;
      lock();
      try {
        const sl = inv.slots;
        for (let i = 0; i < sl.length; i++) {
          const s = sl[i]; if (!s || api.sellBlock(s.id, s)) continue;
          if (order.indexOf(ITEMS[s.id].rarity) > cap) continue;
          const id = s.id, q = s.q, c = api.price(id) * q;
          if (inv.takeFromSlot(i, q, { reason: 'sell' }) !== q) continue;
          coins += c; sold.set(id, (sold.get(id) || 0) + q);
        }
        if (coins > 0) {
          api.addCoins(coins, 'sell');
          let n = 0; for (const q of sold.values()) n += q; stats().sold = (stats().sold || 0) + n;
          record('sell_all', null, n, coins);
        }
      } finally { unlock(); }
      if (!coins) { api.lastError = 'nothing'; return 0; }
      api.lastError = null;
      for (const [id, q] of sold) events.emit('sell', { id, q, coins: api.price(id) * q, bulk: true });
      return coins;
    },
    // --- shops -----------------------------------------------------------------------------------
    shopDef: id => SHOPS[id] || null,
    shopName: id => tr(SHOPS[id]?.name) || id,
    reqMet(req) {
      if (!req) return true; const s = S();
      if (req.flag && !s.flags?.[req.flag]) return false;
      if (req.visited && !(s.zones?.visited || []).includes(req.visited) && !(s.zones?.unlocked || []).includes(req.visited)) return false;
      if (req.day && day() < req.day) return false;
      if (req.season) { const season = BALANCE.seasons[s.world?.season || 0]; if (!req.season.includes(season)) return false; }
      if (req.tool && (s.tools?.[req.tool[0]] || 0) < req.tool[1]) return false;
      if (req.fac && (s.fac?.[req.fac[0]] || 0) < req.fac[1]) return false;
      return true;
    },
    // Today's entries of a shop.
    entries(shopId) {
      const sh = SHOPS[shopId]; if (!sh) return [];
      const list = [];
      if (sh.seeds) { const season = BALANCE.seasons[S().world?.season || 0]; for (const id of SEEDS_BY_SEASON[season] || []) if (ITEMS[id]) list.push({ id, stock: SEED_STOCK }); }
      for (const e of sh.items) if (ITEMS[e.id] && api.reqMet(e.req)) list.push(e);
      return list;
    },
    stockLeft(shopId, entry) {
      if (entry.stock == null) return Infinity;
      const st = econ().stock[shopId]; const bought = st && st.d === day() ? (st[entry.id] || 0) : 0;
      return Math.max(0, entry.stock - bought);
    },
    // [{id, price, stock (left today, Infinity = unlimited), max}] for the shop screen
    shop(shopId) {
      return api.entries(shopId).map(e => ({ id: e.id, price: buyPrice(e), stock: api.stockLeft(shopId, e), max: e.stock ?? Infinity }));
    },
    // Buy q units. Checks stock, coins and bag space first; all-or-nothing. opts {tx}.
    buy(shopId, itemId, q = 1, { tx } = {}) {
      api.lastError = null; q = Math.floor(q);
      if (busy) { api.lastError = 'busy'; return false; }
      if (!tokenOk(tx)) { api.lastError = 'stale'; return false; }
      if (!(q > 0)) { api.lastError = 'qty'; return false; }
      const e = api.entries(shopId).find(x => x.id === itemId); if (!e) { api.lastError = 'unavailable'; return false; }
      if (api.stockLeft(shopId, e) < q) { api.lastError = 'stock'; return false; }
      const cost = buyPrice(e) * q;
      if (api.coins() < cost) { api.lastError = 'coins'; return false; }
      if (inv.space(itemId) < q) { api.lastError = 'space'; return false; }
      lock();
      try {
        if (!api.spendCoins(cost, 'buy')) return false;
        const added = inv.add(itemId, q, { source: 'shop' });
        if (added < q) { // cannot happen after the space check, but never lose coins
          if (added > 0) inv.remove(itemId, added, { reason: 'refund' });
          api.addCoins(cost, 'refund'); api.lastError = 'space'; return false;
        }
        const st = econ().stock; let rec = st[shopId];
        if (!rec || rec.d !== day()) rec = st[shopId] = { d: day() };
        rec[itemId] = (rec[itemId] || 0) + q;
        record('buy', itemId, q, -cost);
      } finally { unlock(); }
      api.lastError = null; events.emit('buy', { id: itemId, q, coins: cost, shop: shopId });
      return true;
    },
    // Human readable reason for the last refusal (UI toasts).
    errorText(code = api.lastError) { return code ? t('econ.err.' + code) : ''; },
  };
  return api;
}

const economy = makeEconomy();
let lastWeek = -1;
// The system object IS the API (so live fields like lastError stay current on G.systems.economy).
Object.assign(economy, {
  id: 'economy',
  init() {
    // feedback for every sale / purchase (the HUD pulses the coin counter on coins:changed)
    events.on('sell', ({ bulk }) => { if (!bulk) G.audio?.sfx('sell'); });
    events.on('buy', () => G.audio?.sfx('buy'));
    events.on('day:start', ({ day } = {}) => {
      if (!G.state) return;
      const w = weekOf(day || G.state.world?.day || 1);
      if (w !== lastWeek && lastWeek >= 0) {
        G.state.econ.week = w;
        G.ui?.toast?.(t('econ.new_week'), { icon: G.atlas?.dataURL?.('ui:coin', 2) || null, ms: 3200 });
      }
      lastWeek = w;
    });
  },
  start(state) {
    state.econ ??= {}; const e = state.econ;
    e.tx ??= 0; e.pity ??= 0; e.stock ??= {}; e.log ??= []; e.demand ??= {};
    e.week = weekOf(state.world?.day || 1); lastWeek = e.week;
    if (typeof state.coins !== 'number') state.coins = BALANCE.start.coins;
  },
});
economy.api = economy;
export default economy;
