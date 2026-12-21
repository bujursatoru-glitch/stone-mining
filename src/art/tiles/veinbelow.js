// The Vein Below terrain set: an ancient city carved into violet bedrock under Emberdeep.
// Monumental staggered paving with teal-inlaid runes, rubble of fallen slabs, bedrock floors
// split by glowing magenta veins, a bottomless abyss (dark, liquid-like void with drifting motes)
// and walls of huge carved ashlar blocks.
//
// Technique: seamless 16x16 painters (fbm period 16, details inside a 1px margin), several
// weighted variants per terrain sharing the base noise. Veins are ridge lines of ONE periodic
// field (seamless across vein tiles); the paving keeps its joints off the tile border except the
// shared course lines, so slabs read as large stones rather than a 16px grid.
import { defineTerrain } from '../../world/terrain.js';
import { registerBaker } from '../../render/atlas.js';
import { bakeTerrains } from '../../render/terrain-bake.js';
import { hash2 } from '../../core/rng.js';
import { mix } from '../color.js';
import { T, field, jit, tone, scatter, variants, cells, stonePaint, mulberry32 } from '../zones/deep-kit.js';

// --- palettes ----------------------------------------------------------------------------
export const STN = { ink: '#120a18', dk: '#1e1426', sh: '#2a1e34', lo: '#362840', base: '#43344e', hi: '#54445e', li: '#6a5874', pale: '#86749a' };
export const SLAB = { joint: '#150d1c', dk: '#2c2238', sh: '#3a2e48', base: '#4a3d58', hi: '#5a4c68', li: '#6e5e7c', pale: '#8a7a96' };
export const TEAL = ['#0e2a30', '#164a4e', '#1e706c', '#2ea094', '#58d0bc', '#a6f4e0'];
export const VEIN = ['#3a0a2a', '#6a1444', '#a82060', '#e03a80', '#ff6aa8', '#ffb0d0', '#fff0f6'];
export const ABY = ['#040208', '#08040e', '#0e0818', '#160c24', '#201232', '#2e1a46'];

function pebble(p, x, y, r, c) {                  // c = [contact, shade, base, light]
  p.set(x, y, c[2]); p.set(x + 1, y, c[1]); p.set(x, y - 1, c[3]);
  if (r > 0.55) { p.set(x + 1, y - 1, c[2]); p.set(x + 2, y, c[1]); }
  p.set(x, y + 1, c[0]); p.set(x + 1, y + 1, c[0]);
}
const PEB = [STN.dk, STN.lo, STN.hi, STN.li];
function grit(p, x, y) { p.set(x, y, VEIN[4]); p.set(x + 1, y, VEIN[2]); p.set(x, y + 1, STN.dk); }   // crystal grit glint

// --- floor (natural bedrock) ---------------------------------------------------------------------
function floor(p, v) {
  p.paint((x, y) => {
    const n = field(x, y, 301, 4, 2) + jit(x, y, 302, 0.16);
    return tone(n, [0.32, 0.7], [mix(STN.lo, STN.base, 0.4), STN.base, mix(STN.base, STN.hi, 0.5)]);
  });
  p.paint((x, y) => { const h = hash2(x, y, 303); return h < 0.035 ? STN.hi : h > 0.972 ? STN.sh : null; });
  for (const [x, y, r] of scatter([1, 2, 1, 2, 1, 1][v] ?? 1, 311 + v * 7, 5, 2)) pebble(p, x, y, r, PEB);
  if (v === 2) { let [x, y] = scatter(1, 315, 0, 4)[0]; y = Math.min(y, 8); for (let k = 0; k < 6; k++) { p.set(x, y, STN.sh); if (k % 2) x += hash2(k, v, 316) < 0.5 ? 1 : -1; y++; } }
  if (v === 3) for (const [x, y] of scatter(3, 317, 3, 3)) { p.set(x, y, STN.li); p.set(x + 1, y + 1, STN.sh); }
  if (v === 4) { const [x, y] = scatter(1, 319, 0, 5)[0]; p.set(x, y, STN.pale); p.set(x + 1, y, STN.li); p.set(x, y + 1, STN.dk); }   // quartz fleck
  if (v === 5) { const [x, y] = scatter(1, 321, 0, 4)[0]; for (let i = -2; i <= 2; i++) p.set(x + i, y + (i === 2 ? 1 : 0), STN.lo); p.set(x - 1, y - 1, STN.li); }   // worn groove
}

