// Mosslight Woods props (atlas group 'zone:mosslight'). Terrain: ../tiles/mosslight.js.
// Sprites are baked from the defs in src/data/props/mosslight.js (variants x anim frames),
// anchored at the feet (bottom-centre of the placement tile).
//
// Look: misty ancient forest. Deep blue-green canopies built from shaded puff clusters that
// sway, grey-green bark wrapped in moss with lichen beards, luminous mint glowcaps (they carry
// light defs, so they bloom at dusk/night), warm lantern flowers, mossy stone, rope and old
// timber. Top-left light, coloured outlines, violet contact shadows under everything grounded.
import { registerBaker } from '../../render/atlas.js';
import { hash2, mulberry32 } from '../../core/rng.js';
import { mix } from '../color.js';
import {
  TAU, SWAY, opq, layer, outline, groundShadow, eachEllipse, paintPuffs, canopyPuffs, swayPuffs,
  trunk, branch, strand, bakeProps, chunks,
} from './mv-kit.js';
import { MS } from '../tiles/mosslight.js';
import DEFS from '../../data/props/mosslight.js';

// --- ramps ([0] = outline ... light) ------------------------------------------------------
export const DEEP = ['#0a181b', '#112629', '#183a33', '#225039', '#316842', '#4b844c', '#76a65a'];
export const MOSSY = ['#0d1f1e', '#152f27', '#1f442e', '#2c5b35', '#41763c', '#5f9447', '#8fb65a'];
const CEDAR = ['#09171b', '#0f2528', '#153730', '#1d4a38', '#286042', '#3a7a4c', '#5e9a5c'];
export const BARK = ['#181315', '#271e20', '#382c2a', '#4c3e36', '#625244', '#7c6a55'];
const BARK_RED = ['#1c1214', '#2e1a1a', '#47261f', '#623526', '#7e4830', '#9a6040'];
const LICHEN = ['#2c4a3e', '#3e5e4c', '#56745c', '#728e68'];
export const CAP = ['#0f2830', '#18444a', '#1f6664', '#2e9282', '#52c4a2', '#94eccc', '#dcfff0'];
const CAP_V = ['#1a1838', '#2c2a62', '#40428e', '#5a64b8', '#7e92dc', '#b4ccf4', '#eef4ff'];
const STEM = ['#2c2a34', '#4c4a52', '#706c6c', '#958f84', '#b6ae9c', '#d2cab6'];
const AMBER = ['#3a1e10', '#7a3e16', '#c06a1e', '#f0a030', '#ffd060', '#fff0b0'];
export const STN = ['#151b1d', '#242c2d', '#363f3c', '#4c5650', '#667064', '#848c7a', '#a8ad96'];
const ROPE = ['#2e2216', '#5a4630', '#86704a', '#b49c6c', '#d8c494'];
const PLANK = ['#1c1410', '#30231a', '#463424', '#5e4732', '#785c40', '#937452', '#ae8f68'];
const FALL = ['#10303a', '#1a4a52', '#2a6c6e', '#4a9894', '#7ec4b6', '#bce8da', '#f2fff8'];
const FIREFLY = ['#f8ffc0', '#d8f080', '#a0d860'];

// --- small reusable bits ---------------------------------------------------------------
function mossCoat(L, x0, y0, x1, y1, seed, amt = 0.55) {
  // moss pads on pixels whose upper neighbour is empty (tops of shapes) + streaks down the lit side
  for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
    if (!opq(L, x, y)) continue;
    const top = !opq(L, x, y - 1), top2 = !opq(L, x, y - 2);
    if (top && hash2(x, y, seed) < amt + 0.3) { L.set(x, y, MS.li); if (opq(L, x, y + 1) && hash2(x, y, seed + 1) < 0.7) L.set(x, y + 1, MS.base); }
    else if (top2 && hash2(x, y, seed + 2) < amt * 0.6) L.set(x, y, MS.sh);
  }
}
function glowcap(L, x, y, s, C = CAP, stemC = STEM) {
  // tiny glowing mushroom: s = 0 small, 1 medium; (x, y) = base of the stem
  const h = s ? 4 : 3;
  for (let k = 0; k < h; k++) { L.set(x, y - k, k === 0 ? stemC[2] : stemC[4]); if (s) L.set(x + 1, y - k, stemC[2]); }
  const cy = y - h, w = s ? 3 : 2;
  for (let dx = -w; dx <= w + (s ? 1 : 0); dx++) L.set(x + dx, cy, dx < 0 ? C[4] : dx > w - 1 ? C[2] : C[3]);
  for (let dx = -w + 1; dx <= w - (s ? 0 : 1); dx++) L.set(x + dx, cy - 1, dx <= 0 ? C[5] : C[4]);
  if (s) { L.set(x, cy - 2, C[5]); L.set(x - 1, cy - 2, C[6]); L.set(x + 1, cy - 2, C[4]); }
  L.set(x - w + 1, cy - 1, C[6]);
  if (s) { L.set(x + 2, cy - 1, C[6]); }                   // luminous spot
  L.set(x - w, cy + 1, C[1]); L.set(x + w + (s ? 1 : 0), cy + 1, C[1]);
}
function leaflet(L, x, y, c1, c2) { L.set(x, y, c1); L.set(x + 1, y, c2); }

