// Verdant Hollow props (atlas group 'zone:verdant'; also used by the flooded shaft under
// Mosslight and the verdant mine floors). Terrain: ../tiles/verdant.js. Sprites are baked
// from the defs in src/data/props/verdant.js (variants x anim frames), anchored at the feet.
//
// Look: a dark cavern garden that lights itself. Silhouettes are dark (near-black teal/violet
// bark and stalks) so the bioluminescent parts — leaf tips, blooms, caps, crystals, runes —
// are the brightest pixels and read as emitters; every glowing prop also carries a light def.
// Top-left rim light is kept subtle (it is a cave): a cool rim on the lit side, contact
// shadows in deep violet.
import { registerBaker } from '../../render/atlas.js';
import { events } from '../../core/events.js';
import { G } from '../../G.js';
import { hash2, mulberry32 } from '../../core/rng.js';
import {
  TAU, SWAY, opq, layer, outline, groundShadow, eachEllipse, paintPuffs, canopyPuffs, swayPuffs,
  trunk, branch, strand, bakeProps, chunks,
} from './mv-kit.js';
import { VM, CRY } from '../tiles/verdant.js';
import DEFS from '../../data/props/verdant.js';

// --- ramps ([0] = outline ... light) -----------------------------------------------------
const TEAL = ['#051619', '#0a262b', '#0f383c', '#145048', '#1c6a5a', '#2a8e72', '#52c29a'];
const VIOLET = ['#0f0a1e', '#181232', '#251c48', '#352862', '#48387e', '#6352a0', '#8c7ccc'];
const BARK = ['#07080c', '#101118', '#191a23', '#24242f', '#30303c', '#3e3e4c'];
const PETAL = ['#2a0b24', '#4c143e', '#78205e', '#a43484', '#cc56a8', '#ec86cc', '#ffc6ec'];
const STALK = ['#06150f', '#0c271d', '#13392a', '#1c5039', '#286a4a', '#3a8a5e'];
const BIO = ['#071c28', '#0c3044', '#124a62', '#1a6c8a', '#2a98b8', '#62ccea', '#c6f6ff'];
const BIO_V = ['#140c24', '#22163e', '#34225e', '#4a3282', '#6a4ca8', '#9c7ed4', '#e0ccff'];
const POD = ['#12091c', '#211134', '#331a4e', '#48266a', '#623888', '#8456aa', '#b88ad4'];
const SEAM = ['#5a8a20', '#a8e040', '#e8ff90'];
const GEM = ['#06281a', '#0c4628', '#146c3a', '#209a52', '#46d27a', '#9effba', '#f0fff4'];
const GEM_B = ['#062430', '#0c3e50', '#125e72', '#1e8a9a', '#3cc4c4', '#98f6ee', '#f0fffc'];
const BRZ = ['#170e08', '#33200f', '#563619', '#7c5226', '#a67236', '#cc9a52', '#ecc880'];
const VERD = ['#0e2a24', '#18443a', '#245e4e', '#3a7e66', '#5ea084', '#8cc4a4'];
const STO = ['#0c1014', '#181e24', '#262e36', '#38424c', '#4c5862', '#66727a', '#8a969a'];
const RUNE_ON = ['#1a6a4a', '#36c88a', '#8affc4', '#e6fff0'];
const RUNE_OFF = ['#10221e', '#1a3430', '#24443e', '#2e544c'];
const WATER = ['#0a2a36', '#124454', '#1e6a78', '#3a9aa0', '#7ad8d0', '#d4fff8'];
const VINE = ['#04120e', '#0a241c', '#123828', '#1a4e36', '#246a46', '#36885a'];
const PAD = ['#041814', '#082a20', '#0e3e2c', '#16563a', '#22704a', '#34905e'];

// --- helpers ---------------------------------------------------------------------------
function glowBead(L, x, y, C, big = false) {
  L.set(x, y, C[1]); if (big) { L.set(x + 1, y, C[0]); L.set(x, y + 1, C[0]); L.set(x - 1, y, C[0]); }
}
function rimLight(L, col, seed = 1) {
  // cool rim on the top-left edge pixels of an opaque layer (cave light from above)
  const src = L.clone();
  for (let y = 0; y < L.h; y++) for (let x = 0; x < L.w; x++) {
    if (!opq(src, x, y)) continue;
    if ((!opq(src, x - 1, y) || !opq(src, x, y - 1)) && hash2(x, y, seed) < 0.6) L.set(x, y, col);
  }
}

