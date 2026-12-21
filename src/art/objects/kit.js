// Shared painting kit for the common art area (props:common, nodes, farm, fx).
// Small, allocation-light helpers used only at bake time (never per frame).
import { PixelCanvas } from '../pixel.js';
import { P } from '../palette.js';
import { toHex, rgbToHsl, hslToHex, mix } from '../color.js';
import { hash2 } from '../../core/rng.js';
import { bayer } from '../noise.js';

export { PixelCanvas, P, hash2, bayer, mix };
export const SH = '#1c1029';                       // contact-shadow tint (violet, never black)

export const hexOf = v => toHex(v & 255, (v >>> 8) & 255, (v >>> 16) & 255);
export const rnd = (a, b, s) => hash2(a, b, s);    // deterministic 0..1

// ---- colour helpers -------------------------------------------------------------------
const darkCache = new Map();
// Coloured outline tone for a material colour: much darker, hue drifted toward violet.
export function darkOf(v, k = 1) {
  const key = v + ':' + k; let c = darkCache.get(key); if (c) return c;
  const [r, g, b] = [v & 255, (v >>> 8) & 255, (v >>> 16) & 255];
  let [h, s, l] = rgbToHsl(r, g, b);
  const dh = ((262 - h + 540) % 360) - 180; h += dh * 0.18 * k;
  s = Math.min(0.75, s * 0.9 + 0.12); l = Math.min(0.2, l * 0.32 + 0.035) * (k < 1 ? 1.4 : 1);
  c = hslToHex(h, s, l); darkCache.set(key, c); return c;
}
// Lighter / darker hue-shifted variant of a hex colour (small steps; for one-off accents).
export function tone(hex, amt) {
  const v = parseInt(hex.slice(1, 7), 16); const r = v >> 16, g = (v >> 8) & 255, b = v & 255;
  let [h, s, l] = rgbToHsl(r, g, b);
  const target = amt < 0 ? 255 : 50; const dh = ((target - h + 540) % 360) - 180;
  h += dh * Math.min(1, Math.abs(amt)) * 0.25; l = Math.max(0, Math.min(1, l + amt * 0.5));
  return hslToHex(h, s, l);
}
// Build a 6-step hue-shifted ramp from a mid colour.
export function rampOf(mid, spread = 1) {
  return [-.62, -.42, -.22, 0, .2, .38].map(a => a === 0 ? mid : tone(mid, a * spread));
}

// ---- outline / shadow -------------------------------------------------------------------
// Coloured 1px outline: each outline pixel takes the darkest tone of the material it touches.
export function outlineAuto(p, { k = 1, diagonal = false, minAlpha = 200, color = null } = {}) {
  p.outline((x, y, nv) => ((nv >>> 24) < minAlpha ? null : (color || darkOf(nv, k))), { diagonal });
  return p;
}
// Soft two-level elliptical contact shadow (drawn first, under the object).
export function groundShadow(p, cx, cy, rx, ry, a = 0.34) {
  for (let y = Math.floor(cy - ry - 1); y <= Math.ceil(cy + ry + 1); y++) {
    for (let x = Math.floor(cx - rx - 1); x <= Math.ceil(cx + rx + 1); x++) {
      const dx = (x + .5 - cx) / rx, dy = (y + .5 - cy) / ry, d = dx * dx + dy * dy;
      if (d <= 0.5) p.blend(x, y, SH, a); else if (d <= 1) p.blend(x, y, SH, a * 0.55);
    }
  }
  return p;
}
// Compose: shadow layer + outlined object layer into one canvas.
export function withShadow(obj, sh) {
  const out = new PixelCanvas(obj.w, obj.h);
  if (sh) groundShadow(out, sh[0], sh[1], sh[2], sh[3], sh[4] ?? 0.34);
  out.draw(obj); return out;
}
// Rim light: brighten opaque pixels whose top or left neighbour is transparent.
export function rimLight(p, color, { sides = 'tl', test = null } = {}) {
  const src = p.data.slice(), W = p.w, H = p.h;
  const op = (x, y) => x >= 0 && y >= 0 && x < W && y < H && (src[y * W + x] >>> 24) > 0;
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    if (!op(x, y)) continue;
    const edge = (sides.includes('t') && !op(x, y - 1)) || (sides.includes('l') && !op(x - 1, y)) || (sides.includes('r') && !op(x + 1, y));
    if (edge && (!test || test(x, y))) p.set(x, y, typeof color === 'function' ? color(x, y, src[y * W + x]) : color);
  }
  return p;
}

