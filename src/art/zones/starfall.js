// Starfall props (atlas group 'zone:starfall'): the meteor crater highlands. Charred meteorites
// with fusion crust and still-hot cracks, lavender star crystals that twinkle, rocks floating in
// the strange gravity (bobbing), gravity-well vortices, the ruined observatory with its brass
// telescope, crater rocks, star-dust decals, meteor-glass shards, star lilies, a monolith.
// Baked from the defs in src/data/props/starfall.js (variants x frames), anchored at the feet.
//
// Look: night-blue cosmic palette lit from the top-left; warm accents only where meteorite heat
// or brass shows; violet contact shadows.
import { registerBaker } from '../../render/atlas.js';
import { mix } from '../color.js';
import { hash2, mulberry32 } from '../../core/rng.js';
import DEFS from '../../data/props/starfall.js';
import { TAU, outline, groundShadow, eachEllipse, layer, boulder, shard, twinkle, registerSplit, opq, field } from './deep-kit.js';
import { REG, GLS, STAR, IMP } from '../tiles/starfall.js';

// --- ramps ([0] = outline ... light) ---------------------------------------------------------------
const MET = ['#100a12', '#20161e', '#302228', '#423034', '#56403e', '#6e544c'];      // charred meteorite fusion crust
const HOT = ['#5c1410', '#9a2412', '#d44a12', '#f27d1c', '#ffb53a', '#ffe58a'];
const SC = ['#1d1640', '#35286a', '#5a3fa0', '#8f66d0', '#c9a6f2', '#e8d8ff', '#ffffff'];
const GL = ['#0a0820', '#1e1844', '#2a2258', '#3a3074', '#55489a', '#8ac8e8', '#e8f4ff'];
const RK = [IMP.ink, IMP.sh, IMP.lo, IMP.hi, IMP.li, IMP.warm];
const RG = [REG.ink, REG.sh, REG.lo, REG.base, REG.hi, REG.li];
const STONE = ['#1a1828', '#2c2a40', '#3e3c56', '#52506c', '#686684', '#83809c', '#a29ebb'];
const BRASS = ['#2a1c10', '#4a3418', '#6e5226', '#8e6e34', '#ac8c48', '#ccae6a'];   // aged bronze
const PATINA = '#5e8a7a';
const RKL = ['#16142a', '#2a2844', '#3c3a5a', '#504e70', '#666488', '#807ea2'];
const VOID = ['#04030e', '#0a0820', '#1a1240', '#35286a', '#6a50c0', '#9a80f0', '#60d0e0'];

/** Glowing crack polyline inside mask m. */
function hotCrack(L, m, x, y, n, seed, dir = 1) {
  const rnd = mulberry32(seed);
  for (let k = 0; k < n; k++) {
    if (!m(x, y)) break;
    L.set(x, y, k > 1 && k < n - 2 && rnd() < 0.5 ? HOT[4] : HOT[3]);
    if (m(x + 1, y) && rnd() < 0.5) L.set(x + 1, y, HOT[1]);
    if (rnd() < 0.55) y++; else x += dir; if (rnd() < 0.25) x -= dir;
  }
}
/** Thumbprint pits (regmaglypts) on a meteorite surface. */
function pits(L, m, n, seed, R) {
  const rnd = mulberry32(seed);
  for (let i = 0; i < n; i++) {
    const x = Math.floor(rnd() * L.w), y = Math.floor(rnd() * L.h);
    if (!m(x, y) || !m(x + 1, y + 1) || !m(x - 1, y - 1)) continue;
    L.set(x, y, R[1]); L.set(x - 1, y, R[2]); L.set(x + 1, y + 1, R[4]); L.set(x, y + 1, R[3]);
  }
}

// --- meteor rock (2 variants) ---------------------------------------------------------------------
function meteorRock(p, v) {
  const L = layer(p), by = 21;
  if (v === 1) eachEllipse(13, by - 2, 12, 3.4, (x, y, dx, dy, d) => L.set(x, y, d > 0.7 ? GL[1] : dx + dy < -0.3 ? GL[4] : (x + y) % 7 === 0 ? GL[5] : GL[2]));   // glass skirt
  const m = v === 0 ? boulder(L, 13, 11, 10, 8.5, MET, { seed: 801, facets: 9, outlined: false, floor: by - 1 })
                    : boulder(L, 13, 12, 8, 7, MET, { seed: 803, facets: 7, outlined: false, floor: by - 3 });
  pits(L, m, v ? 10 : 14, 805 + v, MET);
  hotCrack(L, m, v ? 10 : 9, v ? 7 : 5, 10, 807 + v, 1);
  hotCrack(L, m, v ? 16 : 17, v ? 9 : 7, 7, 809 + v, -1);
  // cooling glow on the shaded lower edge
  for (let x = 0; x < L.w; x++) for (let y = by; y > 2; y--) if (m(x, y)) { if (hash2(x, v, 811) < 0.4) L.set(x, y, HOT[0]); break; }
  outline(L, MET[0], MET[1]);
  groundShadow(p, 13, by, 12, 2.2);
  p.draw(L);
}

