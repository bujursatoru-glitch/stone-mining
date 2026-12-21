// Starfall terrain set: meteor-crater highlands under a night-blue sky. Lavender-blue regolith
// pocked with craterlets and glitter, black-indigo meteor glass (glassed crater floor) with cyan
// reflections, pale trodden paths, pools of "starwater" (an animated cosmic liquid full of
// twinkling stars), the crater rim cliffs (dark impact basalt with glass seams) and mine rock.
//
// Technique: seamless 16x16 painters (fbm period 16, details inside a 1px margin), weighted
// variants sharing the base noise. Starwater follows the water approach: a static seamless
// nebula base + stars that twinkle inside the tile, with liquid.phase desynchronising tiles.
import { defineTerrain } from '../../world/terrain.js';
import { registerBaker } from '../../render/atlas.js';
import { bakeTerrains } from '../../render/terrain-bake.js';
import { hash2 } from '../../core/rng.js';
import { mix } from '../color.js';
import { T, field, jit, tone, scatter, variants, stonePaint, facePts } from '../zones/deep-kit.js';

// --- palettes -------------------------------------------------------------------------------------
export const REG = { ink: '#121024', dk: '#1e1c38', sh: '#2c2a4a', lo: '#3a3a5c', base: '#4a4a6e', hi: '#5c5c82', li: '#747498', pale: '#9c9cbc', glit: '#e8e0ff' };
export const GLS = { ink: '#0a0820', dk: '#141030', sh: '#1e1844', base: '#2a2258', hi: '#3a3074', li: '#55489a', refl: '#6a8ad0', cyan: '#8ac8e8', spec: '#e8f4ff' };
export const SPTH = { dk: '#3a3654', sh: '#4c4868', lo: '#5a5676', base: '#686482', hi: '#7a7694', li: '#9290aa', peb: '#aeaac4' };
export const SKY = ['#06051a', '#0c0a2a', '#141040', '#1e1856', '#2a2270', '#3a2a80', '#1e4a70'];
export const STAR = ['#8a80d0', '#c9a6f2', '#e8e0ff', '#ffffff', '#ffe8a8'];
export const IMP = { ink: '#0e0c1c', dk: '#1a1830', sh: '#26243e', lo: '#32304c', base: '#403e5c', hi: '#524e70', li: '#6a6688', warm: '#8a7c98' };

function pebble(p, x, y, r, c) {                 // c = [contact, shade, base, light]
  p.set(x, y, c[2]); p.set(x + 1, y, c[1]); p.set(x, y - 1, c[3]);
  if (r > 0.55) { p.set(x + 1, y - 1, c[2]); p.set(x + 2, y, c[1]); }
  p.set(x, y + 1, c[0]); p.set(x + 1, y + 1, c[0]);
}
const RPEB = [REG.sh, REG.lo, REG.li, REG.pale];
/** Small impact craterlet of radius r: raised lit rim top-left, shaded inner top-left wall, lit inner far wall. */
function craterlet(p, cx, cy, r, pal = REG) {
  for (let y = Math.floor(cy - r - 1); y <= Math.ceil(cy + r + 1); y++) for (let x = Math.floor(cx - r - 1); x <= Math.ceil(cx + r + 1); x++) {
    const dx = x + 0.5 - cx, dy = (y + 0.5 - cy) * 1.25, d = Math.hypot(dx, dy), s = (dx + dy) / Math.max(0.01, d);
    if (d > r + 1) continue;
    if (d > r) { p.set(x, y, s < 0 ? pal.li : pal.sh); continue; }          // outer rim
    if (d > r - 1) { p.set(x, y, s < 0 ? pal.dk : pal.hi); continue; }       // inner wall
    p.set(x, y, s < 0 ? pal.sh : pal.lo);                                     // floor
  }
}

