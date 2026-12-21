// Painted parchment world map (pixel art, 384x240 art px) shared by the map and travel screens.
// Owner: UI screens B. Surface regions are drawn as ink + watercolour washes on parchment; the front
// edge of the valley is cut away to show the underground layers (Emberdeep, Verdant Hollow, The Vein
// Below) with the shafts that connect them. Locked zones are veiled by "unexplored" parchment clouds.
// Painted once per session (base) and composited per locked-zone set (cached).
import { PixelCanvas, makeCanvas } from '../../art/pixel.js';
import { P } from '../../art/palette.js';
import { fbm, bayer } from '../../art/noise.js';
import { hash2 } from '../../core/rng.js';

export const WM_W = 384, WM_H = 240;
const GROUND_Y = 150;            // front cut edge (surface above, underground cross-section below)
// Zone anchors (art px) and veil radius. under: drawn in the cross-section.
export const ZONE_POS = {
  greenhaven: { x: 182, y: 108, r: 34 },
  mosslight:  { x: 300, y: 106, r: 34 },
  sunscar:    { x: 66,  y: 110, r: 42 },
  frostglass: { x: 302, y: 44,  r: 36 },
  starfall:   { x: 116, y: 40,  r: 34 },
  emberdeep:  { x: 176, y: 188, r: 30, under: true },
  verdant:    { x: 298, y: 190, r: 28, under: true },
  veinbelow:  { x: 214, y: 222, r: 30, under: true },
};
// Routes between neighbouring zones (art px polylines). kind: road | shaft | tunnel
export const ROUTES = [
  { a: 'greenhaven', b: 'sunscar', kind: 'road', pts: [[176, 114], [152, 122], [126, 116], [100, 113], [74, 112]] },
  { a: 'greenhaven', b: 'mosslight', kind: 'road', pts: [[190, 110], [216, 108], [236, 111], [252, 111], [272, 106], [294, 106]] },
  { a: 'mosslight', b: 'frostglass', kind: 'road', pts: [[302, 100], [310, 86], [300, 72], [304, 54]] },
  { a: 'frostglass', b: 'starfall', kind: 'road', pts: [[294, 42], [266, 30], [232, 26], [196, 32], [160, 28], [126, 38]] },
  { a: 'greenhaven', b: 'emberdeep', kind: 'shaft', pts: [[176, 102], [172, 128], [172, 150], [172, 176]] },
  { a: 'mosslight', b: 'verdant', kind: 'shaft', pts: [[292, 112], [288, 134], [288, 150], [290, 178]] },
  { a: 'emberdeep', b: 'veinbelow', kind: 'tunnel', pts: [[188, 196], [196, 206], [206, 214]] },
];

const C = {
  ink: '#3a2618', sepia: '#5c4630', sepiaLo: '#8a6c48', paper: P.parchment,
};
const rnd = (x, y, s) => hash2(x | 0, y | 0, s);
const lerp = (a, b, k) => a + (b - a) * k;
const groundY = x => GROUND_Y + Math.round(Math.sin(x * 0.045) * 2 + Math.sin(x * 0.13 + 1.7) * 1.2);

