// Item, tool and facility icons (atlas group 'items', boot). All 16x16, anchor = centre (8,8).
//   i:<itemId>            every item in src/data/items.js
//   t:<toolKey>:<level>   every level of TOOLS (src/data/tools.js)
//   f:<facKey>:<level>    every level of FACILITIES
// Style: one game pixel, coloured outlines (darkest tone of the touching material, never black),
// light from the top-left, 3-5 tone hue-shifted shading, selective rim/specular highlights.
// The painting kit below is also used by src/art/ui.js (glyphs, frames, logo).
import { registerBaker } from '../render/atlas.js';
import { PixelCanvas } from './pixel.js';
import { P } from './palette.js';
import { toHex, rgbToHsl, hslToHex, mix, shade } from './color.js';
import { hash2 } from '../core/rng.js';
import { ITEMS } from '../data/items.js';
import { ORES } from '../data/ores.js';
import { TOOLS, FACILITIES } from '../data/tools.js';

// ============================================================================================
// Kit
// ============================================================================================
export const hexOf = v => toHex(v & 255, (v >>> 8) & 255, (v >>> 16) & 255);
const clamp = (v, a, b) => v < a ? a : v > b ? b : v;
const LX = -0.55, LY = -0.72, LZ = 0.42;            // light from the top-left (normalised below)
const LN = Math.hypot(LX, LY, LZ), Lx = LX / LN, Ly = LY / LN, Lz = LZ / LN;
const FLAT = Lz;                                    // brightness of a surface facing the viewer

// Coloured outline tone for a material colour (packed): much darker, hue drifted to violet.
const _ot = new Map();
export function outlineOf(v) {
  let c = _ot.get(v); if (c) return c;
  let [h, s, l] = rgbToHsl(v & 255, (v >>> 8) & 255, (v >>> 16) & 255);
  if (s < 0.1) { h = 258; s = 0.2; }
  const dh = ((262 - h + 540) % 360) - 180; h += dh * 0.18;
  s = Math.min(0.78, s * 0.8 + 0.16); l = Math.min(0.17, l * 0.28 + 0.05);
  c = hslToHex(h, s, l); _ot.set(v, c); return c;
}
// 1px coloured outline around opaque pixels (semi-transparent glow pixels are skipped).
export function outlineAuto(p, { color = null, minAlpha = 150 } = {}) {
  return p.outline((x, y, nv) => (nv >>> 24) < minAlpha ? null : (color || outlineOf(nv)));
}
// Hand-shaded pixel rows. map: char -> '#hex' | index into o.ramp | [ramp, index]. Digits default
// to o.ramp[digit]. '.' and ' ' are transparent.
export function art(rows, map = {}, o = {}) {
  const p = o.into || new PixelCanvas(o.w || 16, o.h || 16), ramp = o.ramp, ox = o.x | 0, oy = o.y | 0;
  for (let y = 0; y < rows.length; y++) {
    const r = rows[y];
    for (let x = 0; x < r.length; x++) {
      const ch = r[x]; if (ch === '.' || ch === ' ') continue;
      let c = map[ch];
      if (c === undefined && ch >= '0' && ch <= '9') c = +ch;
      if (typeof c === 'number') c = ramp[clamp(c, 0, ramp.length - 1)];
      else if (Array.isArray(c)) c = c[0][clamp(c[1], 0, c[0].length - 1)];
      if (c == null) continue;
      p.set(x + ox, y + oy, c);
    }
  }
  return p;
}
// Auto-shaded material map. legend: char -> '#hex' (fixed) | { r: ramp, b: bevel px, k: contrast,
// g: position gradient, lo, hi, mid, on: surfaceChar (share shading of another region), ao, spec }.
export function paintMap(rows, legend, o = {}) {
  const W = o.w || 16, H = o.h || 16, ox = o.x | 0, oy = o.y | 0;
  const p = o.into || new PixelCanvas(W, H), N = W * H;
  const ch = new Array(N).fill(null), surf = new Array(N).fill(null);
  for (let y = 0; y < rows.length; y++) for (let x = 0; x < rows[y].length; x++) {
    const c = rows[y][x]; if (c === '.' || c === ' ') continue;
    const X = x + ox, Y = y + oy; if (X < 0 || Y < 0 || X >= W || Y >= H) continue;
    const L = legend[c]; if (L == null) continue;
    ch[Y * W + X] = c; surf[Y * W + X] = (typeof L === 'object' && L.on) || c;
  }
  // chamfer distance to the edge of each surface
  const d = new Float32Array(N);
  const same = (i, x, y) => x >= 0 && y >= 0 && x < W && y < H && surf[y * W + x] === surf[i];
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const i = y * W + x; if (surf[i] == null) continue;
    d[i] = (same(i, x - 1, y) && same(i, x + 1, y) && same(i, x, y - 1) && same(i, x, y + 1)) ? 99 : 1;
  }
  for (let pass = 0; pass < 2; pass++) {
    const fw = pass === 0;
    for (let yy = 0; yy < H; yy++) for (let xx = 0; xx < W; xx++) {
      const x = fw ? xx : W - 1 - xx, y = fw ? yy : H - 1 - yy, i = y * W + x; if (surf[i] == null || d[i] <= 1) continue;
      const s = fw ? -1 : 1;
      if (same(i, x + s, y)) d[i] = Math.min(d[i], d[y * W + x + s] + 1);
      if (same(i, x, y + s)) d[i] = Math.min(d[i], d[(y + s) * W + x] + 1);
      if (same(i, x + s, y + s)) d[i] = Math.min(d[i], d[(y + s) * W + x + s] + 1.41);
      if (same(i, x - s, y + s)) d[i] = Math.min(d[i], d[(y + s) * W + x - s] + 1.41);
    }
  }
  // connected components per surface (bbox for the position gradient)
  const comp = new Int16Array(N).fill(-1), boxes = [];
  for (let i = 0; i < N; i++) {
    if (surf[i] == null || comp[i] >= 0) continue;
    const id = boxes.length, b = { x0: W, y0: H, x1: -1, y1: -1 }; boxes.push(b);
    const st = [i]; comp[i] = id;
    while (st.length) {
      const j = st.pop(), x = j % W, y = (j / W) | 0;
      if (x < b.x0) b.x0 = x; if (x > b.x1) b.x1 = x; if (y < b.y0) b.y0 = y; if (y > b.y1) b.y1 = y;
      for (const [nx, ny] of [[x + 1, y], [x - 1, y], [x, y + 1], [x, y - 1]]) {
        if (nx < 0 || ny < 0 || nx >= W || ny >= H) continue; const k = ny * W + nx;
        if (comp[k] < 0 && surf[k] === surf[i]) { comp[k] = id; st.push(k); }
      }
    }
  }
  const hgt = (x, y, i0) => {
    if (x < 0 || y < 0 || x >= W || y >= H) return 0; const i = y * W + x;
    if (surf[i] !== surf[i0]) return 0;
    const L = legend[ch[i0]], B = (typeof L === 'object' && L.b) || 2.5, t = Math.min(1, d[i] / B);
    return Math.sqrt(1 - (1 - t) * (1 - t)) * B * 0.5;
  };
  const out = new Int8Array(N).fill(-1);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const i = y * W + x, c = ch[i]; if (c == null) continue;
    const L = legend[c];
    if (typeof L === 'string') { p.set(x, y, L); continue; }
    const r = L.r, lo = L.lo ?? 1, hi = L.hi ?? r.length - 1, mid = L.mid ?? (lo + hi) / 2 + 0.25;
    const gx = hgt(x + 1, y, i) - hgt(x - 1, y, i), gy = hgt(x, y + 1, i) - hgt(x, y - 1, i);
    const nx = -gx, ny = -gy, nz = 1, nl = Math.hypot(nx, ny, nz);
    let t = (nx * Lx + ny * Ly + nz * Lz) / nl - FLAT;
    const b = boxes[comp[i]], u = b.x1 > b.x0 ? ((x - b.x0) / (b.x1 - b.x0)) * 2 - 1 : 0, v = b.y1 > b.y0 ? ((y - b.y0) / (b.y1 - b.y0)) * 2 - 1 : 0;
    t -= (u * 0.45 + v * 0.65) * (L.g ?? 0.35);
    let idx = Math.round(mid + t * (L.k ?? 3));
    if (L.ao && y > 0 && surf[i - W] != null && surf[i - W] !== surf[i] && !(legend[ch[i - W]]?.on === surf[i])) idx -= 1;
    idx = clamp(idx, lo, hi); out[i] = idx;
    p.set(x, y, L.spec && idx >= hi && t > (L.specT ?? 0.55) ? L.spec : r[idx]);
  }
  p.idx = out;
  return p;
}
// Point inside polygon
export function inPoly(x, y, pts) {
  let c = false;
  for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) {
    const [xi, yi] = pts[i], [xj, yj] = pts[j];
    if ((yi > y) !== (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) c = !c;
  }
  return c;
}
// Faceted rock/crystal chunk: polygon silhouette split into Voronoi facets, each lit as a flat plane
// tilted from a dome. Returns the per-pixel ramp index (Int8Array, -1 outside) for decorations.
export function chunk(p, pts, ramp, o = {}) {
  const W = p.w, H = p.h, seed = o.seed ?? 1, n = o.facets ?? 7, lo = o.lo ?? 1, hi = o.hi ?? ramp.length - 1;
  const mid = o.mid ?? (lo + hi) / 2 + 0.3, k = o.k ?? 3.4, tilt = o.tilt ?? 0.6;
  const m = new Uint8Array(W * H); let x0 = W, y0 = H, x1 = -1, y1 = -1;
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) if (inPoly(x + .5, y + .5, pts)) { m[y * W + x] = 1; if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y; }
  const cx = (x0 + x1 + 1) / 2, cy = (y0 + y1 + 1) / 2, rx = (x1 - x0 + 1) / 2, ry = (y1 - y0 + 1) / 2;
  const S = [];
  for (let i = 0; i < n; i++) {
    const a = (i / n) * Math.PI * 2 + hash2(i, 3, seed) * 0.9, rr = i === 0 ? 0.05 : 0.35 + hash2(i, 5, seed) * 0.5;
    const sx = cx + Math.cos(a) * rx * rr, sy = cy + Math.sin(a) * ry * rr - (i === 0 ? ry * 0.25 : 0);
    const dx = (sx - cx) / rx, dy = (sy - cy) / ry;
    let nx = dx * 0.95 + (hash2(i, 7, seed) - .5) * tilt, ny = dy * 0.95 + (hash2(i, 9, seed) - .5) * tilt;
    const nz = Math.sqrt(Math.max(0.08, 1 - dx * dx - dy * dy)), nl = Math.hypot(nx, ny, nz);
    const b = (nx * Lx + ny * Ly + nz * Lz) / nl;
    S.push({ sx, sy, idx: clamp(Math.round(mid + (b - FLAT) * k), lo, hi) });
  }
  const fac = new Int8Array(W * H).fill(-1);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    if (!m[y * W + x]) continue; let best = 1e9, bi = 0;
    for (let i = 0; i < S.length; i++) { const dd = (x + .5 - S[i].sx) ** 2 + (y + .5 - S[i].sy) ** 2; if (dd < best) { best = dd; bi = i; } }
    fac[y * W + x] = bi;
  }
  const inM = (x, y) => x >= 0 && y >= 0 && x < W && y < H && m[y * W + x];
  const idx = new Int8Array(W * H).fill(-1);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const i = y * W + x; if (!m[i]) continue;
    let v = S[fac[i]].idx;
    // crisp ridge: lit side of a crease catches light
    const r = inM(x + 1, y) ? fac[i + 1] : -1, d = inM(x, y + 1) ? fac[i + W] : -1;
    if ((r >= 0 && r !== fac[i] && S[r].idx < v) || (d >= 0 && d !== fac[i] && S[d].idx < v)) v += 1;
    if (!inM(x, y + 1)) v -= 1;                                   // ambient occlusion at the base
    else if ((!inM(x - 1, y) || !inM(x, y - 1)) && v >= mid) v += 1; // rim light on the lit silhouette
    if (o.vgrad) v -= Math.round((y - y0) / Math.max(1, y1 - y0) * o.vgrad);
    idx[i] = clamp(v, lo, hi);
    p.set(x, y, ramp[idx[i]]);
  }
  return { idx, mask: m, fac, x0, y0, x1, y1 };
}
// small 4-point sparkle
export function sparkle(p, x, y, c = P.white, arm = 1, core = null) {
  p.set(x, y, core || c);
  for (let i = 1; i <= arm; i++) { p.set(x - i, y, c); p.set(x + i, y, c); p.set(x, y - i, c); p.set(x, y + i, c); }
  return p;
}
// translucent glow pixels around the (already outlined) silhouette
export function halo(p, color, a = 0.35) {
  const src = p.data.slice(), W = p.w, H = p.h;
  const op = (x, y) => x >= 0 && y >= 0 && x < W && y < H && (src[y * W + x] >>> 24) > 200;
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    if (op(x, y)) continue;
    if (op(x + 1, y) || op(x - 1, y) || op(x, y + 1) || op(x, y - 1)) p.blend(x, y, color, a);
    else if (op(x + 1, y + 1) || op(x - 1, y - 1) || op(x + 1, y - 1) || op(x - 1, y + 1)) p.blend(x, y, color, a * 0.45);
  }
  return p;
}
// 6-tone hue-shifted ramp from an ORES colour quad [dark, mid, light, highlight]
export function ramp6(c) { return [shade(c[0], -0.22), c[0], mix(c[0], c[1], 0.55), c[1], c[2], c[3]]; }
const PC = (w = 16, h = 16) => new PixelCanvas(w, h);
const fin = (p, o) => outlineAuto(p, o);

// ============================================================================================
// Local hue-shifted ramps (dark -> light)
// ============================================================================================
const R = {
  rock:   ['#1e1a24', '#353039', '#4e4850', '#6b6468', '#8d8584', '#b0a69e', '#d4cabd'],
  coal:   ['#0c0a12', '#16131e', '#221d2c', '#30293c', '#463d58', '#6a6288', '#a8a4c8'],
  quartz: ['#5a5672', '#8a88a4', '#b8b6cc', '#dcdae6', '#f6f4f8'],
  patina: ['#173a36', '#26685a', '#3f9a7c', '#7ccaa4'],
  rust:   ['#2a120e', '#4a1e16', '#74321e', '#9c4a28', '#c06a38', '#e09a5a'],
  hema:   ['#14141c', '#262734', '#3e4152', '#626a7e', '#9aa6ba'],
  sand:   ['#4a3420', '#7a5634', '#a7794a', '#c99d62', '#e2c184', '#f3e0ac'],
  bone:   ['#3e2e26', '#6a5244', '#998070', '#c4b098', '#e4d6bc', '#fbf3e0'],
  slate:  ['#1c1626', '#2c2438', '#41374f', '#584c68', '#756887', '#9a8eaa'],
  teal:   P.biolum,
  wood:   P.wood, metal: P.metal, gold: P.gold, copper: P.copper,
};
const ORE_R = {}; for (const id in ORES) ORE_R[id] = ramp6(ORES[id].colors);

