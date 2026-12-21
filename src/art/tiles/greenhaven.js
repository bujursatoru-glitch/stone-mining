// Greenhaven terrain set (REFERENCE IMPLEMENTATION for other zone art modules).
// Warm mountain-valley mining village: lush clover grass, packed earth lanes, river
// water, tilled fields, mossy cobbles, grass-topped earth cliffs, the old quarry
// cave and the homestead interior.
//
// Technique notes (re-usable by other zones):
//  * Every painter is seamless on 16x16 (fbm period 16; details kept inside a 1px margin).
//  * All variants of one terrain share the same fine-grained base noise (so any variant can sit
//    next to any other without a seam); variants differ by clustered details kept inside the
//    margin. Many lightly-weighted variants + the chunk's world-scale tint hide the 16px period.
//  * Large blob noise at tile scale reads as a grid once repeated: keep the base noise fine
//    (scale 3-4) and low contrast; let the details carry the interest.
//  * No Bayer dithering in organic textures (it reads as a diamond/cross-hatch grid);
//    tone boundaries are broken with per-pixel hash jitter instead.
//  * Engine edge `fringe` is not used: it currently paints along the overlay tile border.
import { defineTerrain } from '../../world/terrain.js';
import { registerBaker } from '../../render/atlas.js';
import { bakeTerrains } from '../../render/terrain-bake.js';
import { fbm } from '../noise.js';
import { hash2 } from '../../core/rng.js';
import { P } from '../palette.js';
import { mix } from '../color.js';

const T = 16;
// --- shared helpers ----------------------------------------------------------
/** Seamless fbm on a 16px period. */
export const field = (x, y, seed, scale = 4, octaves = 2) => fbm(x, y, { seed, scale, octaves, period: T });
/** Hash jitter centred on 0 (breaks tone contours without a dither grid). */
const jit = (x, y, s, a) => (hash2(x & 15, y & 15, s) - 0.5) * a;
/** Scatter up to n points inside [m, T-1-m] keeping a minimum (manhattan) distance; deterministic. */
export function scatter(n, seed, minD = 3, m = 1, tries = 60) {
  const pts = [];
  for (let i = 0; i < tries && pts.length < n; i++) {
    const x = m + Math.floor(hash2(i, seed, 701) * (T - 2 * m)), y = m + Math.floor(hash2(seed, i, 702) * (T - 2 * m));
    if (pts.every(q => Math.abs(q[0] - x) + Math.abs(q[1] - y) >= minD)) pts.push([x, y, hash2(x, y, seed + 703)]);
  }
  return pts;
}
const tone = (t, stops, cols) => { for (let i = 0; i < stops.length; i++) if (t < stops[i]) return cols[i]; return cols[cols.length - 1]; };
/** n variant entries {w, paint} that call fn(p, v) with weights ws. */
const variants = (ws, fn) => ws.map(w => ({ w, paint: (p, { v }) => fn(p, v) }));

// --- palettes (local, hue-shifted: shadows lean blue/violet, lights lean warm yellow) ----
const GR = P.grass;
export const GRS = {
  ink: '#1c3328', dk: GR[2], sh: GR[3], lo: mix(GR[3], GR[4], 0.5), base: GR[4],
  hi: mix(GR[4], GR[5], 0.4), li: GR[5], tip: mix(GR[5], GR[6], 0.6), sun: '#d8e08a',
};
const E = P.earth;
const DIRT = { ink: '#3a2420', dk: E[2], sh: mix(E[2], E[3], 0.55), lo: mix(E[3], E[4], 0.3), base: mix(E[3], E[4], 0.52), hi: mix(E[4], E[5], 0.15), li: mix(E[4], E[5], 0.55) };
const PATH = { dk: mix(E[3], E[4], 0.3), sh: mix(E[4], E[3], 0.4), lo: mix(E[4], E[5], 0.12), base: mix(E[4], E[5], 0.32), hi: mix(E[4], E[5], 0.55), li: mix(E[5], E[6], 0.45) };
const SA = P.sand;
const SAND = { dk: SA[2], sh: mix(SA[3], SA[2], 0.3), lo: mix(SA[3], SA[4], 0.45), base: SA[4], hi: mix(SA[4], SA[5], 0.45), li: SA[5], wet: mix(SA[3], P.water[2], 0.3) };
const SOIL = { ink: '#24161a', dk: '#3a2422', sh: '#4a2e27', base: '#5b392c', hi: '#714832', li: '#87593b' };
const ST = P.stone;
export const COB = { mortar: '#4a3c3a', mortar2: '#57483f', dk: mix(ST[3], E[3], 0.35), base: mix(ST[4], E[4], 0.3), hi: mix(ST[5], E[5], 0.3), li: mix(ST[6], E[6], 0.3), alt: mix(mix(ST[4], E[4], 0.3), '#8aa080', 0.22), alt2: mix(ST[4], E[4], 0.55) };
const WA = P.water;
const WATER = { dk: mix(WA[1], WA[2], 0.6), dk2: mix(WA[2], WA[3], 0.25), base: mix(WA[2], WA[3], 0.45), hi2: mix(WA[2], WA[3], 0.62), hi: mix(WA[3], WA[4], 0.35), li: mix(WA[4], WA[5], 0.4), glint: WA[5], white: WA[6] };
const CAVE = { ink: '#150f14', top: '#1d161c', top2: '#241b21', topHi: '#2f2429', dk: '#2e2327', sh: '#40312f', base: '#57443b', hi: '#705a4b', li: '#8e7660', warm: '#a8865e' };
const FLOOR = { dk: '#3a2e2c', sh: '#4a3c36', base: '#5a4a40', hi: '#6a584a', li: '#85705e', coal: '#2a2228' };
const WD = P.wood;
const PLANK = { gap: '#5a3420', dk: WD[3], rows: [mix(WD[4], WD[5], 0.3), mix(WD[4], WD[5], 0.55), mix(WD[4], WD[5], 0.12), mix(WD[4], WD[5], 0.42)], grain: mix(WD[3], WD[4], 0.6), hi: mix(WD[5], WD[6], 0.5), nail: '#4a3a3a' };
const ROCK = { ink: '#2a1c1c', dk: '#3e2a24', sh: '#5a3c2e', base: '#74503a', hi: '#916849', li: '#b08660', stone: mix(ST[4], E[4], 0.35), stoneHi: mix(ST[5], E[5], 0.3), stoneDk: mix(ST[2], E[2], 0.4) };

