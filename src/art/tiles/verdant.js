// Verdant Hollow terrain set: a dark cavern garden lit by its own life. Deep teal glow-moss
// with luminous tips, violet-brown loam strewn with spores, a still mirror pool that shimmers
// cyan, pale ancient flagstones with moss in the joints, crystal-studded rock, slate-violet
// cavern terraces draped in glow vines, and the root-veined mine floors/walls below.
// The zone is dark: lighting multiplies these values down, so materials keep clear value steps
// and the emissive accents (mint, cyan, violet) are the brightest pixels in every tile.
//
// Technique: same as tiles/mosslight.js (seamless fbm period 16, shared fine base per terrain,
// clustered details per variant). The flagstone path uses periodic Voronoi slabs whose outer
// ring is shared by all variants (seamless) while the inner slab moves per variant.
import { defineTerrain } from '../../world/terrain.js';
import { registerBaker } from '../../render/atlas.js';
import { bakeTerrains } from '../../render/terrain-bake.js';
import { hash2 } from '../../core/rng.js';
import { mix } from '../color.js';
import { T, field, jit, tone, scatter, variants, stonePaint, boulderRows } from '../zones/mv-kit.js';

// --- palettes (dark -> light) -------------------------------------------------------------
export const VM = { ink: '#091c20', dk: '#0f2e33', sh: '#153c3e', lo: '#1b4a46', base: '#21584e', hi: '#2a6a59', li: '#378266', tip: '#4ea176', sun: '#70bf88', glow: '#86f6dc', glowDk: '#3cb4a2', cap: '#9a5ad2', capHi: '#dca2ff' };
export const LM = { ink: '#18101a', dk: '#241828', sh: '#302232', lo: '#3c2c3c', base: '#483644', hi: '#56424e', li: '#6a545c', root: '#2a1c24', rootHi: '#48343a' };
const WV = { deep: '#061620', dk: '#0a2532', base: '#0e3040', hi2: '#133e4c', hi: '#1e5e6a', li: '#30908e', glint: '#86f6e6', white: '#d4fff6' };
export const PV = { mortar: '#0e161c', mortar2: '#152227', moss: VM.lo, mossHi: VM.hi };
const PV_PALS = [
  ['#27323a', '#3c4952', '#52606a', '#6e7e84'],
  ['#252e38', '#38444e', '#4c5a64', '#68767e'],
  ['#2a3036', '#40484e', '#565e64', '#727a7c'],
];
export const CF = { dk: '#112127', sh: '#182e36', base: '#1e3841', hi: '#27444e', li: '#365664' };
export const CRY = ['#0b3328', '#126647', '#1d9c68', '#46d696', '#a6ffd2', '#effff6'];
export const VR = { ink: '#07080e', dk: '#0f1320', sh: '#181e2e', base: '#232b3d', hi: '#303a4f', li: '#465266', warm: '#5a5a6e', vine: '#16503e', vineHi: '#24745a' };
const VF = { dk: '#131b21', sh: '#1b252c', lo: '#202b32', base: '#263238', hi: '#303d44', li: '#425058', moss: '#1a4440', mossHi: '#245a4e' };
const VC = { ink: '#05090c', top: '#0d161b', top2: '#111d23', topHi: '#18272d', dk: '#111b22', sh: '#1b2831', base: '#26363f', hi: '#33464f', li: '#4a5f69' };

// --- shared accents ---------------------------------------------------------------------
function glowSpeck(p, x, y, big = false) {
  p.set(x, y, VM.glow); if (big) { p.set(x + 1, y, VM.glowDk); p.set(x, y + 1, VM.glowDk); p.set(x - 1, y, VM.glowDk); p.set(x, y - 1, VM.glowDk); }
}
function sporeStalk(p, x, y) { p.set(x, y, VM.capHi); p.set(x, y + 1, VM.cap); p.set(x, y + 2, VM.sh); }
function sprout(p, x, y) { p.set(x, y, VM.hi); p.set(x - 1, y - 1, VM.li); p.set(x + 1, y - 1, VM.tip); p.set(x, y - 1, VM.glow); p.set(x, y + 1, VM.sh); }

