// Shared painting kit for the Sunscar Basin + Frostglass Ridge art modules
// (owned by the sunscar/frostglass art area: tiles/{sunscar,frostglass}.js and
// zones/{sunscar,frostglass}.js import from here).
//
// Conventions: top-left light, coloured outlines (darkest ramp tone of the material, lit side one
// step lighter), 4-6 tone hue-shifted ramps ([0] = outline ... [n] = brightest), translucent violet
// contact shadows, deterministic (hash2 / mulberry32) so bakes match on every device.
import { PixelCanvas } from '../pixel.js';
import { fbm } from '../noise.js';
import { hash2, mulberry32 } from '../../core/rng.js';

export const T = 16;
export const TAU = Math.PI * 2;
export const SWAY = [0, 1, 0, -1];
export { hash2, mulberry32 };

// --- seamless tile helpers --------------------------------------------------------------
/** Seamless fbm on a 16px period. */
export const field = (x, y, seed, scale = 4, octaves = 2) => fbm(x, y, { seed, scale, octaves, period: T });
const fade = t => t * t * (3 - 2 * t);
/** Value noise with independent integer lattice periods in x and y. */
export function vnoise2(x, y, seed, px, py) {
  const x0 = Math.floor(x), y0 = Math.floor(y), fx = fade(x - x0), fy = fade(y - y0);
  const wx = v => ((v % px) + px) % px, wy = v => ((v % py) + py) % py;
  const a = hash2(wx(x0), wy(y0), seed), b = hash2(wx(x0 + 1), wy(y0), seed);
  const c = hash2(wx(x0), wy(y0 + 1), seed), d = hash2(wx(x0 + 1), wy(y0 + 1), seed);
  return a + (b - a) * fx + (c - a) * fy + (a - b - c + d) * fx * fy;
}
/** Seamless anisotropic noise on a 16x16 tile: kx lattice cells across (integer), sy px per cell
 *  down (16/sy should be an integer) -> horizontal streaks / strata grain that still tile. */
export function streak(x, y, seed, kx = 2, sy = 2, octaves = 2) {
  let amp = 1, sum = 0, norm = 0;
  for (let o = 0; o < octaves; o++) {
    const m = 1 << o;
    sum += vnoise2(x * kx * m / T, y * m / sy, seed + o * 101, kx * m, Math.max(1, Math.round(T * m / sy))) * amp; norm += amp; amp *= 0.5;
  }
  return sum / norm;
}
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
 *  pals: [[dark, base, hi, light], ...] picked per cell. Returns {J, own}. */