// ---------------------------------------------------------------------------------------------
// primitives on PixelCanvas
function wash(p, x, y, c, a) { p.blend(x, y, c, a); }
function blob(p, cx, cy, rx, ry, col, alpha, seed, rough = 0.35, edge = 0.18) {
  for (let y = Math.floor(cy - ry * 1.4); y <= cy + ry * 1.4; y++) for (let x = Math.floor(cx - rx * 1.4); x <= cx + rx * 1.4; x++) {
    const dx = (x - cx) / rx, dy = (y - cy) / ry; const d = Math.sqrt(dx * dx + dy * dy) + (fbm(x, y, { seed, scale: 10, octaves: 2 }) - 0.5) * rough;
    if (d >= 1) continue;
    const a = d > 0.84 ? alpha + edge : alpha;       // watercolour edge darkening
    if (bayer(x, y) < 0.92) wash(p, x, y, col, Math.min(1, a));
  }
}
function dashed(p, pts, col, on = 2, off = 2, w = 1) {
  let k = 0;
  for (let i = 0; i < pts.length - 1; i++) {
    const [x0, y0] = pts[i], [x1, y1] = pts[i + 1]; const n = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0));
    for (let s = 0; s <= n; s++, k++) {
      if (k % (on + off) >= on) continue;
      const x = Math.round(lerp(x0, x1, s / n)), y = Math.round(lerp(y0, y1, s / n));
      p.set(x, y, col); if (w > 1) p.set(x, y + 1, col);
    }
  }
}
function mountain(p, x, y, w, hgt, snow = false, seed = 0) {
  // side-view peak: lit left flank, hatched right flank, ink outline
  const apex = x + Math.round((rnd(x, y, seed) - 0.5) * w * 0.3);
  for (let j = 0; j <= hgt; j++) {
    const yy = y - j; const k = j / hgt;
    const l = Math.round(lerp(x - w / 2, apex, k)), r = Math.round(lerp(x + w / 2, apex, k));
    for (let xx = l; xx <= r; xx++) {
      const left = xx <= apex;
      let c = left ? P.stone[5] : P.stone[4];
      if (!left && (xx + yy) % 3 === 0) c = P.stone[3];
      if (snow && k > 0.55 - rnd(xx, 1, seed) * 0.12) c = left ? P.snow[6] : P.snow[4];
      else if (!snow && k < 0.25 && left) c = '#b4a58a';
      p.blend(xx, yy, c, 0.92);
    }
    p.set(l, yy, C.ink); p.set(r, yy, C.ink);
  }
  p.set(apex, y - hgt - 1, C.ink);
  // ridge line from apex down the middle
  for (let j = 0; j < hgt * 0.6; j++) p.set(apex + Math.round(j * 0.35), y - hgt + j, j % 2 ? P.stone[2] : C.sepia);
}
function tree(p, x, y, kind = 0, seed = 0) {
  if (kind === 1) { // pine
    const g = P.leaf;
    for (let j = 0; j < 6; j++) { const hw = Math.floor(j / 2) + 1; for (let i = -hw; i <= hw; i++) p.set(x + i, y - 7 + j, i < 0 ? g[4] : i === 0 ? g[3] : g[2]); p.set(x - hw - 1, y - 7 + j, g[0]); p.set(x + hw + 1, y - 7 + j, g[0]); }
    p.set(x, y - 8, g[0]); p.set(x, y - 1, P.wood[2]); p.set(x, y, P.wood[1]);
    return;
  }
  const g = kind === 2 ? P.moss : P.leaf;
  for (let j = -3; j <= 3; j++) for (let i = -3; i <= 3; i++) {
    const d = i * i + j * j; if (d > 10) continue;
    const c = d >= 8 ? g[0] : (i + j < -1 ? g[5] : i + j > 2 ? g[2] : g[4 - (rnd(x + i, y + j, seed) > 0.8 ? 1 : 0)]);
    p.set(x + i, y - 4 + j, c);
  }
  p.set(x, y, P.wood[1]); p.set(x, y + 1, P.wood[0]);
}
function house(p, x, y, roof = P.red, wide = 5) {
  const hw = wide >> 1;
  p.rect(x - hw, y - 3, wide, 3, P.parchment[5]); p.set(x - hw + 1, y - 2, P.wood[2]);
  for (let j = 0; j < 3; j++) for (let i = -hw - 1 + j; i <= hw + 1 - j; i++) p.set(x + i, y - 4 - j, j === 0 ? roof[2] : roof[3 + (i < 0 ? 1 : 0)]);
  p.hline(x - hw - 1, x + hw + 1, y - 4, roof[1]);
  p.frame(x - hw - 1, y - 3, wide + 2, 4, C.ink); p.set(x, y - 7, C.ink); p.set(x - hw - 2, y - 4, C.ink); p.set(x + hw + 2, y - 4, C.ink);
}
function star(p, x, y, c, big = false) {
  p.set(x, y, c); p.set(x - 1, y, c); p.set(x + 1, y, c); p.set(x, y - 1, c); p.set(x, y + 1, c);
  if (big) { p.set(x - 2, y, c); p.set(x + 2, y, c); p.set(x, y - 2, c); p.set(x, y + 2, c); p.set(x, y, P.white); }
}