// --- glow tree -------------------------------------------------------------------------
// 60 x 76, anchor (30, 72). Twisted near-black trunk, a canopy of luminous leaves with
// weeping strands tipped by glowing beads that sway (4 frames). v0 teal-cyan, v1 violet-pink.
function glowTree(p, v, f) {
  const cx = 30, base = 72, R = v ? VIOLET : TEAL, beads = v ? ['#d860b8', '#ffb4ec'] : ['#3cd0b0', '#b4fff0'];
  groundShadow(p, cx + 2, base - 1, 16, 4, '#02000a50', '#02000a80');
  const back = layer(p);
  eachEllipse(cx, 34, 18, 12, (x, y) => back.set(x, y, hash2(x, y, 2101 + v) < 0.12 ? R[2] : R[1]));
  outline(back, R[0]); p.draw(back);
  const W = layer(p);
  trunk(W, cx, 36, base - 1, 6, BARK, { seed: 2103 + v, lean: v ? -2 : 2, flare: 5 });
  branch(W, cx - 1, 46, cx - 12, 34, BARK); branch(W, cx + 1, 44, cx + 12, 33, BARK); branch(W, cx, 42, cx - 2, 26, BARK);
  // twisting glowing veins up the trunk
  for (let y = 40; y < base - 2; y++) { const x = cx + Math.round(Math.sin(y * 0.4 + v) * 2); if (opq(W, x, y) && y % 3) W.set(x, y, y % 2 ? R[4] : R[5]); }
  rimLight(W, BARK[5], 2105);
  outline(W, BARK[0], BARK[1]); p.draw(W);
  const C = layer(p);
  const puffs = swayPuffs(canopyPuffs(2111 + v * 7, cx, 30, 22, 17, { nb: 9, ns: 16, nl: 4, rs: [3, 5.5] }), f, 30, 17, 1);
  paintPuffs(C, puffs, R, { top: 12, bottom: 48, seed: 2113 + v, flecks: 0.1, gaps: 0.1 });
  // luminous leaf flecks over the canopy
  const r = mulberry32(2115 + v);
  for (let i = 0; i < 26; i++) { const x = Math.round(cx - 20 + r() * 40), y = Math.round(14 + r() * 30); if (opq(C, x, y) && opq(C, x, y + 1)) { C.set(x, y, beads[i % 3 ? 0 : 1]); if (i % 4 === 0) C.set(x + 1, y, beads[0]); } }
  // weeping strands with glowing beads
  for (let i = 0; i < 12; i++) {
    const x = Math.round(cx - 19 + (i + 0.5) * 3.2 + (r() - 0.5) * 2); let y = 0;
    for (let yy = 60; yy > 10; yy--) if (opq(C, x, yy)) { y = yy; break; }
    if (!y || Math.abs(x - cx) < 3) continue;
    const len = 4 + Math.floor(r() * 9), tx = strand(C, x, y + 1, len, [R[3], R[4], R[3]], f, 1, i & 3);
    C.set(tx, y + len + 1, beads[1]); C.set(tx, y + len, beads[0]);
  }
  outline(C, R[0], R[1]); p.draw(C);
}

// --- giant flower ------------------------------------------------------------------------
// 40 x 52, anchor (20, 50). A tall arched stalk with broad leaves, a huge five-petal bloom that
// glows from its heart (petals deepen to magenta at the base, light up toward the tips), pollen
// motes drifting down (4 frames; the bloom bobs 1px).
function petal(L, cx, cy, ang, len, wid, back) {
  const ca = Math.cos(ang), sa = Math.sin(ang);
  for (let y = Math.floor(cy - len - 2); y <= cy + len + 2; y++) for (let x = Math.floor(cx - len - 2); x <= cx + len + 2; x++) {
    const rx = x + 0.5 - cx, ry = y + 0.5 - cy, u = rx * ca + ry * sa, w = -rx * sa + ry * ca;   // u along the petal, w across
    if (u < 0) continue;
    const t = u / len, half = wid * Math.sin(Math.min(1, t) * Math.PI * 0.92) * (t > 0.75 ? 1 - (t - 0.75) * 1.6 : 1);
    if (t > 1 || Math.abs(w) > half) continue;
    let i = t < 0.25 ? 2 : t < 0.55 ? 3 : t < 0.85 ? 4 : 5;
    if (Math.abs(w) > half - 1 && w * ca - (-sa) * 0 > 0) i = Math.max(1, i - 1);            // shaded edge
    if (Math.abs(w) < 0.5 && t > 0.2 && t < 0.8) i = Math.max(2, i - 1);                      // midrib
    if (back) i = Math.max(1, i - 1);
    if (t > 0.88 && w < 0) i = 6;                                                             // lit tip
    L.set(x, y, PETAL[i]);
  }
}
function giantFlower(p, v, f) {
  const cx = 20, base = 50, bob = SWAY[f];
  groundShadow(p, cx + 2, base - 1, 10, 2.6, '#02000a50', '#02000a80');
  const L = layer(p);
  // stalk: rises from the base and arches toward the bloom
  let hx = cx, hy = base;
  for (let k = 0; k <= 34; k++) {
    const t = k / 34, x = Math.round(cx - Math.sin(t * 2.6) * 5 + t * t * 8 + bob * t * t), y = Math.round(base - 1 - t * 32);
    L.set(x, y, STALK[3]); L.set(x + 1, y, STALK[2]); L.set(x - 1, y, STALK[4]); hx = x; hy = y;
  }
  // broad leaves at the base
  for (const [sx, dir, len, lift] of [[cx - 1, -1, 12, 6], [cx + 1, 1, 11, 5], [cx, -1, 7, 9], [cx + 1, 1, 6, 10]]) {
    for (let k = 0; k < len; k++) {
      // arching blade: rises, then droops at the tip; broad near the base, tapering to a point
      const t = k / len, y = base - 2 - Math.round(Math.sin(t * Math.PI * 0.8) * lift * 0.8) + Math.round(Math.max(0, t - 0.75) * 6), x = sx + dir * k;
      const w = t < 0.15 ? 1 : Math.round((1 - t) * 2.4);
      for (let j = -w; j <= w; j++) L.set(x, y + j, j < 0 ? STALK[5] : j === 0 ? STALK[4] : STALK[2]);
    }
  }
  outline(L, STALK[0], STALK[1]); p.draw(L);
  // bloom
  const B = layer(p), bx = hx + 2, by = hy - 2;
  const angs = [-Math.PI / 2, -Math.PI / 2 + 1.26, -Math.PI / 2 + 2.51, -Math.PI / 2 + 3.77, -Math.PI / 2 + 5.03];
  angs.forEach((a, i) => { if (Math.sin(a) < -0.2) petal(B, bx, by, a + 0.12, 10, 4.6, true); });
  angs.forEach((a, i) => { if (Math.sin(a) >= -0.2) petal(B, bx, by, a + 0.12, 10.5, 4.8, false); });
  // glowing heart + stamens
  eachEllipse(bx, by, 3.2, 3, (x, y, dx, dy, d) => B.set(x, y, d < 0.3 ? '#fffbe8' : d < 0.65 ? '#ffe890' : '#ffb4d8'));
  for (const [dx, dy] of [[-4, -3], [4, -2], [-3, 4], [3, 4], [0, -5]]) { B.set(bx + dx, by + dy, '#fff0b0'); B.set(bx + Math.round(dx / 2), by + Math.round(dy / 2), '#ffd0e8'); }
  outline(B, PETAL[0], PETAL[1]); p.draw(B);
  // pollen motes drifting down from the bloom
  for (let i = 0; i < 4; i++) {
    const st = (f + i) % 4, x = bx - 7 + i * 5 + (i % 2 ? 1 : -1) * (st >> 1), y = by + 9 + st * 2 + i;
    if (y < base - 3) { p.set(x, y, '#ffe8a0'); p.set(x + 1, y, '#ffe8a060'); }
  }
}