// --- glow moss ---------------------------------------------------------------------------
function mossBase(p) {
  p.paint((x, y) => {
    const n = field(x, y, 1317, 8, 1) + jit(x, y, 1318, 0.1), c = field(x, y, 1319, 3, 1);
    return c < 0.3 ? VM.dk : c < 0.42 ? VM.sh : n < 0.4 ? VM.lo : n > 0.7 ? mix(VM.base, VM.hi, 0.35) : VM.base;
  });
}
function cushions(p, seed, n = 11) {
  const pts = [];
  for (let i = 0; i < 80 && pts.length < n; i++) {
    const x = hash2(i, seed, 321) * 16, y = hash2(seed, i, 322) * 16, r = 1.7 + hash2(i, seed, 323) * 1.5;
    if (pts.every(q => { let dx = Math.abs(q.x - x), dy = Math.abs(q.y - y); dx = Math.min(dx, 16 - dx); dy = Math.min(dy, 16 - dy); return Math.hypot(dx, dy) > (q.r + r) * 0.62; })) pts.push({ x, y, r });
  }
  pts.sort((a, b) => a.y - b.y);
  for (const c of pts) {
    for (let yy = Math.floor(c.y - c.r - 1); yy <= Math.ceil(c.y + c.r + 1); yy++) for (let xx = Math.floor(c.x - c.r - 1); xx <= Math.ceil(c.x + c.r + 1); xx++) {
      const dx = (xx + 0.5 - c.x) / c.r, dy = (yy + 0.5 - c.y) / (c.r * 0.85), d = dx * dx + dy * dy;
      if (d > 1) continue;
      const L = -dx * 0.6 - dy * 0.75 + (hash2(xx & 15, yy & 15, seed) - 0.5) * 0.3;
      p.wset(xx, yy, d > 0.62 && dx + dy > 0.35 ? VM.sh : L > 0.62 ? VM.li : L > 0.15 ? VM.hi : L > -0.35 ? VM.base : VM.lo);
    }
  }
}
// kind: 0 plain, 1 luminous tips, 2 violet spore stalks, 3 glow sprouts, 4 dense glow
function moss(p, v, kind) {
  mossBase(p);
  cushions(p, 1331 + v * 17);
  const ng = [1, 3, 1, 1, 5][kind] ?? 1;
  for (const [x, y, r] of scatter(ng, 1401 + v * 9, 4, 2)) glowSpeck(p, x, y, kind === 4 && r > 0.6);
  if (kind === 2) for (const [x, y] of scatter(3, 1421 + v * 3, 3, 3)) sporeStalk(p, x, y);
  if (kind === 3) for (const [x, y] of scatter(2, 1431 + v * 5, 5, 3)) sprout(p, x, y);
}
const MOSS_KINDS = [[4, 0], [3, 0], [3, 1], [2, 1], [1.3, 2], [1.2, 3], [0.7, 4]];