// --- star crystal (2 variants x 4 frames) --------------------------------------------------------------
const SC_LAYOUT = [
  [[8, 21, 15, 2, 0], [4, 22, 8, 2, -2], [12, 22, 10, 2, 2]],
  [[6, 21, 12, 2, -1], [10, 21, 16, 2, 1], [13, 22, 6, 1, 2], [3, 22, 5, 1, -1]],
];
function starCrystal(p, v, f) {
  const L = layer(p);
  boulder(L, 8, 22, 6.5, 2.4, RG, { seed: 821 + v, facets: 4, outlined: false, floor: 24 });
  const lay = SC_LAYOUT[v];
  for (const [x, by, h, w, lean] of lay) shard(L, x, by, h, w, lean, SC);
  if (f === 1 || f === 2) L.recolor({ [SC[2]]: SC[3] });
  outline(L, SC[0], SC[1]);
  groundShadow(p, 8, 24, 7.5, 1.5);
  p.draw(L);
  const tip = lay[f % lay.length];
  twinkle(p, Math.round(tip[0] + tip[4]), tip[1] - tip[2] - 1, f % 2 ? STAR[1] : STAR[2], f === 2 ? 2 : 1, STAR[3]);
}

// --- floating rock (2 variants x 6 frames bob) ------------------------------------------------------------
const BOB = [0, -1, -2, -2, -1, 0];
function floatingRock(p, v, f) {
  const cx = 11, top = 9 + BOB[f], by = 36;
  // gravity shadow on the ground (fixed) + faint violet aura ring
  groundShadow(p, cx, by - 2, 7 + (BOB[f] < -1 ? 0 : 1), 1.8, '#1a10283a', '#1a102860');
  for (let a = 0; a < 20; a++) { const t = a / 20 * TAU + f * 0.3, x = Math.round(cx + Math.cos(t) * 9), y = Math.round(by - 2 + Math.sin(t) * 2.4); if (a % 3) p.blend(x, y, '#9a80f0', 0.35); }
  const L = layer(p), hw = v ? 7.5 : 8.5;
  // jagged underside: stalactite-like taper of shocked rock (per-column depth)
  for (let x = Math.round(cx - hw); x <= Math.round(cx + hw); x++) {
    const u = (x - cx) / hw, d = Math.round((1 - u * u) * (v ? 9 : 11) + (hash2(x, v, 831) - 0.5) * 4);
    for (let k = 0; k <= d; k++) { const y = top + 6 + k, s = (x - cx + hw) / (2 * hw); L.set(x, y, k === d ? RKL[1] : s < 0.3 ? RKL[3] : s < 0.65 ? RKL[2] : RKL[1]); }
  }
  // rocky top chunk with a lit regolith crust
  boulder(L, cx, top + 5, hw + 0.5, 4.5, RKL, { seed: 833 + v, facets: 6, outlined: false, floor: top + 8 });
  for (let x = Math.round(cx - hw + 2); x <= Math.round(cx + hw - 2); x++) for (let y = top; y < top + 9; y++) if (opq(L, x, y)) { L.set(x, y, hash2(x, y, 835) < 0.5 ? REG.li : REG.hi); if (opq(L, x, y + 1)) L.set(x, y + 1, REG.base); break; }
  for (let k = 0; k < 3; k++) { const y = top + 9 + k * 2; L.set(Math.round(cx - 3 + k * 2), y, RKL[0]); L.set(Math.round(cx - 2 + k * 2), y, RKL[4]); }   // strata
  if (v === 1) { shard(L, cx + 2, top + 2, 7, 1, 1, SC); shard(L, cx - 2, top + 2, 4, 1, -1, SC); }
  else { L.set(cx - 3, top + 1, REG.glit); L.set(cx + 4, top + 2, REG.pale); }
  outline(L, RK[0], RK[1]);
  p.draw(L);
  // orbiting pebbles
  const a = f / 6 * TAU;
  for (const [k, r] of [[0, 11], [2.4, 10]]) { const x = Math.round(cx + Math.cos(a + k) * r), y = Math.round(top + 10 + Math.sin(a + k) * 3); p.set(x, y, RK[4]); p.set(x + 1, y, RK[2]); p.set(x, y + 1, RK[1]); }
}