// --- bioluminescent mushrooms -------------------------------------------------------------
// 22 x 24, anchor (11, 22)
function bioCap(L, x, y, h, rx, C, stem) {
  for (let k = 0; k < h; k++) { L.set(x, y - k, stem[k % 3 === 0 ? 2 : 3]); L.set(x + 1, y - k, stem[1]); }
  const cy = y - h;
  eachEllipse(x + 0.5, cy, rx, rx * 0.62, (px, py, dx, dy, d) => {
    if (dy > 0.35) return;
    const Lt = -dx * 0.5 - dy * 0.8 + (hash2(px, py, 2301) - 0.5) * 0.2;
    L.set(px, py, C[d > 0.7 && dx > 0.2 ? 2 : Lt > 0.6 ? 6 : Lt > 0.2 ? 5 : Lt > -0.2 ? 4 : 3]);
  });
  for (let dx = -Math.floor(rx) + 1; dx <= Math.floor(rx); dx++) L.set(x + dx, cy + 1, dx % 2 ? C[4] : C[3]);   // glowing gills
}
function biolumMushroom(p, v) {
  groundShadow(p, 12, 21, 8, 2, '#02000a50', '#02000a80');
  const L = layer(p), stem = ['#1a2028', '#3a4450', '#7a8a96', '#a8bac4'];
  if (v === 0) { bioCap(L, 8, 21, 9, 5, BIO, stem); bioCap(L, 14, 21, 6, 3.6, BIO, stem); bioCap(L, 4, 21, 4, 2.6, BIO, stem); }
  else {
    bioCap(L, 12, 21, 7, 4.5, BIO_V, stem); bioCap(L, 7, 21, 5, 3.2, BIO_V, stem); bioCap(L, 16, 21, 3, 2.4, BIO_V, stem);
    for (const [x, y] of [[10, 9], [13, 8], [6, 13]]) L.set(x, y, BIO_V[6]);
  }
  for (const [x, y] of [[3, 21], [9, 21], [17, 21]]) { L.set(x, y, VM.base); L.set(x + 1, y, VM.hi); }
  outline(L, v ? BIO_V[0] : BIO[0], v ? BIO_V[1] : BIO[1]); p.draw(L);
}

// --- vine curtain ------------------------------------------------------------------------
// 28 x 46, anchor (14, 44). Vines spill from a root mat on the overhang, each with its own
// length, curl and leaf rhythm; glowing bead clusters at some nodes and at the tips. Sway grows
// toward the tips (4 frames).
const VINES = [[3, 30, 0], [7, 19, 2], [10, 38, 1], [14, 25, 3], [17, 34, 0], [21, 17, 2], [24, 28, 1]];
function vineCurtain(p, v, f) {
  const L = layer(p);
  VINES.forEach(([x0, len, ph], i) => {
    let px = x0, prev = x0;
    for (let k = 0; k < len; k++) {
      const t = k / len, y = 3 + k;
      px = Math.round(x0 + SWAY[(f + ph) & 3] * t * t * 2 + Math.sin(k * 0.2 + i * 1.7) * 1.1);
      if (px !== prev) { L.set(prev + (px > prev ? 1 : 0), y, VINE[1]); }               // keep the stroke joined
      L.set(px, y, VINE[(k + i * 3) % 9 === 0 ? 5 : 4]); L.set(px + 1, y, VINE[2]);
      prev = px;
      if (k > 3 && k < len - 3 && hash2(i, k, 2405) < 0.15) {                             // leaf, alternating side
        const sd = (k + i) % 2 ? 1 : -1, lx = sd > 0 ? px + 2 : px - 1;
        L.set(lx, y, VINE[5]); L.set(lx + sd, y + 1, VINE[4]); L.set(lx, y + 1, VINE[3]); L.set(lx + sd, y + 2, VINE[2]);
      }
      if (k > 8 && hash2(i, k, 2407) < 0.05) { L.set(px, y, '#86f6dc'); L.set(px + 1, y, '#3cb4a2'); }   // glowing node
    }
    const by = 3 + len, c = i % 3 === 1 ? ['#dca2ff', '#9a5ad2', '#f4e0ff'] : ['#86f6dc', '#3cb4a2', '#d6fff4'];
    L.set(px, by, c[0]); L.set(px + 1, by, c[1]); L.set(px, by + 1, c[1]); if (len > 25) { L.set(px, by - 1, c[2]); }
  });
  outline(L, '#04120ea0'); p.draw(L);
  const M = layer(p);                                                                       // root mat on the overhang
  for (let x = 1; x < 27; x++) {
    const h = 2 + Math.round(hash2(x, 0, 2401) * 2.4);
    for (let k = 0; k < h; k++) M.set(x, k, k === 0 ? VINE[5] : k === h - 1 ? VINE[1] : (x + k) % 3 ? VINE[3] : VINE[2]);
  }
  outline(M, VINE[0], VINE[1]); p.draw(M);
}