// --- grass -------------------------------------------------------------------
function tuft(p, x, y, r, big = false) {      // 3-5 blades from a dark contact base, light tips
  const n = big ? 5 : 3, h0 = big ? 4 : 3;
  for (let i = 0; i < n; i++) {
    const dx = i - (n >> 1), h = h0 - Math.abs(dx) + (hash2(x + i, y, 5) < 0.5 ? 0 : 1);
    const lean = dx < 0 ? -1 : dx > 0 ? 1 : (r < 0.5 ? -1 : 1);
    for (let k = 0; k < h; k++) {
      const px = x + dx + (k >= h - 1 && h > 2 ? lean : 0), py = y - k;
      p.set(px, py, k === 0 ? GRS.sh : k === h - 1 ? (dx <= 0 ? GRS.tip : GRS.li) : GRS.hi);
    }
  }
  p.set(x - 1, y + 1, GRS.lo); p.set(x, y + 1, GRS.sh); p.set(x + 1, y + 1, GRS.lo);
}
function bladeMark(p, x, y, r) {             // tiny blade: dark stroke with a lit tip
  p.set(x, y, GRS.lo); p.set(x + (r < 0.5 ? -1 : 1), y - 1, r < 0.3 ? GRS.li : GRS.hi);
}
function clover(p, x, y) {
  p.set(x, y - 1, GRS.li); p.set(x - 1, y, GRS.li); p.set(x + 1, y, GRS.hi); p.set(x, y, GRS.sh); p.set(x, y + 1, GRS.lo); p.set(x - 1, y - 1, GRS.tip);
}
const FLOWER_COLS = [['#fff4e4', '#d8c8c0'], [P.yellow[4], P.yellow[2]], [P.blossom[4], P.blossom[2]], ['#a8c4f4', '#5a72b8']];
function tinyFlower(p, x, y, c) {
  p.set(x, y + 1, GRS.sh); p.set(x - 1, y, c[0]); p.set(x + 1, y, c[1]); p.set(x, y - 1, c[0]); p.set(x, y, '#f6d870');
}
export function grassBase(p, seed = 11) {
  // near-flat base: a very soft 2-cell light/shade drift + rare hash flecks (no tile-sized motif)
  p.paint((x, y) => {
    const n = field(x, y, seed, 8, 1) + jit(x, y, seed + 3, 0.16);
    return n < 0.3 ? mix(GRS.base, GRS.lo, 0.55) : n > 0.74 ? mix(GRS.base, GRS.hi, 0.5) : GRS.base;
  });
}
function shadeCluster(p, x, y, r) {          // small irregular clump of shade between blades
  const pts = r < 0.5 ? [[0, 0], [1, 0], [0, 1], [-1, 1]] : [[0, 0], [1, 0], [2, 1], [1, 1], [0, 1]];
  for (const [dx, dy] of pts) p.set(x + dx, y + dy, GRS.lo);
  p.set(x, y - 1, GRS.hi);
}
// kind: 0 plain, 1 lush tufts, 2 clover, 3 tiny flowers, 4 pebble
export function grass(p, v, kind = 0, seed = 11) {
  grassBase(p, seed);
  for (const [x, y, r] of scatter(3, 17 + v * 5 + seed, 5, 2)) shadeCluster(p, x, y, r);
  for (const [x, y, r] of scatter(12, 31 + v * 7 + seed, 3, 1)) bladeMark(p, x, y, r);
  const nT = [2, 4, 1, 1, 2][kind] ?? 2;
  scatter(nT, 57 + v * 13 + seed, 6, 2).forEach(([x, y, r], i) => tuft(p, x, y + 1, r, kind === 1 && i === 0));
  if (kind === 2) scatter(3, 91 + v, 3, 3).forEach(([x, y]) => clover(p, x, y));
  if (kind === 3) {
    const [cx, cy] = scatter(1, 113 + v, 0, 4)[0]; const c = FLOWER_COLS[v % FLOWER_COLS.length];
    tinyFlower(p, cx, cy, c); tinyFlower(p, cx + 3, cy + 2, c); if (v % 2) tinyFlower(p, cx - 2, cy + 3, FLOWER_COLS[(v + 1) % 4]);
  }
  if (kind === 4) {
    const [x, y] = scatter(1, 151 + v, 0, 4)[0];
    p.set(x, y, COB.hi); p.set(x + 1, y, COB.base); p.set(x, y - 1, COB.li); p.set(x, y + 1, COB.dk); p.set(x + 1, y + 1, COB.dk); p.set(x - 1, y + 1, GRS.sh); p.set(x + 2, y + 1, GRS.sh);
  }
}
const GRASS_KINDS = [[4, 0], [4, 0], [3, 1], [3, 0], [3, 1], [2, 2], [0.6, 3], [0.6, 3], [0.5, 4]];

