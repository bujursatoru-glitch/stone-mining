// Shared painting kit for the Mosslight Woods + Verdant Hollow art modules
// (owned by the mosslight/verdant art area; tiles/{mosslight,verdant}.js and
// zones/{mosslight,verdant}.js import from here).
//
// Conventions: top-left light, coloured outlines (darkest ramp tone, lit side one step
// lighter), 4-6 tone hue-shifted ramps ([0] = outline ... [n] = brightest), translucent
// violet contact shadows, foliage built from shaded puff clusters. Everything is pure and
// deterministic (hash2 / mulberry32), so bakes are identical on every device.
import { PixelCanvas } from '../pixel.js';
import { fbm } from '../noise.js';
import { hash2, mulberry32 } from '../../core/rng.js';

export const T = 16;
export const TAU = Math.PI * 2;
export const SWAY = [0, 1, 0, -1];

// --- seamless tile helpers --------------------------------------------------------------
/** Seamless fbm on a 16px period. */
export const field = (x, y, seed, scale = 4, octaves = 2) => fbm(x, y, { seed, scale, octaves, period: T });
/** Hash jitter centred on 0 (breaks tone contours without a dither grid). */
export const jit = (x, y, s, a) => (hash2(x & 15, y & 15, s) - 0.5) * a;
/** Pick cols[i] for the first stop t < stops[i] (last colour otherwise). */
export const tone = (t, stops, cols) => { for (let i = 0; i < stops.length; i++) if (t < stops[i]) return cols[i]; return cols[cols.length - 1]; };
/** Scatter up to n points inside [m, T-1-m] keeping a minimum manhattan distance; deterministic. */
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
export function cells(pts, h = T, wrapY = true) {
  const own = new Int8Array(T * h), edge = new Float32Array(T * h);
  for (let y = 0; y < h; y++) for (let x = 0; x < T; x++) {
    let d1 = 1e9, d2 = 1e9, o = 0;
    pts.forEach(([px, py, w = 1], id) => {
      let dx = Math.abs(x + 0.5 - px), dy = Math.abs(y + 0.5 - py); dx = Math.min(dx, T - dx); if (wrapY) dy = Math.min(dy, h - dy);
      const d = Math.hypot(dx, dy * 1.15) / w;
      if (d < d1) { d2 = d1; d1 = d; o = id; } else if (d < d2) d2 = d;
    });
    own[y * T + x] = o; edge[y * T + x] = d2 - d1;
  }
  return { own, edge };
}
/** Domed stones from Voronoi cells: lit top-left rim, shaded lower-right, joints from joint(x,y).
 *  pals: [[dark, base, hi, light], ...] picked per cell. Returns the joint test J(x,y). */