// --- ancient pump ----------------------------------------------------------------------------
// 52 x 62, anchor (26, 58). The old builders' water engine: a rune-carved plinth, two stone
// pillars under a lintel with a leaf-sigil keystone, a bronze pump chamber with a valve wheel,
// a rocker beam on the lintel driving the piston, and a spout pouring into a stone basin.
// v0 broken: verdigris, the rocker beam fallen and split, valve wheel smashed (socket empty),
// a cracked pillar, dark runes, vines, a slow drip. v1 restored: polished bronze, the beam
// rocking, wheel turning, runes glowing, water pouring into the basin (4 frames each).
function stoneBlock(L, x0, y0, x1, y1, C, seed) {
  for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
    const u = (x - x0) / Math.max(1, x1 - x0); let i = y === y0 ? 6 : u < 0.15 ? 5 : u > 0.82 ? 3 : 4;
    if (y === y1) i = 2; if (hash2(x, y, seed) < 0.06) i = Math.max(2, i - 1);
    L.set(x, y, C[i]);
  }
}
function pump(p, v, f) {
  const cx = 26, base = 58, ok = v === 1, B = ok ? BRZ : VERD, RN = ok ? RUNE_ON : RUNE_OFF;
  groundShadow(p, cx + 3, base - 2, 25, 5, '#02000a50', '#02000a80');
  const L = layer(p);
  // plinth with runes on its front face
  stoneBlock(L, 3, base - 11, 48, base - 1, STO, 2501);
  for (let x = 3; x <= 48; x++) { L.set(x, base - 6, STO[2]); L.set(x, base - 5, STO[3]); }
  for (let i = 0; i < 7; i++) {
    const x = 6 + i * 6, y = base - 3;
    L.set(x, y, RN[2]); L.set(x + 1, y - 1, RN[1]); L.set(x + 2, y, RN[2]); L.set(x + 1, y + 1, RN[ok ? 3 : 1]); L.set(x + 1, y, RN[0]);
  }
  // pillars with capitals and carved rune channels
  for (const [x0, x1] of [[6, 11], [40, 45]]) {
    stoneBlock(L, x0, 15, x1, base - 12, STO, 2503 + x0);
    for (let x = x0 - 1; x <= x1 + 1; x++) { L.set(x, 13, STO[6]); L.set(x, 14, STO[4]); L.set(x, base - 12, STO[2]); }
    for (let y = 18; y < base - 14; y += 4) { const rx = (x0 + x1) >> 1; L.set(rx, y, RN[1]); L.set(rx, y + 1, RN[ok ? 2 : 0]); }
  }
  // lintel + keystone sigil
  stoneBlock(L, 3, 8, 48, 12, STO, 2507);
  for (let y = 6; y <= 13; y++) for (let x = cx - 4; x <= cx + 4; x++) L.set(x, y, y === 6 ? STO[6] : x === cx - 4 ? STO[5] : x === cx + 4 ? STO[2] : STO[4]);
  for (const [x, y, c] of [[cx, 8, 3], [cx - 1, 9, 2], [cx + 1, 9, 2], [cx, 9, 2], [cx - 2, 10, 1], [cx + 2, 10, 1], [cx, 10, 2], [cx, 11, 1]]) L.set(x, y, RN[ok ? c : Math.min(c, 1)]);
  // pump chamber: bronze cylinder with bands
  for (let y = 21; y < base - 11; y++) for (let x = cx - 9; x <= cx + 9; x++) {
    const u = (x - (cx - 9)) / 18; let i = u < 0.15 ? 5 : u < 0.4 ? 4 : u < 0.7 ? 3 : u < 0.9 ? 2 : 1;
    if (y === 26 || y === 36 || y === 44) i = Math.min(6, i + 1);
    if (y === 27 || y === 37 || y === 45) i = Math.max(0, i - 2);
    L.set(x, y, B[i]);
  }
  eachEllipse(cx, 21, 9, 3.4, (x, y, dx, dy) => { if (dy < 0.3) L.set(x, y, B[dx + dy < -0.6 ? 5 : dx > 0.4 ? 2 : 4]); });
  // spout + basin on the plinth top (front right)
  for (let x = cx + 9; x <= cx + 13; x++) { L.set(x, 38, B[5]); L.set(x, 39, B[3]); L.set(x, 40, B[1]); }
  L.set(cx + 13, 41, B[2]); L.set(cx + 14, 39, B[4]); L.set(cx + 14, 40, B[2]);
  for (let y = base - 13; y <= base - 9; y++) for (let x = cx + 9; x <= cx + 19; x++) L.set(x, y, y === base - 13 ? STO[6] : x === cx + 9 ? STO[5] : x === cx + 19 ? STO[2] : y === base - 9 ? STO[2] : STO[4]);
  for (let x = cx + 10; x <= cx + 18; x++) L.set(x, base - 12, ok ? WATER[3] : STO[1]);   // basin water / dry bottom
  // valve wheel on the chamber front
  const wx = cx - 2, wy = 32, rot = ok ? f : 0;
  eachEllipse(wx, wy, 6, 6, (x, y, dx, dy, d) => {                                   // recessed socket
    L.set(x, y, d > 0.86 ? B[0] : B[1]);
  });
  eachEllipse(wx, wy, 5.2, 5.2, (x, y, dx, dy, d) => {
    if (d <= 0.6) return;
    if (!ok && dx > 0.2 && dy > -0.3) return;                                          // smashed rim
    L.set(x, y, dx + dy < -0.5 ? B[6] : dx + dy < 0.3 ? B[5] : B[3]);
  });
  for (let k = 0; k < (ok ? 3 : 1); k++) {
    const a = (k / 3) * Math.PI + rot * (Math.PI / 12) + (ok ? 0 : 0.6);
    for (let s2 = -4; s2 <= 4; s2++) L.set(Math.round(wx + Math.cos(a) * s2), Math.round(wy + Math.sin(a) * s2), s2 < 0 ? B[5] : B[4]);
  }
  if (ok) { L.set(wx, wy, B[6]); L.set(wx - 1, wy, B[5]); L.set(wx, wy - 1, B[5]); L.set(wx + 1, wy + 1, B[2]); L.set(wx + 1, wy, B[3]); }
  else { L.set(wx, wy, '#05080a'); L.set(wx - 1, wy, '#05080a'); L.set(wx, wy - 1, '#05080a'); L.set(wx - 1, wy - 1, '#0a0e10'); }
  // rocker beam on a pivot post above the lintel, piston rod into the chamber
  for (let y = 3; y < 7; y++) { L.set(cx - 1, y, STO[5]); L.set(cx, y, STO[4]); L.set(cx + 1, y, STO[3]); }
  if (ok) {
    const d = [-2, 0, 2, 0][f];
    for (const [x, y] of L.line(cx - 20, 3 + d, cx + 20, 3 - d, null)) { L.set(x, y, B[5]); L.set(x, y + 1, B[3]); L.set(x, y + 2, B[1]); }
    const rx = cx - 8, ry = 3 + Math.round(d * 0.6);
    for (let y = ry + 2; y < 19; y++) { L.set(rx, y, B[5]); L.set(rx + 1, y, B[2]); }       // piston rod into the chamber head
    for (let x = rx - 1; x <= rx + 2; x++) { L.set(x, 18, B[4]); L.set(x, 19, B[1]); }      // gland collar
    for (let y = 3 - d; y < 9 - d; y++) for (let x = cx + 17; x <= cx + 21; x++) L.set(x, y, x === cx + 17 ? B[5] : B[3]);   // counterweight
    L.set(cx, 3, B[6]);
  } else {
    for (const [x, y] of L.line(cx - 1, 4, cx - 19, 22, null)) { L.set(x, y, B[4]); L.set(x + 1, y, B[2]); L.set(x, y + 1, B[1]); }   // fallen half, still pinned
    for (const [x, y] of L.line(cx + 8, base - 13, cx + 22, base - 16, null)) { L.set(x, y, B[4]); L.set(x, y + 1, B[1]); }       // broken half on the plinth
    for (let y = base - 19; y < base - 15; y++) for (let x = cx + 18; x <= cx + 22; x++) L.set(x, y, x === cx + 18 ? B[4] : B[2]);
    // crack through the right pillar + chipped lintel corner
    let x = 43; for (let y = 16; y < base - 13; y++) { L.set(x, y, STO[0]); if (y % 4 === 0) x += y % 8 ? -1 : 1; }
    for (const [cx2, cy2] of [[47, 8], [48, 9], [47, 9], [48, 8], [46, 8]]) L.set(cx2, cy2, 0);
    // verdigris streaks + vines from the lintel
    for (const sx of [cx - 6, cx + 3, cx + 7]) for (let y = 22; y < base - 12; y++) if (hash2(sx, y, 2511) < 0.45) L.set(sx + (y % 5 === 0 ? 1 : 0), y, VERD[1]);
    VINES.slice(0, 5).forEach(([x0, len], i) => {
      const xx = 4 + i * 10 + (i % 2) * 3; let px = xx;
      for (let k = 0; k < Math.min(18, len >> 1); k++) { px = xx + Math.round(Math.sin(k * 0.3 + i) * 0.8); L.set(px, 12 + k, k % 4 ? VINE[3] : VINE[5]); if (k % 5 === 3) L.set(px + 1, 12 + k, VINE[4]); }
      L.set(px, 12 + Math.min(18, len >> 1), '#86f6dc');
    });
    const dy = 41 + f * 3; if (dy < base - 12) { L.set(cx + 7, dy, WATER[4]); L.set(cx + 7, dy + 1, WATER[3]); }   // slow drip
  }
  rimLight(L, ok ? STO[6] : STO[5], 2513);
  outline(L, STO[0], STO[1]); p.draw(L);
  if (ok) {
    for (let y = 41; y < base - 12; y++) for (let x = cx + 12; x <= cx + 14; x++) {          // pouring water
      const k = ((y - f * 3 + x * 5) % 6 + 6) % 6; p.set(x, y, x === cx + 14 ? WATER[2] + 'c0' : k < 2 ? WATER[5] : k < 4 ? WATER[4] : WATER[3]);
    }
    for (let i = 0; i < 4; i++) { const st = (f + i) % 4; p.set(cx + 10 + i * 2 + (st & 1), base - 14 - (st >> 1), WATER[5]); }
    if (f % 2 === 0) for (let i = 0; i < 7; i++) p.set(7 + i * 6, base - 4, '#8affc440');   // rune pulse
  }
}

