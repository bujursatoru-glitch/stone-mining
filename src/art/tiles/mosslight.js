// Mosslight Woods terrain set: misty ancient forest. Deep blue-green forest grass, plush
// luminous cushion moss, dark leaf-strewn humus, an old trodden path with sunken mossy stones,
// a teal forest stream, grey-green mossy cliffs with hanging roots, and the root-veined cave
// of the hidden shaft (mine floors use floor/wall + moss/dirt/water).
//
// Technique (see tiles/greenhaven.js): every painter is seamless on 16x16 (fbm period 16,
// details kept inside the margin), variants of a terrain share their fine base so any variant
// can sit beside any other; variants differ by clustered details. Moss uses an embossed
// periodic noise (lit where the surface rises toward the top-left light) for a cushion texture
// without any tile-sized motif.
import { defineTerrain } from '../../world/terrain.js';
import { registerBaker } from '../../render/atlas.js';
import { bakeTerrains } from '../../render/terrain-bake.js';
import { hash2 } from '../../core/rng.js';
import { mix } from '../color.js';
import { T, field, jit, tone, scatter, variants, boulderRows } from '../zones/mv-kit.js';

// --- palettes (dark -> light; shadows lean blue/violet, lights lean warm yellow) ----------
export const MG = { ink: '#0f201f', dk: '#16302b', sh: '#1d3f32', lo: '#264d38', base: '#2e5a3d', hi: '#3b6c44', li: '#4f8250', tip: '#73a05e', sun: '#aac676' };
export const MS = { ink: '#10251f', dk: '#183c2c', sh: '#204c32', lo: '#2b5e38', base: '#36703d', hi: '#468644', li: '#5e9c4b', tip: '#88b85a', sun: '#c2d878', glow: '#a8f0c8', glowDk: '#5cc0a0', cap: '#9a5a34', capHi: '#d48a4c' };
export const HUM = { ink: '#1e1416', dk: '#2a1d1c', sh: '#362620', lo: '#433026', base: '#4e392b', hi: '#5c4532', li: '#71583f', leafA: '#7a522c', leafB: '#957036', leafC: '#5a4024', leafD: '#6e6430' };
export const PTH = { dk: '#43372e', sh: '#524436', lo: '#5f503e', base: '#6a5a45', hi: '#77664e', li: '#8e7c5f', st0: '#3e443e', st1: '#5a625a', st2: '#737c70', st3: '#939a88' };
const WT = { deep: '#0c2530', dk: '#11313a', base: '#163d44', hi2: '#1c4a4c', hi: '#2a6460', li: '#45877a', glint: '#86c4a6', white: '#cdebd2', leaf: '#a0742e', leafDk: '#6a4a22' };
export const RK = { ink: '#121a1c', dk: '#1c2627', sh: '#29352f', base: '#3a473f', hi: '#4f5e4f', li: '#6c7a5f', warm: '#8a9168', root: '#3a2a22', rootHi: '#5a4230', rootDk: '#24181a' };
const FL = { dk: '#1f211d', sh: '#2a2c25', lo: '#33352c', base: '#3c3e32', hi: '#4a4b3c', li: '#615f4a', moss: '#2f4c30', mossHi: '#44663a' };
const CV = { ink: '#0b100f', top: '#121a17', top2: '#16201b', topHi: '#1c2820', dk: '#19211d', sh: '#243029', base: '#323f35', hi: '#455442', li: '#5d6c54', root: '#3a2a22', rootHi: '#5a4230', glow: '#8ef0c0' };

