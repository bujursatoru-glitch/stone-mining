// Greenhaven buildings (atlas group 'zone:greenhaven'). Prop defs: src/data/props/buildings.js.
//
// Look: Japanese-mountain-village timber + stone architecture. Thatch, kawara tile, cedar shingle
// and verdigris copper roofs; plaster walls with dark timber frames; warm-lit shoji windows; paper
// lanterns; moss, grime and weathering; coloured outlines; contact shadows cast to the lower right
// (top-left light). Every building is painted at 1 game px (never scaled).
//
// Anchor (ox, oy) = bottom-centre of the facade, exactly under the door, so the prop anchor, the
// door and the interaction rect all line up. The sprite may extend a few px below the anchor (door
// step, front steps, contact shadow).
import { registerBaker } from '../../render/atlas.js';
import { PixelCanvas } from '../pixel.js';
import { P } from '../palette.js';
import { fbm, bayer } from '../noise.js';
import { hash2 } from '../../core/rng.js';
import { darkOf, rockPlanes, maskFn } from './kit.js';
import DEFS from '../../data/props/buildings.js';

// ---------------------------------------------------------------- ramps (dark -> light) ----
const TIM = ['#1c100e', '#2e1b17', '#45291f', '#5e3a29', '#7a4f34', '#986a45', '#b88a5c'];   // stained timber
const OLD = ['#1d1716', '#332824', '#4b3c33', '#665343', '#837058', '#a08c70', '#bfae8e'];   // weathered grey wood
const WARM = ['#24150f', '#3e2618', '#5c3a22', '#7c5230', '#9c6c3e', '#bc8a52', '#d8aa6c'];  // fresh pine boards
const PLA = ['#3b2e36', '#675a5e', '#988a86', '#bfb2a2', '#d8ccb6', '#ebe1ca', '#f8f2e0'];   // lime plaster
const STO = ['#1e1b21', '#34303a', '#4b4650', '#655f66', '#807a7c', '#9d9693', '#bfb8ae'];   // field stone
const STL = ['#2a2630', '#4a4450', '#6e6670', '#928a8c', '#b2aaa4', '#cec6ba', '#e8e2d4'];   // pale ashlar
const THA = ['#2a1d17', '#45301f', '#64482a', '#846436', '#a48244', '#c2a25c', '#dcc282'];   // weathered rice-straw thatch
const KAW = ['#14182a', '#1f263c', '#2d3854', '#3f4d6e', '#56668a', '#7486a4', '#9cacc2'];   // slate-blue kawara
const CHR = ['#17171d', '#25242f', '#35333f', '#484657', '#5f5c72', '#7b778e', '#9e9bb0'];   // soot-dark tile (forge)
const TER = ['#2a1016', '#481a1e', '#6c2926', '#913b30', '#b25541', '#cf7756', '#e8a07a'];   // terracotta tile
const VER = ['#0f2125', '#183a3c', '#23544f', '#31705f', '#4a8e72', '#6eae88', '#a2d0a2'];   // verdigris copper
const SHG = ['#1e1413', '#33231e', '#4c3427', '#674832', '#835e40', '#a07a52', '#bf9a6c'];   // cedar shingle
const BRN = ['#240e14', '#45161c', '#6c2226', '#913230', '#b0473a', '#cc664c', '#e28c66'];   // barn red
const CRM = ['#4a3e3a', '#7a6c62', '#a89a8a', '#cfc2ac', '#e8dcc4', '#f8f0dc'];              // cream trim / canvas
const GLS = ['#10202e', '#18344a', '#22506a', '#357486', '#5a9ea6', '#9cd0cc', '#dcf4ec'];   // glass
const GLW = ['#5a2410', '#9a4a16', '#d0781e', '#f2a63a', '#ffd36a', '#fff0b4'];              // fire / lamp glow
const PAP = ['#a8643a', '#d08e4e', '#eab872', '#f8d898', '#fff0c8'];                         // lit shoji paper
const MOSS = ['#12241a', '#1c3a26', '#2a5430', '#3e723a', '#5a9244', '#80b252', '#aed070'];
const IND = ['#121733', '#1c2552', '#2a3a7a', '#3e55a2', '#5c78c4', '#86a2e0'];              // indigo noren
const TEAL = ['#0f2628', '#173e40', '#20585a', '#2e7676', '#47968e', '#72b8a8'];
const FRM = ['#262c30', '#4a545c', '#77828a', '#a8b2b4', '#d4dad6', '#f2f4ee'];              // painted frame (greenhouse)
const SACK = ['#3e2c1c', '#6a5034', '#94744c', '#b89868', '#d4b888'];
const MET = P.metal, GOLD = P.gold, LEAF = P.leaf, GRS = P.grass;
const SHADOW = '#1c1029';
const INTERIOR = ['#120d14', '#1d1520', '#2a1e26', '#3a2a2a'];

const clamp = (v, a, b) => (v < a ? a : v > b ? b : v);
const H = hash2;
const ri = (R, i) => R[clamp(Math.round(i), 0, R.length - 1)];

// ---------------------------------------------------------------- low-level helpers --------
const solid = (p, x, y) => p.alpha(x, y) > 200;
function dk(p, x, y, a, c = SHADOW) { if (solid(p, x, y)) p.blend(x, y, c, a); }
function dkRect(p, x, y, w, h, a, c = SHADOW) { for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) dk(p, x + i, y + j, a, c); }
function glow(p, cx, cy, r, c, a, onlySolid = true) {
  for (let y = Math.floor(cy - r); y <= Math.ceil(cy + r); y++) for (let x = Math.floor(cx - r); x <= Math.ceil(cx + r); x++) {
    const d = Math.hypot(x - cx, y - cy); if (d > r) continue;
    if (onlySolid ? solid(p, x, y) : true) p.blend(x, y, c, a * (1 - d / r));
  }
}
// fbm-mottled fill from a ramp
function tex(p, x, y, w, h, R, o = {}) {
  const { base = 3, amp = 1.2, seed = 1, sx = 6, sy = 6, dith = 0.5, lo = 1, hi = R.length - 1, gy = 0 } = o;
  for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
    const X = x + i, Y = y + j;
    const n = fbm(X * 6 / sx, Y * 6 / sy, { seed, scale: 6, octaves: 2 });
    const t = base + (n - 0.5) * 2 * amp + (bayer(X, Y) - 0.5) * dith - gy * j / Math.max(1, h);
    p.set(X, Y, R[clamp(Math.round(t), lo, hi)]);
  }
}
// cylindrical shading of an already painted region (towers)
function cyl(p, x0, x1, y0, y1) {
  for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
    if (!solid(p, x, y)) continue; const u = (x - x0) / Math.max(1, x1 - x0);
    if (u < 0.3) p.blend(x, y, '#fff2c8', (0.3 - u) * 0.55);
    else if (u > 0.55) p.blend(x, y, SHADOW, (u - 0.55) * 0.85);
  }
}
// coloured outline around fully opaque pixels; the top-left (lit) side is a touch lighter
function outlineCol(p) {
  const src = p.data.slice(), W = p.w, Hh = p.h;
  const at = (x, y) => (x < 0 || y < 0 || x >= W || y >= Hh) ? 0 : src[y * W + x];
  for (let y = 0; y < Hh; y++) for (let x = 0; x < W; x++) {
    if (at(x, y) >>> 24) continue;
    const r = at(x + 1, y), b = at(x, y + 1), l = at(x - 1, y), t = at(x, y - 1);
    const sr = (r >>> 24) >= 200, sb = (b >>> 24) >= 200, sl = (l >>> 24) >= 200, st = (t >>> 24) >= 200;
    if (!(sr || sb || sl || st)) continue;
    const v = st ? t : sl ? l : sr ? r : b;
    p.set(x, y, darkOf(v, (sr || sb) && !(sl || st) ? 0.7 : 1));
  }
  return p;
}
// paint on a separate layer, outline it, composite (keeps props readable against walls)
function lay(p, fn) { const L = new PixelCanvas(p.w, p.h); fn(L); outlineCol(L); p.draw(L); return p; }
// contact shadow: band under the facade + cast shadow to the right (light from top-left)
function groundShade(p, x0, x1, by, { right = 6, depth = 3, top = by - 24 } = {}) {
  const A = ['#1c102970', '#1c102950', '#1c102930', '#1c102918'];
  for (let j = 0; j < depth; j++) for (let x = x0 - 1 + j; x <= x1 + right - j; x++) if (!p.alpha(x, by + j)) p.set(x, by + j, A[Math.min(3, j)]);
  for (let y = top; y < by; y++) {
    const k = (y - top) / Math.max(1, by - top), wd = Math.round(right * Math.min(1, k * 1.4));
    let edge = x1; while (edge > x0 && !solid(p, edge, y)) edge--;
    for (let i = 1; i <= wd; i++) if (!p.alpha(edge + i, y)) p.set(edge + i, y, i === 1 ? A[1] : A[2]);
  }
}
// grass tufts / weeds growing against the base (ground line y)
function tufts(p, x, y, w, seed, n = 4) {
  for (let k = 0; k < n; k++) {
    const tx = x + Math.floor(H(k, seed, 1) * w), blades = 3 + (H(k, seed, 2) * 3 | 0);
    for (let b = 0; b < blades; b++) {
      const bx = tx + b - (blades >> 1), hgt = 2 + (H(b, k, seed) * 3 | 0), lean = H(b, seed, k) < 0.5 ? -1 : 1;
      for (let j = 0; j < hgt; j++) p.set(bx + (j === hgt - 1 && hgt > 2 ? lean : 0), y - j, GRS[j === hgt - 1 ? 5 : j === 0 ? 2 : 3 + (b & 1)]);
    }
  }
}
// moss growing upward from row y
function mossLine(p, x, y, w, seed, dens = 0.45) {
  for (let i = 0; i < w; i++) {
    const n = fbm(x + i, y * 0.7, { seed, scale: 4, octaves: 2 });
    if (n < 1 - dens) continue;
    const hgt = n > 0.78 ? 3 : n > 0.64 ? 2 : 1;
    for (let j = 0; j < hgt; j++) p.set(x + i, y - j, MOSS[j === hgt - 1 ? 4 : 3]);
    if (H(i, seed, 3) < 0.25) p.set(x + i, y - hgt + 1, MOSS[5]);
    if (!p.alpha(x + i, y + 1)) continue;
    if (H(i, seed, 4) < 0.4) p.set(x + i, y + 1, MOSS[2]);
  }
}

// ---------------------------------------------------------------- materials ----------------
function postV(p, x, y, h, T = TIM, w = 3) {
  for (let j = 0; j < h; j++) {
    p.set(x, y + j, T[5]); if (w > 2) p.set(x + 1, y + j, H(x, (y + j) >> 2, 77) < 0.15 ? T[3] : T[4]);
    p.set(x + w - 1, y + j, T[2]);
  }
}
function beamH(p, x, y, w, T = TIM, t = 3) {
  for (let i = 0; i < w; i++) {
    p.set(x + i, y, T[5]);
    if (t > 2) p.set(x + i, y + 1, H((x + i) >> 2, y, 78) < 0.15 ? T[3] : T[4]);
    p.set(x + i, y + t - 1, T[2]);
  }
}
function plaster(p, x, y, w, h, seed, R = PLA) {
  tex(p, x, y, w, h, R, { base: 4, amp: 0.85, seed, sx: 9, sy: 5, dith: 0.8, lo: 3, hi: 5 });
  for (let i = 0; i < w; i++) {                                  // splash grime along the base
    const g = 2 + Math.floor(H(i >> 1, seed, 5) * 4);
    for (let j = 0; j < g; j++) if (bayer(x + i, y + h - 1 - j) < 0.6 - j * 0.13) p.set(x + i, y + h - 1 - j, R[j < 2 ? 2 : 3]);
  }
  const nc = Math.max(1, (w * h / 420) | 0);                     // hairline cracks
  for (let k = 0; k < nc; k++) {
    let cx = x + 2 + (H(k, seed, 6) * (w - 4) | 0), cy = y + 2 + (H(seed, k, 7) * Math.max(1, h - 8) | 0);
    for (let s = 0; s < 4; s++) { p.set(cx, cy, R[3]); if (s === 1) p.set(cx + 1, cy, R[2]); cx += H(k, s, seed) < 0.5 ? 1 : 0; cy++; }
  }
}
function boards(p, x, y, w, h, R, seed, bw = 5) {
  const N = R.length - 1;
  for (let i = 0; i < w; i++) {
    const k = Math.floor(i / bw), r = i % bw, b = H(k, seed, 11) < 0.35 ? 3 : 4, joint = y + 3 + (H(k, seed, 15) * (h - 6) | 0);
    for (let j = 0; j < h; j++) {
      let c = b;
      if (r === bw - 1) c = 1; else if (r === 0) c = b + 1;
      else if (H(k * 13 + r, Math.floor((j + H(k, seed, 12) * 9) / 3), seed) < 0.1) c = b - 1;
      if (y + j === joint && r !== bw - 1) c = 1; else if (y + j === joint + 1 && r !== bw - 1) c = b + 1;
      if (j >= h - 3 && r !== bw - 1 && bayer(x + i, y + j) < 0.65) c -= (j === h - 1 ? 2 : 1);
      p.set(x + i, y + j, R[clamp(c, 0, N)]);
    }
    if (r === 1 && h > 6) { p.set(x + i, y + 1, MET[2]); p.set(x + i, y + h - 2, MET[2]); }   // nails
  }
}
function logs(p, x, y, w, h, R, seed, lh = 5) {
  const prof = [3, 5, 4, 3, 1], N = R.length - 1;
  for (let j = 0; j < h; j++) {
    const row = Math.floor(j / lh), r = j % lh, dark = H(row, seed, 14) < 0.3 ? 1 : 0;
    for (let i = 0; i < w; i++) {
      let c = prof[r] - (r > 0 && r < 4 ? dark : 0);
      if (r >= 1 && r <= 3 && H(Math.floor((i + row * 7) / 3), row * 5 + r, seed) < 0.15) c -= 1;
      if (r === 2 && H(i, row, seed + 9) < 0.03) c = 1;            // checking crack
      p.set(x + i, y + j, R[clamp(c, 0, N)]);
    }
    if (r >= 1 && r <= 3) {                                        // protruding log ends at the corners
      const END = ['#6e5236', '#a8865a', '#c8a876'];
      for (const ex of [x - 2, x + w]) { p.set(ex, y + j, END[r === 2 ? 2 : 1]); p.set(ex + 1, y + j, END[r === 2 ? 1 : 0]); }
    }
  }
}
function stoneBlock(p, x, y, w, h, R, s, base = 3) {
  if (w < 1 || h < 1) return; const N = R.length - 1;
  const t = base + (H(s, 1, 3) < 0.25 ? -1 : H(s, 2, 3) > 0.82 ? 1 : 0);
  for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
    if (w > 2 && h > 2 && ((i === 0 && j === 0) || (i === w - 1 && j === h - 1))) continue;
    let c = t;
    if (j === 0 || i === 0) c = t + 1; else if (j === h - 1 || i === w - 1) c = t - 1;
    if (H(x + i, y + j, s) < 0.08) c -= 1;
    p.set(x + i, y + j, R[clamp(c, 1, N)]);
  }
  if (w > 3 && h > 2) p.set(x + 1, y + 1, R[clamp(t + 2, 1, N)]);
}
function masonry(p, x, y, w, h, R, seed, o = {}) {
  const { minW = 5, maxW = 10, rows = [4, 5], base = 3, moss = 0.3 } = o;
  p.rect(x, y, w, h, R[1]);
  let yy = y, row = 0;
  while (yy < y + h) {
    const rh = rows[(H(row, seed, 1) * rows.length) | 0];
    let xx = x - ((H(row, seed, 2) * minW) | 0);
    while (xx < x + w) {
      const sw = minW + ((H(xx, row, seed) * (maxW - minW + 1)) | 0);
      const a = Math.max(xx, x), b = Math.min(xx + sw - 1, x + w), hh = Math.min(rh - 1, y + h - yy);
      stoneBlock(p, a, yy, b - a, hh, R, seed + xx * 3 + row * 17, base);
      xx += sw;
    }
    yy += rh; row++;
  }
  if (moss > 0) mossLine(p, x, y + h - 1, w, seed + 5, moss);
}
function ashlar(p, x, y, w, h, R, seed, bw = 9, bh = 5, base = 4) {
  p.rect(x, y, w, h, R[2]);
  for (let row = 0; row * bh < h; row++) {
    const off = (row % 2) * (bw >> 1);
    for (let bx = -off; bx < w; bx += bw) {
      const a = Math.max(0, bx), b = Math.min(w, bx + bw - 1);
      stoneBlock(p, x + a, y + row * bh, b - a, Math.min(bh - 1, h - row * bh), R, seed + row * 31 + bx, base);
    }
  }
}

