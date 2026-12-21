// Sunscar Basin props (atlas group 'zone:sunscar'): desert flora, wind-carved sandstone, the
// buried ruins of the old sun kingdom, beast bones and the archaeologists' dig camp.
// Terrain lives in ../tiles/sunscar.js. Every sprite is baked from src/data/props/sunscar.js
// (variants x frames), anchored at the feet (bottom-centre of the placement tile).
//
// Look: warm ochre/terracotta, hard top-left desert sun, long violet shadows thrown to the right,
// coloured outlines (darkest tone of each material, lit side one step lighter), sand heaped
// against every grounded object so it sits IN the dunes rather than on them.
import { registerBaker } from '../../render/atlas.js';
import { P } from '../palette.js';
import { mix } from '../color.js';
import {
  hash2, mulberry32, SWAY, TAU, opq, layer, outline, eachEllipse, halo, rowShade, cylIndex, longShadow, sandHeap,
  paintPuffs, bakeProps, chunks,
} from './sf-kit.js';
import DEFS from '../../data/props/sunscar.js';

// --- ramps (dark -> light; [0] = outline) ---------------------------------------------------------
const SST = ['#4a2220', '#6e3a2c', '#94573c', '#b87a52', '#d49e6c', '#e8bc88', '#f6d8a8'];     // sandstone
const RUIN = ['#4a2e2a', '#74503e', '#9a7258', '#bc9470', '#d6b28a', '#eacaa2', '#f8e4c0'];    // carved limestone
const CAP = ['#2e1414', '#4e2220', '#6e3428', '#8e4a32', '#ac6440', '#c88256'];                  // hard caprock
const CAC = ['#13261e', '#1d3b2a', '#2b5434', '#3e6e3e', '#578a48', '#7aa656', '#a8c670'];
const DEAD = ['#2c2024', '#463634', '#64524c', '#857064', '#a68e80', '#c4ac9c', '#e2cebe'];
const BONE = ['#4a3830', '#76624f', '#a08a72', '#c4ae94', '#ded0b6', '#f4ead4'];
const BASALT = ['#17121e', '#251e2c', '#352c3e', '#483c52', '#5e5068', '#786884'];
const GOLD = P.gold;
const CANVAS = ['#4a2c24', '#8a5c40', '#bc8e66', '#dcb88e', '#f0d8ae', '#fbeccc'];
const STRIPE = ['#5a1e1a', '#8a3226', '#b4503a', '#d06c4a'];
const WD = P.wood;
const PALM_LEAF = ['#10221a', '#1a3822', '#28522a', '#3a6c32', '#54883c', '#78a64c', '#a4c466'];
const PALM_BARK = ['#2a1a14', '#4a2e20', '#6c4630', '#8e6040', '#b07e52', '#cc9c68'];
const DATES = ['#3a1410', '#6a2418', '#9a3c20', '#c45a2a', '#e07e3c'];
const STRAW = ['#5e4320', '#87632e', '#ae8840', '#cfae5e', '#ead08a', '#f6e6b0'];
const SAGE = ['#1e2a24', '#34463a', '#4c6250', '#667c64', '#82967a', '#a4b496', '#c8d4b4'];
const TERRA = ['#3a1410', '#6a2a1a', '#9a4426', '#c0623a', '#da8656', '#eeac7c'];
const HEAP = ['#a86a42', '#c2834c', '#d49c5e', '#e2b06e', '#f0cc90'];                            // matches tiles SAND
const REED = ['#14281a', '#22402a', '#335a32', '#4a763e', '#66944a', '#8cb25e'];