// --- loam -----------------------------------------------------------------------------
function pebble(p, x, y, r, c) {
  p.set(x, y, c[2]); p.set(x + 1, y, c[1]);
  if (r > 0.6) { p.set(x, y - 1, c[3]); p.set(x + 1, y - 1, c[2]); p.set(x + 2, y, c[0]); }
  p.set(x, y + 1, c[0]); p.set(x + 1, y + 1, c[0]);
}
const PEB = PV_PALS[0];
function loam(p, v) {
  p.paint((x, y) => {
    const n = field(x, y, 1501, 4, 2) + jit(x, y, 1502, 0.12) + (field(x, y, 1503, 8, 1) - 0.5) * 0.2;
    return tone(n, [0.3, 0.46, 0.68], [LM.lo, mix(LM.lo, LM.base, 0.5), LM.base, LM.hi]);
  });
  p.paint((x, y) => { const g = field(x, y, 1504, 3, 1), h = hash2(x + v * 17, y, 1505); return g > 0.62 && h < 0.2 ? LM.sh : g < 0.3 && h < 0.07 ? LM.li : null; });
  for (const [x, y, r] of scatter([1, 0, 1, 0, 2, 0][v] ?? 0, 1511 + v * 5, 5, 2)) pebble(p, x, y, r, PEB);
  if (v === 1 || v === 4) for (const [x, y] of scatter(3, 1521 + v, 3, 2)) p.set(x, y, hash2(x, y, 1522) < 0.5 ? VM.glow : VM.glowDk);   // fallen spores
  if (v === 2 || v === 5) {                                       // root threading through the soil
    let [x, y] = scatter(1, 1531 + v, 0, 3)[0]; y = Math.min(y, 10);
    for (let k = 0; k < 7; k++) { p.set(x, y, LM.rootHi); p.set(x, y + 1, LM.root); x++; if (k % 3 === 2) y += hash2(k, v, 1532) < 0.5 ? 1 : -1; }
  }
  if (v === 3) { const [x, y] = scatter(1, 1541, 0, 4)[0]; sprout(p, x, y); }
  if (v === 5) { const [x, y] = scatter(1, 1543, 0, 4)[0]; p.set(x, y, VM.capHi); p.set(x + 1, y, VM.cap); p.set(x, y + 1, LM.dk); p.set(x + 1, y + 1, LM.dk); }   // violet pod husk
}

// --- ancient flagstone path ----------------------------------------------------------------
// 2x2 jittered slabs + the slabs straddling the tile border (shared by all variants), centre
// slab moves per variant. Joints carry glow moss.
function flagstones(p, v) {
  const pts = [];
  for (let j = 0; j < 2; j++) for (let i = 0; i < 2; i++) {
    const s = i === 1 && j === 1 ? v * 17 + 5 : 3;
    pts.push([(i + 0.3 + 0.4 * hash2(i, j, 1601 + s)) * 8, (j + 0.3 + 0.4 * hash2(j, i, 1607 + s)) * 8, 0.95 + 0.2 * hash2(i, j, 1611 + s)]);
  }
  const J = stonePaint(p, pts, PV_PALS, (x, y) => hash2(x, y, 1613) < 0.3 ? PV.mortar2 : PV.mortar, { gap: 0.7, seed: 1615 });
  // worn surface speckle + moss and glow in the joints
  p.paint((x, y, c) => !J(x, y) && hash2(x, y, 1617 + v) < 0.05 ? PV_PALS[0][2] : null);
  for (let y = 1; y < 15; y++) for (let x = 1; x < 15; x++) if (J(x, y) && field(x, y, 1619 + v, 3, 1) > 0.55) p.set(x, y, hash2(x, y, 1621) < 0.35 ? PV.mossHi : PV.moss);
  if (v === 1 || v === 3) for (const [x, y] of scatter(2, 1623 + v, 4, 2)) if (J(x, y)) glowSpeck(p, x, y);
  if (v === 2) { const [x, y] = scatter(1, 1625, 0, 4)[0]; if (!J(x, y)) { p.set(x, y, PV.mortar); p.set(x + 1, y + 1, PV.mortar); p.set(x + 1, y, PV_PALS[0][0]); } }   // chip
  if (v === 3) { const [x, y] = scatter(1, 1627, 0, 4)[0]; p.set(x, y, PV_PALS[1][3]); p.set(x + 1, y, PV_PALS[1][2]); p.set(x - 1, y + 1, PV_PALS[1][1]); }   // faint carved mark
}