// --- observatory ruin (lore) ------------------------------------------------------------------------------------
function observatory(p) {
  const L = layer(p), cx = 30, by = 64;
  // round stone base wall (front arc) with courses, cylinder shading, broken on the right
  for (let y = 40; y <= by - 2; y++) for (let x = 5; x <= 55; x++) {
    const u = (x - 5) / 50, arc = 40 + Math.round(Math.pow(Math.abs(u - 0.5) * 2, 2) * -3) + 3;
    const broken = x > 44 && y < 46 + Math.round(Math.abs(Math.sin(x * 1.3)) * 4);
    if (y < arc || broken) continue;
    let c = STONE[u < 0.1 ? 6 : u < 0.3 ? 5 : u < 0.6 ? 4 : u < 0.85 ? 3 : 2];
    const row = (y - 41) % 6, off = Math.floor((y - 41) / 6) % 2 ? 4 : 0;
    if (row === 5) c = STONE[1]; else if ((x + off) % 8 === 0) c = STONE[1]; else if (row === 0) c = STONE[Math.min(6, STONE.indexOf(c) + 1)];
    L.set(x, y, c);
  }
  // arched doorway
  for (let y = 48; y <= by - 2; y++) for (let x = 25; x <= 35; x++) { const r = Math.hypot(x + 0.5 - 30.5, Math.max(0, 53 - y) * 1.2); if (r < 5.6) L.set(x, y, y > 58 ? '#141028' : '#0c0a1e'); }
  for (let x = 25; x <= 35; x++) if (opq(L, x, by - 2)) L.set(x, by - 2, '#2a2648');
  // dome ribs (bronze), the eastern one snapped
  const ribs = [[0.0, 1], [0.5, 1], [1.0, 0.55]];
  for (const [k, len] of ribs) {
    const rx = 23 - k * 9, steps = 60;
    for (let i = 0; i <= steps * len; i++) {
      const t = i / steps * Math.PI, x = Math.round(cx - Math.cos(t) * rx * (1 - k * 0.15) + (k - 0.5) * 6), y = Math.round(42 - Math.sin(t) * 32);
      L.set(x, y, i % 9 < 2 ? PATINA : BRASS[3]); L.set(x + 1, y, BRASS[1]);
      if (i % 12 === 0) L.set(x, y, BRASS[5]);
    }
  }
  for (let x = 8; x <= 52; x++) { const y = 42 - Math.round(Math.sqrt(Math.max(0, 1 - ((x - cx) / 23) ** 2)) * 6); if (x < 44) { L.set(x, y, BRASS[4]); L.set(x, y + 1, BRASS[2]); } }   // ring girder
  // telescope on its mount, aimed at the sky
  for (let y = 30; y <= 41; y++) { L.set(28, y, STONE[5]); L.set(29, y, STONE[4]); L.set(30, y, STONE[2]); }
  for (let x = 25; x <= 33; x++) { L.set(x, 41, STONE[6]); L.set(x, 42, STONE[3]); }
  const tx0 = 22, ty0 = 34, tx1 = 44, ty1 = 14;
  for (const [x, y] of L.line(tx0, ty0, tx1, ty1, null)) for (let j = -1; j <= 1; j++) { const c = j < 0 ? BRASS[5] : j === 0 ? BRASS[3] : BRASS[1]; L.set(x, y + j, c); }
  for (const [x, y] of [[30, 27], [37, 21]]) for (let j = -2; j <= 2; j++) L.set(x, y + j, j < 0 ? BRASS[4] : BRASS[1]);   // bands
  eachEllipse(44.5, 14, 2, 2.6, (x, y, dx, dy, d) => L.set(x, y, d < 0.4 ? GL[5] : d < 0.7 ? GL[3] : BRASS[2]));          // lens
  L.set(44, 12, GL[6]);
  // star chart slab leaning by the wall
  for (let y = 46; y <= by - 2; y++) for (let x = 0; x <= 8; x++) if (x >= Math.round((by - y) * 0.15)) L.set(x, y, x === Math.round((by - y) * 0.15) ? STONE[6] : x === 8 ? STONE[2] : STONE[4]);
  for (const [x, y] of [[3, 49], [5, 51], [4, 54], [6, 56], [3, 58]]) L.set(x, y, STAR[2]);
  for (const [x, y] of [[4, 50], [5, 52], [5, 55]]) L.set(x, y, STAR[0]);
  // rubble
  for (const [x, y, r] of [[47, by - 3, 3], [52, by - 2, 2.4], [40, by - 1, 1.8], [57, by - 3, 2]]) boulder(L, x, y, r, r * 0.7, [STONE[0], STONE[2], STONE[3], STONE[4], STONE[5], STONE[6]], { seed: x * 7 + y, facets: 3, outlined: false });
  outline(L, STONE[0], STONE[1]);
  groundShadow(p, cx, by - 1, 28, 3);
  p.draw(L);
  twinkle(p, 46, 9, STAR[1], 1, STAR[3]);
}

