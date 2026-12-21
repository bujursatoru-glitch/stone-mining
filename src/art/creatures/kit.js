// Creature painting kit (owner: ART creatures). Shared by pets/animals/monsters/bosses.
// Everything is painted in code onto PixelCanvas layers, then composited back-to-front with
// 1px separation lines (front part over back part), finished with a coloured outline (darkest tone
// of the neighbouring material) and baked trimmed into the 'creatures' atlas group.
//   Ramps are 5 tones [outline, shadow, base, light, highlight], hue-shifted (shadows -> violet,
//   highlights -> warm yellow) and registered so outlines/separations know each tone's material.
import { PixelCanvas, makeCanvas } from '../pixel.js';
import { pack, shade, mix } from '../color.js';
import { bayer } from '../noise.js';

export const DIRS = ['d', 'u', 's'];
export const MON_ANIMS = { idle: 4, move: 4, attack: 4, hurt: 2, die: 5 };
export const BOSS_ANIMS = { idle: 4, move: 6, slam: 8, sweep: 6, summon: 6, hurt: 2, die: 8, intro: 8, enrage: 4 };
export const CRIT_ANIMS = { idle: 4, walk: 4, sit: 2, sleep: 2, eat: 4, happy: 4 };
export const INK = '#1a1420';
export const WHITE = '#fff8ee';

// --- ramps ---------------------------------------------------------------------------------------
const OLM = new Map();   // packed tone -> packed outline tone
const SEPM = new Map();  // packed tone -> packed separation tone (one step darker, same material)
function regTone(c, ol, sep) { const k = pack(c); if (!OLM.has(k)) OLM.set(k, pack(ol)); if (!SEPM.has(k)) SEPM.set(k, pack(sep)); }
// Register an explicit ramp [ol, dk, base, lt, hi] (any length >= 3).
export function reg(r) {
  for (let i = 0; i < r.length; i++) regTone(r[i], r[0], r[Math.max(0, Math.min(i - 1, 1))]);
  return r;
}
// Build + register a hue-shifted 5-tone ramp around a base colour.
export function ramp5(base, { ol = null, k = 1, hi = null, dk = null, lt = null } = {}) {
  return reg([ol || shade(base, -0.82 * k), dk || shade(base, -0.4 * k), base, lt || shade(base, 0.26 * k), hi || shade(base, 0.52 * k)]);
}
// Emissive ramp: outline stays dark, tones climb to near-white hot core.
export function glowRamp(dark, mid, hot) { return reg([shade(dark, -0.45), dark, mid, mix(mid, hot, 0.55), hot]); }
export const olOf = c => OLM.get(pack(c)) ?? pack(mix(hexOf(pack(c)), INK, 0.74));
export const sepOf = v => SEPM.get(v) ?? OLM.get(v) ?? v;
export function hexOf(v) { return '#' + [v & 255, (v >>> 8) & 255, (v >>> 16) & 255].map(x => x.toString(16).padStart(2, '0')).join(''); }

// --- scratch buffers / bounds (bake-time hot paths: avoid per-call allocations) --------------------
const bufs = new Map();
export function scratchCopy(src) { let b = bufs.get(src.length); if (!b) { b = new Uint32Array(src.length); bufs.set(src.length, b); } b.set(src); return b; }
const BB = [0, 0, 0, 0];
// opaque bounds of a pixel array -> BB [x0, y0, x1, y1] (inclusive) or null
export function bounds(d, W, H) {
  let x0 = W, y0 = H, x1 = -1, y1 = -1;
  for (let y = 0; y < H; y++) { const r = y * W; for (let x = 0; x < W; x++) if (d[r + x] >>> 24) { if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; y1 = y; } }
  if (x1 < 0) return null; BB[0] = x0; BB[1] = y0; BB[2] = x1; BB[3] = y1; return BB;
}

