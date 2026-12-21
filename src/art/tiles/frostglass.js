// Frostglass Ridge terrain set: frozen highlands with ice caves.
// Powder snow with wind-carved sastrugi and sparkle, boot-packed trails, a glossy frozen lake
// with diagonal sky sheen, slate outcrops with snow in every crevice, cold open water with drifting
// ice chips, icy rock cliffs hung with icicles and the blue ice-cave mine.
//
// Technique (see tiles/greenhaven.js / tiles/sunscar.js): seamless period-16 base shared by all
// variants; 1px sparkles and details are per variant and kept inside the tile.
import { defineTerrain } from '../../world/terrain.js';
import { registerBaker } from '../../render/atlas.js';
import { bakeTerrains } from '../../render/terrain-bake.js';
import { vnoise } from '../noise.js';
import { mix } from '../color.js';
import { T, field, streak, jit, tone, scatter, variants, stonePaint, hash2 } from '../zones/sf-kit.js';

// --- palettes (shadows lean violet-blue, lights lean warm white) ------------------------------
export const SNOW = { dk: '#8494c0', sh: '#a2b2d6', lo: '#bccbe4', mid: '#cbd8ec', base: '#d8e4f2', hi: '#e8f0f8', li: '#f6fafd', white: '#ffffff', cyan: '#c8f2ff', warm: '#fff2da' };
export const PACK = { dk: '#7486b4', sh: '#8c9ec8', lo: '#a4b6d8', mid: '#afc0de', base: '#b9c9e4', hi: '#c9d7ec', li: '#dce6f4', ice: '#d6eefa' };
export const ICE = { deep: '#2e5c92', dk: '#3e74aa', base: '#5592c4', mid: '#6aa6d2', hi: '#84bede', li: '#a6d4ec', gloss: '#cfecf8', white: '#f4fcff', crack: '#e4f6fe', crackSh: '#2e5a8a' };
export const SLATE = { joint: '#262c44', dk: '#3a4460', sh: '#4e5a78', base: '#667292', hi: '#808ca8', li: '#9eaac2', lichen: '#c8a458', lichen2: '#8a9a4a' };
const SLATE_PALS = [
  [SLATE.sh, SLATE.base, SLATE.hi],
  ['#4c4c66', '#5e5e78', '#7a7a92'],
  ['#465668', '#56687c', '#708498'],
];
export const COLD = { deep: '#0c2440', dk: '#123250', base: '#184264', hi2: '#1e5076', hi: '#2f6c94', li: '#5c9ec2', glint: '#c4e8f6', chip: '#e2f4fc', chipSh: '#9cc4dc' };
export const FCLIFF = { ink: '#141a32', dark: '#1e2848', rim: '#ffffff', side: '#9eb0d0', ao: '#1a2040' };
const FACE_PALS = [
  ['#2a3452', '#46526e', '#5e6c8a', '#7c8aa6'],
  ['#2e3048', '#4a4c66', '#646680', '#82849c'],
  ['#28384e', '#425670', '#5a708a', '#7890a8'],
];
const FACE_ICE = ['#2c5a8c', '#4a86ba', '#78b4dc', '#c8ecfa'];
const FLOOR = { dk: '#3a4664', sh: '#4a5878', lo: '#56668a', base: '#617496', hi: '#7084a6', li: '#8ea4c4', frost: '#c2d8ee', frost2: '#a6c2e0' };
const CAVE = { ink: '#0a0e1c', top: '#101628', top2: '#151c32', topHi: '#1c243e', rim: '#6aa4d4' };
const CAVE_PALS = [
  ['#18203a', '#24304e', '#324064', '#44547c'],
  ['#1a1e36', '#282c4a', '#363c5e', '#4a5076'],
  ['#1c2a40', '#263a56', '#34506e', '#466a8a'],
];

function pebble(p, x, y, r, pal) {
  p.set(x, y, pal.hi); p.set(x + 1, y, pal.base);
  if (r > 0.6) { p.set(x, y - 1, pal.li); p.set(x + 1, y - 1, pal.hi); p.set(x + 2, y, pal.dk); p.set(x + 2, y + 1, pal.sh); }
  p.set(x, y + 1, pal.sh); p.set(x + 1, y + 1, pal.sh);
}
const PEB = { li: SNOW.white, hi: SLATE.hi, base: SLATE.sh, dk: SLATE.dk, sh: SNOW.sh };