// --- rubble (fallen slab fragments) ---------------------------------------------------------------
function chunk(p, x, y, w, h, r) {
  for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
    if ((i === 0 && j === 0 && r > 0.5) || (i === w - 1 && j === h - 1 && r < 0.5)) continue;
    p.set(x + i, y + j, j === 0 ? SLAB.li : i === 0 ? SLAB.hi : i === w - 1 || j === h - 1 ? SLAB.sh : SLAB.base);
  }
  for (let i = 0; i < w; i++) p.set(x + i, y + h, STN.dk);
  p.set(x + w, y + h - 1, STN.dk);
}
function rubble(p, v) {
  floor(p, 0);
  p.paint((x, y) => hash2(x, y, 331 + v) < 0.12 ? (hash2(y, x, 332) < 0.5 ? STN.hi : STN.sh) : null);   // gravel
  const pts = scatter([3, 2, 3, 2][v] ?? 2, 333 + v * 11, 6, 2);
  for (const [x, y, r] of pts) chunk(p, Math.min(x, 11), Math.min(y, 11), 3 + Math.floor(r * 3), 2 + Math.floor(hash2(x, y, 335) * 2), r);
  if (v === 2) { const [x, y] = scatter(1, 337, 0, 4)[0]; grit(p, x, y); }
  if (v === 3) { const [x, y] = scatter(1, 339, 0, 5)[0]; p.set(x, y, TEAL[2]); p.set(x + 1, y, TEAL[3]); p.set(x + 2, y, TEAL[2]); }   // shard of inlay
}

// --- vein (bedrock split by glowing magenta veins) ------------------------------------------------
// Dark, magenta-stained bedrock. The glowing fissures are variant features (random-walk cracks of
// different length/heading, each fully inside its tile), never part of the shared base: a bright
// network repeated every 16px reads as a lattice, while randomly picked variants scatter naturally.
const D8 = [[1, 0], [1, 1], [0, 1], [-1, 1], [-1, 0], [-1, -1], [0, -1], [1, -1]];
function walk(rnd, x, y, d, len) {
  const pts = [];
  for (let i = 0; i < len; i++) {
    pts.push([x, y]);
    if (rnd() < 0.32) d = (d + (rnd() < 0.5 ? 1 : 7)) & 7;
    const nx = x + D8[d][0], ny = y + D8[d][1];
    if (nx < 1 || nx > 14 || ny < 1 || ny > 14) break;
    x = nx; y = ny;
  }
  return pts;
}
function veinCrack(p, seed, len, branch) {
  const rnd = mulberry32(seed);
  const x0 = 3 + Math.floor(rnd() * 10), y0 = 3 + Math.floor(rnd() * 10), d0 = Math.floor(rnd() * 8);
  const a = walk(rnd, x0, y0, d0, len >> 1), b = walk(rnd, x0, y0, (d0 + 4) & 7, len - (len >> 1));
  const main = [...a.reverse(), ...b.slice(1)];
  const br = branch && main.length > 5 ? walk(rnd, ...main[main.length >> 1], (d0 + 2 + (rnd() < 0.5 ? 0 : 4)) & 7, branch).slice(1) : [];
  const key = new Set([...main, ...br].map(([x, y]) => y * 16 + x));
  for (const [x, y] of [...main, ...br]) for (const [i, j] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
    const k = (y + j) * 16 + x + i; if (!key.has(k) && x + i >= 0 && x + i < T && y + j >= 0 && y + j < T) p.set(x + i, y + j, VEIN[0]);
  }
  main.forEach(([x, y], i) => {
    const t = Math.min(i, main.length - 1 - i); p.set(x, y, t < 1 ? VEIN[2] : t < 3 ? VEIN[3] : VEIN[4]);
    if (t >= 3 && main.length > 9 && y < 14 && !key.has((y + 1) * 16 + x)) p.set(x, y + 1, VEIN[1]);   // swell: the thick middle of the vein
  });
  br.forEach(([x, y], i) => p.set(x, y, i < br.length - 1 ? VEIN[3] : VEIN[2]));
  const [mx, my] = main[main.length >> 1]; p.set(mx, my, VEIN[6]);
  if (main.length > 6) { const [qx, qy] = main[(main.length >> 1) + 1]; p.set(qx, qy, VEIN[5]); }
}
function vein(p, v) {
  p.paint((x, y) => {
    const n = field(x, y, 351, 3, 2) + jit(x, y, 352, 0.06);
    return tone(n, [0.38, 0.66], [mix(STN.sh, STN.lo, 0.3), mix(STN.sh, STN.lo, 0.6), mix(STN.lo, VEIN[1], 0.1)]);
  });
  p.paint((x, y) => { const h = hash2(x, y, 357); return h < 0.025 ? STN.dk : h > 0.985 ? VEIN[1] : null; });
  if (v === 1) veinCrack(p, 381, 16, 4);
  if (v === 2) veinCrack(p, 383, 12, 0);
  if (v === 3) veinCrack(p, 385, 18, 5);
  if (v === 4) veinCrack(p, 387, 8, 0);
  if (v === 5) veinCrack(p, 389, 14, 3);
  if (v === 6) for (const [x, y] of scatter(2, 363, 5, 3)) { p.set(x, y, VEIN[4]); p.set(x + 1, y, VEIN[2]); p.set(x, y + 1, VEIN[1]); p.set(x, y - 1, VEIN[5]); }   // crystal grit
  if (v === 7) for (const [x, y, r] of scatter(1, 365, 0, 3)) pebble(p, x, y, r, PEB);
}