// --- regolith -----------------------------------------------------------------------------------
function regolith(p, v, pal = REG, seed = 601) {
  p.paint((x, y) => {
    const n = field(x, y, seed, 4, 2) + jit(x, y, seed + 1, 0.16);
    return tone(n, [0.32, 0.7], [mix(pal.lo, pal.base, 0.4), pal.base, mix(pal.base, pal.hi, 0.55)]);
  });
  p.paint((x, y) => { const h = hash2(x, y, seed + 3); return h < 0.03 ? pal.hi : h > 0.975 ? pal.sh : null; });
  for (const [x, y, r] of scatter([1, 2, 1, 1, 2, 1][v] ?? 1, seed + 11 + v * 7, 5, 2)) pebble(p, x, y, r, RPEB);
  if (v === 1) { const [x, y] = scatter(1, seed + 13, 0, 5)[0]; p.set(x, y, pal.glit); p.set(x + 4, y + 3, pal.li); }
  if (v === 3) { const [x, y] = scatter(1, seed + 15, 0, 6)[0]; craterlet(p, x, y, 3.6, pal); }
  if (v === 4) for (const [x, y] of scatter(2, seed + 17, 5, 3)) { p.set(x, y, pal.glit); p.set(x + 1, y + 1, pal.sh); }   // glitter
  if (v === 5) { const [x, y] = scatter(1, seed + 19, 0, 4)[0]; p.set(x, y, GLS.li); p.set(x + 1, y, GLS.base); p.set(x, y - 1, GLS.cyan); p.set(x + 1, y + 1, pal.sh); }   // bead of meteor glass
}

// --- glassed (meteor glass crater floor) ----------------------------------------------------------
function glassed(p, v) {
  // smooth glass: a calm, low-contrast base (no per-tile streaks - parallel lines read as rain)
  p.paint((x, y) => {
    const n = field(x, y, 621, 3, 2) + jit(x, y, 622, 0.07);
    return tone(n, [0.38, 0.66], [mix(GLS.sh, GLS.base, 0.35), GLS.base, mix(GLS.base, GLS.hi, 0.45)]);
  });
  p.paint((x, y) => { const h = hash2(x, y, 627); return h < 0.004 ? GLS.hi : h > 0.9978 ? GLS.li : null; });
  if (v === 1 || v === 5) {                     // conchoidal ripple: a lit ridge arc with a soft shadow below
    const [cx, cy] = scatter(1, 635 + v, 0, 5)[0], r = v === 1 ? 4.5 : 3.5;
    for (let t = 3.5; t <= 5.9; t += 0.12) {
      const x = Math.round(cx + Math.cos(t) * r), y = Math.round(cy + 2 + Math.sin(t) * r * 0.7);
      if (x < 1 || x > 14 || y < 1 || y > 13) continue;
      p.set(x, y, t < 4.6 ? GLS.li : GLS.hi); p.set(x, y + 1, GLS.sh);
    }
  }
  if (v === 2) for (const [x, y] of scatter(2, 629, 4, 3)) { p.set(x, y, GLS.dk); p.set(x - 1, y - 1, GLS.li); p.set(x + 1, y, GLS.hi); }   // trapped bubbles
  if (v === 3) { const [x, y] = scatter(1, 631, 0, 5)[0]; for (const [i, j] of [[0, 0], [1, 0], [-1, 1], [0, 1], [1, 1], [2, 1], [0, 2], [1, 2]]) p.set(x + i, y + j, j === 0 ? STAR[1] : STAR[0]); p.set(x, y, STAR[3]); }   // starstone fleck
  if (v === 4) { const [x, y] = scatter(1, 633, 0, 5)[0]; p.set(x, y, GLS.spec); p.set(x + 1, y - 1, GLS.refl); p.set(x - 1, y + 1, GLS.li); p.set(x + 2, y - 2, GLS.li); }   // single glint
  if (v === 6) { let x = 3, y = 5; for (let k = 0; k < 9; k++) { p.set(x, y, GLS.dk); p.set(x, y - 1, GLS.li); x++; if (k % 3 === 1) y++; } }   // stress crack
}

// --- path -----------------------------------------------------------------------------------------------
const PPEB = [SPTH.dk, SPTH.sh, SPTH.hi, SPTH.peb];
function path(p, v) {
  p.paint((x, y) => {
    const n = field(x, y, 641, 4, 2) + jit(x, y, 642, 0.14);
    return tone(n, [0.32, 0.7], [mix(SPTH.lo, SPTH.base, 0.5), SPTH.base, mix(SPTH.base, SPTH.hi, 0.6)]);
  });
  p.paint((x, y) => { const h = hash2(x, y, 645); return h < 0.04 ? SPTH.li : h > 0.972 ? SPTH.sh : null; });
  for (const [x, y, r] of scatter([1, 2, 1, 0, 2][v] ?? 1, 651 + v * 9, 5, 2)) pebble(p, x, y, r, PPEB);
  if (v === 2) { const [x, y] = scatter(1, 655, 0, 4)[0]; for (let k = 0; k < 4; k++) { p.set(x + k, y, SPTH.sh); p.set(x + k, y - 1, SPTH.li); } }   // boot scuff
  if (v === 3) for (const [x, y] of scatter(3, 657, 3, 3)) p.set(x, y, REG.glit);
}

