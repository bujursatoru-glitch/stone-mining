// Inventory: backpack slots (G.state.inv.slots) + key items (never lost, no slot).
// All item mutations in the game go through this API so duplication/loss bugs are
// impossible by construction. Pure logic: unit-tested in tests/unit/inventory.test.mjs.
import { G } from '../G.js';
import { ITEMS } from '../data/items.js';
import { events } from '../core/events.js';

const isKey = id => !!ITEMS[id]?.key;
const S = () => G.state;
// Quantity guard for every mutation: a positive whole number, or 0 (= do nothing). NaN, negatives and
// fractions can never reach a stack (they would duplicate items or write NaN into the save).
// allowAll: Infinity means "everything available" (capped by the caller).
export function qty(q, allowAll = false) {
  if (allowAll && q === Infinity) return Infinity;
  q = Math.floor(Number(q));
  return Number.isFinite(q) && q > 0 ? q : 0;
}

export function makeInventory(getState = S) {
  const inv = {
    get slots() { return getState().inv.slots; },
    keyItems() { const s = getState(); return s.keyItems || (s.keyItems = {}); },
    count(id) {
      if (isKey(id)) return inv.keyItems()[id] || 0;
      let n = 0; for (const s of inv.slots) if (s && s.id === id) n += s.q; return n;
    },
    has(req) { for (const id in req) if (inv.count(id) < req[id]) return false; return true; },
    missing(req) { const out = {}; for (const id in req) { const m = req[id] - inv.count(id); if (m > 0) out[id] = m; } return out; },
    // How many of id can still fit.
    space(id) {
      const def = ITEMS[id]; if (!def) return 0; if (isKey(id)) return Infinity;
      let n = 0; for (const s of inv.slots) { if (!s) n += def.stack; else if (s.id === id) n += Math.max(0, def.stack - s.q); } return n;
    },
    // Add up to q. Returns the amount actually added (0..q). Never exceeds stack sizes.
    add(id, q = 1, { source = null, silent = false } = {}) {
      const def = ITEMS[id]; q = qty(q); if (!def || !q) return 0;
      let left = q;
      if (isKey(id)) { const k = inv.keyItems(); k[id] = (k[id] || 0) + q; left = 0; }
      else {
        const slots = inv.slots;
        for (const s of slots) { if (!left) break; if (s && s.id === id && s.q < def.stack) { const m = Math.min(left, def.stack - s.q); s.q += m; left -= m; } }
        for (let i = 0; i < slots.length && left; i++) if (!slots[i]) { const m = Math.min(left, def.stack); slots[i] = { id, q: m, keep: false }; left -= m; }
      }
      const added = q - left;
      if (added && !silent) events.emit('item:gained', { id, q: added, source });
      if (left && !silent) events.emit('inventory:full', { id, left });
      return added;
    },
    // Remove exactly q or nothing. Takes from the last stacks first.
    remove(id, q = 1, { reason = null } = {}) {
      if (q === 0) return true; q = qty(q); if (!q || inv.count(id) < q) return false;
      if (isKey(id)) { const k = inv.keyItems(); k[id] -= q; if (k[id] <= 0) delete k[id]; }
      else {
        let left = q; const slots = inv.slots;
        for (let i = slots.length - 1; i >= 0 && left; i--) { const s = slots[i]; if (s && s.id === id) { const m = Math.min(left, s.q); s.q -= m; left -= m; if (!s.q) slots[i] = null; } }
      }
      events.emit('item:lost', { id, q, reason });
      return true;
    },
    // Atomic multi-remove: all or nothing.
    removeMany(req, opts) { if (!inv.has(req)) return false; for (const id in req) inv.remove(id, req[id], opts); return true; },
    // Remove from a specific slot (selling from the grid). Returns amount removed.
    takeFromSlot(i, q, opts) { const s = inv.slots[i]; q = qty(q, true); if (!s || !q) return 0; const m = Math.min(q, s.q); s.q -= m; if (!s.q) inv.slots[i] = null; events.emit('item:lost', { id: s.id, q: m, reason: opts?.reason }); return m; },
    swap(i, j) { const sl = inv.slots; if (i === j || i < 0 || j < 0 || i >= sl.length || j >= sl.length) return; const a = sl[i], b = sl[j];
      if (a && b && a.id === b.id && a.q + b.q <= ITEMS[a.id].stack) { b.q += a.q; sl[i] = null; } else { sl[i] = b; sl[j] = a; } events.emit('inventory:changed'); },
    toggleKeep(i) { const s = inv.slots[i]; if (s) { s.keep = !s.keep; events.emit('inventory:changed'); } },
    // Sort: rarity desc then category then id; merges partial stacks.
    sort(mode = 'rarity') {
      const order = ['mythic', 'legendary', 'epic', 'rare', 'uncommon', 'common'];
      const items = inv.slots.filter(Boolean); const merged = new Map();
      for (const s of items) { const k = s.id; if (!merged.has(k)) merged.set(k, { q: 0, keep: false }); const m = merged.get(k); m.q += s.q; m.keep = m.keep || s.keep; }
      const list = [];
      for (const [id, m] of merged) { let q = m.q; while (q > 0) { const n = Math.min(q, ITEMS[id].stack); list.push({ id, q: n, keep: m.keep }); q -= n; } }
      list.sort((a, b) => {
        const A = ITEMS[a.id], B = ITEMS[b.id];
        if (mode === 'category') return A.cat.localeCompare(B.cat) || order.indexOf(A.rarity) - order.indexOf(B.rarity) || a.id.localeCompare(b.id);
        if (mode === 'value') return B.price - A.price || a.id.localeCompare(b.id);
        return order.indexOf(A.rarity) - order.indexOf(B.rarity) || A.cat.localeCompare(B.cat) || a.id.localeCompare(b.id);
      });
      const sl = inv.slots; for (let i = 0; i < sl.length; i++) sl[i] = list[i] || null;
      events.emit('inventory:changed');
    },
    // Resize (backpack upgrade). Shrinking never deletes: overflow goes to home storage.
    resize(n) {
      const sl = inv.slots; while (sl.length < n) sl.push(null);
      const st = getState();
      while (sl.length > n) { const x = sl.pop(); if (x) (st.storage.home || (st.storage.home = [])).push(x); }
      events.emit('inventory:changed');
    },
    selected() { const s = getState(); return inv.slots[s.sel] || null; },
    freeSlots() { return inv.slots.filter(s => !s).length; },
  };
  return inv;
}
export const inventory = makeInventory();
export default { id: 'inventory', api: inventory, init() { G.inventory = inventory; } };

