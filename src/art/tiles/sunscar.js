// Sunscar Basin terrain set: a sun-baked desert canyon with buried ruins.
// Warm ochre sand, wind-rippled dunes, cracked clay hardpan, pale sandstone shelves, half-buried
// flagstone roads of the old kingdom, a turquoise oasis, churning quicksand, towering layered
// sandstone cliffs (3-tile strata faces) and the red-rock mine caves.
//
// Technique (see tiles/greenhaven.js): every painter is seamless on 16x16 (period-16 fbm, hash
// jitter on x&15/y&15, details kept inside a margin); all variants of a terrain share the same
// fine base so any two can touch; variants differ by clustered details. Liquids keep a static
// border and animate only inside the tile (liquid.phase desynchronises neighbouring tiles).
import { defineTerrain } from '../../world/terrain.js';
import { registerBaker } from '../../render/atlas.js';
import { bakeTerrains } from '../../render/terrain-bake.js';
import { mix } from '../color.js';
import { T, field, streak, jit, tone, scatter, variants, cells, stonePaint, hash2 } from '../zones/sf-kit.js';

// --- palettes (dark -> light; shadows lean violet/red, lights lean warm yellow) ---------------
export const SAND = { ink: '#6e3a2c', dk: '#8e5438', sh: '#a86a42', lo: '#c2834c', mid: '#cb9055', base: '#d49c5e', hi: '#e2b06e', li: '#edc588', sun: '#f7dea8' };
export const DUNE = { sh: '#b7773f', lo: '#cf9252', base: '#dca863', hi: '#e8bc76', li: '#f2d08e', sun: '#fae4ae', trough: '#bd7f48' };
export const HARD = { crackDk: '#5a3026', crack: '#7a4632', sh: '#ae7a58', lo: '#c28e68', base: '#d2a278', hi: '#dfb68a', li: '#eccb9e', salt: '#f6e6c8' };
export const ROCK = { joint: '#64382e', dk: '#8e5842', sh: '#aa7052', base: '#c48a64', hi: '#d8a276', li: '#e8bc8c', cream: '#f0d2a4' };
const ROCK_PALS = [
  [ROCK.sh, ROCK.base, ROCK.hi, ROCK.li],
  [ROCK.dk, mix(ROCK.sh, ROCK.base, 0.5), mix(ROCK.base, ROCK.hi, 0.5), ROCK.hi],
  [mix(ROCK.sh, '#c08a72', 0.4), mix(ROCK.base, '#dcae8e', 0.45), mix(ROCK.hi, '#ecc4a0', 0.45), ROCK.cream],
];
export const FLAG = { mortar: SAND.sh, mortar2: SAND.lo, dk: '#b8906a', base: '#d6b688', hi: '#e6cc9e', li: '#f2e0b8', worn: '#c8a47a' };
const FLAG_PALS = [
  [FLAG.dk, FLAG.base, FLAG.hi, FLAG.li],
  [mix(FLAG.dk, '#a87452', 0.4), mix(FLAG.base, '#c89a74', 0.4), mix(FLAG.hi, '#dcb48c', 0.4), FLAG.hi],
  [mix(FLAG.dk, '#9c8a7a', 0.3), mix(FLAG.base, '#c8b49a', 0.3), mix(FLAG.hi, '#ddd0b8', 0.3), FLAG.li],
];
export const OASIS = { deep: '#135260', dk: '#18646e', base: '#1f7c84', hi2: '#279090', hi: '#3fac9e', li: '#7ad4bc', glint: '#cffbe6', white: '#f2fff4', reed: '#4a6a2c' };
export const QS = { wet: '#6a3e2a', dk: '#835034', dk2: '#965e3c', base: '#a86e46', hi: '#bb8254', li: '#cc9864', foam: '#d8ac78' };
// mesa top + strata face
const MESA = { sh: '#9a5a40', lo: '#b06c4a', base: '#c47e56', hi: '#d69668', li: '#e6ae7c', sand: '#e0ac6c', stone: '#8a4c3a' };
const STRATA = [                                   // [shadow, base, light] per band, top -> bottom
  ['#c49872', '#dfb88a', '#f0d0a0'],               // cream caprock
  ['#b06a3e', '#cc8650', '#e2a264'],               // ochre
  ['#a8705e', '#c28a72', '#d8a488'],               // dusty rose
  ['#8e4230', '#ab5638', '#c46e46'],               // terracotta
  ['#c08a5a', '#d8a36c', '#e8bc80'],               // pale ochre
  ['#763226', '#92402c', '#ac563a'],               // rust foot
];
export const CLIFF = { ink: '#2c1216', dark: '#3e1a1c', rim: '#f6d4a0', side: '#d48a5a', varnish: '#5a2a26', ao: '#4a2020' };
const CAVE = { ink: '#160a0a', top: '#1e100e', top2: '#26150f', topHi: '#321c14', rim: '#a8603e' };
const CAVE_STRATA = [
  ['#4a2620', '#5e3226', '#744230'], ['#3e1e1a', '#522820', '#68342a'], ['#5a3426', '#704230', '#86543a'],
  ['#341818', '#46221e', '#5a2c24'], ['#4c2a22', '#62382a', '#784834'],
];
const FLOOR = { dk: '#5c3626', sh: '#704430', lo: '#80503a', base: '#8e5c42', hi: '#a06c4e', li: '#b8845e', dust: '#c49468' };

