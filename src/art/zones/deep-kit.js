// Shared painting kit for the deep zones: Emberdeep (volcanic mine camp), The Vein Below
// (ancient underground city) and Starfall (meteor crater highlands).
// Owned by the emberdeep/veinbelow/starfall art area; imported by
// tiles/{emberdeep,veinbelow,starfall}.js and zones/{emberdeep,veinbelow,starfall}.js.
//
// Conventions: top-left light, coloured outlines (darkest ramp tone, lit side one step lighter),
// 4-6 tone hue-shifted ramps ([0] = outline ... [n] = brightest), translucent violet contact
// shadows. Everything is pure and deterministic (hash2 / mulberry32): bakes are identical on
// every device. Tile painters are seamless on 16x16 (fbm period 16, wrapped sets).
import { PixelCanvas } from '../pixel.js';
import { fbm } from '../noise.js';
import { hash2, mulberry32 } from '../../core/rng.js';

export const T = 16;
export const TAU = Math.PI * 2;

// --- seamless tile helpers ----------------------------------------------------------------
/** Seamless fbm on a 16px period. */
export const field = (x, y, seed, scale = 4, octaves = 2) => fbm(x, y, { seed, scale, octaves, period: T });
/** Hash jitter centred on 0 (breaks tone contours without a dither grid). */
export const jit = (x, y, s, a) => (hash2(x & 15, y & 15, s) - 0.5) * a;
/** cols[i] for the first stop with t < stops[i] (last colour otherwise). */
export const tone = (t, stops, cols) => { for (let i = 0; i < stops.length; i++) if (t < stops[i]) return cols[i]; return cols[cols.length - 1]; };
/** Up to n points inside [m, T-1-m] with a minimum manhattan distance; deterministic. */
export function scatter(n, seed, minD = 3, m = 1, tries = 60) {
  const pts = [];
  for (let i = 0; i < tries && pts.length < n; i++) {
    const x = m + Math.floor(hash2(i, seed, 701) * (T - 2 * m)), y = m + Math.floor(hash2(seed, i, 702) * (T - 2 * m));
    if (pts.every(q => Math.abs(q[0] - x) + Math.abs(q[1] - y) >= minD)) pts.push([x, y, hash2(x, y, seed + 703)]);
  }
  return pts;
}
/** n weighted variant entries {w, paint} calling fn(p, v). */
export const variants = (ws, fn) => ws.map(w => ({ w, paint: (p, { v }) => fn(p, v) }));

/** Seamless-in-x (optionally y) Voronoi cells. pts: [[x, y, weight]] -> {own, edge}. */
export function cells(pts, h = T, wrapY = true, sy = 1.15) {
  const own = new Int8Array(T * h), edge = new Float32Array(T * h);
  for (let y = 0; y < h; y++) for (let x = 0; x < T; x++) {
    let d1 = 1e9, d2 = 1e9, o = 0;
    for (let id = 0; id < pts.length; id++) {
      const [px, py, w = 1] = pts[id];
      let dx = Math.abs(x + 0.5 - px), dy = Math.abs(y + 0.5 - py); dx = Math.min(dx, T - dx); if (wrapY) dy = Math.min(dy, h - dy);
      const d = Math.hypot(dx, dy * sy) / w;
      if (d < d1) { d2 = d1; d1 = d; o = id; } else if (d < d2) d2 = d;
    }
    own[y * T + x] = o; edge[y * T + x] = d2 - d1;
  }
  return { own, edge };
}
/** Domed stones from Voronoi cells: lit top-left rim, shaded lower-right, joints from joint(x,y).
 *  pals: [[dark, base, hi, light], ...] picked per cell. Returns the joint test J(x,y). */
export function stonePaint(p, pts, pals, joint, { h = T, y0 = 0, wrapY = true, gap = 0.55, seed = 915, sy = 1.15 } = {}) {
  const { own, edge } = cells(pts, h, wrapY, sy);
  const J = (x, y) => y < 0 || y >= h ? !wrapY : edge[y * T + (x & 15)] < gap;
  for (let y = 0; y < h; y++) for (let x = 0; x < T; x++) {
    if (J(x, y)) { const c = joint(x, y); if (c) p.set(x, y0 + y, c); continue; }
    const o = own[y * T + x], pal = pals[Math.floor(hash2(o, pts.length, seed) * pals.length)];
    let dx = x + 0.5 - pts[o][0], dy = y + 0.5 - pts[o][1]; if (dx > 8) dx -= 16; if (dx < -8) dx += 16;
    const br = J(x + 1, y) || J(x, y + 1), tl = J(x - 1, y) || J(x, y - 1), dome = -(dx + dy * 1.2) / 6;
    p.set(x, y0 + y, br && !tl ? pal[0] : tl && !br ? pal[3] : dome > 0.32 ? pal[2] : dome < -0.42 ? pal[0] : pal[1]);
  }
  return J;
}
/** Feature points for a wall-face Voronoi (outer points shared by all variants, middle per variant). */
export function facePts(v, seed, h, cols = 3, rows = 2) {
  const pts = [];
  for (let i = 0; i < cols; i++) for (let j = 0; j < rows; j++) {
    const s = i === 1 ? seed + v * 13 : seed;
    pts.push([(i + 0.2 + 0.6 * hash2(i, j, s)) * (16 / cols) + (j % 2 ? 2.6 : 0), (j + 0.25 + 0.5 * hash2(j, i, s + 1)) * (h / rows), 0.8 + 0.45 * hash2(i, j, s + 2)]);
  }
  return pts;
}