// --- forest grass -----------------------------------------------------------------------
function grassBase(p, G, seed) {
  p.paint((x, y) => {
    const n = field(x, y, seed, 8, 1) + jit(x, y, seed + 3, 0.18) + (field(x, y, seed + 5, 3, 1) - 0.5) * 0.22;
    return n < 0.3 ? G.lo : n > 0.74 ? mix(G.base, G.hi, 0.5) : G.base;
  });
}
function blade(p, x, y, r, G) { p.set(x, y, G.lo); p.set(x + (r < 0.5 ? -1 : 1), y - 1, r < 0.35 ? G.li : G.hi); }
function tuft(p, x, y, r, G, big = false) {
  const n = big ? 5 : 3, h0 = big ? 4 : 3;
  for (let i = 0; i < n; i++) {
    const dx = i - (n >> 1), h = h0 - Math.abs(dx) + (hash2(x + i, y, 5) < 0.5 ? 0 : 1);
    const lean = dx < 0 ? -1 : dx > 0 ? 1 : (r < 0.5 ? -1 : 1);
    for (let k = 0; k < h; k++) p.set(x + dx + (k >= h - 1 && h > 2 ? lean : 0), y - k, k === 0 ? G.sh : k === h - 1 ? (dx <= 0 ? G.tip : G.li) : G.hi);
  }
  p.set(x - 1, y + 1, G.lo); p.set(x, y + 1, G.sh); p.set(x + 1, y + 1, G.lo);
}
function shadeClump(p, x, y, r, G) {
  const pts = r < 0.5 ? [[0, 0], [1, 0], [0, 1], [-1, 1]] : [[0, 0], [1, 0], [2, 1], [1, 1], [0, 1]];
  for (const [dx, dy] of pts) p.set(x + dx, y + dy, G.sh);
  p.set(x, y - 1, G.hi);
}
/** wood sorrel: three heart leaflets */
function sorrel(p, x, y, G) {
  p.set(x, y - 1, G.li); p.set(x - 1, y, G.hi); p.set(x + 1, y, G.hi); p.set(x, y, G.sh); p.set(x - 1, y - 1, G.tip); p.set(x + 1, y + 1, G.lo); p.set(x, y + 1, G.lo);
}
const STAR = ['#f2f4e4', '#cfd8d0', '#f6e08a'];
function starFlower(p, x, y) { p.set(x, y - 1, STAR[0]); p.set(x - 1, y, STAR[0]); p.set(x + 1, y, STAR[1]); p.set(x, y + 1, STAR[1]); p.set(x, y, STAR[2]); }
const LEAF_SH = [[[0, 0, 0], [1, 0, 1], [1, 1, 2]], [[0, 0, 1], [0, 1, 0], [1, 1, 2]], [[0, 0, 0], [1, 0, 0], [2, 1, 2]]];
function fallenLeaf(p, x, y, k, cols) {
  for (const [dx, dy, i] of LEAF_SH[k % 3]) p.set(x + dx, y + dy, cols[i]);
  p.set(x + 1, y + 2, '#10181a44');
}
const LEAF_COLS = [[HUM.leafB, HUM.leafA, HUM.leafC], ['#a08a3c', HUM.leafD, '#4e4420'], ['#8e5232', '#70402a', '#4a2a20']];
// kind: 0 plain, 1 lush tufts, 2 sorrel, 3 star flowers, 4 fallen leaves, 5 twig
function grass(p, v, kind, G = MG, seed = 211) {
  grassBase(p, G, seed);
  for (const [x, y, r] of scatter(3, 17 + v * 5 + seed, 5, 2)) shadeClump(p, x, y, r, G);
  for (const [x, y, r] of scatter(13, 31 + v * 7 + seed, 3, 1)) blade(p, x, y, r, G);
  const nT = [2, 4, 1, 1, 2, 2][kind] ?? 2;
  scatter(nT, 57 + v * 13 + seed, 6, 2).forEach(([x, y, r], i) => tuft(p, x, y + 1, r, G, kind === 1 && i === 0));
  if (kind === 2) scatter(3, 91 + v, 3, 3).forEach(([x, y]) => sorrel(p, x, y, G));
  if (kind === 3) { const [cx, cy] = scatter(1, 113 + v, 0, 4)[0]; starFlower(p, cx, cy); starFlower(p, cx + 3, cy + 2); if (v % 2) starFlower(p, cx - 2, cy + 3); }
  if (kind === 4) scatter(2, 131 + v, 5, 3).forEach(([x, y], i) => fallenLeaf(p, x, y, i + v, LEAF_COLS[(i + v) % 3]));
  if (kind === 5) { const [x, y] = scatter(1, 151 + v, 0, 4)[0]; for (let k = 0; k < 5; k++) p.set(x + k, y + (k > 2 ? 1 : 0), k % 2 ? '#4a3424' : '#6a4a30'); p.set(x + 2, y - 1, '#6a4a30'); p.set(x + 1, y + 1, G.sh); p.set(x + 2, y + 1, G.sh); }
}
const GRASS_KINDS = [[4, 0], [4, 0], [3, 1], [3, 0], [2, 1], [2, 2], [1.2, 4], [0.7, 3], [0.6, 5], [0.8, 4]];