// ============================================================================================
// Ores (raw chunks)
// ============================================================================================
const SIL = {
  lump:  [[2, 9], [3, 5.5], [6, 3], [10, 2.6], [13, 4.6], [14.6, 8.6], [13.6, 12], [9.6, 13.8], [4.6, 13.6], [2, 11.6]],
  tall:  [[3, 10.4], [3.6, 5.6], [7, 2.2], [11, 2.8], [13.8, 6.4], [14.2, 11], [11, 14], [5.6, 14], [2.6, 12.6]],
  flat:  [[1.6, 10], [3.4, 6.4], [7.6, 4.2], [12.4, 4.6], [14.6, 8.6], [13.4, 12.6], [7.6, 14], [3, 13.2]],
  block: [[2, 6], [6, 2.6], [13.6, 3.6], [14.4, 10], [11, 14], [3, 13.6], [1.8, 10]],
  round: [[2.2, 8], [3.6, 4.6], [7, 2.6], [10.6, 2.8], [13.6, 5.4], [14.4, 9.4], [12.4, 13], [8.4, 14.2], [4.4, 13.4], [2.2, 11]],
};
const dot = (p, x, y, c) => p.set(x, y, c);
// recolour pixels of a chunk using another ramp, following the chunk's lighting (idx)
function tint(p, info, pts, rampT, off = 0) {
  for (const [x, y] of pts) { const i = y * p.w + x; if (info.idx[i] < 0) continue; p.set(x, y, rampT[clamp(info.idx[i] + off, 0, rampT.length - 1)]); }
}
function oreStone() {
  const p = PC(); const r = R.rock, info = chunk(p, SIL.lump, r, { seed: 4, facets: 7, lo: 1, hi: 6, mid: 3.6 });
  for (const [x, y] of [[6, 9], [10, 6], [9, 11], [4, 7]]) { if (info.idx[y * 16 + x] >= 0) { p.set(x, y, r[Math.max(1, info.idx[y * 16 + x] - 2)]); p.set(x + 1, y + 1, r[Math.min(6, info.idx[(y + 1) * 16 + x + 1] + 1)]); } }
  return fin(p);
}
function oreCoal() {
  const p = PC(); const r = R.coal, info = chunk(p, SIL.block, r, { seed: 9, facets: 6, lo: 1, hi: 5, mid: 2.6, k: 4.2, tilt: 0.9 });
  // glossy specular glints on lit facets
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) { const i = y * 16 + x; if (info.idx[i] === 5 && hash2(x, y, 3) < 0.35) p.set(x, y, r[6]); }
  sparkle(p, 5, 5, r[6], 0, '#e8e6ff');
  return fin(p, { color: P.ink });
}
function oreCopper() {
  const p = PC(); const r = ORE_R.copper_ore, info = chunk(p, SIL.lump, r, { seed: 11, facets: 7, mid: 3.2 });
  tint(p, info, [[9, 8], [10, 8], [9, 9], [5, 11], [6, 11], [12, 6]], R.patina, -1);
  for (const [x, y] of [[5, 5], [6, 5], [5, 6], [10, 4], [8, 10], [11, 10]]) if (info.idx[y * 16 + x] >= 0) p.set(x, y, P.copper[5]);
  p.set(5, 4, '#ffe0c0');
  return fin(p);
}
function oreTin() {
  const p = PC(); const r = ORE_R.tin_ore, info = chunk(p, SIL.flat, R.rock, { seed: 5, facets: 6, mid: 3.4 });
  // blocky cubic crystals poking out
  art([
    '......12....',
    '.....1554...',
    '.....5442...',
    '..12.4432.',
    '.1554.32..',
    '.5442.....',
    '.4432.....',
    '..32......',
  ], {}, { into: p, ramp: r, x: 3, y: 1 });
  tint(p, info, [[9, 11], [10, 11], [11, 9]], r, 0);
  return fin(p);
}
function oreZinc() {
  const p = PC(); const r = ORE_R.zinc_ore, info = chunk(p, SIL.tall, r, { seed: 21, facets: 7, mid: 3.3 });
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) { const i = y * 16 + x; if (info.idx[i] < 0) continue; if ((x + y * 2) % 7 === 0) p.set(x, y, r[clamp(info.idx[i] - 1, 1, 5)]); else if ((x + y * 2) % 7 === 1 && info.idx[i] >= 3) p.set(x, y, r[clamp(info.idx[i] + 1, 1, 5)]); }
  return fin(p);
}
function oreSulfur() {
  const p = PC(); const base = R.rock; chunk(p, [[2, 13], [4, 10.6], [9, 10], [13.6, 11], [14.4, 14], [2, 14.2]], base, { seed: 2, facets: 4, mid: 3 });
  const y = ORE_R.sulfur;
  art([
    '.....5........',
    '....543...5...',
    '....543..543..',
    '.5..432..432..',
    '543.432.4432..',
    '4432432.4322..',
    '4322432443221.',
    '.322.32432221.',
    '..2..2.4321...',
  ], {}, { into: p, ramp: y, x: 1, y: 2 });
  return fin(p);
}
function oreIron() {
  const p = PC(); const r = R.rust, info = chunk(p, SIL.round, r, { seed: 13, facets: 7, mid: 3.1 });
  // dark metallic hematite blobs
  const blob = [[6, 6], [7, 6], [6, 7], [7, 7], [8, 7], [10, 10], [11, 10], [10, 11], [4, 10], [11, 5]];
  tint(p, info, blob, R.hema, 0);
  p.set(6, 6, R.hema[4]); p.set(10, 10, R.hema[4]);
  return fin(p);
}
function oreSilver() {
  const p = PC(); const r = R.rock, info = chunk(p, SIL.lump, r, { seed: 7, facets: 7, mid: 3.0, hi: 5 });
  const s = ORE_R.silver_ore;
  const vein = [[4, 6], [5, 7], [6, 7], [7, 8], [8, 8], [9, 7], [10, 6], [11, 6], [8, 9], [8, 10], [9, 11], [6, 9], [5, 10], [11, 9], [12, 10]];
  for (const [x, y] of vein) { const i = y * 16 + x; if (info.idx[i] >= 0) p.set(x, y, s[clamp(info.idx[i] + 1, 3, 5)]); }
  for (const [x, y] of [[7, 5], [8, 5], [7, 4]]) p.set(x, y, s[4]); p.set(7, 4, s[5]);
  sparkle(p, 9, 7, s[5], 0, '#ffffff');
  return fin(p);
}
function oreGold() {
  const p = PC();
  chunk(p, [[3, 12], [5, 9], [9, 8.6], [13, 10], [13.4, 13.6], [3.4, 14]], R.quartz, { seed: 3, facets: 4, lo: 0, hi: 4, mid: 2.4 });
  paintMap([
    '................',
    '................',
    '.......gggg.....',
    '.....ggggggg....',
    '....gggggggggg..',
    '...ggggggggggg..',
    '...gggggggggggg.',
    '..gggggggggggg..',
    '..ggggggggggg...',
    '...gggg..ggg....',
    '....gg..........',
  ], { g: { r: ORE_R.gold_ore, b: 3, k: 3.6, lo: 1, hi: 5, spec: '#fffbe0' } }, { into: p });
  // lumps: a few crevices
  for (const [x, y] of [[7, 5], [8, 6], [11, 7], [5, 8]]) p.set(x, y, ORE_R.gold_ore[2]);
  p.set(6, 3, '#fffbe0');
  return fin(p);
}
function oreMythril() {
  const p = PC(); const r = ORE_R.mythril_ore;
  chunk(p, SIL.flat, R.slate, { seed: 17, facets: 5, mid: 3 });
  art([
    '......5.......',
    '.....454......',
    '..5..443..5...',
    '.454.4432454..',
    '.443.443.4432.',
    '.4432443.443..',
    '..443243.432..',
    '..43232432....',
  ], {}, { into: p, ramp: r, x: 1, y: 1 });
  const q = fin(p); halo(q, ORES.mythril_ore.glow, 0.3); sparkle(q, 13, 2, '#d8fff8', 1, '#ffffff');
  return q;
}
function oreMeteorite() {
  const p = PC(); const r = ['#0e0a10', '#1a1218', '#2a1e24', '#3a2a2e', '#4e3a3a', '#6a5048'];
  const info = chunk(p, SIL.round, r, { seed: 31, facets: 8, lo: 1, hi: 5, mid: 2.8 });
  // regmaglypt dimples
  for (const [x, y] of [[5, 6], [9, 5], [11, 9], [6, 10]]) { p.set(x, y, r[1]); p.set(x + 1, y, r[1]); p.set(x, y + 1, r[2]); }
  // glowing cracks
  const glow = ['#7a2a10', '#c8501a', '#ff8a3a', '#ffd0a0'];
  const cr = [[3, 9], [4, 9], [5, 8], [6, 8], [7, 9], [8, 9], [9, 10], [10, 11], [8, 8], [9, 7], [10, 7], [11, 6], [12, 6], [7, 12], [8, 11]];
  cr.forEach(([x, y], i) => { if (info.idx[y * 16 + x] >= 0) p.set(x, y, glow[i % 3 === 0 ? 3 : 2]); });
  const q = fin(p); halo(q, ORES.meteorite.glow, 0.22);
  return q;
}

// ============================================================================================
// Gems (cut & faceted)
// ============================================================================================
function gem(rows, tones, rampG, extra) {
  const p = art(rows, tones, { ramp: rampG });
  extra && extra(p);
  return fin(p);
}
const DIAMOND_R = ['#2a4a6a', '#3a6a8a', '#6aa8cc', '#8ad0f0', '#bfe8fa', '#e6faff', '#ffffff'];
function gemDiamond() {
  return gem([
    '................',
    '................',
    '................',
    '....56666554....',
    '...5665665543...',
    '..556555544433..',
    '.44444443333332.',
    '..444433333222..',
    '...4443332222...',
    '....44332222....',
    '.....433222.....',
    '......4322......',
    '.......32.......',
    '................',
  ], {}, DIAMOND_R, p => { sparkle(p, 4, 4, '#ffffff', 1); p.set(6, 7, '#ffffff'); });
}
function gemRuby() {   // cushion cut, top view
  const r = ORE_R.ruby;
  return gem([
    '................',
    '................',
    '.....4444443....',
    '....455555443...',
    '...45544444433..',
    '..4554555534322.',
    '..4545555534322.',
    '..4545555533322.',
    '..4544444433322.',
    '..4443333333222.',
    '...44322223322..',
    '....4322222322..',
    '.....3222222....',
    '................',
  ], {}, r, p => { p.set(5, 5, '#ffe8ea'); p.set(6, 4, '#ffffff'); });
}
function gemSapphire() {  // oval cut, top view, tilted
  const r = ORE_R.sapphire;
  return gem([
    '................',
    '................',
    '.......4444.....',
    '.....44555543...',
    '....4555445533..',
    '...455544445432.',
    '...45545555443..',
    '..455455555432..',
    '..45445555432...',
    '..4454444332....',
    '...44333332.....',
    '....43332.......',
    '................',
  ], {}, r, p => { p.set(6, 4, '#ffffff'); p.set(5, 5, '#e8f0ff'); });
}
function gemEmerald() {  // step-cut octagon
  const r = ORE_R.emerald;
  return gem([
    '................',
    '................',
    '....44444443....',
    '...4555555543...',
    '...4544444433...',
    '...4545555433...',
    '...4545555433...',
    '...4545555433...',
    '...4545555433...',
    '...4543333433...',
    '...4433333333...',
    '...4333333322...',
    '....33222222....',
    '................',
  ], {}, r, p => { p.set(4, 3, '#f0fff4'); p.set(5, 3, '#ffffff'); });
}
function gemGarnet() {  // rhombic dodecahedron crystal
  const r = ORE_R.garnet;
  return gem([
    '................',
    '................',
    '.......44.......',
    '.....445543.....',
    '...4455554433...',
    '..455555544433..',
    '..444445433333..',
    '..444444333332..',
    '..444443333322..',
    '..444443333222..',
    '...44443332222..',
    '.....4433222....',
    '.......32.......',
    '................',
  ], {}, r, p => { p.set(6, 4, '#fff0f4'); });
}
function gemCitrine() {  // hexagonal crystal point, leaning
  const r = ORE_R.citrine;
  return gem([
    '................',
    '.........45.....',
    '........4553....',
    '.......45543....',
    '......455433....',
    '.....4554332....',
    '....45543322....',
    '...455433222....',
    '...45543322.....',
    '..4554332.......',
    '..455332........',
    '..45532.........',
    '...432..........',
    '................',
  ], {}, r, p => { p.set(9, 2, '#fffbe0'); p.set(6, 6, '#ffffff'); });
}
function gemJade() {  // carved disc with a hole
  const r = ORE_R.jade;
  const p = PC();
  p.circle(7.5, 7.5, 5.6, r[3]);
  const q = PC(); q.circle(7.5, 7.5, 1.7, '#000');
  for (let i = 0; i < 256; i++) if (q.data[i]) p.data[i] = 0;
  paintMap((() => { const rows = []; for (let y = 0; y < 16; y++) { let s = ''; for (let x = 0; x < 16; x++) s += p.opaque(x, y) ? 'j' : '.'; rows.push(s); } return rows; })(),
    { j: { r, b: 4, k: 3.2, lo: 1, hi: 5, g: 0.5 } }, { into: p });
  // milky veins + carved ring line
  for (const [x, y] of [[4, 5], [5, 4], [10, 10], [11, 9], [9, 11]]) p.set(x, y, r[5]);
  p.ring(7.5, 7.5, 4, null);
  return fin(p);
}
function gemOpal() {  // cabochon with play of colour
  const r = ORE_R.opal;
  const p = PC();
  p.ellipse(7.5, 8, 5.6, 4.6, r[3]);
  const rows = []; for (let y = 0; y < 16; y++) { let s = ''; for (let x = 0; x < 16; x++) s += p.opaque(x, y) ? 'o' : '.'; rows.push(s); }
  paintMap(rows, { o: { r, b: 4, k: 3, lo: 1, hi: 5 } }, { into: p });
  const fl = [['#7ae0c8', 5, 8], ['#f0a0d0', 8, 6], ['#ffd27a', 10, 9], ['#8ab0ff', 7, 10], ['#a0f0a0', 11, 7], ['#f0a0d0', 6, 11], ['#7ae0c8', 9, 11]];
  for (const [c, x, y] of fl) { p.set(x, y, c); }
  p.set(5, 5, '#ffffff'); p.set(4, 6, '#ffffff');
  return fin(p);
}
function gemAmber() {  // resin drop with an insect
  const r = ORE_R.amber;
  const p = paintMap([
    '................',
    '................',
    '........aa......',
    '.......aaaa.....',
    '......aaaaaa....',
    '.....aaaaaaaa...',
    '....aaaaaaaaaa..',
    '....aaaaaaaaaa..',
    '...aaaaaaaaaaa..',
    '...aaaaaaaaaaa..',
    '...aaaaaaaaaa...',
    '....aaaaaaaa....',
    '.....aaaaaa.....',
    '................',
  ], { a: { r, b: 5, k: 2.6, lo: 1, hi: 5, g: 0.6 } });
  // tiny insect silhouette
  for (const [x, y] of [[8, 8], [8, 9], [9, 9], [7, 9], [9, 8], [7, 10], [10, 10]]) p.set(x, y, r[1]);
  p.set(6, 4, '#fff6dc'); p.set(5, 6, r[5]);
  return fin(p);
}

// ============================================================================================
// Legendary / mythic
// ============================================================================================
function oreStarstone() {
  const r = ORE_R.starstone;
  const p = art([
    '................',
    '................',
    '.......4........',
    '.......54.......',
    '......4553......',
    '......5543......',
    '.4555555433332..',
    '..45555543332...',
    '....4554332.....',
    '.....45432......',
    '....4543.32.....',
    '....453..32.....',
    '...443....22....',
    '...43......2....',
    '................',
  ], {}, { ramp: r });
  sparkle(p, 7, 7, '#ffffff', 0); p.set(6, 7, '#fff4ff');
  const q = fin(p); halo(q, ORES.starstone.glow, 0.32);
  sparkle(q, 12, 3, '#fff4ff', 1, '#ffffff');
  return q;
}
function oreEclipse() {
  const g = ['#5a1030', '#a8205a', '#ea3f7e', '#ff8ac0', '#ffd0f0'];
  const p = PC();
  p.circle(7.5, 7.5, 6.2, g[1]); p.circle(7.5, 7.5, 5.4, g[2]);
  for (const [x, y] of [[2, 6], [3, 4], [4, 3], [6, 2], [2, 8]]) p.set(x, y, g[3]);
  p.set(3, 5, g[4]); p.set(5, 2, g[4]);
  const core = paintMap((() => { const t = PC(); t.circle(8.2, 8.2, 4.6, '#000'); const rows = []; for (let y = 0; y < 16; y++) { let s = ''; for (let x = 0; x < 16; x++) s += t.opaque(x, y) ? 'e' : '.'; rows.push(s); } return rows; })(),
    { e: { r: ['#05030a', '#0a0614', '#140c24', '#221438', '#2a1048'], b: 5, k: 2.6, lo: 0, hi: 4 } });
  p.draw(core);
  p.set(6, 6, '#3a1a5a'); p.set(7, 5, '#3a1a5a');
  const q = fin(p, { color: '#1a0614' }); halo(q, ORES.eclipse_ore.glow, 0.35);
  return q;
}
function oreCelestial() {
  const r = ['#1c2a6a', '#3a5ac8', '#5a8ae8', '#a0f0ff', '#d8fbff', '#ffffff'];
  const p = PC();
  // orbit band behind
  p.ellipse(7.5, 8.5, 7, 2, '#5a8ae8');
  const orb = PC(); orb.circle(7.5, 7.5, 4.8, '#000');
  const rows = []; for (let y = 0; y < 16; y++) { let s = ''; for (let x = 0; x < 16; x++) s += orb.opaque(x, y) ? 'o' : '.'; rows.push(s); }
  paintMap(rows, { o: { r, b: 5, k: 2.6, lo: 1, hi: 5, g: 0.7 } }, { into: p });
  // front half of the band
  for (let x = 1; x < 15; x++) { const y = 9 + (x > 4 && x < 11 ? 1 : 0); if (x > 2 && x < 13) p.set(x, y, x < 7 ? '#a0c8ff' : '#6a9af0'); }
  sparkle(p, 6, 6, '#ffffff', 1);
  const q = fin(p, { color: '#101848' }); halo(q, ORES.celestial_core.glow, 0.35);
  sparkle(q, 13, 3, '#d8fbff', 1, '#ffffff');
  return q;
}
function oreHeartstone() {
  const r = ORE_R.heartstone;
  const p = art([
    '................',
    '................',
    '..4455...4444...',
    '.455554.454433..',
    '.4555554544333..',
    '.45555554433322.',
    '.45555543333322.',
    '..455544333222..',
    '...4554333322...',
    '....45433322....',
    '.....443322.....',
    '......4322......',
    '.......32.......',
    '................',
  ], {}, { ramp: r });
  p.set(3, 4, '#ffffff'); p.set(4, 3, '#fff0d0'); p.line(7, 4, 7, 8, r[3]);
  const q = fin(p); halo(q, ORES.heartstone.glow, 0.32);
  return q;
}