// --- sprite helpers ---------------------------------------------------------------------
export const opq = (p, x, y) => x >= 0 && y >= 0 && x < p.w && y < p.h && (p.data[y * p.w + x] >>> 24) === 255;
/** Coloured outline around fully opaque pixels: lit (top-left) side gets `lit`, the rest `dark`. */
export function outline(p, dark, lit = dark) {
  const src = p.clone();
  for (let y = 0; y < p.h; y++) for (let x = 0; x < p.w; x++) {
    if (opq(src, x, y)) continue;
    const r = opq(src, x + 1, y), b = opq(src, x, y + 1), l = opq(src, x - 1, y), t = opq(src, x, y - 1);
    if (!(r || b || l || t)) continue;
    p.set(x, y, (r || b) && !(l || t) ? lit : dark);
  }
  return p;
}
export const SHADOW = '#1a10284c', SHADOW_IN = '#1a102878';
/** Hard-edged two-step contact shadow (violet, translucent), only on empty pixels. */
export function groundShadow(p, cx, cy, rx, ry, outer = SHADOW, inner = SHADOW_IN) {
  for (let y = Math.floor(cy - ry); y <= Math.ceil(cy + ry); y++) for (let x = Math.floor(cx - rx); x <= Math.ceil(cx + rx); x++) {
    const d = ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2;
    if (d <= 1 && !opq(p, x, y)) p.set(x, y, d < 0.45 ? inner : outer);
  }
}
/** Iterate the pixels of a filled ellipse: fn(x, y, dx, dy, d2). */
export function eachEllipse(cx, cy, rx, ry, fn) {
  for (let y = Math.floor(cy - ry - 1); y <= Math.ceil(cy + ry + 1); y++) for (let x = Math.floor(cx - rx - 1); x <= Math.ceil(cx + rx + 1); x++) {
    const dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry; const d = dx * dx + dy * dy;
    if (d <= 1) fn(x, y, dx, dy, d);
  }
}
export const layer = p => new PixelCanvas(p.w, p.h);

/** Faceted boulder: a bumpy ellipse (flattened at the base) flat-shaded per Voronoi facet.
 *  R = [outline, dark, shade, base, hi, light]. Returns a mask test m(x, y). */
export function boulder(p, cx, cy, rx, ry, R, { seed = 1, bump = 0.14, facets = 7, base = 0.55, tilt = 0.55, outlined = true, floor = null } = {}) {
  const rnd = mulberry32(seed * 7919 + 3), F = [];
  for (let i = 0; i < facets; i++) F.push([cx + (rnd() * 2 - 1) * rx * 0.9, cy + (rnd() * 2 - 1) * ry * 0.9, (rnd() - 0.5) * tilt, (rnd() - 0.5) * tilt]);
  const ph = rnd() * TAU, ph2 = rnd() * TAU, lay = layer(p);
  const by = floor ?? (cy + ry * base);
  for (let y = Math.floor(cy - ry - 2); y <= Math.ceil(by); y++) for (let x = Math.floor(cx - rx - 2); x <= Math.ceil(cx + rx + 2); x++) {
    const dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry, a = Math.atan2(dy, dx);
    const er = 1 + bump * (Math.sin(a * 5 + ph) * 0.6 + Math.sin(a * 9 + ph2) * 0.4);
    const d = Math.hypot(dx, dy); if (d > er) continue;
    let fi = 0, fd = 1e9; for (let i = 0; i < F.length; i++) { const q = (x - F[i][0]) ** 2 + (y - F[i][1]) ** 2; if (q < fd) { fd = q; fi = i; } }
    const q = Math.min(1, d / er), nz = Math.sqrt(Math.max(0, 1 - q * q));
    const nx = dx / er + F[fi][2], ny = dy / er + F[fi][3];
    const L = -0.55 * nx - 0.65 * ny + 0.5 * nz + (hash2(x, y, seed) - 0.5) * 0.08;
    const i = L < -0.25 ? 1 : L < 0.08 ? 2 : L < 0.36 ? 3 : L < 0.6 ? 4 : 5;
    lay.set(x, y, R[i]);
  }
  // facet ridges: a lighter pixel where a facet meets a darker one on its lower-right
  for (let y = 0; y < lay.h; y++) for (let x = 0; x < lay.w; x++) {
    if (!opq(lay, x, y)) continue;
    const yb = y >= by - 1;
    if (yb) lay.set(x, y, R[1]);                                       // base row in shade
  }
  if (outlined) outline(lay, R[0], R[1]);
  p.draw(lay);
  return (x, y) => opq(lay, x, y);
}