// --- earth family ------------------------------------------------------------
function pebble(p, x, y, r, pal) {
  p.set(x, y, pal.hi); p.set(x + 1, y, pal.base);
  if (r > 0.6) { p.set(x, y - 1, pal.li); p.set(x + 1, y - 1, pal.hi); p.set(x + 2, y, pal.dk); p.set(x + 2, y + 1, pal.sh); }
  p.set(x, y + 1, pal.sh); p.set(x + 1, y + 1, pal.sh);
}
const PEB = { li: COB.li, hi: COB.hi, base: COB.base, dk: COB.dk, sh: DIRT.sh };
function dirt(p, v) {
  p.paint((x, y) => {
    const n = field(x, y, 21, 4, 2) + jit(x, y, 22, 0.12) + (field(x, y, 26, 8, 1) - 0.5) * 0.2;
    return tone(n, [0.3, 0.45, 0.68], [DIRT.lo, mix(DIRT.lo, DIRT.base, 0.5), DIRT.base, DIRT.hi]);
  });
  // grain specks clustered by a second noise (never a regular grid)
  p.paint((x, y) => {
    const g = field(x, y, 24, 3, 1), h = hash2(x, y, 25);
    return g > 0.62 && h < 0.2 ? DIRT.sh : g < 0.34 && h < 0.14 ? DIRT.li : null;
  });
  for (const [x, y, r] of scatter([1, 2, 1, 3, 2, 1][v] ?? 1, 41 + v * 5, 5, 2)) pebble(p, x, y, r, PEB);
  if (v === 2 || v === 5) {                    // dry crack
    let [x, y] = scatter(1, 43 + v, 0, 3)[0]; y = Math.min(y, 8);
    for (let k = 0; k < 6; k++) { p.set(x, y, DIRT.sh); if (k % 2) x += hash2(k, v, 44) < 0.5 ? 1 : -1; y++; }
  }
  if (v === 4) { const [x, y] = scatter(1, 45, 0, 4)[0]; p.set(x, y, '#7a5a30'); p.set(x + 1, y + 1, '#7a5a30'); p.set(x + 2, y + 1, '#6a4a28'); p.set(x + 1, y + 2, DIRT.sh); }   // twig
}
function path(p, v) {
  p.paint((x, y) => {
    const n = field(x, y, 41, 4, 2) + jit(x, y, 42, 0.1) + (field(x, y, 46, 8, 1) - 0.5) * 0.2;
    return tone(n, [0.3, 0.46, 0.7], [PATH.lo, mix(PATH.lo, PATH.base, 0.5), PATH.base, PATH.hi]);
  });
  p.paint((x, y) => { const h = hash2(x, y, 45); return h < 0.045 ? PATH.li : h > 0.97 ? PATH.sh : null; });
  for (const [x, y, r] of scatter([1, 2, 0, 1, 2][v] ?? 1, 61 + v * 9, 5, 2)) {
    if (r < 0.45) { p.set(x, y, PATH.sh); p.set(x + 1, y, PATH.lo); p.set(x, y - 1, PATH.li); }
    else pebble(p, x, y, r, PEB);
  }
  if (v === 3) { const [x, y] = scatter(1, 67, 0, 4)[0]; p.set(x, y, PATH.sh); p.set(x + 1, y, PATH.sh); p.set(x + 2, y + 1, PATH.sh); p.set(x, y - 1, PATH.hi); }   // cart rut nick
}
function sand(p, v) {
  p.paint((x, y) => {
    const n = field(x, y, 71, 4, 2) + jit(x, y, 72, 0.1) + (field(x, y, 76, 8, 1) - 0.5) * 0.2;
    return tone(n, [0.32, 0.68], [SAND.lo, SAND.base, SAND.hi]);
  });
  p.paint((x, y) => { const h = hash2(x, y, 73); return h < 0.05 ? SAND.li : h > 0.965 ? SAND.sh : null; });
  if (v === 1 || v === 3) for (const [x, y] of scatter(2, 75 + v * 3, 6, 3)) { p.set(x, y, SAND.lo); p.set(x + 1, y, SAND.lo); p.set(x + 2, y - 1, SAND.lo); p.set(x, y - 1, SAND.hi); }   // ripple dash
  if (v === 2) { const [x, y] = scatter(1, 79, 0, 4)[0]; p.set(x, y, '#fbeee4'); p.set(x + 1, y, '#e8b8b0'); p.set(x, y + 1, SAND.sh); p.set(x + 1, y + 1, SAND.lo); }   // shell
  if (v === 3) for (const [x, y, r] of scatter(1, 81, 5, 3)) pebble(p, x, y, r, PEB);
}
function soil(p, v) {
  // tilled furrows: 4 ridges per tile; ridge tops catch light, furrow bottoms are deep shadow.
  p.paint((x, y) => {
    const w = Math.round((field(x, y, 83, 5, 1) - 0.5) * 1.6);
    const r = ((y + w) % 4 + 4) % 4, n = hash2(x, y, 84 + v);
    if (r === 0) return n < 0.25 ? SOIL.li : SOIL.hi;
    if (r === 1) return n < 0.18 ? SOIL.hi : SOIL.base;
    if (r === 2) return n < 0.3 ? SOIL.base : SOIL.sh;
    return n < 0.2 ? SOIL.sh : SOIL.dk;
  });
  for (const [x, y, r] of scatter([3, 4, 2][v] ?? 3, 85 + v * 11, 4, 1)) {   // clods
    p.set(x, y, SOIL.li); p.set(x + 1, y, SOIL.hi); p.set(x, y + 1, SOIL.sh); p.set(x + 1, y + 1, SOIL.dk);
    if (r > 0.6) p.set(x - 1, y + 1, SOIL.sh);
  }
  if (v === 2) { const [x, y] = scatter(1, 87, 0, 4)[0]; p.set(x, y, PEB.hi); p.set(x + 1, y, PEB.base); p.set(x, y + 1, PEB.dk); p.set(x + 1, y + 1, SOIL.dk); }
}
/** Seamless-in-x (optionally y) Voronoi cells. pts: [[x, y, weight]]. Returns {own, edge}. */
export function cells(pts, h = T, wrapY = true) {
  const own = new Int8Array(T * h), edge = new Float32Array(T * h);
  for (let y = 0; y < h; y++) for (let x = 0; x < T; x++) {
    let d1 = 1e9, d2 = 1e9, o = 0;
    pts.forEach(([px, py, w = 1], id) => {
      let dx = Math.abs(x + 0.5 - px), dy = Math.abs(y + 0.5 - py); dx = Math.min(dx, T - dx); if (wrapY) dy = Math.min(dy, h - dy);
      const d = Math.hypot(dx, dy * 1.15) / w;
      if (d < d1) { d2 = d1; d1 = d; o = id; } else if (d < d2) d2 = d;
    });
    own[y * T + x] = o; edge[y * T + x] = d2 - d1;
  }
  return { own, edge };
}
/** Domed stones from Voronoi cells: lit top-left rim, shaded lower-right, dark joints. */
export function stonePaint(p, pts, pals, joint, { h = T, y0 = 0, wrapY = true, gap = 0.55, seed = 915 } = {}) {
  const { own, edge } = cells(pts, h, wrapY);
  const J = (x, y) => y < 0 || y >= h ? !wrapY : edge[y * T + (x & 15)] < gap;
  for (let y = 0; y < h; y++) for (let x = 0; x < T; x++) {
    if (J(x, y)) { p.set(x, y0 + y, joint(x, y)); continue; }
    const o = own[y * T + x], pal = pals[Math.floor(hash2(o, pts.length, seed) * pals.length)];
    let dx = x + 0.5 - pts[o][0], dy = y + 0.5 - pts[o][1]; if (dx > 8) dx -= 16; if (dx < -8) dx += 16;
    const br = J(x + 1, y) || J(x, y + 1), tl = J(x - 1, y) || J(x, y - 1), dome = -(dx + dy * 1.2) / 6;
    p.set(x, y0 + y, br && !tl ? pal[0] : tl && !br ? pal[3] : dome > 0.32 ? pal[2] : dome < -0.42 ? pal[0] : pal[1]);
  }
  return J;
}
const COB_PALS = [
  [COB.dk, COB.base, COB.hi, COB.li],
  [mix(COB.dk, E[2], 0.3), mix(COB.base, E[4], 0.35), mix(COB.hi, E[5], 0.35), mix(COB.li, E[6], 0.3)],
  [mix(COB.dk, '#4a5468', 0.2), mix(COB.base, '#8a92a0', 0.25), mix(COB.hi, '#b4bac4', 0.25), COB.li],
];
// Cobbles: 3x3 jittered feature points; the outer ring is shared by all variants (seamless),
// the centre stone moves per variant so the layout does not repeat every tile.
function cobble(p, v) {
  const pts = [];
  for (let j = 0; j < 3; j++) for (let i = 0; i < 3; i++) {
    const s = i === 1 && j === 1 ? v * 17 + 5 : 3, c = 16 / 3;
    pts.push([(i + 0.25 + 0.5 * hash2(i, j, 901 + s)) * c, (j + 0.25 + 0.5 * hash2(j, i, 907 + s)) * c, 0.9 + 0.25 * hash2(i, j, 911 + s)]);
  }
  const J = stonePaint(p, pts, COB_PALS, (x, y) => hash2(x, y, 913) < 0.3 ? COB.mortar2 : COB.mortar);
  if (v === 1 || v === 3) for (let y = 2; y < 14; y++) for (let x = 2; x < 14; x++) if (J(x, y) && field(x, y, 919 + v, 3, 1) > 0.52) p.set(x, y, hash2(x, y, 921) < 0.5 ? GRS.sh : GRS.lo);
  if (v === 2) { const [x, y] = scatter(1, 923, 0, 4)[0]; if (!J(x, y)) { p.set(x, y, COB.mortar); p.set(x + 1, y + 1, COB.mortar); p.set(x + 1, y, COB.dk); } }
  if (v === 3) { const [x, y] = scatter(1, 925, 0, 4)[0]; p.set(x, y, GRS.sh); p.set(x, y - 1, GRS.base); p.set(x - 1, y - 2, GRS.li); p.set(x + 1, y - 2, GRS.hi); }
}

