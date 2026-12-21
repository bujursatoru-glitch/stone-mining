// Upgrades: tool levels (state.tools) and facility levels (state.fac) from src/data/tools.js.
// canUpgrade() lists exactly what is missing; upgrade() spends exactly the listed cost inside
// a transaction and applies the real effect (bag size, lantern light, lift, home variant...).
// Food buffs (state.buffs) also feed bonus(). Pure factory makeUpgrades() is unit-tested.
import { G } from '../G.js';
import { events } from '../core/events.js';
import { TOOLS, FACILITIES } from '../data/tools.js';
import { ITEMS } from '../data/items.js';
import { MINING } from '../data/mine-tuning.js';
import { inventory as defaultInv } from './inventory.js';
import economy from './economy.js';
import { t, tr } from '../i18n/i18n.js';

const defOf = key => TOOLS[key] || FACILITIES[key] || null;
const HIDDEN_STATS = { name: 1, cost: 1 };
export const absMinutes = s => ((s?.world?.day || 1) * 1440) + (s?.world?.min ?? 360);

export function makeUpgrades(getState = () => G.state, inv = defaultInv, econ = economy) {
  const S = getState;
  const api = {
    lastError: null,
    keys: () => [...Object.keys(TOOLS), ...Object.keys(FACILITIES)],
    toolKeys: () => Object.keys(TOOLS),
    facilityKeys: () => Object.keys(FACILITIES),
    isTool: key => !!TOOLS[key],
    def: defOf,
    maxLevel: key => Math.max(0, (defOf(key)?.levels.length || 1) - 1),
    level(key) {
      const d = defOf(key); if (!d) return 0; const s = S();
      const v = TOOLS[key] ? s.tools?.[key] : s.fac?.[key];
      return Math.max(0, Math.min(d.levels.length - 1, v | 0));
    },
    levelDef: (key, lvl = api.level(key)) => defOf(key)?.levels[lvl] || null,
    name: (key, lvl = api.level(key)) => tr(defOf(key)?.levels[lvl]?.name) || key,
    stat(key, name, lvl = api.level(key)) { const L = defOf(key)?.levels[lvl]; return L ? L[name] : undefined; },
    next(key) { const d = defOf(key); if (!d) return null; return d.levels[api.level(key) + 1] || null; },
    cost(key) { return api.next(key)?.cost || null; },
    // {ok, maxed, coins, coinsMissing, missing:[{id,q}], items:[{id,q,have}]}
    canUpgrade(key) {
      const d = defOf(key); if (!d) return { ok: false, maxed: false, unknown: true, coins: 0, coinsMissing: 0, missing: [], items: [] };
      const nx = api.next(key);
      if (!nx) return { ok: false, maxed: true, coins: 0, coinsMissing: 0, missing: [], items: [] };
      const c = nx.cost || {}; const coins = c.coins || 0; const have = S().coins | 0;
      const items = [], missing = [];
      for (const id in c.items || {}) { const q = c.items[id], h = inv.count(id); items.push({ id, q, have: h }); if (h < q) missing.push({ id, q: q - h }); }
      const coinsMissing = Math.max(0, coins - have);
      return { ok: !missing.length && !coinsMissing, maxed: false, coins, coinsMissing, missing, items };
    },
    // Old -> new stat rows for the upgrade screen: [{stat, from, to}]
    compare(key) {
      const d = defOf(key); const lv = api.level(key); const a = d?.levels[lv], b = d?.levels[lv + 1];
      if (!a || !b) return [];
      const out = [];
      for (const k in b) if (!HIDDEN_STATS[k] && b[k] !== a[k]) out.push({ stat: k, from: a[k], to: b[k] });
      return out;
    },
    // Perform the upgrade. Spends exactly the listed coins + items, all-or-nothing. opts {tx}.
    upgrade(key, { tx } = {}) {
      api.lastError = null;
      if (tx != null && tx !== econ.token()) { api.lastError = 'stale'; return false; }
      const chk = api.canUpgrade(key);
      if (!chk.ok) { api.lastError = chk.maxed ? 'maxed' : chk.unknown ? 'unknown' : chk.coinsMissing ? 'coins' : 'items'; return false; }
      const nx = api.next(key), cost = nx.cost || {}, req = cost.items || {};
      const s = S();
      G.txLock = (G.txLock || 0) + 1;
      let lvl;
      try {
        if (!inv.has(req)) { api.lastError = 'items'; return false; }
        if (!econ.spendCoins(cost.coins || 0, 'upgrade:' + key)) { api.lastError = 'coins'; return false; }
        if (!inv.removeMany(req, { reason: 'upgrade' })) { econ.addCoins(cost.coins || 0, 'refund'); api.lastError = 'items'; return false; }
        lvl = api.level(key) + 1;
        if (TOOLS[key]) (s.tools || (s.tools = {}))[key] = lvl; else (s.fac || (s.fac = {}))[key] = lvl;
        api.apply(key, lvl);
        econ.logTx?.('upgrade', key, lvl, -(cost.coins || 0));
        const m = s.metrics || (s.metrics = {}); m.upgrades = (m.upgrades || 0) + 1; if (m.firstUpgradeAt == null) m.firstUpgradeAt = Math.round(s.playtime || 0);
      } finally { G.txLock = Math.max(0, (G.txLock || 0) - 1); }
      events.emit('upgrade:done', { key, level: lvl });
      return true;
    },
    // Real effects of a level (also called on load to keep derived state in sync).
    apply(key, lvl) {
      const s = S();
      if (key === 'backpack') {
        const n = TOOLS.backpack.levels[lvl]?.slots; if (n && inv.slots.length < n) inv.resize(n);
      } else if (key === 'lift' && lvl >= 1 && !s.flags?.lift_repaired) {
        (s.flags || (s.flags = {})).lift_repaired = true;
        events.emit('flag', { name: 'lift_repaired', value: true });
      }
    },
    // --- buffs (food) ------------------------------------------------------------------------
    activeBuffs() {
      const now = absMinutes(S()); const b = S().buffs || [];
      return b.filter(x => x && x.until > now);
    },
    buff(id) { let m = 0, a = 0; for (const x of api.activeBuffs()) if (x.id === id) { m += x.mult || 0; a += x.add || 0; } return { mult: m, add: a }; },
    // Aggregated gameplay bonus by name: moveSpeed, miningSpeed, luck, detect, defense, power.
    bonus(name) {
      switch (name) {
        case 'moveSpeed': return (api.stat('boots', 'speed') || 0) + api.buff('speed').mult;
        case 'miningSpeed': return api.buff('mining').mult;
        case 'detect': return (api.stat('lantern', 'detect') || 0) + api.buff('detect').add;
        case 'luck': return (api.stat('lantern', 'detect') || 0) * MINING.luckPerDetect + api.buff('luck').mult + api.buff('detect').add * MINING.luckPerDetect * 0.5;
        case 'defense': return api.buff('defense').add;
        case 'power': return api.stat('pickaxe', 'power') || 1;
        default: return 0;
      }
    },
  };
  return api;
}