// --- small detail painters --------------------------------------------------------------------
/** Wind-ripple crescent: lit crest over a shaded trough, length len (kept inside the tile). */
function ripple(p, x, y, len, C) {
  x = Math.max(1, Math.min(T - 1 - len, x));
  for (let k = 0; k < len; k++) {
    const yy = y - Math.round(Math.sin(Math.PI * (k + 0.5) / len) * (len > 5 ? 1.4 : 0.8));
    const end = k === 0 || k === len - 1;
    p.set(x + k, yy, end ? C.hi : C.li);
    if (!end || len < 6) p.set(x + k, yy + 1, end ? C.lo : (k & 1 ? C.lo : C.trough || C.sh));
  }
}
function pebble(p, x, y, r, pal) {
  p.set(x, y, pal.hi); p.set(x + 1, y, pal.base);
  if (r > 0.6) { p.set(x, y - 1, pal.li); p.set(x + 1, y - 1, pal.hi); p.set(x + 2, y, pal.dk); p.set(x + 2, y + 1, pal.sh); }
  p.set(x, y + 1, pal.sh); p.set(x + 1, y + 1, pal.sh);
}
const PEB = { li: '#f0cfa2', hi: '#d69670', base: '#b8704e', dk: '#86463a', sh: SAND.sh };
const PEB_DARK = { li: '#c48c6a', hi: '#a0624a', base: '#84483a', dk: '#5e2e2a', sh: SAND.sh };

// --- sand / dunes ----------------------------------------------------------------------------
// Base noise is shared by every variant (it crosses tile borders); 1px grains and all details are
// per variant (they never straddle a border), so the 16px period never shows as a dotted grid.
function sandBase(p, C, seed, v, grains = 0.035) {
  p.paint((x, y) => {
    const n = field(x, y, seed, 4, 2) + jit(x, y, seed + 1, 0.08) + (field(x, y, seed + 5, 8, 1) - 0.5) * 0.18;
    return tone(n, [0.32, 0.47, 0.72], [mix(C.lo, C.base, 0.35), mix(C.lo, C.base, 0.7), C.base, mix(C.base, C.hi, 0.6)]);
  });
  p.paint((x, y) => { const h = hash2(x, y, seed + 2 + v * 37); return h < grains ? C.li : h > 1 - grains * 0.5 ? C.lo : null; });
}
/** 2-4px clump of slightly darker / lighter grains (breaks flat areas). */
function grainClump(p, x, y, r, C) {
  const c = r < 0.5 ? C.lo : C.hi;
  p.set(x, y, c); p.set(x + 1, y, c); if (r > 0.3) p.set(x, y + 1, c); if (r > 0.7) p.set(x - 1, y + 1, c);
  if (r < 0.5) p.set(x, y - 1, C.hi); else p.set(x + 1, y + 1, C.lo);
}
function sand(p, v) {
  sandBase(p, SAND, 71, v);
  for (const [x, y, r] of scatter(2 + (v & 1), 73 + v * 19, 5, 2)) grainClump(p, x, y, r, SAND);
  if (v === 1 || v === 4) for (const [x, y] of scatter(1, 75 + v * 3, 7, 3)) ripple(p, x - 3, y, 6, { hi: SAND.hi, li: SAND.li, lo: SAND.lo, sh: SAND.sh, trough: SAND.lo });
  if (v === 2) for (const [x, y, r] of scatter(2, 79, 4, 3)) pebble(p, x, y, r, PEB);
  if (v === 3) {                                       // bleached seed husk + twig
    const [x, y] = scatter(1, 83, 0, 4)[0];
    p.set(x, y, '#8a6a4a'); p.set(x + 1, y, '#a88a62'); p.set(x + 2, y - 1, '#a88a62'); p.set(x + 3, y - 1, '#8a6a4a'); p.set(x + 1, y + 1, SAND.sh); p.set(x + 2, y, SAND.lo);
  }
  if (v === 5) {                                       // tiny dry scrub sprig
    const [x, y] = scatter(1, 87, 0, 4)[0];
    p.set(x, y, '#7a6a3a'); p.set(x - 1, y - 1, '#9a8a4a'); p.set(x + 1, y - 1, '#a89a56'); p.set(x, y - 2, '#b8a862'); p.set(x - 1, y + 1, SAND.lo); p.set(x, y + 1, SAND.sh); p.set(x + 1, y + 1, SAND.lo);
  }
  if (v === 6) for (const [x, y] of scatter(3, 91, 3, 2)) { p.set(x, y, SAND.sun); p.set(x + 1, y, SAND.li); }   // mica glints
  if (v === 7) { const [x, y, r] = scatter(1, 93, 0, 4)[0]; pebble(p, x, y, r, PEB_DARK); }
}
function dune(p, v) {
  sandBase(p, DUNE, 101, v, 0.03);
  // long gentle wind ripples, sparse and different per variant (no global stripes)
  const n = [1, 2, 1, 2, 0, 1][v] ?? 1;
  for (const [x, y, r] of scatter(n, 103 + v * 11, 7, 3)) ripple(p, x - 4, y, 7 + Math.floor(r * 3), DUNE);
  for (const [x, y, r] of scatter(2, 105 + v * 13, 5, 2)) grainClump(p, x, y, r, DUNE);
  if (v === 3) { const [x, y] = scatter(1, 107, 0, 4)[0]; p.set(x, y, '#f6ecd8'); p.set(x + 1, y, '#e8cfb4'); p.set(x, y + 1, DUNE.sh); p.set(x + 1, y + 1, DUNE.trough); }   // bleached shell
  if (v === 4) for (const [x, y] of scatter(3, 109, 3, 3)) { p.set(x, y, DUNE.trough); p.set(x + 1, y + 1, DUNE.trough); }   // beetle tracks
}