// --- tiles (monumental paving) --------------------------------------------------------------------------
// One 16px course per tile (shared course line on row 15); at most one vertical joint per tile, so
// slabs run 1-3 tiles wide and read as huge cut stones. Bevels: lit top/left, shaded bottom/right.
const SLAB_J = [-1, 6, -1, 11, 3, -1, 9, -1];
function tiles(p, v) {
  const jx = SLAB_J[v % SLAB_J.length];
  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) {
    if (y === 15 || x === jx) { p.set(x, y, SLAB.joint); continue; }
    const n = field(x, y, 381, 4, 2) + jit(x, y, 382, 0.12);
    let c = n < 0.3 ? SLAB.sh : n > 0.72 ? SLAB.hi : SLAB.base;
    if (y === 0) c = SLAB.li;
    else if (y === 14) c = SLAB.dk;
    else if (jx >= 0 && x === jx + 1) c = SLAB.hi;
    else if (jx >= 0 && x === jx - 1) c = SLAB.sh;
    p.set(x, y, c);
  }
  p.paint((x, y) => y > 0 && y < 14 && hash2(x, y, 383) < 0.04 ? SLAB.li : null);
  if (v === 1) { let x = jx + 2, y = 3; for (let k = 0; k < 8; k++) { p.set(x, y, SLAB.joint); p.set(x, y - 1, SLAB.li); x++; if (k % 2) y++; } }   // long crack
  if (v === 2) {                                                          // carved rune ring with teal inlay
    const cx = 8, cy = 7;
    for (let a = 0; a < 24; a++) { const t = a / 24 * Math.PI * 2, x = Math.round(cx + Math.cos(t) * 4.6), y = Math.round(cy + Math.sin(t) * 4); if (a % 6 !== 5) p.set(x, y, a < 12 ? TEAL[3] : TEAL[2]); }
    for (const [i, j] of [[0, -2], [0, -1], [0, 0], [-1, 1], [1, 1], [0, 2]]) p.set(cx + i, cy + j, TEAL[4]);
    p.set(cx - 4, cy - 2, TEAL[5]);
  }
  if (v === 3) { const x0 = jx + 1; p.set(x0, 1, SLAB.joint); p.set(x0 + 1, 1, SLAB.joint); p.set(x0, 2, SLAB.joint); p.set(x0 + 1, 2, SLAB.dk); p.set(x0 + 2, 1, SLAB.sh); }   // chipped corner
  if (v === 4) for (const [x, y] of scatter(3, 385, 4, 3)) { p.set(x, y, STN.lo); p.set(x + 1, y, STN.lo); p.set(x, y + 1, SLAB.sh); }   // dust in the pores
  if (v === 5) for (let x = 0; x < 16; x++) { p.set(x, 7, x % 4 === 1 ? TEAL[4] : TEAL[2]); p.set(x, 8, SLAB.dk); p.set(x, 6, SLAB.hi); }   // inlaid teal band (continues across tiles)
  if (v === 6) { for (let y = 4; y < 11; y++) for (let x = 4; x < 12; x++) if ((x - 8) ** 2 / 16 + (y - 7.5) ** 2 / 10 < 1) p.set(x, y, y < 7 ? SLAB.sh : SLAB.base); }   // worn hollow
}