// --- desert flora -------------------------------------------------------------------------------
function cactusSpines(L, seed, col = '#f4ecc8') {
  for (let y = 0; y < L.h; y++) for (let x = 0; x < L.w; x++) if (opq(L, x, y) && opq(L, x - 1, y) && hash2(x, y, seed) < 0.05) L.set(x, y, col);
}
function cactus(p, v) {
  // canvas 30x43, anchor (12, 40)
  const L = layer(p);
  if (v === 0) {                                  // tall saguaro-like column with two arms
    longShadow(p, 12, 40, 6, 20);
    L.rect(9, 9, 6, 32, CAC[3]); eachEllipse(12, 9.5, 3, 3, (x, y) => L.set(x, y, CAC[3]));
    L.rect(4, 23, 6, 4, CAC[3]); L.rect(4, 15, 4, 10, CAC[3]); eachEllipse(6, 15, 2, 2, (x, y) => L.set(x, y, CAC[3]));
    L.rect(15, 27, 5, 4, CAC[3]); L.rect(17, 20, 4, 9, CAC[3]); eachEllipse(19, 20, 2, 2, (x, y) => L.set(x, y, CAC[3]));
    rowShade(L, CAC, (u, x) => { let i = cylIndex(u, 5); if (i >= 3 && (x & 1) === 0 && u > 0.25) i--; return i; });
    cactusSpines(L, 11);
    outline(L, CAC[0], CAC[1]); p.draw(L);
    // blossom crown
    p.set(11, 5, '#e86a8a'); p.set(12, 5, '#ffb0c0'); p.set(13, 5, '#e86a8a'); p.set(12, 4, '#ffe0e6'); p.set(10, 6, '#c04a6a'); p.set(14, 6, '#c04a6a'); p.set(12, 6, '#f2cd4c');
    sandHeap(p, 12, 41, 7, 2.4, HEAP, 13);
  } else if (v === 1) {                           // barrel cactus with a crown of yellow flowers
    longShadow(p, 12, 40, 12, 10);
    eachEllipse(12, 33, 6.5, 7.5, (x, y) => L.set(x, y, CAC[3]));
    rowShade(L, CAC, (u, x, y) => { let i = cylIndex(u, 5) - (y > 37 ? 1 : 0); if ((x % 3) === 0 && u > 0.12 && u < 0.9) i--; return i; });
    for (let y = 26; y < 40; y++) for (let x = 6; x < 19; x++) if (opq(L, x, y) && (x % 3) === 1 && hash2(x, y, 21) < 0.3) L.set(x, y, '#f0e0b0');
    outline(L, CAC[0], CAC[1]); p.draw(L);
    for (const [x, y, c] of [[9, 26, '#f2cd4c'], [12, 25, '#fff09a'], [15, 26, '#f2cd4c'], [11, 26, '#d9a12a'], [13, 26, '#d9a12a']]) p.set(x, y, c);
    p.set(12, 24, '#fff8d8'); p.set(10, 25, '#e8a030'); p.set(14, 25, '#e8a030');
    sandHeap(p, 12, 41, 8, 2.2, HEAP, 17);
  } else {                                        // prickly-pear paddles with magenta fruit
    longShadow(p, 12, 40, 12, 12);
    const pads = [[12, 33, 5.5, 6.5], [6, 25, 3.6, 4.6], [17, 24, 3.6, 5], [11, 17, 3.2, 4.2], [20, 16, 2.6, 3.4]];
    for (const [cx, cy, rx, ry] of pads) {
      const Q = layer(p);
      eachEllipse(cx, cy, rx, ry, (x, y, dx, dy) => { const l = -dx * 0.6 - dy * 0.7; Q.set(x, y, CAC[l > 0.45 ? 5 : l > 0.05 ? 4 : l > -0.45 ? 3 : 2]); });
      for (let y = Math.floor(cy - ry); y <= cy + ry; y += 2) for (let x = Math.floor(cx - rx) + ((y >> 1) & 1); x <= cx + rx; x += 3) if (opq(Q, x, y)) Q.set(x, y, '#d8e0a8');
      outline(Q, CAC[0], CAC[1]); p.draw(Q);
    }
    for (const [x, y] of [[5, 20], [8, 20], [16, 19], [19, 19], [10, 12], [21, 12]]) { p.set(x, y, '#c03a64'); p.set(x + 1, y, '#e05a80'); p.set(x, y - 1, '#f08aa4'); p.set(x + 1, y - 1, '#c03a64'); p.set(x, y + 1, '#7a1a3a'); }
    sandHeap(p, 12, 41, 7, 2.2, HEAP, 19);
  }
}
/** Recursive bleached limb: thick tapering strokes lit on the left. */
function limb(L, x, y, a, len, th, depth, rnd) {
  const x2 = x + Math.cos(a) * len, y2 = y + Math.sin(a) * len;
  const steps = Math.max(2, Math.round(len));
  for (let s = 0; s <= steps; s++) {
    const t = s / steps, cx = x + (x2 - x) * t, cy = y + (y2 - y) * t, r = Math.max(0.5, th * (1 - t * 0.35)) / 2;
    for (let dy = -Math.ceil(r); dy <= Math.ceil(r); dy++) for (let dx = -Math.ceil(r); dx <= Math.ceil(r); dx++) {
      if (dx * dx + dy * dy > r * r + 0.3) continue;
      const u = (dx + r) / (2 * r + 0.01);
      L.set(Math.round(cx + dx), Math.round(cy + dy), DEAD[th < 1.6 ? (u < 0.5 ? 5 : 3) : u < 0.25 ? 6 : u < 0.55 ? 5 : u < 0.8 ? 4 : 3]);
    }
  }
  if (depth <= 0 || th < 1) return;
  const n = depth > 1 ? 2 : 1 + (rnd() < 0.5 ? 1 : 0);
  for (let i = 0; i < n; i++) {
    const na = a + (i === 0 ? -1 : 1) * (0.35 + rnd() * 0.45) + (rnd() - 0.5) * 0.2;
    limb(L, x2, y2, na, len * (0.62 + rnd() * 0.18), th * 0.62, depth - 1, rnd);
  }
}
function deadTree(p) {
  // canvas 50x57, anchor (22, 54)
  longShadow(p, 22, 54, 8, 26);
  const L = layer(p), rnd = mulberry32(77);
  limb(L, 22, 54, -Math.PI / 2 - 0.08, 18, 6, 0, rnd);
  limb(L, 21, 38, -Math.PI / 2 - 0.55, 13, 3.6, 3, rnd);
  limb(L, 22, 40, -Math.PI / 2 + 0.6, 12, 3.4, 3, rnd);
  limb(L, 21, 36, -Math.PI / 2 + 0.05, 10, 3, 2, rnd);
  // root flare + split bark
  for (const [x, y, c] of [[17, 54, 4], [18, 53, 5], [27, 54, 3], [26, 53, 3], [16, 54, 5]]) L.set(x, y, DEAD[c]);
  for (let y = 40; y < 53; y += 3) L.set(23, y, DEAD[2]);
  outline(L, DEAD[0], DEAD[1]); p.draw(L);
  // a weathered rag tied to a branch (warm accent)
  p.set(29, 31, STRIPE[2]); p.set(30, 32, STRIPE[3]); p.set(30, 33, STRIPE[2]); p.set(31, 34, STRIPE[1]);
  sandHeap(p, 22, 55, 8, 2.4, HEAP, 23);
}
function duneGrass(p, v, f) {
  // canvas 18x20, anchor (9, 18)
  const n = v ? 10 : 7, base = 18;
  for (let x = 4; x <= 13; x++) p.set(x, base, '#8a4a2a40');
  for (let i = 0; i < n; i++) {
    const r = hash2(i, v, 31), x0 = 4 + Math.round((i / (n - 1)) * 9 + (r - 0.5) * 2), h = 7 + Math.round(hash2(v, i, 32) * (v ? 9 : 6));
    const lean = (x0 - 9) * 0.45 + (r - 0.5) * 1.5;
    let x = x0, y = base;
    for (let k = 0; k < h; k++) {
      const t = k / h; x = Math.round(x0 + lean * t * t + SWAY[(f + (i & 1)) % 4] * t * t * 1.5); y = base - 1 - k;
      p.set(x, y, k < 2 ? SAGE[3] : t > 0.75 ? STRAW[i % 3 === 0 ? 5 : 4] : i % 2 ? STRAW[3] : STRAW[2]);
    }
    if (v === 1 && i % 3 === 0) { p.set(x, y - 1, STRAW[5]); p.set(x - 1, y, STRAW[4]); p.set(x + 1, y + 1, STRAW[4]); p.set(x, y - 2, '#fff4d0'); }   // feathery plume
    else if (i % 2 === 0) { p.set(x, y - 1, STRAW[4]); p.set(x + 1, y, STRAW[3]); }
  }
}
function desertShrub(p, v, f) {
  // canvas 26x18, anchor (11, 16)
  longShadow(p, 11, 16, 14, 8);
  if (v === 0) {                                  // silver sagebrush mound
    const puffs = [[6, 11, 4], [11, 8, 4.6], [16, 11, 4], [9, 12, 3.6], [14, 12, 3.4], [11, 5.5, 3]].map(([x, y, r]) => ({ x: x + (y < 9 ? SWAY[f] * 0.6 : 0), y, r }));
    const L = layer(p); paintPuffs(L, puffs, SAGE, { top: 2, bottom: 16, seed: 41, flecks: 0.14, gaps: 0.12 });
    for (let i = 0; i < 8; i++) { const x = 5 + Math.round(hash2(i, 3, 43) * 12), y = 4 + Math.round(hash2(3, i, 44) * 8); if (opq(L, x, y)) L.set(x, y, '#e4d890'); }   // tiny yellow blooms
    outline(L, SAGE[0], SAGE[1]); p.draw(L);
    for (const x of [8, 11, 14]) { p.set(x, 15, DEAD[2]); p.set(x, 16, DEAD[1]); }
  } else {                                        // dry tangle of twigs (wind-rolled brush)
    const L = layer(p), rnd = mulberry32(91);
    for (let i = 0; i < 26; i++) {
      const a = rnd() * TAU, r0 = rnd() * 3, r1 = 3 + rnd() * 4, sx = Math.round(SWAY[f] * 0.5);
      const x0 = 11 + Math.cos(a) * r0 + sx, y0 = 9 + Math.sin(a) * r0 * 0.8, x1 = 11 + Math.cos(a + 0.6) * r1 + sx, y1 = 9 + Math.sin(a + 0.6) * r1 * 0.8;
      L.line(Math.round(x0), Math.round(y0), Math.round(x1), Math.round(y1), y1 < 9 ? STRAW[3] : STRAW[1]);
    }
    for (let y = 0; y < L.h; y++) for (let x = 0; x < L.w; x++) if (opq(L, x, y) && hash2(x, y, 93) < 0.15) L.set(x, y, STRAW[4]);
    outline(L, STRAW[0], STRAW[0]); p.draw(L);
  }
}
function palm(p, v, f) {
  // canvas 60x71, anchor (28, 68): leaning ringed trunk, arching fronds, date clusters
  longShadow(p, 28, 68, 8, 24);
  const lean = v ? 7 : -6, top = 22, cx = 28 + lean, cy = top;
  const T = layer(p);
  for (let y = top; y <= 68; y++) {
    const t = (68 - y) / (68 - top), x = 28 + lean * t * t, hw = 2.6 - t * 0.6 + (y > 64 ? (y - 64) * 0.6 : 0);
    for (let xx = Math.round(x - hw); xx <= Math.round(x + hw) - 1; xx++) {
      const u = (xx - (x - hw) + 0.5) / (hw * 2);
      let i = u < 0.3 ? 4 : u < 0.6 ? 3 : u < 0.85 ? 2 : 1;
      if ((y + Math.round(t * 2)) % 3 === 0) i = Math.max(1, i - 2);             // ring scars
      else if ((y + Math.round(t * 2)) % 3 === 1 && u < 0.5) i = 5;
      T.set(xx, y, PALM_BARK[i]);
    }
  }
  outline(T, PALM_BARK[0], PALM_BARK[1]); p.draw(T);
  // date clusters hanging under the crown
  const D = layer(p);
  for (const [dx, dy] of [[-3, 4], [3, 5], [0, 6]]) for (let k = 0; k < 6; k++) {
    const x = cx + dx + (k % 3) - 1, y = cy + dy + (k >> 1);
    D.set(x, y, DATES[(k + dx) & 1 ? 3 : 2]); if (k === 0) D.set(x, y - 1, DATES[4]);
  }
  outline(D, DATES[0], DATES[1]); p.draw(D);
  // fronds: back (dark) first, then front (lit)
  const fronds = [
    [-2.9, 20, 0.5, 0], [-0.25, 20, 0.5, 0], [-1.6, 15, 0.25, 0], [-2.35, 19, 0.45, 1], [-0.75, 19, 0.45, 1],
    [-3.3, 16, 0.75, 1], [0.15, 16, 0.75, 1], [-1.15, 14, 0.2, 1], [-2.0, 15, 0.3, 1],
  ];
  for (const [a0, len, droop, front] of fronds) {
    const F = layer(p), a = a0 + (v ? 0.12 : -0.12);
    let px = cx, py = cy;
    for (let s = 0; s <= len; s++) {
      const t = s / len, sw = Math.round(SWAY[(f + (front ? 0 : 2)) % 4] * t * t * 1.6);
      const x = Math.round(cx + Math.cos(a) * len * t + sw), y = Math.round(cy + Math.sin(a) * len * t + droop * len * t * t);
      F.set(x, y, PALM_LEAF[front ? 3 : 2]);
      const ll = Math.max(1, Math.round(5 * (1 - t) + 1)), nx = -(y - py), ny = x - px, nl = Math.hypot(nx, ny) || 1;
      if (s > 1) for (let k = 1; k <= ll; k++) for (const sd of [-1, 1]) {
        const lx = Math.round(x + (nx / nl) * k * sd + (x - px) * k * 0.3), ly = Math.round(y + (ny / nl) * k * sd + k * 0.55);
        F.set(lx, ly, PALM_LEAF[front ? (sd < 0 ? 5 : 4) : (sd < 0 ? 3 : 2)]);
        if (k === ll && front && sd < 0) F.set(lx, ly, PALM_LEAF[6]);
      }
      px = x; py = y;
    }
    outline(F, PALM_LEAF[0], PALM_LEAF[1]); p.draw(F);
  }
  sandHeap(p, 28, 69, 7, 2, HEAP, 51);
}
function oasisReeds(p, v, f) {
  // canvas 18x26, anchor (9, 24)
  const n = 7;
  for (let x = 4; x <= 13; x++) p.set(x, 24, '#1a3a3a50');
  for (let i = 0; i < n; i++) {
    const x0 = 3 + i * 2 + Math.round(hash2(i, v, 61)), h = 10 + Math.round(hash2(v, i, 62) * 11);
    let x = x0, y = 24;
    for (let k = 0; k < h; k++) {
      const t = k / h; x = Math.round(x0 + (x0 - 9) * 0.25 * t + SWAY[(f + i) % 4] * t * t * 1.4); y = 23 - k;
      p.set(x, y, k < 3 ? REED[2] : t > 0.8 ? REED[5] : i % 2 ? REED[3] : REED[4]);
    }
    if (v === 0 && i % 3 === 1) { for (let k = 0; k < 4; k++) { p.set(x, y + k, k === 0 ? '#8a5a34' : '#6a3e22'); p.set(x + 1, y + k, '#4a2a18'); } p.set(x, y - 1, REED[4]); }   // brown cattail heads
    if (v === 1 && i % 2 === 0) { p.set(x - 1, y, '#e8dcb0'); p.set(x + 1, y - 1, '#f4ecd0'); p.set(x, y - 1, '#fff8e8'); }   // feathery tops
    if (i % 2) { const ly = 23 - Math.round(h * 0.4); p.set(x0 + 1, ly, REED[4]); p.set(x0 + 2, ly + 1, REED[3]); p.set(x0 + 3, ly + 2, REED[3]); }   // blade leaf
  }
}