// --- crater rock (2 variants) ---------------------------------------------------------------------------------
function craterRock(p, v) {
  const L = layer(p), by = 14;
  const m = boulder(L, 9, 8, v ? 6.5 : 7.5, v ? 5 : 5.5, RK, { seed: 841 + v, facets: 6, outlined: false, floor: by - 1 });
  const rnd = mulberry32(843 + v);
  for (let i = 0; i < 4; i++) {
    const x = 4 + Math.floor(rnd() * 10), y = 4 + Math.floor(rnd() * 6);
    if (!m(x - 1, y - 1) || !m(x + 2, y + 2)) continue;
    L.set(x, y, RK[1]); L.set(x + 1, y, RK[2]); L.set(x, y - 1, RK[2]); L.set(x + 1, y + 1, RK[5]); L.set(x - 1, y, RK[4]);
  }
  if (v === 0) { L.set(6, 4, REG.glit); }
  outline(L, RK[0], RK[1]);
  groundShadow(p, 9, by, 8, 1.6);
  p.draw(L);
}

// --- gravity well (6 frames: 3 spiral arms turn 20 deg per frame = seamless loop) -------------------------------
function gravityWell(p, v, f) {
  const cx = 17, cy = 11, rx = 15, ry = 7, rot = f * (TAU / 3) / 6;
  for (let y = 0; y < p.h; y++) for (let x = 0; x < p.w; x++) {
    const dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry, r = Math.hypot(dx, dy); if (r > 1) continue;
    const a = Math.atan2(dy, dx), arm = Math.sin(3 * (a + rot) + r * 7.5);
    let c = null, al = 1;
    if (r < 0.16) c = VOID[0];
    else if (r < 0.3) c = arm > 0.2 ? VOID[2] : VOID[1];
    else if (arm > 0.55) c = r < 0.6 ? VOID[5] : VOID[4];
    else if (arm > 0.1) c = VOID[3];
    else if (r < 0.75) { c = VOID[2]; al = 0.75; }
    else { c = VOID[2]; al = 0.35 * (1 - r) / 0.25 + 0.15; }
    if (arm > 0.85 && r > 0.4 && r < 0.7 && hash2(x, y, 851) < 0.5) c = VOID[6];
    if (c) p.blend(x, y, c, al);
  }
  // rim glint + debris orbiting at different radii
  for (const [k, rr, col] of [[0, 0.82, STAR[2]], [2.1, 0.6, REG.li], [4.2, 0.95, STAR[1]]]) {
    const t = -rot * 2 + k, x = Math.round(cx + Math.cos(t) * rx * rr), y = Math.round(cy + Math.sin(t) * ry * rr) - 2;
    p.set(x, y, col); p.set(x + 1, y, REG.lo); p.blend(x, y + 3, '#06051a', 0.4);
  }
}

// --- star dust (decal, 2 variants) -------------------------------------------------------------------------------
function starDust(p, v) {
  const rnd = mulberry32(861 + v);
  for (let i = 0; i < 7; i++) {
    const x = 2 + Math.floor(rnd() * 12), y = 2 + Math.floor(rnd() * 12), k = rnd();
    if (k < 0.2) twinkle(p, x, y, STAR[0], 1, STAR[2]); else p.set(x, y, k < 0.6 ? STAR[1] : STAR[0]);
  }
  p.set(7 + v, 8, STAR[3]);
}

