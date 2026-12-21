// Emberdeep terrain set: volcanic mine camp under Greenhaven. Charcoal basalt, soft lavender
// ash drifts, trodden red-earth paths, cracked basalt shelves with cooling magma seams, a
// slow-churning lava river (crust plates drifting over molten rock), basalt-column cliffs and
// fractured cave walls.
//
// Technique: every painter is seamless on 16x16 (fbm period 16, details kept inside a 1px
// margin or wrapped). Variants share the base noise; clustered details differ per variant.
// Lava animates as ONE synchronous field (16 frames, 1px/frame drift = exact loop in time and
// space), so neighbouring tiles always join without seams.
import { defineTerrain } from '../../world/terrain.js';
import { registerBaker } from '../../render/atlas.js';
import { bakeTerrains } from '../../render/terrain-bake.js';
import { hash2 } from '../../core/rng.js';
import { mix } from '../color.js';
import { T, field, jit, tone, scatter, variants, cells, stonePaint, facePts } from '../zones/deep-kit.js';

// --- palettes (hue-shifted: shadows lean violet, lights lean warm) -----------------------
export const BAS = { ink: '#170d12', dk: '#25161a', sh: '#341f22', lo: '#432a2a', base: '#533634', hi: '#674641', li: '#7e5a4f', warm: '#9a6e58' };
export const FLR = { dk: '#2c1e22', sh: '#3a2a2c', lo: '#443232', base: '#4f3b38', hi: '#5e4842', li: '#735a4e', grit: '#87705e' };
export const ASH = { dk: '#3a323c', sh: '#4a414a', lo: '#575058', base: '#645c62', hi: '#756c6e', li: '#8b8180', pale: '#a39890' };
export const PTH = { dk: '#3a2620', sh: '#4a3026', lo: '#583c2e', base: '#664836', hi: '#795840', li: '#8f6c4e', peb: '#a0846a' };
export const EMB = { ink: '#3a0c0c', dk: '#5c1410', red: '#9a2412', or: '#d44a12', hot: '#f27d1c', yel: '#ffb53a', wh: '#ffe58a' };
export const LAVA = ['#2a0a0c', '#481210', '#701a12', '#9c2614', '#c83c16', '#ea601c', '#ff8c2a', '#ffbc48', '#ffe58a', '#fff6c8'];
const SULF = ['#6a5a1a', '#a89428', '#d8c640', '#f4e88a'];

// --- shared bits ---------------------------------------------------------------------------
function pebble(p, x, y, r, c) {                 // c = [outline-ish, shade, base, light]
  p.set(x, y, c[2]); p.set(x + 1, y, c[1]); p.set(x, y - 1, c[3]);
  if (r > 0.55) { p.set(x + 1, y - 1, c[2]); p.set(x + 2, y, c[1]); p.set(x + 2, y + 1, c[0]); }
  p.set(x, y + 1, c[0]); p.set(x + 1, y + 1, c[0]);
}
function ember(p, x, y, big) {                   // glowing cinder: hot core, red halo, dark contact
  p.set(x, y, big ? EMB.yel : EMB.hot); p.set(x + 1, y, EMB.red); p.set(x, y + 1, EMB.dk);
  if (big) { p.set(x - 1, y, EMB.or); p.set(x, y - 1, EMB.or); p.set(x + 1, y + 1, EMB.ink); }
}
function crackLine(p, x, y, n, c, seed, glow) {
  for (let k = 0; k < n; k++) {
    p.set(x, y, c); if (glow && k > 0 && k < n - 1 && hash2(x, y, seed) < 0.55) p.set(x, y, glow);
    if (hash2(k, seed, 3) < 0.5) x += hash2(k, seed, 4) < 0.5 ? 1 : -1; else y++;
    x = Math.max(1, Math.min(14, x)); if (y > 14) break;
  }
}

