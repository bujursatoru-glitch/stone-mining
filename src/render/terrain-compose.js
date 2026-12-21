// Per-pixel chunk compositor (engine): organic terrain boundaries, tall 3/4 cliff & cave faces,
// textured wall tops, shorelines and dithered macro colour variation.
//
// Everything here is a pure function of WORLD pixel coordinates + the zone's terrain grid, so
// adjacent chunks and partial rebakes (farming: zone.setTerrain) always match exactly.
//
// Ground layer: every pixel looks at the 3x3 tiles around it. For each candidate terrain U
// (highest priority first) the quadratic B-spline occupancy O of "tiles with priority >= U" gives a smooth
// field whose 0.5-contour follows tile borders on straight runs and rounds BOTH convex and
// concave corners; it is pushed outward by edge.depth and perturbed by world-space noise scaled
// by edge.jitter, then thresholded (crisp 1px pixels, no texture blending). Rims, drop shadows,
// fringe and shore foam are then derived from the resulting per-pixel terrain map.
//
// Wall layer (terrain.wall): wall tiles + in-map void form solid masses. Coverage uses the same
// occupancy+noise contour on the N/E/W sides; the south side is a face of wall.faceRows tiles
// (default 2 where the mass is >= 2 tiles deep, 1 for wood/interior walls) whose lip wanders,
// a darker AO base, and a dithered drop shadow cast on the ground below (plus a side shadow to the
// east). Adjacent face columns with different feet blend into short diagonal slopes instead of
// tile stair-steps. Tops use the art's wall.top painter + large-scale variation, a lit shoulder,
// a darker interior and (caves) Voronoi rock plates.
//
// Optional terrain params (all have defaults; existing defs keep working):
//   edge.hard            boolean  tile-exact edges (default: depth 0 && jitter 0)
//   macro                {amount, scale, light:[r,g,b]|'#hex', dark:[r,g,b]|'#hex'} | false
//                        per-terrain override of the zone tint (def.tint): dithered warm-light /
//                        cool-shade patches; scale = patch size in px (default: zone tint scale)
//   liquid shores        land edges wander more against liquids; foam follows the real boundary
//   wall.faceRows        1..3     face height in tiles (default 2; 1 if step 'wood')
//   wall.faceSplit       row of the face painter where the extra face height is inserted
//   wall.hard            boolean  straight man-made walls (default: step 'wood')
//   wall.jitter, wall.bulge   outline noise amplitude / outward bias in px (2.2 / 1)
//   wall.lip             max px the face lip wanders down (default 2)
//   wall.shadow          '#rrggbbaa' drop shadow colour cast below faces
//   wall.topShade        0..1 darkening of deep wall-top interiors (default .3 caves, .12 cliffs)
//   wall.cracks          boolean  large-scale fracture lines on stone tops (default: '<style>.wall')
//   wall.topVariants     1..8     wall.top painter variants baked (default 4; terrain-bake.js)
//   (different wall terrains touching, e.g. cliff beside cave wall, get an organic outlined border)
//
// Performance: per-tile "interior" fast path (3x3 tiles identical -> plain texture + macro), a
// precomputed periodic boundary-noise table, per-terrain prep cache and integer priority ranks.
import { TERRAIN_LIST } from '../world/terrain.js';
import { hash2 } from '../core/rng.js';
import { pack } from '../art/color.js';

const T = 16;
export const PM = 8;                     // pixel margin: edge features look up to PM px away
const MAXW = 256 + 2 * PM;
const PID = new Uint16Array(MAXW * MAXW);    // ground terrain per padded pixel
const PKR = new Uint16Array(MAXW * MAXW);    // priority rank of PID (ground pixels)
const PWC = new Uint8Array(MAXW * MAXW);     // wall class: 0 ground, 1 top, 2 face, 3 void
const POW = new Int16Array(MAXW * MAXW);     // owner tile slot of wall pixels
const PFR = new Uint8Array(MAXW * MAXW);     // face pixels: row in the face strip
const SHORE_WANDER = 0.95;                   // shorelines wander more than land-land edges (x amp)
const SR = 5;                                // px over which adjacent face feet blend
// tile-region scratch (region = compose rect + margins)
const TMAX = 40 * 40;
const T_ti = new Uint16Array(TMAX), T_wk = new Uint8Array(TMAX), T_g = new Uint16Array(TMAX), T_int = new Uint8Array(TMAX), T_gu = new Uint8Array(TMAX);
const T_bot = new Int32Array(TMAX), T_fr = new Uint8Array(TMAX), T_def = new Uint16Array(TMAX), T_fv = new Uint8Array(TMAX);
const T_dist = new Uint8Array(TMAX), T_key = new Float64Array(TMAX), T_liq = new Uint8Array(TMAX);
const T_tex = new Array(TMAX).fill(null);
const D_m = new Uint8Array(TMAX);
// quadratic B-spline weights per pixel offset in the tile (3 taps: previous, own, next tile)
const BW = new Float64Array(48);
for (let x = 0; x < 16; x++) { const f = x * 0.0625 - 0.46875; BW[x * 3] = 0.5 * (0.5 - f) ** 2; BW[x * 3 + 1] = 0.75 - f * f; BW[x * 3 + 2] = 0.5 * (0.5 + f) ** 2; }
const KK = new Float64Array(9), KS = new Int32Array(9), KW = new Float64Array(9);
// row sums of the weights for each 3-bit tile mask: RSX[(mask << 4) | x]
const RSX = new Float64Array(128);
for (let m = 0; m < 8; m++) for (let x = 0; x < 16; x++) RSX[(m << 4) | x] = (m & 1 ? BW[x * 3] : 0) + (m & 2 ? BW[x * 3 + 1] : 0) + (m & 4 ? BW[x * 3 + 2] : 0);
const T_m = new Uint16Array(1600), T_hi = new Uint16Array(1600), T_lo = new Uint16Array(1600);
const MG = new Float32Array(80 * 80);        // macro noise grid
const MGF = new Uint8Array(80 * 80);         // 1 = the grid cell is not neutral (needs the per-pixel test)
const BAYER = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5].map(v => (v + 0.5) / 16);