// --- layers ---------------------------------------------------------------------------------------
const pool = [];
export function layer(w, h) {
  for (let i = 0; i < pool.length; i++) { const l = pool[i]; if (!l.busy && l.w === w && l.h === h) { l.busy = true; l.data.fill(0); return l; } }
  const l = new PixelCanvas(w, h); l.busy = true; if (pool.length < 24) pool.push(l); return l;
}
export function drop(l) { l.busy = false; }
// Composite src over dst. sep: draw a 1px separation line on dst pixels bordering src (front over back).
// sepMode 'dk' (one tone darker) | 'ol' (outline tone) | 0 (none). Releases src when it is a pooled layer.
export function put(dst, src, sepMode = 'dk', alpha = 1) {
  const W = dst.w, H = dst.h, s = src.data, d = dst.data;
  const bb = bounds(s, W, H);
  if (!bb) { if (src.busy !== undefined) drop(src); return dst; }
  const x0 = Math.max(0, bb[0] - 1), y0 = Math.max(0, bb[1] - 1), x1 = Math.min(W - 1, bb[2] + 1), y1 = Math.min(H - 1, bb[3] + 1);
  if (sepMode) {
    for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
      const i = y * W + x; if (s[i] >>> 24) continue; const dv = d[i]; if (!(dv >>> 24)) continue;
      if ((x > 0 && s[i - 1] >>> 24) || (x < W - 1 && s[i + 1] >>> 24) || (y > 0 && s[i - W] >>> 24) || (y < H - 1 && s[i + W] >>> 24)) {
        d[i] = sepMode === 'ol' ? (OLM.get(dv) ?? dv) : sepOf(dv);
      }
    }
  }
  for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
    const i = y * W + x, v = s[i]; const a = v >>> 24; if (!a) continue;
    if (a === 255 && alpha >= 1) d[i] = v; else dst.blend(x, y, v, alpha);
  }
  if (src.busy !== undefined) drop(src);
  return dst;
}
// Final coloured outline around the whole silhouette (darkest tone of the neighbouring material).
// Hand-rolled (no closures / per-pixel arrays): this runs for every baked frame.
function olFallback(n) { const v = pack(mix(hexOf(n), INK, 0.74)); OLM.set(n, v); return v; }
export function outline(p, override = null) {
  const W = p.w, H = p.h, d = p.data, src = scratchCopy(d);
  const bb = bounds(src, W, H); if (!bb) return p;
  const X0 = Math.max(0, bb[0] - 1), Y0 = Math.max(0, bb[1] - 1), X1 = Math.min(W - 1, bb[2] + 1), Y1 = Math.min(H - 1, bb[3] + 1);
  for (let y = Y0; y <= Y1; y++) for (let x = X0; x <= X1; x++) {
    const i = y * W + x; if (src[i] >>> 24) continue;
    let n;
    if (x < W - 1 && src[i + 1] >>> 24) n = src[i + 1];
    else if (x > 0 && src[i - 1] >>> 24) n = src[i - 1];
    else if (y < H - 1 && src[i + W] >>> 24) n = src[i + W];
    else if (y > 0 && src[i - W] >>> 24) n = src[i - W];
    else continue;
    d[i] = override ? pack(override(n)) : (OLM.get(n) ?? olFallback(n));
  }
  return p;
}
// Outline only the inner silhouette holes / nothing else: helper to darken pixels of colour a next to colour b.