// --- rock & ruins -----------------------------------------------------------------------------------
const STRATA = [SST, ['#4a2420', '#6c3426', '#8e4a32', '#ae6440', '#c88254', '#dca070', '#ecbe90'], ['#4a2a26', '#704234', '#946048', '#b47e60', '#cc9a78', '#e0b690', '#f0d0aa']];
function sandstonePillar(p) {
  // canvas 40x67, anchor (14, 64): wind-carved hoodoo, soft banded body, hard caprock on a thin neck
  longShadow(p, 14, 64, 14, 30);
  const L = layer(p), bands = [22, 27, 35, 39, 47, 53, 59, 65];
  const band = y => { let b = 0; while (b < bands.length - 1 && y >= bands[b + 1]) b++; return b; };
  const hwAt = y => y < 26 ? 3.2 + (y - 20) * 0.3 : 5.2 + (y - 26) * 0.05 + Math.sin(y * 0.33) * 0.9 + Math.sin(y * 0.9 + 1) * 0.35 + (y > 57 ? (y - 57) * 0.7 : 0);
  for (let y = 21; y <= 64; y++) {
    const groove = bands.includes(y) && band(y) % 2 === 1 ? 0.7 : 0;
    const hw = hwAt(y) - groove, sx = Math.sin(y * 0.15) * 0.8;
    for (let x = Math.round(14 + sx - hw); x < Math.round(14 + sx + hw); x++) L.set(x, y, SST[3]);
  }
  rowShade(L, SST, (u, x, y) => {                                 // strata: each band its own ramp
    const b = band(y); let i = cylIndex(u, 5);
    if (bands.includes(y)) i -= 1; else if (bands.includes(y - 1) && u < 0.55) i += 1;
    if (hash2(x, y, 71) < 0.07) i--;
    L.set(x, y, STRATA[[0, 1, 0, 2, 1, 0, 2, 1][b]][Math.max(1, Math.min(6, i))]);
    return null;
  });
  for (let y = 30; y < 60; y += 7) { const x = 12 + (y % 3); if (opq(L, x, y)) { L.set(x, y, SST[1]); L.set(x, y + 1, SST[5]); } }   // pocks
  outline(L, SST[0], SST[1]); p.draw(L);
  // caprock: a darker, harder slab that overhangs the neck
  const C = layer(p);
  eachEllipse(14, 15, 10.5, 5, (x, y) => C.set(x, y, CAP[3]));
  for (let x = 4; x < 25; x++) for (let y = 15; y < 21; y++) if (Math.abs(x - 14 + 0.5) < 10 - (y - 15) * 1.1 + hash2(x, y, 72) * 0.8) C.set(x, y, CAP[3]);
  rowShade(C, CAP, (u, x, y) => y < 12 ? (u < 0.55 ? 5 : 4) : y < 14 ? (u < 0.3 ? 5 : u < 0.8 ? 4 : 3) : y > 18 ? 1 : cylIndex(u, 4));
  outline(C, CAP[0], CAP[1]); p.draw(C);
  for (let x = 10; x < 19; x++) if (opq(p, x, 22)) p.set(x, 22, mix(STRATA[0][2], CAP[0], 0.55));   // shadow under the cap
  sandHeap(p, 14, 65, 10, 2.6, HEAP, 75);
}
/** Masonry block shading: lit top + left edges, dark bottom + right, joints in ink. */
function block(L, x0, y0, w, h, R, seed) {
  for (let y = y0; y < y0 + h; y++) for (let x = x0; x < x0 + w; x++) {
    const n = hash2(x, y, seed);
    let i = 4;
    if (y === y0) i = 6; else if (x === x0) i = 5; else if (y === y0 + h - 1) i = 2; else if (x === x0 + w - 1) i = 3;
    else if (n < 0.1) i = 3; else if (n > 0.93) i = 5;
    L.set(x, y, R[i]);
  }
}
function ruinColumn(p, v) {
  // canvas 36x57, anchor (14, 54)
  const top = v ? 32 : 13;
  longShadow(p, 14, 54, 12, (54 - top) * 0.55);
  const L = layer(p);
  block(L, 7, 48, 14, 6, RUIN, 81);                                                  // plinth
  for (let y = top; y < 48; y++) for (let x = 9; x < 19; x++) L.set(x, y, RUIN[3]);
  // jagged broken top
  for (let x = 9; x < 19; x++) { const d = Math.floor(hash2(x, v, 83) * 4); for (let y = top; y < top + d; y++) L.set(x, y, 0); }
  rowShade(L, RUIN, (u, x, y) => {
    if (y >= 48) return null;
    let i = cylIndex(u, 5); if (((x - 9) & 1) === 1 && u > 0.2 && u < 0.85) i--;      // flutes
    if (!opq(L, x, y - 1)) i = 6;                                                     // broken top catches the sun
    return i;
  });
  // carved band of sun glyphs
  const by = v ? 40 : 26;
  for (let x = 9; x < 19; x++) { L.set(x, by, RUIN[2]); L.set(x, by + 4, RUIN[2]); }
  for (let x = 10; x < 18; x += 3) { L.set(x, by + 2, RUIN[1]); L.set(x + 1, by + 1, RUIN[1]); L.set(x + 1, by + 3, RUIN[1]); L.set(x + 1, by + 2, GOLD[3]); }
  outline(L, RUIN[0], RUIN[1]); p.draw(L);
  if (v === 1) {                                                                    // fallen drum lying beside
    const D = layer(p);
    for (let y = 45; y < 53; y++) for (let x = 21; x < 33; x++) D.set(x, y, RUIN[4]);
    for (let x = 21; x < 33; x++) for (let y = 45; y < 53; y++) D.set(x, y, RUIN[y < 47 ? 5 : y < 50 ? 4 : y < 52 ? 3 : 2]);
    for (let x = 22; x < 33; x += 2) D.set(x, 49, RUIN[3]);
    eachEllipse(33, 49, 2.4, 4, (x, y, dx, dy) => D.set(x, y, dx * dx + dy * dy < 0.3 ? RUIN[3] : RUIN[dx + dy < 0 ? 5 : 4]));
    outline(D, RUIN[0], RUIN[1]); p.draw(D);
  }
  sandHeap(p, 12, 55, 9, 2.6, HEAP, 85);
}
function ruinWall(p) {
  // canvas 48x39, anchor (20, 36): front face of dressed blocks, crumbled top, sun relief
  longShadow(p, 20, 36, 34, 8);
  const L = layer(p), x0 = 3, x1 = 37;
  const tops = [];
  for (let x = x0; x < x1; x++) tops.push(10 + Math.round(Math.abs(Math.sin((x - x0) * 0.21)) * 6 + (x > 26 ? (x - 26) * 1.1 : 0) + (x < 8 ? (8 - x) * 1.4 : 0)));
  // courses of 6px blocks, staggered
  for (let row = 0; row < 5; row++) {
    const y0 = 36 - (row + 1) * 6, off = row % 2 ? 5 : 0;
    for (let bx = x0 - off; bx < x1; bx += 10) {
      const sx = Math.max(bx, x0), w = Math.min(bx + 10, x1) - sx;
      block(L, sx, y0, w - (bx + 10 >= x1 ? 0 : 1), 5, RUIN, 87 + row * 7 + bx);
      for (let y = y0; y < y0 + 5; y++) if (bx + 9 < x1) L.set(bx + 9, y, RUIN[1]);
    }
    for (let x = x0; x < x1; x++) L.set(x, y0 + 5, RUIN[1]);
  }
  // crumble the top: clear above the ruined profile, light the fresh top faces
  for (let x = x0; x < x1; x++) {
    const t = tops[x - x0];
    for (let y = 0; y < t; y++) L.set(x, y, 0);
    if (opq(L, x, t)) { L.set(x, t, RUIN[6]); L.set(x, t + 1, RUIN[5]); }
  }
  // sun relief panel + a missing block
  const cx = 18, cy = 24;
  for (let a = 0; a < 8; a++) { const ang = a * TAU / 8; L.set(Math.round(cx + Math.cos(ang) * 4), Math.round(cy + Math.sin(ang) * 3), RUIN[2]); }
  eachEllipse(cx, cy, 2, 1.6, (x, y, dx, dy) => L.set(x, y, dx + dy < 0 ? GOLD[4] : GOLD[3]));
  for (let y = 25; y < 29; y++) for (let x = 29; x < 34; x++) L.set(x, y, y === 25 ? '#2e1a1a' : '#3e2420');
  outline(L, RUIN[0], RUIN[1]); p.draw(L);
  // rubble at the foot + drifted sand
  for (const [x, y] of [[39, 34], [42, 35], [36, 35]]) { p.set(x, y, RUIN[5]); p.set(x + 1, y, RUIN[4]); p.set(x, y + 1, RUIN[3]); p.set(x + 1, y + 1, RUIN[2]); }
  sandHeap(p, 9, 37, 9, 4, HEAP, 89); sandHeap(p, 31, 37, 7, 2.4, HEAP, 90);
}
function ruinArch(p) {
  // canvas 64x61, anchor (28, 58). Left pier (x 4..13) intact; the arch springs from it and breaks off
  // past the crown; the right pier has collapsed to a knee-high stump with rubble around it.
  longShadow(p, 9, 58, 12, 24); longShadow(p, 47, 58, 12, 6);
  const L = layer(p);
  for (let k = 0; k < 5; k++) block(L, 4, 52 - k * 6, 10, 6, RUIN, 101 + k);
  block(L, 3, 27, 12, 4, RUIN, 109);                                                // impost
  for (let k = 0; k < 2; k++) block(L, 42, 52 - k * 6, 10, 6, RUIN, 111 + k);
  for (let x = 42; x < 52; x++) { const d = Math.floor(hash2(x, 1, 113) * 4); for (let y = 46; y < 46 + d; y++) L.set(x, y, 0); if (opq(L, x, 46 + d)) L.set(x, 46 + d, RUIN[6]); }
  // voussoir ring from the left springing (180deg) over the crown to where it broke (~55deg)
  const cx = 28, cy = 28, rin = 13.5, rout = 21;
  for (let y = 0; y < 29; y++) for (let x = 4; x < 52; x++) {
    const dx = x + 0.5 - cx, dy = y + 0.5 - cy, r = Math.hypot(dx, dy); if (r < rin || r > rout || dy > 0) continue;
    const ang = Math.atan2(-dy, dx) * 180 / Math.PI;                               // 180 = left, 90 = crown
    if (ang < 50 + hash2(Math.round(r * 2), 3, 115) * 16) continue;                // jagged break
    const k = Math.floor(ang / 16), edge = Math.abs(((ang % 16) + 16) % 16 - 8) > 7.1;
    L.set(x, y, edge ? RUIN[1] : r > rout - 1.3 ? RUIN[6] : r > rout - 2.5 ? RUIN[5] : r < rin + 1.2 ? RUIN[2] : RUIN[k % 2 ? 4 : 3]);
  }
  // keystone with the sun crest
  for (let y = 7; y < 15; y++) for (let x = 25; x < 32; x++) if (opq(L, x, y)) L.set(x, y, y === 7 || y === 8 ? RUIN[6] : x === 25 ? RUIN[5] : x === 31 ? RUIN[2] : RUIN[4]);
  eachEllipse(28, 11, 1.8, 1.8, (x, y, dx, dy) => L.set(x, y, dx + dy < -0.2 ? GOLD[5] : GOLD[3]));
  for (let y = 33; y < 50; y += 8) { L.set(6, y, RUIN[2]); L.set(7, y + 1, RUIN[2]); L.set(8, y, RUIN[2]); L.set(10, y + 2, RUIN[2]); }   // glyph scratches
  outline(L, RUIN[0], RUIN[1]); p.draw(L);
  // fallen voussoirs + rubble on the ground under the break
  const R = layer(p);
  block(R, 35, 53, 6, 4, RUIN, 117); block(R, 53, 54, 5, 4, RUIN, 118); block(R, 30, 55, 4, 3, RUIN, 119);
  outline(R, RUIN[0], RUIN[1]); p.draw(R);
  sandHeap(p, 9, 59, 8, 2.8, HEAP, 121); sandHeap(p, 47, 59, 9, 3, HEAP, 122);
}
function giantSkull(p) {
  // canvas 64x39, anchor (30, 36): horned skull of an ancient sand beast, half sunk in a dune
  longShadow(p, 32, 36, 46, 12);
  const H = layer(p);                                                                // far horn (in shade)
  for (let s = 0; s <= 20; s++) { const t = s / 20, x = 41 + t * 13, y = 13 - Math.sin(t * 2.2) * 9, r = 2.6 * (1 - t) + 0.6; eachEllipse(x, y, r, r, (px, py) => H.set(px, py, BONE[2])); }
  outline(H, BONE[0], BONE[0]); p.draw(H);
  const L = layer(p);
  eachEllipse(38, 20, 13, 11, (x, y) => L.set(x, y, BONE[3]));                     // cranium
  L.poly([[27, 14], [8, 22], [5, 27], [7, 30], [28, 30]], BONE[3]);                  // snout
  L.poly([[24, 29], [9, 30], [12, 33], [28, 34]], BONE[2]);                         // lower jaw
  // spherical light on the cranium, cylindrical on the snout
  for (let y = 0; y < L.h; y++) for (let x = 0; x < L.w; x++) {
    if (!opq(L, x, y)) continue;
    let l;
    if (x > 26) { const dx = (x - 38) / 13, dy = (y - 20) / 11; l = -dx * 0.55 - dy * 0.75 + Math.sqrt(Math.max(0, 1 - dx * dx - dy * dy)) * 0.4; }
    else { const v = (y - (14 + (27 - x) * 0.45)) / (16 - (27 - x) * 0.35); l = 0.5 - v * 1.1; }
    let i = l > 0.62 ? 5 : l > 0.3 ? 4 : l > -0.05 ? 3 : l > -0.4 ? 2 : 1;
    if (hash2(x, y, 131) < 0.07) i = Math.max(1, i - 1);
    L.set(x, y, BONE[i]);
  }
  // deep eye socket, brow ridge, nostrils, cracks, teeth
  eachEllipse(30, 19, 4.4, 3.6, (x, y, dx, dy) => L.set(x, y, dy < -0.5 ? '#3a2430' : dx + dy > 0.4 ? '#5a3a3a' : '#22141e'));
  for (let x = 25; x < 36; x++) L.set(x, 14 + Math.round(Math.abs(x - 30) * 0.15), BONE[5]);
  L.set(9, 24, '#2a1a20'); L.set(10, 24, '#2a1a20'); L.set(13, 23, '#2a1a20');
  for (const [x, y, n] of [[42, 12, 6], [47, 22, 5], [36, 26, 4]]) { let xx = x, yy = y; for (let k = 0; k < n; k++) { L.set(xx, yy, BONE[1]); xx += hash2(k, x, 133) < 0.5 ? 1 : 0; yy++; } }
  for (let x = 9; x < 27; x += 3) { L.set(x, 31, BONE[5]); L.set(x, 32, BONE[4]); L.set(x + 1, 31, BONE[4]); }
  outline(L, BONE[0], BONE[1]); p.draw(L);
  const N = layer(p);                                                                // near horn sweeping back
  for (let s = 0; s <= 26; s++) {
    const t = s / 26, x = 44 + t * 16, y = 15 - Math.sin(t * 2.4) * 13, r = 3.4 * (1 - t) + 0.6;
    eachEllipse(x, y, r, r, (px, py, dx, dy) => N.set(px, py, BONE[dx + dy < -0.5 ? 5 : dx + dy < 0.4 ? (s % 4 < 2 ? 4 : 3) : 2]));
  }
  outline(N, BONE[0], BONE[1]); p.draw(N);
  sandHeap(p, 30, 37, 28, 5, HEAP, 135); sandHeap(p, 52, 37, 9, 3, HEAP, 136);
}
function obelisk(p, v, f) {
  // canvas 36x73, anchor (12, 70): basalt needle with gold glyphs and a living sun-gem
  longShadow(p, 12, 70, 18, 26);
  const S = layer(p);
  block(S, 2, 65, 21, 6, SST, 141); block(S, 4, 60, 17, 5, SST, 142);
  outline(S, SST[0], SST[1]); p.draw(S);
  const L = layer(p);
  for (let y = 12; y < 60; y++) { const hw = 3.6 + (y - 12) / 48 * 1.6; for (let x = Math.round(12.5 - hw); x < Math.round(12.5 + hw); x++) L.set(x, y, BASALT[3]); }
  rowShade(L, BASALT, (u, x, y) => u < 0.34 ? (u < 0.12 ? 5 : 4) : u < 0.7 ? 3 : u < 0.9 ? 2 : 1);
  for (let y = 24; y < 57; y += 5) {                                                // inlaid glyph column
    const g = Math.floor(hash2(y, 1, 143) * 4);
    const pts = [[[0, 0], [1, 0], [0, 1], [1, 2]], [[0, 0], [0, 1], [0, 2], [1, 1]], [[1, 0], [0, 1], [1, 1], [1, 2]], [[0, 0], [1, 1], [0, 2], [1, 2]]][g];
    for (const [dx, dy] of pts) L.set(12 + dx, y + dy, dy === 0 ? GOLD[4] : GOLD[3]);
  }
  outline(L, BASALT[0], BASALT[1]); p.draw(L);
  const C = layer(p);                                                               // gilded pyramidion
  C.poly([[12.5, 4], [8, 12], [17, 12]], GOLD[3]);
  for (let y = 4; y < 12; y++) for (let x = 7; x < 18; x++) if (opq(C, x, y)) C.set(x, y, x < 12 ? GOLD[5] : x < 14 ? GOLD[4] : GOLD[2]);
  outline(C, GOLD[0], GOLD[1]); p.draw(C);
  // sun gem: pulses and throws a travelling glint
  const pulse = [0, 1, 2, 1][f];
  halo(p, 12.5, 18.5, 5 + pulse, '#ffd070', 0.18 + pulse * 0.05);
  eachEllipse(12.5, 18.5, 2.2, 2.2, (x, y, dx, dy) => p.set(x, y, dx + dy < -0.4 ? '#fff4c0' : dx + dy < 0.5 ? (pulse > 1 ? '#ffd058' : '#f2b83a') : '#c47a1a'));
  p.set(12, 17, '#ffffff');
  if (f === 1 || f === 2) { const gy = 26 + f * 9; p.set(10, gy, '#fff4c0'); p.set(10, gy + 1, BASALT[5]); }
  sandHeap(p, 12, 71, 12, 2.6, HEAP, 145);
}
function statueHead(p) {
  // canvas 46x33, anchor (20, 30): the crowned head of a sun king, buried to the chin, tilted
  longShadow(p, 20, 30, 26, 12);
  const L = layer(p);
  eachEllipse(20, 18, 10, 11, (x, y) => L.set(x, y, RUIN[3]));
  for (let y = 9; y < 28; y++) { L.set(9, y, RUIN[3]); L.set(31, y, RUIN[3]); }     // squarer jaw
  for (let y = 0; y < L.h; y++) for (let x = 0; x < L.w; x++) {
    if (!opq(L, x, y)) continue;
    const dx = (x - 19) / 11, dy = (y - 17) / 12, l = -dx * 0.65 - dy * 0.45 + Math.sqrt(Math.max(0, 1 - dx * dx - dy * dy)) * 0.4;
    L.set(x, y, RUIN[l > 0.58 ? 5 : l > 0.25 ? 4 : l > -0.1 ? 3 : l > -0.45 ? 2 : 1]);
  }
  // crown: gilded band with three tall points (one broken off)
  const G = [GOLD[1], GOLD[2], GOLD[3], GOLD[4], GOLD[5]];
  for (let x = 9; x < 32; x++) { L.set(x, 6, G[x < 16 ? 4 : x < 25 ? 3 : 2]); L.set(x, 7, G[x < 16 ? 3 : 2]); L.set(x, 8, G[1]); }
  for (const [x, h, broken] of [[12, 4, 0], [20, 6, 0], [28, 4, 1]]) for (let k = 1; k <= (broken ? 1 : h); k++) { L.set(x, 6 - k, G[k === h ? 4 : 3]); L.set(x + 1, 6 - k, G[2]); if (k < h - 1) { L.set(x - 1, 6 - k, G[3]); L.set(x + 2, 6 - k, G[1]); } }
  L.set(20, 7, '#e8483a'); L.set(21, 7, '#a82a2a');                                // ruby
  // brow, closed eyes, nose with cast shadow, lips, ears
  for (let x = 11; x < 30; x++) if (x < 19 || x > 21) L.set(x, 12, RUIN[x < 20 ? 5 : 4]);
  for (const ex of [12, 23]) { L.set(ex, 15, RUIN[1]); L.set(ex + 1, 16, RUIN[0]); L.set(ex + 2, 16, RUIN[0]); L.set(ex + 3, 16, RUIN[0]); L.set(ex + 4, 15, RUIN[1]); L.set(ex + 1, 14, RUIN[2]); L.set(ex + 3, 14, RUIN[2]); }
  for (let y = 13; y < 21; y++) { L.set(19, y, RUIN[5]); L.set(20, y, RUIN[4]); L.set(21, y, RUIN[2]); }
  L.set(18, 21, RUIN[2]); L.set(19, 21, RUIN[3]); L.set(21, 21, RUIN[1]); L.set(22, 21, RUIN[1]); L.set(22, 20, RUIN[2]);
  for (let x = 16; x < 25; x++) { L.set(x, 24, x === 16 || x === 24 ? RUIN[2] : RUIN[1]); if (x > 17 && x < 23) L.set(x, 25, RUIN[5]); }
  for (let y = 14; y < 21; y++) { L.set(8, y, RUIN[y < 17 ? 4 : 3]); L.set(32, y, RUIN[1]); }
  for (let y = 9; y < 27; y++) if (hash2(y, 2, 151) < 0.65) L.set(27 + ((y * 3) >> 4), y, RUIN[1]);   // weathering crack
  outline(L, RUIN[0], RUIN[1]); p.draw(L);
  sandHeap(p, 20, 31, 17, 5, HEAP, 153);
}
function clayPots(p, v) {
  // canvas 26x23, anchor (11, 20)
  longShadow(p, 11, 20, 16, 7);
  const pot = (cx, base, rx, ry, neck, seed) => {
    const L = layer(p);
    eachEllipse(cx, base - ry, rx, ry, (x, y) => L.set(x, y, TERRA[3]));
    if (neck) { L.rect(cx - 1, base - ry * 2 - neck, 3, neck + 1, TERRA[3]); L.rect(cx - 2, base - ry * 2 - neck, 5, 1, TERRA[3]); }
    rowShade(L, TERRA, (u) => cylIndex(u, 5));
    for (let x = cx - rx; x <= cx + rx; x++) if (opq(L, x, Math.round(base - ry)) && (x + seed) % 3 !== 0) L.set(x, Math.round(base - ry), '#f0dcb4');   // painted band
    outline(L, TERRA[0], TERRA[1]); p.draw(L);
  };
  if (v === 0) {
    pot(8, 20, 4.5, 6, 3, 0); pot(16, 20, 4, 3.6, 0, 1);
    for (const [x, y] of [[20, 20], [22, 19]]) { p.set(x, y, TERRA[4]); p.set(x + 1, y, TERRA[2]); p.set(x, y + 1, TERRA[1]); }
  } else {
    pot(14, 20, 5, 5, 2, 2);
    const L = layer(p);                                                             // tipped jar spilling sand
    eachEllipse(6, 17, 4.5, 3.5, (x, y, dx) => L.set(x, y, TERRA[dx < -0.3 ? 4 : dx < 0.3 ? 3 : 2]));
    eachEllipse(2.5, 17, 1.4, 2.6, (x, y) => L.set(x, y, TERRA[1]));
    outline(L, TERRA[0], TERRA[1]); p.draw(L);
    sandHeap(p, 1, 20, 4, 2, HEAP, 155);
  }
  sandHeap(p, 11, 21, 10, 2, HEAP, 157);
}