// ============================================================================================
// Bars (ingots)
// ============================================================================================
const BAR_R = {
  copper_bar: P.copper, tin_bar: ['#2a2e34', '#454a52', '#666c72', '#8a8f92', '#adb0ae', '#cfd0c8'],
  iron_bar: ['#1e2028', '#33363f', '#4e535e', '#6e7480', '#949aa4', '#c2c6cc'],
  silver_bar: ['#3c4250', '#6a7486', '#9aa6b8', '#c8d2dc', '#e8eef4', '#ffffff'],
  gold_bar: P.gold, mythril_bar: ORE_R.mythril_ore, eclipse_bar: ['#0a0614', '#1c0e30', '#2e1848', '#44245e', '#5e3a7a', '#8a5aa8'],
};
function bar(id) {
  const r = BAR_R[id];
  const p = art([
    '................',
    '................',
    '................',
    '................',
    '.....55555554...',
    '....5444444443..',
    '...54444444443..',
    '..544444444432..',
    '.3333333333332..',
    '.33333333333322.',
    '.22222222222221.',
    '.2222222222221..',
    '..111111111111..',
    '................',
  ], {}, { ramp: r });
  // stamp on the top face
  if (id === 'mythril_bar') { p.set(7, 6, r[5]); p.set(8, 5, r[5]); p.set(9, 6, r[5]); }
  else if (id === 'eclipse_bar') { p.line(2, 10, 13, 10, '#ea3f7e'); p.set(5, 10, '#ff8ac0'); p.set(9, 10, '#ffd0f0'); p.set(7, 6, '#ea3f7e'); p.set(8, 6, '#ff8ac0'); }
  else { p.set(7, 6, r[3]); p.set(8, 6, r[3]); p.set(8, 7, r[5]); }
  p.set(5, 4, r[5] === '#ffffff' ? '#ffffff' : mix(r[5], '#ffffff', .5));
  const q = fin(p);
  if (id === 'mythril_bar') { halo(q, ORES.mythril_ore.glow, 0.25); sparkle(q, 13, 3, '#d8fff8', 1, '#ffffff'); }
  if (id === 'eclipse_bar') { halo(q, ORES.eclipse_ore.glow, 0.3); }
  if (id === 'silver_bar') sparkle(q, 13, 4, '#ffffff', 1, '#ffffff');
  if (id === 'gold_bar') sparkle(q, 13, 4, '#fff8c0', 1, '#ffffff');
  return q;
}

// ============================================================================================
// Shape helpers for the remaining icons
// ============================================================================================
export function rowsOf(w, h, f) { const r = []; for (let y = 0; y < h; y++) { let s = ''; for (let x = 0; x < w; x++) s += f(x, y) || '.'; r.push(s); } return r; }
export const inEll = (x, y, cx, cy, rx, ry) => ((x + .5 - cx) / rx) ** 2 + ((y + .5 - cy) / ry) ** 2 <= 1;
export function dseg(px, py, ax, ay, bx, by) {
  const dx = bx - ax, dy = by - ay, t = clamp(((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy || 1), 0, 1);
  return Math.hypot(px - ax - dx * t, py - ay - dy * t);
}
// shaded layer from rows (paintMap into p)
export function lay(p, rows, legend, x = 0, y = 0) { return paintMap(rows, legend, { into: p, x, y, w: p.w, h: p.h }); }
// shaded layer from a pixel predicate (pixel centres)
export function mask(p, f, L) { return lay(p, rowsOf(p.w, p.h, (x, y) => f(x + .5, y + .5) ? 'm' : null), { m: L }); }
export function ell(p, cx, cy, rx, ry, L) { return mask(p, (x, y) => ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1, L); }
const polyL = (p, pts, L) => mask(p, (x, y) => inPoly(x, y, pts), L);
const S = (r, o = {}) => ({ r, lo: 1, hi: r.length - 1, ...o });
// soft translucent wisp pixels (steam, glow motes)
function wisp(p, pts, c, a = 0.55) { for (const [x, y, k] of pts) p.blend(x, y, c, k ?? a); }

const RR = {
  leaf: P.leaf, red: P.red,
  tomato: ['#3a0c12', '#6e1518', '#a8241e', '#d8402a', '#f26a3e', '#ffb08a'],
  straw: ['#3a2410', '#6a4a1c', '#a07a30', '#cfa84a', '#ecd27a', '#fff0b0'],
  turnip: ['#3a2a4a', '#6a5a84', '#a89cbc', '#d8d0e0', '#f2eef2', '#ffffff'],
  tuber: ['#2e1a12', '#5a3420', '#8a5a34', '#b4804c', '#d6a86c', '#eed09a'],
  sweet: ['#2e0e1e', '#5a1c34', '#8a3048', '#b44a5a', '#d6767a', '#f0a8a0'],
  aub: ['#140a24', '#2a1440', '#44206a', '#643496', '#8a54c0', '#b88ce0'],
  orange: ['#3a1a10', '#6a2c14', '#a84a1c', '#e0742a', '#f8a040', '#ffd07a'],
  corn: ['#3a2a08', '#7a5810', '#b8901c', '#e8c030', '#f8e060', '#fff8b0'],
  cabbage: ['#14304a', '#22506a', '#3a7a8a', '#62a8a8', '#98d0c4', '#d4f2ea'],
  moon: ['#2a2450', '#4a4a8a', '#7a84c4', '#aec0ea', '#dce8fa', '#ffffff'],
  cream: ['#4a3a30', '#8a7460', '#c4ae94', '#e4d4bc', '#f6ecdc', '#fffaf0'],
  rice: ['#5a4e50', '#8a8088', '#bcb4b8', '#e2dcd8', '#f6f2ec', '#ffffff'],
  ceramic: ['#1c2440', '#2e4064', '#4a6a94', '#7ca0c4', '#b8d4e8', '#eef6fa'],
  bowl: ['#24140f', '#4a2a1a', '#6e4228', '#94603a', '#b8844e', '#d8aa70'],
  iron: ['#1a1c24', '#2e323c', '#474c58', '#666c78', '#8a909c', '#b4bac2'],
  brass: ['#2e1c08', '#5a3c10', '#8a6420', '#b88c34', '#dcb454', '#f6dc8a'],
  slime: ['#0e2a1a', '#1a5a30', '#2e8a40', '#58b850', '#96e070', '#d8ffb0'],
  bat: ['#1a1224', '#2e2040', '#4a3460', '#6a4c80', '#8e70a4', '#b8a0c8'],
  glass: ['#1a3040', '#2c5468', '#4a8098', '#7ab4c4', '#b4e0e4', '#eefcfc'],
  burlap: ['#3a2814', '#5e4224', '#86623a', '#ac8650', '#ccaa6e', '#e6cc96'],
  berry: ['#140c30', '#22184e', '#36287a', '#4c40a6', '#7470cc', '#aeb0ec'],
  cap: P.biolum, leather: ['#1e0e0a', '#3a1c12', '#5c2e1c', '#82442a', '#a8643c', '#cc8a58'],
  coat: ['#101c3a', '#1c2e5e', '#2c488a', '#4268b4', '#6c92d4', '#a4c4ee'],
  fur: ['#4a4450', '#7e7682', '#b0a8b0', '#d8d2d4', '#f2eeec', '#ffffff'],
  parch: P.parchment, night: ['#080c24', '#101a40', '#1a2a5e', '#283e7e', '#3a56a0', '#5a78c0'],
  jam: ['#2a0810', '#5a1020', '#901c30', '#c02c3c', '#e8505a', '#ff9aa0'],
  egg: ['#4a3a2c', '#8a7058', '#c4a888', '#e6d4bc', '#f8eedc', '#fffaf2'],
  bone: R.bone, rock: R.rock, slate: R.slate, ember: P.ember, ice: P.ice, cosmic: P.cosmic, purple: P.purple,
  amethyst: ['#1e1030', '#3a1c5a', '#5e3090', '#8a50c0', '#b884e4', '#e8c8ff'],
  wood: P.wood, gold: P.gold, copper: P.copper, metal: P.metal, stone: P.stone,
};

// ============================================================================================
// Finds: geodes, fossils, relics
// ============================================================================================
function geodeIcon(outer, inner, star) {
  const p = PC();
  ell(p, 8, 8.6, 6.6, 6.1, S(outer, { b: 3, k: 3.2 }));
  // rough rock rind
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) if (p.idx[y * 16 + x] >= 0 && hash2(x, y, 41) < 0.12) p.set(x, y, outer[clamp(p.idx[y * 16 + x] - 1, 1, 5)]);
  // cut face: agate band + concave crystal cavity (lit on the lower-right inner wall)
  const cx = 8.2, cy = 8.2;
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) {
    const dx = (x + .5 - cx) / 4.7, dy = (y + .5 - cy) / 4.3, d = dx * dx + dy * dy; if (d > 1) continue;
    if (d > 0.62) { p.set(x, y, d > 0.85 ? inner[1] : (dx + dy < 0 ? '#e8e2f2' : '#bcb2d0')); continue; }
    const lit = (dx * 0.6 + dy * 0.8) * 1.6 + (hash2(x, y, star ? 13 : 7) - .5) * 1.8;
    p.set(x, y, inner[clamp(Math.round(2.6 + lit), 1, inner.length - 1)]);
  }
  p.set(6, 9, inner[inner.length - 1]); p.set(10, 10, inner[inner.length - 1]);
  sparkle(p, 9, 7, P.white, star ? 1 : 0, '#ffffff');
  const q = fin(p);
  if (star) { halo(q, '#9a86ff', 0.28); sparkle(q, 13, 2, '#e8dcff', 1, '#ffffff'); }
  return q;
}
function fossilLeaf() {
  const p = PC(), r = ['#3a2c22', '#6a5442', '#9a826a', '#bca688', '#d8c6a6', '#efe2c6'];
  polyL(p, [[1.5, 7], [4, 3], [10, 2.2], [14.6, 5], [14.6, 11], [11, 14], [4, 13.6], [1.5, 11]], S(r, { b: 2.4, k: 2.6 }));
  // pressed leaf: darker imprint, lighter rim on the lower-right edge of the hollow
  const leaf = (x, y) => { const d = dseg(x, y, 4.2, 11.2, 12, 4.4); const t = clamp(((x - 4.2) * 7.8 + (y - 11.2) * -6.8) / 107, 0, 1); return d < 2.6 * Math.sin(Math.PI * Math.min(1, t * 1.08 + 0.04)); };
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) if (leaf(x + .5, y + .5)) { p.set(x, y, r[2]); if (!leaf(x + 1.5, y + 1.5)) p.set(x + 1, y + 1, r[4]); }
  p.line(4, 11, 11, 5, r[1]); for (const [x, y, ex, ey] of [[6, 9, 5, 7], [8, 8, 7, 6], [9, 6, 11, 7], [7, 9, 9, 10], [10, 6, 9, 4]]) p.line(x, y, ex, ey, r[1]);
  p.line(3, 12, 2, 13, r[1]);
  return fin(p);
}
function fossilShell() {
  const p = PC(), r = ['#3a2a22', '#66503e', '#957a60', '#c0a482', '#dcc4a0', '#f4e6c8'];
  ell(p, 8, 8.4, 6.4, 6.0, S(r, { b: 4, k: 2.6 }));
  const cx = 8.4, cy = 8.6;
  // spiral suture (groove + lit lip) from the centre outward
  let prev = null;
  for (let th = 0; th < Math.PI * 4.4; th += 0.05) {
    const rr = 0.5 + th * 0.4, x = Math.round(cx + Math.cos(th) * rr - .5), y = Math.round(cy + Math.sin(th) * rr * 0.95 - .5);
    if (rr > 5.9) break; const k = x + ',' + y; if (k === prev) continue; prev = k;
    if (p.opaque(x, y)) p.set(x, y, r[1]);
    const ix = Math.round(cx + Math.cos(th) * (rr - 0.9) - .5), iy = Math.round(cy + Math.sin(th) * (rr - 0.9) * 0.95 - .5);
    if (p.opaque(ix, iy) && rr > 2) p.set(ix, iy, r[5]);
  }
  // ribs on the outer whorl
  for (let th = 0; th < Math.PI * 2; th += 0.55) for (const rr of [4.4, 5.2]) { const x = Math.round(cx + Math.cos(th) * rr - .5), y = Math.round(cy + Math.sin(th) * rr * 0.95 - .5); if (p.opaque(x, y)) p.set(x, y, r[2]); }
  p.set(Math.round(cx) - 1, Math.round(cy) - 1, r[1]);
  p.set(4, 4, r[5]); p.set(5, 3, r[5]);
  return fin(p);
}
function fossilBone() {
  const p = PC(), r = RR.bone;
  mask(p, (x, y) => dseg(x, y, 4.6, 11.4, 11.4, 4.6) < 1.7 || Math.hypot(x - 2.9, y - 10.9) < 2 || Math.hypot(x - 5.1, y - 13.1) < 2 || Math.hypot(x - 10.9, y - 2.9) < 2 || Math.hypot(x - 13.1, y - 5.1) < 2, S(r, { b: 2.2, k: 3.4 }));
  // weathered cracks and soil stain
  p.set(8, 8, r[2]); p.set(9, 7, r[2]); p.set(7, 10, r[3]); p.set(4, 13, r[2]); p.set(12, 4, r[5]); p.set(10, 2, r[5]);
  return fin(p);
}
function relicShard() {
  const p = PC(), r = ['#14202a', '#22323e', '#344a56', '#4a6470', '#66848c', '#90aeb0'];
  polyL(p, [[2.4, 4.4], [8, 1.8], [12.4, 3], [11.6, 6.4], [14.4, 9.6], [12.6, 14.2], [5, 14.4], [3.4, 11], [1.6, 8.6]], S(r, { b: 2.6, k: 3 }));
  const glow = ['#1a6a64', '#3cc0a0', '#8cf0c8', '#e0fff4'];
  // carved glyphs with a faint vein-light inlay
  const g = [[5, 5], [6, 5], [7, 5], [7, 6], [7, 7], [5, 8], [6, 8], [7, 8], [9, 9], [10, 9], [10, 10], [10, 11], [9, 11], [5, 11], [6, 11], [6, 12]];
  for (const [x, y] of g) { p.set(x, y, glow[1]); p.set(x + 1, y + 1, r[1]); }
  for (const [x, y] of g) p.set(x, y, glow[1]);
  p.set(6, 5, glow[2]); p.set(10, 9, glow[2]); p.set(5, 8, glow[2]); p.set(6, 11, glow[3]);
  p.line(9, 3, 11, 6, r[1]);
  const q = fin(p); halo(q, '#3cc0a0', 0.16);
  return q;
}
function ancientCoin() {
  const p = PC(), r = ['#3a2208', '#6a4210', '#9a6c1e', '#c89632', '#e8c058', '#fff0a8'];
  ell(p, 8, 8, 6.3, 6.3, S(r, { b: 2, k: 3.2 }));
  // raised rim + inner field
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) {
    const d = Math.hypot(x + .5 - 8, y + .5 - 8); if (d > 6.3) continue;
    if (d > 4.3 && d < 5.1) p.set(x, y, (x + y < 16 ? r[2] : r[4]));
  }
  // square stamp hole and four-ray vein mark (original design)
  p.rect(7, 7, 2, 2, r[0]); p.set(7, 7, '#1a1006');
  for (const [x, y] of [[7, 4], [8, 4], [7, 11], [8, 11], [4, 7], [4, 8], [11, 7], [11, 8]]) p.set(x, y, r[5]);
  for (const [x, y] of [[8, 5], [8, 10], [5, 8], [10, 8]]) p.set(x, y, r[2]);
  // verdigris patina
  for (const [x, y] of [[11, 11], [12, 10], [10, 12], [3, 10], [12, 6]]) p.set(x, y, '#4a9a7c');
  p.set(4, 4, '#fff8d0');
  return fin(p);
}

