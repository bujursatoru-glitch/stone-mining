// FX sprite sheets (atlas group 'fx', boot). Names: fx:<name>:<frame>, anchor = centre unless noted.
//   slash_<d|u|s>   sword arc (pivot = anchor = the wielder's body centre; s faces right, flip for left)
//   heavy_<d|u|s>   charged heavy swing: wider, thicker, warm arc + sparks
//   impact          hit star burst            spark      pickaxe sparks
//   sparkle         twinkle star (+ sparkle_<rarity> tinted: uncommon..mythic)
//   splash          water splash (anchor = water surface point)
//   poof            smoke puff (monster vanish, item poof)
//   glint           quick shine on items/ore   dust       small ground dust puff (anchor = ground)
//   levelup         rising golden light rays (anchor = feet)
//   mythic          unique 8-frame mythic burst (crown star + rune ring)
//   discover_ring   ground ring burst (+ discover_ring_<rarity>), anchor = ground point
// FX_FRAMES[name] = frame count; FX_FPS[name] = suggested playback rate.
import { registerBaker } from '../render/atlas.js';
import { PixelCanvas } from './pixel.js';
import { RARITY } from './palette.js';
import { hash2 } from '../core/rng.js';
import { bayer } from './noise.js';

const TAU = Math.PI * 2;
const RAR = ['uncommon', 'rare', 'epic', 'legendary', 'mythic'];
export const FX_FRAMES = {
  slash_d: 5, slash_u: 5, slash_s: 5, heavy_d: 6, heavy_u: 6, heavy_s: 6,
  impact: 4, spark: 4, sparkle: 6, splash: 5, poof: 6, glint: 5, levelup: 8, mythic: 8, discover_ring: 6, dust: 5,
};
for (const r of RAR) { FX_FRAMES['sparkle_' + r] = 6; FX_FRAMES['discover_ring_' + r] = 6; }
export const FX_FPS = {
  slash_d: 24, slash_u: 24, slash_s: 24, heavy_d: 20, heavy_u: 20, heavy_s: 20,
  impact: 20, spark: 20, sparkle: 12, splash: 14, poof: 12, glint: 16, levelup: 12, mythic: 12, discover_ring: 14, dust: 14,
};
for (const r of RAR) { FX_FPS['sparkle_' + r] = 12; FX_FPS['discover_ring_' + r] = 14; }

const pc = (w, h) => new PixelCanvas(w, h);
// alpha quantised to crisp steps so translucent FX still read as pixel art
const qa = a => a <= 0.05 ? 0 : a < 0.3 ? 0.25 : a < 0.6 ? 0.5 : a < 0.85 ? 0.75 : 1;
function put(p, x, y, c, a = 1) { const q = qa(a); if (q > 0) p.blend(x, y, c, q); }
function hexA(c) { return c; }