// --- decals -------------------------------------------------------------------------------------------
function sandRipple(p, v) {
  // soft wind ripples: long shallow crests (lit) with a shaded lee, lower contrast than the tiles' edges
  const C = { crest: '#f0c98c', lit: '#e8ba7a', lee: '#c48650', soft: '#d09a60' };
  const arcs = [[[1, 6, 13, 1.2], [4, 11, 10, 1]], [[1, 4, 8, 0.8], [7, 8, 8, 0.8], [2, 12, 9, 1]], [[0, 3, 15, 1.4], [2, 8, 13, 1.2], [4, 13, 10, 1]]][v];
  for (const [x0, y0, len, amp] of arcs) for (let k = 0; k < len; k++) {
    const x = x0 + k, y = y0 - Math.round(Math.sin(Math.PI * (k + 0.5) / len) * amp), end = k < 1 || k >= len - 1;
    p.set(x, y, end ? C.lit : C.crest);
    if (!end) p.set(x, y + 1, k % 3 === 0 ? C.soft : C.lee);
  }
}
function bones(p, v) {
  const sh = '#6a2e2a50';
  if (v === 0) {                                     // ribcage arching out of the sand
    for (let x = 2; x < 14; x++) { p.set(x, 11, BONE[3]); p.set(x, 12, BONE[1]); p.set(x, 13, sh); }
    for (let k = 0; k < 5; k++) {
      const x = 3 + k * 2.5;
      for (let j = 0; j < 6; j++) { const px = Math.round(x + j * 0.35), py = 10 - j + (j > 3 ? (j - 3) : 0); p.set(px, py, j < 4 ? BONE[5] : BONE[4]); p.set(px + 1, py + 1, BONE[2]); }
    }
  } else if (v === 1) {                              // long bone + small skull
    for (let k = 0; k < 9; k++) { p.set(3 + k, 5 + (k >> 2), BONE[4]); p.set(3 + k, 6 + (k >> 2), BONE[2]); p.set(3 + k, 7 + (k >> 2), sh); }
    p.set(2, 4, BONE[5]); p.set(2, 6, BONE[3]); p.set(12, 7, BONE[5]); p.set(12, 9, BONE[3]);
    eachEllipse(10, 12, 2.6, 2, (x, y, dx, dy) => p.set(x, y, dx + dy < -0.3 ? BONE[5] : BONE[3]));
    p.set(9, 12, '#2a1a20'); p.set(11, 12, '#2a1a20'); p.set(10, 14, BONE[2]); p.set(11, 14, sh); p.set(12, 14, sh);
  } else {                                           // vertebrae trail + broken horn tip
    for (let k = 0; k < 6; k++) { const x = 2 + k * 2, y = 4 + k + (k > 3 ? 1 : 0); p.set(x, y, BONE[5]); p.set(x + 1, y, BONE[3]); p.set(x, y + 1, BONE[2]); p.set(x + 1, y + 1, sh); }
    for (let k = 0; k < 5; k++) { p.set(9 + k, 13 - (k >> 1), k < 2 ? BONE[4] : BONE[3]); p.set(9 + k, 14 - (k >> 1), BONE[1]); }
  }
}