// ---------------------------------------------------------------- openings -----------------
// Shoji window (lit paper + lattice) with sill, optional shutters and flower box.
function shoji(p, x, y, w, h, o = {}) {
  const { T = TIM, lit = true, shut = null, box = null, seed = 1 } = o;
  p.rect(x - 1, y - 1, w + 2, h + 2, T[1]);
  for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
    const d = Math.hypot((i - (w - 1) / 2) / w, (j - h * 0.6) / h) + (bayer(x + i, y + j) - 0.5) * 0.12;
    let c = lit ? (d < 0.22 ? 4 : d < 0.4 ? 3 : d < 0.55 ? 2 : 1) : 1;
    if (i % 3 === 2 || j % 3 === 2) c = -1;
    p.set(x + i, y + j, c < 0 ? T[lit ? 3 : 2] : PAP[c]);
  }
  for (let i = -2; i <= w + 1; i++) { p.set(x + i, y - 2, T[4]); p.set(x + i, y + h + 1, T[5]); p.set(x + i, y + h + 2, T[2]); }
  if (shut) {
    const sides = shut === 'both' ? [-1, 1] : shut === 'left' ? [-1] : [1];
    for (const sd of sides) {
      const sx = sd < 0 ? x - 5 : x + w + 1;
      for (let j = -1; j <= h; j++) for (let i = 0; i < 4; i++) p.set(sx + i, y + j, T[i === 0 ? 5 : i === 3 ? 2 : (j % 3 === 1 ? 2 : 4)]);
    }
  }
  if (box) {
    const by = y + h + 3;
    for (let i = -1; i <= w; i++) { p.set(x + i, by, WARM[5]); p.set(x + i, by + 1, WARM[3]); p.set(x + i, by + 2, WARM[2]); }
    for (let i = -1; i <= w; i++) {
      const hgt = 1 + (H(i, seed, 21) * 3 | 0);
      for (let j = 0; j < hgt; j++) p.set(x + i, by - 1 - j, LEAF[j === hgt - 1 ? 5 : 3]);
      if (H(i, seed, 22) < 0.45) { p.set(x + i, by - hgt - (H(i, seed, 23) < 0.5 ? 0 : 1), box[1]); if (H(i, seed, 24) < 0.5) p.set(x + i, by - hgt, box[0]); }
    }
  }
}
// Glass window: lit (warm interior), cool reflection, optional arch, bars and mullions.
function winGlass(p, x, y, w, h, o = {}) {
  const { T = TIM, lit = true, arch = false, bars = 0, cross = true, forge = false } = o;
  p.rect(x - 1, y - 1, w + 2, h + 2, T[1]);
  if (arch) { const r = w / 2 + 1; for (let j = 0; j < Math.ceil(r); j++) for (let i = -1; i <= w; i++) { const dx = i - (w - 1) / 2, dy = Math.ceil(r) - j; if (dx * dx + dy * dy <= r * r) p.set(x + i, y - 1 - dy + 0, T[1]); } }
  const top = arch ? y - Math.ceil(w / 2) : y;
  for (let j = top; j < y + h; j++) for (let i = 0; i < w; i++) {
    if (arch && j < y) { const dx = i - (w - 1) / 2, dy = y - j; if (dx * dx + dy * dy > (w / 2) * (w / 2)) continue; }
    const v = (j - top) / (y + h - top);
    let c;
    if (forge) c = GLW[clamp(Math.round(4 - v * 3 + (bayer(x + i, j) - 0.5)), 1, 4)];
    else if (lit) c = v > 0.45 ? PAP[clamp(Math.round(1 + v * 2.5 + (bayer(x + i, j) - 0.5)), 1, 3)] : GLS[clamp(Math.round(2 + (bayer(x + i, j) - 0.5)), 1, 3)];
    else c = GLS[clamp(Math.round(2 + v + (bayer(x + i, j) - 0.5)), 1, 3)];
    if (!forge && ((i + (j - top)) % 6 === 0 || (i + (j - top)) % 6 === 1) && v < 0.6) c = GLS[5];
    p.set(x + i, j, c);
  }
  if (cross) { const mx = x + (w >> 1); for (let j = top; j < y + h; j++) if (solid(p, mx, j)) p.set(mx, j, T[3]); if (h > 6) for (let i = 0; i < w; i++) p.set(x + i, y + (h >> 1), T[3]); }
  for (let b = 1; b <= bars; b++) { const bx = x + Math.round(b * w / (bars + 1)); for (let j = top; j < y + h; j++) p.set(bx, j, MET[1]); }
  for (let i = -2; i <= w + 1; i++) { p.set(x + i, y + h + 1, T[5]); p.set(x + i, y + h + 2, T[2]); }
}
// Round window (marumado) with lattice and lit paper
function maru(p, cx, cy, r, T = TIM) {
  for (let y = cy - r - 1; y <= cy + r + 1; y++) for (let x = cx - r - 1; x <= cx + r + 1; x++) {
    const d = Math.hypot(x - cx, y - cy);
    if (d <= r - 0.3) p.set(x, y, (x - cx) % 3 === 0 || (y - cy) % 3 === 0 ? T[3] : PAP[d < r * 0.5 ? 4 : 3]);
    else if (d <= r + 0.9) p.set(x, y, y < cy ? T[2] : T[5]);
  }
}
// Doors. kind: plank | slide | double | open | arch. Anchor: (cx, by) = bottom-centre (ground line).
function door(p, cx, by, w, h, o = {}) {
  const { T = TIM, D = TIM, kind = 'plank', noren = null, emblem = null, step = true, straps = false, xbrace = null, porthole = false, ajar = false } = o;
  const x = cx - (w >> 1), y = by - h;
  for (let j = y - 1; j < by; j++) { p.set(x - 2, j, T[4]); p.set(x - 1, j, T[2]); p.set(x + w, j, T[3]); p.set(x + w + 1, j, T[2]); }
  for (let i = x - 3; i <= x + w + 2; i++) { p.set(i, y - 3, T[5]); p.set(i, y - 2, T[4]); p.set(i, y - 1, T[1]); }
  const N = D.length - 1;
  for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
    const X = x + i, Y = y + j; let c;
    if (kind === 'open') {
      const v = j / h; c = v < 0.3 ? INTERIOR[0] : v < 0.62 ? INTERIOR[1] : v < 0.84 ? INTERIOR[2] : j === h - 1 ? GLW[1] : INTERIOR[3];
      if (j > h * 0.35 && j < h * 0.4 && i > 1 && i < w - 2) c = WARM[3];                       // shelf inside
      if (j > h * 0.25 && j < h * 0.35 && i > 1 && i < w - 2 && (i % 3) === 0) c = [P.red[3], P.yellow[3], P.green[3]][i % 9 / 3 | 0];
      p.set(X, Y, c); continue;
    }
    if (kind === 'slide') {
      const fr = i === 0 || i === w - 1 || j === 0 || i === (w >> 1) || i === (w >> 1) - 1;
      if (fr) { p.set(X, Y, D[i === 0 || i === (w >> 1) ? 4 : 2]); continue; }
      if (j < h * 0.62) { const lat = (i % 3 === 0) || (j % 4 === 0); p.set(X, Y, lat ? D[3] : PAP[j < h * 0.3 ? 3 : 2]); continue; }
      p.set(X, Y, D[j === Math.ceil(h * 0.62) ? 5 : (i + j) % 5 === 0 ? 2 : 3]); continue;
    }
    const pw = kind === 'double' ? 4 : 3, half = w >> 1;
    const ii = kind === 'double' && i >= half ? i - half : i;
    const k = Math.floor(ii / pw), r = ii % pw;
    c = r === pw - 1 ? 1 : (r === 0 ? 4 : 3) + (H(k, i >= half ? 7 : 3, cx) < 0.3 ? -1 : 0);
    if (kind === 'double' && (i === half - 1 || i === half)) c = i === half ? 4 : 1;
    const bat = j === 3 || j === h - 5;
    if (bat) c = 4; else if (j === 4 || j === h - 4) c = 2;
    if (j < 2) c -= 1;
    p.set(X, Y, D[clamp(c, 0, N)]);
  }
  if (kind === 'arch') for (let j = 0; j < 3; j++) for (let i = 0; i < 3 - j; i++) { p.set(x + i, y + j, T[1]); p.set(x + w - 1 - i, y + j, T[1]); }
  if (xbrace) {   // barn style cream X braces + frame on each leaf
    const half = w >> 1;
    for (const lx of [x, x + half]) {
      for (let j = 0; j < h; j++) { p.set(lx, y + j, xbrace[4]); p.set(lx + half - 1, y + j, xbrace[2]); }
      for (let i = 0; i < half; i++) { p.set(lx + i, y, xbrace[4]); p.set(lx + i, y + h - 1, xbrace[2]); p.set(lx + i, y + (h >> 1), xbrace[3]); }
      for (let t = 0; t < h; t++) {
        const u = t / (h - 1), xi = Math.round(lx + 1 + u * (half - 3));
        p.set(xi, y + t, xbrace[3]); p.set(Math.round(lx + half - 2 - u * (half - 3)), y + t, xbrace[3]);
      }
    }
  }
  if (straps) for (const sy of [y + 3, y + h - 5]) for (let i = 0; i < w; i++) { p.set(x + i, sy, MET[i % 4 === 1 ? 5 : 3]); p.set(x + i, sy + 1, MET[1]); }
  if (kind === 'plank' || kind === 'double' || kind === 'arch') {     // ring handle(s)
    const hy = y + (h >> 1) + 1;
    const hx = kind === 'double' ? [cx - 2, cx + 1] : [x + w - 3];
    for (const q of hx) { p.set(q, hy, GOLD[4]); p.set(q, hy + 1, GOLD[2]); p.set(q + 1, hy + 1, GOLD[3]); }
  }
  if (porthole) { const py = y + 5; for (let j = -2; j <= 2; j++) for (let i = -2; i <= 2; i++) { const d = Math.hypot(i, j); if (d <= 1.3) p.set(cx + i, py + j, d < 0.6 ? GLS[5] : PAP[3]); else if (d <= 2.3) p.set(cx + i, py + j, GOLD[j < 0 ? 4 : 2]); } }
  if (ajar) for (let j = 2; j < h - 1; j++) { p.set(cx, y + j, j > h * 0.55 ? GLW[2] : INTERIOR[2]); p.set(cx + 1, y + j, INTERIOR[0]); }
  if (noren) {
    const N2 = noren, nh = Math.round(h * 0.42);
    for (let j = 0; j < nh; j++) for (let i = -1; i <= w; i++) {
      const s1 = i === Math.floor(w / 3) || i === Math.floor(2 * w / 3);
      if (s1 && j > 1) { p.set(x + i, y + j, N2[0]); continue; }
      let c = j === 0 ? 4 : i === -1 ? 3 : i === w ? 1 : 2 + (j < 2 ? 1 : 0);
      if (j === nh - 1 && (i & 1)) c = 1;
      p.set(x + i, y + j, N2[c]);
    }
    if (emblem) stamp(p, EMB[emblem], cx - 2, y + 2 + ((nh - 6) >> 1), { a: N2[5] || CRM[5], b: N2[4] });
  }
  if (step) for (let i = x - 3; i <= x + w + 2; i++) { p.set(i, by, i === x - 3 ? STO[4] : STO[5]); p.set(i, by + 1, STO[2]); }
}
const EMB = {
  leaf: ['..a..', '.aaa.', 'aabaa', '..b..', '..b..'],
  coin: ['.aaa.', 'ab.ba', 'a.b.a', 'ab.ba', '.aaa.'],
  wave: ['.aa..', 'a..a.', '...aa', 'aa...', '..aa.'],
};
function stamp(p, rows, x, y, pal) { if (rows) p.stamp(rows, pal, x, y); }