// --- cushion moss ---------------------------------------------------------------------
// Densely packed little domes (wrapped across the tile border, so the texture has no margin
// seams), each lit on its top-left and closed by a dark crescent; dark crevices between them.
function mossBase(p, M) {
  p.paint((x, y) => {
    const n = field(x, y, 317, 8, 1) + jit(x, y, 318, 0.1), c = field(x, y, 319, 3, 1);
    return c < 0.3 ? M.dk : c < 0.42 ? M.sh : n < 0.4 ? M.lo : n > 0.7 ? mix(M.base, M.hi, 0.35) : M.base;
  });
}
function cushions(p, M, seed, n = 11) {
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
      const col = d > 0.62 && dx + dy > 0.35 ? M.sh : L > 0.62 ? M.li : L > 0.15 ? M.hi : L > -0.35 ? M.base : M.lo;
      p.wset(xx, yy, col);
    }
  }
}
function starMoss(p, x, y, M) { p.set(x, y, M.tip); p.set(x - 1, y, M.li); p.set(x + 1, y, M.hi); p.set(x, y - 1, M.li); p.set(x, y + 1, M.sh); }
function sporophyte(p, x, y, M) { p.set(x, y, M.cap); p.set(x, y - 1, M.capHi); p.set(x, y + 1, M.lo); p.set(x, y + 2, M.sh); }
function glowSpeck(p, x, y, M) { p.set(x, y, M.glow); p.set(x + 1, y, M.glowDk); p.set(x, y + 1, M.glowDk); }
// kind: 0 plain, 1 star moss, 2 spore stalks, 3 luminous specks, 4 leaf
function moss(p, v, kind, M = MS) {
  mossBase(p, M);
  cushions(p, M, 331 + v * 17);
  for (const [x, y] of scatter([1, 3, 1, 1, 1][kind] ?? 1, 401 + v * 9, 4, 2)) starMoss(p, x, y, M);
  if (kind === 2) for (const [x, y] of scatter(3, 421 + v * 3, 3, 3)) sporophyte(p, x, y, M);
  if (kind === 3) for (const [x, y] of scatter(2, 431 + v * 5, 5, 2)) glowSpeck(p, x, y, M);
  if (kind === 4) { const [x, y] = scatter(1, 441 + v, 0, 4)[0]; fallenLeaf(p, x, y, v, LEAF_COLS[v % 3]); }
}
const MOSS_KINDS = [[4, 0], [3, 0], [3, 1], [2, 1], [1.2, 2], [1, 3], [0.6, 4], [0.6, 3]];

// --- humus dirt ---------------------------------------------------------------------
function pebble(p, x, y, r, c) {
  p.set(x, y, c[2]); p.set(x + 1, y, c[1]);
  if (r > 0.6) { p.set(x, y - 1, c[3]); p.set(x + 1, y - 1, c[2]); p.set(x + 2, y, c[0]); }
  p.set(x, y + 1, c[0]); p.set(x + 1, y + 1, c[0]);
}
const PEB = [PTH.st0, PTH.st1, PTH.st2, PTH.st3];
function humus(p, v) {
  p.paint((x, y) => {
    const n = field(x, y, 501, 4, 2) + jit(x, y, 502, 0.12) + (field(x, y, 503, 8, 1) - 0.5) * 0.2;
    return tone(n, [0.3, 0.46, 0.68], [HUM.lo, mix(HUM.lo, HUM.base, 0.5), HUM.base, HUM.hi]);
  });
  p.paint((x, y) => { const g = field(x, y, 504, 3, 1), h = hash2(x + v * 17, y, 505); return g > 0.62 && h < 0.2 ? HUM.sh : g < 0.3 && h < 0.06 ? HUM.li : null; });
  for (const [x, y, r] of scatter([0, 0, 1, 1, 0, 0][v] ?? 0, 511 + v * 5, 5, 2)) pebble(p, x, y, r, PEB);
  const nl = [1, 2, 1, 0, 3, 1][v] ?? 1;
  scatter(nl, 521 + v * 7, 4, 2).forEach(([x, y], i) => fallenLeaf(p, x, y, i + v, LEAF_COLS[(i * 2 + v) % 3]));
  if (v === 2 || v === 5) {                                       // surface root
    let [x, y] = scatter(1, 531 + v, 0, 3)[0]; y = Math.min(y, 10);
    for (let k = 0; k < 7; k++) { p.set(x, y, RK.root); p.set(x, y - 1, RK.rootHi); p.set(x, y + 1, HUM.dk); x++; if (k % 3 === 2) y += hash2(k, v, 532) < 0.5 ? 1 : -1; }
  }
  if (v === 3) { const [x, y] = scatter(1, 541, 0, 4)[0]; p.set(x, y, '#e8dcc8'); p.set(x + 1, y, '#c8b8a0'); p.set(x, y + 1, HUM.dk); p.set(x + 1, y - 1, '#a89880'); }   // tiny pale fungus
}