/** Crystal shard: pointed prism from base (x, by) to the tip, lit left facet, ridge, dark right.
 *  C = [outline, dark, mid, base, hi, light, white]. */
export function shard(p, x, by, h, w, lean, C, { ridge = true } = {}) {
  const tx = x + lean, ty = by - h, sh = Math.max(1, Math.round(w * 0.9));
  const L = [[x - w, by], [x - w + lean * 0.7, ty + sh + 1], [tx, ty], [x + 0.5, by]];
  const Rt = [[x + 0.5, by], [tx, ty], [x + w + 1 + lean * 0.7, ty + sh + 1], [x + w + 1, by]];
  p.poly(L, C[4]); p.poly(Rt, C[2]);
  // shading down each facet: lighter toward the tip, darker at the base
  for (let yy = Math.floor(ty); yy <= by; yy++) for (let xx = Math.floor(x - w - 2); xx <= Math.ceil(x + w + 2 + Math.abs(lean)); xx++) {
    const c = p.get(xx, yy); if (!c) continue;
    const t = (by - yy) / Math.max(1, h);
    if (c === pk(C[4]) && t < 0.25) p.set(xx, yy, C[3]);
    else if (c === pk(C[2]) && t < 0.3) p.set(xx, yy, C[1]);
  }
  if (ridge) for (const [lx, ly] of p.line(Math.round(x), by - 1, Math.round(tx), Math.round(ty) + 1, null)) { p.set(lx, ly, C[5]); }
  p.set(Math.round(tx), Math.round(ty), C[6]); p.set(Math.round(tx) - 1, Math.round(ty) + 1, C[5]);
}
const pkCache = new Map();
function pk(c) { let v = pkCache.get(c); if (v === undefined) { const t = new PixelCanvas(1, 1); t.set(0, 0, c); v = t.data[0]; pkCache.set(c, v); } return v; }
export { pk };

/** 4-point twinkle star (size 1..3) at (x, y). */
export function twinkle(p, x, y, c, s = 1, core = c) {
  p.set(x, y, core);
  for (let k = 1; k <= s; k++) { p.set(x - k, y, c); p.set(x + k, y, c); p.set(x, y - k, c); p.set(x, y + k, c); }
}
/** Flame tongue (frame f of 4): teardrop with flickering tip; F = [dark, red, orange, yellow, white]. */
export function flame(p, cx, by, h, hw, f, F, seed = 1) {
  const sw = [0, 1, 0, -1][f & 3], sw2 = [1, 0, -1, 0][f & 3];
  for (let y = by - h - 2; y <= by; y++) for (let x = cx - hw - 2; x <= cx + hw + 2; x++) {
    const t = (by - y) / h;                                   // 0 base .. 1 tip
    const w = hw * (t < 0.35 ? 0.75 + t * 0.7 : Math.max(0, 1 - (t - 0.35) / 0.68)) + 0.35;
    const off = sw * t * t * 1.6 + Math.sin(t * 5 + f * 1.7 + seed) * 0.5 * t;
    const dx = x + 0.5 - (cx + 0.5 + off), n = Math.abs(dx) / Math.max(0.01, w);
    if (n > 1 || t > 1.05) continue;
    const flick = hash2(x, y + f * 7, seed) * 0.25;
    const k = (1 - n) * (1 - t * 0.85) + flick + (sw2 * 0.03);
    p.set(x, y, k > 0.78 ? F[4] : k > 0.55 ? F[3] : k > 0.32 ? F[2] : k > 0.12 ? F[1] : F[0]);
  }
}

/** Bake prop sprites (variants x frames) for ids from ART: { id: [paint(p, v, f), w, h, ox, oy] }. */
export function bakeProps(A, DEFS, ART, ids = Object.keys(ART)) {
  for (const id of ids) {
    const d = DEFS[id]; if (!d || !ART[id]) continue;
    const [paint, w, h, ox, oy] = ART[id], nv = d.variants || 1, nf = d.anim ? d.anim.frames : 0;
    for (let v = 0; v < nv; v++) {
      const name = 'p:' + id + (nv > 1 ? ':' + v : '');
      if (!nf) { const p = new PixelCanvas(w, h); paint(p, v, 0); A.add(name, p, { ox, oy }); }
      else for (let f = 0; f < nf; f++) { const p = new PixelCanvas(w, h); paint(p, v, f); A.add(name + '.f' + f, p, { ox, oy }); }
    }
  }
}
/** Split an ART table into several bakers so the loader can yield between them. */
export function registerSplit(registerBaker, group, DEFS, ART, parts = 3) {
  const ids = Object.keys(ART), n = Math.ceil(ids.length / parts);
  for (let i = 0; i < parts; i++) { const s = ids.slice(i * n, (i + 1) * n); if (s.length) registerBaker(group, A => bakeProps(A, DEFS, ART, s)); }
}
export { PixelCanvas, hash2, mulberry32 };