// ---------------------------------------------------------------- roofs --------------------
// Front slope of a ridge-left-right roof (hip ends at the sides). Returns eaveY(x).
// kind: tile | thatch | shingle | copper. lift = upturned (Japanese) eave corners.
function roof(p, o) {
  const { x0, x1, yE, yR, hipL = 8, hipR = 8, R, kind = 'tile', seed = 1, lift = 2, lip = 3, moss = 0.3 } = o;
  const eaveY = x => { const u = Math.max(0, (10 - (x - x0)) / 10, (10 - (x1 - x)) / 10); return yE - Math.round(lift * u * u); };
  const H0 = Math.max(1, yE - yR), N = R.length - 1;
  for (let y = yR - lift; y <= yE; y++) {
    const t = clamp((y - yR) / H0, 0, 1);
    const l = Math.round(x0 + hipL * (1 - t)), r = Math.round(x1 - hipR * (1 - t));
    for (let x = l; x <= r; x++) {
      if (y > eaveY(x) || y < yR) continue;
      const i = x - x0, v = yE - y;
      let c;
      if (kind === 'tile') {
        const ci = ((i % 4) + 4) % 4, row = Math.floor(v / 5), rr = v % 5;
        c = [4, 4, 3, 2][ci];
        if (rr === 0) c += ci < 2 ? 1 : 0; else if (rr === 4) c -= 2; else if (rr === 3 && ci === 3) c -= 1;
        c += (0.5 - (x - x0) / Math.max(1, x1 - x0)) * 0.7;
        const th = H(i >> 2, row, seed);
        if (th < 0.08) c -= 1; else if (th > 0.96) c += 1;
      } else if (kind === 'thatch') {
        const nf = (X, Y) => fbm(X * 0.7, Y * 0.45, { seed, scale: 9, octaves: 2 });
        const n = nf(x, y), emb = (n - nf(x + 1, y + 1)) * 9;                    // embossed clumps (volume)
        const st = H(x, Math.floor((y + H(x, 3, seed) * 9) / 5), seed);          // long straw strands
        c = 3.4 + (n - 0.5) * 1.2 + emb + (st < 0.14 ? -1 : st > 0.9 ? 1 : 0) + (0.35 - t) * 1.6 + (0.5 - (x - x0) / Math.max(1, x1 - x0)) * 0.8;
        const layer = ((v + Math.round(Math.sin(x * 0.55 + Math.floor(v / 6) * 2.1) * 1.4)) % 6 + 6) % 6;   // scalloped layer edges
        if (layer === 0) c -= H(x, y, seed) < 0.65 ? 1.7 : 0.8; else if (layer === 1) c += 0.8;
      } else if (kind === 'shingle') {
        const row = Math.floor(v / 4), rr = v % 4, off = (row % 2) * 3, si = Math.floor((i + off) / 6), sr = (i + off) % 6;
        c = H(si, row, seed) < 0.3 ? 3 : 4;
        if (rr === 0) c -= 2; else if (rr === 3) c += 1;
        if (sr === 5 && rr !== 0) c -= 1;
      } else {           // copper standing seam with patina streaks
        const si = ((i % 7) + 7) % 7;
        c = si === 0 ? 5 : si === 1 ? 2 : 3 + (fbm(x * 3, y * 0.3, { seed, scale: 5, octaves: 2 }) > 0.56 ? 1 : 0);
      }
      if (hipL && x - l < 2) c = x === l ? 5 : Math.max(c, 4);
      if (hipR && r - x < 2) c = x === r ? 2 : Math.min(c, 3);
      if (moss > 0 && kind !== 'copper') {
        const mf = (X, Y) => fbm(X, Y * 1.3, { seed: seed + 50, scale: 5, octaves: 2 });
        const th = 1 - moss * 0.36, m = mf(x, y);
        if (m > th && (t > 0.62 || t < 0.12)) {
          let mi = 3 + (m - th) * 10 + (bayer(x, y) - 0.5) * 0.8;
          if (mf(x - 1, y - 1) <= th) mi = 5; else if (mf(x + 1, y + 1) <= th) mi = 1.6;
          if (mi >= 3 && H(x, y, seed + 51) < 0.08) mi = 6;
          p.set(x, y, MOSS[clamp(Math.round(mi), 1, 6)]); continue;
        }
      }
      p.set(x, y, R[clamp(Math.round(c), 1, N)]);
    }
  }
  for (let x = x0; x <= x1; x++) {                                 // eave lip: cut thatch ends / tile ends + underside
    const e = eaveY(x);
    for (let k = 1; k <= lip; k++) {
      let c;
      if (kind === 'thatch') { const sh = H(x, 7, seed) < 0.5 ? 1 : 0; c = k === lip ? 0 : k === lip - 1 ? 1 : k === 1 ? 4 + sh : k === 2 ? 3 + sh : 2; }
      else if (kind === 'tile') c = k === 1 ? ((x - x0) % 4 < 2 ? 5 : 3) : k === lip ? 0 : 1;
      else c = k === 1 ? 4 : k === lip ? 0 : 1;
      p.set(x, e + k, R[c]);
    }
  }
  return eaveY;
}
function eaveShadow(p, eaveY, x0, x1, lip, depth = 4, a = 0.42) {
  for (let x = x0; x <= x1; x++) { const e = eaveY(x) + lip; for (let k = 1; k <= depth; k++) if (bayer(x, e + k) < 1 - (k - 1) / depth * 0.7) dk(p, x, e + k, a * (1 - (k - 1) / (depth + 1))); }
}
function ridgeCap(p, xa, xb, y, R, kind = 'tile', o = {}) {
  const { orn = null, T = TIM } = o;
  const prof = kind === 'thatch' ? null : [3, 5, 4, 2, 1];
  for (let x = xa; x <= xb; x++) {
    if (kind === 'thatch') { const C = [T[3], T[5], T[4], T[3], T[1]]; for (let k = 0; k < 5; k++) p.set(x, y + k, C[k]); if ((x - xa) % 6 === 3) { p.set(x, y + 1, THA[5]); p.set(x, y + 2, THA[4]); p.set(x, y + 3, THA[3]); } }
    else { prof.forEach((c, k) => p.set(x, y + k, R[c])); if ((x - xa) % 5 === 0) p.set(x, y + 2, R[3]); }
  }
  if (kind === 'thatch') {                                          // chigi-style cross logs
    for (const ex of [xa + 1, xb - 1]) for (let k = 0; k < 7; k++) {
      const yy = y + 3 - k; p.set(ex - 3 + k, yy, T[5]); p.set(ex - 2 + k, yy, T[3]); p.set(ex + 3 - k, yy, T[4]); p.set(ex + 4 - k, yy, T[2]);
    }
  } else {                                                          // onigawara end blocks
    const OR = orn || R;
    for (const ex of [xa - 2, xb - 1]) {
      const out = ex < xa ? 0 : 3;
      for (let j = -2; j <= 4; j++) for (let i = 0; i < 4; i++) {
        if (j === -2 && i !== out && i !== (out ? 2 : 1)) continue;
        p.set(ex + i, y + j, OR[j === -2 ? 5 : i === 0 ? 5 : i === 3 ? 2 : j > 2 ? 3 : 4]);
      }
      p.set(ex + (out ? 4 : -1), y - 3, OR[4]);                               // curled tip
      p.set(ex + 1, y + 1, OR[2]); p.set(ex + 2, y + 1, OR[3]);
    }
  }
}
// Front-facing gable: two roof planes running back from bargeboards, ridge vertical on screen.
function gableRoof(p, o) {
  const { cx, yP, halfW, yE, depth, R, T = TIM, kind = 'shingle', seed = 1, thick = 3, trim = null, pow = 1 } = o;
  const N = R.length - 1;
  for (let x = cx - halfW; x <= cx + halfW; x++) {
    const dx = x - cx, ad = Math.abs(dx), left = dx < 0;
    const ey = Math.round(yP + (yE - yP) * Math.pow(ad / halfW, pow));
    for (let y = ey - depth; y <= ey; y++) {
      const v = y - (ey - depth);
      if (y >= ey - thick + 1) { const k = y - (ey - thick + 1); const B = trim || T; p.set(x, y, B[k === 0 ? (left ? 5 : 4) : k === thick - 1 ? 1 : (left ? 4 : 3)]); continue; }
      const crs = Math.floor(ad / 4), cr = ad % 4;
      let c = left ? 4 : 2;
      if (kind === 'shingle') { const sv = v + (crs % 2) * 3; if (H(crs, Math.floor(sv / 6), seed) < 0.3) c -= 1; if (sv % 6 === 0) c -= 1; if (cr === 3) c -= 1; }
      else if (kind === 'tile') { if (cr === 3) c -= 1; if (v % 5 === 0) c += 1; }
      else { if (ad % 7 === 0) c += 1; }
      if (ad <= 1) c = ad === 0 ? 5 : left ? 5 : 3;
      p.set(x, y, R[clamp(c, 1, N)]);
    }
  }
}
function chimney(p, x, y, w, h, seed, R = STO) {
  masonry(p, x, y + 4, w, h - 4, R, seed, { minW: 3, maxW: 5, rows: [3, 4], moss: 0 });
  for (let i = x - 1; i <= x + w; i++) {
    p.set(i, y, R[5]); p.set(i, y + 1, i === x - 1 || i === x + w ? R[4] : INTERIOR[0]); p.set(i, y + 2, R[4]); p.set(i, y + 3, R[2]);
  }
  for (let j = 0; j < 6; j++) for (let i = 0; i < w; i++) if (bayer(x + i, y + 4 + j) < 0.55 - j * 0.09) dk(p, x + i, y + 4 + j, 0.4);
  dkRect(p, x + w - 2, y + 4, 2, h - 4, 0.28);
  for (let i = x - 1; i <= x + w; i++) { p.set(i, y + h - 1, MET[3]); p.set(i, y + h, MET[1]); }   // flashing
}
// Paper lantern hanging from (cx, y). kind: warm | red
function chochin(p, cx, y, kind = 'warm') {
  const B = kind === 'red' ? ['#4a1418', '#8a2426', '#c4402e', '#e8704a', '#ffb070'] : ['#7a3a14', '#c06a20', '#eea040', '#ffd070', '#fff2c0'];
  p.set(cx, y, TIM[2]); p.set(cx - 1, y + 1, TIM[1]); p.set(cx, y + 1, TIM[2]); p.set(cx + 1, y + 1, TIM[1]);
  const widths = [3, 5, 5, 5, 5, 3];
  widths.forEach((wd, k) => {
    for (let i = -(wd >> 1); i <= wd >> 1; i++) {
      let c = i < 0 ? 3 : i === 0 ? 4 : 2; if (k === 2 || k === 4) c -= 1; if (wd === 3) c -= 1;
      p.set(cx + i, y + 2 + k, B[clamp(c, 0, 4)]);
    }
  });
  p.set(cx - 1, y + 8, TIM[1]); p.set(cx, y + 8, TIM[2]); p.set(cx + 1, y + 8, TIM[1]); p.set(cx, y + 9, B[1]);
}
function lanternGlow(p, cx, cy, r = 7, a = 0.22) { glow(p, cx, cy, r, '#ffc860', a); }
function hangString(p, x, y0, y1) { for (let y = y0; y <= y1; y++) p.set(x, y, TIM[1]); }