// --- old forest path ----------------------------------------------------------------
function sunkenStone(p, cx, cy, rx, ry, seed) {
  for (let y = Math.floor(cy - ry - 1); y <= cy + ry + 1; y++) for (let x = Math.floor(cx - rx - 1); x <= cx + rx + 1; x++) {
    const dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry, d = dx * dx + dy * dy;
    if (d > 1.32) continue;
    if (d > 1) { if (dy > -0.3) p.set(x, y, PTH.dk); else if (hash2(x, y, seed) < 0.5) p.set(x, y, MS.lo); continue; }   // moss halo / sunk shadow
    const L = -dx * 0.5 - dy * 0.8 + (hash2(x, y, seed + 1) - 0.5) * 0.35;
    p.set(x, y, d > 0.7 && dy > 0.25 ? PTH.st0 : L > 0.5 ? PTH.st3 : L > 0 ? PTH.st2 : PTH.st1);
  }
  p.set(Math.round(cx - rx * 0.3), Math.round(cy - ry * 0.5), MS.hi);
}
function path(p, v) {
  p.paint((x, y) => {
    const n = field(x, y, 601, 4, 2) + jit(x, y, 602, 0.1) + (field(x, y, 603, 8, 1) - 0.5) * 0.2;
    return tone(n, [0.3, 0.46, 0.7], [PTH.lo, mix(PTH.lo, PTH.base, 0.5), PTH.base, PTH.hi]);
  });
  p.paint((x, y) => { const h = hash2(x + v * 17, y, 605); return h < 0.04 ? PTH.li : h > 0.968 ? PTH.sh : null; });
  if (v === 1) sunkenStone(p, 7.5, 7.5, 3.6, 2.6, 611);
  if (v === 2) { sunkenStone(p, 5, 5.5, 2.6, 2, 613); sunkenStone(p, 10.5, 10.5, 2.8, 2, 615); }
  for (const [x, y, r] of scatter([1, 0, 0, 2, 1, 1][v] ?? 1, 621 + v * 9, 5, 2)) {
    if (r < 0.45) { p.set(x, y, PTH.sh); p.set(x + 1, y, PTH.lo); p.set(x, y - 1, PTH.li); } else pebble(p, x, y, r, PEB);
  }
  if (v === 4) { const [x, y] = scatter(1, 631, 0, 4)[0]; fallenLeaf(p, x, y, 1, LEAF_COLS[0]); fallenLeaf(p, x + 4, y + 3, 2, LEAF_COLS[1]); }
  if (v === 5) { const [x, y] = scatter(1, 633, 0, 4)[0]; for (let k = 0; k < 4; k++) { p.set(x + k, y, PTH.sh); p.set(x + k, y - 1, PTH.li); } }   // foot-worn rut
}

// --- forest stream (static base + in-tile ripples; per-tile phase) ------------------------------
const RIPPLES = [[2, 4, 0], [8, 10, 3], [10, 3, 5], [3, 12, 6]];
function water(p, f) {
  // low-contrast, horizontally stretched swell (y sampled at double rate, still period 16) so the
  // tile repeat reads as gentle wave bands, never as a grid of blobs or diamonds
  p.paint((x, y) => {
    const n = field(x, y * 2, 701, 8, 2) * 0.7 + field(x, y, 705, 8, 1) * 0.3 + jit(x, y, 702, 0.05);
    return n < 0.3 ? WT.dk : n > 0.69 ? WT.hi2 : WT.base;
  });
  for (const [x, y, s] of RIPPLES) {
    const a = (f - s + 8) % 8;
    if (a === 0) { p.set(x + 1, y, WT.hi); p.set(x + 2, y, WT.hi); }
    else if (a === 1 || a === 2) {
      p.set(x, y + 1, WT.hi); p.set(x + 1, y, WT.li); p.set(x + 2, y, WT.li); p.set(x + 3, y + 1, WT.hi);
      if (a === 2) { p.set(x + 1, y + 1, WT.dk); p.set(x + 2, y + 1, WT.dk); if (x === 8) p.set(x + 2, y - 1, WT.glint); }
    } else if (a === 3) { p.set(x + 2, y, WT.hi); p.set(x + 3, y, WT.hi); p.set(x + 4, y + 1, WT.hi2); }
  }
}