export function stonePaint(p, pts, pals, joint, { h = T, y0 = 0, wrapY = true, gap = 0.55, seed = 915, flat = 6, sy = 1.15 } = {}) {
  const { own, edge } = cells(pts, h, wrapY, sy);
  const J = (x, y) => y < 0 || y >= h ? !wrapY : edge[(((y % h) + h) % h) * T + (x & 15)] < gap;
  for (let y = 0; y < h; y++) for (let x = 0; x < T; x++) {
    if (J(x, y)) { const c = joint(x, y); if (c) p.set(x, y0 + y, c); continue; }
    const o = own[y * T + x], pal = pals[Math.floor(hash2(o, pts.length, seed) * pals.length)];
    let dx = x + 0.5 - pts[o][0], dy = y + 0.5 - pts[o][1]; if (dx > 8) dx -= 16; if (dx < -8) dx += 16;
    if (wrapY) { if (dy > h / 2) dy -= h; if (dy < -h / 2) dy += h; }
    const br = J(x + 1, y) || J(x, y + 1), tl = J(x - 1, y) || J(x, y - 1), dome = -(dx + dy * 1.2) / flat;
    p.set(x, y0 + y, br && !tl ? pal[0] : tl && !br ? pal[3] : dome > 0.32 ? pal[2] : dome < -0.42 ? pal[0] : pal[1]);
  }
  return { J, own };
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
export const SHADOW = '#1a0c2448', SHADOW_IN = '#1a0c2470';
/** Hard-edged two-step contact shadow (violet, translucent) under non-opaque pixels. */
export function groundShadow(p, cx, cy, rx, ry, a = SHADOW, b = SHADOW_IN) {
  for (let y = Math.floor(cy - ry); y <= Math.ceil(cy + ry); y++) for (let x = Math.floor(cx - rx); x <= Math.ceil(cx + rx); x++) {
    const d = ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2;
    if (d <= 1 && !opq(p, x, y)) p.set(x, y, d < 0.45 ? b : a);
  }
}
/** Long low-sun cast shadow: a sheared copy of the sprite's silhouette toward +x (desert mood). */
export function castShadow(p, baseY, { len = 0.5, dir = 1, col = '#3a142c40', minY = 0 } = {}) {
  const src = p.clone();
  for (let y = minY; y < baseY; y++) for (let x = 0; x < p.w; x++) {
    if (!opq(src, x, y)) continue;
    const h = baseY - y, sx = Math.round(x + dir * h * len * 0.9), sy = Math.round(baseY - h * 0.16);
    if (sx >= 0 && sx < p.w && sy < p.h && !opq(src, sx, sy) && (p.data[sy * p.w + sx] >>> 24) === 0) p.set(sx, sy, col);
  }
}
/** Iterate pixels of a filled ellipse: fn(x, y, dx, dy, d) with d = normalised distance^2. */
export function eachEllipse(cx, cy, rx, ry, fn) {
  for (let y = Math.floor(cy - ry - 1); y <= Math.ceil(cy + ry + 1); y++) for (let x = Math.floor(cx - rx - 1); x <= Math.ceil(cx + rx + 1); x++) {
    const dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry; const d = dx * dx + dy * dy;
    if (d <= 1) fn(x, y, dx, dy, d);
  }
}
/** Soft radial glow in two hard steps (pixel-art friendly) around emissive parts. */
export function halo(p, cx, cy, r, color, a = 0.35, onlyEmpty = true) {
  for (let y = Math.floor(cy - r); y <= Math.ceil(cy + r); y++) for (let x = Math.floor(cx - r); x <= Math.ceil(cx + r); x++) {
    const d = Math.hypot(x + 0.5 - cx, y + 0.5 - cy) / r; if (d > 1) continue;
    if (onlyEmpty && opq(p, x, y)) continue;
    p.blend(x, y, color, d < 0.5 ? a : a * 0.5);
  }
}
/** Shade a filled polygon/ellipse body already in layer L by a lighting function -> ramp index. */
export function shadeBody(L, R, fn) {
  for (let y = 0; y < L.h; y++) for (let x = 0; x < L.w; x++) if (opq(L, x, y)) { const i = fn(x, y); if (i != null) L.set(x, y, R[Math.max(0, Math.min(R.length - 1, i))]); }
}

// --- foliage: shaded puff clusters ----------------------------------------------------
const LX = -0.52, LY = -0.7, LZ = 0.5;
/** Paint bumpy discs shaded as spheres from ramp R ([0] outline .. [6] rim). */
export function paintPuffs(p, puffs, R, { top = 0, bottom = p.h, bump = 0.12, flecks = 0.06, seed = 1, gaps = 0.06 } = {}) {
  const topI = R.length - 1;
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
      if (i === 5 && q > 0.58 && dx + dy < -0.75 && hash2(x, y, seed + 1) < 0.5) i = topI;
      p.set(x, y, R[Math.min(i, topI)]);
    }
  }
}
/** Offset puffs for sway frame f: the top moves `amp` px, the base stays put. */
export const swayPuffs = (puffs, f, cy, ry, amp = 1) => puffs.map(c => ({ ...c, x: c.x + Math.round(SWAY[f] * amp * Math.max(0, Math.min(1, (cy + ry * 0.35 - c.y) / (ry * 1.1)))) }));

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
      p.set(x, y, B[Math.min(i, B.length - 1)]);
    }
  }
  if (roots) {
    const hw = w / 2 + flare * flare * 0.45, l = Math.round(cx - hw), r = Math.round(cx + hw) - 1;
    p.set(l - 1, y1, B[3]); p.set(l - 2, y1, B[2]); p.set(l - 1, y1 - 1, B[4]);
    p.set(r + 1, y1, B[1]); p.set(r + 2, y1, B[1]); p.set(r + 1, y1 - 1, B[2]);
  }
}
/** 2-3px branch stroke, lit on top-left. */
export function branch(p, x0, y0, x1, y1, B, thick = 2) {
  for (const [x, y] of p.line(x0, y0, x1, y1, null)) {
    p.set(x, y, B[3]); if (thick > 1) p.set(x + 1, y, B[2]); if (thick > 2) p.set(x, y + 1, B[1]);
  }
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

// --- volume shading helpers -------------------------------------------------------------------
/** Shade each horizontal run of opaque pixels in L by its relative x position u in [0,1]
 *  (cylinders, trunks, columns lit from the left): f(u, x, y, runWidth) -> ramp index | null. */
export function rowShade(L, R, f) {
  const n = R.length - 1;
  for (let y = 0; y < L.h; y++) {
    let x = 0;
    while (x < L.w) {
      if (!opq(L, x, y)) { x++; continue; }
      let x1 = x; while (x1 + 1 < L.w && opq(L, x1 + 1, y)) x1++;
      const w = x1 - x + 1;
      for (let xx = x; xx <= x1; xx++) { const i = f((xx - x + 0.5) / w, xx, y, w); if (i != null) L.set(xx, y, R[Math.max(0, Math.min(n, i))]); }
      x = x1 + 1;
    }
  }
}
/** Standard cylinder ramp index from u (lit left, rim-dark right). */
export const cylIndex = (u, hi = 5) => u < 0.16 ? hi - 1 : u < 0.4 ? hi : u < 0.66 ? hi - 1 : u < 0.86 ? hi - 2 : hi - 3;
/** Long low-sun shadow: a capsule from (cx, base) stretching len px to the right, w px wide. */
export function longShadow(p, cx, base, w, len, a = '#4a14303a', b = '#4a143058') {
  const L = Math.max(3, len);
  for (let y = Math.floor(base - 4); y <= base + 2; y++) for (let x = Math.floor(cx - w / 2 - 1); x <= Math.ceil(cx + L + w / 2 + 1); x++) {
    const t = Math.max(0, Math.min(1, (x + 0.5 - cx) / L));
    const hw = (w / 2) * (1 - 0.4 * t) + 0.6, cy = base - 0.5 - t * 1.4, ry = 1.9 * (1 - 0.35 * t) + 0.5;
    const dx = x + 0.5 < cx ? (x + 0.5 - cx) / hw : x + 0.5 > cx + L ? (x + 0.5 - cx - L) / hw : 0;
    const dy = (y + 0.5 - cy) / ry, d = dx * dx + dy * dy;
    if (d <= 1 && !opq(p, x, y)) p.set(x, y, d < 0.45 && t < 0.55 ? b : a);
  }
}
/** Little sand heap burying the foot of a prop (drawn in front). C: [shadow, lo, base, hi, light]. */
export function sandHeap(p, cx, cy, rx, ry, C, seed = 1) {
  eachEllipse(cx, cy, rx, ry, (x, y, dx, dy) => {
    if (dy > 0.15) return;
    const r = hash2(x, y, seed);
    p.set(x, y, dy < -0.55 ? (dx < 0.2 ? C[4] : C[3]) : dx > 0.55 ? C[1] : r < 0.12 ? C[3] : C[2]);
  });
  for (let x = Math.round(cx - rx); x <= Math.round(cx + rx); x++) if (hash2(x, cy, seed + 1) < 0.5) p.set(x, Math.round(cy), C[1]);
}