// ============================================================================================
// Monster drops
// ============================================================================================
function slimeGel() {
  const p = PC(), r = RR.slime;
  mask(p, (x, y) => ((x - 8) / 6.6) ** 2 + ((y - 10.6) / 3.8) ** 2 <= 1 || ((x - 7.6) / 4.6) ** 2 + ((y - 7.6) / 4.2) ** 2 <= 1 || dseg(x, y, 12.6, 12, 13.2, 14.2) < 0.9, S(r, { b: 4, k: 2.8, g: 0.5 }));
  // inner bubbles + glossy specular
  for (const [x, y] of [[9, 9], [6, 11], [11, 11]]) { p.set(x, y, r[4]); p.set(x + 1, y + 1, r[2]); }
  p.set(5, 5, '#ffffff'); p.set(6, 5, r[5]); p.set(5, 6, r[5]); p.set(4, 8, r[5]);
  return fin(p);
}
function batWing() {
  const p = PC(), r = ['#140c1e', '#261836', '#3c2852', '#56406e', '#74608a', '#9a88aa'];
  polyL(p, [[1.4, 6.4], [8, 1.6], [14.6, 2.4], [14.6, 4.6], [12.8, 10.2], [10.6, 8.2], [8.2, 12.8], [6.6, 9.4], [3.4, 13.6], [2.4, 10]], S(r, { b: 2.6, k: 2.4, g: 0.5 }));
  const b = ['#4a3a56', '#c0aecc', '#ece2f0'];
  // arm + finger bones radiating from the wrist
  p.line(2, 6, 8, 2, b[1]); p.line(8, 2, 14, 3, b[1]); p.line(8, 2, 12, 9, b[1]); p.line(8, 2, 8, 11, b[1]); p.line(8, 2, 4, 12, b[1]);
  p.set(8, 2, b[2]); p.set(7, 1, '#f4ecf8'); p.set(9, 3, r[1]);
  return fin(p);
}
function emberCore() {
  const p = PC(), e = P.ember;
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) {
    const d = Math.hypot(x + .5 - 8, y + .5 - 8); if (d > 5.6) continue;
    p.set(x, y, e[clamp(Math.round(6.4 - d * 0.95 + (hash2(x, y, 5) - .5) * 0.8), 2, 6)]);
  }
  // cooled rock plates
  const rk = ['#1a1014', '#2e1c1e', '#46302c', '#5e4238'];
  for (const pts of [[[2.4, 6], [5.6, 2.4], [8.4, 3.2], [6.4, 6.6], [3, 8.4]], [[9.4, 12.6], [12.8, 8.6], [13.4, 11.4], [11, 13.8]], [[3, 10], [5.6, 10.6], [6.2, 13.6], [3.8, 12.6]]]) {
    const q = PC(); polyL(q, pts, S(rk, { lo: 0, hi: 3, b: 2, k: 2 })); p.draw(q);
  }
  p.set(7, 7, '#fffbe0'); p.set(8, 7, '#fff4b0');
  const q = fin(p, { color: '#2a0c0c' }); halo(q, '#ff7a2a', 0.3);
  return q;
}
function frostShard() {
  const p = PC(), r = ['#14284a', '#1f4a7a', '#3577a8', '#5aa6cf', '#93d2e8', '#d4f2fa', '#ffffff'];
  chunk(p, [[9.4, 14.6], [11.6, 7.6], [14.6, 5.6], [14.4, 12], [12.6, 14.6]], r, { seed: 4, facets: 3, lo: 1, hi: 5, mid: 2.8 });
  chunk(p, [[3.6, 14.6], [3.4, 9], [8.4, 0.8], [10.6, 7.4], [9.6, 14.6]], r, { seed: 9, facets: 4, lo: 1, hi: 6, mid: 3.4 });
  chunk(p, [[1.4, 14.6], [1.6, 11], [4.2, 8.6], [5, 14.6]], r, { seed: 2, facets: 2, lo: 1, hi: 5, mid: 3 });
  p.line(8, 2, 7, 8, r[6]); p.set(6, 9, r[5]);
  const q = fin(p); halo(q, '#a8e0ff', 0.2); sparkle(q, 12, 3, '#e8f8ff', 1, '#ffffff');
  return q;
}
function voidEssence() {
  const p = PC(), c = P.cosmic;
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) {
    const dx = x + .5 - 8, dy = y + .5 - 8.4, d = Math.hypot(dx, dy); if (d > 5.4) continue;
    const a = Math.atan2(dy, dx), sw = Math.sin(a * 2 + d * 1.25);
    p.set(x, y, c[clamp(Math.round(d * 0.55 + sw * 0.9 + (dx < 0 && dy < 0 ? 0.6 : 0)), 0, 4)]);
  }
  // wisps escaping upward
  for (const [x, y, i] of [[11, 3, 4], [12, 2, 3], [10, 2, 5], [4, 3, 3], [5, 2, 4], [13, 5, 3]]) p.set(x, y, c[i]);
  p.set(6, 6, c[5]); p.set(7, 5, '#f0e0ff');
  const q = fin(p, { color: '#0a0618' }); halo(q, '#9a5aff', 0.32);
  return q;
}

// ============================================================================================
// Crops (ripe harvest, readable silhouettes)
// ============================================================================================
const LEAF = S(P.leaf, { b: 2, k: 2.6 });
function cropTurnip() {
  const p = PC();
  lay(p, ['.....l...l......', '....ll..lll.....', '....lll.ll..l...', '.....lllll.ll...', '......lllll.....'], { l: LEAF }, 0, 1);
  lay(p, ['....bbbbbb....', '...bbbbbbbb...', '..bbbbbbbbbb..', '..bbbbbbbbbb..', '..bbbbbbbbbb..', '...bbbbbbbb...', '....bbbbbb....', '......bb......'], { b: S(RR.turnip, { b: 3, k: 2.6 }) }, 1, 6);
  // violet shoulder
  for (let y = 6; y <= 9; y++) for (let x = 0; x < 16; x++) if (p.idx[y * 16 + x] >= 0 && y - 6 < 4 - Math.abs(x - 7.5) * 0.25) p.set(x, y, P.purple[clamp(p.idx[y * 16 + x] + (y === 9 ? 1 : 0), 2, 5)]);
  p.set(8, 14, RR.turnip[3]); p.set(5, 10, RR.turnip[5]);
  return fin(p);
}
function cropPotato() {
  const p = PC(), r = RR.tuber;
  lay(p, ['....pppppp......', '..pppppppppp....', '.pppppppppppp...', '.ppppppppppppp..', 'pppppppppppppp..', 'pppppppppppppp..', '.ppppppppppppp..', '..pppppppppppp..', '...pppppppppp...', '.....ppppp......'], { p: S(r, { b: 3.4, k: 3 }) }, 1, 3);
  for (const [x, y] of [[5, 7], [9, 6], [11, 10], [6, 11]]) { p.set(x, y, r[1]); p.set(x + 1, y, r[3]); }
  for (const [x, y] of [[4, 6], [8, 9], [12, 8]]) p.set(x, y, r[5]);
  return fin(p);
}
function cropStrawberry() {
  const p = PC(), r = RR.tomato;
  lay(p, ['....rrrrrr....', '..rrrrrrrrrr..', '.rrrrrrrrrrrr.', '.rrrrrrrrrrrr.', '.rrrrrrrrrrrr.', '..rrrrrrrrrr..', '..rrrrrrrrrr..', '...rrrrrrrr...', '....rrrrrr....', '.....rrrr.....', '......rr......'], { r: S(r, { b: 3, k: 3 }) }, 1, 4);
  for (let y = 5; y < 15; y++) for (let x = 0; x < 16; x++) if (p.idx[y * 16 + x] >= 0 && (x + y * 2) % 4 === 0 && y % 2 === 0) p.set(x, y, p.idx[y * 16 + x] >= 3 ? '#ffe08a' : '#c8902a');
  lay(p, ['.......g........', '...gg.ggg.gg....', '..ggggggggggg...', '....gg.g.gg.....'], { g: S(P.leaf, { b: 1.5, k: 2 }) }, 0, 1);
  p.set(4, 6, '#ffd0c0');
  return fin(p);
}
function cropCorn() {
  const p = PC();
  lay(p, ['........yy..', '.......yyyy.', '......yyyyy.', '.....yyyyyy.', '....yyyyyy..', '...yyyyyy...', '..yyyyyy....', '..yyyyy.....', '..yyyy......', '...yy.......'], { y: S(RR.corn, { b: 3, k: 2.8 }) }, 3, 1);
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) { const i = y * 16 + x; if (p.idx[i] >= 0 && (x + y) % 2 === 0 && (x - y + 32) % 3 === 0) p.set(x, y, RR.corn[clamp(p.idx[i] - 2, 1, 5)]); }
  lay(p, ['.........g..', '.....g..gg..', '.g..gg.gg...', '.gg.gggg....', '.ggggggg....', '..gggggg....', '.ggggg......', 'ggg.........', 'g...........'], { g: S(P.leaf, { b: 2, k: 2.4 }) }, 0, 7);
  p.set(11, 2, '#fff8d0'); p.line(13, 0, 14, 0, '#c86a2a'); p.set(14, 1, '#e8a040');
  return fin(p);
}
function cropTomato() {
  const p = PC();
  ell(p, 8, 9, 6.4, 5.5, S(RR.tomato, { b: 3.6, k: 3 }));
  for (const x of [5, 10]) for (let y = 6; y < 13; y++) if (p.idx[y * 16 + x] >= 0 && y % 3 !== 2) p.set(x, y, RR.tomato[clamp(p.idx[y * 16 + x] - 1, 1, 5)]);
  lay(p, ['......g.......', '......gg......', '..g.gggggg.g..', '...ggggggggg..', '....g.gg.g....'], { g: S(P.leaf, { b: 1.4, k: 2 }) }, 1, 1);
  p.set(4, 6, '#ffe0d0'); p.set(5, 6, RR.tomato[5]);
  return fin(p);
}
function cropChili() {
  const p = PC();
  const pts = []; for (let i = 0; i <= 30; i++) { const t = i / 30; const a = 0.35 + t * 2.1; pts.push([11.2 - Math.sin(a) * 4.6 - t * 3.4, 3.4 + t * 8.6 - (t > 0.8 ? (t - 0.8) * 12 : 0), 2.1 - t * 1.5]); }
  mask(p, (x, y) => pts.some(([px, py, w]) => Math.hypot(x - px, y - py) < w), S(RR.tomato, { b: 1.8, k: 3 }));
  lay(p, ['..gg', '.ggg', 'ggg.'], { g: S(P.leaf, { b: 1.4, k: 2 }) }, 9, 1);
  p.line(12, 1, 14, 0, P.leaf[3]);
  for (let i = 4; i < 18; i += 2) { const [x, y] = pts[i]; p.set(Math.round(x - 1), Math.round(y - 1), RR.tomato[5]); }
  return fin(p);
}
function cropRice() {
  const p = PC(), st = S(RR.straw, { b: 1.2, k: 2.2 });
  // three drooping panicles of grain over bound stalks
  mask(p, (x, y) => (dseg(x, y, 7.5, 8, 7.5, 15) < 0.8) || dseg(x, y, 7, 8.4, 4, 15) < 0.7 || dseg(x, y, 8, 8.4, 11, 15) < 0.7, S(P.grass, { b: 1, k: 2, lo: 2, hi: 6 }));
  const grains = [[3, 4], [4, 3], [5, 2], [6, 3], [2, 6], [4, 6], [3, 8], [7, 1], [8, 2], [9, 1], [10, 2], [11, 3], [12, 5], [13, 7], [11, 6], [12, 9], [7, 4], [9, 4], [10, 5], [6, 6], [8, 6], [5, 5]];
  const q = PC(); for (const [x, y] of grains) { q.set(x, y, '#000'); q.set(x, y + 1, '#000'); }
  lay(p, rowsOf(16, 16, (x, y) => q.opaque(x, y) ? 'k' : null), { k: st });
  p.line(6, 10, 9, 10, '#c8402a'); p.set(6, 10, '#e86a4a');
  return fin(p);
}
function cropPumpkin() {
  const p = PC(), r = RR.orange;
  ell(p, 8, 9.6, 7.2, 5.2, S(r, { b: 3.4, k: 3 }));
  for (const [x0, k] of [[4.6, -1], [11.4, 1]]) for (let y = 5; y < 15; y++) { const x = Math.round(x0 + k * Math.sin((y - 5) / 10 * Math.PI) * 0.8); if (p.idx[y * 16 + x] >= 0) p.set(x, y, r[clamp(p.idx[y * 16 + x] - 1, 1, 5)]); }
  for (let y = 5; y < 15; y++) if (p.idx[y * 16 + 8] >= 0) p.set(8, y, r[clamp(p.idx[y * 16 + 8] - 1, 1, 5)]);
  lay(p, ['..ss.', '..ss.', '.sss.'], { s: S(['#1a1a10', '#2e3a1a', '#46582a', '#62783a', '#88a050'], { b: 1, k: 2 }) }, 6, 2);
  lay(p, ['ll..', 'lll.', '.lll'], { l: LEAF }, 9, 1);
  p.set(4, 7, r[5]); p.set(3, 8, r[4]);
  return fin(p);
}
function cropEggplant() {
  const p = PC();
  mask(p, (x, y) => dseg(x, y, 5.6, 6.6, 10.2, 11.2) < 2.4 + clamp((x + y - 12) / 9, 0, 1) * 1.6 && x + y > 9, S(RR.aub, { b: 3, k: 3 }));
  lay(p, ['..g.', '.ggg', 'gggg', 'gg.g', 'g...'], { g: S(P.leaf, { b: 1.4, k: 2 }) }, 2, 1);
  p.set(1, 1, P.leaf[3]); p.set(6, 7, RR.aub[5]); p.set(7, 7, RR.aub[5]); p.set(7, 8, '#e0c8ff');
  return fin(p);
}
function cropSweetPotato() {
  const p = PC(), r = RR.sweet;
  mask(p, (x, y) => dseg(x, y, 4, 11, 11.6, 5) < 3.1 - Math.abs((x - 7.8) / 8) * 1.6, S(r, { b: 3, k: 3 }));
  p.line(1, 14, 3, 12, r[2]); p.line(13, 3, 14, 1, r[2]);
  for (const [x, y] of [[6, 8], [9, 7], [7, 11], [10, 9]]) { p.set(x, y, r[1]); p.set(x + 1, y, r[1]); }
  p.set(5, 8, r[5]); p.set(8, 5, r[5]);
  return fin(p);
}
function cropFrostCabbage() {
  const p = PC(), r = RR.cabbage;
  ell(p, 8, 8.6, 6.8, 6.2, S(r, { b: 4, k: 2.8 }));
  // wrapping leaves (curved veins) + icy rim
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) {
    const i = y * 16 + x; if (p.idx[i] < 0) continue; const dx = x + .5 - 8, dy = y + .5 - 8.6, a = Math.atan2(dy, dx), d = Math.hypot(dx, dy);
    if (Math.abs(Math.sin(a * 2.5 + d * 0.5)) < 0.16 && d > 2) p.set(x, y, r[clamp(p.idx[i] - 2, 1, 5)]);
    else if (d < 2.4) p.set(x, y, r[clamp(p.idx[i] + 1, 1, 5)]);
  }
  p.set(4, 5, '#ffffff'); p.set(5, 4, '#e8fffa'); p.set(11, 4, '#ffffff');
  const q = fin(p); sparkle(q, 13, 2, '#e8fbff', 1, '#ffffff');
  return q;
}
function cropMoonbloom() {
  const p = PC(), r = RR.moon;
  mask(p, (x, y) => dseg(x, y, 8, 9, 8.6, 15) < 0.7, S(P.leaf, { b: 1, k: 2, lo: 2 }));
  lay(p, ['ll...', 'lll..', '.lll.', '..ll.'], { l: LEAF }, 2, 10);
  for (let k = 0; k < 5; k++) { const a = -Math.PI / 2 + k * Math.PI * 2 / 5; const ex = 8 + Math.cos(a) * 3.6, ey = 6.6 + Math.sin(a) * 3.4; const q = PC(); ell(q, ex, ey, 2.4, 2.4, S(r, { b: 2.4, k: 2.6 })); p.draw(q); }
  ell(p, 8, 6.6, 1.6, 1.6, S(RR.corn, { b: 1, k: 2, lo: 3 }));
  p.set(7, 6, '#fffbe0');
  const q = fin(p); halo(q, '#c8d8ff', 0.3); sparkle(q, 13, 2, '#e8f0ff', 1, '#ffffff'); q.set(2, 3, '#dce8fa');
  return q;
}
const CROP_PAINT = { turnip: cropTurnip, potato: cropPotato, strawberry: cropStrawberry, corn: cropCorn, tomato: cropTomato, chili: cropChili, rice: cropRice, pumpkin: cropPumpkin, eggplant: cropEggplant, sweet_potato: cropSweetPotato, frost_cabbage: cropFrostCabbage, moonbloom: cropMoonbloom };
// packet tint per crop (front band) — colour identity of the seed family
const PACKET = { turnip: P.yellow, potato: P.green, strawberry: P.blossom, corn: P.purple, tomato: P.green, chili: P.blue, rice: P.green, pumpkin: P.blue, eggplant: P.yellow, sweet_potato: P.green, frost_cabbage: P.purple, moonbloom: P.cosmic };

// 2:1 downsample picking the most saturated/brightest opaque pixel of each block (keeps colour identity)
function mini(src) {
  const q = new PixelCanvas(8, 8);
  for (let y = 0; y < 8; y++) for (let x = 0; x < 8; x++) {
    let best = 0, bs = -1, n = 0;
    for (let j = 0; j < 2; j++) for (let i = 0; i < 2; i++) {
      const v = src.get(x * 2 + i, y * 2 + j); if ((v >>> 24) < 200) continue; n++;
      const R0 = v & 255, G0 = (v >>> 8) & 255, B0 = (v >>> 16) & 255, mx = Math.max(R0, G0, B0), mn = Math.min(R0, G0, B0);
      const s = (mx - mn) + mx * 0.35; if (s > bs) { bs = s; best = v; }
    }
    if (n >= 2) q.data[y * 8 + x] = best;
  }
  return q;
}
function seedPacket(crop) {
  const p = PC(), band = PACKET[crop] || P.green;
  // paper packet with crimped top
  lay(p, ['.p.p.p.p.p.', 'ppppppppppp', 'ppppppppppp', 'ppppppppppp', 'ppppppppppp', 'ppppppppppp', 'ppppppppppp', 'ppppppppppp', 'ppppppppppp', 'ppppppppppp', 'ppppppppppp', 'ppppppppppp', '.pppppppppp'], { p: S(RR.parch, { b: 1.6, k: 2.2, g: 0.2 }) }, 1, 1);
  p.hline(1, 11, 3, RR.parch[2]);
  // coloured band + crop picture
  for (let y = 4; y < 13; y++) for (let x = 2; x < 11; x++) p.set(x, y, band[y < 6 ? 4 : y > 10 ? 2 : 3]);
  p.hline(2, 10, 12, band[1]);
  const m = mini(CROP_PAINT[crop]());
  for (let y = 0; y < 8; y++) for (let x = 0; x < 8; x++) { const v = m.data[y * 8 + x]; if (v >>> 24) p.set(2 + x, 4 + y, v); }
  // spilled seeds
  const sc = crop === 'moonbloom' ? ['#3a3a7a', '#a8b8f0', '#ffffff'] : crop === 'corn' ? ['#6a4a10', '#e8c030', '#fff8b0'] : ['#3a2414', '#8a6038', '#d0a46c'];
  for (const [x, y] of [[12, 12], [14, 13], [12, 14]]) { p.set(x, y, sc[1]); p.set(x + 1, y, sc[0]); p.set(x, y - 1, sc[2]); }
  return fin(p);
}