// --- water -------------------------------------------------------------------
// Static seamless base (identical in every frame) + ripples animated only inside the tile.
// Because tile borders never change, the terrain uses liquid.phase: every tile runs its own
// frame offset, so the pond shimmers out of sync instead of pulsing as one 16px lattice.
const RIPPLES = [[3, 4, 0], [8, 10, 3], [10, 3, 5], [2, 11, 6]];   // [x, y, start frame]
function water(p, f) {
  p.paint((x, y) => {
    const n = field(x, y, 61, 8, 2) + jit(x, y, 62, 0.08);
    return n < 0.34 ? WATER.dk2 : n > 0.7 ? WATER.hi2 : WATER.base;
  });
  for (const [x, y, s] of RIPPLES) {
    const a = (f - s + 8) % 8;                  // ripple life: 0 small, 1-2 full, 3 drifting, 4+ gone
    if (a === 0) { p.set(x + 1, y, WATER.hi); p.set(x + 2, y, WATER.hi); }
    else if (a === 1 || a === 2) {
      p.set(x, y + 1, WATER.hi); p.set(x + 1, y, WATER.li); p.set(x + 2, y, WATER.li); p.set(x + 3, y + 1, WATER.hi);
      if (a === 2) { p.set(x + 1, y + 1, WATER.dk2); p.set(x + 2, y + 1, WATER.dk2); if (x === 8) p.set(x + 2, y - 1, WATER.white); }
    } else if (a === 3) { p.set(x + 2, y, WATER.hi); p.set(x + 3, y, WATER.hi); p.set(x + 4, y + 1, WATER.hi); }
  }
}