// --- abyss (8 frames, per-tile phase) ------------------------------------------------------------------
// Static seamless void (deep violet murk with faint swirls) + motes rising and fading inside the tile.
function abyssBase(x, y) {
  const n = field(x, y, 401, 5, 2) + jit(x, y, 402, 0.06);
  const r = Math.abs(field(x, y, 405, 8, 2) - 0.5);
  if (r < 0.03) return ABY[3];
  return tone(n, [0.36, 0.62], [ABY[0], ABY[1], ABY[2]]);
}
const MOTES = [[4, 12, 0, VEIN[4]], [11, 9, 3, TEAL[4]], [8, 4, 5, VEIN[3]], [13, 14, 6, VEIN[2]]];
function abyss(p, f) {
  p.paint((x, y) => abyssBase(x, y));
  for (const [x, y0, s, c] of MOTES) {
    const a = (f - s + 8) % 8; if (a > 5) continue;
    const y = y0 - a;
    p.set(x, y, a === 2 || a === 3 ? c : mix(c, ABY[2], 0.55));
    if (a === 2) { p.set(x - 1, y, mix(c, ABY[1], 0.7)); p.set(x + 1, y, mix(c, ABY[1], 0.7)); }
  }
  { const a = f % 8; if (a < 4) { p.set(6 + a, 9, ABY[4]); p.set(7 + a, 9, ABY[5]); p.set(8 + a, 10, ABY[4]); } }   // slow ripple of a darker current
}

// --- wall (ancient ashlar masonry carved into the bedrock) -----------------------------------------
function wallTop(p, { v }) {
  p.paint((x, y) => {
    const n = field(x, y, 421, 3, 2) + jit(x, y, 422 + v, 0.16);
    return tone(n, [0.32, 0.74], ['#160e1e', '#1c1426', '#241a30']);
  });
}
const COURSES = [[3, 7, 11], [3, 8, 12], [3, 6, 10]];
const BLOCK_J = [[[4, 12], [8], [2, 10]], [[7], [3, 11], [6, 14]], [[10], [5, 13], [1, 9]]];
function wallFace(p, { v }) {
  // rows 0-1 cap (engine) | 2 rim | 3..13 masonry courses (huge blocks, staggered joints) | 14 AO | 15 base
  const C = COURSES[v % 3], BJ = BLOCK_J[v % 3];
  for (let y = 3; y < 14; y++) for (let x = 0; x < T; x++) {
    let ci = 0; while (ci < C.length - 1 && y >= C[ci + 1]) ci++;
    const top = C[ci], bot = ci < C.length - 1 ? C[ci + 1] - 1 : 13, js = BJ[ci] || [];
    if (y === bot && ci < C.length - 1) { p.set(x, y, STN.ink); continue; }
    if (js.includes(x)) { p.set(x, y, STN.ink); continue; }
    const n = field(x, y, 431 + ci, 4, 2) + jit(x, y, 432, 0.12);
    let c = n < 0.34 ? STN.lo : n > 0.72 ? STN.hi : STN.base;
    if (y === top) c = STN.li;
    else if (y === bot - 1 && ci < C.length - 1) c = STN.sh;
    else if (js.includes(x - 1)) c = STN.hi;
    else if (js.includes(x + 1)) c = STN.sh;
    if (hash2(x, y, 433 + v) < 0.05) c = STN.sh;
    p.set(x, y, c);
  }
  for (let x = 0; x < T; x++) { p.set(x, 13, hash2(x, 4, 434) < 0.6 ? STN.ink : STN.dk); }
  if (v === 3 || v === 7) {                                     // glowing vein crack through the blocks
    let x = 4 + (v === 7 ? 6 : 0);
    for (let y = 3; y < 14; y++) { p.set(x, y, y % 4 === 1 ? VEIN[5] : VEIN[3]); if (hash2(y, v, 435) < 0.5) p.set(x + 1, y, VEIN[1]); if (hash2(x, y, 436) < 0.45) x += hash2(y, x, 437) < 0.5 ? 1 : -1; }
  }
  if (v === 4) {                                                // carved frieze: teal glyph band
    for (let x = 1; x < 15; x++) { p.set(x, 5, STN.sh); p.set(x, 4, STN.li); }
    for (const gx of [2, 7, 12]) { p.set(gx, 5, TEAL[4]); p.set(gx + 1, 5, TEAL[3]); p.set(gx, 6, TEAL[2]); p.set(gx + 1, 4, TEAL[5]); }
  }
  if (v === 5) {                                                // collapsed corner: raw bedrock showing through
    stonePaint(p, [[3, 3, 1], [8, 6, 0.9], [4, 8, 1]], [[STN.sh, STN.lo, STN.base, STN.hi]], () => STN.ink, { h: 6, y0: 7, wrapY: false, gap: 0.5, seed: 439 });
  }
  if (v === 6) for (const [x, y] of [[5, 9], [11, 5]]) { p.set(x, y, '#3a5a46'); p.set(x + 1, y, '#2a4436'); p.set(x, y + 1, '#2a4436'); }   // lichen
}