// --- giant ancient tree ------------------------------------------------------------------
// 104 x 124, anchor (52, 118). Buttress roots spread over the ground, a moss-wrapped trunk with a
// hollow and glowing shelf fungi, a huge layered canopy with lichen beards that sway.
function thickCurve(L, x0, y0, cx, cy, x1, y1, r0, r1, B, seed, { wob = 0, furrow = false } = {}) {
  const n = Math.ceil(Math.hypot(x1 - x0, y1 - y0) * 1.5) + 4;
  for (let i = 0; i <= n; i++) {
    const t = i / n, u = 1 - t;
    const x = u * u * x0 + 2 * u * t * cx + t * t * x1, y = u * u * y0 + 2 * u * t * cy + t * t * y1;
    const r = r0 + (r1 - r0) * t + wob * (Math.sin(t * 9.5 + seed) * 0.6 + Math.sin(t * 23 + seed * 1.7) * 0.4);
    // tangent -> normal, so furrows run along the root
    const tx = 2 * u * (cx - x0) + 2 * t * (x1 - cx), ty = 2 * u * (cy - y0) + 2 * t * (y1 - cy), tl = Math.hypot(tx, ty) || 1, nx = -ty / tl, ny = tx / tl;
    eachEllipse(x, y, r, r * 0.85, (px, py, dx, dy) => {
      const Lt = -dx * 0.45 - dy * 0.85 + (hash2(px, py, seed) - 0.5) * 0.35;
      let c = B[Lt > 0.55 ? 5 : Lt > 0.15 ? 4 : Lt > -0.3 ? 3 : Lt > -0.7 ? 2 : 1];
      if (furrow) {
        const across = (px + 0.5 - x) * nx + (py + 0.5 - y) * ny;
        if ((Math.abs(across - r * 0.35) < 0.5 || Math.abs(across + r * 0.3) < 0.5) && hash2(px >> 1, py >> 1, seed + 7) < 0.75) c = B[Lt > 0.3 ? 3 : 1];
      }
      L.set(px, py, c);
    });
  }
}
function giantTree(p, v, f) {
  const cx = 52, base = 118;
  groundShadow(p, cx + 5, base - 3, 40, 8);
  // back canopy mass (dark interior seen between the trunk and the front clumps)
  const back = layer(p);
  eachEllipse(cx, 52, 40, 24, (x, y) => back.set(x, y, hash2(x, y, 901) < 0.12 ? DEEP[2] : DEEP[1]));
  outline(back, DEEP[0]); p.draw(back);
  // roots + trunk
  const W = layer(p);
  const roots = [[-36, -1, -22, -14], [-24, 3, -12, -8], [-9, 4, -4, -6], [11, 4, 6, -6], [25, 2, 14, -9], [37, -2, 24, -15]];
  roots.forEach(([ex, ey, kx, ky], i) => thickCurve(W, cx + (ex < 0 ? -7 : 7), base - 14, cx + kx, base + ky, cx + ex, base + ey - 3, 5.5, 1.6, BARK, 911 + i, { wob: 0.6, furrow: true }));
  trunk(W, cx, 58, base - 8, 18, BARK, { flare: 7, seed: 913, roots: false, shadeTop: 6 });
  // limbs into the canopy
  for (const [x0, y0, x1, y1] of [[cx - 4, 68, cx - 26, 46], [cx + 5, 66, cx + 28, 44], [cx, 64, cx - 6, 40], [cx + 2, 66, cx + 12, 46], [cx - 8, 72, cx - 34, 60]]) {
    branch(W, x0, y0, x1, y1, BARK, 2); branch(W, x0 + 1, y0, x1 + 1, y1, BARK, 2);
  }
  // bark furrows (long wavy dark lines) and lit ridges
  for (let k = 0; k < 6; k++) {
    let x = cx - 7 + k * 3;
    for (let y = 62; y < base - 10; y++) {
      if (hash2(k, y >> 2, 915) < 0.25) x += hash2(y, k, 916) < 0.5 ? -1 : 1;
      x = Math.max(cx - 9, Math.min(cx + 8, x));
      if (opq(W, x, y)) W.set(x, y, k < 2 ? BARK[3] : BARK[1]);
      if (k < 3 && opq(W, x - 1, y) && hash2(x, y, 917) < 0.4) W.set(x - 1, y, BARK[5]);
    }
  }
  // moss sleeve on the lit side of the trunk + tops of the roots
  for (let y = 60; y < base - 4; y++) for (let x = cx - 12; x < cx - 1; x++) {
    if (!opq(W, x, y)) continue;
    const n = Math.sin(y * 0.35 + x * 0.2) + (hash2(x, y, 919) - 0.5) * 1.2;
    if (n > 0.55 && x < cx - 4 + Math.sin(y * 0.2) * 3) W.set(x, y, n > 1.05 ? MS.li : n > 0.8 ? MS.hi : MS.base);
  }
  mossCoat(W, 0, base - 30, p.w - 1, base + 2, 921, 0.5);
  // hollow (dark knot with a lit lower lip) + glowing shelf fungi
  eachEllipse(cx + 2, 88, 3, 4.5, (x, y, dx, dy, d) => W.set(x, y, d > 0.55 ? (dy > 0.2 ? BARK[4] : BARK[1]) : '#0c0a10'));
  W.set(cx + 1, 87, '#2a5a4a'); W.set(cx + 3, 89, '#2a5a4a');
  for (const [x, y, w] of [[cx + 6, 96, 5], [cx + 8, 100, 4], [cx - 10, 80, 3]]) {
    for (let i = 0; i < w; i++) { W.set(x + i, y, i < w - 1 ? CAP[5] : CAP[4]); W.set(x + i, y + 1, CAP[2]); }
    W.set(x, y - 1, CAP[6]);
  }
  // little glowcaps between the roots
  glowcap(W, cx - 16, base - 4, 1); glowcap(W, cx - 13, base - 3, 0); glowcap(W, cx + 19, base - 3, 0);
  outline(W, BARK[0], BARK[1]); p.draw(W);
  // front canopy clumps (sway)
  const C = layer(p);
  const puffs = swayPuffs(canopyPuffs(931, cx, 44, 46, 32, { nb: 12, ns: 30, nl: 8, rs: [4.5, 8.5] }), f, 44, 32, 1);
  paintPuffs(C, puffs, DEEP, { top: 10, bottom: 80, seed: 931, flecks: 0.08 });
  // lichen beards hanging from the underside (lower edge pixels of the canopy)
  const rnd = mulberry32(941);
  for (let i = 0; i < 13; i++) {
    const x = Math.round(cx - 40 + rnd() * 80); let y = 0;
    for (let yy = p.h - 1; yy > 20; yy--) if (opq(C, x, yy)) { y = yy; break; }
    const len = 2 + Math.floor(rnd() * rnd() * 11);
    if (!y || Math.abs(x - cx) < 9) continue;
    strand(C, x, y + 1, len, LICHEN, f, 1, i & 3);
    if (len > 5) strand(C, x + 1, y + 1, len - 3, LICHEN, f, 1, i & 3);
  }
  outline(C, DEEP[0], DEEP[1]);
  p.draw(C);
}