// --- mirror pool (static base + in-tile glow ripples; per-tile phase) -------------------------
const RIPPLES = [[3, 4, 0], [9, 10, 3], [10, 3, 5], [2, 11, 6]];
function water(p, f) {
  // low-contrast, horizontally stretched swell (y sampled at double rate, still period 16) so the
  // tile repeat reads as gentle wave bands, never as a grid of blobs or diamonds
  p.paint((x, y) => {
    const n = field(x, y * 2, 1701, 8, 2) * 0.7 + field(x, y, 1705, 8, 1) * 0.3 + jit(x, y, 1702, 0.05);
    return n < 0.3 ? WV.dk : n > 0.69 ? WV.hi2 : WV.base;
  });
  for (const [x, y, s] of RIPPLES) {
    const a = (f - s + 8) % 8;
    if (a === 0) { p.set(x + 1, y, WV.hi); p.set(x + 2, y, WV.hi); }
    else if (a === 1 || a === 2) {
      p.set(x, y + 1, WV.hi); p.set(x + 1, y, WV.li); p.set(x + 2, y, WV.li); p.set(x + 3, y + 1, WV.hi);
      if (a === 2) { p.set(x + 1, y + 1, WV.dk); p.set(x + 2, y + 1, WV.dk); if (x === 9) p.set(x + 2, y - 1, WV.glint); }
    } else if (a === 3) { p.set(x + 2, y, WV.hi); p.set(x + 3, y, WV.hi); p.set(x + 4, y + 1, WV.hi2); }
  }
}

// --- crystal floor ---------------------------------------------------------------------
function shard(p, x, y, h, lean, C = CRY) {
  // a small upright crystal: lit left facet, dark right facet, bright tip
  for (let k = 0; k < h; k++) {
    const xx = x + Math.round(lean * k / h);
    p.set(xx, y - k, k === h - 1 ? C[4] : C[3]); p.set(xx + 1, y - k, k === h - 1 ? C[3] : C[1]);
  }
  p.set(x - 1, y, C[0]); p.set(x + 2, y, C[0]); p.set(x, y + 1, CF.dk); p.set(x + 1, y + 1, CF.dk);
  p.set(x + Math.round(lean), y - h, C[5]);
}
function vein(p, x, y, len, dir, seed) {
  // a short jagged crystal vein kept inside the tile (variant detail, so it never repeats as a grid)
  for (let k = 0; k < len; k++) {
    p.set(x, y, CRY[1]); if (k % 2 === 0) p.set(x, y - 1, CF.li);
    x += dir; if (hash2(k, seed, 1807) < 0.45) y += hash2(seed, k, 1808) < 0.5 ? -1 : 1;
    y = Math.max(2, Math.min(13, y));
  }
  p.set(x, y, CRY[3]);
}
function crystalFloor(p, v) {
  p.paint((x, y) => {
    const n = field(x, y, 1801, 4, 2) + jit(x, y, 1802, 0.1) + (field(x, y, 1803, 8, 1) - 0.5) * 0.25;
    return tone(n, [0.3, 0.48, 0.7], [CF.sh, mix(CF.sh, CF.base, 0.5), CF.base, CF.hi]);
  });
  // faint glassy sheen in the rock, broad and soft (no contour lines, which would tile as a grid)
  p.paint((x, y) => field(x, y, 1805, 8, 2) > 0.7 && hash2(x + v * 17, y, 1806) < 0.35 ? mix(CF.hi, CRY[1], 0.35) : null);
  if (v === 1 || v === 4) { const [x, y] = scatter(1, 1841 + v, 0, 3)[0]; vein(p, Math.min(x, 9), y, 6, 1, v); }
  const ns = [0, 1, 0, 2, 1, 0][v] ?? 0;
  for (const [x, y, r] of scatter(ns, 1811 + v * 7, 5, 3)) shard(p, x, y + 1, 2 + Math.floor(r * 3), r < 0.5 ? -1 : 1);
  if (v === 2) for (const [x, y] of scatter(3, 1821, 4, 2)) { p.set(x, y, CRY[3]); p.set(x + 1, y, CRY[1]); }   // crystal grit
  if (v === 0) { const [x, y] = scatter(1, 1825, 0, 3)[0]; p.set(x, y, CRY[2]); }
  if (v === 5) { const [x, y] = scatter(1, 1831, 0, 4)[0]; pebble(p, x, y, 0.8, [CF.dk, CF.base, CF.li, '#3c5a64']); }
}