// --- hardpan (cracked clay flats) --------------------------------------------------------------
// Mud-crack network: Voronoi borders, but a second noise lets neighbouring plates merge so the
// polygons stay irregular; each plate gets a sun-lit curled rim on its top-left edge only.
const HARD_TONES = [[HARD.lo, HARD.base, HARD.hi], [mix(HARD.lo, HARD.sh, 0.3), mix(HARD.base, HARD.lo, 0.4), HARD.base], [HARD.base, mix(HARD.base, HARD.hi, 0.5), HARD.li]];
function hardpan(p, v) {
  const pts = [];
  for (let j = 0; j < 3; j++) for (let i = 0; i < 3; i++) {
    const s = i === 1 && j === 1 ? v * 17 + 5 : 3, c = 16 / 3;
    pts.push([(i + 0.2 + 0.6 * hash2(i, j, 401 + s)) * c, (j + (i % 2) * 0.5 + 0.2 + 0.6 * hash2(j, i, 407 + s)) * c, 0.8 + 0.4 * hash2(i, j, 411 + s)]);
  }
  const { own, edge } = cells(pts, T, true, 1);
  const J = (x, y) => { x &= 15; y &= 15; return edge[y * T + x] < 0.42 && field(x, y, 413, 8, 1) > 0.2; };
  p.paint((x, y) => {
    if (J(x, y)) return hash2(x, y, 414) < 0.3 ? HARD.crack : HARD.crackDk;
    const tn = HARD_TONES[Math.floor(hash2(own[y * T + x], 9, 415) * 3)];
    if (J(x - 1, y) || J(x, y - 1)) return HARD.li;                       // lit curled rim
    if (J(x + 1, y) || J(x, y + 1)) return tn[0];
    const n = field(x, y, 416, 4, 1) + jit(x, y, 417, 0.15);
    return n < 0.36 ? tn[0] : n > 0.7 ? tn[2] : tn[1];
  });
  p.paint((x, y) => J(x, y) ? null : hash2(x, y, 418 + v) < 0.025 ? HARD.salt : null);
  if (v === 1) for (let y = 2; y < 14; y++) for (let x = 2; x < 14; x++) if (J(x, y) && field(x, y, 419, 3, 1) > 0.5) p.set(x, y, SAND.lo);   // sand blown into the cracks
  if (v === 2) { const [x, y, r] = scatter(1, 421, 0, 4)[0]; pebble(p, x, y, r, PEB); }
  if (v === 3) for (const [x, y] of scatter(4, 423, 2, 3)) if (!J(x, y)) p.set(x, y, HARD.salt);   // salt bloom
  if (v === 4) {                                         // curled flake lifting off a plate
    const [x, y] = scatter(1, 425, 0, 5)[0];
    if (!J(x, y) && !J(x + 1, y)) { p.set(x, y, HARD.li); p.set(x + 1, y, HARD.li); p.set(x + 2, y, HARD.hi); p.set(x, y + 1, HARD.crack); p.set(x + 1, y + 1, HARD.crack); p.set(x + 2, y + 1, HARD.sh); }
  }
}