// --- forest trees ----------------------------------------------------------------------
// 56 x 74, anchor (28, 70)
function mossTree(p, v, f) {
  const cx = 28, base = 70;
  if (v === 0) {
    groundShadow(p, cx + 3, base - 1, 17, 4.6);
    const back = layer(p);
    eachEllipse(cx, 36, 14, 10, (x, y) => back.set(x, y, hash2(x, y, 951) < 0.12 ? MOSSY[2] : MOSSY[1]));
    outline(back, MOSSY[0]); p.draw(back);
    const W = layer(p);
    trunk(W, cx, 38, base - 1, 6, BARK, { seed: 953, lean: 1, flare: 4 });
    branch(W, cx - 1, 44, cx - 9, 32, BARK); branch(W, cx + 1, 43, cx + 9, 31, BARK); branch(W, cx, 41, cx + 1, 26, BARK);
    for (let y = 40; y < base - 2; y++) for (let x = cx - 4; x < cx; x++) if (opq(W, x, y) && Math.sin(y * 0.5) + hash2(x, y, 955) > 0.9) W.set(x, y, y % 3 ? MS.base : MS.li);
    mossCoat(W, 0, base - 6, p.w - 1, base, 957, 0.4);
    outline(W, BARK[0], BARK[1]); p.draw(W);
    const C = layer(p);
    const puffs = swayPuffs(canopyPuffs(961, cx, 31, 22, 20, { nb: 9, ns: 16, nl: 4, rs: [3, 5.5] }), f, 31, 20, 1);
    paintPuffs(C, puffs, MOSSY, { top: 10, bottom: 52, seed: 961 });
    const rnd = mulberry32(963);
    for (let i = 0; i < 5; i++) {
      const x = Math.round(cx - 16 + rnd() * 32); let y = 0;
      for (let yy = 60; yy > 20; yy--) if (opq(C, x, yy)) { y = yy; break; }
      if (y && Math.abs(x - cx) > 3) strand(C, x, y + 1, 2 + Math.floor(rnd() * rnd() * 7), LICHEN, f, 1, i & 3);
    }
    outline(C, MOSSY[0], MOSSY[1]); p.draw(C);
    return;
  }
  // v1: tall forest cedar with drooping cloud tiers and a red-brown fibrous trunk
  groundShadow(p, cx + 3, base - 1, 13, 4);
  const W = layer(p);
  trunk(W, cx, 30, base - 1, 5, BARK_RED, { seed: 971, flare: 4 });
  for (let y = 32; y < base - 3; y++) if (y % 2) W.set(cx - 1 + (y % 4 === 1 ? 0 : 1), y, BARK_RED[2]);   // fibrous bark
  mossCoat(W, 0, base - 5, p.w - 1, base, 973, 0.45);
  outline(W, BARK_RED[0], BARK_RED[1]); p.draw(W);
  const C = layer(p);
  const tiers = [[6, 7, 6], [15, 11, 7.5], [25, 14, 8.5], [35, 17, 9], [45, 18, 8.5]];   // [cy, rx, ry]
  for (let i = tiers.length - 1; i >= 0; i--) {
    const [ty, rx, ry] = tiers[i], r = mulberry32(975 + i), n = 4 + i, puffs = [];
    for (let k = 0; k < n; k++) {
      const a = (k + 0.5) / n, x = cx - rx + a * rx * 2 + (r() - 0.5) * 3, e = Math.abs(x - cx) / rx;
      puffs.push({ x, y: ty + e * e * 4 + (r() - 0.5) * 1.5, r: ry * (0.48 + r() * 0.2) + (1 - e) * 1.6, lift: 0.1 });
    }
    puffs.sort((a, b) => a.y - b.y);
    paintPuffs(C, swayPuffs(puffs, f, 26, 24, i < 3 ? 1 : 0), CEDAR, { top: ty - ry, bottom: ty + ry + 2, seed: 977 + i, bump: 0.2 });
  }
  outline(C, CEDAR[0], CEDAR[1]); p.draw(C);
}

// --- ferns -------------------------------------------------------------------------------
// 22 x 17, anchor (11, 16)
const FERN = ['#0c2220', '#163a2c', '#225432', '#30703a', '#468c42', '#68a850', '#98c866'];
const FERN_L = ['#102620', '#1c4430', '#2c6236', '#40803c', '#5c9c44', '#84b856', '#b4d474'];
function frond(L, bx, by, ang, len, R, f, ph, curl = false) {
  const sx = Math.sin(ang), sy = -Math.cos(ang);
  let lx = bx, ly = by;
  for (let s = 0; s <= len; s++) {
    const t = s / len, droop = t * t * len * 0.45;
    const x = Math.round(bx + sx * s + SWAY[(f + ph) & 3] * t * t), y = Math.round(by + sy * s + droop);
    L.set(x, y, s < 2 ? R[2] : R[3]);
    if (s > 1 && s < len && (s % 2 === 0)) {                  // paired pinnae: lit upper, shaded lower
      const nx = Math.round(-sy), ny = Math.round(sx);
      L.set(x - ny, y + nx - 1, R[5]); L.set(x + ny, y - nx + 1, R[4]);
      if (t < 0.7) { L.set(x - ny * 2, y + nx * 2 - 1, R[4]); L.set(x + ny * 2, y - nx * 2 + 1, R[3]); }
    }
    lx = x; ly = y;
  }
  if (curl) { L.set(lx + 1, ly - 1, R[5]); L.set(lx + 2, ly, R[4]); L.set(lx + 1, ly + 1, R[3]); }
  else L.set(lx, ly, R[6]);
}
function fern(p, v, f) {
  const bx = 11, by = 15;
  groundShadow(p, bx + 1, by + 0.5, 8, 1.8);
  const L = layer(p), R = v === 2 ? FERN_L : FERN;
  const sets = [
    [[-1.25, 8], [-0.7, 10], [-0.15, 11], [0.45, 10], [1.1, 8], [-1.7, 6], [1.6, 6]],
    [[-1.35, 9], [-0.85, 11], [-0.3, 12], [0.25, 12], [0.8, 11], [1.3, 9]],
    [[-1.2, 7], [-0.5, 9], [0.2, 10], [0.9, 8], [1.5, 6]],
  ][v];
  sets.forEach(([a, len], i) => frond(L, bx, by, a, len, R, f, i, v === 2 && i === 2));
  if (v === 2) { L.set(bx + 3, by - 4, R[5]); L.set(bx + 4, by - 5, R[4]); L.set(bx + 3, by - 6, R[5]); L.set(bx + 2, by - 5, R[3]); }   // fiddlehead
  outline(L, R[0], R[1]); p.draw(L);
}