// --- floor (packed cave floor) ------------------------------------------------------------------
const FPEB = [FLR.dk, FLR.sh, FLR.hi, FLR.li];
function floor(p, v, pal = FLR, seed = 11) {
  p.paint((x, y) => {
    const n = field(x, y, seed, 4, 2) + jit(x, y, seed + 1, 0.16);
    return tone(n, [0.32, 0.7], [mix(pal.lo, pal.base, 0.4), pal.base, mix(pal.base, pal.hi, 0.5)]);
  });
  p.paint((x, y) => { const h = hash2(x, y, seed + 8); return h < 0.035 ? pal.hi : h > 0.972 ? pal.sh : null; });
  for (const [x, y, r] of scatter([1, 2, 1, 2, 1, 1][v] ?? 1, seed + 21 + v * 7, 5, 2)) { pebble(p, x, y, r, FPEB); if (r > 0.5) pebble(p, x + 2, y + 1, 0.2, FPEB); }
  if (v === 1) for (const [x, y] of scatter(3, seed + 31, 3, 3)) { p.set(x, y, pal.grit); p.set(x + 1, y + 1, pal.dk); }
  if (v === 2) { const [x, y] = scatter(1, seed + 33, 0, 4)[0]; crackLine(p, x, Math.min(y, 7), 7, pal.dk, seed + 34); }
  if (v === 3) { const [x, y] = scatter(1, seed + 35, 0, 4)[0]; ember(p, x, y, false); p.set(x + 3, y + 2, BAS.lo); p.set(x - 2, y + 3, BAS.sh); }   // lone cinder
  if (v === 4) { const [x, y] = scatter(1, seed + 37, 0, 4)[0]; for (let i = -2; i <= 2; i++) for (let j = -1; j <= 1; j++) if (Math.abs(i) + Math.abs(j) < 3 && hash2(x + i, y + j, 38) < 0.7) p.set(x + i, y + j, mix(pal.lo, '#1a1014', 0.45)); }   // scorch
  if (v === 5) for (const [x, y] of scatter(3, seed + 39, 3, 3)) { p.set(x, y, BAS.hi); p.set(x + 1, y, BAS.lo); p.set(x, y + 1, pal.dk); }   // basalt grit
}

// --- ash drifts ---------------------------------------------------------------------------------
function ash(p, v) {
  p.paint((x, y) => {
    const n = field(x, y, 41, 4, 2) + jit(x, y, 42, 0.14);
    return tone(n, [0.32, 0.7], [mix(ASH.lo, ASH.base, 0.4), ASH.base, mix(ASH.base, ASH.hi, 0.55)]);
  });
  p.paint((x, y) => { const h = hash2(x, y, 43); return h < 0.03 ? ASH.li : h > 0.975 ? ASH.dk : null; });
  // wind ripples: short soft arcs, lit crest over a shaded trough
  for (const [x, y] of scatter([1, 0, 1, 0, 1][v] ?? 0, 51 + v * 5, 6, 3)) {
    for (let k = 0; k < 7; k++) { const yy = y + (k < 2 ? 1 : k > 4 ? -1 : 0); p.set(x + k - 3, yy, ASH.hi); if (k % 2) p.set(x + k - 3, yy + 1, ASH.lo); }
  }
  for (const [x, y] of scatter([1, 2, 0, 1, 1][v] ?? 1, 57 + v * 3, 4, 2)) { p.set(x, y, BAS.sh); p.set(x + 1, y, BAS.lo); p.set(x, y + 1, ASH.dk); }   // cinders
  if (v === 2 || v === 4) for (const [x, y, r] of scatter(v === 2 ? 2 : 1, 61 + v, 6, 3)) ember(p, x, y, r > 0.5);
  if (v === 3) { const [x, y] = scatter(1, 63, 0, 4)[0]; p.set(x, y, ASH.pale); p.set(x + 1, y, ASH.li); p.set(x - 1, y + 1, ASH.li); p.set(x, y + 1, ASH.hi); p.set(x + 2, y + 1, ASH.lo); }   // soft heap
}