const upgrades = makeUpgrades();
Object.assign(upgrades, {
  id: 'upgrades',
  init() {
    events.on('upgrade:done', ({ key, level }) => {
      G.audio?.sfx('anvil'); setTimeout(() => G.audio?.sfx('upgrade'), 160);
      const name = upgrades.name(key, level);
      G.ui?.toast?.(t('upg.done', { name }), { icon: G.atlas?.dataURL?.((TOOLS[key] ? 't:' : 'f:') + key + ':' + level, 2) || null, kind: 'good', ms: 2800 });
      const p = G.player;
      if (p && G.zone) {
        G.particles?.emit('sparkle', p.x, p.y - 14, { color: '#ffd866', n: 14 });
        G.particles?.emit('ring', p.x, p.y - 8, { color: '#ffd866' });
        G.particles?.popup('★ ' + name, p.x, p.y - 30, '#ffd866');
      }
      if (key === 'home') refreshHouse(level);
    });
  },
  start(state) {
    state.tools ??= {}; state.fac ??= {}; state.buffs ??= [];
    // drop expired buffs, keep derived bag size in sync with the backpack level
    const now = absMinutes(state); state.buffs = state.buffs.filter(b => b && b.until > now);
    const n = TOOLS.backpack.levels[upgrades.level('backpack')]?.slots;
    if (n && state.inv?.slots && state.inv.slots.length < n) { while (state.inv.slots.length < n) state.inv.slots.push(null); }
  },
});
// Swap the player's house sprite to the new home level live (maps pick the variant on load too).
function refreshHouse(level) {
  const z = G.zone; if (!z) return;
  for (const p of z.props) if (p.type === 'house_player') {
    const v = Math.min((p.def.variants || 1) - 1, level); p.variant = v; p.sprite = 'p:house_player:' + v;
    G.particles?.emit('dust', p.x, p.y - 8, { n: 16 }); G.particles?.emit('sparkle', p.x, p.y - 40, { color: '#ffe8a0', n: 20 });
  }
}
upgrades.api = upgrades;
export default upgrades;
export const itemName = id => tr(ITEMS[id]?.name) || id;