// --- glowing mushrooms ---------------------------------------------------------------------
// big: 24 x 31, anchor (12, 30)
function bigMushroom(p) {
  const cx = 12, base = 30;
  groundShadow(p, cx + 2, base - 0.5, 8, 2.2);
  const L = layer(p);
  // stem: slightly curved, pale, shaded right; skirt ring
  for (let y = 12; y < base; y++) {
    const off = Math.round(Math.sin((y - 12) / 18 * 2.4) * 1.2), w = y > base - 4 ? 5 + (y - (base - 4)) : 4;
    for (let i = 0; i < w; i++) L.set(cx - 2 + off + i - (y > base - 4 ? (y - (base - 4)) >> 1 : 0), y, STEM[i === 0 ? 4 : i === 1 ? 5 : i === w - 1 ? 2 : 3]);
  }
  for (let i = -3; i <= 3; i++) { L.set(cx + i, 18, i < 0 ? STEM[4] : STEM[3]); L.set(cx + i, 19, STEM[2]); }
  L.set(cx - 4, 19, STEM[3]); L.set(cx + 4, 19, STEM[1]);
  // cap: dome with gills underneath
  eachEllipse(cx, 10, 10.5, 7, (x, y, dx, dy, d) => {
    if (dy > 0.45) return;
    const Lt = -dx * 0.5 - dy * 0.75 + Math.sqrt(Math.max(0, 1 - d)) * 0.35 + (hash2(x, y, 981) - 0.5) * 0.2;
    L.set(x, y, CAP[d > 0.78 && dx + dy > 0.1 ? 2 : Lt > 0.7 ? 5 : Lt > 0.25 ? 4 : Lt > -0.2 ? 3 : 2]);
  });
  for (let x = cx - 9; x <= cx + 9; x++) { L.set(x, 13, CAP[1]); if (Math.abs(x - cx) < 8) L.set(x, 14, x % 2 ? CAP[4] : CAP[2]); }   // glowing gills
  for (const [x, y, s] of [[cx - 5, 7, 1], [cx + 1, 5, 1], [cx + 5, 9, 0], [cx - 1, 10, 0], [cx - 7, 11, 0], [cx + 7, 11, 0]]) {   // luminous spots
    L.set(x, y, CAP[6]); if (s) { L.set(x + 1, y, CAP[5]); L.set(x, y + 1, CAP[5]); }
  }
  L.set(cx - 6, 5, CAP[6]); L.set(cx - 5, 4, CAP[6]);
  glowcap(L, cx + 6, base - 1, 0); glowcap(L, cx - 6, base - 1, 0);
  outline(L, CAP[0], CAP[1]); p.draw(L);
}
// cluster: 18 x 15, anchor (9, 14)
function mushroomCluster(p, v) {
  groundShadow(p, 10, 13.5, 7, 1.8);
  const L = layer(p), C = v ? CAP_V : CAP;
  const set = v ? [[5, 13, 1], [10, 13, 0], [12, 11, 1], [8, 11, 0]] : [[4, 13, 0], [8, 13, 1], [12, 13, 0], [10, 10, 1], [6, 10, 0]];
  set.sort((a, b) => a[1] - b[1]).forEach(([x, y, s]) => glowcap(L, x, y, s, C));
  // moss tuft at the base
  for (const [x, y] of [[3, 14], [7, 14], [11, 14], [14, 13]]) { L.set(x, y, MS.base); L.set(x + 1, y, MS.hi); }
  outline(L, C[0], C[1]); p.draw(L);
}
// forage patch: 22 x 15, anchor (11, 14)
function glowcapPatch(p) {
  groundShadow(p, 12, 13.5, 9, 2);
  const L = layer(p);
  eachEllipse(11, 12.5, 9, 3, (x, y, dx, dy) => L.set(x, y, dx + dy < -0.5 ? MS.li : dy > 0.3 ? MS.sh : dx > 0.3 ? MS.base : MS.hi));   // moss mound
  const G = ['#24302a', '#3a5a2e', '#6a9a32', '#a8c836', '#e0ec5a', '#f8ffa0', '#ffffe8'];   // golden-lime glowcaps
  for (const [x, y, s] of [[5, 12, 0], [9, 12, 1], [13, 11, 1], [16, 12, 0], [11, 13, 0]].sort((a, b) => a[1] - b[1])) glowcap(L, x, y, s, G);
  outline(L, MS.ink, MS.dk); p.draw(L);
  p.set(18, 4, '#ffffe8'); p.set(17, 4, '#f8ffa0a0'); p.set(19, 4, '#f8ffa0a0'); p.set(18, 3, '#f8ffa0a0'); p.set(18, 5, '#f8ffa0a0');   // glint
}

// --- root arch -----------------------------------------------------------------------------
// 64 x 48, anchor (32, 46). A gnarled giant root bows out of the ground (left foot = collision)
// and dives back in on the right; the player walks underneath. Bark furrows follow the root,
// moss rides its back, lichen and rootlets hang from the underside.
function rootArch(p, v, f = 0) {
  const ax = 32, base = 46;
  groundShadow(p, ax - 15, base - 1.5, 10, 2.6); groundShadow(p, ax + 19, base - 1.5, 7, 2.2);
  groundShadow(p, ax + 2, base - 2, 18, 3, '#10081c22', '#10081c34');   // soft shade under the arch
  const W = layer(p);
  thickCurve(W, ax - 18, base - 1, ax - 15, base - 52, ax + 5, base - 35, 7, 4.6, BARK, 991, { wob: 1.1, furrow: true });
  thickCurve(W, ax + 5, base - 35, ax + 21, base - 31, ax + 19, base - 1, 4.6, 4.2, BARK, 993, { wob: 0.8, furrow: true });
  thickCurve(W, ax - 26, base, ax - 25, base - 6, ax - 19, base - 8, 2.2, 3.2, BARK, 995, { wob: 0.4 });    // side rootlets
  thickCurve(W, ax + 26, base, ax + 25, base - 4, ax + 20, base - 6, 1.8, 2.8, BARK, 997, { wob: 0.4 });
  thickCurve(W, ax - 9, base - 33, ax - 2, base - 44, ax + 2, base - 41, 1.6, 2.2, BARK, 998, { wob: 0.3 });  // knotted offshoot
  eachEllipse(ax - 12, base - 26, 2.6, 2.2, (x, y, dx, dy, d) => W.set(x, y, d < 0.35 ? BARK[1] : dy < 0 ? BARK[5] : BARK[2]));  // knot
  mossCoat(W, 0, 0, p.w - 1, base, 999, 0.75);
  // rootlets dangling from the underside of the arch
  for (const [x, len] of [[ax - 7, 6], [ax - 3, 4], [ax + 2, 8], [ax + 8, 3], [ax + 13, 5]]) {
    let y = 0; for (let yy = base - 8; yy > 0; yy--) if (opq(W, x, yy)) { y = yy; break; }
    if (y) for (let k = 1; k <= len; k++) W.set(x + (k > 3 ? (x & 1) : 0), y + k, k === len ? BARK[2] : BARK[3]);
  }
  glowcap(W, ax - 23, base - 1, 1); glowcap(W, ax - 20, base, 0); glowcap(W, ax + 24, base - 1, 0);
  outline(W, BARK[0], BARK[1]); p.draw(W);
  const F = layer(p);
  for (const [x, len, ph] of [[ax - 4, 7, 0], [ax + 6, 9, 1], [ax + 11, 5, 2]]) {   // lichen beards
    let y = 0; for (let yy = base - 8; yy > 0; yy--) if (opq(p, x, yy)) { y = yy; break; }
    if (y) strand(F, x, y + 1, len, LICHEN, f, 1, ph);
  }
  frond(F, ax - 13, base - 1, -0.9, 7, FERN, 0, 0); frond(F, ax - 13, base - 1, 0.2, 8, FERN, 0, 1); frond(F, ax + 16, base - 1, 0.9, 6, FERN, 0, 2);
  frond(F, ax - 4, base - 42, -0.6, 4, FERN_L, 0, 3); frond(F, ax - 4, base - 42, 0.5, 4, FERN_L, 0, 1);
  outline(F, FERN[0], FERN[1]); p.draw(F);
}