// ---------------------------------------------------------------- small props --------------
function barrel(p, x, by, { R = TIM, water = true } = {}) {
  const w = 9, h = 11, y = by - h;
  for (let j = 0; j < h; j++) {
    const ins = (j === 0 || j === h - 1) ? 1 : 0;
    for (let i = ins; i < w - ins; i++) { const u = i / (w - 1); let c = u < 0.2 ? 5 : u < 0.5 ? 4 : u < 0.78 ? 3 : 2; if (i % 3 === 0 && i) c -= 1; p.set(x + i, y + j, R[clamp(c, 1, 6)]); }
  }
  for (const hy of [y + 2, y + h - 3]) for (let i = 0; i < w; i++) p.set(x + i, hy, MET[i < 3 ? 4 : i < 6 ? 3 : 2]);
  for (let i = 1; i < w - 1; i++) { p.set(x + i, y - 1, R[5]); p.set(x + i, y, water && i > 1 && i < w - 2 ? GLS[i === 3 ? 5 : 2] : R[4]); }
}
function crate(p, x, by, w = 10, h = 10, R = OLD, fill = null, seed = 1) {
  const y = by - h, top = 3;
  for (let j = 0; j < top; j++) for (let i = 0; i < w; i++) p.set(x + i, y + j, R[j === 0 ? 5 : i % 3 === 2 ? 3 : 4]);
  for (let j = top; j < h; j++) for (let i = 0; i < w; i++) {
    const edge = i === 0 || i === w - 1 || j === top || j === h - 1;
    p.set(x + i, y + j, edge ? R[i === 0 || j === top ? 4 : 2] : ((j - top) % 3 === 2 ? R[2] : R[3]));
  }
  for (let t = 1; t < w - 1; t++) { const yy = y + top + 1 + Math.round((t - 1) * (h - top - 3) / Math.max(1, w - 3)); p.set(x + t, yy, R[4]); }
  if (fill) fill(p, x, y, w, seed);
}
const fillApples = (p, x, y, w, s) => { for (let i = 1; i < w - 1; i += 2) { const yy = y - (H(i, s, 1) < 0.5 ? 1 : 0); p.set(x + i, yy, P.red[3]); p.set(x + i + 1, yy, P.red[2]); p.set(x + i, yy - 1, P.red[5]); p.set(x + i, yy + 1, P.red[2]); } };
const fillGreens = (p, x, y, w, s) => { for (let i = 0; i < w; i++) { const hh = 1 + (H(i, s, 2) * 3 | 0); for (let j = 0; j < hh; j++) p.set(x + i, y - j, P.green[j === hh - 1 ? 5 : 3]); } };
const fillOre = (p, x, y, w, s) => { for (let i = 1; i < w - 1; i += 3) { p.rect(x + i, y - 1, 3, 2, STO[4]); p.set(x + i, y - 1, STO[5]); p.set(x + i + 1, y, H(i, s, 3) < 0.5 ? P.crystal[4] : P.copper[4]); } };
const fillCarrots = (p, x, y, w, s) => { for (let i = 1; i < w - 1; i += 2) { p.set(x + i, y, P.autumn[3]); p.set(x + i, y - 1, P.autumn[4]); p.set(x + i, y - 2, P.green[4]); p.set(x + i + 1, y - 3, P.green[3]); } };
function sack(p, x, by, seed = 1) {
  const w = 8, h = 9, y = by - h;
  for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
    const dx = (i - 3.5) / 4, dy = (j - 5) / 4.6; if (dx * dx + dy * dy > 1 && j > 2) continue;
    if (j <= 2 && (i < 2 || i > 5)) continue;
    let c = dx < -0.3 ? 3 : dx < 0.35 ? 2 : 1; if (dy < -0.3 && j > 2) c += 1; if (H(i, j, seed) < 0.12) c -= 1;
    p.set(x + i, y + j, SACK[clamp(c, 0, 4)]);
  }
  p.set(x + 3, y + 2, SACK[0]); p.set(x + 4, y + 2, SACK[0]); p.set(x + 3, y, SACK[4]);
}
function pot(p, x, by, flower = null, seed = 1) {
  const y = by - 5;
  for (let j = 0; j < 5; j++) for (let i = (j > 2 ? 1 : 0); i < (j > 2 ? 6 : 7); i++) p.set(x + i, y + j, TER[j === 0 ? 5 : i < 2 ? 4 : i < 5 ? 3 : 2]);
  for (let j = 0; j < 6; j++) for (let i = 0; i < 7; i++) {
    const dx = (i - 3) / 3.4, dy = (j - 3.5) / 3.2; if (dx * dx + dy * dy > 1) continue;
    if (H(i, j, seed) < 0.15 && dx * dx + dy * dy > 0.5) continue;
    p.set(x + i, y - 6 + j + 1, LEAF[dy < -0.2 ? (dx < 0.2 ? 5 : 4) : dx < 0 ? 4 : 3]);
  }
  if (flower) for (let k = 0; k < 4; k++) { const fx = x + 1 + (H(k, seed, 3) * 5 | 0), fy = y - 5 + (H(seed, k, 4) * 3 | 0); p.set(fx, fy, flower[1]); if (k & 1) p.set(fx + 1, fy, flower[0]); }
}
function woodpile(p, x, by, w, h, seed = 1) {
  for (let row = 0; row * 3 < h; row++) {
    const yy = by - 3 - row * 3, off = (row & 1) ? 1 : 0;
    for (let k = 0; k * 3 + off < w - 1; k++) {
      const xx = x + k * 3 + off; if (H(k, row, seed) < 0.06) continue;
      p.set(xx, yy, OLD[2]); p.set(xx + 1, yy, '#8a6038'); p.set(xx + 2, yy, OLD[1]);
      p.set(xx, yy + 1, '#b88a56'); p.set(xx + 1, yy + 1, '#d8b07a'); p.set(xx + 2, yy + 1, '#8a6038');
      p.set(xx, yy + 2, OLD[2]); p.set(xx + 1, yy + 2, '#8a6038'); p.set(xx + 2, yy + 2, OLD[1]);
    }
  }
}
// Hanging bracket sign with an icon
function signHang(p, x, y, w, h, icon, pal, T = TIM) {
  for (let i = x - 2; i <= x + w; i++) p.set(i, y - 3, MET[i === x - 2 ? 4 : 2]);
  p.set(x + 1, y - 2, MET[3]); p.set(x + 1, y - 1, MET[2]); p.set(x + w - 2, y - 2, MET[3]); p.set(x + w - 2, y - 1, MET[2]);
  p.rect(x, y, w, h, T[1]);
  for (let j = 1; j < h - 1; j++) for (let i = 1; i < w - 1; i++) p.set(x + i, y + j, T[j === 1 ? 5 : j === h - 2 ? 3 : 4]);
  if (icon) p.stamp(icon, pal, x + ((w - icon[0].length) >> 1), y + ((h - icon.length) >> 1));
}
const ICON = {
  hammer: ['aaaab', 'abbbc', '..w..', '..w..', '..w..', '..w..'],
  sack: ['.c.', 'ggg', 'ghg', 'ggg'],
  compass: ['..r..', '.rrr.', 'aagaa', '.bbb.', '..b..'],
  picks: ['aa.aa', '.awa.', '..w..', '.w.w.', 'w...w'],
  gem: ['.aba.', 'abbba', '.bcb.', '..c..'],
};
const ICON_PAL = { a: MET[4], b: MET[2], c: GOLD[4], w: WARM[5], g: SACK[3], h: SACK[4], r: P.red[3] };

// ================================================================ BUILDINGS ==================
// Each painter returns { p, ox, oy }.

// ---- player house: 0 = miner's cabin, 1 = cottage, 2 = two storeys + workshop, 3 = grand ----
function house0() {
  const W = 100, Hh = 82, gy = 76, ox = 50, p = new PixelCanvas(W, Hh);
  // lean-to woodshed (right): back wall in shade, firewood, post
  boards(p, 78, 54, 18, 22, OLD, 61, 4); dkRect(p, 78, 54, 18, 22, 0.45);
  woodpile(p, 80, gy, 13, 14, 3);
  postV(p, 93, 54, 22, OLD, 3);
  // cabin
  logs(p, 23, 46, 54, 25, OLD, 7);
  masonry(p, 21, 71, 58, 5, STO, 11, { minW: 5, maxW: 9, rows: [5], moss: 0.5 });
  shoji(p, 29, 54, 9, 8, { T: OLD, shut: 'left', seed: 2 });
  shoji(p, 63, 54, 9, 8, { T: OLD, shut: 'right', seed: 3 });
  door(p, 50, gy, 12, 19, { T: OLD, D: OLD, kind: 'plank', straps: true });
  // shed roof (single pitch, weathered planks)
  for (let x = 75; x <= 98; x++) {
    const yt = 49 + Math.round((x - 75) * 5 / 23);
    for (let k = 0; k < 4; k++) p.set(x, yt + k, OLD[k === 0 ? 5 : k === 3 ? 0 : (x % 4 === 0 ? 2 : 4 - (k === 2 ? 1 : 0))]);
  }
  // thatch roof
  const eY = roof(p, { x0: 16, x1: 84, yE: 44, yR: 20, hipL: 9, hipR: 9, R: THA, kind: 'thatch', lift: 1, lip: 4, seed: 3, moss: 0.9 });
  // old patch of newer straw + a sagging spot
  for (let y = 27; y < 34; y++) for (let x = 31; x < 42; x++) if (solid(p, x, y)) p.set(x, y, ri(THA, 4.4 + (fbm(x * 2.4, y * 0.5, { seed: 9 }) - 0.5) * 2.4 - (y === 33 ? 2 : 0)));
  dkRect(p, 58, 30, 10, 4, 0.25);
  ridgeCap(p, 25, 75, 16, THA, 'thatch', { T: OLD });
  eaveShadow(p, eY, 17, 83, 4, 4);
  // tin stovepipe
  for (let y = 6; y < 26; y++) { p.set(66, y, MET[4]); p.set(67, y, MET[3]); p.set(68, y, MET[2]); }
  for (let i = 65; i <= 69; i++) { p.set(i, 5, MET[5]); p.set(i, 6, MET[2]); p.set(i, 25, MET[1]); }
  for (let y = 8; y < 24; y += 5) p.set(67, y, P.autumn[2]);                     // rust
  lay(p, L => {
    barrel(L, 11, gy, { R: OLD });
    // pickaxe leaning by the door
    for (let t = 0; t <= 11; t++) { L.set(40 - Math.round(t * 3 / 11), gy - 1 - t, t < 2 ? WARM[2] : WARM[4]); }
    for (let i = -3; i <= 3; i++) L.set(37 + i, gy - 13 + Math.abs(i) * 0 - (Math.abs(i) === 3 ? -1 : 0), MET[i < 0 ? 4 : 3]);
    L.set(37, gy - 14, MET[5]);
    chochin(L, 62, 49, 'warm');
  });
  hangString(p, 62, 48, 48);
  tufts(p, 21, gy - 1, 58, 5, 6); tufts(p, 5, gy - 1, 10, 6, 2);
  outlineCol(p);
  lanternGlow(p, 62, 54, 8, 0.25);
  groundShade(p, 9, 96, gy, { right: 5, top: 46 });
  return { p, ox, oy: gy };
}

function house1() {
  const W = 104, Hh = 88, gy = 82, ox = 52, p = new PixelCanvas(W, Hh);
  plaster(p, 19, 50, 66, 26, 21);
  for (const px of [19, 36, 65, 82]) postV(p, px, 50, 26);
  beamH(p, 19, 64, 66, TIM, 2); beamH(p, 19, 74, 66, TIM, 2);
  masonry(p, 17, 76, 70, 6, STO, 23, { moss: 0.45 });
  shoji(p, 24, 55, 10, 8, { box: [P.blossom[5], P.red[4]], seed: 4 });
  shoji(p, 70, 55, 10, 8, { box: [P.yellow[5], P.white], seed: 5 });
  door(p, ox, gy, 14, 22, { kind: 'slide', noren: IND, emblem: 'leaf' });
  const eY = roof(p, { x0: 12, x1: 92, yE: 50, yR: 24, hipL: 12, hipR: 12, R: KAW, kind: 'tile', lift: 2, lip: 3, seed: 6, moss: 0.35 });
  ridgeCap(p, 24, 80, 20, KAW);
  eaveShadow(p, eY, 13, 91, 3, 4);
  chimney(p, 71, 6, 7, 26, 8);
  // hisashi (small tiled canopy) over the door, on brackets
  const eH = roof(p, { x0: 40, x1: 64, yE: 56, yR: 53, hipL: 2, hipR: 2, R: KAW, kind: 'tile', lift: 1, lip: 2, seed: 7, moss: 0 });
  eaveShadow(p, eH, 41, 63, 2, 2, 0.35);
  for (const bx of [41, 62]) { p.set(bx, 59, TIM[4]); p.set(bx + 1, 59, TIM[2]); p.set(bx, 60, TIM[3]); }
  lay(p, L => {
    barrel(L, 6, gy);
    pot(L, 35, gy, [P.blossom[4], P.white], 3);
    pot(L, 63, gy, [P.yellow[4], P.white], 4);
    chochin(L, 38, 54, 'warm');
  });
  hangString(p, 38, 53, 53);
  tufts(p, 17, gy - 1, 70, 8, 6);
  outlineCol(p);
  lanternGlow(p, 38, 59);
  groundShade(p, 6, 88, gy, { right: 6, top: 50 });
  return { p, ox, oy: gy };
}

function house2() {
  const W = 112, Hh = 102, gy = 96, ox = 54, p = new PixelCanvas(W, Hh);
  // workshop annex (right)
  boards(p, 82, 70, 22, 26, WARM, 31, 5);
  masonry(p, 82, 92, 22, 4, STO, 32, { rows: [4], moss: 0.3 });
  for (let j = 76; j < 96; j++) for (let i = 87; i < 100; i++) p.set(i, j, INTERIOR[j > 90 ? 2 : j > 84 ? 1 : 0]);
  for (let i = 87; i < 100; i++) { p.set(i, 86, WARM[5]); p.set(i, 87, WARM[3]); }         // workbench
  for (const lx of [88, 98]) for (let j = 88; j < 96; j++) p.set(lx, j, WARM[2]);
  for (let i = 0; i < 5; i++) p.set(89 + i, 79 + (i >> 1), MET[4]);                          // saw
  p.set(95, 78, MET[3]); p.set(96, 78, MET[3]); p.set(95, 79, WARM[4]); p.set(95, 80, WARM[4]); // hammer
  glow(p, 93, 84, 7, '#ffb050', 0.35);
  postV(p, 85, 74, 22, TIM, 2); postV(p, 100, 74, 22, TIM, 2); beamH(p, 85, 74, 17, TIM, 2);
  const eA = roof(p, { x0: 80, x1: 106, yE: 69, yR: 62, hipL: 0, hipR: 4, R: SHG, kind: 'shingle', lift: 0, lip: 2, seed: 33 });
  eaveShadow(p, eA, 81, 105, 2, 3);
  // upper storey
  plaster(p, 28, 38, 53, 24, 34);
  for (const px of [28, 52, 78]) postV(p, px, 38, 24);
  beamH(p, 28, 52, 53, TIM, 2);
  shoji(p, 33, 43, 11, 7, { seed: 6 }); shoji(p, 64, 43, 11, 7, { seed: 7 });
  maru(p, 54 + 2, 46, 4);
  // pent roof between storeys
  const eP = roof(p, { x0: 22, x1: 86, yE: 64, yR: 58, hipL: 4, hipR: 4, R: KAW, kind: 'tile', lift: 1, lip: 3, seed: 35, moss: 0.2 });
  // ground floor
  plaster(p, 26, 68, 57, 22, 36);
  for (const px of [26, 41, 66, 80]) postV(p, px, 68, 22);
  beamH(p, 26, 88, 57, TIM, 2);
  masonry(p, 24, 90, 61, 6, STO, 37, { moss: 0.4 });
  shoji(p, 30, 72, 8, 9, { box: [P.red[4], P.blossom[5]], seed: 8 });
  shoji(p, 70, 72, 8, 9, { box: [P.purple[4], P.white], seed: 9 });
  door(p, ox, gy, 14, 23, { kind: 'slide', noren: IND, emblem: 'leaf' });
  eaveShadow(p, eP, 23, 85, 3, 4);
  // main roof + chimney
  const eM = roof(p, { x0: 20, x1: 88, yE: 38, yR: 14, hipL: 11, hipR: 11, R: KAW, kind: 'tile', lift: 2, lip: 3, seed: 38, moss: 0.3 });
  ridgeCap(p, 31, 77, 10, KAW);
  eaveShadow(p, eM, 21, 87, 3, 4);
  chimney(p, 33, 2, 6, 22, 39);
  lay(p, L => {
    crate(L, 11, gy, 11, 10, OLD, null, 2);
    crate(L, 12, gy - 10, 9, 8, WARM, fillCarrots, 3);
    sack(L, 2 + 14, gy - 0, 4);
    chochin(L, 43, 70, 'red'); chochin(L, 65, 70, 'red');
    pot(L, 34, gy, [P.blossom[4], P.white], 5);
  });
  hangString(p, 43, 68, 69); hangString(p, 65, 68, 69);
  tufts(p, 24, gy - 1, 80, 12, 7);
  outlineCol(p);
  lanternGlow(p, 43, 75); lanternGlow(p, 65, 75);
  groundShade(p, 10, 104, gy, { right: 6, top: 40 });
  return { p, ox, oy: gy };
}