// --- bare basalt shelves (rock) ------------------------------------------------------------------
const ROCK_PALS = [
  [BAS.lo, BAS.base, BAS.hi, BAS.li],
  [BAS.sh, mix(BAS.lo, BAS.base, 0.5), mix(BAS.base, BAS.hi, 0.5), BAS.hi],
  [mix(BAS.lo, ASH.sh, 0.3), mix(BAS.base, ASH.lo, 0.3), mix(BAS.hi, ASH.base, 0.3), mix(BAS.li, ASH.hi, 0.3)],
];
function rock(p, v) {
  const pts = [];
  for (let j = 0; j < 2; j++) for (let i = 0; i < 2; i++) {
    const s = i === 1 && j === 1 ? 81 + v * 17 : 81;
    pts.push([(i + 0.2 + 0.6 * hash2(i, j, s)) * 8, (j + 0.2 + 0.6 * hash2(j, i, s + 1)) * 8, 0.85 + 0.3 * hash2(i, j, s + 2)]);
  }
  pts.push([4 + 8 * hash2(v, 1, 87), 4 + 8 * hash2(1, v, 88), 0.7]);
  const glow = v === 2 || v === 5;
  const J = stonePaint(p, pts, ROCK_PALS, (x, y) => glow && hash2(x, y, 89) < 0.45 ? (hash2(y, x, 90) < 0.35 ? EMB.or : EMB.red) : hash2(x, y, 91) < 0.3 ? BAS.sh : BAS.dk, { gap: 0.5, seed: 93 });
  // fine pitting on the plates
  p.paint((x, y) => !J(x, y) && hash2(x, y, 95 + v) < 0.06 ? BAS.sh : null);
  if (v === 3) for (const [x, y] of scatter(2, 97, 4, 3)) if (!J(x, y)) { p.set(x, y, ASH.hi); p.set(x + 1, y, ASH.base); }   // ash caught in pits
  if (v === 4) { const [x, y] = scatter(1, 99, 0, 4)[0]; if (!J(x, y)) { p.set(x, y, SULF[2]); p.set(x + 1, y, SULF[1]); p.set(x, y - 1, SULF[3]); } }
}

// --- trodden path ----------------------------------------------------------------------------------
const PPEB = [PTH.dk, PTH.sh, PTH.hi, PTH.peb];
function path(p, v) {
  p.paint((x, y) => {
    const n = field(x, y, 121, 4, 2) + jit(x, y, 122, 0.14);
    return tone(n, [0.32, 0.7], [mix(PTH.lo, PTH.base, 0.5), PTH.base, mix(PTH.base, PTH.hi, 0.6)]);
  });
  p.paint((x, y) => { const h = hash2(x, y, 125); return h < 0.04 ? PTH.li : h > 0.97 ? PTH.sh : null; });
  for (const [x, y, r] of scatter([1, 2, 1, 2, 0][v] ?? 1, 131 + v * 9, 5, 2)) pebble(p, x, y, r, PPEB);
  if (v === 2) { const [x, y] = scatter(1, 135, 0, 4)[0]; for (let k = 0; k < 4; k++) { p.set(x + k, y, PTH.sh); p.set(x + k, y - 1, PTH.hi); } }   // boot scuff
  if (v === 3) { const [x, y] = scatter(1, 137, 0, 4)[0]; p.set(x, y, BAS.lo); p.set(x + 1, y, BAS.base); p.set(x + 2, y, BAS.lo); p.set(x, y - 1, BAS.hi); p.set(x + 1, y - 1, BAS.li); p.set(x + 1, y + 1, PTH.dk); p.set(x + 2, y + 1, PTH.dk); }   // flat stone
  if (v === 4) for (const [x, y] of scatter(3, 139, 3, 3)) { p.set(x, y, ASH.base); p.set(x + 1, y, ASH.lo); }   // ash blown onto the path
}