// --- fallen mossy log ------------------------------------------------------------------------
// 40 x 20, anchor (20, 18)
function logMoss(p) {
  groundShadow(p, 21, 16.5, 17, 2.8);
  const L = layer(p), x0 = 5, x1 = 34, cy = 10, ry = 5.5;
  for (let x = x0; x <= x1; x++) for (let y = Math.round(cy - ry); y <= Math.round(cy + ry); y++) {
    const t = (y - (cy - ry)) / (2 * ry); let i = t < 0.2 ? 4 : t < 0.45 ? 3 : t < 0.8 ? 2 : 1;
    if (hash2(x >> 1, y, 1011) < 0.18) i = Math.max(1, i - 1);
    L.set(x, y, BARK[i]);
  }
  for (let x = x0 + 3; x < x1; x += 4 + (x % 3)) for (let y = Math.round(cy - 2); y <= Math.round(cy + 3); y++) if (hash2(x, y, 1013) < 0.7) L.set(x, y, BARK[1]);   // bark cracks
  // broken end: hollow with rings
  eachEllipse(x0, cy, 3, ry, (x, y, dx, dy, d) => L.set(x, y, d < 0.3 ? '#0e0a0e' : d < 0.55 ? PLANK[2] : Math.round(Math.sqrt(d) * 4) % 2 ? PLANK[4] : PLANK[5]));
  // moss blanket over the top
  for (let x = x0 + 2; x <= x1; x++) {
    const h = 2 + Math.round(1.5 + Math.sin(x * 0.45) * 1.2 + hash2(x, 0, 1015));
    for (let k = 0; k < h; k++) { const y = Math.round(cy - ry) + k; if (opq(L, x, y)) L.set(x, y, k === 0 ? MS.li : k === h - 1 ? MS.sh : k === 1 ? MS.hi : MS.base); }
    if (hash2(x, 1, 1016) < 0.3) L.set(x, Math.round(cy - ry) + h, MS.dk);
  }
  // glowing shelf fungi + a fern on top + a sprouting sapling
  for (const [x, y] of [[24, 13], [27, 12], [14, 14]]) { L.set(x, y, CAP[5]); L.set(x + 1, y, CAP[4]); L.set(x + 2, y, CAP[3]); L.set(x, y + 1, CAP[2]); L.set(x + 1, y + 1, CAP[1]); L.set(x, y - 1, CAP[6]); }
  outline(L, BARK[0], BARK[1]); p.draw(L);
  const F = layer(p);
  frond(F, 30, 5, -0.8, 5, FERN, 0, 0); frond(F, 30, 5, 0.1, 6, FERN, 0, 1); frond(F, 30, 5, 0.9, 5, FERN, 0, 2);
  frond(F, 17, 5, -0.3, 4, FERN_L, 0, 3); frond(F, 17, 5, 0.6, 4, FERN_L, 0, 1);
  outline(F, FERN[0], FERN[1]); p.draw(F);
}