// --- rock shelf (pale sandstone slickrock) ---------------------------------------------------
function rock(p, v) {
  const pts = [];
  for (let j = 0; j < 3; j++) for (let i = 0; i < 2; i++) {
    const s = j === 1 ? 431 + v * 13 : 431;
    pts.push([(i + 0.2 + 0.6 * hash2(i, j, s)) * 8 + (j % 2 ? 4 : 0), (j + 0.25 + 0.5 * hash2(j, i, s + 1)) * (16 / 3), 0.85 + 0.35 * hash2(i, j, s + 2)]);
  }
  const { J } = stonePaint(p, pts, ROCK_PALS, (x, y) => hash2(x, y, 435) < 0.3 ? SAND.lo : hash2(x, y, 436) < 0.5 ? ROCK.joint : ROCK.dk, { gap: 0.55, flat: 9, sy: 1.7, seed: 437 });
  // bedding lines: faint horizontal laminae inside each slab
  p.paint((x, y, c) => {
    if (J(x, y)) return null;
    const lam = streak(x, y, 439, 2, 2, 1);
    return lam > 0.64 && hash2(x, y, 441) < 0.7 ? mix(ROCK.sh, ROCK.base, 0.6) : hash2(x, y, 442) < 0.035 ? ROCK.cream : null;
  });
  if (v === 1) for (const [x, y] of scatter(2, 443, 5, 3)) if (!J(x, y) && !J(x + 1, y)) { p.set(x, y, ROCK.joint); p.set(x + 1, y, ROCK.dk); p.set(x, y + 1, ROCK.hi); }   // erosion pits
  if (v === 2) for (let y = 3; y < 13; y++) for (let x = 3; x < 13; x++) if (field(x, y, 445, 3, 1) > 0.6 && !J(x, y)) p.set(x, y, hash2(x, y, 446) < 0.5 ? SAND.base : SAND.hi);   // sand pocket
  if (v === 3) { const [x, y, r] = scatter(1, 447, 0, 4)[0]; pebble(p, x, y, r, PEB_DARK); }
}

// --- path: the old kingdom's flagstone road, half buried ------------------------------------
// One fixed brick-bond slab layout shared by all variants (seamless by construction; a paved road
// is allowed to be regular). Variants differ by drifted sand, cracks, glyphs and chips.
const FLAG_PTS = [[3.5, 3.6, 1], [11.6, 4.2, 0.94], [7.6, 11.8, 1.06], [15.6, 12.2, 0.96]];
function path(p, v) {
  const { J, own } = stonePaint(p, FLAG_PTS, FLAG_PALS, (x, y) => hash2(x, y, 455) < 0.35 ? FLAG.mortar2 : FLAG.mortar, { gap: 0.62, flat: 10, sy: 1.05, seed: 457 });
  p.paint((x, y) => J(x, y) ? null : hash2(x, y, 459 + v * 7) < 0.045 ? FLAG.worn : hash2(x, y, 460 + v * 7) < 0.02 ? FLAG.li : null);   // wear pits
  // drifted sand covering part of the road (inside the tile so seams stay clean)
  const drift = [[0, 0], [1, 0], [1, 1.2], [2, 0.6], [1, 2], [0, 0]][v] ?? [0, 0];
  for (const [cx, cy, r] of scatter(drift[0], 461 + v * 7, 7, 5)) {
    const rx = 2.6 + r * 2 + drift[1], ry = 1.8 + r * 1.1 + drift[1] * 0.4;
    for (let y = 1; y < T - 1; y++) for (let x = 1; x < T - 1; x++) {
      const d = ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 + jit(x, y, 463, 0.5);
      if (d < 0.6) p.set(x, y, d < 0.25 && hash2(x, y, 464) < 0.4 ? SAND.hi : SAND.base);
      else if (d < 1) p.set(x, y, J(x, y) ? SAND.lo : SAND.mid);
    }
  }
  if (v === 2 || v === 5) {                               // hairline crack across a slab
    let [x, y] = v === 2 ? [5, 2] : [9, 9];
    for (let k = 0; k < 5; k++) { if (!J(x, y)) { p.set(x, y, FLAG.dk); if (!J(x, y + 1)) p.set(x, y + 1, FLAG.hi); } x++; if (k % 2) y++; }
  }
  if (v === 4) {                                          // carved sun glyph on a slab
    const x = 11, y = 3;
    for (const [dx, dy] of [[0, 0], [1, 0], [-1, 0], [0, 1], [0, -1]]) p.set(x + dx, y + dy, FLAG.dk);
    p.set(x - 1, y - 1, FLAG.dk); p.set(x + 1, y + 1, FLAG.dk); p.set(x + 1, y - 1, FLAG.li); p.set(x - 1, y + 1, FLAG.li); p.set(x, y, FLAG.worn);
  }
  if (v === 5) { p.set(6, 4, '#7a7a3a'); p.set(5, 3, '#9a9a4a'); p.set(7, 3, '#a8a454'); p.set(6, 5, FLAG.mortar); }   // weed sprout in a joint
}