// --- cavern terrace (cliff) -----------------------------------------------------------------
const TERRACE = { [VM.lo]: mix(VM.lo, VM.base, 0.4), [VM.base]: mix(VM.base, VM.hi, 0.3) };
function cliffTop(p, { v }) { moss(p, v + 3, v ? 1 : 0); p.recolor(TERRACE); }
const CLIFF_PALS = [
  [VR.sh, VR.base, VR.hi, VR.li],
  ['#161a2a', '#20283a', '#2c364a', '#3e4a5e'],
  [VR.sh, mix(VR.base, '#2a2a3a', 0.4), mix(VR.hi, '#3a3a4e', 0.4), VR.warm],
];
const CLIFF_JOINT = (x, y) => (hash2(x, y, 1935) < 0.16 ? VR.dk : VR.ink);
function glowVine(p, x, y0, len, seed) {
  let xx = x;
  for (let k = 0; k < len; k++) {
    p.set(xx, y0 + k, k % 2 ? VR.vine : VR.vineHi);
    if (k > 1 && hash2(xx, k, seed) < 0.3) p.set(xx + (k % 2 ? 1 : -1), y0 + k, VR.vineHi);
    if (k % 3 === 2) xx += hash2(k, seed, 1936) < 0.5 ? 1 : -1;
  }
  p.set(xx, y0 + len, VM.glow); p.set(xx, y0 + len - 1, VM.glowDk);           // luminous bud at the tip
}
function cliffFace(p, { v }) {
  // 0-2 cap + 3 rim (engine) | 4-6 glow-moss lip | 5-13 slate boulders | 14 AO | 15 base (engine)
  const y0 = 5, J = boulderRows(p, v, y0, 9, CLIFF_PALS, CLIFF_JOINT, { seed: 1941, gap: 0.9, cols: 2, rows: 1 });
  for (let y = 11; y < 14; y++) for (let x = 0; x < T; x++) if (hash2(x, y, 1942) < (y - 10.5) * 0.25) p.set(x, y, y > 12 ? VR.ink : VR.dk);
  for (let y = y0 + 1; y < 13; y++) for (let x = 0; x < T; x++) {        // moss on block tops
    const ly = y - y0; if (J(x, ly) || !J(x, ly - 1)) continue;
    if (field(x, y, 1947 + v, 4, 1) > 0.5) p.set(x, y, hash2(x, y, 1948) < 0.3 ? VM.li : VM.hi);
  }
  for (let x = 0; x < T; x++) {
    const inner = x > 1 && x < 14, h = 1 + Math.floor(hash2(x, 0, inner ? 1943 + v : 1943) * (inner ? 3.6 : 2.6));
    for (let k = 0; k < h; k++) p.set(x, 4 + k, k === 0 ? VM.hi : k === h - 1 ? VM.ink : k === 1 ? VM.base : VM.sh);
    if (h > 2 && hash2(x, 1, 1944 + v) < 0.12) p.set(x, 4 + h, VM.glow);      // drip of light
  }
  if (v === 1 || v === 3 || v === 5) for (const [x] of scatter(v === 5 ? 3 : 2, 1951 + v, 4, 3)) glowVine(p, x, 5, 4 + Math.floor(hash2(x, v, 1952) * 6), 1953 + v);
  if (v === 2) for (const [x, y] of [[4, 9], [5, 9], [11, 7], [12, 7], [12, 8]]) p.set(x, y, hash2(x, y, 1955) < 0.5 ? VM.glow : VM.glowDk);   // lichen glow
  if (v === 4) { shard(p, 10, 12, 4, 0); shard(p, 7, 12, 2, -1); }                 // crystals in a crack
  for (let x = 0; x < T; x++) p.set(x, 14, mix(VR.dk, VR.ink, 0.6));
}

