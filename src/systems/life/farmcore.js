// Pure farm-tile logic (unit-tested in tests/unit/farming.test.mjs; no DOM, no G).
// A tile record lives in state.farm.tiles['<zone>:<tx>,<ty>']:
//   o  original terrain local name (null when the map already had soil there)
//   c  crop id | null     s stage (0 = seeds .. N = ripe, N = CROPS[c].days.length)
//   g  days grown in the current stage     w  last day watered (absolute day number)
//   f  fertiliser 0|1     n  watered growing days (care)   gd  growing days since planting
//   p  day planted        d  1 = withered      r  regrow countdown (-1 = none)
//   t  day tilled         dry consecutive dry days while empty (for reverting soil)
import { CROPS, FARMING } from '../../data/crops.js';

export const tileKey = (zone, tx, ty) => zone + ':' + tx + ',' + ty;
export function parseKey(k) {
  const i = k.lastIndexOf(':'); const j = k.indexOf(',', i);
  return { zone: k.slice(0, i), tx: +k.slice(i + 1, j), ty: +k.slice(j + 1) };
}
export const stagesOf = id => (CROPS[id] ? CROPS[id].days.length : 0);
export function newTile(orig, day) { return { o: orig ?? null, c: null, s: 0, g: 0, w: 0, f: 0, n: 0, gd: 0, p: 0, d: 0, r: -1, t: day | 0, dry: 0 }; }
export const isRipe = rec => !!rec && !!rec.c && !rec.d && rec.s >= stagesOf(rec.c);
export const isWetToday = (rec, day) => !!rec && rec.w === day;
export const inSeason = (id, seasonName, greenhouse) => !!CROPS[id] && (greenhouse || CROPS[id].seasons.includes(seasonName));

// Why a seed cannot be planted here (null = ok).
export function plantBlocker(rec, id, seasonName, greenhouse) {
  if (!CROPS[id]) return 'unknown';
  if (!rec) return 'untilled';
  if (rec.c) return 'occupied';
  if (!inSeason(id, seasonName, greenhouse)) return 'season';
  return null;
}
export function plantCrop(rec, id, day) {
  rec.c = id; rec.s = 0; rec.g = 0; rec.n = 0; rec.gd = 0; rec.p = day | 0; rec.d = 0; rec.r = -1; rec.dry = 0;
  return rec;
}
// Water today. Returns true when the tile was dry.
export function waterTile(rec, day) { if (rec.w === day) return false; rec.w = day; rec.dry = 0; return true; }

// One night passes: prevDay -> the next morning (newSeason = season name of the new day).
// rained: the previous day was rainy (outdoor tiles count as watered).
// Returns 'grew' | 'ripe' | 'withered' | 'dry' | 'revert' | null.
export function growNight(rec, { prevDay, newSeason, greenhouse = false, rained = false }) {
  const wet = rec.w === prevDay || (rained && !greenhouse);
  if (!rec.c) {
    if (wet) { rec.dry = 0; return null; }
    rec.dry = (rec.dry | 0) + 1;
    return rec.o != null && rec.dry >= FARMING.revertDays ? 'revert' : null;
  }
  if (rec.d) return null;
  const def = CROPS[rec.c]; if (!def) { rec.d = 1; return 'withered'; }
  if (!greenhouse && !def.seasons.includes(newSeason)) { rec.d = 1; return 'withered'; }
  const N = def.days.length;
  rec.gd = (rec.gd | 0) + 1;
  if (!wet) return 'dry';
  rec.n = (rec.n | 0) + 1;
  if (rec.r > 0) {                           // regrowing after a harvest
    rec.r -= 1;
    if (rec.r <= 0) { rec.r = -1; rec.s = N; return 'ripe'; }
    return 'grew';
  }
  if (rec.s >= N) return null;               // already ripe: waits for the harvest
  rec.g = (rec.g | 0) + 1;
  if (rec.g >= def.days[rec.s]) { rec.s += 1; rec.g = 0; return rec.s >= N ? 'ripe' : 'grew'; }
  return 'grew';
}
// Harvest quality 0..2 from care (watered share of growing days) and fertiliser. r in [0,1).
export function qualityRoll(rec, r) {
  const Q = FARMING.quality;
  const care = rec.gd > 0 ? Math.min(1, rec.n / rec.gd) : 1;
  const f = rec.f ? 1 : 0;
  const p2 = Q.base2 + Q.fert2 * f + (care >= Q.perfectCare ? Q.care2 : 0);
  const p1 = Q.base1 + Q.fert1 * f + Q.care1 * care;
  if (r < p2) return 2;
  if (r < p2 + p1) return 1;
  return 0;
}
// Pick a ripe crop. rand() -> [0,1). Returns {id, q, quality} or null; updates the record
// (regrowing crops go back to their fruiting stage, single-harvest crops leave empty soil).
export function harvestCrop(rec, rand = Math.random) {
  if (!isRipe(rec)) return null;
  const id = rec.c, def = CROPS[id];
  const quality = qualityRoll(rec, rand());
  const [a, b] = def.yield || [1, 1];
  const q = a + Math.floor(rand() * (b - a + 1)) + (FARMING.qualityYield[quality] | 0);
  if (def.regrow > 0) { rec.s = def.days.length - 1; rec.g = 0; rec.r = def.regrow; }
  else { rec.c = null; rec.s = 0; rec.g = 0; rec.n = 0; rec.gd = 0; rec.r = -1; rec.f = 0; rec.p = 0; }
  return { id, q, quality };
}
// Clear a withered / unwanted plant (soil stays tilled).
export function clearCrop(rec) { rec.c = null; rec.s = 0; rec.g = 0; rec.n = 0; rec.gd = 0; rec.d = 0; rec.r = -1; rec.p = 0; }

// Tiles affected by a hoe / can of `level` aimed at (tx, ty) facing dir.
const FWD = { down: [0, 1], up: [0, -1], left: [-1, 0], right: [1, 0] };
export function patternTiles(level, dir, tx, ty, out = []) {
  out.length = 0;
  const pat = FARMING.patterns[Math.max(0, Math.min(FARMING.patterns.length - 1, level | 0))];
  const [fx, fy] = FWD[dir] || FWD.down; const ax = -fy, ay = fx;
  for (const [a, f] of pat) out.push([tx + a * ax + f * fx, ty + a * ay + f * fy]);
  return out;
}
// Tiles watered by a sprinkler kind at (tx, ty).
export function sprinklerTiles(kind, tx, ty) {
  const shape = FARMING.sprinkler[kind]; const out = [];
  if (!shape) return out;
  for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) {
    if (!dx && !dy) continue;
    if (shape === 'plus' && dx && dy) continue;
    out.push([tx + dx, ty + dy]);
  }
  return out;
}