// --- moss shrine (lore) -------------------------------------------------------------------
// 28 x 36, anchor (14, 34). A small stone stele under a moss-thatched stone roof; a carved
// spiral-and-leaf sigil glows faintly; offerings of glowcaps and a pebble stack at its foot.
function shrine(p) {
  const cx = 14, base = 34;
  groundShadow(p, cx + 2, base - 1, 12, 2.6);
  const L = layer(p);
  // plinth: two stacked slabs
  for (let y = base - 6; y < base; y++) for (let x = cx - 10; x <= cx + 10; x++) L.set(x, y, y === base - 6 ? STN[5] : x < cx - 8 ? STN[4] : x > cx + 8 ? STN[2] : y > base - 3 ? STN[2] : STN[3]);
  for (let y = base - 10; y < base - 6; y++) for (let x = cx - 8; x <= cx + 8; x++) L.set(x, y, y === base - 10 ? STN[6] : x < cx - 6 ? STN[5] : x > cx + 6 ? STN[3] : STN[4]);
  // stele body
  for (let y = 12; y < base - 10; y++) for (let x = cx - 6; x <= cx + 6; x++) {
    const u = (x - (cx - 6)) / 12; L.set(x, y, u < 0.15 ? STN[5] : u < 0.55 ? STN[4] : u < 0.85 ? STN[3] : STN[2]);
  }
  // carved niche with the glowing sigil
  for (let y = 14; y < 23; y++) for (let x = cx - 4; x <= cx + 4; x++) L.set(x, y, y === 14 || x === cx - 4 ? STN[1] : x === cx + 4 || y === 22 ? STN[3] : STN[2]);
  const SG = ['#2a6a5a', '#4ab090', '#8ef0c8', '#d8fff0'];
  for (const [x, y, c] of [[cx, 16, 3], [cx - 1, 17, 2], [cx + 1, 17, 2], [cx - 2, 18, 1], [cx + 2, 18, 2], [cx, 18, 3], [cx - 1, 19, 2], [cx + 1, 19, 1], [cx, 20, 2], [cx, 21, 1], [cx - 2, 16, 0], [cx + 2, 16, 0]]) L.set(x, y, SG[c]);
  // roof: wide stone cap with moss thatch on top
  for (let y = 6; y < 12; y++) {
    const hw = 9 + (y - 6) * 0.6;
    for (let x = Math.round(cx - hw); x <= Math.round(cx + hw); x++) L.set(x, y, y === 11 ? STN[1] : y === 10 ? STN[3] : x < cx - hw + 2 ? STN[5] : STN[4]);
  }
  for (let x = cx - 9; x <= cx + 9; x++) {
    const h = 2 + Math.round(hash2(x, 0, 1031) * 2 + (Math.abs(x - cx) < 6 ? 1 : 0));
    for (let k = 0; k < h; k++) L.set(x, 7 - k + (Math.abs(x - cx) > 7 ? 1 : 0), k === h - 1 ? MS.li : k === 0 ? MS.sh : MS.hi);
    if (hash2(x, 1, 1032) < 0.35) { L.set(x, 8, MS.base); if (hash2(x, 2, 1033) < 0.5) L.set(x, 9, MS.sh); }   // drips
  }
  L.set(cx - 3, 2, MS.tip); L.set(cx + 2, 3, MS.tip);
  mossCoat(L, 0, base - 11, p.w - 1, base - 6, 1035, 0.3);
  // offerings: glowcaps on a leaf, pebble stack
  L.set(cx - 2, base - 11, '#3a6a3a'); L.set(cx - 1, base - 11, '#4a8a44'); L.set(cx, base - 11, '#3a6a3a');
  glowcap(L, cx - 1, base - 12, 0);
  for (const [x, y, r] of [[cx + 6, base - 11, 2], [cx + 6, base - 13, 1.5], [cx + 6, base - 15, 1]]) eachEllipse(x, y, r + 0.3, r * 0.7, (px, py, dx, dy) => L.set(px, py, dy < -0.2 ? STN[6] : dx > 0.3 ? STN[3] : STN[5]));
  outline(L, STN[0], STN[1]); p.draw(L);
  const F = layer(p);
  frond(F, cx - 9, base, -1.0, 6, FERN, 0, 0); frond(F, cx - 9, base, -0.3, 6, FERN, 0, 1); frond(F, cx + 10, base, 0.8, 6, FERN, 0, 2);
  outline(F, FERN[0], FERN[1]); p.draw(F);
}

// --- lantern flowers ------------------------------------------------------------------------
// 18 x 20, anchor (9, 19)
function glowFlower(p, v) {
  groundShadow(p, 10, 18.5, 6, 1.6);
  const L = layer(p);
  const leaves = [[4, 18, -1], [13, 18, 1], [7, 17, -1], [11, 16, 1]];
  for (const [x, y, s] of leaves) { L.set(x, y, FERN[3]); L.set(x + s, y - 1, FERN[4]); L.set(x + s * 2, y - 1, FERN[5]); L.set(x + s, y, FERN[2]); }
  if (v === 0) {
    // arching stems with drooping bell lanterns
    const stems = [[9, 18, 3, 4, 5], [9, 18, -3, 6, 7], [10, 18, 1, 9, 4]];
    for (const [x0, y0, dx, h, hang] of stems) {
      let x = x0, y = y0;
      for (let k = 0; k < h + 3; k++) { const t = k / (h + 3); x = Math.round(x0 + dx * t * t); y = y0 - k; L.set(x, y, FERN[3]); }
      const bx = x + Math.sign(dx || 1), by = y + 1;
      L.set(bx, by - 1, FERN[3]);
      // bell: 3 wide, glowing amber with a bright core
      L.set(bx - 1, by, AMBER[3]); L.set(bx, by, AMBER[4]); L.set(bx + 1, by, AMBER[3]);
      L.set(bx - 1, by + 1, AMBER[4]); L.set(bx, by + 1, AMBER[5]); L.set(bx + 1, by + 1, AMBER[3]);
      L.set(bx - 1, by + 2, AMBER[2]); L.set(bx, by + 2, AMBER[4]); L.set(bx + 1, by + 2, AMBER[2]);
      if (hang > 5) L.set(bx, by + 3, AMBER[5]);
    }
  } else {
    // starry amber blossoms on short stems
    for (const [x, y] of [[5, 10], [9, 7], [13, 10], [7, 13], [12, 14]]) {
      for (let yy = y + 1; yy < 18; yy++) L.set(x, yy, FERN[3]);
      L.set(x, y - 1, AMBER[4]); L.set(x - 1, y, AMBER[4]); L.set(x + 1, y, AMBER[3]); L.set(x, y + 1, AMBER[3]); L.set(x, y, AMBER[5]);
      L.set(x - 1, y - 1, AMBER[3]); L.set(x + 1, y + 1, AMBER[2]);
    }
  }
  outline(L, FERN[0], FERN[1]); p.draw(L);
}

// --- mossy boulder ------------------------------------------------------------------------
// 26 x 22, anchor (13, 20)
function boulderMoss(p) {
  const cx = 12, base = 20;
  groundShadow(p, cx + 3, base - 1, 12, 3);
  const L = layer(p);
  eachEllipse(cx, 12, 10, 8, (x, y, dx, dy, d) => {
    if (dy > 0.8 && Math.abs(dx) > 0.55) return;
    const n = Math.sqrt(Math.max(0, 1 - d)), Lt = -dx * 0.55 - dy * 0.7 + n * 0.45 + (hash2(x, y, 1041) - 0.5) * 0.25;
    L.set(x, y, STN[Lt < -0.3 ? 2 : Lt < 0.1 ? 3 : Lt < 0.45 ? 4 : 5]);
  });
  eachEllipse(cx + 6, 15, 5, 4.5, (x, y, dx, dy, d) => {            // second smaller stone
    const Lt = -dx * 0.5 - dy * 0.7 + (hash2(x, y, 1042) - 0.5) * 0.25; if (!opq(L, x, y) || dx > -0.2) L.set(x, y, STN[Lt < -0.2 ? 2 : Lt < 0.25 ? 3 : 4]);
  });
  for (let y = 9; y < 18; y++) if (opq(L, cx + 2, y) && hash2(y, 0, 1043) < 0.8) L.set(cx + 2 + (y > 13 ? 1 : 0), y, STN[1]);   // crack
  // moss cap
  eachEllipse(cx - 1, 7.5, 8, 4.5, (x, y, dx, dy) => { if (opq(L, x, y) && hash2(x, y, 1045) < 0.93) L.set(x, y, dx + dy < -0.6 ? MS.tip : dy > 0.35 ? MS.sh : dx > 0.4 ? MS.base : MS.hi); });
  for (let x = cx - 8; x < cx + 8; x++) { const y = 10 + Math.round(hash2(x, 0, 1047) * 3); if (opq(L, x, y) && hash2(x, 1, 1048) < 0.5) { L.set(x, y, MS.base); L.set(x, y + 1, MS.sh); } }
  L.set(cx - 4, 5, MS.sun); L.set(cx - 3, 4, MS.sun);
  glowcap(L, cx + 9, base - 1, 0);
  outline(L, STN[0], STN[1]); p.draw(L);
  const F = layer(p); frond(F, cx - 7, base - 1, -1.1, 5, FERN, 0, 0); frond(F, cx - 7, base - 1, -0.4, 5, FERN, 0, 2);
  outline(F, FERN[0], FERN[1]); p.draw(F);
}