// --- snow ---------------------------------------------------------------------------------------
function snowBase(p, C, seed, v, sparkle = 0.018) {
  // near-flat powder: a faint 1-cell drift shared by all variants + per-variant 1px grain/sparkle
  p.paint((x, y) => {
    const n = field(x, y, seed, 16, 1) * 0.6 + field(x, y, seed + 5, 8, 1) * 0.4 + jit(x, y, seed + 1, 0.05);
    return n < 0.38 ? C.mid || mix(C.lo, C.base, 0.5) : n > 0.64 ? mix(C.base, C.hi, 0.5) : C.base;
  });
  p.paint((x, y) => {
    const h = hash2(x, y, seed + 2 + v * 37), g = hash2(y, x, seed + 3 + v * 29);
    if (h < sparkle) return SNOW.white;
    if (h < sparkle * 1.4) return SNOW.cyan;
    if (h > 1 - sparkle * 0.12) return SNOW.warm;
    return g < 0.06 ? C.lo : g > 0.95 ? C.hi : null;
  });
  // soft wind hollows: small blue-shadowed scoops with a lit lip (per variant, inside the tile)
  for (const [x, y, r] of scatter(2, seed + 9 + v * 23, 6, 3)) {
    const rx = 2 + r * 1.6, ry = 1.2 + r * 0.6;
    for (let yy = y - 2; yy <= y + 2; yy++) for (let xx = x - 4; xx <= x + 4; xx++) {
      if (xx < 1 || yy < 1 || xx > 14 || yy > 14) continue;
      const d = ((xx + 0.5 - x) / rx) ** 2 + ((yy + 0.5 - y) / ry) ** 2;
      if (d < 0.55) p.set(xx, yy, C.lo); else if (d < 1 && yy > y) p.set(xx, yy, C.hi); else if (d < 1) p.set(xx, yy, C.mid || C.lo);
    }
  }
}
/** Wind-carved sastrugi: a bright crest over a soft blue shadow. */
function sastrugi(p, x, y, len, C) {
  x = Math.max(1, Math.min(T - 1 - len, x));
  for (let k = 0; k < len; k++) {
    const yy = y - Math.round(Math.sin(Math.PI * (k + 0.5) / len) * 1.2), end = k === 0 || k === len - 1;
    p.set(x + k, yy, end ? C.hi : C.li);
    if (!end) p.set(x + k, yy + 1, k & 1 ? C.lo : C.sh);
  }
}
function snow(p, v) {
  snowBase(p, SNOW, 601, v);
  for (const [x, y, r] of scatter(2, 603 + v * 17, 5, 2)) { const c = r < 0.5 ? SNOW.lo : SNOW.li; p.set(x, y, c); p.set(x + 1, y, c); if (r > 0.3) p.set(x, y + 1, r < 0.5 ? SNOW.mid : SNOW.hi); }
  if (v === 1 || v === 5) for (const [x, y, r] of scatter(1 + (v === 5 ? 1 : 0), 605 + v, 7, 3)) sastrugi(p, x - 3, y, 6 + Math.floor(r * 3), SNOW);
  if (v === 2) {                                        // hare tracks hopping across
    const [x, y] = scatter(1, 607, 0, 4)[0];
    for (const [dx, dy] of [[0, 0], [2, 0], [1, 3], [4, 4], [6, 4], [5, 7]]) { if (x + dx < 15 && y + dy < 15) { p.set(x + dx, y + dy, SNOW.sh); p.set(x + dx, y + dy + 1, SNOW.lo); } }
  }
  if (v === 3) {                                        // dry grass tips poking through
    const [x, y] = scatter(1, 609, 0, 4)[0];
    p.set(x, y, '#b09a68'); p.set(x + 1, y - 1, '#d0ba7c'); p.set(x - 1, y - 1, '#a08a5c'); p.set(x + 2, y, '#c0aa72'); p.set(x, y + 1, SNOW.sh); p.set(x + 1, y + 1, SNOW.lo); p.set(x - 1, y + 1, SNOW.lo);
  }
  if (v === 4) { const [x, y, r] = scatter(1, 611, 0, 4)[0]; pebble(p, x, y, r, PEB); p.set(x, y - 1, SNOW.white); p.set(x + 1, y - 1, SNOW.li); }   // snow-capped pebble
  if (v === 6) {                                        // fallen pine twig
    const [x, y] = scatter(1, 613, 0, 5)[0];
    p.set(x, y, '#5a3e2e'); p.set(x + 1, y, '#6e4c36'); p.set(x + 2, y + 1, '#5a3e2e'); p.set(x + 3, y + 1, '#6e4c36');
    p.set(x + 1, y - 1, '#2e5a48'); p.set(x + 2, y, '#3e7058'); p.set(x + 3, y, '#2e5a48'); p.set(x + 1, y + 1, SNOW.sh); p.set(x + 2, y + 2, SNOW.sh);
  }
}