// ---- sword arcs ------------------------------------------------------------------------------
// Polar crescent around the pivot. dir angle (canvas radians, y down): d = PI/2, u = -PI/2, s = 0.
function arc(f, n, { size, R, thick, span, dirA, cols, heavy = false }) {
  const p = pc(size, size), c = size / 2;
  const prog = [[0, 0.3], [0, 0.7], [0.1, 1], [0.55, 1], [0.85, 1], [0.95, 1]][f] || [1, 1];
  const fade = f >= n - 2 ? (f === n - 1 ? 0.45 : 0.75) : 1;
  const a0 = dirA - span / 2;
  for (let y = 0; y < size; y++) for (let x = 0; x < size; x++) {
    const dx = x + .5 - c, dy = y + .5 - c, r = Math.hypot(dx, dy);
    let th = Math.atan2(dy, dx) - a0; th = ((th % TAU) + TAU) % TAU; const u = th / span;   // 0..1 along the swing
    if (u > 1) continue;
    if (u < prog[0] || u > prog[1]) continue;
    const k = (u - prog[0]) / Math.max(0.001, prog[1] - prog[0]);               // 0 tail .. 1 head
    const tk = thick * (0.25 + 0.75 * Math.pow(k, 0.7));
    const inner = R - tk, outer = R + 1;
    if (r < inner || r > outer) continue;
    const e = (r - inner) / (outer - inner);                                      // 0 inner .. 1 outer edge
    let col = e > 0.72 ? cols[0] : e > 0.38 ? cols[1] : cols[2];
    if (k > 0.82 && e > 0.3) col = cols[0];                                      // hot leading edge
    let a = (0.6 + 0.4 * k) * fade;
    if (e < 0.38) a *= 0.8;
    if (k < 0.3) a *= 0.75;
    if (f >= n - 2 && hash2(x, y, f) > 0.6 && e < 0.6) continue;                 // dissolving trail
    put(p, x, y, col, a);
  }
  // speed lines / sparks at the head
  const headA = a0 + span * prog[1];
  if (f <= n - 3) for (let i = 0; i < (heavy ? 4 : 2); i++) {
    const rr = R - 1 - i * 2.2 - (heavy ? 1 : 0), x = Math.round(c + Math.cos(headA + 0.08) * rr - .5), y = Math.round(c + Math.sin(headA + 0.08) * rr - .5);
    put(p, x, y, '#ffffff', 1);
  }
  if (heavy && f >= 1 && f <= 4) {
    for (let i = 0; i < 5; i++) {
      const aa = headA - 0.25 + hash2(i, f, 3) * 0.5, rr = R + 2 + hash2(f, i, 5) * 5 + f;
      put(p, Math.round(c + Math.cos(aa) * rr), Math.round(c + Math.sin(aa) * rr), i & 1 ? cols[3] : '#ffffff', 1);
    }
  }
  return p;
}
const SLASH_COLS = ['#ffffff', '#d8f0ff', '#7ab8f0'];
const HEAVY_COLS = ['#fffbe8', '#ffd870', '#ff9a3c', '#ffe58a'];