// --- pod plant -------------------------------------------------------------------------
// 24 x 24, anchor (12, 22). Bulbous violet seed pods on curling stalks, seams glowing lime.
function pod(L, x, y, rx, ry) {
  eachEllipse(x, y, rx, ry, (px, py, dx, dy, d) => {
    const Lt = -dx * 0.5 - dy * 0.7 + Math.sqrt(Math.max(0, 1 - d)) * 0.45 + (hash2(px, py, 2601) - 0.5) * 0.2;
    L.set(px, py, POD[d > 0.75 && dx + dy > 0.3 ? 2 : Lt > 0.7 ? 6 : Lt > 0.35 ? 5 : Lt > 0 ? 4 : 3]);
  });
  for (let yy = Math.round(y - ry + 1); yy <= Math.round(y + ry - 1); yy++) L.set(Math.round(x + Math.sin((yy - y) * 0.5) * 0.6), yy, SEAM[(yy & 1) + 1]);   // glowing seam
  L.set(Math.round(x), Math.round(y - ry), SEAM[2]);
}
function podPlant(p, v) {
  groundShadow(p, 13, 21, 9, 2, '#02000a50', '#02000a80');
  const L = layer(p);
  const pods = v ? [[7, 12, 3.5, 4.5, -1], [16, 9, 4, 5.5, 1], [12, 16, 3, 3.6, 0]] : [[11, 9, 4.5, 6, 0], [5, 15, 3, 3.8, -1], [18, 15, 2.6, 3.4, 1]];
  for (const [x, y, , ry, lean] of pods) for (let yy = Math.round(y + ry); yy < 21; yy++) L.set(x + Math.round(lean * (21 - yy) / 8), yy, STALK[3]);
  for (const [x, y, rx, ry] of pods) pod(L, x, y, rx, ry);
  for (const [x, d] of [[3, -1], [20, 1], [9, -1], [15, 1]]) { L.set(x, 20, STALK[4]); L.set(x + d, 19, STALK[5]); L.set(x + d * 2, 19, STALK[4]); }   // leaves
  outline(L, POD[0], POD[1]); p.draw(L);
}