function house3() {
  const W = 112, Hh = 110, gy = 104, ox = 56, p = new PixelCanvas(W, Hh);
  // wings
  for (const [wx, sd] of [[9, -1], [79, 1]]) {
    plaster(p, wx, 80, 24, 18, 40 + wx);
    postV(p, wx, 80, 18); postV(p, wx + 21, 80, 18); beamH(p, wx, 80, 24, TIM, 2);
    masonry(p, wx - 1, 98, 26, 6, STO, 41 + wx, { moss: 0.35 });
    shoji(p, wx + 6, 85, 12, 8, { seed: wx });
    const e = roof(p, { x0: sd < 0 ? 3 : 75, x1: sd < 0 ? 37 : 109, yE: 80, yR: 64, hipL: sd < 0 ? 9 : 0, hipR: sd < 0 ? 0 : 9, R: KAW, kind: 'tile', lift: 2, lip: 3, seed: 42 + wx, moss: 0.15 });
    ridgeCap(p, sd < 0 ? 12 : 76, sd < 0 ? 36 : 100, 60, KAW, 'tile', { orn: GOLD });
    eaveShadow(p, e, sd < 0 ? 4 : 76, sd < 0 ? 36 : 108, 3, 4);
  }
  // central block: upper storey
  plaster(p, 32, 50, 49, 22, 44);
  for (const px of [32, 54, 78]) postV(p, px, 50, 22);
  shoji(p, 37, 56, 11, 8, { seed: 11 }); shoji(p, 65, 56, 11, 8, { seed: 12 });
  maru(p, 57, 59, 3);
  // balcony rail in front of the upper storey
  for (let i = 33; i <= 80; i++) { p.set(i, 66, TIM[5]); p.set(i, 67, TIM[3]); if (i % 4 === 1) for (let j = 68; j < 71; j++) p.set(i, j, TIM[4]); }
  const eP = roof(p, { x0: 28, x1: 84, yE: 76, yR: 71, hipL: 3, hipR: 3, R: KAW, kind: 'tile', lift: 1, lip: 3, seed: 45, moss: 0 });
  plaster(p, 32, 80, 49, 18, 46);
  for (const px of [32, 78]) postV(p, px, 80, 18);
  masonry(p, 30, 98, 53, 6, STO, 47, { moss: 0.3 });
  eaveShadow(p, eP, 29, 83, 3, 3);
  door(p, ox, gy, 16, 21, { kind: 'double', straps: true });
  // porch: posts + beam + gold-trimmed gable
  for (const px of [42, 68]) { postV(p, px, 78, 26, TIM, 3); p.rect(px - 1, 102, 5, 2, STO[4]); }
  for (let i = 40; i <= 72; i++) { p.set(i, 77, TIM[5]); p.set(i, 78, TIM[4]); p.set(i, 79, TIM[2]); }
  p.poly([[44, 77], [56, 66], [69, 77]], PLA[5]);
  for (let y = 69; y < 77; y++) for (let x = 46; x < 67; x++) if (solid(p, x, y) && p.get(x, y) === p.get(56, 72) && (x + y) % 4 === 0) p.set(x, y, PLA[4]);
  gableRoof(p, { cx: 56, yP: 63, halfW: 17, yE: 77, depth: 5, R: KAW, kind: 'tile', thick: 3, trim: TIM, pow: 0.8 });
  for (let i = -1; i <= 1; i++) p.set(56 + i, 61, GOLD[4]); p.set(56, 60, GOLD[5]);
  for (let i = -2; i <= 2; i++) p.set(56 + i, 68, GOLD[i < 0 ? 4 : 3]);
  // main roof (gold onigawara)
  const eM = roof(p, { x0: 26, x1: 86, yE: 50, yR: 26, hipL: 12, hipR: 12, R: KAW, kind: 'tile', lift: 3, lip: 3, seed: 48, moss: 0.15 });
  ridgeCap(p, 38, 74, 22, KAW, 'tile', { orn: GOLD });
  eaveShadow(p, eM, 27, 85, 3, 4);
  lay(p, L => {
    for (const [bx, s] of [[9, 1], [81, 2]]) {        // long planter boxes in front of the wings
      for (let i = 0; i < 22; i++) { L.set(bx + i, gy - 3, WARM[5]); L.set(bx + i, gy - 2, WARM[4]); L.set(bx + i, gy - 1, WARM[2]); }
      for (let i = 0; i < 22; i++) { const hh = 2 + (H(i, s, 1) * 3 | 0); for (let j = 0; j < hh; j++) L.set(bx + i, gy - 4 - j, LEAF[j === hh - 1 ? 5 : 3]); if (H(i, s, 2) < 0.4) L.set(bx + i, gy - 4 - hh, s === 1 ? P.blossom[4] : P.blue[4]); if (H(i, s, 3) < 0.2) L.set(bx + i, gy - 3 - hh, P.white); }
    }
    chochin(L, 38, 80, 'red'); chochin(L, 74, 80, 'red');
  });
  tufts(p, 6, gy - 1, 100, 14, 6);
  outlineCol(p);
  lanternGlow(p, 38, 85); lanternGlow(p, 74, 85);
  groundShade(p, 3, 108, gy, { right: 4, top: 60 });
  return { p, ox, oy: gy };
}

// ---- forge (4 frames: hearth fire + chimney embers) ------------------------------------------
function forgeBase() {
  const W = 110, Hh = 94, gy = 88, ox = 52, p = new PixelCanvas(W, Hh);
  masonry(p, 14, 56, 77, 32, STO, 51, { minW: 6, maxW: 11, rows: [5, 6], moss: 0.35 });
  beamH(p, 14, 56, 77, TIM, 3);
  winGlass(p, 22, 65, 11, 8, { forge: true, bars: 3, cross: false });
  door(p, ox, gy, 16, 24, { kind: 'double', straps: true, ajar: true });
  // hearth bay
  for (let j = 62; j < gy; j++) for (let i = 66; i < 88; i++) p.set(i, j, INTERIOR[j < 70 ? 0 : 1]);
  postV(p, 64, 60, 28, TIM, 2); postV(p, 88, 60, 28, TIM, 2); beamH(p, 63, 59, 28, TIM, 3);
  for (let j = 63; j < 70; j++) { const inset = (j - 63) >> 1; for (let i = 69 + inset; i < 86 - inset; i++) p.set(i, j, MET[i < 72 + inset ? 3 : 2 - (j > 67 ? 1 : 0)]); }
  for (let j = 76; j < gy; j++) for (let i = 69; i < 86; i++) { const brick = ((j - 76) % 3 === 2) || ((i + ((j - 76) / 3 | 0) * 2) % 5 === 0); p.set(i, j, brick ? TER[1] : TER[i < 72 ? 4 : 3]); }
  for (let i = 69; i < 86; i++) p.set(i, 76, TER[5]);
  for (let j = 64; j < 80; j++) p.set(67, j, MET[3]);                                      // tongs on the wall
  p.set(66, 80, MET[4]); p.set(68, 80, MET[4]);
  // roof + chimney
  const eY = roof(p, { x0: 8, x1: 96, yE: 56, yR: 28, hipL: 12, hipR: 12, R: CHR, kind: 'tile', lift: 2, lip: 3, seed: 52, moss: 0.15 });
  ridgeCap(p, 20, 84, 24, CHR);
  eaveShadow(p, eY, 9, 95, 3, 4);
  for (let y = 30; y < 52; y++) for (let x = 66; x < 92; x++) if (bayer(x, y) < 0.35 - Math.abs(x - 78) * 0.02 - (y - 30) * 0.008) dk(p, x, y, 0.4);   // soot
  chimney(p, 72, 2, 11, 32, 53);
  lay(p, L => {
    // anvil on a stump
    for (let j = 0; j < 6; j++) for (let i = 0; i < 8; i++) L.set(95 + i, gy - 6 + j, j === 0 ? (i % 3 === 1 ? WARM[4] : WARM[6]) : WARM[i < 2 ? 5 : i < 5 ? 4 : 2]);
    const A = ['..dddddddddd.', 'aaaaaaaaaaaab', '.aabbbbbbbbc.', '...cbbbbbc...', '....cbbbc....', '...ccbbbcc...', '..cccccccccc.'];
    L.stamp(A, { a: MET[5], b: MET[3], c: MET[1], d: MET[4] }, 92, gy - 13);
    L.set(97, gy - 12, P.white);
    // quench barrel
    barrel(L, 3, gy, { R: TIM, water: true });
    signHang(L, 32, 61, 10, 9, ICON.hammer, ICON_PAL);
  });
  tufts(p, 12, gy - 1, 50, 15, 4);
  outlineCol(p);
  groundShade(p, 3, 104, gy, { right: 5, top: 56 });
  return { p, ox, oy: gy };
}
function forgeFrame(base, f) {
  const p = base.p.clone(), gy = base.oy;
  const flick = [0, 1, 2, 1][f], N = [0.9, 1, 1.15, 1][f];
  // coals
  for (let i = 70; i < 85; i++) for (let j = 73; j < 76; j++) { const h = H(i, j * 7 + f, 3); p.set(i, j, h < 0.25 ? GLW[5] : h < 0.6 ? GLW[4] : h < 0.85 ? GLW[3] : GLW[1]); }
  // flames
  for (let k = 0; k < 6; k++) {
    const fx = 71 + k * 2 + (H(k, f, 4) < 0.5 ? 0 : 1), fh = 2 + ((H(k, f, 5) * 4) | 0) + (k === 2 || k === 3 ? flick : 0);
    for (let j = 0; j < fh; j++) p.set(fx, 72 - j, j === fh - 1 ? GLW[3] : j > fh - 3 ? GLW[4] : GLW[5]);
  }
  glow(p, 77, 70, 11 * N, '#ff8a30', 0.34 * N);
  glow(p, 77, 72, 4, '#fff0b4', 0.25);
  for (let i = 69; i < 86; i++) for (let j = 77; j < 88; j++) dk(p, i, j, 0.12 + (j - 77) * 0.03);
  glow(p, 26, 69, 8, '#ff9a3c', 0.18 * N);
  // light spilling onto the ground in front of the bay and the door gap
  for (let j = 0; j < 5; j++) for (let i = -14 + j; i <= 14 - j; i++) { const x = 77 + i, y = gy + j; if (!p.alpha(x, y)) p.set(x, y, j < 2 ? '#ff9a3c30' : '#ff9a3c18'); else p.blend(x, y, '#ff9a3c', 0.18 * N * (1 - j / 5)); }
  // chimney embers
  for (let i = 0; i < 9; i++) if (H(i, f, 6) < 0.45) p.set(73 + i, 3, H(i, f, 7) < 0.4 ? GLW[4] : GLW[2]);
  if (f === 1 || f === 2) { p.set(76 + f, 0, GLW[3]); p.set(80 - f, 1, GLW[4]); }
  return p;
}

// ---- general store ----------------------------------------------------------------------------
function generalStore() {
  const W = 110, Hh = 90, gy = 84, ox = 54, p = new PixelCanvas(W, Hh);
  plaster(p, 14, 48, 81, 14, 61);
  boards(p, 14, 62, 81, 19, TIM, 62, 4);
  for (const px of [14, 43, 63, 92]) postV(p, px, 48, 33);
  beamH(p, 14, 61, 81, TIM, 2);
  masonry(p, 13, 81, 83, 3, STO, 63, { rows: [3], minW: 6, maxW: 10, moss: 0.3 });
  // shop window with shelves and goods
  for (let j = 66; j < 78; j++) for (let i = 18; i < 41; i++) p.set(i, j, INTERIOR[j < 70 ? 1 : 2]);
  for (const sy of [70, 74]) for (let i = 18; i < 41; i++) { p.set(i, sy, WARM[4]); p.set(i, sy + 1, WARM[2]); }
  const goods = [P.red[4], P.yellow[4], P.green[4], P.blue[4], P.copper[4], P.blossom[4], GLS[5]];
  for (const sy of [70, 74]) for (let i = 19; i < 40; i += 3) { const c = goods[(H(i, sy, 1) * goods.length) | 0]; p.set(i, sy - 1, c); p.set(i + 1, sy - 1, c); p.set(i, sy - 2, P.white); p.set(i + 1, sy - 2, c); }
  for (let i = 16; i < 43; i++) { p.set(i, 78, WARM[6]); p.set(i, 79, WARM[4]); p.set(i, 80, WARM[2]); }   // counter
  // koshi lattice (right)
  for (let j = 64; j < 80; j++) for (let i = 66; i < 91; i++) p.set(i, j, (i - 66) % 3 === 0 ? TIM[5] : (i - 66) % 3 === 1 ? TIM[3] : (j < 70 ? PAP[1] : INTERIOR[2]));
  for (let i = 65; i < 92; i++) { p.set(i, 63, TIM[5]); p.set(i, 80, TIM[2]); }
  door(p, ox, gy, 16, 22, { kind: 'open', noren: TEAL, emblem: 'coin' });
  // kanban sign board over the entrance
  p.rect(36, 49, 37, 9, GOLD[2]);
  for (let j = 50; j < 57; j++) for (let i = 37; i < 72; i++) p.set(i, j, j === 50 ? TIM[3] : TIM[1 + ((i + j) % 7 === 0 ? 1 : 0)]);
  p.stamp(ICON.sack, ICON_PAL, 39, 51);
  for (let i = 0; i < 6; i++) {                       // painted glyph strokes
    const gx = 45 + i * 4;
    p.set(gx, 51, CRM[5]); p.set(gx + 1, 52, CRM[4]); p.set(gx, 53, CRM[5]); p.set(gx + 2, 53, CRM[5]); p.set(gx + 1, 54, CRM[4]); p.set(gx + (i & 1 ? 2 : 0), 55, CRM[4]);
  }
  // roof
  const eY = roof(p, { x0: 8, x1: 100, yE: 48, yR: 22, hipL: 12, hipR: 12, R: TER, kind: 'tile', lift: 2, lip: 3, seed: 64, moss: 0.25 });
  ridgeCap(p, 20, 88, 18, TER);
  eaveShadow(p, eY, 9, 99, 3, 4);
  // striped awning over the shop window
  for (let x = 15; x <= 43; x++) for (let y = 59; y <= 65; y++) {
    const stripe = Math.floor((x - 15) / 3) % 2, k = y - 59;
    const R = stripe ? CRM : TEAL; let c = k === 0 ? 4 : k < 3 ? 3 : k < 5 ? 2 : 1;
    if (stripe) c = k === 0 ? 5 : k < 3 ? 4 : k < 5 ? 3 : 2;
    p.set(x, y, R[c]);
  }
  for (let x = 15; x <= 43; x++) { const s = (x - 15) % 3; if (s !== 1) p.set(x, 66, (Math.floor((x - 15) / 3) % 2 ? CRM : TEAL)[2]); }
  dkRect(p, 16, 66, 27, 3, 0.35);
  lay(p, L => {
    crate(L, 66, gy, 10, 9, OLD, fillApples, 1);
    crate(L, 77, gy, 10, 9, OLD, fillGreens, 2);
    crate(L, 71, gy - 9, 10, 8, OLD, fillOre, 3);
    sack(L, 4, gy, 5); sack(L, 9, gy + 1, 6);
    pot(L, 89, gy, [P.yellow[4], P.white], 7);
    chochin(L, 64, 62, 'red');
  });
  hangString(p, 64, 60, 61);
  tufts(p, 12, gy - 1, 86, 16, 4);
  outlineCol(p);
  lanternGlow(p, 64, 67);
  glow(p, 29, 73, 9, '#ffc860', 0.18);
  groundShade(p, 4, 96, gy, { right: 6, top: 48 });
  return { p, ox, oy: gy };
}