// --- cliff (grass-topped earth face) ---------------------------------------------
// plateau tops are a touch sunnier than the lowland so elevation reads at a glance
const PLATEAU = { [GRS.lo]: mix(GRS.lo, GRS.base, 0.6), [mix(GRS.base, GRS.lo, 0.55)]: mix(GRS.base, GRS.hi, 0.15), [GRS.base]: mix(GRS.base, GRS.li, 0.3), [mix(GRS.base, GRS.hi, 0.5)]: mix(GRS.hi, GRS.li, 0.45), [GRS.hi]: mix(GRS.hi, GRS.tip, 0.3) };
function cliffTop(p, { v }) { grass(p, v + 3, v ? 1 : 0, 13); p.recolor(PLATEAU); }
const ROCK_PALS = [
  ['#3a2620', ROCK.base, ROCK.hi, ROCK.li],
  ['#33282a', ROCK.stone, ROCK.stoneHi, mix(ROCK.stoneHi, '#f0e0c8', 0.35)],
  ['#3a2620', mix(ROCK.base, ROCK.stone, 0.5), mix(ROCK.hi, ROCK.stoneHi, 0.5), ROCK.li],
];
/** packed earth between boulders: warm, slightly darker toward the foot */
export const ROCK_JOINT = (x, y) => { const n = hash2(x, y, 135); return n < 0.12 ? ROCK.dk : n > 0.85 ? ROCK.base : y > 5 ? ROCK.dk : ROCK.sh; };
/** Earth-and-boulder face rows y0..y0+h-1, seamless in x; outer points shared, inner per variant. */
export function rockFace(p, v, y0, h, seed = 137) {
  const pts = [];
  for (let i = 0; i < 3; i++) for (let j = 0; j < 2; j++) {
    const s = i === 1 ? seed + v * 13 : seed;
    pts.push([(i + 0.2 + 0.6 * hash2(i, j, s)) * (16 / 3) + (j ? 2.6 : 0), (j + 0.25 + 0.5 * hash2(j, i, s + 1)) * (h / 2), 0.8 + 0.45 * hash2(i, j, s + 2)]);
  }
  return stonePaint(p, pts, ROCK_PALS, ROCK_JOINT, { h, y0, wrapY: false, gap: 0.95, seed: seed + 3 });
}
function cliffFace(p, { v }) {
  // rows 0-2 cap + 3 rim (engine) | 4-6 grass lip dripping over | 6-13 boulders in packed earth | 14 AO | 15 base
  rockFace(p, v, 5, 9);
  for (let y = 5; y < 14; y++) for (let x = 0; x < T; x++) {        // light falls off toward the foot
    if (y >= 11 && hash2(x, y, 136) < (y - 10) * 0.22) p.set(x, y, y > 12 ? ROCK.ink : ROCK.dk);
  }
  for (let x = 0; x < T; x++) {
    const h = 1 + Math.floor(hash2(x, 0, x > 1 && x < 14 ? 139 + v : 139) * 2.6);
    for (let k = 0; k < h; k++) p.set(x, 4 + k, k === h - 1 ? GRS.ink : k === 0 ? GRS.sh : GRS.dk);
  }
  if (v === 2) for (const [x] of scatter(2, 141, 5, 3)) { let xx = x; for (let y = 6; y < 12; y++) { p.set(xx, y, '#3a2420'); if (y % 3 === 0) xx += hash2(y, x, 142) < 0.5 ? 1 : 0; } }   // roots
  if (v === 3) { const x = 9; p.set(x, 11, GRS.sh); p.set(x - 1, 10, GRS.base); p.set(x - 2, 9, GRS.hi); p.set(x + 1, 10, GRS.base); p.set(x + 2, 9, GRS.li); p.set(x, 10, GRS.lo); p.set(x, 9, GRS.li); }   // fern
  for (let x = 0; x < T; x++) p.set(x, 14, mix(ROCK.dk, ROCK.ink, 0.6));
}