// ---- masks & volume shading -------------------------------------------------------------
export function maskOf(pc) { const m = new Uint8Array(pc.w * pc.h); for (let i = 0; i < m.length; i++) m[i] = pc.data[i] >>> 24 ? 1 : 0; return m; }
export function maskFn(w, h, fn) { const m = new Uint8Array(w * h); for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) m[y * w + x] = fn(x, y) ? 1 : 0; return m; }

// Shade a mask as a faceted volume lit from the top-left. Writes ramp colours into p (offset ox,oy).
// Returns { idx: Int8Array ramp index per pixel (-1 outside), facet: Int16Array }.
// opts: facets (Voronoi facet count), seed, round (dome edge width px), base (ramp index for flat-lit),
//       contrast (ramp steps per unit light), vgrad (darken toward bottom), dither (0..1), creases.
export function shadeVolume(p, mask, w, h, ramp, o = {}) {
  const { ox = 0, oy = 0, facets = 0, seed = 1, round = 3, base = 3, contrast = 2.6, vgrad = 1.1, dither = 0.35,
    creases = true, rim = true, ao = true, lx = -0.6, ly = -0.72, lz = 0.55, facetMix = 0.7, jitter = 0.45, maxIdx = ramp.length - 1, minIdx = 0 } = o;
  const N = w * h, D = new Float32Array(N);
  const inm = (x, y) => x >= 0 && y >= 0 && x < w && y < h && mask[y * w + x];
  for (let i = 0; i < N; i++) D[i] = mask[i] ? 1e9 : 0;
  const g = (x, y) => (x < 0 || y < 0 || x >= w || y >= h) ? 0 : D[y * w + x];
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const i = y * w + x; if (!mask[i]) continue; D[i] = Math.min(D[i], g(x - 1, y) + 1, g(x, y - 1) + 1, g(x - 1, y - 1) + 1.41, g(x + 1, y - 1) + 1.41); }
  for (let y = h - 1; y >= 0; y--) for (let x = w - 1; x >= 0; x--) { const i = y * w + x; if (!mask[i]) continue; D[i] = Math.min(D[i], g(x + 1, y) + 1, g(x, y + 1) + 1, g(x + 1, y + 1) + 1.41, g(x - 1, y + 1) + 1.41); }
  const H = new Float32Array(N);
  for (let i = 0; i < N; i++) if (mask[i]) { const d = Math.min(D[i], round) / round; H[i] = round * Math.sqrt(d); }
  const hv = (x, y) => (x < 0 || y < 0 || x >= w || y >= h) ? 0 : H[y * w + x];
  const ll = Math.hypot(lx, ly, lz), Lx = lx / ll, Ly = ly / ll, Lz = lz / ll;
  const NX = new Float32Array(N), NY = new Float32Array(N), NZ = new Float32Array(N);
  let top = h, bot = -1;
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const i = y * w + x; if (!mask[i]) continue; if (y < top) top = y; if (y > bot) bot = y;
    let nx = (hv(x - 1, y) - hv(x + 1, y)) * 0.5, ny = (hv(x, y - 1) - hv(x, y + 1)) * 0.5, nz = 1;
    const l = Math.hypot(nx, ny, nz); NX[i] = nx / l; NY[i] = ny / l; NZ[i] = nz / l;
  }
  // Voronoi facets
  const facet = new Int16Array(N).fill(-1);
  const seeds = [];
  if (facets > 0) {
    const pts = []; for (let i = 0; i < N; i++) if (mask[i]) pts.push(i);
    for (let k = 0; k < facets && pts.length; k++) { const i = pts[Math.floor(hash2(k, seed, 911) * pts.length)]; seeds.push([i % w, Math.floor(i / w)]); }
    const sx = new Float32Array(seeds.length), sy = new Float32Array(seeds.length), sz = new Float32Array(seeds.length);
    for (let i = 0; i < N; i++) if (mask[i]) {
      const x = i % w, y = Math.floor(i / w); let best = 0, bd = 1e9;
      for (let k = 0; k < seeds.length; k++) { const dx = x - seeds[k][0], dy = (y - seeds[k][1]) * 1.25; const d = dx * dx + dy * dy; if (d < bd) { bd = d; best = k; } }
      facet[i] = best; sx[best] += NX[i]; sy[best] += NY[i]; sz[best] += NZ[i];
    }
    for (let k = 0; k < seeds.length; k++) {
      let nx = sx[k] + (hash2(k, seed, 3) - .5) * jitter * 4, ny = sy[k] + (hash2(seed, k, 5) - .5) * jitter * 4, nz = sz[k] || 1;
      const l = Math.hypot(nx, ny, nz) || 1; seeds[k].push(nx / l, ny / l, nz / l);
    }
  }
  const LV = new Float32Array(N);
  const span = Math.max(1, bot - top);
  for (let i = 0; i < N; i++) if (mask[i]) {
    const y = Math.floor(i / w);
    let l = NX[i] * Lx + NY[i] * Ly + NZ[i] * Lz;
    if (facet[i] >= 0) { const s = seeds[facet[i]]; const lf = s[2] * Lx + s[3] * Ly + s[4] * Lz; l = l * (1 - facetMix) + lf * facetMix; }
    l -= ((y - top) / span - 0.4) * vgrad * 0.5;
    LV[i] = l;
  }
  const idx = new Int8Array(N).fill(-1);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const i = y * w + x; if (!mask[i]) continue;
    const t = base + (LV[i] - Lz) * contrast + (bayer(x + ox, y + oy) - 0.5) * dither;
    idx[i] = Math.max(minIdx, Math.min(maxIdx, Math.round(t)));
  }
  if (creases && facets > 0) {
    const src = idx.slice();
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const i = y * w + x; if (!mask[i]) continue;
      const fr = inm(x + 1, y) ? facet[i + 1] : facet[i], fd = inm(x, y + 1) ? facet[i + w] : facet[i];
      const fl = inm(x - 1, y) ? facet[i - 1] : facet[i], fu = inm(x, y - 1) ? facet[i - w] : facet[i];
      if ((fr !== facet[i] && src[i + 1] > src[i]) || (fd !== facet[i] && src[i + w] > src[i])) idx[i] = Math.max(minIdx, src[i] - 1);
      else if ((fl !== facet[i] && src[i - 1] < src[i]) || (fu !== facet[i] && src[i - w] < src[i])) idx[i] = Math.min(maxIdx, src[i] + 1);
    }
  }
  if (rim || ao) {
    const src = idx.slice();
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const i = y * w + x; if (!mask[i]) continue;
      if (rim && (!inm(x, y - 1) || (!inm(x - 1, y) && y - top < span * 0.6))) idx[i] = Math.min(maxIdx, Math.max(src[i], base) + 1);
      if (ao && !inm(x, y + 1)) idx[i] = Math.max(minIdx, Math.min(src[i], base - 1) - 1);
      else if (ao && !inm(x, y + 2) && y > top + span * 0.5) idx[i] = Math.max(minIdx, Math.min(src[i], base) - 1);
    }
  }
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const i = y * w + x; if (idx[i] >= 0) p.set(ox + x, oy + y, ramp[idx[i]]); }
  return { idx, facet, top, bot };
}
// Scatter 1px specks inside a shaded region (texture), stepping ramp index by d.
export function speckle(p, res, w, h, ramp, { ox = 0, oy = 0, n = 10, seed = 1, d = -1, minIdx = 1, maxIdx = ramp.length - 1 } = {}) {
  for (let k = 0; k < n; k++) {
    const x = Math.floor(hash2(k, seed, 41) * w), y = Math.floor(hash2(seed, k, 43) * h), i = y * w + x;
    const v = res.idx[i]; if (v < 0) continue;
    const ni = Math.max(minIdx, Math.min(maxIdx, v + d)); p.set(ox + x, oy + y, ramp[ni]);
    if (d < 0 && hash2(k, seed, 47) < .5) { const j = i + 1; if (x + 1 < w && res.idx[j] >= 0) p.set(ox + x + 1, oy + y, ramp[Math.min(maxIdx, res.idx[j] + 1)]); }
  }
}