// --- oasis water (liquid) ----------------------------------------------------------------------
const RIP = [[3, 3, 0], [9, 9, 3], [11, 3, 5], [2, 11, 6]];
function oasis(p, f) {
  p.paint((x, y) => {
    const n = field(x, y, 471, 8, 2) + jit(x, y, 472, 0.07);
    return n < 0.3 ? OASIS.dk : n > 0.72 ? OASIS.hi2 : OASIS.base;
  });
  for (const [x, y, s] of RIP) {
    const a = (f - s + 8) % 8;
    if (a === 0) { p.set(x + 1, y, OASIS.hi); p.set(x + 2, y, OASIS.hi); }
    else if (a === 1 || a === 2) {
      p.set(x, y + 1, OASIS.hi); p.set(x + 1, y, OASIS.li); p.set(x + 2, y, OASIS.li); p.set(x + 3, y + 1, OASIS.hi);
      if (a === 2) { p.set(x + 1, y + 1, OASIS.dk); p.set(x + 2, y + 1, OASIS.dk); if (x === 9) { p.set(x + 2, y - 1, OASIS.white); } }
    } else if (a === 3) { p.set(x + 2, y, OASIS.hi); p.set(x + 3, y, OASIS.hi); p.set(x + 4, y + 1, OASIS.hi); }
  }
  // sun sparkle that blinks on two frames
  if (f === 2 || f === 3) { p.set(6, 6, OASIS.glint); if (f === 2) { p.set(5, 6, OASIS.li); p.set(7, 6, OASIS.li); p.set(6, 5, OASIS.li); p.set(6, 7, OASIS.li); } }
  if (f === 6) p.set(12, 12, OASIS.glint);
}

// --- quicksand (walkable liquid, slows) ------------------------------------------------------
const BUB = [[4, 4, 0], [11, 6, 3], [6, 11, 5], [12, 12, 7]];
const ARC = [[0, -3], [1, -3], [2, -2], [3, -1], [3, 0], [3, 1], [2, 2], [1, 3], [0, 3], [-1, 3], [-2, 2], [-3, 1], [-3, 0], [-3, -1], [-2, -2], [-1, -3]];
function quicksand(p, f) {
  // static seamless churn: low-contrast domain-warped flow (period-16 warp keeps it tileable)
  p.paint((x, y) => {
    const w = field(x, y, 481, 8, 1);
    const n = field(x + w * 5, y + w * 3, 483, 8, 2) + jit(x, y, 484, 0.06);
    return n < 0.36 ? QS.dk2 : n > 0.7 ? QS.hi : QS.base;
  });
  p.paint((x, y) => hash2(x & 15, y & 15, 485) < 0.025 ? QS.li : null);
  // a slow sinking eddy: two short dark arcs orbiting (no static ring, so tiles never line up)
  for (let k = 0; k < 2; k++) for (let j = 0; j < 3; j++) {
    const [dx, dy] = ARC[(f * 2 + k * 8 + j) % ARC.length]; p.set(8 + dx, 8 + dy, j === 1 ? QS.dk : QS.dk2);
  }
  // gas bubbles: swell, pop, leave a ring that fades
  for (const [x, y, s] of BUB) {
    const a = (f - s + 8) % 8;
    if (a === 0) p.set(x, y, QS.hi);
    else if (a === 1) { p.set(x, y, QS.li); p.set(x + 1, y, QS.hi); p.set(x, y - 1, QS.foam); }
    else if (a === 2) { p.set(x, y, QS.foam); p.set(x + 1, y, QS.li); p.set(x, y - 1, QS.li); p.set(x + 1, y - 1, QS.foam); p.set(x, y + 1, QS.dk); p.set(x + 1, y + 1, QS.dk); }
    else if (a === 3) { p.set(x - 1, y, QS.dk); p.set(x + 2, y, QS.dk); p.set(x, y - 1, QS.dk); p.set(x + 1, y + 1, QS.dk); p.set(x, y, QS.wet); }
    else if (a === 4) { p.set(x - 1, y, QS.dk2); p.set(x + 2, y, QS.dk2); }
  }
}