// --- crystals --------------------------------------------------------------------------
// 22 x 26, anchor (11, 24). Faceted prisms (lit left facet, dark right facet, bright edge), a
// glint travels up one crystal per frame (4 frames).
function prism(L, x, base, h, w, lean, C) {
  const tip = base - h;
  for (let y = tip; y <= base; y++) {
    const t = (y - tip) / h, half = Math.max(0.5, Math.min(w / 2, t * w * 1.4)), xc = x + lean * (1 - t);
    for (let xx = Math.round(xc - half); xx <= Math.round(xc + half); xx++) {
      const u = (xx - (xc - half)) / (2 * half + 0.01);
      L.set(xx, y, u < 0.18 ? C[5] : u < 0.5 ? C[4] : u < 0.78 ? C[3] : C[2]);
    }
  }
  L.set(Math.round(x + lean), tip, C[6]);
  return tip;
}
function crystal(p, v, f) {
  groundShadow(p, 12, 23, 8, 2.2, '#02000a50', '#02000a80');
  const L = layer(p), C = v ? GEM_B : GEM;
  const set = v ? [[6, 23, 9, 4, -2], [11, 23, 17, 5, 0], [16, 23, 11, 4, 2], [9, 23, 6, 3, -1]] : [[11, 23, 19, 6, 0], [6, 23, 11, 4, -3], [16, 23, 13, 4, 3], [13, 23, 6, 3, 1]];
  const tips = set.map(([x, b, h, w, lean]) => [x, prism(L, x, b, h, w, lean, C), h, lean]);
  // rocky socket
  for (let x = 3; x < 20; x++) { L.set(x, 23, STO[2]); if (hash2(x, 0, 2701) < 0.5) L.set(x, 22, STO[3]); }
  outline(L, C[0], C[1]); p.draw(L);
  // glint sliding up the tallest crystal's lit edge
  const [gx, gt, gh, gl] = tips[v ? 1 : 0], gy = 23 - Math.round((f + 0.5) / 4 * gh);
  const ex = Math.round(gx + gl * (1 - (gy - gt) / gh) - 1);
  p.set(ex, gy, C[6]); p.set(ex, gy + 1, C[5]);
  if (f === 3) { p.set(gx + gl, gt - 1, '#ffffffc0'); p.set(gx + gl - 1, gt, '#ffffff80'); p.set(gx + gl + 1, gt, '#ffffff80'); }
}