// --- starwater (8 frames, per-tile phase) -----------------------------------------------------------------
function skyBase(x, y) {
  const n = field(x, y, 661, 4, 2) + jit(x, y, 662, 0.08);
  const w = Math.abs(field(x, y, 665, 4, 2) - 0.5) + jit(x, y, 666, 0.02);   // thin nebula filaments
  if (w < 0.03) return n > 0.5 ? SKY[5] : SKY[4];
  if (w < 0.055 && n > 0.55) return SKY[6];
  return tone(n, [0.34, 0.66], [SKY[1], SKY[2], SKY[3]]);
}
const FIXED_STARS = [[2, 3], [13, 2], [9, 13], [5, 9], [14, 11]];
const TWINKLES = [[4, 5, 0], [11, 8, 3], [7, 12, 5]];
function starwater(p, f) {
  p.paint((x, y) => skyBase(x, y));
  for (const [x, y] of FIXED_STARS) p.set(x, y, hash2(x, y, 669) < 0.5 ? STAR[0] : STAR[1]);
  for (const [x, y, s] of TWINKLES) {
    const a = (f - s + 8) % 8;
    if (a === 0 || a === 4) p.set(x, y, STAR[1]);
    else if (a === 1 || a === 3) { p.set(x, y, STAR[2]); p.set(x - 1, y, STAR[0]); p.set(x + 1, y, STAR[0]); }
    else if (a === 2) { p.set(x, y, STAR[3]); for (const [i, j] of [[-1, 0], [1, 0], [0, -1], [0, 1]]) p.set(x + i, y + j, STAR[1]); p.set(x - 2, y, STAR[0]); p.set(x + 2, y, STAR[0]); }
  }
  { const a = f % 8; if (a < 5) { p.set(3 + a, 7 + (a >> 1), SKY[5]); p.set(4 + a, 7 + (a >> 1), STAR[0]); } }   // drifting light ripple
}

// --- crater rim cliff ------------------------------------------------------------------------------------
const PLAT = { ...REG, lo: mix(REG.lo, REG.base, 0.6), base: mix(REG.base, REG.hi, 0.35), hi: mix(REG.hi, REG.li, 0.4) };
function cliffTop(p, { v }) {
  p.paint((x, y) => {
    const n = field(x, y, 681, 3, 2) + jit(x, y, 682 + v, 0.16);
    return tone(n, [0.32, 0.72], [PLAT.lo, PLAT.base, PLAT.hi]);
  });
  p.paint((x, y) => hash2(x, y, 683 + v) < 0.03 ? REG.glit : null);
}
const IMP_PALS = [
  [IMP.sh, IMP.base, IMP.hi, IMP.li],
  [IMP.dk, mix(IMP.lo, IMP.base, 0.6), mix(IMP.base, IMP.hi, 0.6), IMP.warm],
  [GLS.dk, GLS.base, GLS.hi, GLS.li],
];
function rimFace(p, { v }) {
  // rows 0..2 cap (engine) | 3..13 shocked basalt boulders with glass seams | 14 AO | 15 base
  stonePaint(p, facePts(v, 691, 11), IMP_PALS, (x, y) => hash2(x, y, 694) < 0.3 ? IMP.dk : IMP.ink, { h: 11, y0: 3, wrapY: false, gap: 0.65, seed: 695 });
  for (let x = 0; x < T; x++) { p.set(x, 13, hash2(x, 4, 697) < 0.6 ? IMP.ink : IMP.dk); }
  if (v === 2) { let x = 5; for (let y = 4; y < 13; y++) { p.set(x, y, GLS.refl); p.set(x + 1, y, GLS.base); if (y % 3 === 0) x++; } p.set(5, 4, GLS.spec); }   // glass seam
  if (v === 3) for (const [x, y] of [[4, 7], [11, 9], [9, 5]]) { p.set(x, y, STAR[2]); p.set(x + 1, y, STAR[0]); p.set(x, y + 1, '#4a3a80'); }   // starstone glints
  if (v === 4) for (const [x, y] of [[3, 8], [12, 6]]) { p.set(x, y, REG.pale); p.set(x + 1, y, REG.li); p.set(x, y + 1, REG.lo); }   // regolith caught in ledges
}