// --- packed snow (boot-worn trail) -----------------------------------------------------------
function packed(p, v) {
  snowBase(p, PACK, 621, v, 0.008);
  p.paint((x, y) => hash2(x, y, 623 + v * 29) < 0.03 ? PACK.lo : null);
  const prints = [1, 0, 2, 0, 1, 0][v] ?? 0;            // boot prints: dark heel/toe, lit lower rim
  scatter(prints, 625 + v * 11, 6, 3).forEach(([x, y, r]) => {
    const fx = Math.min(12, x), fy = Math.min(11, y);
    for (const [dx, dy] of [[0, 0], [1, 0], [0, 1], [1, 1], [0, 3], [1, 3]]) p.set(fx + dx, fy + dy, PACK.sh);
    p.set(fx, fy + 2, PACK.lo); p.set(fx + 1, fy + 2, PACK.lo); p.set(fx, fy + 4, PACK.li); p.set(fx + 1, fy + 4, PACK.li); p.set(fx - 1, fy, PACK.dk);
    if (r > 0.5) p.set(fx + 2, fy + 1, PACK.hi);
  });
  if (v === 3) for (let y = 3; y < 13; y++) for (let x = 3; x < 13; x++) {   // compacted to a glassy patch
    const d = ((x - 8) / 4.5) ** 2 + ((y - 8) / 3) ** 2 + jit(x, y, 627, 0.4);
    if (d < 1) p.set(x, y, d < 0.35 && x < 8 ? PACK.ice : d > 0.8 ? PACK.lo : PACK.li);
  }
  if (v === 4) { const [x, y] = scatter(1, 629, 0, 5)[0]; p.set(x, y, '#8a6a4a'); p.set(x + 1, y, '#a07a54'); p.set(x + 2, y + 1, '#8a6a4a'); p.set(x + 1, y + 1, PACK.sh); }   // grit
}

// --- ice (glossy, reflective frozen lake) --------------------------------------------------------
/** periodic 1-D noise along u (seamless when u is x+y or x-y on a 16px tile). */
const diag = (u, seed, k = 2) => vnoise(u * k / T, 0.5, seed, k) * 0.65 + vnoise(u * k * 2 / T, 3.5, seed + 1, k * 2) * 0.35;
/** Diagonal glaze streak: a bright line with a softer twin, kept inside the tile. */
function glaze(p, x, y, len, twin = true) {
  for (let k = 0; k < len; k++) {
    const xx = x + k, yy = y + k; if (xx > 14 || yy > 14) break;
    p.set(xx, yy, k === 0 || k === len - 1 ? ICE.li : ICE.gloss);
    if (k > 0 && k < len - 1 && hash2(xx, yy, 649) < 0.5) p.set(xx + 1, yy, ICE.li);
    if (twin && k > 1 && k < len - 1) p.set(xx - 2, yy + 1, ICE.li);
  }
}
function ice(p, v) {
  // clear ice: a flat base (any shared noise field repeats every 16px and reads as a grid on a
  // lake) with per-variant depth flecks; the gloss comes from sparse diagonal glaze streaks and
  // glints placed per variant, so a frozen lake shows neither stripes nor tiles
  p.paint((x, y) => { const m = hash2(x, y, 644 + v * 31); return m < 0.035 ? ICE.mid : m > 0.982 ? mix(ICE.base, ICE.dk, 0.3) : ICE.base; });
  for (const [x, y] of scatter(2, 647 + v * 13, 5, 2)) { p.set(x, y, ICE.white); p.set(x + 1, y + 1, ICE.hi); }   // trapped bubbles
  if (v === 1 || v === 5) { const [x, y, r] = scatter(1, 651 + v, 0, 2)[0]; glaze(p, Math.min(x, 8), Math.min(y, 8), 5 + Math.floor(r * 3)); }
  if (v === 2) {                                        // star glint
    const [x, y] = scatter(1, 653, 0, 4)[0];
    p.set(x, y, ICE.white); p.set(x - 1, y, ICE.gloss); p.set(x + 1, y, ICE.gloss); p.set(x, y - 1, ICE.gloss); p.set(x, y + 1, ICE.gloss);
    glaze(p, 2, 2, 4, false);
  }
  if (v === 3 || v === 4) {                             // white fracture with a shadowed side
    let [x, y] = scatter(1, 649 + v, 0, 4)[0];
    for (let k = 0; k < 7; k++) { p.set(x, y, ICE.crack); p.set(x + 1, y + 1, ICE.crackSh); x += 1; if (hash2(k, v, 650) < 0.5) y += 1; else if (hash2(k, v, 651) < 0.3) y -= 1; if (x > 13 || y > 13 || y < 2) break; }
  }
  if (v === 5) for (const [x, y] of scatter(3, 657, 3, 3)) { p.set(x, y, SNOW.li); p.set(x + 1, y, SNOW.hi); }   // blown snow dust
}