// ---------------------------------------------------------------------------------------------
function paintBase() {
  const W = WM_W, H = WM_H, p = new PixelCanvas(W, H), pa = C.paper;
  // parchment with stains, fibres and a darker burnt margin
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const n = fbm(x, y, { seed: 3, scale: 46, octaves: 3 }), g = fbm(x, y, { seed: 9, scale: 6, octaves: 2 });
    const edge = Math.min(x, y, W - 1 - x, H - 1 - y) + (fbm(x, y, { seed: 5, scale: 9, octaves: 2 }) - 0.5) * 8;
    let c = n > 0.56 ? pa[5] : n < 0.4 ? pa[3] : pa[4];
    if (g > 0.66 && bayer(x, y) < 0.35) c = pa[3];
    if (edge < 16 && bayer(x, y) < (16 - edge) / 22) c = pa[3];
    if (edge < 8 && bayer(x, y) < (8 - edge) / 9) c = pa[2];
    if (edge < 3.5) c = edge < 1.6 ? null : pa[1];
    if (c) p.set(x, y, c);
  }
  // fold creases
  for (const fx of [128, 256]) for (let y = 4; y < H - 4; y++) if (bayer(fx, y) < 0.6) { p.blend(fx, y, pa[2], 0.35); p.blend(fx + 1, y, pa[5], 0.35); }
  for (let x = 4; x < W - 4; x++) if (bayer(x, 120) < 0.6) { p.blend(x, 120, pa[2], 0.25); p.blend(x, 121, pa[5], 0.25); }

  // ---- regional washes (surface) ----
  blob(p, 186, 108, 58, 30, P.grass[5], 0.34, 21);                      // Greenhaven valley
  blob(p, 300, 108, 50, 30, P.leaf[3], 0.4, 22);                        // Mosslight woods
  blob(p, 70, 108, 60, 34, P.sand[4], 0.5, 23);                         // Sunscar desert
  blob(p, 52, 122, 26, 12, P.canyon[4], 0.32, 24);                      // red canyon
  blob(p, 302, 44, 56, 26, P.snow[4], 0.42, 25);                        // Frostglass snowfield
  blob(p, 116, 40, 38, 24, P.cosmic[4], 0.3, 26);                       // Starfall glow
  blob(p, 212, 46, 52, 20, P.stone[5], 0.26, 27, 0.5);                  // central highlands
  // river from the northern glaciers down into the Mosslight shaft
  const river = [[262, 2], [258, 20], [250, 40], [254, 60], [246, 80], [244, 98], [248, 112], [258, 126], [276, 138], [288, 146]];
  for (let i = 0; i < river.length - 1; i++) {
    const [x0, y0] = river[i], [x1, y1] = river[i + 1]; const n = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0));
    for (let s = 0; s <= n; s++) {
      const x = lerp(x0, x1, s / n), y = lerp(y0, y1, s / n), w = 1.6 + i * 0.22;
      for (let dx = -Math.ceil(w) - 1; dx <= Math.ceil(w) + 1; dx++) {
        const xx = Math.round(x + dx), yy = Math.round(y); const ad = Math.abs(dx);
        if (ad <= w) p.set(xx, yy, ad < w - 1 ? (rnd(xx, yy, 4) > 0.85 ? P.water[5] : P.water[4]) : P.water[3]);
        else if (ad <= w + 1 && !(p.get(xx, yy) >>> 24 && (p.get(xx, yy) & 0xffffff) === 0)) p.set(xx, yy, P.water[2]);
      }
    }
  }
  // a frozen lake in Frostglass, an oasis in Sunscar, a pond in Greenhaven
  blob(p, 322, 58, 12, 5, P.ice[4], 0.85, 31, 0.2, 0.1); blob(p, 322, 57, 7, 2, P.ice[5], 0.7, 32, 0.2, 0);
  blob(p, 46, 98, 7, 4, P.water[4], 0.9, 33, 0.25, 0.1);
  for (const [x, y] of [[40, 96], [52, 95], [44, 101]]) { p.set(x, y, P.green[3]); p.set(x, y - 1, P.green[4]); p.set(x - 1, y - 1, P.green[4]); p.set(x + 1, y - 1, P.green[4]); p.set(x, y - 2, P.green[2]); }

  // ---- northern mountains (back to front) ----
  const peaks = [];
  for (let i = 0; i < 46; i++) {
    const x = 16 + rnd(i, 1, 41) * 352, y = 18 + rnd(i, 2, 41) * 50;
    if (Math.hypot(x - 116, (y - 40) * 1.3) < 30) continue;                  // keep the crater clear
    if (Math.hypot(x - 302, (y - 44) * 1.5) < 14) continue;
    if (y > 58 && Math.abs(x - 182) < 60) continue;                         // valley stays open
    if (x > 240 && x < 268 && y > 20) continue;                             // river gorge
    peaks.push([Math.round(x), Math.round(y), 10 + Math.round(rnd(i, 3, 41) * 12), 7 + Math.round(rnd(i, 4, 41) * 9)]);
  }
  peaks.sort((a, b) => a[1] - b[1]);
  for (const [x, y, w, hh] of peaks) mountain(p, x, y, w, hh, x > 262 || (x > 200 && y < 30), x);
  // Frostglass signature peaks
  mountain(p, 292, 50, 24, 22, true, 7); mountain(p, 314, 54, 20, 17, true, 8); mountain(p, 330, 46, 16, 13, true, 9);
  // ---- Starfall crater ----
  for (let y = 22; y <= 58; y++) for (let x = 90; x <= 142; x++) {
    const dx = (x - 116) / 24, dy = (y - 40) / 15, d = Math.sqrt(dx * dx + dy * dy) + (fbm(x, y, { seed: 51, scale: 5 }) - 0.5) * 0.12;
    if (d > 1.12) continue;
    if (d > 0.96) p.set(x, y, dy < 0 ? P.cosmic[5] : C.ink);              // rim
    else if (d > 0.84) p.set(x, y, dy < 0 ? P.cosmic[2] : P.cosmic[4]);
    else p.set(x, y, d < 0.35 ? P.cosmic[3] : (bayer(x, y) < 0.5 ? P.cosmic[1] : P.cosmic[2]));
  }
  p.ellipse(116, 41, 4, 3, P.cosmic[5]); p.ellipse(116, 41, 2, 1, P.white);            // fallen core
  for (const [x, y, b] of [[104, 34, 1], [128, 46, 0], [110, 48, 0], [124, 33, 1], [96, 26, 0], [140, 24, 1]]) star(p, x, y, b ? P.cosmic[5] : P.crystal[5], !!b);
  // ---- Sunscar: dunes, mesas, obelisk ----
  for (let i = 0; i < 14; i++) {
    const x = 30 + Math.round(rnd(i, 5, 61) * 76), y = 92 + Math.round(rnd(i, 6, 61) * 36), w = 6 + Math.round(rnd(i, 7, 61) * 6);
    for (let k = -w; k <= w; k++) { const yy = y - Math.round(Math.sqrt(Math.max(0, w * w - k * k)) * 0.35); p.set(x + k, yy, k < 0 ? P.sand[5] : P.sand[2]); if (k > 0 && k % 2) p.set(x + k, yy + 1, P.sand[3]); }
  }
  for (const [x, y, w] of [[24, 124, 14], [86, 128, 10]]) {             // mesas (flat-top buttes)
    for (let j = 0; j < 8; j++) for (let i = -w / 2; i <= w / 2; i++) p.set(x + i, y - j, j === 7 ? P.canyon[5] : (i < 0 ? P.canyon[4] : P.canyon[3]));
    p.hline(x - w / 2 - 1, x + w / 2 + 1, y - 8, C.ink); p.vline(x - w / 2 - 1, y - 8, y, C.ink); p.vline(x + w / 2 + 1, y - 8, y, C.ink);
  }
  p.rect(64, 96, 2, 9, P.sand[1]); p.set(64, 96, P.sand[3]); p.vline(63, 96, 104, C.ink); p.vline(66, 96, 104, C.ink); p.set(64, 95, C.ink); p.set(65, 95, C.ink);   // obelisk
  p.ellipse(80, 118, 3, 2, P.stone[6]); p.set(79, 117, C.ink); p.set(81, 117, C.ink);                                                                      // giant skull
  // ---- Mosslight forest + the great tree ----
  for (let i = 0; i < 70; i++) {
    const a = rnd(i, 8, 71) * Math.PI * 2, rr = Math.sqrt(rnd(i, 9, 71));
    const x = Math.round(302 + Math.cos(a) * rr * 50), y = Math.round(108 + Math.sin(a) * rr * 26);
    if (x < 266 || y > 140 || Math.hypot(x - 300, y - 104) < 7) continue;
    tree(p, x, y, rnd(i, 10, 71) > 0.8 ? 1 : 2, i);
  }
  for (let j = -6; j <= 6; j++) for (let i = -7; i <= 7; i++) { const d = i * i / 49 + j * j / 36; if (d < 1) p.set(300 + i, 98 + j, d > 0.75 ? P.moss[0] : (i + j < -3 ? P.moss[5] : P.moss[3])); }
  p.rect(299, 104, 3, 5, P.wood[2]); p.vline(298, 104, 108, C.ink); p.vline(302, 104, 108, C.ink);
  for (const [x, y] of [[296, 96], [303, 99], [299, 101]]) p.set(x, y, P.biolum[5]);
  // ---- Greenhaven: fields, village, windmill, quarry, orchards ----
  const fields = [[150, 116, 12, 6, P.grass[4]], [163, 118, 10, 5, P.yellow[4]], [148, 123, 9, 5, P.green[4]], [200, 118, 12, 6, P.yellow[3]], [214, 114, 8, 5, P.grass[3]], [204, 125, 10, 5, P.green[3]]];
  for (const [x, y, w, hh, c] of fields) { for (let j = 0; j < hh; j++) for (let i = 0; i < w; i++) p.blend(x + i, y + j, c, (i + j) % 2 ? 0.55 : 0.7); p.frame(x - 1, y - 1, w + 2, hh + 2, C.sepiaLo); for (let i = 1; i < w; i += 3) p.vline(x + i, y, y + hh - 1, C.sepiaLo); }
  for (const [x, y, r] of [[176, 110, P.red], [184, 108, P.blue], [190, 112, P.red], [180, 116, P.copper], [170, 114, P.red], [194, 106, P.purple]]) house(p, x, y, r);
  // windmill
  p.rect(206, 102, 3, 6, P.parchment[5]); p.frame(205, 101, 5, 8, C.ink);
  p.line(207, 101, 203, 97, C.sepia); p.line(207, 101, 211, 97, C.sepia); p.line(207, 101, 203, 105, C.sepia); p.line(207, 101, 211, 105, C.sepia);
  // quarry: grey bite into the hills north of the village
  blob(p, 178, 92, 14, 6, P.stone[3], 0.75, 81, 0.25, 0.15);
  for (let i = 0; i < 7; i++) { const x = 168 + i * 3; p.set(x, 88 + (i % 2), C.ink); }
  p.rect(176, 92, 4, 3, P.cave[1]); p.frame(175, 91, 6, 5, C.ink);   // mine mouth
  for (const [x, y] of [[158, 104], [162, 100], [208, 112], [214, 106], [196, 98], [152, 110], [220, 120]]) tree(p, x, y, 0, x);
  // ---- roads & bridges ----
  for (const r of ROUTES) if (r.kind === 'road') dashed(p, r.pts, C.sepia, 3, 2);
  // bridge over the river
  for (let i = 0; i < 9; i++) { p.set(243 + i, 109, C.ink); p.set(243 + i, 113, C.ink); p.vline(243 + i, 110, 112, i % 2 ? P.wood[4] : P.wood[3]); }

  // ---- front cut: underground cross-section ----
  for (let x = 2; x < W - 2; x++) {
    const gy = groundY(x);
    for (let y = gy; y < H - 2; y++) {
      if (!(p.get(x, y) >>> 24)) continue;                                   // keep the torn margin
      const d = y - gy, band = Math.floor((d + Math.round(fbm(x, y, { seed: 91, scale: 18 }) * 8)) / 11);
      const ramp = [P.earth[4], P.earth[3], P.canyon[3], P.earth[2], P.cave[3], P.cave[2], P.cave[1], P.cave[1]];
      let c = ramp[Math.min(ramp.length - 1, band)];
      const e = Math.min(x, W - 1 - x, H - 1 - y);
      if (e < 6 && bayer(x, y) < (6 - e) / 7) c = P.earth[1];
      if (rnd(x, y, 93) > 0.94) c = band < 4 ? P.earth[Math.max(0, Math.min(6, band + 1))] : P.cave[Math.min(6, 8 - band)];
      if (d > 2 && rnd(x, y, 97) > 0.988) { c = band < 4 ? P.stone[4] : P.cave[5]; if (p.get(x - 1, y) >>> 24 && x > 3) p.set(x - 1, y, band < 4 ? P.stone[2] : P.cave[0]); }   // pebbles
      p.set(x, y, c);
    }
    p.set(x, gy - 1, P.grass[4]); p.set(x, gy, P.grass[3]); p.set(x, gy + 1, bayer(x, gy) < 0.5 ? P.grass[2] : P.earth[3]);
    p.set(x, gy - 2, (x % 5) === 0 ? P.grass[5] : (p.get(x, gy - 2) >>> 24 ? p.get(x, gy - 2) : 0) || P.grass[5]);
    p.set(x, gy + 2, C.ink);
  }
  // strata lines
  for (const [yy, seed] of [[168, 1], [186, 2], [204, 3], [222, 4]]) for (let x = 6; x < W - 6; x++) { const y = yy + Math.round((fbm(x, 0, { seed: 95 + seed, scale: 24 }) - 0.5) * 10); if ((x + seed) % 7 < 5) p.blend(x, y, C.ink, 0.35); }
  // caverns
  const cave = (cx, cy, rx, ry, base, seed) => {
    for (let y = cy - ry - 2; y <= cy + ry + 2; y++) for (let x = cx - rx - 2; x <= cx + rx + 2; x++) {
      const dx = (x - cx) / rx, dy = (y - cy) / ry, d = Math.sqrt(dx * dx + dy * dy) + (fbm(x, y, { seed, scale: 6 }) - 0.5) * 0.25;
      if (d > 1.08) continue;
      p.set(x, y, d > 0.97 ? C.ink : (dy < -0.5 ? base[0] : base[1]));
    }
  };
  cave(176, 190, 34, 13, [P.cave[0], P.cave[1]], 101);
  for (let x = 160; x <= 196; x++) { const y = 198 + Math.round(Math.sin(x * 0.4)); for (let j = 0; j < 4; j++) p.set(x, y + j, j === 0 ? P.ember[6] : j === 1 ? P.ember[5] : P.ember[4]); }   // lava river
  for (const [x, y] of [[150, 184], [200, 182], [186, 187]]) { p.vline(x, y - 4, y, P.ember[3]); p.set(x, y - 5, P.ember[5]); }
  p.rect(168, 186, 2, 6, P.metal[2]); p.rect(176, 184, 7, 8, P.wood[2]); p.frame(175, 183, 9, 10, C.ink);                   // old drill + camp
  cave(298, 192, 30, 12, [P.biolum[0], P.biolum[1]], 102);
  for (let i = 0; i < 16; i++) { const x = 274 + Math.round(rnd(i, 11, 103) * 48), y = 190 + Math.round(rnd(i, 12, 103) * 10); p.set(x, y, P.biolum[5]); p.set(x, y + 1, P.biolum[3]); if (i % 3 === 0) { p.set(x - 1, y, P.biolum[4]); p.set(x + 1, y, P.biolum[4]); } }
  for (const [x, y] of [[286, 200], [306, 198], [296, 202]]) { p.vline(x, y - 5, y, P.crystal[4]); p.set(x, y - 6, P.crystal[5]); p.vline(x + 1, y - 3, y, P.crystal[3]); }
  for (let x = 284; x <= 312; x++) p.set(x, 203, P.water[4]);
  cave(214, 224, 38, 10, [P.cosmic[0], P.purple[0]], 104);
  for (let x = 180; x <= 248; x++) { const y = 226 + Math.round(Math.sin(x * 0.18) * 2); p.set(x, y, P.red[4]); if (x % 4 === 0) p.set(x, y - 1, P.red[5]); }           // the vein
  for (const x of [196, 206, 222, 232]) { p.rect(x, 216, 3, 9, P.stone[4]); p.hline(x - 1, x + 3, 215, P.stone[5]); p.vline(x - 1, 216, 224, C.ink); p.vline(x + 3, 216, 224, C.ink); }   // ancient pillars
  p.ellipse(214, 220, 3, 3, P.red[3]); p.set(213, 219, P.red[5]);                                                                                         // heart altar glow
  // shafts & tunnels
  for (const r of ROUTES) {
    if (r.kind === 'shaft') {
      const [sx] = r.pts[2]; const top = groundY(sx) + 2, bot = r.pts[3][1];
      dashed(p, r.pts.slice(0, 3), C.sepia, 2, 2);
      for (let y = top; y <= bot; y++) { p.set(sx - 2, y, C.ink); p.set(sx + 2, y, C.ink); for (let i = -1; i <= 1; i++) p.set(sx + i, y, r.b === 'verdant' ? (y % 3 ? P.water[3] : P.water[4]) : P.cave[0]); if (r.b !== 'verdant' && y % 3 === 0) p.hline(sx - 1, sx + 1, y, P.wood[3]); }
    } else if (r.kind === 'tunnel') dashed(p, r.pts, P.ember[5], 2, 1, 2);
  }
  // compass rose (top-left)
  const cx = 26, cy = 30;
  for (let i = -9; i <= 9; i++) { p.set(cx + i, cy, C.sepiaLo); p.set(cx, cy + i, C.sepiaLo); }
  p.poly([[cx, cy - 10], [cx + 2, cy - 2], [cx - 2, cy - 2]], P.red[3]); p.poly([[cx, cy + 10], [cx + 2, cy + 2], [cx - 2, cy + 2]], C.sepia);
  p.poly([[cx - 8, cy], [cx - 2, cy - 2], [cx - 2, cy + 2]], C.sepiaLo); p.poly([[cx + 8, cy], [cx + 2, cy - 2], [cx + 2, cy + 2]], C.sepiaLo);
  p.ring(cx, cy, 4, C.sepia); p.set(cx, cy, P.gold[4]);
  // N glyph
  for (let j = 0; j < 5; j++) { p.set(cx - 2, cy - 17 + j, C.ink); p.set(cx + 2, cy - 17 + j, C.ink); p.set(cx - 2 + j, cy - 17 + j, C.ink); }
  return p;
}