// --- extras --------------------------------------------------------------------------------------------------------
function glassShard(p, v) {
  const L = layer(p);
  const lay = v ? [[6, 20, 14, 2, -2], [11, 20, 10, 2, 2], [9, 21, 5, 1, 0]] : [[8, 20, 17, 3, 1], [4, 21, 8, 2, -2], [13, 21, 6, 1, 2]];
  eachEllipse(8, 20, 7, 2, (x, y, dx, dy, d) => L.set(x, y, d > 0.6 ? REG.sh : REG.lo));
  for (const [x, by, h, w, lean] of lay) shard(L, x, by, h, w, lean, GL);
  outline(L, GL[0], GL[1]);
  groundShadow(p, 8, 21, 7, 1.4);
  p.draw(L);
}
function starLily(p, v, f) {
  const L = layer(p), by = 17, bob = f === 1 || f === 2 ? 1 : 0;
  for (let y = 9; y <= by; y++) { L.set(6, y, y % 3 ? '#3a6a6a' : '#2a4e56'); }
  L.set(7, 13, '#4a8a80'); L.set(8, 12, '#4a8a80'); L.set(5, 14, '#3a6a6a'); L.set(4, 13, '#4a8a80');
  // star-shaped bloom (5 petals)
  for (let k = 0; k < 5; k++) { const t = k / 5 * TAU - Math.PI / 2 + f * 0.08, x = Math.round(6 + Math.cos(t) * 3.5), y = Math.round(6 + bob + Math.sin(t) * 3.2); L.set(x, y, SC[4]); L.set(Math.round(6 + Math.cos(t) * 2), Math.round(6 + bob + Math.sin(t) * 2), SC[3]); }
  L.set(6, 6 + bob, STAR[3]); L.set(5, 6 + bob, SC[5]); L.set(7, 6 + bob, SC[5]); L.set(6, 5 + bob, SC[5]); L.set(6, 7 + bob, SC[3]);
  outline(L, SC[0], SC[1]);
  groundShadow(p, 6, by, 4, 1.2);
  p.draw(L);
  if (f === 3) p.set(9, 2, STAR[2]); else if (f === 0) p.set(2, 4, STAR[1]);
}
function monolith(p) {
  const L = layer(p), by = 46;
  for (let y = 4; y <= by - 3; y++) { const hw = 6 - Math.max(0, 10 - y) * 0.35; for (let x = Math.round(9 - hw); x <= Math.round(9 + hw); x++) { const u = (x - 9 + hw) / (2 * hw); L.set(x, y, STONE[u < 0.18 ? 6 : u < 0.5 ? 5 : u < 0.8 ? 4 : 3]); } }
  eachEllipse(9, by - 2, 8, 2.4, (x, y, dx, dy) => L.set(x, y, dy < 0 ? REG.hi : REG.base));
  // constellation carving (glowing)
  const pts = [[6, 12], [10, 15], [8, 20], [12, 24], [7, 28], [10, 33]];
  for (let i = 0; i < pts.length - 1; i++) for (const [x, y] of L.line(pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1], null)) L.set(x, y, SC[2]);
  for (const [x, y] of pts) { L.set(x, y, STAR[3]); L.set(x + 1, y, SC[4]); }
  outline(L, STONE[0], STONE[1]);
  groundShadow(p, 9, by, 9, 2);
  p.draw(L);
  twinkle(p, 9, 1, STAR[1], 1, STAR[3]);
}

// --- registry: id -> [paint(p, v, f), w, h, ox, oy] ---------------------------------------------------------------
export const ART = {
  meteor_rock: [(p, v) => meteorRock(p, v), 26, 23, 13, 21],
  star_crystal: [(p, v, f) => starCrystal(p, v, f), 16, 25, 8, 24],
  floating_rock: [(p, v, f) => floatingRock(p, v, f), 22, 38, 11, 36],
  observatory_ruin: [p => observatory(p), 60, 66, 30, 64],
  crater_rock: [(p, v) => craterRock(p, v), 18, 15, 9, 14],
  gravity_well: [(p, v, f) => gravityWell(p, v, f), 34, 22, 17, 16],
  star_dust: [(p, v) => starDust(p, v), 16, 16, 8, 16],
  glass_shard: [(p, v) => glassShard(p, v), 16, 23, 8, 22],
  star_lily: [(p, v, f) => starLily(p, v, f), 12, 18, 6, 17],
  astral_monolith: [p => monolith(p), 18, 48, 9, 46],
};
registerSplit(registerBaker, 'zone:starfall', DEFS, ART, 3);