// --- rock (slate outcrop, snow in the crevices) ------------------------------------------------
// Continuous slate surface (low-contrast bedding shared by all variants, so outcrops never show a
// tile grid); fractures, snow pockets, lichen and glaze are placed per variant inside the tile.
function rock(p, v) {
  const pal = SLATE_PALS[0];
  p.paint((x, y) => {
    const n = streak(x, y, 674, 2, 4, 2) * 0.7 + field(x, y, 675, 8, 1) * 0.3 + jit(x, y, 677 + v * 13, 0.16);
    return n < 0.34 ? pal[0] : n > 0.68 ? pal[2] : pal[1];
  });
  p.paint((x, y) => { const h = hash2(x, y, 678 + v * 19); return h < 0.025 ? SLATE.li : h > 0.975 ? SLATE.dk : null; });
  // fractures: short wandering cracks, dark joint with a lit upper rim and snow caught below
  const cracks = [1, 2, 1, 2, 1, 0][v] ?? 1;
  for (const [sx, sy, r] of scatter(cracks, 661 + v * 17, 6, 3)) {
    let x = Math.min(sx, 6), y = sy;
    const dir = r < 0.5 ? 1 : -1;
    for (let k = 0; k < 6 + Math.floor(r * 4) && x < 14 && y > 1 && y < 14; k++) {
      p.set(x, y, k % 3 ? SLATE.joint : SLATE.dk);
      if (y - 1 > 0) p.set(x, y - 1, SLATE.li);
      if (y + 1 < 15) p.set(x, y + 1, hash2(x, y, 663 + v) < 0.7 ? SNOW.li : SNOW.base);
      x++; if (hash2(k, v, 664 + sx) < 0.35) y += dir;
    }
  }
  if (v === 1) for (const [x, y] of scatter(3, 679, 2, 3)) { p.set(x, y, SLATE.lichen); p.set(x + 1, y, SLATE.lichen2); }   // lichen
  if (v === 2 || v === 4) {                                                          // snow pocket on a slab
    const [cx, cy] = scatter(1, 681 + v, 0, 5)[0];
    for (let y = cy - 2; y <= cy + 2; y++) for (let x = cx - 3; x <= cx + 3; x++) {
      const d = ((x - cx) / 3.2) ** 2 + ((y - cy) / 2.2) ** 2;
      if (d < 0.6) p.set(x, y, hash2(x, y, 682) < 0.5 ? SNOW.hi : SNOW.li); else if (d < 1 && y > cy) p.set(x, y, SNOW.lo);
    }
  }
  if (v === 3) { const [x, y] = scatter(1, 683, 0, 4)[0]; p.set(x, y, ICE.gloss); p.set(x + 1, y, ICE.li); p.set(x, y + 1, ICE.hi); p.set(x + 1, y + 1, ICE.gloss); }   // ice glaze
}