// --- definitions ---------------------------------------------------------------------------------------
const shadow = '#08040e58', shadow2 = '#08040e28';
export const TERRAINS = [
  defineTerrain({ id: 'veinbelow.floor', priority: 10, step: 'stone', dust: STN.li,
    variants: variants([5, 3, 2, 2, 1, 2], floor),
    edge: { depth: 3, jitter: 1.4, rim: STN.sh, rim2: STN.hi, shadow: shadow2 } }),
  defineTerrain({ id: 'veinbelow.rubble', priority: 15, step: 'stone', dust: SLAB.li,
    variants: variants([3, 3, 2, 1], rubble),
    edge: { depth: 4, jitter: 2, rim: STN.sh, rim2: SLAB.hi, shadow: shadow2 } }),
  defineTerrain({ id: 'veinbelow.vein', priority: 18, step: 'stone', dust: VEIN[4],
    light: { r: 30, color: '#ff4a8a', intensity: 0.45, flicker: 0.08 },
    variants: variants([9, 2, 2, 2, 1, 2, 1, 1], vein),
    edge: { depth: 3, jitter: 1.8, rim: STN.dk, rim2: VEIN[1], shadow: shadow2 } }),
  defineTerrain({ id: 'veinbelow.tiles', priority: 25, step: 'stone', dust: SLAB.pale,
    variants: variants([5, 2, 1, 2, 3, 1, 2, 4], tiles),
    edge: { depth: 1, jitter: 0.4, rim: SLAB.joint, rim2: SLAB.dk, shadow } }),
  defineTerrain({ id: 'veinbelow.abyss', priority: 0, step: 'stone', solid: true,
    light: { r: 22, color: '#8a3aa8', intensity: 0.25, flicker: 0.05 },
    liquid: { frames: 8, fps: 4, phase: true, shore: { color: '#4a2a5e', width: 2 } },
    variants: [{ paint: (p, { frame }) => abyss(p, frame) }] }),
  defineTerrain({ id: 'veinbelow.wall', priority: 45, step: 'stone',
    wall: { faceVariants: 10, rim: '#8a78a6', rimDark: STN.ink, base: STN.ink, sideLight: STN.hi, sideDark: STN.ink, capH: 2, top: wallTop, face: wallFace, shadow: '#06020cb0' } }),
];
registerBaker('zone:veinbelow', A => bakeTerrains(A, TERRAINS));