// ---- wood / metal / cloth -----------------------------------------------------------------
// Plank fill: dir 'h' rows or 'v' columns of `size` px; seams, top-edge highlight, grain, knots.
export function planks(p, x, y, w, h, { ramp = P.wood, dir = 'h', size = 4, seed = 0, base = 3, seams = true, grain = true, offset = 0 } = {}) {
  const R = ramp;
  for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
    const a = dir === 'h' ? j : i, b = dir === 'h' ? i : j;
    const k = Math.floor((a + offset) / size), r = (a + offset) % size;
    const pt = hash2(k, seed, 7) < 0.3 ? base - 1 : base;
    let c = pt;
    if (seams && r === size - 1) c = base - 2;
    else if (r === 0) c = pt + 1;
    else if (grain && hash2(k * 31 + Math.floor((b + hash2(k, seed, 9) * 7) / 5), r, seed + 3) < 0.18) c = pt - 1;
    p.set(x + i, y + j, R[Math.max(0, Math.min(R.length - 1, c))]);
  }
  if (grain) for (let n = 0; n < Math.max(1, (w * h) / 90); n++) {   // knots
    const kx = x + 1 + Math.floor(hash2(n, seed, 13) * Math.max(1, w - 3)), ky = y + 1 + Math.floor(hash2(seed, n, 17) * Math.max(1, h - 3));
    const a = dir === 'h' ? ky - y : kx - x; if ((a + offset) % size === size - 1 || (a + offset) % size === 0) continue;
    p.set(kx, ky, R[Math.max(0, base - 2)]); p.set(dir === 'h' ? kx + 1 : kx, dir === 'h' ? ky : ky + 1, R[Math.max(0, base - 1)]);
  }
  return p;
}
// Iron strap with rivets (horizontal).
export function strapH(p, x, y, w, { ramp = P.metal, rivets = 5 } = {}) {
  p.hline(x, x + w - 1, y, ramp[3]); p.hline(x, x + w - 1, y + 1, ramp[1]);
  p.set(x, y, ramp[2]);
  for (let i = 1; i < w - 1; i += rivets) p.set(x + i, y, ramp[5]);
  return p;
}
export function strapV(p, x, y, h, { ramp = P.metal, rivets = 5 } = {}) {
  p.vline(x, y, y + h - 1, ramp[3]); p.vline(x + 1, y, y + h - 1, ramp[1]);
  for (let i = 1; i < h - 1; i += rivets) p.set(x, y + i, ramp[5]);
  return p;
}
// Glow halo: translucent rings around opaque pixels (for lamps, rare ore, magic). Drawn UNDER via compose.
export function halo(src, color, { r = 2, a = 0.35 } = {}) {
  const out = new PixelCanvas(src.w, src.h), W = src.w, H = src.h;
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    if (src.data[y * W + x] >>> 24) continue;
    let best = 99;
    for (let dy = -r; dy <= r; dy++) for (let dx = -r; dx <= r; dx++) {
      const xx = x + dx, yy = y + dy; if (xx < 0 || yy < 0 || xx >= W || yy >= H) continue;
      if (src.data[yy * W + xx] >>> 24) { const d = Math.hypot(dx, dy); if (d < best) best = d; }
    }
    if (best <= r) out.blend(x, y, color, a * (best <= 1.01 ? 1 : best <= 2.01 ? 0.55 : 0.3));
  }
  return out;
}
// Small 4-point star sparkle (pixel cross with optional diagonal glints).
export function star(p, x, y, size, core, arm, { diag = false } = {}) {
  p.set(x, y, core);
  for (let i = 1; i <= size; i++) { const c = i === size ? arm : core; p.set(x + i, y, c); p.set(x - i, y, c); p.set(x, y + i, c); p.set(x, y - i, c); }
  if (diag && size >= 2) { p.set(x + 1, y + 1, arm); p.set(x - 1, y - 1, arm); p.set(x + 1, y - 1, arm); p.set(x - 1, y + 1, arm); }
  return p;
}
// Faceted crystal prism growing from (bx,by) upward with lean `tilt` px/row.
// cols: [dark, mid, light, highlight]. Returns tip coordinates.
export function prism(p, bx, by, len, width, tilt, cols) {
  const half = width >> 1; let tip = [bx, by];
  for (let i = 0; i < len; i++) {
    const cx = Math.round(bx + i * tilt), y = by - i;
    const rem = len - 1 - i; const hw = Math.min(half, rem);
    for (let dx = -hw; dx <= hw; dx++) {
      let c = dx < 0 ? cols[2] : dx === 0 ? cols[1] : cols[0];
      if (dx === 0 && rem <= half) c = cols[2];
      if (dx < 0 && rem <= half) c = cols[3];
      p.set(cx + dx, y, c);
    }
    tip = [cx, y];
  }
  // facet highlight line on the lit face
  for (let i = 1; i < len - half - 1; i += 1) { const cx = Math.round(bx + i * tilt); if (i % 3 !== 0) p.set(cx - half, by - i, cols[3]); }
  return tip;
}