// --- cold open water (liquid) -------------------------------------------------------------------
const RIP = [[3, 4, 0], [9, 10, 3], [10, 3, 5], [2, 11, 6]];
const CHIPS = [[5, 7], [12, 6], [8, 13]];
function water(p, f) {
  p.paint((x, y) => {
    const n = field(x, y, 691, 8, 2) + jit(x, y, 692, 0.07);
    return n < 0.32 ? COLD.dk : n > 0.7 ? COLD.hi2 : COLD.base;
  });
  for (const [x, y, s] of RIP) {
    const a = (f - s + 8) % 8;
    if (a === 0) { p.set(x + 1, y, COLD.hi); p.set(x + 2, y, COLD.hi); }
    else if (a === 1 || a === 2) {
      p.set(x, y + 1, COLD.hi); p.set(x + 1, y, COLD.li); p.set(x + 2, y, COLD.li); p.set(x + 3, y + 1, COLD.hi);
      if (a === 2) { p.set(x + 1, y + 1, COLD.dk); p.set(x + 2, y + 1, COLD.dk); }
    } else if (a === 3) { p.set(x + 2, y, COLD.hi); p.set(x + 3, y, COLD.hi); }
  }
  // drifting ice chips bob one pixel
  CHIPS.forEach(([x, y], i) => {
    const b = ((f + i * 3) >> 2) & 1;
    p.set(x, y + b, COLD.chip); p.set(x + 1, y + b, COLD.chip); p.set(x, y + 1 + b, COLD.chipSh); p.set(x + 1, y + 1 + b, COLD.dk);
    if (i === 1) { p.set(x + 2, y + b, COLD.chipSh); p.set(x - 1, y + 1 + b, COLD.deep); }
  });
}

// --- cliff (icy rock under a snow cap) -----------------------------------------------------------
const PLATEAU = { [SNOW.lo]: mix(SNOW.lo, SNOW.mid, 0.6), [SNOW.mid]: SNOW.base, [SNOW.base]: mix(SNOW.base, SNOW.hi, 0.5), [SNOW.hi]: mix(SNOW.hi, SNOW.li, 0.5) };
function cliffTop(p, { v }) { snow(p, v === 2 ? 1 : 0); p.recolor(PLATEAU); }   // plain powder: fixed features would repeat in a grid
function cliffFace(p, { v }) {
  // rows 0-2 cap + 3 rim (engine) | 4-6 snow lip + icicles | 5..13 columnar slate: vertical
  // joints (a joint always sits at x=0 so tiles abut cleanly), lit left faces, snowy ledges,
  // and on two variants a frozen seep sheeting down a joint | 14 AO
  const joints = [[0, 6, 11], [0, 4, 9, 13], [0, 7], [0, 5, 10]][v] ?? [0, 8];
  for (let c = 0; c < joints.length; c++) {
    const x0 = joints[c], x1 = (joints[c + 1] ?? T) - 1, pal = FACE_PALS[Math.floor(hash2(c, v, 715) * FACE_PALS.length)];
    const ledge = 7 + Math.floor(hash2(c, v, 716) * 6), hasLedge = hash2(v, c, 717) < 0.55;
    for (let y = 5; y < 14; y++) for (let x = x0; x <= x1; x++) {
      if (x === x0) { p.set(x, y, hash2(x, y, 703) < 0.35 ? FCLIFF.ink : FCLIFF.dark); continue; }
      if (hasLedge && y === ledge) { p.set(x, y, x < x1 ? SNOW.hi : SNOW.lo); continue; }
      if (hasLedge && y === ledge + 1) { p.set(x, y, FCLIFF.dark); continue; }
      const u = (x - x0) / Math.max(1, x1 - x0), n = streak(x, y, 718 + c, 8, 8, 1) + jit(x, y, 719 + v, 0.18);
      let i = x === x0 + 1 ? 3 : u > 0.8 ? 0 : n > 0.62 ? 2 : n < 0.3 ? 0 : 1;
      if (y > 11 && i > 0) i--;                                                       // darken toward the foot
      p.set(x, y, pal[i]);
    }
  }
  if (v === 1 || v === 3) {                                                          // frozen seep down a joint
    const sx = joints[1] ?? 7;
    for (let y = 5; y < 14; y++) for (let k = -1; k < 2; k++) p.set(sx + k, y, k < 0 ? FACE_ICE[3] : y > 11 ? FACE_ICE[0] : k ? FACE_ICE[1] : FACE_ICE[2]);
    p.set(sx - 1, 13, FACE_ICE[2]); p.set(sx, 13, FACE_ICE[3]);
  }
  // snow lip drooping over the edge, with icicles hanging below
  for (let x = 0; x < T; x++) {
    const h = 1 + Math.floor(hash2(x, 0, x > 1 && x < 14 ? 707 + v : 707) * 2.4);
    for (let k = 0; k < h; k++) p.set(x, 4 + k, k === h - 1 ? SNOW.sh : k === 0 ? SNOW.li : SNOW.hi);
  }
  for (const [x, , r] of scatter([2, 1, 2, 1][v] ?? 1, 709 + v, 3, 2)) {
    const len = 2 + Math.floor(r * 4);
    for (let k = 0; k < len; k++) { p.set(x, 6 + k, k === len - 1 ? ICE.white : k === 0 ? ICE.li : ICE.gloss); if (k < len - 2) p.set(x + 1, 6 + k, ICE.hi); }
  }
  for (let x = 0; x < T; x++) { p.set(x, 14, FCLIFF.ao); if (hash2(x, 13, 713) < 0.4) p.set(x, 13, FCLIFF.dark); }
}

