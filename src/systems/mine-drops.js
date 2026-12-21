// Pure mining logic: node info, weighted ore tables per zone/floor, luck, mythic protection
// and drop rolls. No DOM, no globals: unit-tested in tests/unit/drops.test.mjs.
import { ORES } from '../data/ores.js';
import { ITEMS } from '../data/items.js';
import { ZONES } from '../data/zones.js';
import { MINING, SPECIAL_NODES, PITY, GEMS, RARITY_RANK, MINE_EVENTS } from '../data/mine-tuning.js';
import { rng, strSeed } from '../core/rng.js';

const FALLBACK_COLORS = ['#47444f', '#635f69', '#837d85', '#a7a0a3'];

// Static description of a node kind (ore id or special node id). Cached.
const infoCache = new Map();
export function nodeInfo(id) {
  let n = infoCache.get(id); if (n) return n;
  const o = ORES[id], s = SPECIAL_NODES[id], it = ITEMS[id];
  const src = o || s || {};
  n = {
    id, rarity: src.rarity || it?.rarity || 'common', hardness: src.hardness ?? 0, hp: src.hp ?? 4, xp: src.xp ?? 2,
    colors: src.colors || FALLBACK_COLORS, glow: src.glow ?? null,
    rock: s ? (s.rock === undefined ? null : s.rock) : null,          // rock style override (null = zone style)
    overlay: s ? (s.overlay || id) : id,                               // ore overlay sprite id ('no:<overlay>')
    drops: s ? s.drops : null, special: !!s,
  };
  n.rank = RARITY_RANK[n.rarity] ?? 0;
  infoCache.set(id, n); return n;
}
export const rarityOf = id => nodeInfo(id).rarity;
export const isMythic = id => rarityOf(id) === 'mythic';

// Deterministic seed for a node/floor roll.
export const rollSeed = (seed, key, day, i = 0) => strSeed(`${seed >>> 0}|${key}|${day}|${i}`);

// Weighted ore table for a zone mine floor: [[id, weight]] (only entries whose floor range matches).
// luck >= 0 raises rarer weights; event may be {kind:'crystal_bloom'} for the zone.
export function oreTable(zoneId, floor, { luck = 0, event = null } = {}) {
  const z = ZONES[zoneId]; if (!z) return [['stone', 1]];
  const out = [];
  for (const [id, w, f0, f1] of z.ores) {
    if (floor < f0 || floor > f1) continue;
    let weight = w;
    const r = rarityOf(id);
    if (luck > 0) weight *= 1 + luck * (MINING.luckWeight[r] || 0);
    if (event && event.kind === 'crystal_bloom' && GEMS.includes(id)) weight *= MINE_EVENTS.kinds.crystal_bloom.gemMult;
    // deeper floors: gently favour the deeper half of each ore's range
    if (f1 > f0 && RARITY_RANK[r] >= 2) weight *= 0.85 + 0.3 * ((floor - f0) / (f1 - f0));
    out.push([id, weight]);
  }
  return out.length ? out : [['stone', 1]];
}
export const mythicEligible = table => table.some(e => isMythic(e[0]));

// Mythic weight multiplier from the protection counter. Ramps from 1 to PITY.maxMult once the
// counter passes BALANCE.mythicPityRolls (passed as `start`). Never makes a Mythic certain.
export function pityMult(pity, start) {
  if (!(pity > start)) return 1;
  const k = Math.min(1, (pity - start) / PITY.ramp);
  return 1 + k * (PITY.maxMult - 1);
}
// Probability of a mythic for a table at a given pity (for UI/QA and tests).
export function mythicChance(table, pity = 0, start = Infinity) {
  const m = pityMult(pity, start); let tot = 0, my = 0;
  for (const [id, w] of table) { const ww = isMythic(id) ? w * m : w; tot += ww; if (isMythic(id)) my += ww; }
  return tot ? my / tot : 0;
}
// Pick one ore id from the table. r: rng() object (core/rng.js).
export function rollOre(table, r, { pity = 0, pityStart = Infinity } = {}) {
  const m = pityMult(pity, pityStart);
  let tot = 0; for (const [id, w] of table) tot += isMythic(id) ? w * m : w;
  let x = r.next() * tot;
  for (const [id, w] of table) { x -= isMythic(id) ? w * m : w; if (x < 0) return id; }
  return table[table.length - 1][0];
}
// Update the protection counter after a mythic-eligible node was mined.
export const nextPity = (pity, minedId, eligible) => isMythic(minedId) ? 0 : (eligible ? (pity | 0) + 1 : (pity | 0));