// --- fireflies ---------------------------------------------------------------------------
// 28 x 30, anchor (14, 26): five motes drifting on small loops; a 2-step glow halo each.
const FLY_PATHS = [[6, 8, 0], [17, 4, 1], [22, 13, 2], [10, 16, 3], [15, 11, 2]];
function fireflies(p, v, f) {
  FLY_PATHS.forEach(([x0, y0, ph], i) => {
    const a = (f + ph) / 4 * TAU, x = Math.round(x0 + Math.cos(a) * 2), y = Math.round(y0 + Math.sin(a * (i % 2 ? 1 : -1)) * 1.5);
    const on = (f + i) % 4 !== 3 || i % 2;                          // twinkle: some blink off for a frame
    if (!on) { p.set(x, y, '#a0d86070'); return; }
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) p.set(x + dx, y + dy, '#d8f08070');
    for (const [dx, dy] of [[1, 1], [-1, -1], [1, -1], [-1, 1], [2, 0], [-2, 0], [0, 2], [0, -2]]) p.set(x + dx, y + dy, '#c8f07030');
    p.set(x, y, FIREFLY[0]);
  });
}

// --- rope bridge deck --------------------------------------------------------------------
// 16 x 40 per column, anchor (8, 20): the deck covers the placement tile and the one below
// (y -16..+16 around the anchor); rope rails + ties above/below, a soft shadow on the water.
function ropeBridge(p) {
  const top = 4, bot = 36;
  // planks across the walking direction (vertical boards 3px wide + 1px gap), worn tones
  for (let x = 0; x < 16; x++) {
    const b = x >> 2, u = x & 3, tone = hash2(b, 0, 1061);
    for (let y = top; y < bot; y++) {
      let c = u === 3 ? PLANK[1] : u === 0 ? PLANK[5] : tone < 0.33 ? PLANK[3] : tone < 0.7 ? PLANK[4] : mix(PLANK[3], PLANK[4], 0.5);
      if (u !== 3 && hash2(x, y >> 2, 1062 + b) < 0.08) c = PLANK[2];                   // grain
      if (y === top || y === top + 1) c = u === 3 ? PLANK[0] : PLANK[2];                // shade under the north rope
      if (y === bot - 1) c = PLANK[1];
      p.set(x, y, c);
    }
    if (u === 1) { p.set(x, top + 4, '#3a3036'); p.set(x, bot - 5, '#3a3036'); }       // pegs on the stringers
  }
  // moss creeping on the boards
  for (let i = 0; i < 4; i++) { const x = Math.floor(hash2(i, 1, 1063) * 15), y = top + 2 + Math.floor(hash2(1, i, 1064) * 28); if ((x & 3) !== 3) { p.set(x, y, MS.base); p.set(x, y + 1, MS.sh); } }
  // rope rails: north (behind, at the top) + south (front); twisted strands with ties to the planks
  for (const ry of [1, bot - 2]) for (let x = 0; x < 16; x++) {
    const sag = Math.round(Math.sin((x / 16) * Math.PI) * 1);
    p.set(x, ry + sag, (x + ry) % 3 === 0 ? ROPE[4] : ROPE[3]); p.set(x, ry + sag + 1, ROPE[1]);
    if ((x & 3) === 1) { p.set(x, ry + sag + 2, ROPE[2]); p.set(x, ry + sag - 1, ROPE[2]); }
  }
  for (let x = 0; x < 16; x++) { p.set(x, bot + 1, '#0a141a66'); p.set(x, bot + 2, '#0a141a33'); }
}