// --- ice-cave mine ---------------------------------------------------------------------------------
function caveFloor(p, v) {
  p.paint((x, y) => {
    const n = field(x, y, 721, 4, 2) + jit(x, y, 722, 0.1) + (field(x, y, 726, 8, 1) - 0.5) * 0.3;
    return tone(n, [0.32, 0.48, 0.72], [mix(FLOOR.sh, FLOOR.lo, 0.5), FLOOR.lo, FLOOR.base, mix(FLOOR.base, FLOOR.hi, 0.6)]);
  });
  p.paint((x, y) => { const h = hash2(x, y, 723 + v * 41); return h < 0.02 ? FLOOR.frost : h > 0.978 ? FLOOR.dk : null; });
  const peb = { li: FLOOR.li, hi: mix(FLOOR.hi, FLOOR.li, 0.5), base: FLOOR.hi, dk: FLOOR.sh, sh: FLOOR.dk };
  for (const [x, y, r] of scatter([1, 1, 0, 2, 1, 1][v] ?? 1, 725 + v * 7, 5, 2)) pebble(p, x, y, r, peb);
  if (v === 1 || v === 5) for (let y = 3; y < 13; y++) for (let x = 3; x < 13; x++) if (field(x, y, 727 + v, 4, 1) > 0.6) p.set(x, y, hash2(x, y, 728) < 0.55 ? FLOOR.frost : FLOOR.frost2);   // hoarfrost patch
  if (v === 2) { const [x, y] = scatter(1, 729, 0, 4)[0]; p.set(x, y, '#9ae0ff'); p.set(x + 1, y - 1, '#c8f2ff'); p.set(x + 1, y, '#5aa6cf'); p.set(x, y + 1, FLOOR.dk); p.set(x + 1, y + 1, FLOOR.dk); }   // ice crystal chip
  if (v === 3) { let [x, y] = scatter(1, 731, 0, 4)[0]; for (let k = 0; k < 6; k++) { p.set(x, y, FLOOR.dk); x++; if (k % 2) y++; } }   // crack
  if (v === 4) for (const [x, y] of scatter(4, 733, 2, 3)) p.set(x, y, FLOOR.frost);
}
function caveTop(p, { v }) {
  p.paint((x, y) => tone(field(x, y, 741, 8, 1) + jit(x, y, 742, 0.12), [0.3, 0.72], [CAVE.top, CAVE.top2, CAVE.topHi]));
  for (const [x, y] of scatter(1, 743 + v, 5, 3)) { p.set(x, y, CAVE.ink); p.set(x + 1, y + 1, CAVE.ink); p.set(x, y - 1, CAVE.topHi); }
  if (v) for (const [x, y] of scatter(2, 745, 4, 3)) p.set(x, y, '#2a3c60');
}
function caveFace(p, { v }) {
  const pts = [];
  for (let i = 0; i < 3; i++) for (let j = 0; j < 2; j++) {
    const s = i === 1 ? 751 + v * 13 : 751;
    pts.push([(i + 0.2 + 0.6 * hash2(i, j, s)) * (16 / 3) + (j ? 2.6 : 0), (j + 0.25 + 0.5 * hash2(j, i, s + 1)) * 5.5, 0.8 + 0.45 * hash2(i, j, s + 2)]);
  }
  stonePaint(p, pts, CAVE_PALS, (x, y) => hash2(x, y, 753) < 0.25 ? '#141c30' : CAVE.ink, { h: 11, y0: 3, wrapY: false, gap: 0.6, seed: 755 });
  // glowing ice veins threading the rock
  if (v !== 1) {
    let x = 3 + Math.floor(hash2(v, 1, 757) * 9), y = 4;
    for (let k = 0; k < 9; k++) { p.set(x, y, k % 3 === 0 ? '#c8f2ff' : '#6ac4ee'); if (k % 3 === 1) p.set(x + 1, y, '#3a7ab0'); y++; x += hash2(k, v, 758) < 0.5 ? 1 : -1; x = Math.max(1, Math.min(14, x)); if (y > 12) break; }
  }
  if (v === 2) for (let y = 3; y < 7; y++) { p.set(5, y, y === 6 ? '#f0fbff' : '#9ad8f4'); p.set(11, y - 1, '#9ad8f4'); }   // icicles
  if (v === 3) { p.set(9, 9, '#9ae0ff'); p.set(10, 8, '#e0f8ff'); p.set(10, 9, '#5aa6cf'); p.set(4, 11, '#9ae0ff'); }   // sapphire glints
  for (let x = 0; x < T; x++) { if (hash2(x, 3, 759) < 0.5) p.set(x, 12, CAVE.ink); p.set(x, 13, hash2(x, 4, 760) < 0.6 ? CAVE.ink : '#141c30'); p.set(x, 14, CAVE.ink); }
}