export function stonePaint(p, pts, pals, joint, { h = T, y0 = 0, wrapY = true, gap = 0.55, seed = 915 } = {}) {
  const { own, edge } = cells(pts, h, wrapY);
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
/** Rows of boulders [y0, y0+h) seamless in x; outer points shared, the middle column per variant. */
export function boulderRows(p, v, y0, h, pals, joint, { seed = 137, gap = 0.9, cols = 3, rows = 2 } = {}) {
  const pts = [];
  for (let i = 0; i < cols; i++) for (let j = 0; j < rows; j++) {
    const s = i === 1 ? seed + v * 13 : seed;
    pts.push([(i + 0.2 + 0.6 * hash2(i, j, s)) * (16 / cols) + (j % 2 ? 2.6 : 0), (j + 0.25 + 0.5 * hash2(j, i, s + 1)) * (h / rows), 0.8 + 0.45 * hash2(i, j, s + 2)]);
  }
  return stonePaint(p, pts, pals, joint, { h, y0, wrapY: false, gap, seed: seed + 3 });
}

// --- sprite helpers -------------------------------------------------------------------
export const opq = (p, x, y) => x >= 0 && y >= 0 && x < p.w && y < p.h && (p.data[y * p.w + x] >>> 24) === 255;
export const layer = p => new PixelCanvas(p.w, p.h);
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
const SHADOW = '#10081c48', SHADOW_IN = '#10081c70';
/** Hard-edged two-step contact shadow (violet, translucent) under non-opaque pixels. */
export function groundShadow(p, cx, cy, rx, ry, a = SHADOW, b = SHADOW_IN) {
  for (let y = Math.floor(cy - ry); y <= Math.ceil(cy + ry); y++) for (let x = Math.floor(cx - rx); x <= Math.ceil(cx + rx); x++) {
    const d = ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2;
    if (d <= 1 && !opq(p, x, y)) p.set(x, y, d < 0.45 ? b : a);
  }
}
/** Iterate pixels of a filled ellipse: fn(x, y, dx, dy, d) with d = normalised distance^2. */
export function eachEllipse(cx, cy, rx, ry, fn) {
  for (let y = Math.floor(cy - ry - 1); y <= Math.ceil(cy + ry + 1); y++) for (let x = Math.floor(cx - rx - 1); x <= Math.ceil(cx + rx + 1); x++) {
    const dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry; const d = dx * dx + dy * dy;
    if (d <= 1) fn(x, y, dx, dy, d);
  }
}
/** Soft radial glow (translucent, additive-looking via blend) — halos around emissive parts. */
export function halo(p, cx, cy, r, color, a = 0.35, onlyEmpty = true) {
  for (let y = Math.floor(cy - r); y <= Math.ceil(cy + r); y++) for (let x = Math.floor(cx - r); x <= Math.ceil(cx + r); x++) {
    const d = Math.hypot(x + 0.5 - cx, y + 0.5 - cy) / r; if (d > 1) continue;
    if (onlyEmpty && opq(p, x, y)) continue;
    // two hard steps (pixel-art friendly), no smooth gradient
    const k = d < 0.5 ? a : a * 0.5;
    p.blend(x, y, color, k);
  }
}

// --- foliage: shaded puff clusters ----------------------------------------------------
const LX = -0.52, LY = -0.7, LZ = 0.5;
/** Paint bumpy discs shaded as spheres from ramp R ([0] outline .. [6] rim). */
export function paintPuffs(p, puffs, R, { top = 0, bottom = p.h, bump = 0.12, flecks = 0.06, seed = 1, gaps = 0.06 } = {}) {
  const top6 = R.length > 6 ? 6 : R.length - 1;
  for (const c of puffs) {
    const r = c.r, s = c.s ?? (c.x * 7.3 + c.y * 3.1);
    for (let y = Math.floor(c.y - r - 2); y <= Math.ceil(c.y + r + 2); y++) for (let x = Math.floor(c.x - r - 2); x <= Math.ceil(c.x + r + 2); x++) {
      const dx = (x + 0.5 - c.x) / r, dy = (y + 0.5 - c.y) / r, d = Math.hypot(dx, dy), a = Math.atan2(dy, dx);
      const er = 1 + bump * (Math.sin(a * 6 + s) * 0.6 + Math.sin(a * 11 + s * 1.7) * 0.4);
      if (d > er) continue;
      const q = d / er, nz = Math.sqrt(Math.max(0, 1 - q * q));
      const L = (dx / er) * LX + (dy / er) * LY + nz * LZ - ((y - top) / (bottom - top) - 0.35) * 0.5 + (c.lift || 0) + (hash2(x, y, seed) - 0.5) * flecks * 2;
      let i = q > 0.76 && dx + dy > 0.28 ? 1 : L < -0.1 ? 2 : L < 0.24 ? 3 : L < 0.56 ? 4 : 5;
      if (i >= 3 && hash2(x, y, seed + 2) < gaps) i--;
      if (i === 5 && q > 0.58 && dx + dy < -0.75 && hash2(x, y, seed + 1) < 0.5) i = top6;
      p.set(x, y, R[Math.min(i, R.length - 1)]);
    }
  }
}
/** Procedural canopy puffs: body ring + core + lit surface clumps; open bottom-centre (trunk fork). */
export function canopyPuffs(seed, cx, cy, rx, ry, { nb = 7, ns = 12, nl = 4, rs = [2.5, 5], gap = true } = {}) {
  const rnd = mulberry32(seed), out = [];
  for (let i = 0; i < nb; i++) {
    const a = (i / nb) * TAU + rnd() * 0.7 - 0.3;
    if (gap && Math.abs(((a % TAU) + TAU) % TAU - Math.PI / 2) < 0.42) continue;
    out.push({ x: cx + Math.cos(a) * rx * 0.48, y: cy + Math.sin(a) * ry * 0.46, r: (rx + ry) * 0.5 * (0.46 + rnd() * 0.12), lift: -0.04 });
  }
  out.push({ x: cx - 1, y: cy - ry * 0.2, r: Math.min(rx, ry) * 0.64 });
  const surf = [];
  for (let i = 0; i < ns; i++) {
    const a = -Math.PI * (0.02 + rnd() * 0.96) - 0.25 * rnd(), k = 0.5 + rnd() * 0.42;
    surf.push({ x: cx + Math.cos(a) * rx * k, y: cy + Math.sin(a) * ry * k, r: rs[0] + rnd() * (rs[1] - rs[0]), lift: 0.12 });
  }
  for (let i = 0; i < nl; i++) {
    const side = i % 2 ? 1 : -1, a = Math.PI / 2 - side * (0.6 + rnd() * 0.75), k = 0.7 + rnd() * 0.2;
    surf.push({ x: cx + Math.cos(a) * rx * k, y: cy + Math.sin(a) * ry * k, r: rs[0] + rnd() * (rs[1] - rs[0]) * 0.8, lift: -0.06 });
  }
  surf.sort((a, b) => a.y - b.y);
  return out.concat(surf);
}
/** Offset puffs for sway frame f: the top moves `amp` px, the base stays put. */
export const swayPuffs = (puffs, f, cy, ry, amp = 1) => puffs.map(c => ({ ...c, x: c.x + Math.round(SWAY[f] * amp * Math.max(0, Math.min(1, (cy + ry * 0.35 - c.y) / (ry * 1.1)))) }));

// --- wood ---------------------------------------------------------------------------
/** Tapered trunk with bark furrows and a flared root foot. B: bark ramp [outline..light]. */
export function trunk(p, cx, y0, y1, w, B, { flare = 3, lean = 0, seed = 3, roots = true, shadeTop = 4 } = {}) {
  y0 = Math.round(y0);
  for (let y = y0; y <= y1; y++) {
    const t = (y - y0) / Math.max(1, y1 - y0), fl = Math.max(0, y - (y1 - flare));
    const hw = w / 2 + fl * fl * 0.45, xc = cx + lean * (1 - t) * (1 - t);
    const xl = Math.round(xc - hw), xr = Math.round(xc + hw) - 1;
    for (let x = xl; x <= xr; x++) {
      const u = (x - xl + 0.5) / (xr - xl + 1);
      let i = u < 0.22 ? 4 : u < 0.48 ? 3 : u < 0.8 ? 2 : 1;
      if (i > 1 && hash2(x, y >> 1, seed) < 0.16) i--;
      if (y - y0 < shadeTop) i = Math.max(1, i - 1);
      p.set(x, y, B[i]);
    }
  }
  if (roots) {
    const hw = w / 2 + flare * flare * 0.45, l = Math.round(cx - hw), r = Math.round(cx + hw) - 1;
    p.set(l - 1, y1, B[3]); p.set(l - 2, y1, B[2]); p.set(l - 1, y1 - 1, B[4]);
    p.set(r + 1, y1, B[1]); p.set(r + 2, y1, B[1]); p.set(r + 1, y1 - 1, B[2]);
  }
}
/** 3px thick branch stroke, lit on top-left. */
export function branch(p, x0, y0, x1, y1, B, thick = 2) {
  for (const [x, y] of p.line(x0, y0, x1, y1, null)) {
    p.set(x, y, B[3]); if (thick > 1) p.set(x + 1, y, B[2]); p.set(x, y + 1, B[1]);
  }
}
/** Hanging strand from (x, y) of length len; sway offset grows toward the tip. */
export function strand(p, x, y, len, cols, f = 0, amp = 1, phase = 0) {
  let px = x;
  for (let k = 0; k < len; k++) {
    const t = k / Math.max(1, len - 1); px = x + Math.round(SWAY[(f + phase) & 3] * amp * t * t);
    p.set(px, y + k, cols[Math.min(cols.length - 1, Math.floor(t * cols.length))]);
  }
  return px;
}

// --- baking ---------------------------------------------------------------------------
/** Bake prop sprites from an ART table {id: [paint(p, v, f), w, h, ox, oy]} and the prop defs:
 *  exactly variants x frames per id, named p:<id>[:v][.f<n>] (CONTRACTS §3). */
export function bakeProps(A, ART, DEFS, ids = Object.keys(ART)) {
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
/** Split ids into n roughly equal chunks (several bakers -> the loader can yield between them). */
export function chunks(ids, n) { const out = [], k = Math.ceil(ids.length / n); for (let i = 0; i < ids.length; i += k) out.push(ids.slice(i, i + k)); return out; }