// --- deep root mine (floor / wall) ------------------------------------------------------------
function caveFloor(p, v) {
  p.paint((x, y) => {
    const n = field(x, y, 2001, 4, 2) + jit(x, y, 2002, 0.1) + (field(x, y, 2003, 8, 1) - 0.5) * 0.3;
    return tone(n, [0.32, 0.5, 0.72], [VF.sh, mix(VF.sh, VF.base, 0.5), VF.base, mix(VF.base, VF.hi, 0.6)]);
  });
  p.paint((x, y) => { const h = hash2(x + v * 17, y, 2004); return h < 0.02 ? VF.li : h > 0.975 ? VF.dk : null; });
  const peb = [VF.dk, VF.hi, mix(VF.hi, VF.li, 0.5), VF.li];
  for (const [x, y, r] of scatter([1, 1, 2, 1, 2, 1][v] ?? 1, 2011 + v * 7, 5, 2)) pebble(p, x, y, r, peb);
  if (v === 1 || v === 4) for (const [x, y] of scatter(2, 2021 + v, 3, 3)) {
    for (const [dx, dy] of [[0, 0], [1, 0], [-1, 1], [0, 1], [1, 1], [2, 1]]) p.set(x + dx, y + dy, hash2(x + dx, y + dy, 2022) < 0.3 ? VF.mossHi : VF.moss);
    p.set(x, y, VM.glowDk);
  }
  if (v === 2) { let [x, y] = scatter(1, 2031, 0, 4)[0]; for (let k = 0; k < 6; k++) { p.set(x, y, LM.rootHi); p.set(x, y + 1, LM.root); x++; if (k % 3 === 1) y++; } }
  if (v === 3) for (const [x, y] of scatter(3, 2041, 3, 3)) glowSpeck(p, x, y);
  if (v === 5) { const [x, y] = scatter(1, 2051, 0, 4)[0]; shard(p, x, y + 1, 3, 1); }
}
function caveTop(p, { v }) {
  p.paint((x, y) => tone(field(x, y, 2061, 8, 1) + jit(x, y, 2062, 0.12), [0.3, 0.72], [VC.top, VC.top2, VC.topHi]));
  for (const [x, y] of scatter(2, 2063 + v, 5, 3)) { p.set(x, y, VC.ink); p.set(x + 1, y + 1, VC.ink); p.set(x - 1, y, VC.topHi); }
  if (v) { const [x, y] = scatter(1, 2065, 0, 4)[0]; p.set(x, y, VM.glowDk); }
}
const CAVE_PALS = [
  [VC.sh, VC.base, VC.hi, VC.li],
  [VC.dk, mix(VC.sh, VC.base, 0.6), mix(VC.base, VC.hi, 0.6), '#56626e'],
  ['#17212b', '#25333e', '#33444f', '#4a5c68'],
];
function caveFace(p, { v }) {
  boulderRows(p, v, 3, 11, CAVE_PALS, (x, y) => hash2(x, y, 2074) < 0.25 ? VC.dk : VC.ink, { seed: 2071, gap: 0.6 });
  for (let x = 0; x < T; x++) { if (hash2(x, 3, 2076) < 0.5) p.set(x, 12, VC.ink); p.set(x, 13, hash2(x, 4, 2077) < 0.6 ? VC.ink : VC.dk); p.set(x, 14, VC.ink); }
  for (let x = 0; x < T; x++) if (hash2(x, 5, 2078) < 0.5) p.set(x, 3, VM.sh);
  if (v === 1 || v === 4) for (const [x] of scatter(2, 2081 + v, 5, 3)) glowVine(p, x, 3, 5 + Math.floor(hash2(x, v, 2082) * 5), 2083 + v);
  if (v === 2) for (const [x, y] of [[4, 8], [5, 9], [11, 6], [10, 10]]) { p.set(x, y, VM.glow); p.set(x + 1, y, VM.glowDk); }
  if (v === 3) { shard(p, 6, 11, 4, 0); shard(p, 9, 11, 3, 1); }
  if (v === 5) { for (let x = 2; x < 14; x++) if (hash2(x, 9, 2085) < 0.7) p.set(x, 9 + (x % 3 === 0 ? 1 : 0), '#0a1014'); p.set(6, 9, CRY[3]); p.set(7, 9, CRY[4]); }   // jade seam
}