// --- shading ----------------------------------------------------------------------------------------
// Light from top-left, slightly toward the viewer.
const LX = -0.5, LY = -0.66, LZ = 0.56;
// Shaded ellipsoid. R = ramp [ol, dk, base, lt, hi]. Options:
//  hi/lt/dk thresholds, rim (reflected light along the lower-right edge), spec (specular pixel),
//  clip(x,y)->bool to skip pixels, flat (0..1: flatten the lighting toward base), ao (darken bottom band).
const PK = new WeakMap();
const pk = R => { let a = PK.get(R); if (!a) { a = R.map(c => pack(c)); PK.set(R, a); } return a; };
export function ball(p, cx, cy, rx, ry, R0, o = {}) {
  const R = pk(R0);
  const hiT = o.hiT ?? 0.8, ltT = o.ltT ?? 0.42, dkT = o.dkT ?? -0.08, rim = o.rim ?? false, ao = o.ao ?? 0;
  const x0 = Math.floor(cx - rx - 1), x1 = Math.ceil(cx + rx + 1), y0 = Math.floor(cy - ry - 1), y1 = Math.ceil(cy + ry + 1);
  for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
    const nx = (x + 0.5 - cx) / rx, ny = (y + 0.5 - cy) / ry, d = nx * nx + ny * ny;
    if (d > 1) continue;
    if (o.clip && o.clip(x, y)) continue;
    const nz = Math.sqrt(1 - d);
    let I = nx * LX + ny * LY + nz * LZ; if (o.flat) I = I * (1 - o.flat) + 0.2 * o.flat;
    let t = I > hiT ? 4 : I > ltT ? 3 : I > dkT ? 2 : 1;
    if (ao && ny > 1 - ao && t > 1) t = Math.max(1, t - 1);
    if (rim && d > 0.74 && nx * 0.6 + ny * 0.8 > 0.62 && t === 1) t = 2;
    p.set(x, y, R[t]);
  }
  if (o.spec) { const sx = Math.round(cx - rx * 0.42 - 0.5), sy = Math.round(cy - ry * 0.52 - 0.5); p.set(sx, sy, R[4]); if (o.spec > 1) { p.set(sx + 1, sy, R[4]); p.set(sx, sy + 1, R[4]); } }
  return p;
}
// Flat ellipse in one tone (masks, markings).
export function oval(p, cx, cy, rx, ry, c, clip = null) {
  for (let y = Math.floor(cy - ry - 1); y <= Math.ceil(cy + ry + 1); y++) for (let x = Math.floor(cx - rx - 1); x <= Math.ceil(cx + rx + 1); x++) {
    const nx = (x + 0.5 - cx) / rx, ny = (y + 0.5 - cy) / ry; if (nx * nx + ny * ny > 1) continue;
    if (clip && clip(x, y)) continue; p.set(x, y, c);
  }
  return p;
}
// Bevel-shade an arbitrary silhouette already filled with R[2] on layer L (faceted rock / plates):
// top-left facing edges get light (+highlight at convex corners), bottom-right edges shadow.
export function bevel(L, R0, { depth = 1, hi = true, dark = 1 } = {}) {
  const R = pk(R0), W = L.w, H = L.h, d = L.data, src = scratchCopy(d);
  const bb = bounds(src, W, H); if (!bb) return L;
  const op = (x, y) => x >= 0 && y >= 0 && x < W && y < H && (src[y * W + x] >>> 24) > 0;
  for (let y = bb[1]; y <= bb[3]; y++) for (let x = bb[0]; x <= bb[2]; x++) {
    const i = y * W + x; if (!(src[i] >>> 24)) continue;
    let tl = 0, br = 0;
    for (let k = 1; k <= depth; k++) {
      const w = depth - k + 1;
      if (tl < w && (x - k < 0 || !(src[i - k] >>> 24) || y - k < 0 || !(src[i - k * W] >>> 24))) tl = w;
      if (br < w && (x + k >= W || !(src[i + k] >>> 24) || y + k >= H || !(src[i + k * W] >>> 24))) br = w;
    }
    if (br && br >= tl) d[i] = R[dark];
    else if (tl) d[i] = hi && !op(x - 1, y) && !op(x, y - 1) ? R[4] : R[3];
  }
  return L;
}
// Fill a polygon on L then bevel it.
export function slab(L, pts, R, o) { L.poly(pts, R[2]); return bevel(L, R, o); }
// Thick line (limb) with a light top edge and dark bottom edge.
export function limb(p, x0, y0, x1, y1, w, R, { tone = 2 } = {}) {
  const pts = new PixelCanvas(1, 1).line(x0, y0, x1, y1);
  const r = (w - 1) / 2;
  for (const [x, y] of pts) for (let j = -Math.floor(r); j <= Math.ceil(r); j++) for (let i = -Math.floor(r); i <= Math.ceil(r); i++) {
    if (i * i + j * j > r * r + 0.6) continue; p.set(x + i, y + j, R[tone]);
  }
  return p;
}
// Recolour pixels of a layer by vertical gradient bands (e.g. glowing underside).
export function tint(p, fn) { for (let y = 0; y < p.h; y++) for (let x = 0; x < p.w; x++) { const v = p.data[y * p.w + x]; if (!(v >>> 24)) continue; const c = fn(x, y, v); if (c != null) p.data[y * p.w + x] = pack(c); } return p; }
// Glow dots (emissive): centre hot, 4-neighbour halo blended.
export function glowDot(p, x, y, hot, halo, a = 0.55) {
  p.set(x, y, hot);
  for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) p.blend(x + dx, y + dy, halo, a);
  return p;
}
export const lerp = (a, b, t) => a + (b - a) * t;
export const h2 = (x, y, s = 0) => { let h = (x * 374761393 + y * 668265263 + s * 2246822519) | 0; h = Math.imul(h ^ (h >>> 13), 1274126177); return ((h ^ (h >>> 16)) >>> 0) / 4294967296; };
export { bayer, shade, mix, pack };

// --- anime eyes ------------------------------------------------------------------------------------
// kind: 'open' (2x3 with glint), 'small' (1x2), 'blink' (line), 'happy' (^), 'shut' (>< hurt), 'sleep' (u)
export function eye(p, x, y, kind, iris = INK, { w = 2, h = 3, glint = WHITE, lid = null, flip = false } = {}) {
  switch (kind) {
    case 'open':
      p.rect(x, y, w, h, iris); if (h > 2 && w > 1) p.set(x + (flip ? 0 : w - 1), y + h - 1, mix(iris, '#ffffff', 0.25));
      p.set(x + (flip ? w - 1 : 0), y, glint); if (lid) p.hline(x, x + w - 1, y - 1, lid);
      break;
    case 'small': p.rect(x, y, 1, 2, iris); p.set(x, y, glint); break;
    case 'dot': p.set(x, y, iris); break;
    case 'blink': p.hline(x, x + w - 1, y + h - 1, iris); break;
    case 'happy': p.set(x, y + 1, iris); if (w > 1) { p.set(x + w - 1, y + 1, iris); p.hline(x, x + w - 1, y, iris); p.set(x, y + 1, iris); } break;
    case 'sleep': p.hline(x, x + w - 1, y + h - 1, iris); if (w > 1) { p.set(x - 0, y + h - 2, iris); p.set(x + w - 1, y + h - 2, iris); p.clear(x, y + h - 2, 0, 0); } break;
    case 'shut': p.set(x, y, iris); p.set(x + 1, y + 1, iris); p.set(x, y + 2, iris); break;
    case 'shutL': p.set(x + 1, y, iris); p.set(x, y + 1, iris); p.set(x + 1, y + 2, iris); break;
  }
  return p;
}