// --- mossy cliff -----------------------------------------------------------------------------
// plateau tops: the forest floor seen from above (a touch lighter so elevation reads)
const PLATEAU = { [MG.lo]: mix(MG.lo, MG.base, 0.55), [MG.base]: mix(MG.base, MG.hi, 0.35), [mix(MG.base, MG.hi, 0.5)]: mix(MG.hi, MG.li, 0.4), [MG.hi]: mix(MG.hi, MG.li, 0.5), [MG.sh]: mix(MG.sh, MG.lo, 0.5) };
function cliffTop(p, { v }) { grass(p, v + 3, v ? 1 : 0, MG, 223); p.recolor(PLATEAU); }
const CLIFF_PALS = [
  ['#343a44', '#525a62', '#6c747a', '#8e969a'],
  ['#30363e', '#4c545c', '#666e74', '#848c8e'],
  ['#383a3a', '#565a52', '#72766a', '#949684'],
];
const CLIFF_JOINT = (x, y) => (hash2(x, y, 735) < 0.18 ? RK.dk : RK.ink);
function hangingRoot(p, x, y0, len, seed) {
  let xx = x;
  for (let k = 0; k < len; k++) {
    p.set(xx, y0 + k, k === len - 1 ? RK.rootDk : RK.root); if (k < len - 2 && hash2(xx, k, seed) < 0.4) p.set(xx - 1, y0 + k, RK.rootHi);
    if (k % 3 === 2) xx += hash2(k, seed, 736) < 0.5 ? 1 : -1;
  }
}
function cliffFace(p, { v }) {
  // 0-2 cap + 3 rim (engine) | 4-6 moss lip dripping over | 5-13 mossy stone blocks | 14 AO | 15 base (engine)
  const y0 = 5, J = boulderRows(p, v, y0, 9, CLIFF_PALS, CLIFF_JOINT, { seed: 741, gap: 0.9, cols: 2, rows: 1 });
  // moss cushions on the top edge of every block (where the row above is a joint)
  for (let y = y0 + 1; y < 13; y++) for (let x = 0; x < T; x++) {
    const ly = y - y0;
    if (J(x, ly) || !J(x, ly - 1)) continue;
    if (field(x, y, 747 + v, 4, 1) > 0.5) { p.set(x, y, hash2(x, y, 748) < 0.3 ? MS.li : MS.hi); if (!J(x, ly + 1) && hash2(x, y, 749) < 0.55) p.set(x, y + 1, MS.sh); }
  }
  // the lower part of the face falls into shade
  for (let y = 11; y < 14; y++) for (let x = 0; x < T; x++) if (hash2(x, y, 742) < (y - 10.5) * 0.25) p.set(x, y, y > 12 ? RK.ink : RK.dk);
  // moss lip: thick at the top, drips of different lengths
  for (let x = 0; x < T; x++) {
    const inner = x > 1 && x < 14, h = 1 + Math.floor(hash2(x, 0, inner ? 743 + v : 743) * (inner ? 3.6 : 2.6));
    for (let k = 0; k < h; k++) p.set(x, 4 + k, k === 0 ? MS.hi : k === h - 1 ? MS.ink : k === 1 ? MS.base : MS.sh);
  }
  if (v === 1 || v === 3) for (const [x] of scatter(2, 751 + v, 5, 3)) hangingRoot(p, x, 5, 6 + Math.floor(hash2(x, v, 752) * 4), 753 + v);
  if (v === 2) {                                                      // fern sprouting from a joint
    const x = 9, y = 11; p.set(x, y + 1, MS.sh);
    for (const [dx, dy, c] of [[-1, 0, MS.base], [-2, -1, MS.li], [-3, -1, MS.tip], [1, 0, MS.base], [2, -1, MS.hi], [3, -1, MS.li], [0, -1, MS.hi], [0, -2, MS.tip], [-1, -2, MS.li], [1, -2, MS.hi]]) p.set(x + dx, y + dy, c);
  }
  if (v === 4) { for (const [x, y] of [[4, 10], [11, 8]]) { p.set(x, y, MS.glow); p.set(x + 1, y, MS.glowDk); } }   // luminous moss spots
  if (v === 5) { hangingRoot(p, 5, 5, 9, 761); hangingRoot(p, 6, 6, 6, 762); }
  for (let x = 0; x < T; x++) p.set(x, 14, mix(RK.dk, RK.ink, 0.6));
}