// --- dig camp ----------------------------------------------------------------------------------------
function digCamp(p) {
  // canvas 58x45, anchor (26, 42): striped awning over a survey table, crates, sieve, spoil heap
  longShadow(p, 26, 42, 40, 10);
  for (let y = 22; y < 42; y++) for (let x = 8; x < 40; x++) if (!opq(p, x, y) && y > 26) p.set(x, y, '#3a14303a');   // shade under the awning
  // spoil heap with a shovel stuck in it
  sandHeap(p, 48, 43, 9, 7, HEAP, 161);
  const T = layer(p);
  for (let y = 22; y < 37; y++) { T.set(49, y, WD[4]); T.set(50, y, WD[3]); }
  T.rect(47, 21, 5, 1, WD[2]); T.rect(48, 35, 4, 4, P.metal[3]); T.set(48, 35, P.metal[4]); T.set(51, 38, P.metal[2]);
  outline(T, WD[0], WD[1]); p.draw(T);
  // crates + leaning sieve (left)
  const C = layer(p);
  for (const [x, y, w, h] of [[1, 33, 9, 9], [3, 26, 7, 7]]) {
    for (let yy = y; yy < y + h; yy++) for (let xx = x; xx < x + w; xx++) C.set(xx, yy, yy === y ? WD[5] : (yy - y) % 3 === 0 ? WD[2] : xx === x ? WD[5] : xx === x + w - 1 ? WD[2] : WD[4]);
    C.set(x + 1, y + 2, P.metal[3]); C.set(x + w - 2, y + 2, P.metal[2]);
  }
  outline(C, WD[0], WD[1]); p.draw(C);
  const S = layer(p);
  for (let y = 23; y < 35; y++) { S.set(11, y, WD[4]); S.set(17, y - 2, WD[3]); }
  for (let y = 24; y < 33; y++) for (let x = 12; x < 17; x++) S.set(x, y - (x > 14 ? 1 : 0), (x + y) % 2 ? '#8a7a68' : '#5a4a40');
  outline(S, WD[0], WD[1]); p.draw(S);
  // table with an unrolled map, brass astrolabe and a lantern
  const B = layer(p);
  B.rect(17, 31, 18, 3, WD[4]); B.hline(17, 34, 31, WD[5]); B.hline(17, 34, 33, WD[2]);
  for (const x of [18, 33]) for (let y = 34; y < 41; y++) B.set(x, y, WD[3]);
  outline(B, WD[0], WD[1]); p.draw(B);
  for (let y = 29; y < 32; y++) for (let x = 19; x < 28; x++) p.set(x, y, y === 29 ? P.parchment[5] : (x + y) % 5 === 0 ? '#c0623a' : P.parchment[4]);
  p.set(20, 30, '#c0623a'); p.set(22, 31, '#c0623a'); p.set(19, 31, P.parchment[2]); p.set(27, 31, P.parchment[2]);
  eachEllipse(30, 29.5, 1.6, 1.6, (x, y, dx, dy) => p.set(x, y, dx + dy < 0 ? GOLD[5] : GOLD[3])); p.set(30, 29, GOLD[1]);
  p.set(33, 26, P.metal[2]); p.rect(32, 27, 3, 4, '#ffd77a'); p.set(32, 27, '#fff4c0'); p.set(34, 30, '#c88a2a'); p.hline(32, 34, 31, P.metal[2]);
  halo(p, 33.5, 28.5, 4, '#ffd070', 0.2);
  // awning: striped canvas plane (seen from above at 3/4) on four poles, scalloped valance
  const A = layer(p);
  for (const [x, y0, y1] of [[10, 18, 41], [38, 18, 41], [12, 10, 30], [36, 10, 30]]) for (let y = y0; y <= y1; y++) A.set(x, y, y > y1 - 2 ? WD[2] : WD[4]);
  outline(A, WD[0], WD[1]); p.draw(A);
  const W = layer(p);
  for (let y = 8; y < 19; y++) {
    const t = (y - 8) / 10, xl = Math.round(12 - t * 4), xr = Math.round(37 + t * 3);
    for (let x = xl; x <= xr; x++) {
      const stripe = Math.floor((x - xl) / ((xr - xl + 1) / 7)) % 2;
      W.set(x, y, stripe ? (y < 11 ? STRIPE[3] : STRIPE[2]) : (y < 11 ? CANVAS[5] : CANVAS[4]));
    }
  }
  for (let x = 8; x <= 40; x++) { const s = (x % 4 < 2) ? 1 : 0; W.set(x, 19, Math.floor((x - 8) / 4.7) % 2 ? STRIPE[1] : CANVAS[2]); if (s) W.set(x, 20, Math.floor((x - 8) / 4.7) % 2 ? STRIPE[0] : CANVAS[1]); }
  outline(W, CANVAS[0], CANVAS[1]); p.draw(W);
  for (const [x, y] of [[10, 18], [38, 18], [12, 9], [36, 9]]) p.set(x, y, P.metal[4]);       // pole caps
  // pickaxe leaning on the crates
  for (let k = 0; k < 9; k++) p.set(11 - (k >> 2), 41 - k, WD[4]);
  p.set(8, 32, P.metal[4]); p.set(9, 32, P.metal[3]); p.set(10, 33, P.metal[3]); p.set(7, 33, P.metal[2]);
}