// --- die effects -------------------------------------------------------------------------------------
// Build a dissolve frame from a base pose (PixelCanvas) at progress k (0..1).
//  'crumble': pixels drop & pile into rubble at the feet line; 'melt': squash into a puddle;
//  'fade': pixels scatter upward into motes and thin out; 'burst': flash white then scatter outward.
// flashC: colour flashed over the body in early frames (death flash).
export function dissolve(base, k, mode, { feet = base.h - 2, flashC = null, mote = null, seed = 1, cx = base.w / 2 } = {}) {
  const W = base.w, H = base.h, out = new PixelCanvas(W, H), s = base.data;
  if (mode === 'melt') {
    const sq = 1 - k * 0.82, wid = 1 + k * 0.5;
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
      const sy = Math.round(feet - (feet - y) / sq), sx = Math.round(cx + (x - cx) / wid);
      if (sy < 0 || sy >= H || sx < 0 || sx >= W) continue; const v = s[sy * W + sx]; if (!(v >>> 24)) continue;
      if (h2(x, y, seed) < k * 0.55 && y < feet - 1) continue;
      out.data[y * W + x] = v;
    }
  } else {
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
      const v = s[y * W + x]; if (!(v >>> 24)) continue;
      const r = h2(x, y, seed), r2 = h2(y, x, seed + 7);
      if (mode === 'crumble') {
        const hgt = (feet - y) / Math.max(1, feet);           // 0 at feet .. 1 at top
        const fall = Math.max(0, k * 1.35 - (1 - hgt) * 0.55 - r * 0.35);
        if (fall <= 0) { out.data[y * W + x] = v; continue; }
        if (r2 < k * 0.55) continue;                            // some pixels turn to dust
        const ny = Math.min(feet - Math.floor(r * 2 * (1 - k * 0.6)), y + Math.round(fall * (feet - y + 2)));
        const nx = x + Math.round((x - cx) * fall * 0.35 + (r2 - 0.5) * 2 * fall);
        out.set(nx, ny, v);
      } else if (mode === 'fade') {
        if (r < k * 0.95) { if (r2 < 0.18 && mote) out.set(x + Math.round((r2 - 0.09) * 40 * k), y - Math.round(k * 10 * (0.4 + r)), mote); continue; }
        out.data[y * W + x] = v;
      } else if (mode === 'burst') {
        const dx = x - cx, dy = y - (feet - 6), m = k * (0.5 + r);
        if (r2 < k * 0.9) continue;
        out.set(Math.round(x + dx * m * 0.8), Math.round(y + dy * m * 0.8 - k * 3), v);
      }
    }
  }
  if (flashC && k <= 0.45) tint(out, (x, y) => (h2(x, y, seed + 3) < 0.55 - k ? flashC : null));
  return out;
}

// --- baking ------------------------------------------------------------------------------------------
// Trim a frame to its opaque bounds and add it to the atlas with the anchor adjusted.
const scratch = new Map();
function scratchCanvas(w, h) {
  const key = w * 4096 + h; let c = scratch.get(key);
  if (!c) { c = makeCanvas(w, h); scratch.set(key, c); }
  return c;
}
export function bake(A, name, p, ox, oy) {
  let b = p.bounds();
  if (!b) b = { x: ox, y: oy, w: 1, h: 1 };
  const c = scratchCanvas(b.w, b.h), ctx = c.getContext('2d');
  const img = ctx.createImageData(b.w, b.h), u = new Uint32Array(img.data.buffer);
  for (let y = 0; y < b.h; y++) u.set(p.data.subarray((b.y + y) * p.w + b.x, (b.y + y) * p.w + b.x + b.w), y * b.w);
  ctx.putImageData(img, 0, 0);
  A.add(name, c, { ox: ox - b.x, oy: oy - b.y });
}
export function bakeDone() { scratch.clear(); }