// Unexplored veil over a locked zone: parchment clouds with an inked rim (dark soil underground).
function veil(p, z, seed) {
  const { x: cx, y: cy, r, under } = z; const pa = C.paper;
  for (let y = Math.max(2, cy - r - 8); y <= Math.min(WM_H - 3, cy + r + 8); y++) for (let x = Math.max(2, cx - r - 8); x <= Math.min(WM_W - 3, cx + r + 8); x++) {
    if (!(p.get(x, y) >>> 24)) continue;
    if (!under && y >= groundY(x) - 1) continue;
    if (under && y <= groundY(x) + 3) continue;
    const d = Math.hypot(x - cx, (y - cy) * (under ? 1.9 : 1.15)) / r + (fbm(x, y, { seed, scale: 7, octaves: 2 }) - 0.5) * 0.55;
    if (d > 1) continue;
    let c;
    if (d > 0.93) c = under ? P.cave[0] : C.sepiaLo;
    else if (under) { const n = fbm(x, y, { seed: seed + 3, scale: 9, octaves: 2 }); c = n > 0.62 ? P.earth[1] : n < 0.36 ? P.cave[0] : P.cave[1]; if (n > 0.5 && n < 0.53) c = P.earth[2]; }
    else { const n = fbm(x, y, { seed: seed + 7, scale: 5 }); c = n > 0.62 ? pa[5] : n < 0.36 ? pa[3] : pa[4]; if (n > 0.56 && n < 0.6) c = pa[3]; }
    p.set(x, y, c);
  }
}