// --- cliff: mesa top + layered sandstone strata ------------------------------------------------
function mesaTop(p, { v }) {
  p.paint((x, y) => {
    const n = field(x, y, 491, 4, 2) + jit(x, y, 492, 0.12) + (field(x, y, 496, 8, 1) - 0.5) * 0.25;
    return tone(n, [0.3, 0.46, 0.7], [MESA.lo, mix(MESA.lo, MESA.base, 0.5), MESA.base, MESA.hi]);
  });
  p.paint((x, y) => { const h = hash2(x & 15, y & 15, 493); return h < 0.04 ? MESA.li : h > 0.97 ? MESA.sh : null; });
  for (const [x, y, r] of scatter(v ? 2 : 1, 495 + v, 5, 3)) pebble(p, x, y, r, PEB_DARK);
  if (v) for (let y = 3; y < 13; y++) for (let x = 3; x < 13; x++) if (field(x, y, 497, 3, 1) > 0.62) p.set(x, y, hash2(x, y, 498) < 0.6 ? MESA.sand : SAND.hi);   // windblown sand pocket
}
/** Strata band index for face row y (rows 4..13) at column x. Boundaries wander a pixel with a
 *  seamless x-noise and are the same for every variant, so neighbouring faces line up. */
const BAND_ROWS = [4, 7, 10, 12];
function bandAt(x, y) {
  const w = Math.round((field(x, 0, 501, 8, 1) - 0.5) * 2.4);
  let b = 0; for (let i = 1; i < BAND_ROWS.length; i++) if (y >= BAND_ROWS[i] + (i === 2 ? w : i === 3 ? -w : 0)) b = i;
  return b;
}
const FACE_BANDS = [STRATA[0], STRATA[1], STRATA[2], STRATA[3]];
function cliffFace(p, { v }) {
  // rows 0-2 cap + 3 rim (engine) | 4-6 cream caprock | 7-9 ochre | 10-11 recessed rose | 12-13 terracotta | 14 AO
  for (let y = 4; y < 14; y++) for (let x = 0; x < T; x++) {
    const b = bandAt(x, y), S = FACE_BANDS[b];
    const top = bandAt(x, y - 1) !== b, bot = y < 13 && bandAt(x, y + 1) !== b;
    const g = streak(x, y, 503 + b, 4, 1.2, 2) + jit(x, y, 505, 0.18);
    let c = g < 0.32 ? S[0] : g > 0.72 ? S[2] : S[1];
    if (b === 2) c = g > 0.6 ? S[1] : S[0];                                  // softer band erodes back: in shade
    if (top && b === 2) c = mix(S[0], CLIFF.dark, 0.5);                      // overhang shadow
    else if (top && hash2(x, y, 507) < 0.7) c = S[2];                        // sunlit ledge
    if (bot && b !== 2 && hash2(x, y, 509) < 0.55) c = S[0];
    p.set(x, y, c);
  }
  // erosion pockets (dark hole, lit lower lip)
  for (const [x, y] of scatter([2, 1, 2, 1][v] ?? 2, 511 + v * 5, 5, 3)) {
    if (y < 5 || y > 12) continue;
    const S = FACE_BANDS[bandAt(x, y)];
    p.set(x, y, CLIFF.dark); p.set(x + 1, y, mix(CLIFF.dark, S[0], 0.4)); p.set(x, y + 1, S[2]); p.set(x + 1, y + 1, S[2]);
  }
  if (v === 1 || v === 3) {                              // vertical fracture through the bands
    let x = (v === 1 ? 6 : 10) + Math.floor(hash2(v, 3, 513) * 2);
    for (let y = 5; y < 14; y++) { p.set(x, y, CLIFF.dark); p.set(x - 1, y, mix(FACE_BANDS[bandAt(x - 1, y)][2], '#fff0d0', 0.2)); if (hash2(y, x, 514) < 0.25) x += hash2(x, y, 515) < 0.5 ? 1 : -1; }
  }
  if (v === 2) for (const x of [4, 12]) for (let y = 4; y < 9 + (x & 3); y++) p.set(x, y, mix(FACE_BANDS[bandAt(x, y)][0], CLIFF.varnish, 0.5));   // desert-varnish drips
  if (v === 3) {                                         // fossil spiral in the caprock
    const x = 4, y = 5; p.set(x, y, '#f4e2c0'); p.set(x + 1, y, '#e0c49a'); p.set(x + 1, y + 1, '#c8a47a'); p.set(x, y + 1, '#c8a47a'); p.set(x - 1, y, '#e0c49a'); p.set(x + 2, y, CLIFF.dark);
  }
  for (let x = 0; x < T; x++) { p.set(x, 14, mix(STRATA[3][0], CLIFF.ao, 0.6)); if (hash2(x, 13, 517) < 0.4) p.set(x, 13, mix(STRATA[3][0], CLIFF.ao, 0.35)); }
}