// --- spore cloud (hazard) ---------------------------------------------------------------------
// 40 x 32, anchor (20, 24). A low, slowly churning cloud of luminous spores (translucent lime-
// cyan mist + drifting motes); readable as a hazard without hiding what is underneath.
function sporeCloud(p, v, f) {
  const puffs = [[12, 18, 8], [21, 15, 9], [29, 19, 7], [18, 22, 7], [26, 23, 6]];
  for (let y = 0; y < p.h; y++) for (let x = 0; x < p.w; x++) {
    let m = 0;
    puffs.forEach(([px, py, r], i) => {
      const ox = px + Math.round(Math.sin((f + i) / 4 * TAU) * 1.2), oy = py + Math.round(Math.cos((f + i * 2) / 4 * TAU) * 0.8);
      const d = Math.hypot(x + 0.5 - ox, (y + 0.5 - oy) * 1.3) / r; m = Math.max(m, 1 - d);
    });
    if (m <= 0) continue;
    const n = hash2(x, y, 2801 + f) * 0.25;
    if (m + n > 0.75) p.set(x, y, '#c4ffb064');
    else if (m + n > 0.45) p.set(x, y, '#8ee8a044');
    else if (m + n > 0.2) p.set(x, y, '#5ac8a02a');
  }
  // drifting spore motes (bright), each on its own slow loop
  for (let i = 0; i < 12; i++) {
    const a = (f / 4 + i * 0.37) * TAU, x = Math.round(8 + hash2(i, 0, 2803) * 24 + Math.cos(a) * 2), y = Math.round(9 + hash2(0, i, 2804) * 15 + Math.sin(a) * 1.5 - (f + i) % 4 * 0.5);
    p.set(x, y, i % 3 ? '#e8ffb0' : '#b0fff0'); if (i % 4 === 0) p.set(x + 1, y, '#e8ffb080');
  }
}

// --- glowing lilies (decal on water) ----------------------------------------------------------
// 16 x 16
function lilyPad(L, cx, cy, r, notch) {
  eachEllipse(cx, cy, r, r * 0.8, (x, y, dx, dy, d) => {
    const a = Math.atan2(dy, dx); if (Math.abs(((a - notch + Math.PI * 3) % TAU) - Math.PI) < 0.35 && d > 0.05) return;
    L.set(x, y, d > 0.65 && dx + dy > 0.3 ? PAD[2] : -dx - dy > 0.6 ? PAD[5] : d < 0.25 ? PAD[3] : PAD[4]);
  });
}
function lilyGlow(p, v) {
  const L = layer(p);
  if (v === 0) {
    lilyPad(L, 7, 8, 5, -0.8); lilyPad(L, 12.5, 12.5, 2.6, 1.2);
    const fx = 7, fy = 7;                                                          // luminous lotus
    for (const [dx, dy, c] of [[0, -2, '#d4fff6'], [-1, -1, '#86f6dc'], [1, -1, '#86f6dc'], [-2, 0, '#3cb4a2'], [2, 0, '#3cb4a2'], [0, -1, '#ffffff'], [-1, 0, '#b4fff0'], [1, 0, '#b4fff0'], [0, 0, '#fff4c0']]) L.set(fx + dx, fy + dy, c);
  } else {
    lilyPad(L, 9, 9, 4.5, 2.2); lilyPad(L, 4, 4, 2.4, 0.4);
    for (const [dx, dy, c] of [[0, -2, '#ffd4f4'], [-1, -1, '#ec86cc'], [1, -1, '#ec86cc'], [-2, 0, '#a43484'], [2, 0, '#a43484'], [0, -1, '#fff0fc'], [0, 0, '#ffe890']]) L.set(9 + dx, 8 + dy, c);
    L.set(4, 3, '#86f6dc'); L.set(3, 4, '#3cb4a2');
  }
  outline(L, PAD[0], PAD[1]);
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) if (!opq(L, x, y) && (opq(L, x - 2, y) || opq(L, x, y - 2) || opq(L, x + 2, y)) && !opq(L, x - 1, y) && !opq(L, x, y - 1) && !opq(L, x + 1, y) && hash2(x, y, 2901) < 0.5) p.set(x, y, '#5ad8c450');
  p.draw(L);
}