// --- Containers (home storage, chests): arrays of {id,q} | null with a fixed size --------
// key: 'home' or a chest key '<zone>:<tx>,<ty>'. Size from facilities (home) or 24 (chest).
export function containerSlots(key, size) {
  const st = G.state.storage; let arr = key === 'home' ? st.home : (st.chests[key] || (st.chests[key] = []));
  if (key === 'home' && !Array.isArray(st.home)) arr = st.home = [];
  while (arr.length < size) arr.push(null);
  return arr;
}
// Move q of slot i between the bag and a container. dir: 'store' | 'take'. Returns moved amount.
export function transfer(key, size, dir, i, q) {
  const box = containerSlots(key, size), bag = G.state.inv.slots;
  const from = dir === 'store' ? bag : box, to = dir === 'store' ? box : bag;
  const s = from[i]; q = qty(q, true); if (!s || !q) return 0; const def = ITEMS[s.id]; if (!def) return 0; let left = Math.min(q, s.q);
  for (const t of to) { if (!left) break; if (t && t.id === s.id && t.q < def.stack) { const m = Math.min(left, def.stack - t.q); t.q += m; left -= m; } }
  for (let k = 0; k < to.length && left; k++) if (!to[k]) { const m = Math.min(left, def.stack); to[k] = { id: s.id, q: m, keep: !!s.keep }; left -= m; }
  const moved = Math.min(q, s.q) - left; s.q -= moved; if (!s.q) from[i] = null;
  if (moved) events.emit('inventory:changed');
  return moved;
}