// --- waterfall ------------------------------------------------------------------------------
// 40 x 48, anchor (20, 34): placed on the open tile at the foot of a 2-tile cliff face. Water
// curls over the lip at the cliff rim (~30px above the anchor), falls as long vertical streaks
// that scroll 3px per frame (period 12 -> seamless 4-frame loop) and churns into foam with mist
// puffs at the pool. Edge columns are translucent so the cliff shows through.
const STREAK = [2, 0, 1, 0, 2, 1, 0, 2, 0, 1, 1, 0];
function waterfall(p, v, f) {
  const x0 = 8, x1 = 31, top = 3, foot = 34, w = x1 - x0;
  for (let x = x0; x <= x1; x++) {
    const i = x - x0, kind = STREAK[i % STREAK.length], len = kind === 2 ? 7 : 5;
    const off = (i * 5 + Math.floor(hash2(i, 0, 1071) * 4)) % 12;
    const u = i / w, vol = u < 0.25 ? 1 : u < 0.6 ? 0 : u < 0.85 ? -1 : -2;      // lit left, shaded right
    for (let y = top + 3; y < foot; y++) {
      const k = ((y - f * 3 + off) % 12 + 12) % 12;
      let c = vol > 0 ? FALL[4] : vol === 0 ? FALL[3] : vol === -1 ? FALL[2] : FALL[1];
      if (kind && k < len) c = k === len - 1 && kind === 2 && vol >= 0 ? FALL[6] : FALL[Math.min(6, Math.max(2, (kind === 2 ? 5 : 4) + Math.min(0, vol)))];
      if (y > foot - 7 && hash2(x, y + f * 7, 1072) < (y - (foot - 7)) * 0.1) c = FALL[5];   // churn near the pool
      p.set(x, y, i === 0 || i === w ? c + '90' : c);
    }
  }
  // lip: dark water edge, bright curl, a thin falling front
  for (let x = x0; x <= x1; x++) { p.set(x, top + 1, FALL[2]); p.set(x, top + 2, (x + f) % 5 ? FALL[5] : FALL[6]); p.set(x, top + 3, FALL[4]); }
  // mossy stones framing the lip
  for (const [cx, cy, r] of [[x0 - 1, top + 3, 3.6], [x1 + 2, top + 2, 4]]) {
    eachEllipse(cx, cy, r, r * 0.85, (x, y, dx, dy) => { if (x < x0 || x > x1) p.set(x, y, dy < -0.45 ? MS.hi : dy < -0.2 ? MS.sh : dx + dy < -0.2 ? STN[5] : dx + dy > 0.6 ? STN[2] : STN[4]); });
  }
  // foam + spray at the foot
  for (let y = foot - 3; y < foot + 10; y++) for (let x = x0 - 7; x <= x1 + 7; x++) {
    const dx = (x - 19.5) / 19, dy = (y - (foot + 2)) / 6, d = dx * dx + dy * dy;
    if (d > 1) continue;
    const n = hash2(x + f * 5, y, 1073) + (1 - d) * 0.55;
    if (n > 1.05) p.set(x, y, FALL[6]); else if (n > 0.82) p.set(x, y, FALL[5]); else if (n > 0.62) p.set(x, y, FALL[4] + 'b0'); else if (d < 0.8) p.set(x, y, '#bce8da38');
  }
  // mist puffs drifting up
  for (let i = 0; i < 4; i++) {
    const st = (f + i) % 4, x = 5 + i * 10 + (i % 2 ? st : -st), y = foot - 4 - st * 3;
    p.set(x, y, '#f2fff860'); p.set(x + 1, y, '#f2fff840'); p.set(x, y - 1, '#f2fff830');
  }
}

// --- extras for richer composition ------------------------------------------------------------
// moss_patch (decal): soft cushion of glowing moss over any ground. 16 x 16
function mossPatch(p, v) {
  const r = mulberry32(1081 + v);
  for (let i = 0; i < 7; i++) {
    const cx = 3 + r() * 10, cy = 3 + r() * 10, rad = 1.6 + r() * 1.6;
    eachEllipse(cx, cy, rad, rad * 0.8, (x, y, dx, dy, d) => p.set(x, y, d > 0.7 && dx + dy > 0.3 ? MS.sh : -dx - dy > 0.6 ? MS.li : MS.hi));
  }
  if (v === 1) { p.set(6, 6, MS.glow); p.set(10, 9, MS.glow); p.set(7, 7, MS.glowDk); }
}
// stump_moss: old cut stump swallowed by moss, 22 x 18, anchor (11, 17)
function stumpMoss(p) {
  groundShadow(p, 12, 16, 9, 2.4);
  const L = layer(p), cx = 10.5;
  for (let y = 7; y <= 16; y++) { const hw = 5.5 + (y > 13 ? (y - 13) * 1.2 : 0); for (let x = Math.round(cx - hw); x < Math.round(cx + hw); x++) { const u = (x - cx + hw) / (2 * hw); L.set(x, y, BARK[u < 0.25 ? 4 : u < 0.55 ? 3 : u < 0.8 ? 2 : 1]); } }
  eachEllipse(cx, 6.5, 5.5, 2.6, (x, y, dx, dy, d) => L.set(x, y, Math.sqrt(d) > 0.8 ? PLANK[3] : Math.round(Math.sqrt(d) * 5) % 2 ? PLANK[5] : PLANK[6]));
  mossCoat(L, 0, 0, p.w - 1, p.h - 1, 1091, 0.7);
  for (let y = 9; y < 16; y++) if (hash2(y, 0, 1093) < 0.7) L.set(Math.round(cx - 5), y, MS.base);
  glowcap(L, 16, 15, 0); glowcap(L, 14, 16, 0);
  outline(L, BARK[0], BARK[1]); p.draw(L);
}
// hanging_moss: lichen curtain hanging from a branch stub on a cliff face, 20 x 30, anchor (10, 29)
function hangingMoss(p, v, f) {
  const L = layer(p);
  for (let x = 2; x < 18; x++) { L.set(x, 1, BARK[3]); L.set(x, 2, BARK[1]); }
  L.set(1, 1, BARK[4]);
  for (let i = 0; i < 9; i++) { const x = 3 + i * 2 - (i > 4 ? 1 : 0); strand(L, x, 3, 8 + Math.floor(hash2(i, 0, 1101) * 16), LICHEN, f, 1, i & 3); }
  outline(L, '#2a3a30', '#3a4e40'); p.draw(L);
}

// --- registry: [painter(p, v, f), w, h, ox, oy] -------------------------------------------------
const ART = {
  tree_giant: [giantTree, 104, 124, 52, 118],
  tree_moss: [mossTree, 56, 74, 28, 70],
  fern: [fern, 22, 17, 11, 16],
  mushroom_big: [p => bigMushroom(p), 24, 31, 12, 30],
  mushroom_cluster: [(p, v) => mushroomCluster(p, v), 18, 15, 9, 14],
  glowcap_patch: [p => glowcapPatch(p), 22, 15, 11, 14],
  root_arch: [rootArch, 64, 48, 32, 46],
  log_moss: [p => logMoss(p), 40, 20, 20, 18],
  stone_shrine: [p => shrine(p), 28, 36, 14, 34],
  glow_flower: [(p, v) => glowFlower(p, v), 18, 20, 9, 19],
  boulder_moss: [p => boulderMoss(p), 26, 22, 13, 20],
  fireflies: [fireflies, 28, 30, 14, 26],
  rope_bridge: [p => ropeBridge(p), 16, 40, 8, 20],
  waterfall: [waterfall, 40, 46, 20, 34],
  moss_patch: [(p, v) => mossPatch(p, v), 16, 16, 8, 16],
  stump_moss: [p => stumpMoss(p), 22, 18, 11, 17],
  hanging_moss: [hangingMoss, 20, 30, 10, 29],
};
export const MOSSLIGHT_ART = ART;
// several bakers so the atlas loader can yield between them (smooth loading on low-end phones)
for (const ids of chunks(Object.keys(ART), 4)) registerBaker('zone:mosslight', A => bakeProps(A, ART, DEFS, ids));