// --- old mine cave -----------------------------------------------------------------
function caveFloor(p, v) {
  // packed mine-floor earth: calm base, clustered gravel, coal dust and the odd splinter
  p.paint((x, y) => {
    const n = field(x, y, 151, 4, 2) + jit(x, y, 152, 0.1) + (field(x, y, 156, 8, 1) - 0.5) * 0.3;
    return tone(n, [0.32, 0.5, 0.72], [FLOOR.sh, mix(FLOOR.sh, FLOOR.base, 0.5), FLOOR.base, mix(FLOOR.base, FLOOR.hi, 0.6)]);
  });
  p.paint((x, y) => { const h = hash2(x, y, 153); return h < 0.018 ? FLOOR.li : h > 0.975 ? FLOOR.dk : null; });
  const peb = { li: FLOOR.li, hi: mix(FLOOR.hi, FLOOR.li, 0.5), base: FLOOR.hi, dk: FLOOR.sh, sh: FLOOR.dk };
  for (const [x, y, r] of scatter([1, 1, 2, 1, 2][v] ?? 1, 155 + v * 7, 5, 2)) {        // gravel clusters
    pebble(p, x, y, r, peb); if (r > 0.4) pebble(p, x + 2, y + 1, 0.2, peb); if (r > 0.7) p.set(x - 1, y + 1, FLOOR.hi);
  }
  if (v === 1 || v === 4) for (const [x, y] of scatter(3, 157 + v, 2, 4)) { p.set(x, y, FLOOR.coal); p.set(x + 1, y, FLOOR.dk); }   // coal dust
  if (v === 2) { let [x, y] = scatter(1, 158, 0, 4)[0]; for (let k = 0; k < 5; k++) { p.set(x, y, FLOOR.dk); x++; if (k % 2) y++; } }   // hairline crack
  if (v === 3) { p.set(6, 9, '#7a5a3a'); p.set(7, 9, '#8a6a44'); p.set(8, 9, '#9a7a50'); p.set(9, 10, '#5a4030'); p.set(6, 10, FLOOR.dk); p.set(7, 10, FLOOR.dk); p.set(8, 10, FLOOR.dk); }   // splinter
}
function caveTop(p, { v }) {
  p.paint((x, y) => tone(field(x, y, 161, 8, 1) + jit(x, y, 162, 0.12), [0.3, 0.72], [CAVE.top, CAVE.top2, CAVE.topHi]));
  for (const [x, y] of scatter(1, 163 + v, 5, 3)) { p.set(x, y, CAVE.ink); p.set(x + 1, y + 1, CAVE.ink); p.set(x + 2, y + 1, CAVE.ink); p.set(x, y - 1, CAVE.topHi); }
}
const CAVE_PALS = [
  [CAVE.sh, CAVE.base, CAVE.hi, CAVE.li],
  [CAVE.dk, mix(CAVE.sh, CAVE.base, 0.6), mix(CAVE.base, CAVE.hi, 0.6), CAVE.warm],
  ['#2e2628', '#463c3c', '#5c5250', '#786c66'],
];
function caveFace(p, { v }) {
  // rows 0-1 cap + 2 rim (engine) | 3..13 fractured boulders | 14 AO | 15 base
  const pts = [];
  for (let i = 0; i < 3; i++) for (let j = 0; j < 2; j++) {
    const s = i === 1 ? 171 + v * 13 : 171;
    pts.push([(i + 0.2 + 0.6 * hash2(i, j, s)) * (16 / 3) + (j ? 2.6 : 0), (j + 0.25 + 0.5 * hash2(j, i, s + 1)) * 5.5, 0.8 + 0.45 * hash2(i, j, s + 2)]);
  }
  stonePaint(p, pts, CAVE_PALS, (x, y) => hash2(x, y, 174) < 0.25 ? CAVE.dk : CAVE.ink, { h: 11, y0: 3, wrapY: false, gap: 0.6, seed: 175 });
  for (let x = 0; x < T; x++) { if (hash2(x, 3, 176) < 0.5) p.set(x, 12, CAVE.ink); p.set(x, 13, hash2(x, 4, 177) < 0.6 ? CAVE.ink : CAVE.dk); p.set(x, 14, CAVE.ink); }
  if (v === 5) { for (let y = 3; y < 14; y++) { p.set(6, y, '#5a3a24'); p.set(7, y, '#8a6238'); p.set(8, y, '#6a4a2c'); p.set(9, y, '#3e2618'); } p.set(7, 5, '#c4a070'); p.set(7, 11, '#c4a070'); }   // timber prop
  if (v === 3) { p.set(10, 8, '#c08a4c'); p.set(11, 8, '#f0c080'); p.set(10, 9, '#8a5a30'); p.set(11, 9, '#a06a38'); p.set(5, 10, '#c08a4c'); }   // copper glints
  if (v === 4) { for (let x = 2; x < 14; x++) if (hash2(x, 9, 178) < 0.7) p.set(x, 9 + (x % 3 === 0 ? 1 : 0), '#1e1a20'); p.set(6, 9, '#6a6476'); }   // coal seam
}