// Specimen quality for the collection book: 0 normal, 1 fine, 2 pristine.
export function rollQuality(r, luck = 0) {
  const q = MINING.quality, k = 1 + luck * q.luckScale, x = r.next();
  if (x < q.pristine * k) return 2;
  if (x < (q.pristine + q.fine) * k) return 1;
  return 0;
}
// Weighted pick from [[id, w, qMin, qMax]] lists -> {id, q}.
export function rollLoot(list, r) {
  let tot = 0; for (const e of list) tot += e[1];
  let x = r.next() * tot;
  for (const e of list) { x -= e[1]; if (x < 0) return { id: e[0], q: r.int(e[2], e[3]) }; }
  const e = list[list.length - 1]; return { id: e[0], q: e[2] };
}
// Drops for a broken node -> [{id, q}] (merged by id).
// ctx: {tier: pickaxe tier, luck, qtyBonus (events), floor}
export function rollDrops(nodeId, r, { tier = 0, luck = 0, qtyBonus = 0, floor = 0 } = {}) {
  const info = nodeInfo(nodeId); const out = [];
  const push = (id, q) => { if (!ITEMS[id] || q <= 0) return; const e = out.find(o => o.id === id); if (e) e.q += q; else out.push({ id, q }); };
  if (info.drops) { const d = rollLoot(info.drops, r); push(d.id, d.q + (qtyBonus > 0 && rarityOf(d.id) !== 'mythic' ? qtyBonus : 0)); }
  else {
    const range = MINING.qtyOverride[nodeId] || MINING.qty[info.rarity] || [1, 1];
    let q = r.int(range[0], range[1]);
    const over = Math.max(0, tier - info.hardness);
    if (info.rank < 5 && r.next() < over * MINING.doubleDropPerTier * (1 + luck)) q += 1;
    if (info.rank < 5) q += qtyBonus;
    push(nodeId, q);
  }
  if (nodeId !== 'stone' && info.rank <= 3 && r.next() < MINING.bonusStoneChance) push('stone', 1);
  if (floor >= 2 && nodeId !== 'geode' && nodeId !== 'star_geode' && r.next() < MINING.bonusGeodeChance * (1 + luck)) push('geode', 1);
  return out;
}
// Mining skill level from xp (pure).
export function levelFromXp(xp) {
  let lv = 0; while (lv < MINING.maxLevel && xp >= xpForLevel(lv + 1)) lv++;
  return lv;
}
export const xpForLevel = lv => lv <= 0 ? 0 : Math.round(MINING.xpBase * Math.pow(lv, MINING.xpExp));

// Roll the ores of a generated mine floor (positions from the map generator). Deterministic per
// save seed + floor + day. fixed nodes (node[3]?.fixed) keep their ore.
export function rollFloorOres(nodes, { seed, key, day, zone, floor, luck = 0, event = null, pity = 0, pityStart = Infinity }) {
  const table = oreTable(zone, floor, { luck, event });
  const out = new Array(nodes.length);
  for (let i = 0; i < nodes.length; i++) {
    const n = nodes[i];
    if (n[3] && n[3].fixed) { out[i] = n[0]; continue; }
    out[i] = rollOre(table, rng(rollSeed(seed, key, day, i)), { pity, pityStart });
  }
  return out;
}
export { rng };