// ---- museum: stone hall with portico ----------------------------------------------------------
function museum() {
  const W = 114, Hh = 100, gy = 92, ox = 57, p = new PixelCanvas(W, Hh);
  ashlar(p, 8, 46, 99, 42, STL, 71);
  for (const wx of [14, 25, 84, 95]) winGlass(p, wx, 62, 7, 13, { arch: true, lit: true, T: STL });
  const eY = roof(p, { x0: 3, x1: 111, yE: 46, yR: 22, hipL: 14, hipR: 14, R: VER, kind: 'copper', lift: 1, lip: 3, seed: 72 });
  ridgeCap(p, 17, 97, 18, VER, 'tile', { orn: STL });
  eaveShadow(p, eY, 4, 110, 3, 4);
  // portico: recessed shadowed wall, stylobate, door
  dkRect(p, 30, 50, 55, 38, 0.38);
  door(p, ox, 88, 16, 23, { kind: 'double', D: TIM, straps: true, step: false });
  for (let i = 0; i < 16; i += 3) p.set(ox - 8 + i, 70, GOLD[4]);
  for (let y = 88; y < 92; y++) for (let x = 26; x < 89; x++) p.set(x, y, STL[y === 88 ? 6 : y === 91 ? 2 : (x % 9 === 0 ? 3 : 4)]);
  // columns
  for (const cx of [31, 43, 66, 78]) {
    const C = [5, 6, 5, 4, 3, 2];
    for (let y = 52; y < 86; y++) for (let i = 0; i < 6; i++) p.set(cx + i, y, STL[C[i] - (i === 2 && y % 2 ? 1 : 0)]);
    for (let i = -1; i < 7; i++) { p.set(cx + i, 50, STL[6]); p.set(cx + i, 51, STL[3]); p.set(cx + i, 86, STL[5]); p.set(cx + i, 87, STL[2]); }
    for (let y = 52; y < 56; y++) dk(p, cx + 2, y, 0.2);
  }
  // banners
  for (const bx of [37, 72]) {
    for (let y = 53; y < 68; y++) for (let i = 0; i < 6; i++) p.set(bx + i, y, IND[i === 0 ? 4 : i === 5 ? 1 : (y > 65 && (i & 1)) ? 0 : 2 + (y < 55 ? 1 : 0)]);
    p.stamp(ICON.gem, { a: GOLD[5], b: GOLD[3], c: GOLD[2] }, bx + 1 - 1 + 1, 58);
    for (let i = -1; i < 7; i++) p.set(bx + i, 52, GOLD[3]);
  }
  // entablature + pediment
  for (let x = 26; x < 89; x++) {
    p.set(x, 43, STL[6]); p.set(x, 44, STL[5]); p.set(x, 45, (x & 1) ? STL[5] : STL[2]);
    p.set(x, 46, STL[4]); p.set(x, 47, (x % 6 === 0) ? GOLD[3] : STL[4]); p.set(x, 48, STL[4]); p.set(x, 49, STL[2]);
  }
  p.poly([[27, 43], [57, 19], [88, 43]], STL[4]);
  for (let y = 20; y < 43; y++) for (let x = 28; x < 87; x++) if (solid(p, x, y) && p.get(x, y) === p.get(57, 35)) { if (bayer(x, y) < 0.18) p.set(x, y, STL[3]); }
  for (let y = 28; y <= 40; y++) for (let x = 51; x <= 63; x++) { const d = Math.hypot(x - 57, y - 34); if (d < 6.5 && d > 5.2) p.set(x, y, y < 34 ? STL[6] : STL[2]); }
  p.stamp(ICON.gem, { a: P.crystal[5], b: P.crystal[3], c: P.crystal[1] }, 55, 32);
  gableRoof(p, { cx: 57, yP: 17, halfW: 33, yE: 44, depth: 6, R: VER, kind: 'copper', thick: 3, trim: STL });
  // ivy on the left corner
  for (let y = 50; y < 88; y++) { const n = fbm(8, y, { seed: 77, scale: 5 }); const wd = Math.round(n * 7 - (y - 50) * 0.04); for (let i = 0; i < wd; i++) if (H(i, y, 78) < 0.7) p.set(8 + i, y, LEAF[(H(i, y, 79) * 3 | 0) + 3]); }
  lay(p, L => {
    for (const tx of [17, 92]) {                    // potted topiary
      for (let j = 0; j < 6; j++) for (let i = 0; i < 7; i++) L.set(tx + i - 3, gy - 6 + j, STL[j === 0 ? 6 : i < 2 ? 5 : i < 5 ? 4 : 3]);
      for (let j = 0; j < 9; j++) for (let i = -5; i <= 5; i++) { const d = Math.hypot(i / 5, (j - 4) / 4.5); if (d > 1) continue; L.set(tx + i, gy - 16 + j, LEAF[d < 0.5 && i < 1 && j < 5 ? 5 : i < 1 ? 4 : 3]); }
    }
  });
  // front steps (below the anchor)
  for (let s = 0; s < 2; s++) for (let x = 24 - s * 2; x < 91 + s * 2; x++) { p.set(x, 92 + s * 2, STL[5]); p.set(x, 93 + s * 2, STL[2]); }
  mossLine(p, 9, 87, 20, 80, 0.6); mossLine(p, 88, 87, 18, 81, 0.5);
  tufts(p, 5, 95, 104, 18, 6);
  outlineCol(p);
  groundShade(p, 6, 110, 96, { right: 5, top: 46, depth: 3 });
  return { p, ox, oy: gy };
}

// ---- cartographer: house with lookout deck, telescope and flags --------------------------------
function cartographer() {
  const W = 92, Hh = 96, gy = 90, ox = 46, p = new PixelCanvas(W, Hh);
  plaster(p, 16, 62, 61, 24, 81);
  for (const px of [16, 32, 59, 74]) postV(p, px, 62, 24);
  beamH(p, 16, 74, 61, TIM, 2);
  masonry(p, 15, 86, 63, 4, STO, 82, { rows: [4], moss: 0.4 });
  winGlass(p, 21, 66, 8, 7, { lit: true });
  winGlass(p, 64, 66, 8, 7, { lit: true });
  door(p, ox, gy, 12, 20, { kind: 'plank', D: TEAL, porthole: true });
  const eY = roof(p, { x0: 10, x1: 82, yE: 62, yR: 38, hipL: 10, hipR: 10, R: SHG, kind: 'shingle', lift: 1, lip: 3, seed: 83, moss: 0.5 });
  ridgeCap(p, 20, 72, 34, SHG);
  eaveShadow(p, eY, 11, 81, 3, 4);
  // lookout deck on the roof (right)
  for (const sx of [55, 73]) for (let y = 30; y < 44; y++) { p.set(sx, y, TIM[4]); p.set(sx + 1, y, TIM[2]); }
  for (let y = 27; y < 31; y++) for (let x = 52; x < 78; x++) p.set(x, y, WARM[y === 27 ? 6 : (x % 4 === 0 ? 3 : 5)]);
  for (let x = 52; x < 78; x++) { p.set(x, 31, WARM[3]); p.set(x, 32, WARM[1]); }
  for (let x = 52; x < 78; x++) { p.set(x, 21, WARM[5]); p.set(x, 22, WARM[3]); }
  for (let x = 52; x < 78; x += 5) for (let y = 23; y < 27; y++) p.set(x, y, WARM[4]);
  // telescope on a tripod
  for (let t = 0; t < 6; t++) { p.set(64 - (t >> 1), 21 + t, TIM[3]); p.set(66 + (t >> 1), 21 + t, TIM[2]); }
  for (let t = 0; t < 13; t++) { const tx = 59 + t, ty = 22 - Math.round(t * 0.75); p.set(tx, ty, GOLD[4]); p.set(tx, ty + 1, GOLD[2]); if (t < 4) p.set(tx, ty - 1, GOLD[5]); }
  p.set(72, 12, GLS[6]); p.set(72, 13, GLS[4]);
  // flagpole
  for (let y = 8; y < gy; y++) { p.set(6, y, TIM[5]); p.set(7, y, TIM[2]); }
  p.set(6, 6, GOLD[5]); p.set(7, 6, GOLD[3]); p.set(6, 7, GOLD[3]); p.set(7, 7, GOLD[2]);
  for (let j = 0; j < 7; j++) for (let i = 0; i < 12 - (j === 3 ? 4 : Math.abs(j - 3) > 2 ? 2 : 0); i++) p.set(8 + i, 9 + j, (j < 3 ? P.red : P.yellow)[i < 3 ? 4 : 3 - (i > 8 ? 1 : 0)]);
  // weathervane on the ridge (left)
  for (let y = 26; y < 34; y++) p.set(22, y, MET[3]);
  for (let i = -3; i <= 4; i++) p.set(22 + i, 27, MET[4]); p.set(26, 26, MET[4]); p.set(26, 28, MET[4]); p.set(18, 26, MET[3]); p.set(18, 28, MET[3]);
  lay(p, L => {
    // basket of rolled maps
    for (let j = 0; j < 6; j++) for (let i = 0; i < 8; i++) L.set(29 + i, gy - 6 + j, THA[(i + j) % 3 === 0 ? 2 : j === 0 ? 5 : 4]);
    for (const [sx, h] of [[30, 6], [32, 8], [34, 5]]) for (let j = 0; j < h; j++) { L.set(sx, gy - 6 - j, P.parchment[4]); L.set(sx + 1, gy - 6 - j, P.parchment[2]); }
    signHang(L, 56, 72, 9, 8, ICON.compass, ICON_PAL);
    chochin(L, 36, 65, 'warm');
  });
  hangString(p, 36, 65, 65);
  outlineCol(p);
  // bunting from the pole to the deck (drawn after the outline: thin rope)
  for (let t = 0; t <= 44; t++) {
    const x = 8 + t, y = 16 + Math.round(t * 5 / 44 + Math.sin(t / 44 * Math.PI) * 4);
    p.set(x, y, ROPE);
    if (t % 6 === 3) { const c = [P.red, P.yellow, TEAL, P.blue][(t / 6 | 0) % 4]; p.set(x - 1, y + 1, c[3]); p.set(x, y + 1, c[4]); p.set(x + 1, y + 1, c[2]); p.set(x, y + 2, c[3]); }
  }
  lanternGlow(p, 36, 70);
  tufts(p, 14, gy - 1, 64, 19, 5);
  groundShade(p, 6, 79, gy, { right: 5, top: 62 });
  return { p, ox, oy: gy };
}
const ROPE = '#5a4630';