// --- extras for richer composition ------------------------------------------------------------
// stalagmite_glow: rock spire crusted with glow lichen, 2 variants. 20 x 34, anchor (10, 32)
function stalagmite(p, v) {
  groundShadow(p, 11, 31, 8, 2, '#02000a50', '#02000a80');
  const L = layer(p), h = v ? 22 : 30, w = v ? 6 : 7;
  for (let y = 32 - h; y < 32; y++) {
    const t = (y - (32 - h)) / h, half = 0.6 + t * w + (t > 0.85 ? (t - 0.85) * 18 : 0);
    for (let x = Math.round(10 - half); x <= Math.round(10 + half); x++) {
      const u = (x - (10 - half)) / (2 * half + 0.01); let i = u < 0.2 ? 5 : u < 0.45 ? 4 : u < 0.75 ? 3 : 2;
      if (hash2(x, y >> 1, 3001 + v) < 0.15) i = Math.max(1, i - 1);
      L.set(x, y, STO[i]);
    }
  }
  for (let y = 34 - h; y < 31; y += 3) { const x = 10 + Math.round(Math.sin(y * 0.7 + v) * 2); if (opq(L, x, y)) { L.set(x, y, VM.glow); L.set(x + 1, y, VM.glowDk); } }
  for (let x = 2; x < 19; x++) if (opq(L, x, 30) && hash2(x, 1, 3003) < 0.6) { L.set(x, 30, VM.hi); L.set(x, 29, VM.base); }   // moss skirt
  outline(L, STO[0], STO[1]); p.draw(L);
}
// root_pillar: a colossal root descending from the cavern ceiling into the floor. 36 x 64, anchor (18, 60)
function rootPillar(p, v, f) {
  groundShadow(p, 19, 59, 14, 3.4, '#02000a50', '#02000a80');
  const L = layer(p);
  for (let y = 0; y < 60; y++) {
    const t = y / 60, half = 6 + Math.sin(t * 5) * 1 + (t > 0.8 ? (t - 0.8) * 30 : 0), xc = 18 + Math.sin(t * 3.1) * 3;
    for (let x = Math.round(xc - half); x <= Math.round(xc + half); x++) {
      const u = (x - (xc - half)) / (2 * half); let i = u < 0.2 ? 5 : u < 0.45 ? 4 : u < 0.78 ? 3 : 2;
      if (Math.abs(((x - xc) * 1.5 + y * 0.6) % 7) < 1 && hash2(x, y, 3101) < 0.7) i = Math.max(1, i - 2);   // twisting fibres
      L.set(x, y, BARK[i]);
    }
  }
  for (let y = 4; y < 56; y += 4) { const xc = 18 + Math.sin(y / 60 * 3.1) * 3 + Math.round(Math.sin(y * 0.5) * 3); L.set(Math.round(xc), y, '#3cd0b0'); L.set(Math.round(xc), y + 1, '#2a8e72'); }   // glow veins
  rimLight(L, BARK[5], 3103);
  outline(L, BARK[0], BARK[1]); p.draw(L);
  const V = layer(p);
  for (let i = 0; i < 4; i++) { const x = 9 + i * 6, tx = strand(V, x, 6 + i * 3, 10 + i * 3, [VINE[3], VINE[4], VINE[3]], f, 1, i); V.set(tx, 17 + i * 6, '#86f6dc'); }
  outline(V, VINE[0], VINE[1]); p.draw(V);
}
// glow_grass: small luminous grass tuft that sways. 16 x 14, anchor (8, 13)
function glowGrass(p, v, f) {
  const L = layer(p);
  for (let i = 0; i < 7; i++) {
    const x0 = 3 + i * 1.6, h = 5 + Math.round(hash2(i, v, 3201) * 6), lean = (x0 - 8) * 0.25;
    let x = 0;
    for (let k = 0; k < h; k++) { const t = k / h; x = Math.round(x0 + lean * t + SWAY[(f + i) & 3] * t * t); L.set(x, 12 - k, k < 2 ? VM.sh : t > 0.7 ? VM.tip : VM.hi); }
    if (i % 2 === 0) L.set(x, 12 - h, i % 4 ? '#86f6dc' : '#dca2ff');
  }
  outline(L, VM.ink, VM.dk); p.draw(L);
}

// --- registry: [painter(p, v, f), w, h, ox, oy] ------------------------------------------------
const ART = {
  glow_tree: [glowTree, 60, 76, 30, 72],
  giant_flower: [giantFlower, 40, 52, 20, 50],
  biolum_mushroom: [(p, v) => biolumMushroom(p, v), 22, 24, 11, 22],
  vine_curtain: [vineCurtain, 28, 46, 14, 44],
  ancient_pump: [pump, 52, 62, 26, 58],
  pod_plant: [(p, v) => podPlant(p, v), 24, 24, 12, 22],
  crystal_green: [crystal, 22, 26, 11, 24],
  spore_cloud: [sporeCloud, 40, 32, 20, 24],
  lily_glow: [(p, v) => lilyGlow(p, v), 16, 16, 8, 16],
  stalagmite_glow: [(p, v) => stalagmite(p, v), 20, 34, 10, 32],
  root_pillar: [rootPillar, 36, 64, 18, 60],
  glow_grass: [glowGrass, 16, 14, 8, 13],
};
export const VERDANT_ART = ART;
for (const ids of chunks(Object.keys(ART), 4)) registerBaker('zone:verdant', A => bakeProps(A, ART, DEFS, ids));

// --- ancient pump state -------------------------------------------------------------------------
// Maps place 'ancient_pump' without a variant; show the restored machine (variant 1, with a rune
// light) once flags.pump_restored is set. Runs on every zone build (refreshZone re-travels after
// the pump cinematic) and when the flag is set while the zone is open.
// restored: rune-green glow; broken: only the faint glow of the vine beads, so the landmark
// still reads in the dark shaft before the player has repaired it.
const PUMP_LIGHT = [{ r: 22, color: '#5ad8c4', intensity: 0.3, flicker: 0.08 }, { r: 40, color: '#40ff90', intensity: 0.6, flicker: 0.05 }];
function syncPumps(zone) {
  if (!zone || !zone.props || !zone.lights) return;
  const on = !!(G.state && G.state.flags && G.state.flags.pump_restored);
  for (const pr of zone.props) {
    if (pr.type !== 'ancient_pump') continue;
    const v = pr.opts?.v != null ? pr.opts.v : on ? 1 : 0;
    pr.variant = v; pr.sprite = 'p:ancient_pump:' + v;
    const i = zone.lights.findIndex(l => l.owner === pr && l._pump);
    if (i >= 0) zone.lights.splice(i, 1);
    zone.lights.push({ x: pr.x, y: pr.y - 22, ...PUMP_LIGHT[v ? 1 : 0], owner: pr, _pump: true });
  }
}
events.on('zone:enter', e => syncPumps(e && e.zone));
events.on('flag', e => { if (e && e.name === 'pump_restored') syncPumps(G.zone); });