// ---------------------------------------------------------------- noise ---
function vn(x, y, s) {
  const xi = Math.floor(x), yi = Math.floor(y); let fx = x - xi, fy = y - yi;
  fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy);
  const a = hash2(xi, yi, s), b = hash2(xi + 1, yi, s), c = hash2(xi, yi + 1, s), d = hash2(xi + 1, yi + 1, s);
  return a + (b - a) * fx + (c - a) * fy + (a - b - c + d) * fx * fy;
}
// Boundary noise table: 512x512 px, seamless (periodic lattices), ~[-1.7, 1.7] * 4096.
// Slow wander (~23 px) + mid wiggle (~9 px) + a little hand-drawn jitter (~4 px).
const NP = 512, NM = NP - 1;
let NT = null, RT = null;
/** Periodic value-noise octave over the NP x NP table: lattice n x n (hashes precomputed). */
function octave(acc, n, amp, seed) {
  const L = new Float32Array(n * n); for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) L[j * n + i] = hash2(i, j, seed);
  const S = n / NP, sm = new Float32Array(NP), i0 = new Int32Array(NP);
  for (let x = 0; x < NP; x++) { const f = x * S, xi = Math.floor(f), t = f - xi; sm[x] = t * t * (3 - 2 * t); i0[x] = xi % n; }
  for (let y = 0; y < NP; y++) {
    const y0 = i0[y] * n, y1 = ((i0[y] + 1) % n) * n, fy = sm[y];
    for (let x = 0; x < NP; x++) {
      const x0 = i0[x], x1 = (x0 + 1) % n, fx = sm[x];
      const a = L[y0 + x0], b = L[y0 + x1], c = L[y1 + x0], d = L[y1 + x1];
      acc[y * NP + x] += (a + (b - a) * fx + (c - a) * fy + (a - b - c + d) * fx * fy) * amp;
    }
  }
}
function tables() {
  const acc = new Float32Array(NP * NP);
  octave(acc, 22, 0.55, 1); octave(acc, 54, 0.3, 8); octave(acc, 118, 0.15, 14);
  NT = new Int16Array(NP * NP);
  for (let i = 0; i < acc.length; i++) NT[i] = Math.round((acc[i] - 0.5) * 3.4 * 4096);
  RT = new Float32Array(64 * 64); for (let i = 0; i < RT.length; i++) RT[i] = hash2(i & 63, i >> 6, 4242);
}
const NS = 1 / 4096;
/** Boundary noise in ~[-1.7, 1.7] at world pixel (X, Y), decorrelated by seed s. */
const bn = (X, Y, s) => NT[(((Y + s * 151) & NM) << 9) | ((X + s * 73) & NM)] * NS;
/** Smooth large-scale noise: the table sampled at 1/k resolution, bilinear. */
function bnS(X, Y, k, s) {
  const x = X / k + s * 73, y = Y / k + s * 151, xi = Math.floor(x), yi = Math.floor(y), fx = x - xi, fy = y - yi;
  const x0 = xi & NM, y0 = (yi & NM) << 9, x1 = (xi + 1) & NM, y1 = ((yi + 1) & NM) << 9;
  const a = NT[y0 | x0], b = NT[y0 | x1], c = NT[y1 | x0], d = NT[y1 | x1];
  return (a + (b - a) * fx + (c - a) * fy + (a - b - c + d) * fx * fy) * NS;
}
const h1 = (X, Y, s) => hash2(X, Y, s);
const rt = (X, Y) => RT[((Y & 63) << 6) | (X & 63)];

// ------------------------------------------------------------- colours ---
const rgb = c => { if (c == null) return null; if (Array.isArray(c)) return [c[0], c[1], c[2], 255]; const v = pack(c); return [v & 255, (v >>> 8) & 255, (v >>> 16) & 255, v >>> 24]; };
/** Blend packed ABGR pixel toward colour col=[r,g,b,a] by amount t (0..1, scaled by col alpha). */
function mixc(p, col, t) {
  const pa = p >>> 24;
  if (pa === 0) return ((((col[3] * t + 0.5) | 0) << 24) | (col[2] << 16) | (col[1] << 8) | col[0]) | 0;
  const a = t * col[3] / 255;
  const r = p & 255, g = (p >>> 8) & 255, b = (p >>> 16) & 255;
  const oa = pa === 255 ? 255 : Math.min(255, (pa + (255 - pa) * a + 0.5) | 0);
  return ((oa << 24) | (((b + (col[2] - b) * a + 0.5) | 0) << 16) | (((g + (col[1] - g) * a + 0.5) | 0) << 8) | ((r + (col[0] - r) * a + 0.5) | 0)) | 0;
}
const solid = col => ((255 << 24) | (col[2] << 16) | (col[1] << 8) | col[0]) | 0;
// Colours are kept as signed int32 (small ints stay unboxed in V8); typed views are Int32Array.
const pk = c => pack(c) | 0;
const i32 = a => a && new Int32Array(a.buffer, a.byteOffset, a.length);
const MAGENTA = 0xffff00ff | 0;

/** Ground textures must be opaque (chunk pixels are final): semi-transparent painter pixels are
 *  composited over the tile's mean opaque colour. Returns an Int32Array copy/view. */
function flatten(a) {
  let n = 0, r = 0, g = 0, b = 0, semi = false;
  for (let i = 0; i < a.length; i++) { const v = a[i], al = v >>> 24; if (al === 255) { n++; r += v & 255; g += (v >>> 8) & 255; b += (v >>> 16) & 255; } else semi = true; }
  if (!semi) return i32(a);
  const bg = n ? [Math.round(r / n), Math.round(g / n), Math.round(b / n), 255] : [0, 0, 0, 255];
  const o = new Int32Array(a.length);
  for (let i = 0; i < a.length; i++) { const v = a[i], al = v >>> 24; o[i] = al === 255 ? v | 0 : mixc(solid(bg), [v & 255, (v >>> 8) & 255, (v >>> 16) & 255, 255], al / 255); }
  return o;
}
// ------------------------------------------------------ terrain prepare ---
/** Per-def compositor data, rebuilt whenever the terrain's sprites are (re)baked. */
export function prep(d) {
  if (d._cx && d._cx.src === d._tex && d._cx.wsrc === d._faces) return d._cx;
  const c = { src: d._tex, wsrc: d._faces, idx: d.index, liquid: !!d.liquid, wall: !!d.wall };
  c.key = d.liquid ? d.priority - 1e5 : d.priority + d.index * 1e-6;
  c.tex = d.liquid ? null : (d._tex || []).map(p => p && flatten(p.data));
  const e = d.edge || {};
  const depth = e.depth ?? 4, jit = e.jitter ?? 1.5;
  c.hard = e.hard ?? (depth === 0 && jit === 0);
  c.off = depth * 0.45; c.amp = jit * 1.25 + depth * 0.3;
  c.rim = e.rim ? pk(e.rim) : 0; c.rim2 = e.rim2 ? pk(e.rim2) : 0;
  c.sh = rgb(e.shadow); c.sh2 = rgb(e.shadow2);
  c.fringe = e.fringe ? e.fringe.map(pk) : null; c.fd = e.fringeDensity ?? 0.2;
  if (d.liquid && d.liquid.shore) { c.shore = pk(d.liquid.shore.color); c.shoreW = d.liquid.shore.width ?? 1; } else c.shore = 0;
  c.macro = d.macro === false ? false : d.macro ? { amount: d.macro.amount, scale: d.macro.scale, light: rgb(d.macro.light), dark: rgb(d.macro.dark) } : null;
  if (d.wall) {
    const w = d.wall, cave = /\.wall$/.test(d.id);
    c.capH = w.capH ?? 3; c.hardW = w.hard ?? (d.step === 'wood');
    c.faceRows = Math.max(1, Math.min(3, w.faceRows ?? (d.step === 'wood' ? 1 : 2)));
    c.split = w.faceSplit; c.strips = new Map();
    c.jit = c.hardW ? 0 : (w.jitter ?? 2.2); c.bulge = c.hardW ? 0 : (w.bulge ?? 1); c.lip = c.hardW ? 0 : (w.lip ?? 2);
    c.wrim = pk(w.rim || '#6a6070'); c.wrimC = rgb(w.rim || '#6a6070');
    c.dark = pk(w.rimDark || '#0b0910'); c.darkC = rgb(w.rimDark || '#0b0910');
    c.base = pk(w.base || w.rimDark || '#0b0910'); c.baseC = rgb(w.base || w.rimDark || '#0b0910');
    c.sideL = pk(w.sideLight || w.rim || '#6a6070'); c.sideD = pk(w.sideDark || w.rimDark || '#0b0910');
    c.wsh = rgb(w.shadow || '#0c0814'); if (!w.shadow) c.wsh[3] = 110;
    c.topShade = w.topShade ?? (cave ? 0.3 : 0.12); c.cracks = w.cracks ?? cave;
    c.topC = rgb(w.topColor || '#120f18');
    const opaque = (a, fill) => { if (!a) return a; const o = new Int32Array(a); for (let i = 0; i < o.length; i++) if ((o[i] >>> 24) !== 255) o[i] = fill; return o; };
    c.tops = (d._tops || []).map(p => opaque(p.data, solid(c.topC)));
    c.faces = (d._faces || []).map(p => opaque(p.data, c.base));
  }
  d._cx = c; return c;
}
/** Face strip 16 x 16*fr for wall def c (variant v): the painter's tile with the extra height
 *  inserted at the split row, filled with stacked body slices of other variants (strata). */