// ---- greenhouse --------------------------------------------------------------------------------
function greenhouse() {
  const W = 94, Hh = 82, gy = 76, ox = 47, p = new PixelCanvas(W, Hh);
  const x0 = 6, x1 = 88, yE = 42, yR = 17, hip = 9, wx0 = 10, wx1 = 84, wy = 44, wy1 = 66;
  const inRoof = (x, y) => { if (y < yR || y > yE) return false; const t = (y - yR) / (yE - yR); return x >= x0 + hip * (1 - t) && x <= x1 - hip * (1 - t); };
  // interior seen through the glass: floor & beds (roof) and plants (walls)
  for (let y = yR; y <= yE; y++) for (let x = x0; x <= x1; x++) if (inRoof(x, y)) p.set(x, y, (y - yR) % 9 < 5 ? '#3a3a2e' : '#2c3a30');
  for (let y = wy; y < wy1; y++) for (let x = wx0; x <= wx1; x++) p.set(x, y, y < 56 ? '#24403a' : '#1e3430');
  const puffs = [];
  for (let k = 0; k < 16; k++) puffs.push([x0 + 12 + (H(k, 1, 91) * (x1 - x0 - 24)), yR + 4 + (H(k, 2, 91) * (yE - yR - 6)), 2.5 + H(k, 3, 91) * 2.5]);
  for (let k = 0; k < 9; k++) puffs.push([wx0 + 4 + k * 8.5, 58 + (k & 1) * 2, 3.5 + H(k, 4, 91) * 1.5]);
  for (const [cx, cy, r] of puffs) for (let y = Math.floor(cy - r); y <= cy + r; y++) for (let x = Math.floor(cx - r); x <= cx + r; x++) {
    const d = Math.hypot(x - cx, y - cy) / r; if (d > 1 || H(x, y, 92) < 0.12) continue;
    p.set(x, y, LEAF[d < 0.45 && x < cx ? 5 : (x - cx) + (y - cy) < 0 ? 4 : 3]);
  }
  for (let k = 0; k < 22; k++) { const [cx, cy] = puffs[k % puffs.length]; const fx = Math.round(cx + (H(k, 5, 93) - 0.5) * 4), fy = Math.round(cy + (H(k, 6, 93) - 0.5) * 4); p.set(fx, fy, [P.red[4], P.yellow[5], P.blossom[4], P.autumn[4]][k % 4]); }
  for (let x = wx0 + 1; x < wx1; x += 6) for (let y = 47; y < 64; y++) if (H(x, y, 94) < 0.35) p.set(x + (y & 1), y, LEAF[3 + (y % 3 === 0 ? 1 : 0)]);   // climbing vines
  // glass tint + sky reflections
  for (let y = yR; y < wy1; y++) for (let x = x0; x <= x1; x++) {
    if (!solid(p, x, y)) continue;
    p.blend(x, y, GLS[5], y <= yE ? 0.3 : 0.22);
    const band = (x + y * 1.6) % 29; if (band < 4 && !(band < 1)) p.blend(x, y, '#ffffff', 0.32);
    if (y <= yE && y < yR + 6) p.blend(x, y, '#e8f6f4', 0.18);
  }
  // frames: walls
  for (let x = wx0; x <= wx1; x += 9) for (let y = wy - 1; y < wy1; y++) { p.set(x, y, FRM[4]); p.set(x + 1, y, FRM[2]); }
  for (let x = wx0; x <= wx1 + 1; x++) { p.set(x, 54, FRM[4]); p.set(x, 55, FRM[2]); p.set(x, wy1 - 1, FRM[3]); }
  // frames: roof (rafters + purlins + hips + gutter)
  for (let y = yR; y <= yE; y++) {
    const t = (y - yR) / (yE - yR), l = Math.round(x0 + hip * (1 - t)), r = Math.round(x1 - hip * (1 - t));
    for (let x = l; x <= r; x++) {
      if (x === l || x === l + 1) p.set(x, y, FRM[x === l ? 5 : 4]); else if (x === r || x === r - 1) p.set(x, y, FRM[x === r ? 2 : 3]);
      else if ((x - x0) % 9 === 4) p.set(x, y, FRM[4]); else if ((x - x0) % 9 === 5) p.set(x, y, FRM[2]);
      else if ((y - yR) % 8 === 7) p.set(x, y, FRM[3]);
    }
  }
  for (let x = x0; x <= x1; x++) { p.set(x, yE + 1, FRM[5]); p.set(x, yE + 2, MET[3]); p.set(x, yE + 3, MET[1]); }
  for (let x = x0 + hip - 1; x <= x1 - hip + 1; x++) { p.set(x, yR - 2, FRM[5]); p.set(x, yR - 1, FRM[3]); }
  for (const fx of [x0 + hip - 1, x1 - hip + 1, ox]) { p.set(fx, yR - 4, FRM[5]); p.set(fx, yR - 3, FRM[3]); }
  // propped-open roof vent
  for (let y = 21; y < 28; y++) for (let x = 56; x < 66; x++) p.set(x, y - 2, y === 21 ? FRM[5] : x === 56 || x === 65 ? FRM[4] : GLS[(x + y) % 5 === 0 ? 6 : 4]);
  for (let x = 56; x < 66; x++) p.set(x, 26, FRM[1]);
  p.set(58, 27, MET[4]); p.set(58, 28, MET[3]);
  // stone knee wall + door
  masonry(p, 9, wy1, 77, 10, STO, 95, { moss: 0.5 });
  door(p, ox, gy, 12, 22, { kind: 'slide', D: FRM, T: FRM });
  for (let j = gy - 21; j < gy - 9; j++) for (let i = ox - 5; i < ox + 5; i++) if ((i - ox + 6) % 6 && j % 4) p.set(i, j, H(i, j, 96) < 0.3 ? LEAF[4] : GLS[4]);
  lay(p, L => {
    // watering can
    for (let j = 0; j < 6; j++) for (let i = 0; i < 7; i++) L.set(84 + i, gy - 6 + j, TEAL[i < 2 ? 5 : i < 5 ? 4 : 3]);
    for (let t = 0; t < 4; t++) L.set(83 - t, gy - 4 - t, TEAL[3]);
    L.set(85, gy - 8, TEAL[4]); L.set(86, gy - 9, TEAL[4]); L.set(87, gy - 9, TEAL[4]); L.set(88, gy - 8, TEAL[3]);
    // seedling tray
    for (let i = 0; i < 9; i++) { L.set(1 + i, gy - 2, WARM[4]); L.set(1 + i, gy - 1, WARM[2]); if (i & 1) { L.set(1 + i, gy - 3, LEAF[5]); L.set(1 + i, gy - 4, LEAF[4]); } }
  });
  tufts(p, 8, gy - 1, 78, 97, 6);
  outlineCol(p);
  groundShade(p, 2, 91, gy, { right: 5, top: 44 });
  return { p, ox, oy: gy };
}

// ---- Bram's house: old miner's stone & board house ----------------------------------------------
function bramHouse() {
  const W = 92, Hh = 88, gy = 82, ox = 44, p = new PixelCanvas(W, Hh);
  boards(p, 14, 50, 61, 15, OLD, 101, 5);
  masonry(p, 13, 64, 63, 18, STO, 102, { minW: 5, maxW: 9, rows: [4, 5], moss: 0.55 });
  beamH(p, 13, 63, 63, TIM, 2);
  shoji(p, 20, 53, 9, 7, { T: OLD, seed: 3 });
  shoji(p, 61, 53, 9, 7, { T: OLD, seed: 4, shut: 'right' });
  winGlass(p, 60, 69, 8, 6, { lit: true, T: OLD });
  door(p, ox, gy, 12, 19, { kind: 'plank', D: OLD, T: OLD, straps: true });
  const eY = roof(p, { x0: 8, x1: 80, yE: 50, yR: 26, hipL: 10, hipR: 10, R: KAW, kind: 'tile', lift: 2, lip: 3, seed: 103, moss: 0.8 });
  for (const [tx, ty] of [[30, 34], [54, 41], [42, 29]]) for (let j = 0; j < 4; j++) for (let i = 0; i < 4; i++) if (solid(p, tx + i, ty + j) && j < 3) p.set(tx + i, ty + j, KAW[[5, 4, 4, 2][i] - (j === 2 ? 1 : 0)]);   // newer replacement tiles
  ridgeCap(p, 20, 68, 22, KAW);
  eaveShadow(p, eY, 9, 79, 3, 4);
  chimney(p, 61, 6, 8, 26, 104);
  // crossed picks plaque above the door
  p.rect(39, 56, 11, 6, OLD[1]); for (let j = 57; j < 61; j++) for (let i = 40; i < 49; i++) p.set(i, j, OLD[j === 57 ? 5 : 4]);
  p.stamp(ICON.picks, ICON_PAL, 42, 57 - 1);
  lay(p, L => {
    // cart wheel leaning on the wall
    for (let y = -6; y <= 6; y++) for (let x = -6; x <= 6; x++) { const d = Math.hypot(x, y); if (d <= 6.4 && d > 5) L.set(80 + x, gy - 7 + y, d > 5.8 ? MET[2] : OLD[x + y < 0 ? 5 : 3]); else if (d <= 1.2) L.set(80 + x, gy - 7 + y, OLD[2]); }
    for (let t = -5; t <= 5; t++) { L.set(80 + t, gy - 7, OLD[4]); L.set(80, gy - 7 + t, OLD[4]); }
    // ore pile with glints
    for (let k = 0; k < 7; k++) { const rx = 1 + (H(k, 1, 105) * 9 | 0), ry = gy - 2 - (k > 3 ? 3 : 0) - (H(k, 2, 105) * 2 | 0); L.rect(rx, ry, 4, 3, STO[4]); L.set(rx, ry, STO[6]); L.set(rx + 3, ry + 2, STO[2]); if (k % 3 === 0) L.set(rx + 2, ry + 1, k === 3 ? P.crystal[5] : P.copper[4]); }
    // iron mine lantern
    L.set(54, 57, MET[3]); L.rect(53, 58, 3, 1, MET[2]); L.rect(53, 59, 3, 3, GLW[4]); L.set(53, 59, GLW[5]); L.rect(53, 62, 3, 1, MET[2]);
  });
  hangString(p, 54, 54, 56);
  tufts(p, 12, gy - 1, 64, 106, 5);
  outlineCol(p);
  lanternGlow(p, 54, 60, 7, 0.28);
  groundShade(p, 1, 88, gy, { right: 5, top: 50 });
  return { p, ox, oy: gy };
}

// ---- observatory: domed tower on a rocky knoll ------------------------------------------------
function observatory() {
  const W = 78, Hh = 112, gy = 104, ox = 39, p = new PixelCanvas(W, Hh);
  // knoll
  const mw = 70, mh = 18, mask = maskFn(mw, mh, (x, y) => { const dx = (x - mw / 2) / (mw / 2), dy = (y - mh + 1) / mh; return dx * dx + dy * dy * 0.9 < 1 + (H(x >> 2, 1, 111) - 0.5) * 0.25 && y > 2 - (Math.abs(dx) < 0.6 ? 2 : 0); });
  rockPlanes(p, mask, mw, mh, STO, 112, { ox: 4, oy: gy - mh, lipFrac: 0.4 });
  // tower
  const tx0 = 19, tx1 = 59;
  ashlar(p, tx0, 46, tx1 - tx0 + 1, 46, STL, 113, 7, 5, 4);
  cyl(p, tx0, tx1, 46, 92);
  winGlass(p, 27, 60, 3, 9, { lit: true, T: STL, cross: false });
  winGlass(p, 49, 66, 3, 9, { lit: true, T: STL, cross: false });
  winGlass(p, 37, 54, 4, 7, { lit: true, T: STL, cross: false, arch: true });
  // grass and moss on the knoll top, steps to the door
  mossLine(p, 6, gy - mh + 5, 66, 114, 0.55);
  for (let s = 0; s < 4; s++) for (let x = ox - 8 - s; x <= ox + 8 + s; x++) { p.set(x, gy - 13 + s * 3, STO[5]); p.set(x, gy - 12 + s * 3, STO[4]); p.set(x, gy - 11 + s * 3, STO[2]); }
  door(p, ox, gy - 13, 10, 16, { kind: 'arch', step: false });
  p.stamp(['.c.', 'ccc', '.c.'], { c: GOLD[4] }, ox - 1, gy - 26);
  // gallery cornice + balustrade
  for (let x = 15; x <= 63; x++) { p.set(x, 44, STL[6]); p.set(x, 45, STL[5]); p.set(x, 46, STL[3]); p.set(x, 47, STL[1]); }
  for (let x = 16; x <= 62; x++) { p.set(x, 37, STL[6]); p.set(x, 38, STL[4]); if (x % 3 === 1) for (let y = 39; y < 44; y++) p.set(x, y, STL[x < 40 ? 5 : 3]); }
  // copper dome
  const cx = 39, cy = 37, rx = 20, ry = 22;
  for (let y = cy - ry; y <= cy; y++) for (let x = cx - rx; x <= cx + rx; x++) {
    const nx = (x + 0.5 - cx) / rx, ny = (y + 0.5 - cy) / ry, d = nx * nx + ny * ny; if (d > 1) continue;
    const nz = Math.sqrt(1 - d), L = -0.55 * nx - 0.6 * ny * 0.6 + 0.6 * nz;
    let c = L > 0.62 ? 5 : L > 0.42 ? 4 : L > 0.18 ? 3 : L > 0 ? 2 : 1;
    const lon = Math.asin(clamp(nx / Math.sqrt(Math.max(0.0001, 1 - ny * ny)), -1, 1));
    const rib = Math.abs(((lon / (Math.PI / 9)) % 1 + 1) % 1 - 0.5) > 0.42;
    if (rib) c = nx < 0 ? Math.min(6, c + 1) : Math.max(1, c - 1);
    if ((cy - y) % 7 === 0 && y < cy - 1) c = Math.max(1, c - 1);
    if (bayer(x, y) < 0.15 && c > 1) c -= 1;
    p.set(x, y, VER[c]);
  }
  for (let y = cy - ry + 1; y <= cy; y++) for (let x = 41; x <= 45; x++) if (solid(p, x, y)) p.set(x, y, x === 41 ? VER[6] : x === 45 ? VER[1] : INTERIOR[0]);   // shutter slit
  for (let x = cx - rx; x <= cx + rx; x++) { p.set(x, cy + 1, VER[4]); p.set(x, cy + 2, VER[2]); }
  // telescope poking out
  for (let t = 0; t < 14; t++) { const x = 43 + t, y = 26 - Math.round(t * 0.85); p.set(x, y, GOLD[5]); p.set(x, y + 1, GOLD[3]); p.set(x + 1, y + 1, GOLD[2]); }
  p.set(57, 14, GLS[6]); p.set(57, 13, GLS[5]);
  // finial
  for (let y = cy - ry - 5; y < cy - ry + 1; y++) p.set(cx, y, GOLD[y < cy - ry - 2 ? 5 : 3]);
  p.set(cx - 1, cy - ry - 4, GOLD[4]); p.set(cx + 1, cy - ry - 4, GOLD[4]); p.set(cx, cy - ry - 6, GOLD[5]);
  outlineCol(p);
  tufts(p, 6, gy - 2, 66, 115, 6);
  groundShade(p, 4, 72, gy, { right: 5, top: 30, depth: 3 });
  return { p, ox, oy: gy };
}