// Chiselled rock painter (two planes): a lit top plane with a bright lip over a front face that is
// split by angled creases into lit / mid / shadow planes and darkens toward the ground.
// R: 7-step ramp (0 = outline). Works for any mask (nodes, boulders, cliff mounds).
export function rockPlanes(o, mask, w, h, R, seed, { lipFrac = 0.38, creaseEvery = 7, ox = 0, oy = 0, grit = 1, fracture = true } = {}) {
  const inR = (x, y) => x >= 0 && y >= 0 && x < w && y < h && mask[y * w + x];
  let xmin = w, xmax = 0; const top = new Int16Array(w).fill(-1), bot = new Int16Array(w).fill(-1);
  for (let x = 0; x < w; x++) for (let y = 0; y < h; y++) if (inR(x, y)) { if (top[x] < 0) top[x] = y; bot[x] = y; xmin = Math.min(xmin, x); xmax = Math.max(xmax, x); }
  const lip = new Int16Array(w);
  for (let x = 0; x < w; x++) if (top[x] >= 0) { const hc = bot[x] - top[x]; lip[x] = top[x] + Math.max(2, Math.round(hc * lipFrac + Math.sin(x * 0.7 + seed) * 0.8 + (hash2(x >> 2, seed, 3) - .5) * 1.4)); }
  const span = Math.max(1, xmax - xmin), n = Math.max(2, Math.round(span / creaseEvery));
  const cr = [];
  for (let k = 0; k < n; k++) {
    const cx = xmin + Math.round(span * (k + 0.75 + (hash2(seed, k, 5) - .5) * 0.5) / (n + 0.5));
    const u = (cx - xmin) / span; cr.push([cx, lip[Math.max(0, Math.min(w - 1, cx))], (u < 0.5 ? -0.45 : 0.35) + (hash2(k, seed, 6) - .5) * 0.3]);
  }
  const at = (k, y) => cr[k][0] + Math.round((y - cr[k][1]) * cr[k][2]);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    if (!inR(x, y)) continue; const u = (x - xmin) / span;
    let idx;
    if (y < lip[x]) {
      idx = u < 0.45 ? 5 : u < 0.8 ? 4 : 3;
      if (y === top[x] && u > 0.06 && u < 0.6) idx = 6;
      if (y === lip[x] - 1 && u < 0.75) idx = Math.min(6, idx + 1);
      if (hash2(x, y, seed + 9) < 0.1 * grit && y !== top[x]) idx -= 1;
    } else {
      let plane = 0, onCrease = false, afterCrease = false;
      for (let k = 0; k < n; k++) { const c = at(k, y); if (x > c) plane++; if (x === c) onCrease = true; if (x === c + 1) afterCrease = true; }
      idx = Math.round(4 - 2 * plane / n);
      if (onCrease) idx = 1; else if (afterCrease) idx = Math.min(idx + 1, 4);
      const vv = (y - lip[x]) / Math.max(1, bot[x] - lip[x]);
      if (vv > 0.72 && idx > 1) idx -= 1;
      if (y === bot[x]) idx = 1;
    }
    o.set(ox + x, oy + y, R[Math.max(1, Math.min(6, idx))]);
  }
  const pits = Math.round(w * h / 40 * grit);
  for (let k = 0; k < pits; k++) {
    const x = Math.floor(hash2(k, seed, 21) * w), y = Math.floor(hash2(seed, k, 22) * h);
    if (!inR(x, y) || !inR(x + 1, y)) continue;
    if (y < lip[x] - 1) o.set(ox + x, oy + y, R[3]); else if (y > lip[x] + 1 && y < bot[x] - 1) { o.set(ox + x, oy + y, R[1]); o.set(ox + x, oy + y - 1, R[4]); }
  }
  if (fracture) {
    const fy = lip[xmin + (span >> 1)] + 4 + (seed % 3), fx = xmin + 2 + (seed % 4);
    for (let i = 0; i < 3; i++) if (inR(fx + i, fy) && inR(fx + i, fy + 1)) { o.set(ox + fx + i, oy + fy, R[1]); o.set(ox + fx + i, oy + fy - 1, R[4]); }
  }
  return { lip, top, bot };
}