// ============================================================================================
// Animal products & forage
// ============================================================================================
function itemEgg() {
  const p = PC(), r = RR.egg;
  mask(p, (x, y) => ((x - 8) / 4.9) ** 2 + ((y - 9) / (y < 9 ? 6.4 : 5)) ** 2 <= 1, S(r, { b: 4, k: 2.8 }));
  for (const [x, y] of [[9, 6], [10, 10], [7, 12], [11, 8], [6, 9]]) p.set(x, y, r[2]);
  p.set(6, 5, '#ffffff'); p.set(6, 6, r[5]);
  return fin(p);
}
function itemMilk() {
  const p = PC();
  lay(p, ['..gggg..', '..gmmg..', '.gmmmmg.', 'gmmmmmmg', 'gmmmmmmg', 'gmmmmmmg', 'gmmmmmmg', 'gmmmmmmg', 'gmmmmmmg', 'gmmmmmmg', '.gggggg.'], { g: S(RR.glass, { b: 1, k: 2 }), m: S(RR.cream, { b: 2.4, k: 2.4, lo: 2 }) }, 4, 4);
  lay(p, ['.cccc.', 'cccccc', '.cccc.'], { c: S(P.blue, { b: 1.2, k: 2.4 }) }, 5, 1);
  p.hline(6, 9, 4, RR.glass[4]);
  for (let x = 5; x <= 10; x++) { p.set(x, 9, '#4271c4'); p.set(x, 10, '#6c9ce0'); p.set(x, 11, '#4271c4'); }
  p.set(7, 10, '#ffffff'); p.set(8, 10, '#fff8ee');
  p.set(5, 7, '#ffffff'); p.set(5, 8, RR.glass[5]);
  return fin(p);
}
function itemFertilizer() {
  const p = PC(), r = RR.burlap;
  lay(p, ['....tt.t....', '...tttttt...', '....bbbb....', '...bbbbbb...', '..bbbbbbbb..', '.bbbbbbbbbb.', '.bbbbbbbbbb.', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb', '.bbbbbbbbbb.'], { t: S(r, { b: 1, k: 2 }), b: S(r, { b: 3, k: 2.8 }) }, 2, 2);
  p.hline(6, 9, 4, '#7a3a20'); p.set(5, 4, '#a8502a');
  // sprout emblem
  for (const [x, y, c] of [[8, 11, 3], [8, 10, 3], [8, 9, 4], [7, 9, 4], [6, 8, 5], [9, 8, 5], [10, 7, 6], [9, 9, 4]]) p.set(x, y, P.leaf[c]);
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) if (p.idx[y * 16 + x] >= 3 && (x * 3 + y) % 5 === 0) p.set(x, y, r[p.idx[y * 16 + x] - 1]);
  return fin(p);
}
function wildBerry() {
  const p = PC(), r = RR.berry;
  lay(p, ['....ll..', '..lllll.', '.llllll.', 'lll.ll..', 'l.......'], { l: LEAF }, 7, 1);
  for (const [cx, cy] of [[5.6, 7.6], [9.6, 8.6], [6.6, 11.6], [10.8, 12.4], [3.4, 11]]) { const q = PC(); ell(q, cx, cy, 2.6, 2.6, S(r, { b: 2.4, k: 3 })); q.set(Math.floor(cx) - 1, Math.floor(cy) - 1, '#e0e4ff'); q.set(Math.floor(cx), Math.floor(cy) + 1, r[1]); p.draw(q); }
  return fin(p);
}
function glowcap() {
  const p = PC(), r = P.biolum;
  lay(p, ['.ss.', '.ss.', '.ss.', 'ssss', 'ssss'], { s: S(RR.cream, { b: 1.2, k: 2.2 }) }, 6, 9);
  mask(p, (x, y) => y < 10.2 && ((x - 8) / 6.4) ** 2 + ((y - 9.6) / 7) ** 2 <= 1, S(r, { b: 3, k: 2.6, g: 0.5 }));
  p.hline(3, 12, 9, r[1]);
  for (const [x, y] of [[6, 5], [9, 4], [11, 7], [4, 7], [8, 7]]) p.set(x, y, '#d8fff0');
  lay(p, ['.c.', 'ccc'], { c: S(r, { b: 1, k: 2 }) }, 11, 12);
  const q = fin(p); halo(q, '#5affc8', 0.3); sparkle(q, 2, 3, '#c0fff0', 0, '#ffffff'); q.set(14, 3, '#8cf0c8');
  return q;
}

// ============================================================================================
// Food
// ============================================================================================
function steam(p, c = '#ffffff', xs = [6, 10]) {
  for (const x0 of xs) wisp(p, [[x0, 3, 0.55], [x0 + 1, 2, 0.45], [x0 + 1, 1, 0.35], [x0, 0, 0.2], [x0 - 1 + 1, 4, 0.4]], c);
}
// bowl body (front) + rim; surface painted by the caller inside (cx,cy,rx,ry)
function bowl(p, ramp, surf, o = {}) {
  const cy = o.cy ?? 8.6, rx = o.rx ?? 6.8;
  mask(p, (x, y) => y >= cy - 0.5 && ((x - 8) / rx) ** 2 + ((y - cy) / (o.ry ?? 5.6)) ** 2 <= 1, S(ramp, { b: 2.6, k: 2.6, g: 0.5 }));
  // rim ring
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) { const d = ((x + .5 - 8) / rx) ** 2 + ((y + .5 - cy) / 2.4) ** 2; if (d <= 1 && d > 0.55) p.set(x, y, y < cy ? ramp[ramp.length - 2] : ramp[ramp.length - 1]); }
  if (surf) mask(p, (x, y) => ((x - 8) / (rx - 1.3)) ** 2 + ((y - cy) / 1.5) ** 2 <= 1, S(surf, { b: 1.4, k: 2, g: 0.6 }));
  if (o.band) for (let x = 2; x < 14; x++) for (let y = Math.round(cy) + 2; y < Math.round(cy) + 3; y++) if (p.opaque(x, y)) p.set(x, y, o.band);
  return p;
}
function foodRiceBall() {
  const p = PC(), r = RR.rice;
  lay(p, ['.....ww.....', '....wwww....', '...wwwwww...', '...wwwwww...', '..wwwwwwww..', '..wwwwwwww..', '.wwwwwwwwww.', '.wwwwwwwwww.', 'wwwwwwwwwwww', 'wwwwwwwwwwww', '.wwwwwwwwww.'], { w: S(r, { b: 3, k: 2.4 }) }, 2, 3);
  for (let y = 9; y <= 13; y++) for (let x = 5; x <= 10; x++) p.set(x, y, y === 9 ? '#2e4a3a' : (x === 5 ? '#24382c' : '#1a2a22'));
  p.set(9, 10, '#3a5a46');
  for (const [x, y] of [[6, 5], [8, 7], [4, 9], [11, 8], [7, 4]]) p.set(x, y, r[2]);
  for (const [x, y] of [[7, 3], [6, 4]]) p.set(x, y, '#ffffff');
  return fin(p);
}
function foodBakedPotato() {
  const p = PC(), r = RR.tuber;
  // foil base
  lay(p, ['..ffffffffff..', '.ffffffffffff.', 'ffffffffffffff', '.ffffffffffff.'], { f: S(R.hema.concat(['#c8d0dc', '#eef2f6']), { b: 1.4, k: 2.4, lo: 2, hi: 6 }) }, 1, 10);
  ell(p, 8, 9, 6, 3.8, S(r, { b: 2.6, k: 2.8 }));
  ell(p, 8, 8.4, 3.8, 1.8, S(RR.cream, { b: 1.6, k: 2, lo: 3 }));
  p.rect(7, 7, 2, 2, '#f8d040'); p.set(7, 7, '#fff4a0'); p.set(8, 8, '#d8a020');
  for (const [x, y] of [[5, 9], [10, 9]]) p.set(x, y, '#4a8a3a');
  steam(p, '#ffffff', [7]);
  return fin(p);
}
function foodCornSoup() {
  const p = PC();
  bowl(p, RR.ceramic, RR.corn, { band: '#4a6a94' });
  for (const [x, y] of [[5, 8], [8, 9], [10, 8], [7, 8]]) p.set(x, y, '#fff8b0');
  p.set(9, 8, '#58a040'); p.set(6, 9, '#58a040');
  steam(p);
  return fin(p);
}
function foodFriedRice() {
  const p = PC();
  ell(p, 8, 12, 7.2, 2.8, S(RR.ceramic, { b: 1.4, k: 2, g: 0.3 }));
  ell(p, 8, 9.6, 5.4, 4.2, S(['#4a2a10', '#7a4a1c', '#b07430', '#d89a48', '#f0c070', '#fce4a8'], { b: 3, k: 2.6 }));
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) { const i = y * 16 + x; if (p.idx[i] >= 0 && y < 13 && hash2(x, y, 31) < 0.22) p.set(x, y, hash2(x, y, 9) < 0.5 ? '#fff0a0' : '#58a040'); }
  for (const [x, y] of [[9, 7], [6, 9]]) { p.set(x, y, '#e8604a'); p.set(x + 1, y, '#f8907a'); }
  steam(p);
  return fin(p);
}
function foodMinerStew() {
  const p = PC();
  bowl(p, RR.iron, ['#2a1408', '#4a2410', '#6e3a1a', '#8e5228', '#b0703a', '#d0945a'], { band: '#2e323c' });
  for (const [x, y, c] of [[5, 8, '#f08a30'], [9, 8, '#f08a30'], [7, 9, '#e8d0a0'], [11, 9, '#c8a070'], [6, 9, '#58a040'], [10, 7, '#58a040']]) p.set(x, y, c);
  p.set(1, 9, RR.iron[2]); p.set(14, 9, RR.iron[2]);
  steam(p);
  return fin(p);
}
function foodPumpkinSoup() {
  const p = PC(), r = RR.orange;
  mask(p, (x, y) => y >= 7.5 && ((x - 8) / 7) ** 2 + ((y - 8.6) / 6) ** 2 <= 1, S(r, { b: 3, k: 2.8 }));
  for (const x of [4, 8, 12]) for (let y = 10; y < 15; y++) if (p.idx[y * 16 + x] >= 0) p.set(x, y, r[clamp(p.idx[y * 16 + x] - 1, 1, 5)]);
  for (let x = 1; x < 15; x++) { if (p.opaque(x, 8)) p.set(x, 8, r[4]); }
  mask(p, (x, y) => ((x - 8) / 5.8) ** 2 + ((y - 8.2) / 1.6) ** 2 <= 1, S(['#6a2c10', '#a8501a', '#e08a30', '#f8b050', '#ffd890'], { b: 1.4, k: 2, lo: 2, hi: 4 }));
  for (const [x, y] of [[6, 8], [7, 7], [8, 8], [9, 8], [10, 7]]) p.set(x, y, '#fff4e0');
  p.set(11, 8, '#58a040');
  steam(p);
  return fin(p);
}
function foodChiliOmelet() {
  const p = PC();
  ell(p, 8, 11.4, 7.2, 3, S(RR.ceramic, { b: 1.4, k: 2, g: 0.3 }));
  mask(p, (x, y) => y < 11.6 && ((x - 8) / 6) ** 2 + ((y - 11.4) / 5.6) ** 2 <= 1, S(['#5a3a08', '#a07010', '#d8a820', '#f2cc40', '#fce878', '#fff8c0'], { b: 2.6, k: 2.6 }));
  for (const [x, y] of [[5, 9], [9, 7], [11, 9], [7, 10]]) { p.set(x, y, '#d8302a'); p.set(x + 1, y, '#f8705a'); }
  p.set(8, 9, '#58a040'); p.set(4, 10, '#58a040');
  p.line(3, 11, 13, 11, '#a07010');
  steam(p, '#ffffff', [9]);
  return fin(p);
}
function foodGlowTea() {
  const p = PC();
  ell(p, 8, 13, 6.8, 1.9, S(RR.ceramic, { b: 1.2, k: 2 }));
  mask(p, (x, y) => y >= 7 && y <= 12.6 && Math.abs(x - 7.6) <= 4.6 - Math.max(0, y - 10.6) * 0.9, S(RR.ceramic, { b: 2, k: 2.4 }));
  lay(p, ['hh.', '..h', '..h', 'hh.'], { h: S(RR.ceramic, { b: 1, k: 2 }) }, 12, 8);
  for (let x = 4; x <= 11; x++) p.set(x, 7, x < 6 ? P.biolum[4] : P.biolum[3]);
  p.set(6, 7, P.biolum[5]);
  for (const [x, y] of [[5, 10], [7, 10], [9, 10]]) p.set(x, y, '#3cc0a0');
  steam(p, '#8cf0c8', [6, 9]);
  const q = fin(p); halo(q, '#5affc8', 0.14);
  return q;
}
function foodJam() {
  const p = PC();
  lay(p, ['jjjjjjjj', 'jjjjjjjj', 'jjjjjjjj', 'jjjjjjjj', 'jjjjjjjj', 'jjjjjjjj', '.jjjjjj.'], { j: S(RR.jam, { b: 2.6, k: 2.6 }) }, 4, 7);
  for (const x of [4, 11]) for (let y = 7; y <= 12; y++) p.set(x, y, RR.glass[x === 4 ? 4 : 2]);
  lay(p, ['.cccccccc.', 'cccccccccc', '.cccccccc.'], { c: S(['#5a1626', '#962436', '#c83a44', '#e8665a', '#f8a08a'], { b: 1.2, k: 2, lo: 1 }) }, 3, 3);
  for (let x = 3; x <= 12; x++) if ((x & 1) === 0) { p.set(x, 4, '#fff4ea'); }
  p.hline(4, 11, 6, '#e0b073'); p.set(12, 6, '#c4894f'); p.set(13, 7, '#c4894f');
  p.rect(6, 9, 4, 2, '#f8f0dc'); p.set(7, 9, '#e8604a'); p.set(8, 10, '#e8604a');
  p.set(5, 8, '#ffffff');
  return fin(p);
}