function strip(c, v, fr) {
  const key = v * 4 + fr; let s = c.strips.get(key); if (s) return s;
  const n = c.faces.length; s = new Int32Array(16 * 16 * fr);
  if (!n) { s.fill(solid(c.topC)); c.strips.set(key, s); return s; }
  const A = c.faces[v % n];
  if (fr === 1) { s.set(A); }
  else {
    const b0 = c.capH + 1, len = Math.max(2, 14 - b0);
    const split = Math.max(b0 + 1, Math.min(13, c.split ?? (b0 + Math.ceil(len / 3))));
    s.set(A.subarray(0, split * 16), 0);
    const ext = 16 * (fr - 1); let y = split, k = 1;
    while (y < split + ext) {
      const B = c.faces[(v + k * 3 + 1) % n], y0 = y;
      const sh = (k * 5 + v * 3 + 3) & 15, fl = (k + v) & 1;          // shifted / mirrored slices hide repeats
      for (let r = split; r < 14 && y < split + ext; r++, y++) for (let x = 0; x < 16; x++) s[y * 16 + x] = B[r * 16 + ((fl ? 15 - x : x) + sh & 15)];
      // strata joint: a dark seam that wanders by a pixel, lit ledge pixel above it
      for (let x = 0; x < 16; x++) {
        const jy = y0 + (hash2(x >> 1, y0, 611 + v) < 0.5 ? 0 : 1);
        if (jy < split + ext) s[jy * 16 + x] = mixc(s[jy * 16 + x], c.darkC, 0.55);
        if (jy - 1 >= split && hash2(x, jy, 613) < 0.55) s[(jy - 1) * 16 + x] = mixc(s[(jy - 1) * 16 + x], c.wrimC, 0.22);
      }
      k++; if (y === y0) break;
    }
    s.set(A.subarray(split * 16), (split + ext) * 16);
    // tall faces fall into shadow toward the foot
    const H = 16 * fr;
    for (let yy = split; yy < H - 2; yy++) {
      const t = (yy - split) / (H - split); const amt = t > 0.55 ? (t - 0.55) * 0.5 : 0;
      if (amt > 0) for (let x = 0; x < 16; x++) if (BAYER[(yy & 3) * 4 + (x & 3)] < 0.75) s[yy * 16 + x] = mixc(s[yy * 16 + x], c.darkC, amt);
    }
  }
  // engine-owned foot: AO row + base row (the painter leaves row 15 to the engine)
  const H = 16 * fr;
  for (let x = 0; x < 16; x++) { s[(H - 1) * 16 + x] = c.base; s[(H - 2) * 16 + x] = mixc(s[(H - 2) * 16 + x], c.baseC, 0.45); }
  c.strips.set(key, s); return s;
}
/** Wall top texture lookup. */
const topTex = (c, X, Y) => {
  const n = c.tops.length; if (!n) return solid(c.topC);
  return c.tops[(hash2(X >> 4, Y >> 4, 93) * n) | 0][((Y & 15) << 4) | (X & 15)];
};

// ----------------------------------------------------------- composer ---
const CXL = [];                 // prep cache by terrain index (refreshed per compose)
const RANK = [];                // priority rank by terrain index
/**
 * Compose world pixel rect [ox, ox+w) x [oy, oy+h) into out (Int32Array ABGR, row stride `stride`,
 * pixel (ox, oy) at index `o0`). env: { zone, voidColor, defGround, tint, pickVariant }.
 * liq(tx, ty, liquidIndex) is called (at least once) per tile that has transparent (liquid) pixels.
 */