// --- definitions -------------------------------------------------------------------------------
// snow first (dev sampler base). Snowbanks overlay the lake, rocks and cave floor; trails cut in.
const SHADOW = '#2a347a2e', SHADOW2 = '#2a347a16';
export const TERRAINS = [
  defineTerrain({ id: 'frostglass.snow', priority: 20, step: 'snow', dust: SNOW.white,
    variants: variants([6, 3, 1, 1, 1, 2, 1], snow),
    edge: { depth: 4, jitter: 2.2, rim: SNOW.li, rim2: SNOW.hi, shadow: SHADOW, shadow2: SHADOW2 } }),
  defineTerrain({ id: 'frostglass.packed_snow', priority: 26, step: 'snow', dust: PACK.li,
    variants: variants([4, 3, 2, 1, 2, 2], packed),
    edge: { depth: 3, jitter: 1.6, rim: PACK.sh, rim2: PACK.lo, shadow: null } }),
  defineTerrain({ id: 'frostglass.ice', priority: 6, step: 'stone', slippery: true, dust: ICE.gloss,
    variants: variants([4, 3, 2, 1, 1, 2], ice),
    edge: { depth: 2, jitter: 1.2, rim: ICE.white, rim2: ICE.li, shadow: null } }),
  defineTerrain({ id: 'frostglass.rock', priority: 12, step: 'stone', dust: SNOW.hi,
    variants: variants([4, 2, 2, 1, 2], rock),
    edge: { depth: 3, jitter: 1.6, rim: SLATE.joint, rim2: SLATE.dk, shadow: null } }),
  defineTerrain({ id: 'frostglass.water', priority: 0, step: 'water', solid: true,
    liquid: { frames: 8, fps: 3, phase: true, shore: { color: '#e2f4fc', width: 2 } },
    variants: [{ paint: (p, { frame }) => water(p, frame) }] }),
  defineTerrain({ id: 'frostglass.cliff', priority: 40, step: 'stone',
    wall: { faceVariants: 4, rim: FCLIFF.rim, rimDark: FCLIFF.dark, base: FCLIFF.ink, sideLight: FCLIFF.side, sideDark: FCLIFF.dark,
      shadow: '#283a8a5c', capH: 3, top: cliffTop, face: cliffFace, topShade: 0.1 } }),
  defineTerrain({ id: 'frostglass.floor', priority: 8, step: 'stone', dust: FLOOR.frost,
    variants: variants([4, 2, 2, 1, 2, 2], caveFloor),
    edge: { depth: 3, jitter: 1.2, rim: FLOOR.sh } }),
  defineTerrain({ id: 'frostglass.wall', priority: 45, step: 'stone',
    wall: { faceVariants: 4, rim: CAVE.rim, rimDark: CAVE.ink, base: CAVE.ink, sideLight: '#3a5482', sideDark: CAVE.ink, capH: 2, top: caveTop, face: caveFace } }),
];
registerBaker('zone:frostglass', A => bakeTerrains(A, TERRAINS));