// --- lava (8 frames, per-tile phase) -------------------------------------------------------------
// Like Greenhaven water: a static seamless molten base (identical in every frame, so tile borders
// never change) + life animated only inside the tile (bubbles swelling and popping, sliding sheen,
// drifting crust flecks). liquid.phase gives every tile its own frame offset, so the river churns
// out of sync instead of pulsing as one 16px lattice.
function lavaBase(x, y) {
  // deliberately calm: the base repeats every 16px, so any distinctive shape here becomes a lattice.
  const n = field(x, y, 151, 3, 2) + jit(x, y, 152, 0.05);
  return tone(n, [0.4, 0.63], [mix(LAVA[5], LAVA[6], 0.5), LAVA[6], mix(LAVA[6], LAVA[7], 0.35)]);
}
const BUB = [[4, 5, 0], [11, 10, 2], [10, 4, 5], [5, 11, 6]];           // [x, y, start frame]
function lava(p, f) {
  p.paint((x, y) => lavaBase(x, y));
  // one cooling crust raft drifting diagonally; with per-tile phase every tile shows it elsewhere
  { const k = f, x = 2 + k, y = 3 + ((k * 3) >> 2);
    const raft = [[0, 0, 3], [1, 0, 4], [2, 0, 4], [-1, 1, 3], [0, 1, 2], [1, 1, 3], [2, 1, 4], [0, 2, 4], [1, 2, 4]];
    const life = [0, 1, 2, 2, 2, 1, 0, -1][k];                       // forms, drifts, melts, gone
    if (life >= 0) for (const [i, j, c] of raft) if (life === 2 || (life === 1 ? c > 2 : (i === 1 && j < 2))) p.set(x + i, y + j, LAVA[life === 0 ? 5 : c]);
    if (life === 2) { p.set(x, y - 1, LAVA[7]); p.set(x + 3, y + 1, LAVA[7]); } }
  for (const [x, y, s] of BUB) {
    const a = (f - s + 8) % 8;                                        // 0 seed, 1-2 swell, 3 pop, 4+ gone
    if (a === 0) { p.set(x, y, LAVA[7]); }
    else if (a === 1) { p.set(x, y, LAVA[9]); p.set(x - 1, y, LAVA[7]); p.set(x + 1, y, LAVA[6]); p.set(x, y - 1, LAVA[8]); p.set(x, y + 1, LAVA[5]); }
    else if (a === 2) {
      for (const [i, j] of [[-1, -1], [0, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [0, 1], [1, 1]]) p.set(x + i, y + j, j > 0 || i > 0 ? LAVA[5] : LAVA[8]);
      p.set(x, y, LAVA[9]); p.set(x - 1, y - 1, LAVA[9]); p.set(x + 1, y + 2, LAVA[4]); p.set(x, y + 2, LAVA[4]);
    } else if (a === 3) {
      p.set(x, y, LAVA[4]); p.set(x - 2, y - 1, LAVA[9]); p.set(x + 2, y - 1, LAVA[8]); p.set(x - 1, y + 1, LAVA[8]); p.set(x + 1, y - 2, LAVA[9]);
    } else if (a === 4) { p.set(x, y, LAVA[5]); }
  }
  // sheen glint gliding diagonally (no fixed rows)
  { const a = f % 8; if (a < 5) { const x = 8 + a, y = 13 - a; p.set(x, y, LAVA[9]); p.set(x + 1, y, LAVA[8]); p.set(x - 1, y + 1, LAVA[7]); } }
}

// --- cliff (raised basalt ledge, columnar face) ----------------------------------------------------
function cliffTop(p, { v }) {
  p.paint((x, y) => {
    const n = field(x, y, 171, 3, 2) + jit(x, y, 172 + v, 0.16);
    const dust = hash2(x, y, 175 + v) < 0.14;
    if (dust) return n > 0.5 ? ASH.lo : mix(ASH.lo, BAS.base, 0.5);
    return tone(n, [0.3, 0.72], [mix(BAS.lo, BAS.base, 0.5), BAS.base, mix(BAS.base, BAS.hi, 0.6)]);
  });
}
// columns: x boundaries per variant (0 shared, so faces tile in x)
const COLS = [[0, 4, 8, 12], [0, 3, 7, 11, 14], [0, 5, 9, 13], [0, 4, 7, 11], [0, 3, 8, 12], [0, 5, 10, 13]];
function cliffFace(p, { v }) {
  // rows 0..2 cap (engine) | 3..13 basalt columns | 14 AO | 15 base
  const bs = COLS[v % COLS.length].concat([16]);
  for (let c = 0; c < bs.length - 1; c++) {
    const x0 = bs[c], x1 = bs[c + 1] - 1, w = x1 - x0 + 1;
    const joint = 6 + Math.floor(hash2(c, v, 181) * 5), tint = hash2(c, v, 183);
    for (let y = 3; y < 14; y++) for (let x = x0; x <= x1; x++) {
      const u = (x - x0) / Math.max(1, w - 1);
      let col = x === x0 ? BAS.li : x === x1 ? BAS.ink : u < 0.35 ? BAS.hi : u < 0.75 ? BAS.base : BAS.lo;
      if (tint > 0.66 && col !== BAS.ink) col = mix(col, ASH.base, 0.18);
      if (y === joint) col = x === x1 ? BAS.ink : BAS.dk;
      else if (y === joint - 1 && x !== x1) col = mix(col, BAS.warm, 0.35);
      else if (y === 3 && x !== x1) col = mix(BAS.li, ASH.hi, 0.4);                                   // column caps under the rim
      if (col !== BAS.ink && hash2(x, y, 185 + v) < 0.07) col = BAS.sh;
      p.set(x, y, col);
    }
  }
  if (v === 3) { for (let y = 9; y < 14; y++) if (hash2(y, 3, 189) < 0.8) p.set(bs[2] - 1, y, y > 11 ? EMB.or : EMB.red); p.set(bs[2] - 1, 13, EMB.yel); }   // magma seep in a joint
  if (v === 5) for (const [x, y] of [[bs[1] + 1, 8], [bs[1] + 2, 8], [bs[1] + 1, 9]]) p.set(x, y, SULF[2]);
}

// --- cave wall --------------------------------------------------------------------------------------
const CAVE = { ink: BAS.ink, top: '#1e1418', top2: '#251a1e', topHi: '#302226', ash: '#3a3036' };
function caveTop(p, { v }) {
  p.paint((x, y) => {
    const n = field(x, y, 201, 3, 2) + jit(x, y, 202 + v, 0.16);
    return tone(n, [0.3, 0.74, 0.86], [CAVE.top, CAVE.top2, CAVE.topHi, CAVE.ash]);
  });
}
const CAVE_PALS = [
  [BAS.sh, BAS.base, BAS.hi, BAS.li],
  [BAS.dk, mix(BAS.lo, BAS.base, 0.6), mix(BAS.base, BAS.hi, 0.6), BAS.warm],
  ['#2a1c22', '#3e2c30', '#523c3c', '#6a5048'],
];
function caveFace(p, { v }) {
  // rows 0-1 cap (engine) | 2..13 fractured basalt | 14 AO | 15 base
  stonePaint(p, facePts(v, 211, 11), CAVE_PALS, (x, y) => hash2(x, y, 214) < 0.25 ? BAS.dk : BAS.ink, { h: 11, y0: 3, wrapY: false, gap: 0.6, seed: 215 });
  for (let x = 0; x < T; x++) { if (hash2(x, 3, 216) < 0.5) p.set(x, 12, BAS.ink); p.set(x, 13, hash2(x, 4, 217) < 0.6 ? BAS.ink : BAS.dk); }
  if (v === 2) {                                                  // glowing magma vein down the face
    let x = 5 + Math.floor(hash2(v, 2, 218) * 6);
    for (let y = 4; y < 14; y++) { p.set(x, y, y > 9 ? EMB.or : EMB.red); if (y % 3 === 1) p.set(x + 1, y, EMB.dk); if (hash2(y, x, 219) < 0.4) x += hash2(x, y, 220) < 0.5 ? 1 : -1; }
    p.set(x, 12, EMB.yel); p.set(x, 13, EMB.hot);
  }
  if (v === 3) for (const [x, y] of [[4, 8], [11, 6]]) { p.set(x, y, '#ff6a6a'); p.set(x + 1, y, '#c02838'); p.set(x, y + 1, '#7a1424'); p.set(x, y - 1, '#ffc0b0'); }   // red crystal glints
  if (v === 4) for (let x = 5; x < 10; x++) { p.set(x, 9 + (x % 3 === 0 ? 1 : 0), SULF[1]); if (x % 2) p.set(x, 8, SULF[2]); }   // short sulfur seam
  if (v === 5) { for (let y = 3; y < 14; y++) { p.set(6, y, '#4a2c1c'); p.set(7, y, '#7a4e2e'); p.set(8, y, '#5a3a24'); p.set(9, y, '#2e1a12'); } p.set(7, 5, '#b08458'); p.set(7, 11, '#b08458'); }   // old timber prop
}

// --- definitions ---------------------------------------------------------------------------------------
const shadow = '#12081450', shadow2 = '#12081424';
export const TERRAINS = [
  defineTerrain({ id: 'emberdeep.floor', priority: 10, step: 'stone', dust: FLR.li,
    variants: variants([4, 3, 2, 1, 1, 2], (p, v) => floor(p, v)),
    edge: { depth: 3, jitter: 1.4, rim: FLR.sh, rim2: FLR.hi, shadow: shadow2 } }),
  defineTerrain({ id: 'emberdeep.ash', priority: 14, step: 'sand', dust: ASH.li,
    variants: variants([4, 3, 2, 2, 1], ash),
    edge: { depth: 4, jitter: 2.2, rim: ASH.sh, rim2: ASH.hi, shadow: shadow2 } }),
  defineTerrain({ id: 'emberdeep.rock', priority: 18, step: 'stone', dust: BAS.hi,
    variants: variants([4, 3, 1, 2, 1, 1], rock),
    edge: { depth: 3, jitter: 1.6, rim: BAS.dk, rim2: BAS.li, shadow, shadow2 } }),
  defineTerrain({ id: 'emberdeep.path', priority: 22, step: 'dirt', dust: PTH.li,
    variants: variants([4, 3, 2, 2, 1], path),
    edge: { depth: 3, jitter: 1.5, rim: PTH.sh, rim2: PTH.hi, shadow: shadow2 } }),
  defineTerrain({ id: 'emberdeep.lava', priority: 0, step: 'stone', solid: true, hazard: 'lava',
    light: { r: 46, color: '#ff6a24', intensity: 0.85, flicker: 0.12 },
    liquid: { frames: 8, fps: 5, phase: true, shore: { color: '#ffc04a', width: 2 } },
    variants: [{ paint: (p, { frame }) => lava(p, frame) }] }),
  defineTerrain({ id: 'emberdeep.cliff', priority: 40, step: 'stone',
    wall: { faceVariants: 6, rim: BAS.warm, rimDark: BAS.ink, base: BAS.ink, sideLight: BAS.hi, sideDark: BAS.ink, capH: 3, top: cliffTop, face: cliffFace, shadow: '#0c040ab0' } }),
  defineTerrain({ id: 'emberdeep.wall', priority: 45, step: 'stone',
    wall: { faceVariants: 9, rim: '#8a5a48', rimDark: BAS.ink, base: BAS.ink, sideLight: BAS.hi, sideDark: BAS.ink, capH: 2, top: caveTop, face: caveFace, shadow: '#0c040ab0' } }),
];
registerBaker('zone:emberdeep', A => bakeTerrains(A, TERRAINS));