export function compose(env, ox, oy, w, h, out, o0, stride, liq) {
  if (!NT) tables();
  const z = env.zone, TL = TERRAIN_LIST;
  // per-terrain caches + priority ranks
  if (CXL.length !== TL.length || CXL.some((c, i) => c !== TL[i]._cx || (c && (c.src !== TL[i]._tex || c.wsrc !== TL[i]._faces)))) {
    CXL.length = 0; for (const d of TL) CXL.push(prep(d));
    const ord = CXL.map((c, i) => i).sort((a, b) => CXL[a].key - CXL[b].key);
    ord.forEach((ti, r) => { RANK[ti] = r; });
  }
  const CX = CXL;
  const zw = z.w, zh = z.h, terr = z.terrain;
  const tAt = (x, y) => terr[(y < 0 ? 0 : y >= zh ? zh - 1 : y) * zw + (x < 0 ? 0 : x >= zw ? zw - 1 : x)];
  const isW = i => i === 0 || CX[i].wall;
  // --- tile region ---
  const rtx0 = Math.floor((ox - PM - 8) / T) - 1, rty0 = Math.floor((oy - PM - 8) / T) - 1;
  const rtx1 = Math.floor((ox + w + PM + 8) / T) + 1, rty1 = Math.floor((oy + h + PM + 8) / T) + 1;
  const RW = rtx1 - rtx0 + 1, RH = rty1 - rty0 + 1;
  const DM = 4, DW = RW + 2 * DM, DH = RH + 2 * DM;       // distance-transform region
  for (let j = 0; j < DH; j++) for (let i = 0; i < DW; i++) D_m[j * DW + i] = isW(tAt(rtx0 - DM + i, rty0 - DM + j)) ? 4 : 0;
  for (let j = 0; j < DH; j++) for (let i = 0; i < DW; i++) {           // chebyshev chamfer, capped at 4
    const k = j * DW + i; if (!D_m[k]) continue; let m = D_m[k];
    if (i > 0) m = Math.min(m, D_m[k - 1] + 1); if (j > 0) { m = Math.min(m, D_m[k - DW] + 1); if (i > 0) m = Math.min(m, D_m[k - DW - 1] + 1); if (i < DW - 1) m = Math.min(m, D_m[k - DW + 1] + 1); }
    D_m[k] = m;
  }
  for (let j = DH - 1; j >= 0; j--) for (let i = DW - 1; i >= 0; i--) {
    const k = j * DW + i; if (!D_m[k]) continue; let m = D_m[k];
    if (i < DW - 1) m = Math.min(m, D_m[k + 1] + 1); if (j < DH - 1) { m = Math.min(m, D_m[k + DW] + 1); if (i < DW - 1) m = Math.min(m, D_m[k + DW + 1] + 1); if (i > 0) m = Math.min(m, D_m[k + DW - 1] + 1); }
    D_m[k] = m;
  }
  for (let j = 0; j < RH; j++) for (let i = 0; i < RW; i++) {
    const k = j * RW + i, tx = rtx0 + i, ty = rty0 + j, ti = tAt(tx, ty);
    T_ti[k] = ti; T_dist[k] = D_m[(j + DM) * DW + i + DM]; T_liq[k] = 0;
    const d = CX[ti];
    if (ti === 0 || d.wall) {
      T_wk[k] = ti === 0 ? 2 : 1;
      // underlying ground (seen where the wall outline recedes): prefer non-liquid neighbours
      let g = -1, gl = -1;
      for (let n = 0; n < 8; n++) {
        const ni = tAt(tx + NBX[n], ty + NBY[n]); if (isW(ni)) continue;
        if (CX[ni].liquid) { if (gl < 0) gl = ni; } else { g = ni; break; }
      }
      T_g[k] = g >= 0 ? g : gl >= 0 ? gl : env.defGround;
      // face column: run of wall tiles below (incl. this one) to open ground within 4
      let below = 0; while (below < 4 && isW(tAt(tx, ty + below))) below++;
      T_fr[k] = 0; T_bot[k] = 0;
      if (below < 4) {
        const bi = tAt(tx, ty + below - 1);
        if (bi !== 0) {
          const bc = CX[bi]; let depth = 1;
          while (depth < bc.faceRows && isW(tAt(tx, ty + below - 1 - depth))) depth++;
          T_fr[k] = Math.min(bc.faceRows, depth); T_bot[k] = (ty + below) * T; T_def[k] = bi;
          T_fv[k] = (hash2(tx, ty + below, 91) * 8) | 0;
        }
      }
    } else { T_wk[k] = 0; T_g[k] = ti; }
    T_key[k] = CX[T_g[k]].key; T_tex[k] = null;
  }
  // interior tiles: 1 = the 3x3 block is one non-wall terrain (every pixel is plain texture);
  // 2 = the 3x3 block is all wall tiles without faces (every pixel is wall top)
  for (let j = 0; j < RH; j++) for (let i = 0; i < RW; i++) {
    const k = j * RW + i; T_int[k] = 0; T_gu[k] = 1;
    if (i === 0 || j === 0 || i === RW - 1 || j === RH - 1) continue;
    const g = T_g[k];
    if (T_g[k - 1] !== g || T_g[k + 1] !== g || T_g[k - RW] !== g || T_g[k + RW] !== g || T_g[k - RW - 1] !== g || T_g[k - RW + 1] !== g || T_g[k + RW - 1] !== g || T_g[k + RW + 1] !== g) {
      T_gu[k] = 0;
      // two-terrain tiles: mask of the 3x3 tiles holding the higher terrain (B-spline via RSX rows)
      let k1 = -Infinity, k2 = -Infinity, nd = 0, hi = 0, lo = 0;
      for (let dj = -RW; dj <= RW; dj += RW) for (let di = -1; di <= 1; di++) {
        const kk = T_key[k + dj + di];
        if (kk !== k1 && kk !== k2) { nd++; if (kk > k1) { k2 = k1; lo = hi; k1 = kk; hi = T_g[k + dj + di]; } else if (kk > k2) { k2 = kk; lo = T_g[k + dj + di]; } }
      }
      if (nd === 2) {
        let m = 0, b = 0;
        for (let dj = -RW; dj <= RW; dj += RW) for (let di = -1; di <= 1; di++, b++) if (T_key[k + dj + di] === k1) m |= 1 << b;
        T_m[k] = m | 512; T_hi[k] = hi; T_lo[k] = lo;
      } else T_m[k] = 0;
    }
    if (T_wk[k]) {
      let all = true;
      for (let dj = -RW; dj <= RW && all; dj += RW) for (let di = -1; di <= 1; di++) { const q = k + dj + di; if (T_wk[q] !== 1 || T_fr[q] || T_ti[q] !== T_ti[k]) { all = false; break; } }
      if (all) T_int[k] = 2;
      continue;
    }
    const ti = T_ti[k];
    if (T_ti[k - 1] === ti && T_ti[k + 1] === ti && T_ti[k - RW] === ti && T_ti[k + RW] === ti && T_ti[k - RW - 1] === ti && T_ti[k - RW + 1] === ti && T_ti[k + RW - 1] === ti && T_ti[k + RW + 1] === ti) T_int[k] = 1;
  }
  const slot = (tx, ty) => (ty - rty0) * RW + (tx - rtx0);

  // --- pass 1: per padded pixel terrain / wall classification ---
  const PW = w + 2 * PM, PH = h + 2 * PM;
  for (let py = 0; py < PH; py++) {
    const Y = oy - PM + py, ty = Y >> 4;
    const cyA = Math.floor((Y - 8) / T), v = (Y + 0.5 - (cyA * T + 8)) / T, v1 = 1 - v;
    const rowA = (cyA - rty0) * RW, rowB = rowA + RW, ownRowIsA = ty === cyA;
    for (let px = 0; px < PW; px++) {
      const X = ox - PM + px, tx = X >> 4, i = py * PW + px;
      const ki = T_int[(ty - rty0) * RW + tx - rtx0];
      if (ki === 1) { const g = T_ti[(ty - rty0) * RW + tx - rtx0]; PID[i] = g; PKR[i] = RANK[g]; PWC[i] = 0; continue; }
      if (ki === 2) { PWC[i] = 1; POW[i] = (ty - rty0) * RW + tx - rtx0; continue; }
      const cxA = Math.floor((X - 8) / T), u = (X + 0.5 - (cxA * T + 8)) / T, u1 = 1 - u;
      const k00 = rowA + cxA - rtx0, k10 = k00 + 1, k01 = rowB + cxA - rtx0, k11 = k01 + 1;
      // ground
      const w00 = T_wk[k00], w10 = T_wk[k10], w01 = T_wk[k01], w11 = T_wk[k11];
      const own = tx === cxA ? (ownRowIsA ? k00 : k01) : (ownRowIsA ? k10 : k11);
      if (T_gu[own]) { const g = T_g[own]; PID[i] = g; PKR[i] = RANK[g]; if (!(w00 | w10 | w01 | w11)) { PWC[i] = 0; continue; } }
      else {
        const m = T_m[own]; let gi;
        if (m) {
          const xx = X & 15, yo = (Y & 15) * 3;
          const O = BW[yo] * RSX[((m & 7) << 4) | xx] + BW[yo + 1] * RSX[(((m >> 3) & 7) << 4) | xx] + BW[yo + 2] * RSX[(((m >> 6) & 7) << 4) | xx];
          const U = CX[T_hi[own]];
          gi = (U.hard ? (m & 16) !== 0 : (O - 0.5) * 16 + U.off + bn(X + U.idx * 131, Y + U.idx * 71, 211) * U.amp * (CX[T_lo[own]].liquid ? SHORE_WANDER : 0.5) > 0) ? T_hi[own] : T_lo[own];
        } else gi = groundAt(X, Y, own);
        PID[i] = gi; PKR[i] = RANK[gi];
      }
      // walls
      if (!(w00 | w10 | w01 | w11)) { PWC[i] = 0; continue; }
      // owner: own tile, same-row neighbour, vertical neighbour, diagonal
      const sameRow = own === k00 ? k10 : own === k10 ? k00 : own === k01 ? k11 : k01;
      const vert = own === k00 ? k01 : own === k10 ? k11 : own === k01 ? k00 : k10;
      const diag = own === k00 ? k11 : own === k10 ? k01 : own === k01 ? k10 : k00;
      let ow = T_wk[own] ? own : T_wk[sameRow] ? sameRow : T_wk[vert] ? vert : diag;
      const oc = T_wk[ow] === 2 ? null : CX[T_ti[ow]];
      let cov;
      if (w00 && w10 && w01 && w11) cov = true;
      else if (!oc || oc.hardW) cov = T_wk[own] !== 0;
      else {
        // beside a face the side edge runs (nearly) vertical: horizontal occupancy of the own row only
        const kL = ownRowIsA ? k00 : k01, kR = kL + 1, wL = T_wk[kL] === 1, wR = T_wk[kR] === 1;
        const kw = wL !== wR ? (wL ? kL : kR) : -1;
        if (kw >= 0 && T_fr[kw] && Y >= T_bot[kw] - T_fr[kw] * T) cov = ((wL ? u1 : u) - 0.5) * 16 + oc.bulge * 0.5 + bn(X, Y >> 1, 409) * 0.7 > 0;
        else {
          const O = (w00 ? u1 * v1 : 0) + (w10 ? u * v1 : 0) + (w01 ? u1 * v : 0) + (w11 ? u * v : 0);
          cov = (O - 0.5) * 16 + oc.bulge + bn(X, Y, 401) * oc.jit * 0.5 > 0;
        }
      }
      const fr = oc ? T_fr[ow] : 0;
      let botP = 0, hP = 0, sF = fr;                 // sF: face strip height (tiles) used for this pixel
      if (fr) {
        // face foot: blended with the adjacent column's foot near the column border (organic
        // diagonal steps instead of tile stair-steps); open sides get a small rounded foot
        const bot = T_bot[ow]; botP = bot; hP = fr * T;
        if (!oc.hardW) {
          const colX = (rtx0 + ow % RW) * T, dl = X + 0.5 - colX, dr = colX + T - X - 0.5;
          const toR = dr < dl, sd = toR ? dr : dl;                       // signed: > 0 inside ow's column
          if (sd < 2 * SR) {
            const nb = ow + (toR ? 1 : -1);
            let nk = -1;
            if (T_wk[nb] === 1 && T_fr[nb]) nk = nb; else if (T_wk[nb - RW] === 1 && T_fr[nb - RW]) nk = nb - RW; else if (T_wk[nb + RW] === 1 && T_fr[nb + RW]) nk = nb + RW;
            if (nk >= 0 && T_bot[nk] !== bot && Math.abs(T_bot[nk] - bot) <= 3 * T && !notch(ow, nk)) {
              // the transition sits inside the column with the higher foot: a protruding column keeps
              // its full-width foot and the slope wraps around into its neighbour
              const t = Math.max(-1, Math.min(1, (sd + (bot > T_bot[nk] ? SR : -SR)) / SR)), wN = 0.5 - 0.25 * t * (3 - t * t);
              botP = bot + (T_bot[nk] - bot) * wN + bn(X, bot, 437) * 1.2; hP = fr * T + (T_fr[nk] - fr) * T * wN;
              if (T_fr[nk] > fr) sF = T_fr[nk];           // slope taller than this column: use the taller strip
              if (Y < botP && Y >= Math.min(bot, T_bot[nk])) cov = true;
            } else if (nk < 0 && sd < 4 && T_wk[nb] !== 1) { const dd = (4 - sd) * (4 - sd) * 0.3; botP = bot - dd; hP -= dd; }   // rounded foot corner (lip stays put)
          }
        }
      }
      if (!cov) { PWC[i] = 0; continue; }
      if (!oc) { PWC[i] = 3; POW[i] = ow; continue; }
      if (fr) {
        const creep = oc.hardW ? 0 : Math.max(0, Math.round(bn(X, T_bot[ow], 433) * 1.3));
        if (Y >= botP - creep) { PWC[i] = 0; continue; }
        const fc = CX[T_def[ow]];
        const lip = fc.capH + (fc.lip ? Math.max(0, Math.round((bnS(X, T_bot[ow] * 5, 2.5, 457) * 0.3 + 0.12) * fc.lip * 1.9)) : 0);
        const top = botP - hP;
        if (Y >= top + lip) {
          // strip row: the cap rows hang from the (blended) lip, the body + AO/base rows sit on the
          // (blended) foot; never clamp a whole slope onto one row (that drew dark wedges)
          const H = sF * T, rt = Y - Math.round(top);
          let r = rt < fc.capH + 3 ? rt : Y - Math.round(botP) + H;
          r = r < 0 ? 0 : r >= H ? H - 1 : r;
          PWC[i] = 2; PFR[i] = r | (sF << 6);
        } else PWC[i] = 1;
      } else PWC[i] = 1;
      if (PWC[i] === 1) {
        // tops of two different wall terrains meeting (e.g. cliff beside cave wall): organic border
        // from the bilinear tile weights + world noise instead of tile squares
        const d0 = T_ti[ow];
        if ((w00 === 1 && T_ti[k00] !== d0) || (w10 === 1 && T_ti[k10] !== d0) || (w01 === 1 && T_ti[k01] !== d0) || (w11 === 1 && T_ti[k11] !== d0)) {
          let wd = 0, wo = 0, ko = -1, kw = -1, q;
          q = u1 * v1; if (w00 === 1) { if (T_ti[k00] === d0) wd += q; else { wo += q; if (q > kw) { kw = q; ko = k00; } } }
          q = u * v1; if (w10 === 1) { if (T_ti[k10] === d0) wd += q; else { wo += q; if (q > kw) { kw = q; ko = k10; } } }
          q = u1 * v; if (w01 === 1) { if (T_ti[k01] === d0) wd += q; else { wo += q; if (q > kw) { kw = q; ko = k01; } } }
          q = u * v; if (w11 === 1) { if (T_ti[k11] === d0) wd += q; else { wo += q; if (q > kw) { kw = q; ko = k11; } } }
          if ((wo - wd) * 10 + bn(X, Y, 419) * 1.5 > 0) ow = ko;
        }
      }
      POW[i] = ow;
    }
  }

  // --- macro grid (8px) over the compose rect ---
  const tint = env.tint, MGW = (w >> 3) + 2, MGH = (h >> 3) + 2;
  if (tint) {
    const sc = tint.scale || 56;
    for (let j = 0; j < MGH; j++) for (let i = 0; i < MGW; i++) {
      const X = ox + i * 8, Y = oy + j * 8;
      MG[j * MGW + i] = vn(X / sc, Y / sc, 777) * 0.6 + vn(X / (sc * 0.45), Y / (sc * 0.45), 778) * 0.25 + vn(X / (sc * 2.6), Y / (sc * 2.6), 779) * 0.15;
    }
  }
  if (tint) for (let j = 0; j < MGH - 1; j++) for (let i = 0; i < MGW - 1; i++) {
    const k = j * MGW + i, a = MG[k], b = MG[k + 1], c = MG[k + MGW], d = MG[k + MGW + 1];
    MGF[k] = Math.min(a, b, c, d) < 0.44 || Math.max(a, b, c, d) > 0.56 ? 1 : 0;
  }
  const mDark = tint && tint.darkC, mLight = tint && tint.lightC, mAmt = tint ? tint.amount : 0;
  /** dithered macro variation: warm light patches / cool shade patches */
  const macro = (c, x, y, X, Y, mc, k) => {
    if (mc === false || (c >>> 24) !== 255) return c;
    let m;
    if (mc && mc.scale) m = bnS(X, Y, mc.scale / 22, 787) * 0.3 + 0.5;          // per-terrain patch size (opt-in)
    else {
      const gk = (y >> 3) * MGW + (x >> 3); if (!MGF[gk]) return c;
      const fx = (x & 7) * 0.125, fy = (y & 7) * 0.125;
      m = MG[gk] * (1 - fx) * (1 - fy) + MG[gk + 1] * fx * (1 - fy) + MG[gk + MGW] * (1 - fx) * fy + MG[gk + MGW + 1] * fx * fy;
    }
    if (m >= 0.44 && m <= 0.56) return c;
    const amt = (mc && mc.amount != null ? mc.amount : mAmt) * k;
    const th = BAYER[(Y & 3) * 4 + (X & 3)] * 0.55 + rt(X, Y) * 0.45;
    if (m < 0.44) { const sd = Math.min(1, (0.44 - m) * 7); if (th < sd) return mixc(c, (mc && mc.dark) || mDark, amt * (0.55 + 0.45 * sd)); }
    else { const sl = Math.min(1, (m - 0.56) * 7); if (th < sl) return mixc(c, (mc && mc.light) || mLight, amt * 0.8 * (0.55 + 0.45 * sl)); }
    return c;
  };

  // --- pass 2: colours ---
  const voidC = env.voidColor;
  for (let y = 0; y < h; y++) {
    const py = y + PM, Y = oy + y, ty = Y >> 4, trow = (ty - rty0) * RW - rtx0, Yr = (Y & 15) << 4;
    let o = o0 + y * stride;
    for (let x = 0; x < w; x++, o++) {
      const X = ox + x, k = trow + (X >> 4);
      // fast paths: interior of a uniform 3x3 tile block
      const ki = T_int[k];
      if (ki === 2) {
        const oc = CX[T_ti[k]];
        let c = topTex(oc, X, Y);
        c = topShade(c, X, Y, oc);
        out[o] = tint ? macro(c, x, y, X, Y, oc.macro, 0.9) : c;
        continue;
      }
      if (ki === 1) {
        const ti = T_ti[k], uc = CX[ti];
        if (uc.liquid) { if (!T_liq[k]) { T_liq[k] = 1; liq(X >> 4, ty, ti); } out[o] = 0; continue; }
        let tex = T_tex[k]; if (!tex) tex = T_tex[k] = uc.tex[env.pickVariant(TL[ti], X >> 4, ty)] || uc.tex[0];
        const c = tex ? tex[Yr | (X & 15)] : MAGENTA;
        out[o] = tint ? macro(c, x, y, X, Y, uc.macro, 1) : c;
        continue;
      }
      const px = x + PM, i = py * PW + px, wc = PWC[i];
      let c, mc = null, macroAmt = 1;
      if (wc === 3) { out[o] = voidC; continue; }
      if (wc === 0) {
        const gi = PID[i], uc = CX[gi], r = PKR[i];
        if (uc.liquid) {
          c = 0;
          if (uc.shore) {
            const a = isLand(i - 1) || isLand(i + 1) || isLand(i - PW) || isLand(i + PW);
            if (a) c = uc.shore;
            else if (uc.shoreW > 1 && (isLand(i - 2) || isLand(i + 2) || isLand(i - 2 * PW) || isLand(i + 2 * PW) || isLand(i - PW - 1) || isLand(i - PW + 1) || isLand(i + PW - 1) || isLand(i + PW + 1)) && rt(X, Y) < 0.45) c = uc.shore;
          }
          if (!c) { if (!T_liq[k] || T_ti[k] !== gi) { T_liq[k] = 1; liq(X >> 4, ty, gi); } out[o] = 0; continue; }
        } else {
          // texture: the variant this terrain would have on the pixel's tile
          let tex;
          if (T_g[k] === gi && T_wk[k] === 0) { tex = T_tex[k]; if (!tex) tex = T_tex[k] = uc.tex[env.pickVariant(TL[gi], X >> 4, ty)] || uc.tex[0]; }
          else tex = uc.tex[env.pickVariant(TL[gi], X >> 4, ty)] || uc.tex[0];
          c = tex ? tex[Yr | (X & 15)] : MAGENTA;
          // rim on the higher side of the boundary
          if (uc.rim && (lowerAt(i - 1, r) || lowerAt(i + 1, r) || lowerAt(i - PW, r) || lowerAt(i + PW, r))) c = uc.rim;
          else if (uc.rim2 && (lowerAt(i - 2, r) || lowerAt(i + 2, r) || lowerAt(i - 2 * PW, r) || lowerAt(i + 2 * PW, r))) c = uc.rim2;
          mc = uc.macro;
        }
        // shadows cast by higher terrains above (lower side of the boundary)
        const up1 = PWC[i - PW] === 0 && PKR[i - PW] > r, up2 = PWC[i - 2 * PW] === 0 && PKR[i - 2 * PW] > r;
        if (up1) { const a1 = CX[PID[i - PW]]; if (a1.sh) c = mixc(c, a1.sh, 1); }
        else if (up2) { const a2 = CX[PID[i - 2 * PW]]; if (a2.sh2 || a2.sh) c = mixc(c, a2.sh2 || a2.sh, a2.sh2 ? 1 : 0.5); }
        else if (PWC[i - 2 * PW] === 0 && PWC[i - 3 * PW] === 0 && PKR[i - 3 * PW] > r && ((X + Y) & 1)) { const a3 = CX[PID[i - 3 * PW]]; if (a3.sh2) c = mixc(c, a3.sh2, 0.7); }
        // fringe: blades / pebbles poking out of a higher terrain's boundary
        if (!uc.liquid) {
          const dn1 = PWC[i + PW] === 0 && PKR[i + PW] > r;
          const b1 = dn1 ? CX[PID[i + PW]] : null;
          if (b1 && b1.fringe && h1(X, Y + 1, 517) < b1.fd) c = b1.fringe[(h1(Y, X, 519) * b1.fringe.length) | 0];
          else if (!dn1 && PWC[i + 2 * PW] === 0 && PKR[i + 2 * PW] > r) {
            const b2 = CX[PID[i + 2 * PW]];
            if (b2.fringe && h1(X, Y + 2, 517) < b2.fd && h1(X, Y, 521) < 0.5) c = b2.fringe[b2.fringe.length - 1];
          } else {
            const sj = PWC[i - 1] === 0 && PKR[i - 1] > r ? i - 1 : PWC[i + 1] === 0 && PKR[i + 1] > r ? i + 1 : -1;
            if (sj >= 0) { const s1 = CX[PID[sj]]; if (s1.fringe && h1(X, Y, 523) < s1.fd * 0.5) c = s1.fringe[(h1(X, Y, 525) * s1.fringe.length) | 0]; }
          }
        }
        // drop shadow cast by wall faces above, and by face ends to the west (light from top-left)
        let fd = 0;
        for (let d = 1; d <= 6; d++) { const q = PWC[i - d * PW]; if (q === 2) { fd = d; break; } if (q !== 0) break; }
        if (fd) {
          const ow = POW[i - fd * PW], oc = CX[T_def[ow]];
          const L = (T_fr[ow] > 1 ? 4 : 3) + Math.round(bn(X, Y - fd, 471) * 0.8);
          if (oc.wsh && fd <= L) {
            if (fd <= 2) c = mixc(c, oc.wsh, 1);
            else if (BAYER[(Y & 3) * 4 + (X & 3)] < 1 - (fd - 2) / (L - 1)) c = mixc(c, oc.wsh, 0.75);
          }
        } else {
          // side shadow cast to the east of a wall mass (light from the top-left), dithered out
          const q1 = PWC[i - 1], q2 = PWC[i - 2], q3 = PWC[i - 3];
          const sd = (q1 === 1 || q1 === 2) ? 1 : (q2 === 1 || q2 === 2) ? 2 : (q3 === 1 || q3 === 2) ? 3 : 0;
          if (sd && (sd === 1 || BAYER[(Y & 3) * 4 + (X & 3)] < (sd === 2 ? 0.5 : 0.2))) {
            const ow = POW[i - sd], oc = CX[T_wk[ow] === 1 ? T_ti[ow] : 0];
            if (oc.wsh) c = mixc(c, oc.wsh, sd === 1 ? 0.75 : 0.6);
          }
        }
      } else {
        const ow = POW[i], oc = CX[T_ti[ow]];
        if (wc === 1) {
          // wall top: art texture, outline on open edges, lit shoulder, darker deep interior
          c = topTex(oc, X, Y);
          const n1 = PWC[i - PW], s1 = PWC[i + PW], w1 = PWC[i - 1], e1 = PWC[i + 1];
          if (n1 === 0 || w1 === 0 || e1 === 0 || s1 === 0) c = oc.dark;
          else if (w1 === 2 || e1 === 2) c = oc.wrim;
          else if (PWC[i - 2 * PW] === 0 || PWC[i - 2] === 0) c = oc.wrim;
          else if (PWC[i + 2] === 0) c = mixc(c, oc.wrimC, 0.5);
          else {
            // border with a different wall terrain's top: outline on the lower-priority side, lit edge on the other
            const d0 = T_ti[ow];
            const dn = n1 === 1 && T_ti[POW[i - PW]] !== d0 ? T_ti[POW[i - PW]] : w1 === 1 && T_ti[POW[i - 1]] !== d0 ? T_ti[POW[i - 1]]
              : e1 === 1 && T_ti[POW[i + 1]] !== d0 ? T_ti[POW[i + 1]] : s1 === 1 && T_ti[POW[i + PW]] !== d0 ? T_ti[POW[i + PW]] : -1;
            c = topShade(c, X, Y, oc);
            if (dn >= 0) c = CX[dn].key > oc.key ? oc.dark : mixc(c, oc.wrimC, 0.45);
          }
          mc = oc.macro; macroAmt = 0.9;
        } else {
          // wall face (tall 3/4 elevation)
          const pf = PFR[i], fc = CX[T_def[ow]];
          const s = strip(fc, T_fv[ow], pf >> 6);
          c = s[((pf & 63) << 4) | (X & 15)];
          const n1 = PWC[i - PW], w1 = PWC[i - 1], e1 = PWC[i + 1], s1 = PWC[i + PW];
          if (n1 !== 2) c = n1 === 0 ? fc.dark : fc.wrim;                       // lit lip
          else if (PWC[i - 2 * PW] !== 2) c = mixc(c, fc.darkC, 0.38);          // overhang shade
          if (w1 === 0 || w1 === 1) c = fc.dark;
          else if (e1 === 0 || e1 === 1) c = fc.dark;
          else if (n1 === 2 && (PWC[i - 2] === 0 || PWC[i - 2] === 1)) c = fc.sideL;
          else if (n1 === 2 && (PWC[i + 2] === 0 || PWC[i + 2] === 1)) c = fc.sideD;
          if (s1 === 0) c = fc.base;
          else if (PWC[i + 2 * PW] === 0 && ((X + Y) & 1)) c = mixc(c, fc.baseC, 0.5);
          mc = fc.macro; macroAmt = 0.6;
        }
      }
      out[o] = tint ? macro(c, x, y, X, Y, mc, macroAmt) : c;
    }
  }

  // wall-top interior: lit shoulder near open ground, darker deep interior, rock plates
  function topShade(c, X, Y, oc) {
    const cxA = (X - 8) >> 4, cyA = (Y - 8) >> 4;
    const u = (X + 0.5 - (cxA * T + 8)) * 0.0625, v = (Y + 0.5 - (cyA * T + 8)) * 0.0625;
    const k00 = (cyA - rty0) * RW + cxA - rtx0;
    const dI = T_dist[k00] * (1 - u) * (1 - v) + T_dist[k00 + 1] * u * (1 - v) + T_dist[k00 + RW] * (1 - u) * v + T_dist[k00 + RW + 1] * u * v;
    const th = BAYER[(Y & 3) * 4 + (X & 3)] * 0.5 + rt(X, Y) * 0.5;
    if (dI < 1.15) { if (th < (1.15 - dI) * 0.9) c = mixc(c, oc.wrimC, 0.16); }
    else if (dI > 1.4) { const f = Math.min(1, (dI - 1.4) * 0.5); if (th < 0.35 + f * 0.6) c = mixc(c, oc.darkC, oc.topShade * f); }
    return oc.cracks ? crack(c, X, Y, oc) : c;
  }
  // a 1-column notch (feet lower on both sides) keeps vertical sides instead of a V
  function notch(a, b) {
    const hi = T_bot[a] < T_bot[b] ? a : b, lo = hi === a ? b : a;
    const o = hi + ((hi % RW) < (lo % RW) ? -1 : 1);
    for (let q = o - RW; q <= o + RW; q += RW) if (T_wk[q] === 1 && T_fr[q] && T_bot[q] > T_bot[hi]) return true;
    return false;
  }
  // helpers closing over the padded maps
  function isLand(j) { return PWC[j] !== 0 || !CX[PID[j]].liquid; }
  function lowerAt(j, r) { return PWC[j] === 0 && PKR[j] < r; }
  // Layered coverage test. Occupancy of "tiles with priority >= candidate" is sampled with a
  // quadratic B-spline over the 3x3 tiles around the pixel (contour = tile borders on straight
  // runs, rounded convex AND concave corners), offset by edge.depth, perturbed by world noise.
  function groundAt(X, Y, own) {
    const xo = (X & 15) * 3, yo = (Y & 15) * 3;
    let n = 0, k1 = -Infinity, k2 = -Infinity, nd = 0;
    for (let dj = 0; dj < 3; dj++) {
      const wy = BW[yo + dj], row = own + (dj - 1) * RW - 1;
      for (let di = 0; di < 3; di++) {
        const k = row + di, kk = T_key[k]; KK[n] = kk; KS[n] = k; KW[n++] = BW[xo + di] * wy;
        if (kk !== k1 && kk !== k2) { nd++; if (kk > k1) { k2 = k1; k1 = kk; } else if (kk > k2) k2 = kk; }
      }
    }
    if (nd === 2) {                                   // common case: one boundary between two terrains
      let O = 0, ci = -1; for (let q = 0; q < 9; q++) if (KK[q] === k1) { O += KW[q]; ci = KS[q]; }
      const U = CX[T_g[ci]];
      if (U.hard ? T_key[own] >= k1 : (O - 0.5) * 16 + U.off + bn(X + U.idx * 131, Y + U.idx * 71, 211) * U.amp * 0.5 > 0) return T_g[ci];
      for (let q = 0; q < 9; q++) if (KK[q] !== k1) return T_g[KS[q]];
    }
    let last = Infinity;
    for (let it = 0; it < 9; it++) {
      // next candidate: highest key below `last`
      let ck = -Infinity, ci = -1;
      for (let q = 0; q < 9; q++) if (KK[q] < last && KK[q] > ck) { ck = KK[q]; ci = KS[q]; }
      if (ci < 0) break;
      let O = 0, lower = false;
      for (let q = 0; q < 9; q++) if (KK[q] >= ck) O += KW[q]; else lower = true;
      if (!lower) return T_g[ci];
      const U = CX[T_g[ci]];
      if (U.hard) { if (T_key[own] >= ck) return T_g[ci]; }
      else if ((O - 0.5) * 16 + U.off + bn(X + U.idx * 131, Y + U.idx * 71, 211) * U.amp * 0.5 > 0) return T_g[ci];
      last = ck;
    }
    return T_g[own];
  }
}
const NBX = [0, -1, 1, 0, -1, 1, -1, 1], NBY = [1, 0, 0, -1, 1, 1, -1, -1];