// --- the mine: red-rock caves ----------------------------------------------------------------
function caveFloor(p, v) {
  p.paint((x, y) => {
    const n = field(x, y, 521, 4, 2) + jit(x, y, 522, 0.1) + (field(x, y, 526, 8, 1) - 0.5) * 0.3;
    return tone(n, [0.32, 0.48, 0.72], [mix(FLOOR.sh, FLOOR.lo, 0.5), FLOOR.lo, FLOOR.base, mix(FLOOR.base, FLOOR.hi, 0.6)]);
  });
  p.paint((x, y) => { const h = hash2(x, y, 523 + v * 41); return h < 0.022 ? FLOOR.li : h > 0.978 ? FLOOR.dk : null; });
  const peb = { li: FLOOR.li, hi: mix(FLOOR.hi, FLOOR.li, 0.5), base: FLOOR.hi, dk: FLOOR.sh, sh: FLOOR.dk };
  for (const [x, y, r] of scatter([1, 2, 0, 1, 1, 2][v] ?? 1, 525 + v * 7, 5, 2)) { pebble(p, x, y, r, peb); if (r > 0.6) pebble(p, x + 2, y + 1, 0.2, peb); }
  if (v === 1) for (let y = 3; y < 13; y++) for (let x = 3; x < 13; x++) if (field(x, y, 527, 3, 1) > 0.62) p.set(x, y, hash2(x, y, 528) < 0.5 ? FLOOR.dust : FLOOR.li);   // sand drift
  if (v === 2) { let [x, y] = scatter(1, 529, 0, 4)[0]; for (let k = 0; k < 6; k++) { p.set(x, y, FLOOR.dk); x++; if (k % 2) y += hash2(k, x, 530) < 0.5 ? 1 : 0; } }
  if (v === 3) { const [x, y] = scatter(1, 531, 0, 5)[0]; p.set(x, y, '#e8d8bc'); p.set(x + 1, y, '#d4c0a0'); p.set(x + 2, y, '#e8d8bc'); p.set(x + 1, y + 1, FLOOR.dk); p.set(x, y + 1, FLOOR.sh); }   // bone fragment
  if (v === 4) for (const [x, y] of scatter(2, 533, 4, 3)) { p.set(x, y, '#e0a050'); p.set(x + 1, y + 1, '#a8642c'); }   // amber grit
}
function caveTop(p, { v }) {
  p.paint((x, y) => tone(field(x, y, 541, 8, 1) + jit(x, y, 542, 0.12), [0.3, 0.72], [CAVE.top, CAVE.top2, CAVE.topHi]));
  for (const [x, y] of scatter(1, 543 + v, 5, 3)) { p.set(x, y, CAVE.ink); p.set(x + 1, y + 1, CAVE.ink); p.set(x + 2, y + 1, CAVE.ink); p.set(x, y - 1, CAVE.topHi); }
}
function caveFace(p, { v }) {
  // rows 0-1 cap + 2 rim (engine) | 3..13 dark strata | 14 AO
  for (let y = 3; y < 14; y++) for (let x = 0; x < T; x++) {
    const w = Math.round((field(x, 0, 551, 8, 1) - 0.5) * 2);
    const b = Math.max(0, Math.min(4, Math.floor((y - 3 + (y > 7 ? w : 0)) / 2.3) + (v & 1))) % CAVE_STRATA.length, S = CAVE_STRATA[b];
    const g = streak(x, y, 553 + b, 4, 1.2, 2) + jit(x, y, 555, 0.2);
    p.set(x, y, g < 0.34 ? S[0] : g > 0.7 ? S[2] : S[1]);
  }
  for (const [x, y] of scatter(2, 557 + v * 3, 5, 3)) if (y > 3 && y < 12) { p.set(x, y, CAVE.ink); p.set(x + 1, y, CAVE.ink); p.set(x, y + 1, CAVE_STRATA[2][2]); }
  if (v === 2) { for (let y = 3; y < 14; y++) { p.set(6, y, '#4a2c1c'); p.set(7, y, '#7a5030'); p.set(8, y, '#5c3a24'); p.set(9, y, '#2e1a12'); } p.set(7, 5, '#a8784a'); p.set(7, 11, '#a8784a'); }   // timber prop
  if (v === 3) { p.set(10, 8, '#f0c060'); p.set(11, 8, '#fff0a0'); p.set(10, 9, '#a87420'); p.set(11, 9, '#c89030'); p.set(5, 10, '#e0a840'); }   // gold flecks
  for (let x = 0; x < T; x++) { if (hash2(x, 3, 559) < 0.5) p.set(x, 12, CAVE.ink); p.set(x, 13, hash2(x, 4, 560) < 0.6 ? CAVE.ink : '#2a1410'); p.set(x, 14, CAVE.ink); }
}