// ---- chicken coop --------------------------------------------------------------------------------
function coop() {
  const W = 70, Hh = 60, gy = 54, ox = 35, p = new PixelCanvas(W, Hh);
  // raised floor on stilts, straw underneath
  for (let y = 46; y < gy; y++) for (let x = 15; x < 55; x++) p.set(x, y, INTERIOR[y < 49 ? 1 : 2]);
  for (let k = 0; k < 30; k++) p.set(15 + (H(k, 1, 121) * 40 | 0), 50 + (H(k, 2, 121) * 4 | 0), THA[4 + (k & 1)]);
  for (const sx of [14, 33, 52]) for (let y = 46; y < gy; y++) { p.set(sx, y, WARM[4]); p.set(sx + 1, y, WARM[2]); }
  boards(p, 14, 29, 41, 17, WARM, 122, 4);
  beamH(p, 13, 45, 43, WARM, 2);
  postV(p, 13, 29, 17, WARM, 2); postV(p, 54, 29, 17, WARM, 2);
  // nest hole with a curious hen
  for (let y = 33; y <= 41; y++) for (let x = 18; x <= 26; x++) { const d = Math.hypot(x - 22, y - 37); if (d <= 4.2) p.set(x, y, d > 3.3 ? WARM[y < 37 ? 2 : 5] : INTERIOR[1]); }
  p.stamp(['..r..', '.rww.', '.wwwy', '.wkwy', 'wwww.', 'wwww.'], { r: P.red[3], w: P.white, k: P.ink, y: P.yellow[4] }, 20, 35);
  for (let x = 20; x < 24; x++) p.set(x, 40, '#cfc4b8');
  shoji(p, 44, 34, 6, 5, { T: WARM, seed: 3 });
  door(p, ox, 46, 8, 11, { kind: 'plank', T: WARM, D: WARM, step: false });
  // ramp with cleats down to the ground
  for (let y = 46; y < gy; y++) { const w2 = 4 + ((y - 46) >> 2); for (let x = ox - w2; x <= ox + w2 - 1; x++) p.set(x, y, WARM[(y - 46) % 3 === 0 ? 6 : x < ox - 1 ? 5 : 4]); }
  const eY = roof(p, { x0: 9, x1: 60, yE: 29, yR: 13, hipL: 7, hipR: 7, R: THA, kind: 'thatch', lift: 1, lip: 3, seed: 123, moss: 0.5 });
  ridgeCap(p, 16, 53, 9, THA, 'thatch', { T: WARM });
  eaveShadow(p, eY, 10, 59, 3, 3);
  lay(p, L => {
    for (let i = 0; i < 11; i++) { L.set(1 + i, gy - 4, WARM[5]); L.set(1 + i, gy - 3, WARM[4]); L.set(1 + i, gy - 2, WARM[3]); L.set(1 + i, gy - 1, WARM[2]); if (i > 0 && i < 10) L.set(1 + i, gy - 5, P.yellow[(i & 1) ? 4 : 3]); }
    for (let j = 0; j < 4; j++) for (let i = 0; i < 9; i++) L.set(58 + i, gy - 4 + j, THA[(i + j) & 1 ? 3 : 4]);
    for (const [ex, c] of [[59, P.white], [62, '#f0d8b0'], [64, P.white]]) { L.set(ex, gy - 5, c); L.set(ex + 1, gy - 5, c); L.set(ex, gy - 6, c); }
  });
  for (let k = 0; k < 16; k++) p.set(4 + (H(k, 3, 124) * 62 | 0), gy + (H(k, 4, 124) * 2 | 0), THA[4 + (k & 1)]);
  outlineCol(p);
  groundShade(p, 1, 66, gy, { right: 4, top: 30 });
  return { p, ox, oy: gy };
}

// ---- barn (front gable) -------------------------------------------------------------------------
function barn() {
  const W = 90, Hh = 96, gy = 90, ox = 45, p = new PixelCanvas(W, Hh);
  const cx = 45, yP = 22, halfW = 38, yE = 52, wx0 = 13, wx1 = 77;
  const ey = x => yP + (yE - yP) * Math.abs(x - cx) / halfW;
  boards(p, wx0, yP, wx1 - wx0 + 1, gy - yP, BRN, 131, 5);
  for (let x = wx0; x <= wx1; x++) for (let y = yP; y < ey(x); y++) p.set(x, y, 0);
  for (let y = 50; y < gy; y++) { p.set(wx0, y, CRM[4]); p.set(wx0 + 1, y, CRM[3]); p.set(wx1 - 1, y, CRM[3]); p.set(wx1, y, CRM[2]); }
  for (let x = wx0; x <= wx1; x++) { p.set(x, 52, CRM[4]); p.set(x, 53, CRM[2]); }
  masonry(p, wx0 - 1, gy - 4, wx1 - wx0 + 3, 4, STO, 132, { rows: [4], moss: 0.5 });
  // hayloft
  for (let y = 31; y < 44; y++) for (let x = 39; x < 52; x++) {
    const top = 35 + Math.round(Math.sin(x * 0.9) * 1.2 + (H(x, 1, 136) - 0.5) * 2);
    p.set(x, y, y >= top ? THA[clamp(Math.round(4 - (y - top) * 0.35 + (H(x, y, 137) - 0.5) * 2 - (x > 48 ? 1 : 0)), 1, 6)] : INTERIOR[y < 33 ? 0 : 1]);
  }
  for (let x = 37; x < 54; x++) { p.set(x, 30, CRM[4]); p.set(x, 44, CRM[2]); } for (let y = 30; y < 45; y++) { p.set(37, y, CRM[4]); p.set(38, y, CRM[3]); p.set(52, y, CRM[3]); p.set(53, y, CRM[2]); }
  for (let k = 0; k < 8; k++) p.set(40 + (H(k, 1, 133) * 11 | 0), 44 + (k & 1), THA[5]);
  for (let x = 43; x < 50; x++) { p.set(x, 26, TIM[5]); p.set(x, 27, TIM[2]); }                     // hoist beam
  // windows + big door
  for (const wx of [19, 63]) { winGlass(p, wx, 61, 8, 8, { lit: false, T: CRM }); }
  door(p, ox, gy, 26, 29, { kind: 'double', D: BRN, T: TIM, xbrace: CRM });
  for (let x = ox - 15; x <= ox + 14; x++) { p.set(x, gy - 31, MET[4]); p.set(x, gy - 30, MET[1]); }
  gableRoof(p, { cx, yP, halfW, yE, depth: 14, R: SHG, kind: 'shingle', thick: 3, trim: CRM, seed: 134 });
  // rooster weathervane at the back of the ridge
  for (let y = 2; y < 9; y++) p.set(cx, y, MET[3]);
  p.stamp(['.aa...', 'aaa..a', '.aaaaa', '..aaa.'], { a: MET[2] }, cx - 3, 0);
  lay(p, L => {
    for (let j = 0; j < 10; j++) for (let i = 0; i < 12; i++) { const d = Math.hypot((i - 5.5) / 6, (j - 9) / 9); if (d > 1) continue; L.set(1 + i, gy - 10 + j, THA[d < 0.5 && i < 6 ? 5 : i < 6 ? 4 : 3]); }
    for (let j = 0; j < 9; j++) for (let i = 0; i < 6; i++) L.set(80 + i, gy - 9 + j, MET[j === 0 ? 5 : i < 2 ? 4 : i < 4 ? 3 : 2]);
    for (let i = 0; i < 6; i++) L.set(80 + i, gy - 6, MET[1]);
  });
  hangString(p, 47, 28, 33); p.set(47, 34, MET[4]); p.set(48, 34, MET[3]);
  tufts(p, 11, gy - 1, 68, 135, 6);
  outlineCol(p);
  groundShade(p, 1, 86, gy, { right: 5, top: 30 });
  return { p, ox, oy: gy };
}

// ---- windmill (6 frames: sails turning) --------------------------------------------------------
function windmillBase() {
  const W = 100, Hh = 118, gy = 112, ox = 50, p = new PixelCanvas(W, Hh);
  const top = 40, hw = y => Math.round(9 + (y - top) / (gy - top) * 7);
  for (let y = top; y < gy; y++) { const h2 = hw(y); for (let x = ox - h2; x < ox + h2; x++) p.set(x, y, 1); }
  tex(p, ox - 16, top, 32, gy - top, PLA, { base: 4, amp: 0.85, seed: 141, sx: 9, sy: 5, dith: 0.8, lo: 3, hi: 5 });
  for (let y = 0; y < top; y++) for (let x = 0; x < W; x++) p.set(x, y, 0);
  for (let y = top; y < gy; y++) { const h2 = hw(y); for (let x = 0; x < W; x++) if (x < ox - h2 || x >= ox + h2) p.set(x, y, 0); }
  const sb = new PixelCanvas(W, Hh); masonry(sb, ox - 17, 98, 34, gy - 98, STO, 142, { moss: 0.5 });
  for (let y = 98; y < gy; y++) { const h2 = hw(y); for (let x = ox - h2; x < ox + h2; x++) p.set(x, y, sb.get(x, y)); }
  for (const by of [60, 80]) { const h2 = hw(by); for (let x = ox - h2; x < ox + h2; x++) { p.set(x, by, TIM[5]); p.set(x, by + 1, TIM[3]); p.set(x, by + 2, TIM[2]); } }
  shoji(p, ox - 3, 67, 6, 7, { seed: 9 });
  shoji(p, ox - 3, 86, 6, 6, { seed: 10 });
  cyl(p, ox - 16, ox + 15, top, gy - 1);
  door(p, ox, gy, 10, 15, { kind: 'arch' });
  // thatched cap
  const ccx = ox, ccy = 46;
  for (let y = 26; y <= 46; y++) for (let x = ccx - 16; x <= ccx + 16; x++) {
    const nx = (x + 0.5 - ccx) / 16, ny = (y + 0.5 - ccy) / 20, d = nx * nx + ny * ny; if (d > 1) continue;
    const L = -0.6 * nx - 0.4 * ny + 0.5 * Math.sqrt(1 - d) + (fbm(x * 2.4, y * 0.45, { seed: 143, scale: 6 }) - 0.5) * 0.7;
    let c = L > 0.55 ? 5 : L > 0.35 ? 4 : L > 0.12 ? 3 : L > -0.1 ? 2 : 1;
    if ((46 - y) % 6 === 0 && H(x, y, 144) < 0.5) c = Math.max(1, c - 2);
    p.set(x, y, THA[c]);
  }
  for (let x = ccx - 16; x <= ccx + 16; x++) { p.set(x, 47, THA[x & 1 ? 4 : 3]); p.set(x, 48, THA[2]); p.set(x, 49, THA[0]); }
  for (let y = 22; y < 27; y++) { p.set(ccx, y, TIM[5]); p.set(ccx + 1, y, TIM[2]); }
  p.set(ccx, 21, GOLD[5]);
  dkRect(p, ox - 15, 50, 30, 3, 0.4);
  tufts(p, ox - 18, gy - 1, 36, 145, 4);
  outlineCol(p);
  groundShade(p, ox - 17, ox + 16, gy, { right: 5, top: 50 });
  return { p, ox, oy: gy, hub: [ox, 46] };
}
function windmillFrame(base, f) {
  const p = base.p.clone(), [hx, hy] = base.hub, L = new PixelCanvas(p.w, p.h);
  const a0 = f * Math.PI / 12 + 0.3;
  for (let y = 0; y < p.h; y++) for (let x = 0; x < p.w; x++) {
    const dx = x + 0.5 - hx, dy = y + 0.5 - hy, r = Math.hypot(dx, dy); if (r < 3 || r > 45) continue;
    for (let k = 0; k < 4; k++) {
      const a = a0 + k * Math.PI / 2, ca = Math.cos(a), sa = Math.sin(a);
      const al = dx * ca + dy * sa, pe = -dx * sa + dy * ca;
      if (al < 3) continue;
      if (Math.abs(pe) <= 1.1) { L.set(x, y, pe < 0 ? TIM[5] : TIM[3]); break; }
      if (al > 11 && al < 45 && pe > 1.1 && pe < 10) {
        const lat = (al % 5.5) < 1 || pe > 8.9 || al > 43.8;
        L.set(x, y, lat ? TIM[4] : CRM[pe < 4 ? 4 : pe < 7 ? 3 : 2]);
        break;
      }
    }
  }
  outlineCol(L);
  p.draw(L);
  for (let y = -3; y <= 3; y++) for (let x = -3; x <= 3; x++) { const d = Math.hypot(x, y); if (d <= 3.2) p.set(hx + x, hy + y, d < 1.3 ? MET[5] : d < 2.3 ? TIM[x + y < 0 ? 5 : 3] : TIM[1]); }
  return p;
}

// ================================================================ registry / baking ==========
const ART = {
  house_player: { variants: [house0, house1, house2, house3] },
  forge: { base: forgeBase, frame: forgeFrame },
  general_store: { variants: [generalStore] },
  museum: { variants: [museum] },
  cartographer: { variants: [cartographer] },
  greenhouse: { variants: [greenhouse] },
  bram_house: { variants: [bramHouse] },
  observatory: { variants: [observatory] },
  coop: { variants: [coop] },
  barn: { variants: [barn] },
  windmill: { base: windmillBase, frame: windmillFrame },
};

/** Bake one building id as variants x frames from its prop def (names: p:<id>[:<v>][.f<n>]). */
export function bakeBuilding(A, id) {
  const d = DEFS[id], art = ART[id]; if (!d || !art) return;
  const nv = d.variants || 1, nf = d.anim ? d.anim.frames : 0;
  for (let v = 0; v < nv; v++) {
    const name = 'p:' + id + (nv > 1 ? ':' + v : '');
    if (art.base) {
      const b = art.base(v);
      if (!nf) { A.add(name, b.p, { ox: b.ox, oy: b.oy }); continue; }
      for (let f = 0; f < nf; f++) A.add(name + '.f' + f, art.frame(b, f), { ox: b.ox, oy: b.oy });
    } else {
      const b = art.variants[Math.min(v, art.variants.length - 1)]();
      if (!nf) A.add(name, b.p, { ox: b.ox, oy: b.oy });
      else for (let f = 0; f < nf; f++) A.add(name + '.f' + f, b.p, { ox: b.ox, oy: b.oy });
    }
  }
}
export const BUILDING_IDS = Object.keys(ART);
// One baker per building so zone loading yields between them (keeps the loading screen smooth).
for (const id of BUILDING_IDS) registerBaker('zone:greenhaven', A => bakeBuilding(A, id));