/** Rock plates on stone wall tops: a periodic Voronoi fracture table (built once). Classes:
 *  1 fracture line, 2 lit plate edge (faces the top-left light), 3 shaded plate edge. */
let CR = null;
function crackTable() {
  CR = new Uint8Array(NP * NP);
  const mask = new Float32Array(NP * NP); octave(mask, 7, 1, 955);
  const n = 24, S = NP / n, fx = new Float32Array(n * n), fy = new Float32Array(n * n);
  for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) { fx[j * n + i] = (i + 0.12 + 0.76 * hash2(i, j, 951)) * S; fy[j * n + i] = (j + 0.12 + 0.76 * hash2(i, j, 953)) * S; }
  for (let y = 0; y < NP; y++) for (let x = 0; x < NP; x++) {
    const ci = Math.floor(x / S), cj = Math.floor(y / S);
    let d1 = 1e9, d2 = 1e9, ax = 0, ay = 0, bx = 0, by = 0;
    for (let dj = -1; dj <= 1; dj++) for (let di = -1; di <= 1; di++) {
      const ii = ci + di, jj = cj + dj, k = ((jj + n) % n) * n + ((ii + n) % n);
      const px = fx[k] + (ii < 0 ? -NP : ii >= n ? NP : 0), py = fy[k] + (jj < 0 ? -NP : jj >= n ? NP : 0);
      const d = (px - x - 0.5) ** 2 + (py - y - 0.5) ** 2;
      if (d < d1) { d2 = d1; bx = ax; by = ay; d1 = d; ax = px; ay = py; } else if (d < d2) { d2 = d; bx = px; by = py; }
    }
    const e = (d2 - d1) / (2 * Math.hypot(bx - ax, by - ay));
    if (mask[y * NP + x] < 0.36) continue;                                 // plates merge here (sparse cracks)
    const toward = (bx - ax) + (by - ay);                                 // > 0: neighbour lies down-right
    CR[y * NP + x] = e < 0.7 ? 1 : e < 1.7 ? (toward < 0 ? 2 : 3) : 0;
  }
}
function crack(c, X, Y, oc) {
  if (!CR) crackTable();
  const k = CR[(((Y + 211) & NM) << 9) | ((X + 97) & NM)];
  return k === 0 ? c : k === 1 ? mixc(c, oc.darkC, 0.62) : k === 2 ? mixc(c, oc.wrimC, 0.2) : mixc(c, oc.darkC, 0.22);
}