let base = null; const composed = new Map();
// Canvas (WM_W x WM_H) with locked zones veiled. lockedIds: array of zone ids. Cached per set.
export function worldCanvas(lockedIds = []) {
  const key = lockedIds.slice().sort().join(',');
  let c = composed.get(key); if (c) return c;
  if (!base) base = paintBase();
  const p = base.clone();
  let s = 300; for (const id of lockedIds) { const z = ZONE_POS[id]; if (z) veil(p, z, s++); }
  c = p.toCanvas();
  if (composed.size > 3) composed.clear();
  composed.set(key, c);
  return c;
}
// Path of routes from zone a to b (BFS over ROUTES) -> array of polylines (art px), oriented a->b.
export function routePath(a, b) {
  if (a === b) return [];
  const prev = new Map([[a, null]]); const q = [a];
  while (q.length) {
    const z = q.shift(); if (z === b) break;
    for (const r of ROUTES) {
      const n = r.a === z ? r.b : r.b === z ? r.a : null;
      if (n && !prev.has(n)) { prev.set(n, { from: z, r }); q.push(n); }
    }
  }
  if (!prev.has(b)) return [];
  const out = []; let z = b;
  while (prev.get(z)) { const { from, r } = prev.get(z); out.unshift(r.a === from ? r.pts : r.pts.slice().reverse()); z = from; }
  return out;
}
// Integer-friendly display scale for a box of aw x ah CSS px.
export function fitScale(aw, ah, w = WM_W, hgt = WM_H) {
  const kf = Math.min(aw / w, ah / hgt);
  if (kf >= 4) return Math.floor(kf);
  if (kf >= 2) return Math.floor(kf * 2) / 2;
  return Math.max(0.5, kf);
}
export { makeCanvas };