// --- homestead interior ---------------------------------------------------------
// Long boards: 4 rows per tile, at most one butt joint per row (staggered, never on the border).
const JOINT = [[5, -1, 11, -1], [-1, 9, -1, 3], [12, -1, -1, 6], [-1, 4, 10, -1], [8, -1, 2, -1]];
function planks(p, v) {
  p.paint((x, y) => {
    const r = y >> 2, ry = y & 3, base = PLANK.rows[r];
    if (ry === 3) return PLANK.gap;
    const g = fbm(x * 0.3, y * 2.5, { seed: 191 + r, scale: 4, octaves: 2, period: T }) + jit(x, y, 193, 0.08);
    if (ry === 0) return mix(base, PLANK.hi, 0.35);
    return g > 0.68 ? PLANK.grain : g < 0.22 ? mix(base, PLANK.hi, 0.25) : base;
  });
  JOINT[v % JOINT.length].forEach((jx, r) => {
    if (jx < 0) return;
    for (let y = r * 4; y < r * 4 + 3; y++) { p.set(jx, y, PLANK.gap); p.set(jx + 1, y, mix(PLANK.rows[r], PLANK.hi, 0.45)); }
    if (v % 2) { p.set(jx - 2, r * 4 + 1, PLANK.nail); p.set(jx + 3, r * 4 + 1, PLANK.nail); }
  });
  if (v === 2) { p.set(9, 5, PLANK.grain); p.set(10, 5, PLANK.dk); p.set(9, 6, PLANK.dk); p.set(10, 6, PLANK.grain); }   // knot
  if (v === 4) for (let x = 4; x < 9; x++) p.set(x, 9, mix(PLANK.rows[2], PLANK.hi, 0.55));   // worn scuff
}
function houseTop(p, { v }) {
  p.paint((x, y) => {
    const g = fbm(x * 0.4, y * 2, { seed: 201 + v, scale: 4, octaves: 2, period: T });
    return y % 8 === 7 ? '#1e120e' : g > 0.6 ? '#3a2219' : g < 0.3 ? '#28160f' : '#311c14';
  });
}
function houseFace(p, { v }) {
  // rows 0-1 cap, 2 trim (rim), 3 shadow under trim, 4..8 plaster with sprig motif,
  // 9 chair rail, 10..13 wainscot panels, 14 skirting, 15 base
  p.paint((x, y) => {
    if (y <= 8) {
      const n = field(x, y, 211, 5, 2);
      return y === 3 ? '#c4a47e' : n < 0.32 ? '#dcc39a' : n > 0.7 ? '#f0dcb4' : '#e6cfa6';
    }
    if (y === 9) return '#b07444';
    if (y === 10) return '#6a3c24';
    if (y >= 14) return '#3d2217';
    return x % 8 === 0 ? '#4a2a1a' : x % 8 === 1 ? '#9a6238' : y === 11 ? '#8a5432' : '#7a4a2c';
  });
  for (const [x, y] of [[3 + (v % 2) * 2, 6], [11 - (v % 2) * 2, 8]]) { p.set(x, y, '#b8a070'); p.set(x, y - 1, '#9cae74'); p.set(x + 1, y - 1, '#c48c86'); }
  if (v === 2) { p.set(12, 5, '#a08a60'); p.set(12, 6, '#8a7450'); }   // nail with tiny shadow
}