// ============================================================================================
// Materials, machines, decor
// ============================================================================================
function plankOne(p, x0, y0, x1, y1, w, r) {
  mask(p, (x, y) => dseg(x, y, x0, y0, x1, y1) < w, S(r, { b: 1.6, k: 2.6 }));
}
function matPlank() {
  const p = PC(), r = P.wood;
  plankOne(p, 2.5, 12, 13.5, 6.4, 1.7, r);
  const q = PC(); plankOne(q, 2.5, 8.6, 13.5, 3, 1.7, r); p.draw(q);
  // grain
  for (const [x, y] of [[5, 7], [6, 7], [9, 5], [10, 5], [6, 11], [7, 10], [10, 9], [11, 9]]) p.set(x, y, r[3]);
  for (const [x, y] of [[13, 3], [13, 6]]) { p.set(x, y, r[6]); }
  p.set(4, 10, r[2]); p.set(12, 4, r[2]);
  return fin(p);
}
function matRope() {
  const p = PC(), r = RR.straw;
  mask(p, (x, y) => { const d = Math.hypot((x - 8) / 1, (y - 8.4) / 0.86); return (d < 6.2 && d > 2.2) || dseg(x, y, 12.6, 12, 14.4, 14.6) < 1.1; }, S(r, { b: 1.8, k: 2.8 }));
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) { const i = y * 16 + x; if (p.idx[i] >= 0 && (x + y * 2) % 3 === 0) p.set(x, y, r[clamp(p.idx[i] - 1, 1, 5)]); }
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) { const d = Math.hypot(x + .5 - 8, (y + .5 - 8.4) / 0.86); if (d > 4 && d < 4.6 && p.opaque(x, y)) p.set(x, y, r[1]); }
  return fin(p);
}
function sprinklerIcon(metal, heads) {
  const p = PC(), big = heads > 4;
  ell(p, 8, 13.6, 4.6, 1.6, S(P.earth, { b: 1, k: 2, lo: 1, hi: 4 }));
  lay(p, ['ss', 'ss', 'ss', 'ss', 'ss'], { s: S(metal, { b: 1, k: 2.4 }) }, 7, 9);
  if (big) mask(p, (x, y) => (Math.abs(y - 8) < 0.9 && Math.abs(x - 8) < 6.4) || ((x - 8) / 3) ** 2 + ((y - 7.6) / 2.2) ** 2 <= 1, S(metal, { b: 1.2, k: 2.8 }));
  else mask(p, (x, y) => (Math.abs(y - 8) < 0.8 && Math.abs(x - 8) < 4.6) || ((x - 8) / 2.4) ** 2 + ((y - 7.4) / 2) ** 2 <= 1, S(metal, { b: 1.2, k: 2.8 }));
  p.set(7, 6, metal[5]);
  if (big) { p.set(2, 8, P.biolum[4]); p.set(13, 8, P.biolum[4]); lay(p, ['nn', 'nn'], { n: S(P.biolum, { b: 1, k: 2, lo: 2 }) }, 7, 4); }
  const q = fin(p);
  // spray: droplets arcing outward from the nozzle tips
  const drops = big ? [[0, 5], [1, 3], [3, 2], [15, 5], [14, 3], [12, 2], [0, 10], [15, 10]] : [[2, 5], [3, 3], [13, 5], [12, 3], [1, 8], [14, 8]];
  for (const [x, y] of drops) { q.blend(x, y, '#c4f4f4', 0.95); q.blend(x, y + 1, '#47a6b5', 0.85); }
  return q;
}
function itemChest() {
  const p = PC(), r = P.wood;
  lay(p, ['.llllllllllll.', 'llllllllllllll', 'llllllllllllll', 'llllllllllllll'], { l: S(r, { b: 1.6, k: 2.6 }) }, 1, 2);
  lay(p, ['wwwwwwwwwwwwww', 'wwwwwwwwwwwwww', 'wwwwwwwwwwwwww', 'wwwwwwwwwwwwww', 'wwwwwwwwwwwwww', 'wwwwwwwwwwwwww', 'wwwwwwwwwwwwww'], { w: S(r, { b: 1.4, k: 2.4, g: 0.6 }) }, 1, 7);
  p.hline(1, 14, 6, RR.iron[2]); p.hline(1, 14, 7, RR.iron[1]);
  for (const x of [3, 12]) for (let y = 2; y <= 13; y++) p.set(x, y, RR.iron[y < 6 ? 4 : 3]);
  for (const y of [10]) p.hline(1, 14, y, r[2]);
  lay(p, ['gg', 'gg', 'gg'], { g: S(P.gold, { b: 1, k: 2 }) }, 7, 6);
  p.set(7, 8, '#2a1a08'); p.set(7, 6, '#fff09a');
  return fin(p);
}
function crystalLamp() {
  const p = PC();
  lay(p, ['bbbbbb', '.bbbb.'], { b: S(RR.iron, { b: 1, k: 2 }) }, 5, 13);
  lay(p, ['p', 'p', 'p', 'p', 'p'], { p: S(RR.iron, { b: 1, k: 2 }) }, 7, 8); p.vline(8, 8, 12, RR.iron[2]);
  // cage
  lay(p, ['.cccc.', 'c....c', 'c....c', 'c....c', 'c....c', '.cccc.'], { c: S(RR.brass, { b: 1, k: 2 }) }, 5, 2);
  chunk(p, [[7.6, 2.6], [9.6, 4.6], [9.4, 7.6], [6.6, 7.6], [6.4, 4.4]], ['#123040', '#1a5458', '#20867a', '#3cc0a0', '#8cf0c8', '#e0fff4'], { seed: 3, facets: 3, lo: 2, hi: 5, mid: 3.8 });
  p.set(7, 1, RR.brass[4]); p.set(8, 1, RR.brass[3]); p.set(7, 0, RR.brass[3]);
  const q = fin(p); halo(q, '#5affc8', 0.3); sparkle(q, 12, 3, '#c0fff0', 0, '#ffffff');
  return q;
}
function blastCharge() {
  const p = PC(), r = P.red;
  for (const x0 of [4, 7, 10]) { const q = PC(); lay(q, ['ss', 'ss', 'ss', 'ss', 'ss', 'ss', 'ss', 'ss'], { s: S(r, { b: 1, k: 2.6 }) }, x0, x0 === 7 ? 5 : 6); p.draw(q); }
  for (const x0 of [4, 7, 10]) { p.set(x0, x0 === 7 ? 5 : 6, '#f8d0b0'); p.set(x0 + 1, x0 === 7 ? 5 : 6, '#e8a080'); }
  p.hline(4, 11, 9, RR.straw[3]); p.hline(4, 11, 10, RR.straw[2]);
  p.line(8, 4, 9, 2, '#6a5a50'); p.set(10, 1, '#5a4a40');
  const q = fin(p);
  sparkle(q, 11, 1, '#ffb53a', 1, '#fff4b0'); q.set(12, 0, '#ffe58a'); q.set(10, 0, '#f27d1c');
  return q;
}
function stonePath() {
  const p = PC(), r = R.rock;
  lay(p, ['...g.....g..', '..gg....gg..'], { g: S(P.grass, { b: 1, k: 2, lo: 3 }) }, 2, 12);
  chunk(p, [[1.6, 9], [3, 6.4], [7, 6.2], [8.4, 9.4], [6.4, 12.4], [2.4, 12]], r, { seed: 3, facets: 3, lo: 2, hi: 6, mid: 3.8 });
  chunk(p, [[7.4, 4], [9, 1.6], [13.4, 2], [14.6, 5.6], [12, 7.8], [8.6, 7]], r, { seed: 8, facets: 3, lo: 2, hi: 6, mid: 3.8 });
  chunk(p, [[9.4, 11], [11, 9], [14.4, 9.4], [14.6, 13], [11, 14.4]], r, { seed: 5, facets: 3, lo: 2, hi: 6, mid: 3.8 });
  return fin(p);
}
function gardenStatue() {
  const p = PC(), r = R.rock;
  lay(p, ['pppppppppppp', '.pppppppppp.', '.pppppppppp.', 'pppppppppppp'], { p: S(r, { b: 1.2, k: 2.4, lo: 2 }) }, 2, 12);
  // seated stone owl: one egg-shaped body, ear tufts, big ringed eyes
  mask(p, (x, y) => ((x - 8) / 4.7) ** 2 + ((y - 7.6) / 4.8) ** 2 <= 1 || inPoly(x, y, [[3.6, 1.2], [6.4, 3.6], [4.2, 4.6]]) || inPoly(x, y, [[12.4, 1.2], [9.6, 3.6], [11.8, 4.6]]), S(r, { b: 3, k: 2.8, lo: 2 }));
  for (const cx of [6, 10]) { p.ring(cx, 5.5, 1.2, r[6]); p.set(cx, 5, r[1]); p.set(cx - 1, 6, r[5]); }
  p.set(6, 5, '#20867a'); p.set(10, 5, '#20867a');
  p.set(8, 7, '#c89632'); p.set(8, 8, '#8a6420');
  // wing feathers
  for (const [x, y] of [[4, 9], [4, 10], [5, 11], [11, 9], [11, 10], [10, 11], [7, 10], [9, 10], [8, 11]]) p.set(x, y, r[2]);
  for (const [x, y] of [[2, 12], [3, 12], [12, 13], [5, 11], [13, 12]]) p.set(x, y, P.moss[3]);
  p.set(4, 12, P.moss[4]);
  return fin(p);
}
function oreSorter() {
  const p = PC();
  lay(p, ['hhhhhhhhhh', '.hhhhhhhh.', '..hhhhhh..'], { h: S(P.wood, { b: 1.2, k: 2.4 }) }, 3, 1);
  lay(p, ['bbbbbbbbbbbb', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb'], { b: S(RR.iron, { b: 1.4, k: 2.6 }) }, 2, 4);
  for (const [x, c] of [[3, P.copper], [7, RR.iron.slice(1).concat(['#e0e6ee'])], [11, P.gold]]) { lay(p, ['oo', 'oo', 'oo'], { o: S(c, { b: 1, k: 2 }) }, x, 11); p.set(x, 10, RR.iron[1]); p.set(x + 1, 10, RR.iron[1]); }
  // gauge + rivets
  p.circle(8, 6.5, 1.4, '#e8dcc0'); p.set(8, 6, '#c83a44'); p.set(8, 7, '#3a2a20');
  for (const [x, y] of [[3, 5], [12, 5], [3, 8], [12, 8]]) p.set(x, y, RR.brass[4]);
  for (const [x, y] of [[5, 2], [8, 1], [10, 2]]) p.set(x, y, ORE_R.copper_ore[4]);
  return fin(p);
}
function autoSmelter() {
  const p = PC(), b = ['#2a1014', '#4a1c1a', '#6e2e22', '#94442e', '#b8603e', '#d68858'];
  lay(p, ['cc', 'cc', 'cc', 'cc'], { c: S(RR.iron, { b: 1, k: 2 }) }, 10, 0);
  lay(p, ['bbbbbbbbbbbb', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb'], { b: S(b, { b: 1.4, k: 2.4 }) }, 2, 4);
  for (let y = 5; y < 15; y += 2) for (let x = 2; x < 14; x++) if (p.opaque(x, y) && (x + (y >> 1) * 3) % 4 === 0) p.set(x, y, b[1]);
  p.hline(2, 13, 4, RR.iron[3]); p.hline(2, 13, 5, RR.iron[2]);
  // glowing mouth
  for (let y = 8; y <= 11; y++) for (let x = 5; x <= 10; x++) p.set(x, y, P.ember[y === 8 ? 3 : y === 11 ? 5 : 4 + ((x + y) & 1)]);
  p.set(6, 10, '#fff4b0'); p.set(9, 10, '#ffe58a'); p.hline(5, 10, 7, RR.iron[1]);
  // gear
  p.circle(12, 3, 1.6, RR.brass[3]); p.set(12, 3, RR.brass[1]); p.set(11, 2, RR.brass[5]);
  wisp(p, [[10, 0, .3], [11, 0, .25]], '#d0d0d0');
  const q = fin(p); halo(q, '#ff8a3a', 0.12);
  return q;
}

// ============================================================================================
// Quest / key items
// ============================================================================================
function maraJournal() {
  const p = PC(), r = RR.leather;
  lay(p, ['pppppppppp', 'pppppppppp', 'pppppppppp', 'pppppppppp', 'pppppppppp', 'pppppppppp', 'pppppppppp', 'pppppppppp', 'pppppppppp', 'pppppppppp', 'pppppppppp'], { p: S(RR.cream, { b: 1, k: 2 }) }, 4, 3);
  lay(p, ['cccccccccc', 'cccccccccc', 'cccccccccc', 'cccccccccc', 'cccccccccc', 'cccccccccc', 'cccccccccc', 'cccccccccc', 'cccccccccc', 'cccccccccc', 'cccccccccc', 'cccccccccc'], { c: S(r, { b: 1.6, k: 2.6 }) }, 2, 2);
  p.vline(3, 2, 13, r[1]);
  for (let y = 3; y < 14; y++) p.set(12, y, RR.cream[y % 2 ? 3 : 4]);
  // strap + crystal emblem
  p.hline(9, 13, 8, '#3a1c12'); p.hline(9, 13, 9, '#5c2e1c'); p.set(13, 8, RR.brass[4]); p.set(13, 9, RR.brass[3]);
  for (const [x, y, i] of [[7, 4, 4], [6, 5, 3], [7, 5, 5], [8, 5, 3], [6, 6, 2], [7, 6, 4], [8, 6, 2], [7, 7, 2]]) p.set(x, y, P.biolum[i]);
  for (let x = 4; x <= 10; x++) { p.set(x, 2, r[5]); }
  return fin(p);
}
export function gearIcon(r, teeth = 8, ro = 6.4, ri = 4.4, hole = 1.6) {
  const p = PC();
  mask(p, (x, y) => { const dx = x - 8, dy = y - 8, d = Math.hypot(dx, dy), a = Math.atan2(dy, dx); const t = ((a / (Math.PI * 2) * teeth) % 1 + 1) % 1; const R0 = t < 0.5 ? ro : ri + 0.4; return d <= R0 && d >= hole; }, S(r, { b: 1.6, k: 2.8 }));
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) { const d = Math.hypot(x + .5 - 8, y + .5 - 8); if (d > ri - 1.2 && d < ri - 0.4 && p.opaque(x, y)) p.set(x, y, r[x + y < 16 ? 2 : 4]); }
  return p;
}
function liftGear() {
  const p = gearIcon(RR.brass);
  for (const [x, y] of [[11, 10], [10, 12], [4, 11]]) p.set(x, y, '#4a9a7c');
  p.set(5, 4, '#fff8d0');
  return fin(p);
}
function bridgeKit() {
  const p = PC(), r = P.wood;
  for (const [y, s] of [[10, 0], [7, 1], [4, 2]]) { const q = PC(); lay(q, ['pppppppppppp', 'pppppppppppp', 'pppppppppppp'], { p: S(r, { b: 1.2, k: 2.4 }) }, 2 + (s === 1 ? 1 : 0), y); for (const x of [4, 9]) q.set(x + s, y + 1, r[3]); p.draw(q); }
  for (const x of [5, 10]) for (let y = 3; y <= 13; y++) p.set(x, y, RR.straw[y % 2 ? 3 : 4]);
  p.line(10, 3, 13, 1, RR.straw[3]); p.set(14, 1, RR.straw[4]);
  return fin(p);
}
function coldGear() {
  const p = PC(), r = RR.coat;
  lay(p, ['...cccccccc...', '..cccccccccc..', '.cccccccccccc.', 'cccccccccccccc', 'ccc.cccccc.ccc', 'ccc.cccccc.ccc', 'ccc.cccccc.ccc', 'ff..cccccc..ff', '....cccccc....', '....cccccc....', '....cccccc....'], { c: S(r, { b: 1.8, k: 2.6 }), f: S(RR.fur, { b: 1, k: 2 }) }, 1, 3);
  lay(p, ['.ffffff.', 'ffffffff', '.ff..ff.'], { f: S(RR.fur, { b: 1.4, k: 2.4 }) }, 4, 2);
  for (let x = 5; x <= 10; x++) p.set(x, 13, RR.fur[3]);
  p.vline(8, 5, 12, r[1]);
  for (const y of [6, 8, 10]) { p.set(7, y, RR.brass[4]); p.set(9, y, RR.brass[3]); }
  return fin(p);
}
function pumpValve() {
  const p = PC(), r = RR.brass;
  lay(p, ['pppppppppppppp', 'pppppppppppppp', 'pppppppppppppp'], { p: S(RR.iron, { b: 1.2, k: 2.4 }) }, 1, 11);
  lay(p, ['ss', 'ss', 'ss', 'ss'], { s: S(RR.iron, { b: 1, k: 2 }) }, 7, 7);
  for (const x of [1, 14]) for (let y = 10; y <= 14; y++) p.set(x, y, RR.iron[y === 10 ? 4 : 2]);
  mask(p, (x, y) => { const d = Math.hypot(x - 8, (y - 5) / 0.8); return (d < 5 && d > 3.6) || ((Math.abs(x - 8) < 0.8 || Math.abs(y - 5) < 0.7) && d < 4.2); }, S(r, { b: 1.4, k: 2.6 }));
  p.set(8, 5, r[5]); p.set(4, 3, '#fff8d0');
  for (const [x, y] of [[11, 7], [3, 13], [12, 12]]) p.set(x, y, '#4a9a7c');
  return fin(p);
}
function starChart() {
  const p = PC(), n = RR.night;
  lay(p, ['nnnnnnnnnnnn', 'nnnnnnnnnnnn', 'nnnnnnnnnnnn', 'nnnnnnnnnnnn', 'nnnnnnnnnnnn', 'nnnnnnnnnnnn', 'nnnnnnnnnnnn', 'nnnnnnnnnnnn', 'nnnnnnnnnnnn'], { n: S(n, { b: 1.2, k: 1.6, lo: 2, hi: 4 }) }, 1, 4);
  // rolled ends
  lay(p, ['r', 'r', 'r', 'r', 'r', 'r', 'r', 'r', 'r', 'r', 'r'], { r: S(RR.parch, { b: 1, k: 2 }) }, 13, 3);
  lay(p, ['rr', 'rr', 'rr', 'rr', 'rr', 'rr', 'rr', 'rr', 'rr', 'rr', 'rr'], { r: S(RR.parch, { b: 1.2, k: 2.4 }) }, 0, 3);
  // constellation
  const st = [[4, 6], [6, 8], [9, 7], [11, 10], [7, 11], [10, 5]];
  p.line(4, 6, 6, 8, n[5]); p.line(6, 8, 9, 7, n[5]); p.line(9, 7, 11, 10, n[5]); p.line(6, 8, 7, 11, n[5]); p.line(9, 7, 10, 5, n[5]);
  for (const [x, y] of st) p.set(x, y, '#fff4c0');
  p.set(9, 7, '#ffffff'); p.set(3, 11, '#7a8ac8'); p.set(12, 5, '#7a8ac8');
  return fin(p);
}
function deepKey() {
  const p = PC(), r = ['#1e1a2a', '#3a3048', '#5a4c66', '#84788c', '#b0a6b4', '#dcd4dc'];
  mask(p, (x, y) => { const d = Math.hypot(x - 4.6, y - 4.6); return (d < 3.8 && d > 1.6) || dseg(x, y, 6.6, 6.6, 13, 13) < 1.1 || dseg(x, y, 10, 13.4, 11.6, 11.8) < 0.9 || dseg(x, y, 12, 15, 13.4, 13.6) < 0.9; }, S(r, { b: 1.4, k: 2.8 }));
  // brass trim + teal gem
  for (const [x, y] of [[7, 7], [8, 8]]) p.set(x, y, RR.brass[4]);
  p.set(4, 4, P.biolum[4]); p.set(5, 4, P.biolum[3]); p.set(4, 5, P.biolum[3]); p.set(5, 5, P.biolum[2]); p.set(4, 3, '#e0fff4');
  const q = fin(p); halo(q, '#3cc0a0', 0.14);
  return q;
}
function heartstoneShard() {
  const r = ORE_R.heartstone, p = PC();
  chunk(p, [[4, 14.4], [3, 8], [6.6, 1.6], [11.4, 4], [12.6, 10], [9, 14.6]], r, { seed: 6, facets: 4, lo: 1, hi: 5, mid: 3.2 });
  p.line(6, 3, 5, 9, r[5]); p.set(6, 2, '#ffffff');
  const q = fin(p); halo(q, ORES.heartstone.glow, 0.3); sparkle(q, 13, 2, '#ffe0d0', 1, '#ffffff');
  return q;
}
function journalPage() {
  const p = PC(), r = RR.parch;
  mask(p, (x, y) => x > 2.4 + (hash2(Math.floor(y), 2, 7) < 0.5 ? 0.6 : 0) && x < 13.6 && y > 1.4 && y < 14.6 && !(x > 11 && y < 3.6 + (x - 11)), S(r, { b: 1.2, k: 1.8, lo: 2, hi: 5, g: 0.5 }));
  p.set(11, 2, r[2]); p.set(12, 3, r[2]); p.set(11, 3, r[4]);
  for (const y of [4, 6, 8]) p.hline(5, 11 - (y === 8 ? 3 : 0), y, '#6a5a6a');
  // sketch of a crystal vein
  for (const [x, y, c] of [[9, 10, '#20867a'], [10, 11, '#3cc0a0'], [11, 12, '#20867a'], [8, 11, '#20867a'], [6, 11, '#6a5a6a'], [5, 12, '#6a5a6a'], [7, 12, '#6a5a6a']]) p.set(x, y, c);
  return fin(p);
}

// ============================================================================================
// Tools (t:<key>:<level>) — same silhouette per family, material and trim per tier
// ============================================================================================
const T_RAMP = {
  stone: ['#24202a', '#3a3640', '#58525a', '#7a7278', '#9e968e', '#c4bab0'],
  copper: ['#2e140c', '#5a2a16', '#8f4524', '#c0673a', '#e08f5c', '#f5b98c'],
  iron: ['#1e2230', '#343a4a', '#525a6a', '#7a8494', '#a8b2c0', '#dce4ec'],
  gold: P.gold, tin: ['#2e333e', '#4a5262', '#6e7888', '#9aa4b2', '#c8d0da', '#eef2f6'],
  rust: ['#2a120e', '#4a2418', '#74402a', '#9a5e3c', '#b88058', '#d4a47a'],
  mythril: ['#123a44', '#1e6070', '#2a8a9a', '#48b8c0', '#6ae8e0', '#d8fff8'],
  eclipse: ['#0a0614', '#1c0e30', '#2e1848', '#4a2a6e', '#6e3c98', '#a070d0'],
  silver: ['#3c4250', '#6a7486', '#9aa6b8', '#c8d2dc', '#e8eef4', '#ffffff'],
};
const HANDLE = { wood: P.wood, pale: ['#3a2a1a', '#5e4630', '#86684a', '#ae8e68', '#d0b48c', '#ecd8b4'], dark: RR.leather, ink: ['#0a0812', '#14101e', '#221a30', '#30263e', '#463a56', '#5e5070'] };
function haft(p, x0, y0, x1, y1, ramp, w = 0.85) { mask(p, (x, y) => dseg(x, y, x0, y0, x1, y1) < w, S(ramp, { b: 1, k: 2.8 })); }
function toolPickaxe(lv) {
  const T = [
    { h: T_RAMP.stone, s: HANDLE.wood, b: RR.straw },
    { h: T_RAMP.copper, s: HANDLE.wood, b: RR.leather },
    { h: T_RAMP.iron, s: HANDLE.wood, b: RR.leather },
    { h: T_RAMP.gold, s: HANDLE.dark, b: P.gold },
    { h: T_RAMP.mythril, s: HANDLE.pale, b: T_RAMP.mythril, glow: '#60fff0' },
    { h: T_RAMP.eclipse, s: HANDLE.ink, b: P.gold, glow: '#ff4aa8', edge: P.gold },
  ][lv];
  const p = PC();
  haft(p, 2.2, 14.2, 10.6, 5.6, T.s, 1.0);
  // curved head across the top of the haft; tips bend back toward the grip
  const C = [10.2, 4.8], L = lv >= 2 ? 5.2 : 4.8, bend = 2.4;
  const pts = []; for (let i = 0; i <= 40; i++) { const s = i / 20 - 1; pts.push([C[0] + s * L * 0.707 - s * s * bend * 0.707, C[1] + s * L * 0.707 + s * s * bend * 0.707, s]); }
  mask(p, (x, y) => { for (const [px, py, s] of pts) { const w = 1.75 * (1 - Math.abs(s) ** 1.7 * 0.78) + (lv === 5 && s > 0.3 ? 0.3 : 0); if (Math.hypot(x - px, y - py) < w) return true; } return false; }, S(T.h, { b: 1.4, k: 3 }));
  // forged edge line on the lower (inner) curve
  for (const [px, py, s] of pts) if (Math.abs(s) > 0.25) { const x = Math.round(px - 0.9 * 0.707 - 0.5), y = Math.round(py + 0.9 * 0.707 - 0.5); if (p.opaque(x, y)) p.set(x, y, T.edge ? T.edge[4] : T.h[Math.max(1, T.h.length - 3)]); }
  // collar / binding where head meets haft
  lay(p, ['.bb', 'bbb', 'bb.'], { b: S(T.b, { b: 1, k: 2.4 }) }, 8, 4);
  if (lv === 0) { p.set(9, 5, RR.straw[2]); p.set(8, 6, RR.straw[4]); }
  if (lv >= 3) p.set(9, 5, lv === 3 ? '#e8344a' : lv === 4 ? '#e0fff4' : '#ff6aa8');
  p.set(5, 1, T.h[T.h.length - 1]);
  const q = fin(p);
  if (T.glow) { halo(q, T.glow, 0.22); sparkle(q, 14, 1, lv === 5 ? '#ffd0f0' : '#d8fff8', 1, '#ffffff'); }
  return q;
}
function toolSword(lv) {
  const T = [
    { bl: ['#24201e', '#3e3430', '#5e524c', '#80726a', '#a4968a', '#c8baac'], g: ['#1a0e0a', '#2e1a12', '#4a2a1a', '#6a4028', '#8a5a38', '#a87850'], gr: RR.leather, rust: true },
    { bl: T_RAMP.copper, g: RR.brass, gr: RR.leather },
    { bl: T_RAMP.iron, g: RR.brass, gr: HANDLE.dark },
    { bl: T_RAMP.mythril, g: P.gold, gr: HANDLE.ink, glow: '#60fff0' },
    { bl: T_RAMP.eclipse, g: P.gold, gr: HANDLE.ink, glow: '#ff4aa8', edge: '#ff8ac0' },
  ][lv];
  const p = PC();
  mask(p, (x, y) => { const d = dseg(x, y, 5.6, 10.4, 13.6, 2.4); const t = clamp(((x - 5.6) * 8 - (y - 10.4) * 8) / 128, 0, 1); return d < (t > 0.84 ? 1.55 * (1 - t) / 0.16 + 0.25 : 1.55); }, S(T.bl, { b: 1.2, k: 3 }));
  for (let i = 0; i < 7; i++) { const x = 6 + i, y = 9 - i; if (p.opaque(x + 1, y)) p.set(x + 1, y, T.edge || T.bl[5]); if (p.opaque(x, y + 1) && i < 6) p.set(x, y + 1, T.bl[2]); }
  if (T.rust) for (const [x, y, c] of [[9, 7, '#8a4a24'], [10, 6, '#a05a2c'], [12, 4, '#8a4a24'], [7, 9, '#6a3a1c'], [11, 6, '#b87040']]) if (p.opaque(x, y)) p.set(x, y, c);
  haft(p, 2.4, 13.6, 5, 11, T.gr, 0.9);
  for (const [x, y] of [[3, 12], [4, 11]]) p.set(x, y, T.gr[1]);
  mask(p, (x, y) => dseg(x, y, 3.2, 8.2, 7.8, 12.8) < 1.05, S(T.g, { b: 1, k: 2.6 }));
  ell(p, 2, 14, 1.4, 1.4, S(T.g, { b: 1, k: 2.4 }));
  if (lv >= 3) p.set(5, 10, lv === 3 ? '#e8344a' : '#ff6aa8');
  const q = fin(p);
  if (T.glow) { halo(q, T.glow, 0.2); sparkle(q, 13, 1, lv === 4 ? '#ffd0f0' : '#d8fff8', 1, '#ffffff'); }
  return q;
}
function toolHoe(lv) {
  const h = [T_RAMP.tin, T_RAMP.copper, T_RAMP.iron][lv], s = [HANDLE.wood, HANDLE.wood, HANDLE.pale][lv];
  const p = PC();
  haft(p, 2.2, 14.2, 11.2, 3.2, s, 1.0);
  // flat blade hanging from the top of the haft (Γ silhouette)
  polyL(p, [[10.4, 1.2], [14.8, 2.2], [14.8, 10.4], [12.2, 10.8], [12.2, 4.4], [10.2, 3.6]], S(h, { b: 1.2, k: 3 }));
  p.vline(14, 4, 10, h[h.length - 1]); p.set(13, 10, h[h.length - 1]);
  p.set(11, 2, RR.leather[3]); p.set(10, 3, RR.leather[2]);
  if (lv === 2) { p.set(13, 3, RR.brass[4]); }
  return fin(p);
}
function toolCan(lv) {
  const b = [T_RAMP.tin, T_RAMP.copper, T_RAMP.iron][lv], band = [RR.iron, RR.brass, T_RAMP.mythril][lv];
  const p = PC();
  // spout + body + handle
  mask(p, (x, y) => dseg(x, y, 10.4, 9.6, 14.6, 4.6) < (x > 13.6 ? 1.3 : 0.8), S(b, { b: 1, k: 2.6 }));
  lay(p, ['.bbbbbbbb.', 'bbbbbbbbbb', 'bbbbbbbbbb', 'bbbbbbbbbb', 'bbbbbbbbbb', 'bbbbbbbbbb', '.bbbbbbbb.'], { b: S(b, { b: 2, k: 2.8 }) }, 1, 7);
  mask(p, (x, y) => { const d = Math.hypot((x - 5.6) / 1.1, y - 7.4); return d < 4.6 && d > 3.4 && y < 7.6; }, S(b, { b: 1, k: 2.4 }));
  p.hline(1, 10, 9, band[2]); p.hline(1, 10, 12, band[3]);
  if (lv === 2) { p.set(5, 10, P.biolum[4]); p.set(6, 10, P.biolum[3]); }
  const w = ['#1f5a7a', '#47a6b5', '#a8ecf0'];
  p.set(15, 6, w[1]); p.set(15, 8, w[2]); p.set(14, 9, w[1]);
  return fin(p);
}
function toolBackpack(lv) {
  const T = [
    { b: ['#3a3230', '#5e544c', '#86786a', '#ac9c88', '#ccbea6', '#e6dcc8'], m: RR.straw },
    { b: RR.leather, f: ['#140a08', '#2a140c', '#46241a', '#663624', '#884c32', '#a86a46'], m: RR.brass },
    { b: ['#24200e', '#3c3618', '#5c5428', '#7c7238', '#a0944e', '#c4b86c'], f: RR.leather, m: P.copper, pick: true },
    { b: ['#1e1a14', '#3a2a1c', '#5a4028', '#7c5a38', '#a07a4c', '#c4a068'], f: RR.leather, m: T_RAMP.iron, roll: ['#1a2a1e', '#2a4430', '#3e6044', '#567c58', '#76a070', '#a0c490'] },
    { b: RR.coat, f: ['#0c1630', '#16264e', '#223c74', '#34589c', '#5078c0', '#80a4e0'], m: T_RAMP.silver, fur: true, roll: ['#2e1a14', '#5a2e22', '#8a4430', '#b05a3e', '#d07c58', '#eaa07a'] },
    { b: ['#1e1030', '#3a1c5a', '#5a2c88', '#8044b0', '#a86ad4', '#d4a6f0'], f: ['#120a20', '#24123c', '#3a1c5a', '#52287a', '#6e3a9c', '#9a5ac4'], m: P.gold, trim: P.gold, glow: '#c08cff' },
  ][lv];
  const p = PC();
  if (lv === 0) {
    // drawstring cloth sack
    lay(p, ['.t...t', 'tt..tt', '.tttt.'], { t: S(RR.straw, { b: 1, k: 2 }) }, 5, 1);
    lay(p, ['...nnnn...', '..nnnnnn..'], { n: S(T.b, { b: 1, k: 2.2 }) }, 3, 4);
    mask(p, (x, y) => y > 5.5 && ((x - 8) / 6) ** 2 + ((y - 10.2) / 5) ** 2 <= 1 && y < 15, S(T.b, { b: 3, k: 2.6 }));
    p.hline(6, 9, 5, RR.straw[2]); p.set(10, 6, RR.straw[3]); p.set(10, 7, RR.straw[4]);
    for (const [x, y] of [[5, 9], [9, 11], [11, 9], [6, 12]]) p.set(x, y, T.b[2]);
    p.rect(6, 10, 3, 2, '#8a5a3a'); p.set(6, 10, '#a87850');   // patch
    return fin(p);
  }
  const top = T.roll ? 4 : 3;
  // haul loop
  mask(p, (x, y) => { const d = Math.hypot(x - 8, (y - top) * 1.3); return d < 2.4 && d > 1.3 && y < top + .2; }, S(T.f || T.b, { b: 1, k: 2 }));
  // body with side pockets
  lay(p, ['..bbbbbbbb..', '.bbbbbbbbbb.', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb', '.bbbbbbbbbb.'], { b: S(T.b, { b: 2.4, k: 2.6 }) }, 2, top + 1);
  for (const x of [1, 14]) { const q = PC(); lay(q, ['p', 'p', 'p', 'p'], { p: S(T.b, { b: 1, k: 2, lo: 1 }) }, x, top + 6); p.draw(q); }
  // flap with rounded edge
  lay(p, ['.ffffffffff.', 'ffffffffffff', 'ffffffffffff', 'ffffffffffff', '.ffffffffff.', '..ff....ff..'], { f: S(T.f, { b: 1.6, k: 2.6 }) }, 2, top + 1);
  // straps + buckles
  for (const x of [4, 11]) { p.vline(x, top + 6, top + 8, T.f[2]); p.set(x, top + 6, T.m[4]); p.set(x, top + 7, T.m[2]); }
  if (lv === 5) { p.set(7, top + 3, '#ea3f7e'); p.set(8, top + 3, '#ff8ac0'); p.set(7, top + 4, '#a8205a'); p.set(8, top + 4, '#ea3f7e'); }
  else { p.set(7, top + 3, T.m[4]); p.set(8, top + 3, T.m[3]); }
  if (T.pick) { haft(p, 12.4, 3.6, 14.4, 0.8, HANDLE.wood, 0.7); p.set(15, 0, T_RAMP.iron[4]); p.set(13, 0, T_RAMP.iron[3]); p.set(15, 1, T_RAMP.iron[2]); }
  if (T.roll) {
    // bedroll strapped on top: cylinder with visible spiral end
    lay(p, ['.rrrrrrrrrr.', 'rrrrrrrrrrrr', '.rrrrrrrrrr.'], { r: S(T.roll, { b: 1.4, k: 2.4 }) }, 2, 1);
    p.set(2, 2, T.roll[4]); p.set(3, 2, T.roll[1]); for (const x of [5, 10]) for (let y = 1; y <= 3; y++) p.set(x, y, RR.leather[y === 1 ? 4 : 2]);
  }
  if (T.fur) for (let x = 2; x <= 13; x++) { const y = top + (x < 3 || x > 12 ? 4 : 5); if (p.opaque(x, y)) p.set(x, y, (x & 1) ? '#e6f0f8' : '#ffffff'); }
  if (T.trim) for (let x = 3; x <= 12; x++) { const y = top + (x < 3 || x > 12 ? 4 : 5); p.set(x, y, T.trim[(x & 1) ? 3 : 4]); }
  const q = fin(p);
  if (T.glow) { halo(q, T.glow, 0.2); sparkle(q, 14, 2, '#f0d8ff', 1, '#ffffff'); }
  return q;
}
function toolLantern(lv) {
  const T = [
    { f: T_RAMP.iron, l: ['#a8501a', '#f27d1c', '#ffb53a', '#ffe58a'], g: '#ffb060' },
    { f: T_RAMP.copper, l: ['#c8601a', '#ffa030', '#ffd060', '#fff4b0'], g: '#ffd070' },
    { f: T_RAMP.silver, l: ['#1a6a64', '#3cc0a0', '#8cf0c8', '#e0fff4'], g: '#5affc8' },
    { f: P.gold, l: ['#5a3fa0', '#8f66d0', '#c9a6f2', '#fff4ff'], g: '#d8b0ff' },
  ][lv];
  const p = PC();
  // handle ring
  mask(p, (x, y) => { const d = Math.hypot(x - 8, (y - 3.4) * 1.2); return d < 3 && d > 1.9 && y < 3.8; }, S(T.f, { b: 1, k: 2.4 }));
  // cap, glass, base
  lay(p, ['..cccc..', '.cccccc.', 'cccccccc'], { c: S(T.f, { b: 1.2, k: 2.6 }) }, 4, 3);
  for (let y = 6; y <= 11; y++) for (let x = 5; x <= 10; x++) {
    const d = Math.hypot(x + .5 - 7.8, y + .5 - 8.8); p.set(x, y, T.l[clamp(Math.round(3.4 - d * 0.9), 0, 3)]);
  }
  p.set(6, 7, '#ffffff');
  lay(p, ['bbbbbbbb', '.bbbbbb.'], { b: S(T.f, { b: 1, k: 2.6 }) }, 4, 12);
  for (const x of [4, 11]) for (let y = 6; y <= 11; y++) p.set(x, y, T.f[x === 4 ? 4 : 2]);
  if (lv >= 1) { p.vline(8, 6, 11, T.f[3]); }
  if (lv === 3) { sparkle(p, 7, 9, '#ffffff', 1, '#ffffff'); }
  const q = fin(p); halo(q, T.g, 0.25 + lv * 0.04);
  if (lv >= 2) sparkle(q, 13, 5, T.l[3], lv === 3 ? 1 : 0, '#ffffff');
  return q;
}
function toolBoots(lv) {
  const T = [
    { b: RR.leather, s: RR.bowl },
    { b: ['#2a140c', '#4a2414', '#6e3a20', '#94542e', '#b87440', '#d89a5e'], s: HANDLE.ink },
    { b: RR.coat, s: T_RAMP.silver, wing: true },
  ][lv];
  const p = PC();
  if (lv === 0) {
    // pair of wooden thong sandals (3/4 top view): board, front thickness, red cloth thong
    for (const [x0, y0] of [[1, 1], [8, 2]]) {
      const q = PC();
      lay(q, ['.bbbbb.', 'bbbbbbb', 'bbbbbbb', 'bbbbbbb', 'bbbbbbb', 'bbbbbbb', 'bbbbbbb', 'bbbbbbb', 'bbbbbbb', 'bbbbbbb', '.bbbbb.'], { b: S(HANDLE.pale, { b: 1.6, k: 2.2, lo: 2 }) }, x0, y0);
      q.hline(x0 + 1, x0 + 5, y0 + 11, HANDLE.pale[1]); q.hline(x0 + 1, x0 + 5, y0 + 12, HANDLE.pale[0]);
      for (const [dx, dy] of [[1, 5], [2, 4], [3, 3], [4, 4], [5, 5]]) { q.set(x0 + dx, y0 + dy, '#c83a44'); q.set(x0 + dx, y0 + dy + 1, '#7a1c26'); }
      q.set(x0 + 3, y0 + 3, '#f8a08a'); q.set(x0 + 3, y0 + 2, '#962436');
      p.draw(fin(q));
    }
    return p;
  }
  lay(p, ['.bbbbb....', '.bbbbb....', '.bbbbb....', '.bbbbb....', '.bbbbbb...', '.bbbbbbbb.', 'bbbbbbbbbb', 'bbbbbbbbbbb', 'bbbbbbbbbbb'], { b: S(T.b, { b: 1.8, k: 2.6 }) }, 3, 3);
  lay(p, ['sssssssssss', '.ssssssssss'], { s: S(T.s, { b: 1, k: 2 }) }, 3, 12);
  p.hline(4, 8, 3, T.b[5]); p.hline(4, 8, 4, T.b[4]);
  for (const y of [5, 7, 9]) p.set(6, y, lv === 2 ? '#e8eef4' : RR.brass[4]);
  if (T.wing) { lay(p, ['w...', 'ww..', 'www.', '.www'], { w: S(RR.fur, { b: 1, k: 2 }) }, 0, 4); p.set(0, 4, '#ffffff'); }
  const q = fin(p);
  if (T.wing) halo(q, '#a8d8ff', 0.18);
  return q;
}
const TOOL_PAINT = { pickaxe: toolPickaxe, sword: toolSword, hoe: toolHoe, can: toolCan, backpack: toolBackpack, lantern: toolLantern, boots: toolBoots };

// ============================================================================================
// Facilities (f:<key>:<level>)
// ============================================================================================
function facLift(lv) {
  const p = PC();
  const fr = [P.wood, P.wood, T_RAMP.iron, P.gold][lv];
  // headframe beams
  haft(p, 2, 15, 3, 2, fr, 0.8); haft(p, 13.6, 15, 12.6, 2, fr, 0.8);
  mask(p, (x, y) => y >= 1 && y < 3 && x > 1 && x < 15, S(fr, { b: 1, k: 2.4 }));
  // wheel
  p.ring(8, 2.4, 1.6, lv === 0 ? RR.iron[2] : RR.iron[4]); p.set(8, 2, RR.iron[1]);
  // cable
  if (lv === 0) { p.vline(8, 4, 6, RR.straw[3]); p.set(9, 7, RR.straw[3]); p.set(9, 8, RR.straw[2]); }
  else p.vline(8, 4, 6, lv >= 2 ? RR.iron[4] : RR.straw[3]);
  // cage
  const cg = lv === 0 ? P.wood : lv === 1 ? P.wood : lv === 2 ? T_RAMP.iron : T_RAMP.iron;
  const q = PC();
  lay(q, ['cccccccc', 'c.c..c.c', 'c.c..c.c', 'c.c..c.c', 'cccccccc', 'cccccccc'], { c: S(cg, { b: 1, k: 2.4 }) }, 4, 7);
  if (lv === 0) { const r = q; for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) { const v = r.get(x, y); if (v >>> 24) { p.set(x + (y > 10 ? 1 : 0), y + (x > 8 ? 1 : 0), v); } } p.set(6, 9, RR.wood[1]); }
  else p.draw(q);
  if (lv === 3) { p.set(5, 8, '#ff9a3a'); p.set(10, 8, '#ff9a3a'); p.set(7, 12, '#ffe58a'); p.set(8, 12, '#ffe58a'); }
  if (lv >= 2) for (const [x, y] of [[4, 7], [11, 7], [4, 12], [11, 12]]) p.set(x, y, RR.brass[4]);
  const o = fin(p);
  if (lv === 3) halo(o, '#ffb060', 0.14);
  return o;
}
function facFurnace(lv) {
  const T = [
    { b: R.rock, t: R.rock },
    { b: R.rock, t: P.copper },
    { b: ['#1e1a24', '#2e2a36', '#46424e', '#625c68', '#827a84', '#a49ca2'], t: T_RAMP.iron },
    { b: ['#1e1a24', '#2e2a36', '#46424e', '#625c68', '#827a84', '#a49ca2'], t: P.gold, glow: true },
  ][lv];
  const p = PC();
  lay(p, ['cc', 'cc', 'cc'], { c: S(T.t, { b: 1, k: 2 }) }, lv === 0 ? 7 : 10, 0);
  mask(p, (x, y) => y > 3 && ((x - 8) / 6.6) ** 2 + ((y - 15) / 11.4) ** 2 <= 1 && y < 15.4, S(T.b, { b: 2, k: 2.4 }));
  // bricks
  for (let y = 4; y < 15; y++) for (let x = 1; x < 15; x++) if (p.opaque(x, y) && ((y % 3 === 0) || ((x + (Math.floor(y / 3) % 2) * 2) % 4 === 0 && y % 3 !== 0))) p.set(x, y, T.b[1]);
  // metal band (upgrades)
  if (lv >= 1) for (let x = 1; x < 15; x++) if (p.opaque(x, 6)) { p.set(x, 6, T.t[3]); p.set(x, 7, T.t[2]); }
  // mouth with fire
  const mouthW = 2 + lv * 0.4;
  for (let y = 9; y < 15; y++) for (let x = 0; x < 16; x++) { const d = ((x + .5 - 8) / mouthW) ** 2 + ((y + .5 - 15) / 5.4) ** 2; if (d <= 1) p.set(x, y, P.ember[clamp(Math.round(6 - d * 3.6 - (y < 11 ? 1 : 0)), 2, 6)]); }
  p.set(8, 13, '#fff8d0');
  if (lv >= 2) for (const [x, y] of [[3, 8], [12, 8]]) p.set(x, y, T.t[5]);
  if (lv === 3) { p.set(8, 5, '#6ae8e0'); p.set(7, 5, '#2a8a9a'); p.set(9, 5, '#2a8a9a'); }
  const q = fin(p); halo(q, lv === 3 ? '#ffb060' : '#ff8a3a', 0.08 + lv * 0.04);
  return q;
}
function facWorkshop(lv) {
  const p = PC();
  if (lv < 2) {
    // bench
    lay(p, ['tttttttttttttt', 'tttttttttttttt'], { t: S(P.wood, { b: 1, k: 2.6 }) }, 1, 8);
    lay(p, ['ll........ll', 'll........ll', 'll........ll', 'll........ll', 'll........ll'], { l: S(P.wood, { b: 1, k: 2.2 }) }, 2, 10);
    p.hline(3, 12, 12, P.wood[2]);
    // hammer on the bench
    haft(p, 4, 7, 9, 4.6, HANDLE.wood, 0.7);
    lay(p, ['hhh', 'hhh', '.h.'], { h: S(lv ? T_RAMP.iron : R.rock, { b: 1, k: 2.6 }) }, 9, 2);
    if (lv === 1) {
      // vise + measuring square
      lay(p, ['vvv', 'v.v', 'vvv'], { v: S(T_RAMP.iron, { b: 1, k: 2.4 }) }, 12, 5);
      p.set(13, 6, RR.brass[4]);
      p.line(3, 7, 3, 4, RR.brass[4]); p.line(3, 7, 6, 7, RR.brass[3]);
    } else { lay(p, ['pp', 'pp'], { p: S(P.wood, { b: 1, k: 2 }) }, 12, 6); }
  } else {
    // relic forge: anvil with glowing runes
    lay(p, ['aaaaaaaaaaaaa.', '.aaaaaaaaaaaaa', '...aaaaaaaa...', '....aaaaaa....', '....aaaaaa....', '...aaaaaaaa...', '..aaaaaaaaaa..'], { a: S(T_RAMP.eclipse.slice(0, 3).concat(T_RAMP.iron.slice(3)), { b: 1.4, k: 2.6 }) }, 1, 6);
    for (const [x, y] of [[6, 7], [8, 7], [10, 7], [7, 11], [8, 10]]) p.set(x, y, '#5affc8');
    p.set(8, 7, '#e0fff4');
    chunk(p, [[7, 5.6], [8.4, 2], [10, 5.6]], ORE_R.mythril_ore, { seed: 2, facets: 2, lo: 2, hi: 5, mid: 4 });
  }
  const q = fin(p);
  if (lv === 2) { halo(q, '#5affc8', 0.22); sparkle(q, 13, 2, '#c0fff0', 1, '#ffffff'); sparkle(q, 3, 3, '#c0fff0', 0, '#ffffff'); }
  return q;
}
function facHome(lv) {
  const p = PC();
  const wall = [['#2a2020', '#463632', '#645048', '#7e6a5c', '#9a8672', '#b8a48c'], RR.cream, RR.cream, RR.cream][lv];
  const roof = [['#2a1e1a', '#3e2c24', '#5a3e30', '#76523c', '#8e6a4c', '#a88462'], P.red, P.blue, P.red][lv];
  const wide = lv >= 2;
  const x0 = wide ? 1 : 3, w = wide ? 14 : 10;
  // walls
  mask(p, (x, y) => x >= x0 && x < x0 + w && y >= 8 && y < 15, S(wall, { b: 1.4, k: 2.4 }));
  if (lv === 3) mask(p, (x, y) => x >= 9 && x < 15 && y >= 4 && y < 9, S(wall, { b: 1.2, k: 2.2 }));
  // roof (gable)
  mask(p, (x, y) => { const cx = wide ? 6.5 : 8, hw = (wide ? 6.4 : 6.4) - 0; return y >= 2 && y < 9 && Math.abs(x - cx) <= (y - 2) * 1.0 + 0.6 && Math.abs(x - cx) <= hw; }, S(roof, { b: 1.4, k: 2.8 }));
  if (wide) mask(p, (x, y) => x >= 9 && x < 15.4 && y >= (lv === 3 ? 2 : 5) && y < (lv === 3 ? 5 : 8.6) + 0, S(roof, { b: 1, k: 2.4 }));
  // roof tile rows
  for (let y = 3; y < 9; y += 2) for (let x = 0; x < 16; x++) if (p.opaque(x, y) && p.idx && hash2(x, y, 4) < 1 && (x + y) % 3 === 0) p.set(x, y, roof[1]);
  // door + windows
  const dx = wide ? 5 : 7;
  p.rect(dx, 11, 2, 4, P.wood[2]); p.set(dx, 11, P.wood[3]); p.set(dx + 1, 13, RR.brass[4]);
  const wl = lv === 0 ? ['#1a1420', '#2a2030'] : ['#ffd070', '#ffe8a8'];
  for (const wx of (wide ? [2, 9, 12] : [4, 10])) { p.rect(wx, 10, 2, 2, wl[0]); p.set(wx, 10, wl[1]); }
  if (lv === 0) { p.set(6, 4, '#1a1420'); p.set(7, 5, '#1a1420'); p.set(9, 6, P.wood[1]); p.line(4, 13, 6, 12, '#4a3a30'); for (const [x, y] of [[3, 14], [12, 14], [13, 13]]) p.set(x, y, P.grass[4]); }
  if (lv === 3) { for (const [x, y, c] of [[1, 14, '#f0aebe'], [2, 14, P.leaf[4]], [13, 14, '#f4c25e'], [14, 14, P.leaf[4]], [4, 14, '#d9809a']]) p.set(x, y, c); p.set(6, 1, P.gold[4]); }
  // chimney
  if (lv >= 1) { p.rect(wide ? 3 : 10, 2, 1, 3, R.rock[3]); }
  const q = fin(p);
  if (lv === 3) sparkle(q, 14, 1, '#fff4c0', 1, '#ffffff');
  return q;
}
const FAC_PAINT = { lift: facLift, furnace: facFurnace, workshop: facWorkshop, home: facHome };

// ============================================================================================
// Registry
// ============================================================================================
const ITEM_PAINT = {
  stone: oreStone, coal: oreCoal, copper_ore: oreCopper, tin_ore: oreTin, zinc_ore: oreZinc, sulfur: oreSulfur,
  iron_ore: oreIron, silver_ore: oreSilver, gold_ore: oreGold, amber: gemAmber, garnet: gemGarnet, citrine: gemCitrine,
  ruby: gemRuby, sapphire: gemSapphire, emerald: gemEmerald, jade: gemJade, opal: gemOpal, diamond: gemDiamond,
  mythril_ore: oreMythril, starstone: oreStarstone, meteorite: oreMeteorite, eclipse_ore: oreEclipse,
  celestial_core: oreCelestial, heartstone: oreHeartstone,
  geode: () => geodeIcon(R.rock, RR.amethyst, false), star_geode: () => geodeIcon(R.slate, ['#0d0a1e', '#1d1640', '#35286a', '#5a3fa0', '#8f66d0', '#c9a6f2', '#f4e8ff'], true),
  fossil_leaf: fossilLeaf, fossil_shell: fossilShell, fossil_bone: fossilBone, relic_shard: relicShard, ancient_coin: ancientCoin,
  slime_gel: slimeGel, bat_wing: batWing, ember_core: emberCore, frost_shard: frostShard, void_essence: voidEssence,
  egg: itemEgg, milk: itemMilk, fertilizer: itemFertilizer, wild_berry: wildBerry, glowcap,
  rice_ball: foodRiceBall, baked_potato: foodBakedPotato, corn_soup: foodCornSoup, fried_rice: foodFriedRice, miner_stew: foodMinerStew,
  pumpkin_soup: foodPumpkinSoup, chili_omelet: foodChiliOmelet, glow_tea: foodGlowTea, strawberry_jam: foodJam,
  plank: matPlank, rope: matRope, sprinkler: () => sprinklerIcon(RR.brass, 3), iron_sprinkler: () => sprinklerIcon(T_RAMP.iron, 8),
  chest: itemChest, crystal_lamp: crystalLamp, blast_charge: blastCharge, stone_path: stonePath, garden_statue: gardenStatue,
  ore_sorter: oreSorter, auto_smelter: autoSmelter,
  mara_journal: maraJournal, lift_gear: liftGear, bridge_kit: bridgeKit, cold_gear: coldGear, pump_valve: pumpValve,
  star_chart: starChart, deep_key: deepKey, heartstone_shard: heartstoneShard, journal_page: journalPage,
};
for (const id in BAR_R) ITEM_PAINT[id] = () => bar(id);
for (const c in CROP_PAINT) { ITEM_PAINT[c] = CROP_PAINT[c]; ITEM_PAINT[c + '_seed'] = () => seedPacket(c); }

// Generic fallback so a newly added item never shows as a magenta box (category silhouette).
function fallbackIcon(id) {
  const it = ITEMS[id] || {}, seed = [...id].reduce((a, c) => a * 31 + c.charCodeAt(0) >>> 0, 7);
  const p = PC(), pal = [R.rock, P.copper, P.gold, RR.amethyst, P.leaf, P.ice][seed % 6];
  if (it.cat === 'food') { bowl(p, RR.bowl, P.autumn); steam(p); }
  else if (it.cat === 'seed' || it.cat === 'crop') ell(p, 8, 9, 5, 5, S(P.leaf));
  else chunk(p, SIL.lump, pal.length >= 6 ? pal : ramp6(pal), { seed: seed % 97, facets: 6 });
  return fin(p);
}

export function bakeItemIcons(add) {
  for (const id in ITEMS) add('i:' + id, (ITEM_PAINT[id] || (() => fallbackIcon(id)))());
  for (const k in TOOLS) { const f = TOOL_PAINT[k]; TOOLS[k].levels.forEach((_, lv) => add(`t:${k}:${lv}`, f ? f(lv) : fallbackIcon(k))); }
  for (const k in FACILITIES) { const f = FAC_PAINT[k]; FACILITIES[k].levels.forEach((_, lv) => add(`f:${k}:${lv}`, f ? f(lv) : fallbackIcon(k))); }
}
// Exposed for the UI art (glyphs reuse some item paintings at 16px).
export const ICON_PAINTERS = { item: id => (ITEM_PAINT[id] || (() => fallbackIcon(id)))(), tool: (k, lv) => TOOL_PAINT[k](lv), fac: (k, lv) => FAC_PAINT[k](lv) };
registerBaker('items', A => bakeItemIcons((n, p) => A.add(n, p, { ox: 8, oy: 8 })));