// --- registry -------------------------------------------------------------------------------------
// [painter(p, v, f), w, h, ox, oy]  (ox, oy = feet anchor inside the sprite)
const ART = {
  cactus: [(p, v) => cactus(p, v), 30, 43, 12, 40],
  dead_tree: [p => deadTree(p), 50, 57, 22, 54],
  dune_grass: [duneGrass, 18, 20, 9, 18],
  desert_shrub: [desertShrub, 26, 18, 11, 16],
  palm: [palm, 60, 71, 28, 68],
  oasis_reeds: [oasisReeds, 18, 26, 9, 24],
  sandstone_pillar: [p => sandstonePillar(p), 40, 67, 14, 64],
  ruin_column: [(p, v) => ruinColumn(p, v), 36, 57, 14, 54],
  ruin_wall: [p => ruinWall(p), 48, 39, 20, 36],
  ruin_arch: [p => ruinArch(p), 64, 61, 28, 58],
  giant_skull: [p => giantSkull(p), 64, 39, 30, 36],
  obelisk: [obelisk, 36, 73, 12, 70],
  statue_head: [p => statueHead(p), 46, 33, 20, 30],
  clay_pots: [(p, v) => clayPots(p, v), 26, 23, 11, 20],
  sand_ripple: [(p, v) => sandRipple(p, v), 16, 16, 8, 16],
  bones: [(p, v) => bones(p, v), 16, 16, 8, 16],
  dig_camp: [p => digCamp(p), 58, 45, 26, 42],
};
for (const ids of chunks(Object.keys(ART), 3)) registerBaker('zone:sunscar', A => bakeProps(A, ART, DEFS, ids));