// --- definitions ---------------------------------------------------------------------------
// moss first so the dev sampler uses it as the base ground.
const shadow = '#02060a60', shadow2 = '#02060a2a';
export const TERRAINS = [
  defineTerrain({ id: 'verdant.moss', priority: 30, step: 'grass', dust: VM.glowDk,
    variants: MOSS_KINDS.map(([w, kind]) => ({ w, paint: (p, { v }) => moss(p, v, kind) })),
    edge: { depth: 4, jitter: 2.2, rim: VM.ink, rim2: VM.tip, shadow, shadow2 } }),
  defineTerrain({ id: 'verdant.loam', priority: 10, step: 'dirt', dust: LM.li,
    variants: variants([4, 2, 2, 2, 1.5, 1], loam),
    edge: { depth: 4, jitter: 1.6, rim: LM.sh, rim2: LM.hi, shadow: shadow2 } }),
  defineTerrain({ id: 'verdant.path', priority: 22, step: 'stone', dust: PV_PALS[0][2],
    variants: variants([4, 2, 2, 1.5], flagstones),
    edge: { depth: 3, jitter: 1.2, rim: PV.mortar, rim2: PV_PALS[0][3], shadow } }),
  defineTerrain({ id: 'verdant.crystal_floor', priority: 26, step: 'stone', dust: CRY[3],
    light: { r: 26, color: '#40ffb0', intensity: 0.28, flicker: 0.04 },
    variants: variants([4, 3, 2, 2, 1, 1.5], crystalFloor),
    edge: { depth: 4, jitter: 1.8, rim: CF.dk, rim2: CRY[1], shadow: shadow2 } }),
  defineTerrain({ id: 'verdant.water', priority: 0, step: 'water', solid: true,
    light: { r: 30, color: '#3ce0c8', intensity: 0.26, flicker: 0.05 },
    liquid: { frames: 8, fps: 4, phase: true, shore: { color: '#5ad8c4', width: 2 } },
    variants: [{ paint: (p, { frame }) => water(p, frame) }] }),
  defineTerrain({ id: 'verdant.cliff', priority: 40, step: 'stone',
    wall: { faceVariants: 6, rim: VM.tip, rimDark: VR.ink, base: VR.ink, sideLight: VR.hi, sideDark: VR.ink, capH: 3, top: cliffTop, face: cliffFace, shadow: '#02040899' } }),
  defineTerrain({ id: 'verdant.floor', priority: 10, step: 'stone', dust: VF.li,
    variants: variants([4, 2, 2, 1, 2, 1], caveFloor),
    edge: { depth: 3, jitter: 1.2, rim: VF.sh } }),
  defineTerrain({ id: 'verdant.wall', priority: 45, step: 'stone',
    wall: { faceVariants: 6, rim: VC.li, rimDark: VC.ink, base: VC.ink, sideLight: VC.hi, sideDark: VC.ink, capH: 2, top: caveTop, face: caveFace } }),
];
registerBaker('zone:verdant', A => bakeTerrains(A, TERRAINS));