// ---- bursts --------------------------------------------------------------------------------------
function impact(f) {
  const p = pc(17, 17), c = 8;
  const L = [3, 7, 8, 6][f], core = [2.2, 1.6, 1, 0][f];
  for (let y = 0; y < 17; y++) for (let x = 0; x < 17; x++) { const d = Math.hypot(x - c, y - c); if (d <= core) put(p, x, y, d < core * 0.6 ? '#ffffff' : '#ffe9a8', 1); }
  if (f >= 1) for (let i = 1; i <= L; i++) {
    const a = f === 3 ? 0.5 : 1, col = i < L * 0.5 ? '#ffffff' : i < L * 0.8 ? '#ffe58a' : '#f2a03c';
    if (f === 3 && i < 3) continue;
    put(p, c + i, c, col, a); put(p, c - i, c, col, a); put(p, c, c + i, col, a); put(p, c, c - i, col, a);
    if (i <= L * 0.55) { const dd = Math.round(i * 0.75); put(p, c + dd, c + dd, col, a * 0.75); put(p, c - dd, c - dd, col, a * 0.75); put(p, c + dd, c - dd, col, a * 0.75); put(p, c - dd, c + dd, col, a * 0.75); }
  }
  if (f === 2) for (let k = 0; k < 16; k++) { const a = k / 16 * TAU; put(p, Math.round(c + Math.cos(a) * 6), Math.round(c + Math.sin(a) * 6), '#fff4d0', 0.5); }
  return p;
}
function spark(f) {
  const p = pc(15, 15), c = 7;
  for (let i = 0; i < 7; i++) {
    const a = -Math.PI / 2 + (hash2(i, 1, 1) - .5) * 2.6 + (i % 2 ? 0.4 : -0.4), sp = 0.7 + hash2(1, i, 2) * 0.6;
    const r0 = (1 + f * 1.9) * sp, len = Math.max(1, 3 - f);
    for (let j = 0; j < len; j++) { const r = r0 + j; const x = Math.round(c + Math.cos(a) * r), y = Math.round(c + Math.sin(a) * r + f * f * 0.35); put(p, x, y, j === 0 ? '#fff8d8' : f > 1 ? '#f27d1c' : '#ffc850', f === 3 ? 0.6 : 1); }
  }
  if (f === 0) { put(p, c, c, '#ffffff'); put(p, c + 1, c, '#ffe58a'); put(p, c - 1, c, '#ffe58a'); put(p, c, c - 1, '#ffe58a'); }
  return p;
}
function twinkle(f, core, mid, size = 9) {
  const p = pc(size, size), c = size >> 1;
  const arm = [0, 1, 3, 4, 2, 1][f], diag = f === 2 || f === 3;
  put(p, c, c, core, f === 5 ? 0.5 : 1);
  for (let i = 1; i <= arm; i++) { const col = i <= 1 ? core : mid, a = i === arm && arm > 2 ? 0.5 : 1; put(p, c + i, c, col, a); put(p, c - i, c, col, a); put(p, c, c + i, col, a); put(p, c, c - i, col, a); }
  if (diag) { put(p, c + 1, c + 1, mid, 0.75); put(p, c - 1, c - 1, mid, 0.75); put(p, c + 1, c - 1, mid, 0.75); put(p, c - 1, c + 1, mid, 0.75); }
  return p;
}
function splash(f) {
  const p = pc(17, 15), cx = 8, by = 12;
  const W = ['#2c7f99', '#7ccbc8', '#c4ece0', '#ffffff'];
  // ripple ring
  const rr = 2 + f * 1.4;
  for (let k = 0; k < 24; k++) { const a = k / 24 * TAU; put(p, Math.round(cx + Math.cos(a) * rr), Math.round(by + Math.sin(a) * rr * 0.35), k < 12 ? W[1] : W[2], f >= 3 ? 0.5 : 0.85); }
  // crown droplets rising then falling
  const drops = [[-4, 1], [-2, 1.4], [0, 1.6], [2, 1.4], [4, 1]];
  drops.forEach(([dx, v], i) => {
    const t = f / 4, x = Math.round(cx + dx * (0.6 + t)), y = Math.round(by - v * 7 * t * (2 - t * 1.6) - 1);
    put(p, x, y, W[3], f === 4 ? 0.5 : 1); if (f < 3) put(p, x, y + 1, W[1], 0.75);
  });
  if (f <= 1) { for (let y = by - 3 - f * 2; y <= by; y++) put(p, cx, y, W[2], 0.75); }
  return p;
}
function poof(f) {
  const p = pc(21, 21), c = 10;
  const puffs = [[0, 0, 3], [-4, 1, 2.4], [4, 1, 2.4], [-2, -3, 2.2], [3, -3, 2], [0, 3, 2]];
  const grow = [0.5, 0.85, 1.1, 1.3, 1.45, 1.55][f], fade = [1, 1, 0.9, 0.7, 0.45, 0.25][f];
  for (let y = 0; y < 21; y++) for (let x = 0; x < 21; x++) {
    let inside = 0, lit = 0;
    for (const [dx, dy, r] of puffs) { const d = Math.hypot(x + .5 - (c + .5 + dx * grow), y + .5 - (c + .5 + dy * grow - f * 0.6)) / (r * grow); if (d < 1) { inside = Math.max(inside, 1 - d); lit = Math.max(lit, (dx * -0.4 + dy * -0.6 + 1) * (1 - d)); } }
    if (!inside) continue;
    if (f >= 3 && hash2(x, y, 17) < (f - 2) * 0.22) continue;
    const col = lit > 0.9 ? '#fffaf2' : lit > 0.45 ? '#e0d8e4' : '#a89cb4';
    put(p, x, y, inside < 0.2 ? '#8a7e98' : col, fade);
  }
  return p;
}
function glint(f) {
  const p = pc(11, 11), c = 5;
  const r = [1, 2, 4, 2, 1][f];
  put(p, c, c, '#ffffff');
  for (let i = 1; i <= r; i++) { const a = i === r ? 0.5 : 1; put(p, c + i, c - i, '#ffffff', a); put(p, c - i, c + i, '#ffffff', a); if (i <= r - 2) { put(p, c + i, c + i, '#fff4d0', 0.5); put(p, c - i, c - i, '#fff4d0', 0.5); } }
  if (f === 2) { put(p, c + 1, c, '#fff4d0', 0.75); put(p, c - 1, c, '#fff4d0', 0.75); put(p, c, c + 1, '#fff4d0', 0.75); put(p, c, c - 1, '#fff4d0', 0.75); }
  return p;
}
function dust(f) {
  const p = pc(13, 9), cx = 6, by = 7;
  const D = ['#8a7058', '#b8a080', '#e0d0b0'];
  const puffs = [[-3, 0, 1.6], [3, 0, 1.6], [0, -1, 1.9], [-5, 1, 1], [5, 1, 1]];
  const g = [0.6, 1, 1.25, 1.4, 1.5][f], fade = [1, 0.9, 0.7, 0.5, 0.25][f];
  for (let y = 0; y < 9; y++) for (let x = 0; x < 13; x++) {
    let ins = 0; for (const [dx, dy, r] of puffs) { const d = Math.hypot(x + .5 - (cx + .5 + dx * g), y + .5 - (by + dy - f * 0.5)) / (r * g); if (d < 1) ins = Math.max(ins, 1 - d); }
    if (!ins) continue; if (f >= 3 && hash2(x, y, 23) < 0.35) continue;
    put(p, x, y, ins > 0.55 ? D[2] : ins > 0.25 ? D[1] : D[0], fade);
  }
  return p;
}
function levelup(f) {
  const W = 33, H = 49, p = pc(W, H), cx = 16, by = 46;
  const cols = ['#fff8e0', '#ffe58a', '#f2b630'];
  // beams: columns of light rising and fading
  const beams = [[-9, 0.6], [-5, 0.9], [-1, 1], [3, 0.85], [7, 0.7], [10, 0.5]];
  beams.forEach(([dx, s], i) => {
    const ph = (f / 8 + i * 0.13) % 1, top = by - Math.round((10 + 34 * ph) * s), len = Math.round(6 + 10 * s);
    for (let y = top; y < top + len && y <= by; y++) {
      const t = (y - top) / len, fade = 1 - ph * 0.35;
      if (t > 0.55 && hash2(cx + dx, y, f + i * 8) < (t - 0.55) * 2.2) continue;   // tail dissolves instead of going muddy
      put(p, cx + dx, y, t < 0.25 ? cols[0] : t < 0.6 ? cols[1] : cols[2], (t < 0.25 ? 1 : 0.85) * fade);
      if (s > 0.8 && t < 0.6) put(p, cx + dx + 1, y, cols[1], 0.55 * fade);
    }
  });
  // base ring + upward sparkles
  const rr = 6 + f * 1.2;
  for (let k = 0; k < 32; k++) { const a = k / 32 * TAU; put(p, Math.round(cx + Math.cos(a) * rr), Math.round(by + Math.sin(a) * rr * 0.32), k % 4 === 0 ? cols[0] : cols[2], 1 - f / 9); }
  for (let i = 0; i < 4; i++) { const x = cx - 10 + Math.round(hash2(i, 7, 1) * 20), y = by - 8 - ((f * 5 + i * 9) % 36); put(p, x, y, '#ffffff'); put(p, x + 1, y, cols[1], 0.5); put(p, x - 1, y, cols[1], 0.5); put(p, x, y - 1, cols[1], 0.5); put(p, x, y + 1, cols[1], 0.5); }
  return p;
}
function mythic(f) {
  const S = 49, p = pc(S, S), c = 24;
  const M = ['#ffffff', '#ffd0f0', '#ff6aa8', '#ea3f7e', '#a8f0ff', '#ffe58a'];
  const g = [0.25, 0.55, 0.85, 1, 1.08, 1.14, 1.18, 1.2][f], fade = [1, 1, 1, 1, 0.85, 0.65, 0.45, 0.25][f];
  // core flash
  const cr = [4, 3, 2.5, 2, 1.5, 1, 0, 0][f];
  for (let y = 0; y < S; y++) for (let x = 0; x < S; x++) { const d = Math.hypot(x - c, y - c); if (d <= cr) put(p, x, y, d < cr * 0.5 ? M[0] : M[1], 1); }
  // eight-point crown star: long cardinal rays (white/pink), short diagonals (cyan/gold), slowly turning
  const rot = f * 0.06;
  for (let k = 0; k < 8; k++) {
    const a = k / 8 * TAU + rot, len = (k % 2 ? 9 : 17) * g, col = k % 2 ? (k % 4 === 1 ? M[4] : M[5]) : M[2];
    for (let i = 2; i < len; i++) { const t = i / len; put(p, Math.round(c + Math.cos(a) * i), Math.round(c + Math.sin(a) * i), t < 0.35 ? M[0] : t < 0.7 ? M[1] : col, fade * (1 - t * 0.5)); }
  }
  // rune ring of glyph dots, counter-rotating
  const R = 8 + f * 2.2;
  if (f >= 2) for (let k = 0; k < 12; k++) {
    const a = k / 12 * TAU - f * 0.18, x = Math.round(c + Math.cos(a) * R), y = Math.round(c + Math.sin(a) * R);
    const col = k % 3 === 0 ? M[4] : M[2];
    put(p, x, y, col, fade); if (k % 2 === 0) { put(p, x + 1, y, col, fade * 0.6); put(p, x, y - 1, col, fade * 0.6); } else put(p, x - 1, y + 1, M[1], fade * 0.6);
  }
  // outer shockwave
  if (f >= 3) { const r2 = 12 + (f - 3) * 4; for (let k = 0; k < 64; k++) { const a = k / 64 * TAU; if (k % 3 === 2) continue; put(p, Math.round(c + Math.cos(a) * r2), Math.round(c + Math.sin(a) * r2), M[3], fade * 0.8); } }
  // petals / sparks flung outward
  for (let i = 0; i < 6; i++) { const a = i / 6 * TAU + 0.3, r = 6 + f * 2.6; if (f < 2) continue; const x = Math.round(c + Math.cos(a) * r), y = Math.round(c + Math.sin(a) * r); put(p, x, y, M[0], fade); put(p, x + 1, y, M[1], fade * 0.5); }
  return p;
}
function ring(f, cols) {
  const W = 41, H = 25, p = pc(W, H), cx = 20, cy = 12;
  const r = 3 + f * 3.2, fade = [1, 1, 0.9, 0.7, 0.45, 0.25][f];
  for (let k = 0; k < 96; k++) {
    const a = k / 96 * TAU, x = Math.round(cx + Math.cos(a) * r), y = Math.round(cy + Math.sin(a) * r * 0.45);
    put(p, x, y, Math.sin(a) < 0 ? cols[1] : cols[0], fade);
    if (f <= 2) put(p, Math.round(cx + Math.cos(a) * (r - 1)), Math.round(cy + Math.sin(a) * (r - 1) * 0.45), cols[2], fade * 0.5);
  }
  for (let i = 0; i < 6; i++) { const a = i / 6 * TAU + f * 0.2, x = Math.round(cx + Math.cos(a) * (r + 1)), y = Math.round(cy + Math.sin(a) * (r + 1) * 0.45) - f; put(p, x, y, '#ffffff', fade); }
  return p;
}
const RING_COLS = { base: ['#fff8e0', '#ffe58a', '#f2b630'] };
for (const r of RAR) { const R = RARITY[r]; RING_COLS[r] = ['#ffffff', R.glow || R.color, R.color]; }