// --- hidden shaft cave -----------------------------------------------------------------------
function caveFloor(p, v) {
  p.paint((x, y) => {
    const n = field(x, y, 801, 4, 2) + jit(x, y, 802, 0.1) + (field(x, y, 803, 8, 1) - 0.5) * 0.3;
    return tone(n, [0.32, 0.5, 0.72], [FL.sh, mix(FL.sh, FL.base, 0.5), FL.base, mix(FL.base, FL.hi, 0.6)]);
  });
  p.paint((x, y) => { const h = hash2(x + v * 17, y, 804); return h < 0.02 ? FL.li : h > 0.975 ? FL.dk : null; });
  const peb = [FL.dk, FL.hi, mix(FL.hi, FL.li, 0.5), FL.li];
  for (const [x, y, r] of scatter([1, 1, 2, 1, 2, 1][v] ?? 1, 811 + v * 7, 5, 2)) { pebble(p, x, y, r, peb); if (r > 0.5) pebble(p, x + 2, y + 1, 0.2, peb); }
  if (v === 1 || v === 4) for (const [x, y] of scatter(2, 821 + v, 3, 3)) {           // damp moss film
    for (const [dx, dy] of [[0, 0], [1, 0], [-1, 1], [0, 1], [1, 1], [2, 1]]) p.set(x + dx, y + dy, hash2(x + dx, y + dy, 822) < 0.3 ? FL.mossHi : FL.moss);
  }
  if (v === 2) { let [x, y] = scatter(1, 831, 0, 4)[0]; for (let k = 0; k < 6; k++) { p.set(x, y, CV.root); p.set(x, y - 1, CV.rootHi); x++; if (k % 3 === 1) y++; } }   // root breaking through
  if (v === 3) { const [x, y] = scatter(1, 841, 0, 4)[0]; p.set(x, y, CV.glow); p.set(x + 1, y + 1, '#5cc0a0'); p.set(x - 1, y + 1, '#5cc0a0'); }   // glow spores
  if (v === 5) { const [x, y] = scatter(1, 851, 0, 4)[0]; for (const [dx, dy] of [[0, 0], [1, 0], [2, 0], [0, 1], [1, 1], [2, 1], [1, -1]]) p.set(x + dx, y + dy, FL.dk); p.set(x + 1, y, '#26302e'); }   // seep puddle
}
function caveTop(p, { v }) {
  p.paint((x, y) => tone(field(x, y, 861, 8, 1) + jit(x, y, 862, 0.12), [0.3, 0.72], [CV.top, CV.top2, CV.topHi]));
  for (const [x, y] of scatter(2, 863 + v, 5, 3)) { p.set(x, y, CV.ink); p.set(x + 1, y + 1, CV.ink); p.set(x - 1, y, CV.topHi); }
  if (v) { const [x, y] = scatter(1, 865, 0, 4)[0]; for (let k = 0; k < 5; k++) p.set(x + k, y + (k >> 1), '#2a201c'); }   // root over the rock
}
const CAVE_PALS = [
  [CV.sh, CV.base, CV.hi, CV.li],
  [CV.dk, mix(CV.sh, CV.base, 0.6), mix(CV.base, CV.hi, 0.6), '#6e7458'],
  ['#202826', '#36403c', '#4a5650', '#647068'],
];
function caveFace(p, { v }) {
  // rows 0-1 cap + 2 rim (engine) | 3..13 fractured rock | 14 AO | 15 base
  boulderRows(p, v, 3, 11, CAVE_PALS, (x, y) => hash2(x, y, 874) < 0.25 ? CV.dk : CV.ink, { seed: 871, gap: 0.6 });
  for (let x = 0; x < T; x++) { if (hash2(x, 3, 876) < 0.5) p.set(x, 12, CV.ink); p.set(x, 13, hash2(x, 4, 877) < 0.6 ? CV.ink : CV.dk); p.set(x, 14, CV.ink); }
  for (let x = 0; x < T; x++) if (hash2(x, 5, 878) < 0.55) { p.set(x, 3, MS.sh); if (hash2(x, 6, 879) < 0.35) p.set(x, 4, MS.ink); }   // moss along the rim
  if (v === 1 || v === 4) for (const [x] of scatter(2, 881 + v, 5, 3)) hangingRoot(p, x, 3, 7 + Math.floor(hash2(x, v, 882) * 4), 883 + v);
  if (v === 2) for (const [x, y] of [[4, 8], [5, 9], [11, 6], [10, 10]]) { p.set(x, y, CV.glow); p.set(x + 1, y, '#4aa888'); }   // luminous lichen
  if (v === 3) { for (let y = 3; y < 14; y++) { p.set(6, y, '#4a3a2a'); p.set(7, y, '#7a5e3e'); p.set(8, y, '#5a442e'); p.set(9, y, '#2e2018'); } p.set(7, 5, '#a8865a'); p.set(7, 11, '#a8865a'); }   // old timber prop
  if (v === 5) { for (let x = 2; x < 14; x++) if (hash2(x, 9, 885) < 0.7) p.set(x, 9 + (x % 3 === 0 ? 1 : 0), '#1a2220'); p.set(6, 9, '#c08a4c'); p.set(7, 9, '#f0c080'); }   // copper seam
}