// --- definitions -------------------------------------------------------------------------------
// sand first: dev samplers use it as their base ground. Priorities: sand drifts over hardpan and
// rock shelves, dunes heap on the sand, the paved road cuts across everything.
const shadow = '#4a142838', shadow2 = '#4a14281c';
export const TERRAINS = [
  defineTerrain({ id: 'sunscar.sand', priority: 20, step: 'sand', dust: SAND.li,
    variants: variants([5, 4, 2, 1, 2, 1, 2, 1], sand),
    edge: { depth: 4, jitter: 2, rim: SAND.lo, rim2: mix(SAND.lo, SAND.base, 0.5), shadow: shadow2 } }),
  defineTerrain({ id: 'sunscar.dune', priority: 24, step: 'sand', dust: DUNE.li,
    variants: variants([4, 3, 3, 1, 2, 3], dune),
    edge: { depth: 5, jitter: 2.6, rim: mix(DUNE.lo, SAND.base, 0.5), rim2: null, shadow: '#8a3a2a24', shadow2: '#8a3a2a12' } }),
  defineTerrain({ id: 'sunscar.hardpan', priority: 12, step: 'dirt', dust: HARD.li,
    variants: variants([4, 3, 2, 2, 1], hardpan),
    edge: { depth: 3, jitter: 1.4, rim: HARD.crack, rim2: HARD.sh, shadow: null } }),
  defineTerrain({ id: 'sunscar.rock', priority: 14, step: 'stone', dust: ROCK.li,
    variants: variants([4, 2, 2, 1], rock),
    edge: { depth: 3, jitter: 1.6, rim: ROCK.joint, rim2: ROCK.dk, shadow: null } }),
  defineTerrain({ id: 'sunscar.path', priority: 30, step: 'stone', dust: SAND.li,
    variants: variants([4, 3, 2, 2, 1, 2], path),
    edge: { depth: 3, jitter: 1.5, rim: FLAG.dk, rim2: FLAG.hi, shadow: shadow2 } }),
  defineTerrain({ id: 'sunscar.oasis_water', priority: 0, step: 'water', solid: true,
    liquid: { frames: 8, fps: 4, phase: true, shore: { color: '#e4f8e6', width: 2 } },
    variants: [{ paint: (p, { frame }) => oasis(p, frame) }] }),
  defineTerrain({ id: 'sunscar.quicksand', priority: 2, step: 'sand', solid: false, slow: 0.5, hazard: 'quicksand', dust: QS.li,
    liquid: { frames: 8, fps: 3, phase: true, shore: { color: QS.wet, width: 2 } },
    variants: [{ paint: (p, { frame }) => quicksand(p, frame) }] }),
  defineTerrain({ id: 'sunscar.cliff', priority: 40, step: 'stone',
    wall: { faceVariants: 4, faceRows: 3, faceSplit: 7, rim: CLIFF.rim, rimDark: CLIFF.ink, base: CLIFF.ink, sideLight: CLIFF.side, sideDark: CLIFF.dark,
      shadow: '#3a10286e', capH: 3, top: mesaTop, face: cliffFace, topShade: 0.14, jitter: 2.4 } }),
  defineTerrain({ id: 'sunscar.floor', priority: 8, step: 'stone', dust: FLOOR.dust,
    variants: variants([4, 2, 2, 1, 2, 3], caveFloor),
    edge: { depth: 3, jitter: 1.2, rim: FLOOR.sh } }),
  defineTerrain({ id: 'sunscar.wall', priority: 45, step: 'stone',
    wall: { faceVariants: 4, rim: CAVE.rim, rimDark: CAVE.ink, base: CAVE.ink, sideLight: '#6a3a28', sideDark: CAVE.ink, capH: 2, top: caveTop, face: caveFace } }),
];
registerBaker('zone:sunscar', A => bakeTerrains(A, TERRAINS));