registerBaker('fx', A => {
  const add = (name, frames, fn, anchor) => { for (let f = 0; f < frames; f++) { const c = fn(f); A.add(`fx:${name}:${f}`, c, anchor ? anchor(c) : { ox: c.w >> 1, oy: c.h >> 1 }); } };
  const DIRS = { d: Math.PI / 2, u: -Math.PI / 2, s: 0 };
  for (const d in DIRS) {
    add('slash_' + d, FX_FRAMES['slash_' + d], f => arc(f, 5, { size: 40, R: 15, thick: 5, span: Math.PI * 0.95, dirA: DIRS[d], cols: SLASH_COLS }));
    add('heavy_' + d, FX_FRAMES['heavy_' + d], f => arc(f, 6, { size: 52, R: 20, thick: 8, span: Math.PI * 1.35, dirA: DIRS[d], cols: HEAVY_COLS, heavy: true }));
  }
  add('impact', 4, impact); add('spark', 4, spark);
  add('sparkle', 6, f => twinkle(f, '#ffffff', '#ffe9a8'));
  for (const r of RAR) { const R = RARITY[r]; add('sparkle_' + r, 6, f => twinkle(f, '#ffffff', R.glow || R.color)); }
  add('splash', 5, splash, c => ({ ox: 8, oy: 12 }));
  add('poof', 6, poof); add('glint', 5, glint);
  add('dust', 5, dust, () => ({ ox: 6, oy: 7 }));
  add('levelup', 8, levelup, () => ({ ox: 16, oy: 46 }));
  add('mythic', 8, mythic);
  add('discover_ring', 6, f => ring(f, RING_COLS.base));
  for (const r of RAR) add('discover_ring_' + r, 6, f => ring(f, RING_COLS[r]));
});