// --- definitions --------------------------------------------------------------------------
// grass first so the dev sampler uses it as the base ground.
const shadow = '#0a12184a', shadow2 = '#0a121822';
export const TERRAINS = [
  defineTerrain({ id: 'mosslight.grass', priority: 30, step: 'grass', dust: MG.li,
    variants: GRASS_KINDS.map(([w, kind]) => ({ w, paint: (p, { v }) => grass(p, v, kind) })),
    edge: { depth: 5, jitter: 1.9, rim: MG.ink, rim2: MG.li, shadow, shadow2 } }),
  defineTerrain({ id: 'mosslight.moss', priority: 32, step: 'grass', dust: MS.li,
    variants: MOSS_KINDS.map(([w, kind]) => ({ w, paint: (p, { v }) => moss(p, v, kind) })),
    edge: { depth: 4, jitter: 2.2, rim: MS.ink, rim2: MS.tip, shadow, shadow2 } }),
  defineTerrain({ id: 'mosslight.dirt', priority: 10, step: 'dirt', dust: HUM.li,
    variants: variants([4, 3, 2, 2, 2, 1], humus),
    edge: { depth: 4, jitter: 1.6, rim: HUM.sh, rim2: HUM.hi, shadow: shadow2 } }),
  defineTerrain({ id: 'mosslight.path', priority: 20, step: 'dirt', dust: PTH.li,
    variants: variants([5, 1.4, 1, 3, 1.2, 1], path),
    edge: { depth: 4, jitter: 1.6, rim: PTH.sh, rim2: PTH.hi, shadow: shadow2 } }),
  defineTerrain({ id: 'mosslight.water', priority: 0, step: 'water', solid: true,
    liquid: { frames: 8, fps: 4, phase: true, shore: { color: '#9ccfb0', width: 2 } },
    variants: [{ paint: (p, { frame }) => water(p, frame) }] }),
  defineTerrain({ id: 'mosslight.cliff', priority: 40, step: 'stone',
    wall: { faceVariants: 6, rim: MS.tip, rimDark: '#12241e', base: RK.ink, sideLight: RK.hi, sideDark: RK.ink, capH: 3, top: cliffTop, face: cliffFace, shadow: '#08101488' } }),
  defineTerrain({ id: 'mosslight.floor', priority: 10, step: 'stone', dust: FL.li,
    variants: variants([4, 2, 2, 1, 2, 1], caveFloor),
    edge: { depth: 3, jitter: 1.2, rim: FL.sh } }),
  defineTerrain({ id: 'mosslight.wall', priority: 45, step: 'stone',
    wall: { faceVariants: 6, rim: CV.li, rimDark: CV.ink, base: CV.ink, sideLight: CV.hi, sideDark: CV.ink, capH: 2, top: caveTop, face: caveFace } }),
];
registerBaker('zone:mosslight', A => bakeTerrains(A, TERRAINS));