// --- definitions -----------------------------------------------------------------
// grass is listed first so dev samplers use it as their base ground.
const shadow = '#160c1c4a', shadow2 = '#160c1c22';
export const TERRAINS = [
  defineTerrain({ id: 'greenhaven.grass', priority: 30, step: 'grass', tillable: true, dust: GRS.li,
    variants: GRASS_KINDS.map(([w, kind]) => ({ w, paint: (p, { v }) => grass(p, v, kind) })),
    edge: { depth: 5, jitter: 1.9, rim: GRS.ink, rim2: GRS.li, shadow, shadow2 } }),
  defineTerrain({ id: 'greenhaven.water', priority: 0, step: 'water', solid: true,
    liquid: { frames: 8, fps: 4, phase: true, shore: { color: WATER.white, width: 2 } },
    variants: [{ paint: (p, { frame }) => water(p, frame) }] }),
  defineTerrain({ id: 'greenhaven.sand', priority: 5, step: 'sand', dust: SAND.li,
    variants: variants([5, 3, 1, 2], sand),
    // sand only ever overlays water: rim = wet sand, the drop "shadow" = a line of surf foam
    edge: { depth: 4, jitter: 2, rim: SAND.wet, rim2: mix(SAND.wet, SAND.lo, 0.5), shadow: '#d8f0e6b0', shadow2: '#d8f0e640' } }),
  defineTerrain({ id: 'greenhaven.dirt', priority: 10, step: 'dirt', tillable: true, dust: DIRT.li,
    variants: variants([4, 3, 2, 2, 1, 1], dirt),
    edge: { depth: 4, jitter: 1.5, rim: DIRT.sh, rim2: DIRT.hi, shadow: shadow2 } }),
  defineTerrain({ id: 'greenhaven.path', priority: 20, step: 'dirt', dust: PATH.li,
    variants: variants([4, 3, 3, 1, 2], path),
    edge: { depth: 4, jitter: 1.6, rim: PATH.sh, rim2: PATH.hi, shadow: shadow2 } }),
  defineTerrain({ id: 'greenhaven.cobble', priority: 25, step: 'stone', dust: COB.hi,
    variants: variants([4, 3, 1, 2], cobble),
    edge: { depth: 4, jitter: 1.2, rim: COB.mortar, rim2: COB.hi, shadow } }),
  defineTerrain({ id: 'greenhaven.soil', priority: 35, step: 'dirt', tillable: true, dust: SOIL.hi,
    variants: variants([4, 3, 1], soil),
    edge: { depth: 2, jitter: 0.6, rim: SOIL.ink, rim2: SOIL.dk, shadow: null } }),
  defineTerrain({ id: 'greenhaven.cliff', priority: 40, step: 'stone',
    wall: { faceVariants: 4, rim: GRS.li, rimDark: '#1c2a22', base: ROCK.ink, sideLight: ROCK.hi, sideDark: ROCK.ink, capH: 3, top: cliffTop, face: cliffFace } }),
  defineTerrain({ id: 'greenhaven.floor', priority: 10, step: 'stone', dust: FLOOR.li,
    variants: variants([4, 2, 2, 1, 2], caveFloor),
    edge: { depth: 3, jitter: 1.2, rim: FLOOR.sh } }),
  defineTerrain({ id: 'greenhaven.wall', priority: 45, step: 'stone',
    wall: { faceVariants: 6, rim: CAVE.warm, rimDark: CAVE.ink, base: CAVE.ink, sideLight: CAVE.hi, sideDark: CAVE.ink, capH: 2, top: caveTop, face: caveFace } }),
  defineTerrain({ id: 'greenhaven.planks', priority: 50, step: 'wood',
    variants: variants([4, 4, 1, 3, 1], planks),
    edge: { depth: 0, jitter: 0 } }),
  defineTerrain({ id: 'greenhaven.housewall', priority: 55, step: 'wood',
    wall: { faceVariants: 3, rim: '#c4894f', rimDark: '#1a0e0a', base: '#24140f', sideLight: '#a0663a', sideDark: '#24140f', capH: 2, top: houseTop, face: houseFace } }),
];
registerBaker('zone:greenhaven', A => bakeTerrains(A, TERRAINS));