// --- mine floor / wall ------------------------------------------------------------------------------------
const MFL = { dk: '#1c1a32', sh: '#28263e', lo: '#32304c', base: '#3c3a58', hi: '#4a4868', li: '#5e5a7e', pale: '#7c78a0', glit: '#d8d0ff' };
function mineFloor(p, v) { regolith(p, v, MFL, 711); }
function wallTop(p, { v }) {
  p.paint((x, y) => {
    const n = field(x, y, 721, 3, 2) + jit(x, y, 722 + v, 0.16);
    return tone(n, [0.3, 0.74, 0.88], ['#110f22', '#17142c', '#1e1a36', '#262044']);
  });
  p.paint((x, y) => hash2(x, y, 723 + v) < 0.012 ? STAR[0] : null);
}
function wallFace(p, { v }) {
  stonePaint(p, facePts(v, 731, 11), IMP_PALS.slice(0, 2), (x, y) => hash2(x, y, 734) < 0.25 ? IMP.dk : IMP.ink, { h: 11, y0: 3, wrapY: false, gap: 0.6, seed: 735 });
  for (let x = 0; x < T; x++) { if (hash2(x, 3, 736) < 0.5) p.set(x, 12, IMP.ink); p.set(x, 13, hash2(x, 4, 737) < 0.6 ? IMP.ink : IMP.dk); }
  if (v === 2) for (const [x, y] of [[4, 6], [10, 9]]) { p.set(x, y, STAR[1]); p.set(x + 1, y, STAR[0]); p.set(x, y - 1, STAR[3]); p.set(x, y + 1, '#3a2a70'); }   // star crystal glints
  if (v === 3) { let x = 9; for (let y = 4; y < 13; y++) { p.set(x, y, GLS.refl); p.set(x + 1, y, GLS.sh); if (y % 4 === 0) x--; } }
  if (v === 4) for (const [x, y] of [[6, 8], [7, 8], [6, 9]]) p.set(x, y, '#ff9050');                 // ember of a meteorite shard
}

// --- definitions -------------------------------------------------------------------------------------------
const shadow = '#08061852', shadow2 = '#08061826';
export const TERRAINS = [
  defineTerrain({ id: 'starfall.regolith', priority: 10, step: 'sand', dust: REG.li,
    variants: variants([6, 2, 3, 1, 1, 1], (p, v) => regolith(p, v)),
    edge: { depth: 3, jitter: 1.6, rim: REG.sh, rim2: REG.hi, shadow: shadow2 } }),
  defineTerrain({ id: 'starfall.glassed', priority: 15, step: 'stone', dust: GLS.cyan,
    variants: variants([6, 2, 1, 1, 2, 2, 1], glassed),
    edge: { depth: 3, jitter: 1.8, rim: GLS.ink, rim2: GLS.li, shadow } }),
  defineTerrain({ id: 'starfall.path', priority: 22, step: 'dirt', dust: SPTH.li,
    variants: variants([4, 3, 2, 2, 1], path),
    edge: { depth: 3, jitter: 1.5, rim: SPTH.sh, rim2: SPTH.hi, shadow: shadow2 } }),
  defineTerrain({ id: 'starfall.starwater', priority: 0, step: 'water', solid: true,
    light: { r: 34, color: '#b890ff', intensity: 0.5, flicker: 0.05 },
    liquid: { frames: 8, fps: 4, phase: true, shore: { color: '#b8a8f0', width: 2 } },
    variants: [{ paint: (p, { frame }) => starwater(p, frame) }] }),
  defineTerrain({ id: 'starfall.cliff', priority: 40, step: 'stone',
    wall: { faceVariants: 7, rim: REG.pale, rimDark: IMP.ink, base: IMP.ink, sideLight: IMP.hi, sideDark: IMP.ink, capH: 3, top: cliffTop, face: rimFace, shadow: '#060418a0' } }),
  defineTerrain({ id: 'starfall.floor', priority: 10, step: 'stone', dust: MFL.li,
    variants: variants([5, 2, 3, 1, 2, 1], mineFloor),
    edge: { depth: 3, jitter: 1.4, rim: MFL.sh, rim2: MFL.hi, shadow: shadow2 } }),
  defineTerrain({ id: 'starfall.wall', priority: 45, step: 'stone',
    wall: { faceVariants: 8, rim: '#7a74a8', rimDark: IMP.ink, base: IMP.ink, sideLight: IMP.hi, sideDark: IMP.ink, capH: 2, top: wallTop, face: wallFace, shadow: '#060418b0' } }),
];
registerBaker('zone:starfall', A => bakeTerrains(A, TERRAINS));
