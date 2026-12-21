// Common props (atlas group 'props:common', loaded at boot). One painter per prop id in
// src/data/props/common.js. Anchor = feet (bottom-centre of the placement tile); decals are
// tile-sized and anchored at the tile's bottom-centre too. Animated props bake '.f<n>' frames
// (and the plain name = frame 0, for UI previews / low graphics).
import { registerBaker } from '../../render/atlas.js';
import { PROPS } from '../../data/props.js';
import {
  PixelCanvas, P, hash2, mix, tone, outlineAuto, groundShadow, withShadow, planks, strapH, strapV, halo, star,
  maskFn, shadeVolume, speckle, darkOf, rimLight, rockPlanes,
} from './kit.js';

const W = P.wood, S = P.stone, M = P.metal, E = P.earth, Y = P.gold;
const FL = ['#9a2412', '#d44a12', '#f27d1c', '#ffb53a', '#ffe58a', '#fff8d8'];
const GLASS = ['#7a3a10', '#e8902c', '#ffc860', '#ffe9a8', '#fff8e0'];
const ROCKR = ['#29222c', '#3f3943', '#5a535b', '#7a7277', '#9d9492', '#c4bab0', '#e2d9c8'];

// ---- helpers -------------------------------------------------------------------------------
const pc = (w, h) => new PixelCanvas(w, h);
function fin(o, sh, opt) { outlineAuto(o, opt); return sh ? withShadow(o, sh) : o; }
function inEll(x, y, cx, cy, rx, ry) { const dx = (x + .5 - cx) / rx, dy = (y + .5 - cy) / ry; return dx * dx + dy * dy <= 1; }
// Teardrop flame: base (cx, by), height h, half-width w, frame f (0..3) for flicker/sway.
function flame(o, cx, by, h, w, f, cols = FL) {
  const sway = [0, 1, 0, -1][f & 3], hh = h + [0, 1, -1, 1][f & 3], ww = w + (f === 2 ? 0.4 : 0);
  for (let i = 0; i < hh; i++) {
    const t = i / hh; let hw;
    if (t < 0.3) hw = ww * Math.sqrt(Math.max(0, 1 - ((0.3 - t) / 0.32) ** 2)); else hw = ww * Math.pow(Math.max(0, 1 - (t - 0.3) / 0.7), 0.8);
    const x0 = cx + Math.round(sway * t * t * 2.2), y = by - i;
    for (let dx = -Math.round(hw); dx <= Math.round(hw); dx++) {
      const r = hw > 0 ? Math.abs(dx) / (hw + 0.5) : 1;
      let c = r > 0.72 ? cols[1] : r > 0.4 ? cols[2] : t < 0.55 ? cols[4] : cols[3];
      if (r < 0.3 && t < 0.3) c = cols[5];
      if (t > 0.8) c = r > 0.5 ? cols[1] : cols[2];
      o.set(x0 + dx, y, c);
    }
  }
  // drifting ember
  const ex = cx + [1, -1, 2, 0][f & 3], ey = by - hh - 1 - (f & 1);
  o.set(ex, ey, cols[3]);
}
function lanternGlass(o, x, y, w, h, f = 0) {
  o.rect(x, y, w, h, GLASS[2]);
  for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) { const cx = i - (w - 1) / 2, cy = j - (h - 1) / 2; const d = Math.hypot(cx, cy * 0.9); o.set(x + i, y + j, d < 0.9 ? GLASS[4] : d < 1.8 ? GLASS[3] : GLASS[2]); }
  o.set(x, y + h - 1, GLASS[1]); o.set(x + w - 1, y + h - 1, GLASS[1]);
}
function scribble(o, x, y, w, rows, col, seed = 1) {
  for (let r = 0; r < rows; r++) { const len = Math.max(2, w - Math.floor(hash2(r, seed, 3) * 4)); for (let i = 0; i < len; i++) if (hash2(i, r + seed * 7, 5) < 0.8) o.set(x + i, y + r * 2, col); }
}
function nail(o, x, y) { o.set(x, y, M[4]); }
function brick(o, x, y, w, h, R = S, { seed = 1, bw = 5, bh = 3 } = {}) {
  for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
    const row = Math.floor(j / bh), off = (row & 1) ? Math.floor(bw / 2) : 0, col = Math.floor((i + off) / bw);
    const ry = j % bh, rx = (i + off) % bw;
    let c = hash2(col, row, seed) < 0.3 ? 2 : 3;
    if (ry === bh - 1 || rx === bw - 1) c = 1; else if (ry === 0) c += 1;
    o.set(x + i, y + j, R[c]);
  }
}
function rockMass(o, mask, w, h, R, seed, opts = {}) {
  const res = shadeVolume(o, mask, w, h, R, { facets: opts.facets ?? 8, seed, base: 3, contrast: 2.9, vgrad: 1.2, dither: 0.2, round: 3, maxIdx: 6, facetMix: 0.85, jitter: 0.6, ...opts });
  speckle(o, res, w, h, R, { n: Math.round(w * h / 18), seed: seed + 1, d: -1 });
  speckle(o, res, w, h, R, { n: Math.round(w * h / 40), seed: seed + 2, d: 1 });
  return res;
}
function tuft(o, x, y, G = P.grass) {
  o.set(x, y, G[2]); o.set(x, y - 1, G[4]); o.set(x - 1, y, G[3]); o.set(x - 1, y - 1, G[5]); o.set(x + 1, y, G[3]); o.set(x + 1, y - 2, G[5]); o.set(x, y - 2, G[5]);
}

// ---- props -----------------------------------------------------------------------------------
function crate() {
  const o = pc(16, 18);
  planks(o, 1, 3, 14, 5, { dir: 'v', size: 4, base: 5, seed: 3 });
  planks(o, 1, 8, 14, 9, { dir: 'v', size: 4, base: 3, seed: 4 });
  o.hline(1, 14, 3, W[6]); o.hline(1, 14, 7, W[4]); o.hline(1, 14, 8, W[5]);
  o.frame(1, 8, 14, 9, W[2]); o.hline(2, 13, 8, W[5]); o.vline(1, 9, 16, W[4]);
  o.line(2, 15, 13, 9, W[4]); o.line(3, 15, 13, 10, W[2]);
  for (const [x, y] of [[2, 9], [13, 9], [2, 15], [13, 15]]) nail(o, x, y);
  o.hline(2, 13, 16, W[1]);
  return fin(o, [8, 16.5, 7.6, 2.2, 0.4]);
}
function barrel() {
  const o = pc(14, 19);
  for (let y = 3; y <= 17; y++) {
    const t = (y - 3) / 14, bulge = Math.round(Math.sin(t * Math.PI) * 1.2), x0 = 2 - bulge, x1 = 11 + bulge;
    for (let x = x0; x <= x1; x++) {
      const u = (x - x0) / (x1 - x0); let c = u < 0.2 ? 5 : u < 0.5 ? 4 : u < 0.8 ? 3 : 2;
      if ((x - x0) % 3 === 2 && u > 0.1) c -= 1;
      if (y === 17) c = 1;
      o.set(x, y, W[c]);
    }
  }
  for (let y = 1; y <= 5; y++) for (let x = 2; x <= 11; x++) if (inEll(x, y, 7, 3.5, 5, 2.4)) o.set(x, y, inEll(x, y, 7, 3.6, 3.8, 1.4) ? (x + y) % 4 === 0 ? W[3] : W[4] : W[2]);
  o.hline(4, 9, 2, W[5]);
  for (const hy of [6, 14]) { for (let x = 1; x <= 12; x++) if (o.opaque(x, hy)) { o.set(x, hy, x < 5 ? M[4] : x < 9 ? M[3] : M[2]); o.set(x, hy + 1, M[1]); } }
  o.set(3, 6, M[5]); o.set(3, 14, M[5]);
  return fin(o, [7, 17.6, 6.4, 2, 0.4]);
}
function sign() {
  const o = pc(16, 20);
  planks(o, 7, 9, 2, 10, { dir: 'v', size: 2, base: 3, seams: false, seed: 1 }); o.vline(7, 9, 18, W[4]); o.vline(8, 9, 18, W[2]);
  planks(o, 1, 2, 14, 8, { dir: 'h', size: 4, base: 4, seed: 2 });
  o.hline(1, 14, 2, W[6]); o.hline(1, 14, 9, W[2]); o.vline(14, 3, 9, W[3]);
  scribble(o, 3, 4, 9, 2, W[1], 3); nail(o, 2, 3); nail(o, 13, 3);
  o.set(7, 18, W[1]); o.set(8, 18, W[1]);
  return fin(o, [8, 18.6, 3.6, 1.4, 0.35]);
}
function noticeBoard() {
  const o = pc(30, 30);
  for (const px of [3, 25]) { o.rect(px, 5, 2, 24, W[3]); o.vline(px, 5, 28, W[4]); o.set(px + 1, 28, W[1]); o.set(px, 28, W[2]); }
  // shingle roof
  for (let y = 0; y < 6; y++) for (let x = 0; x < 30; x++) { const inset = Math.max(0, 2 - y); if (x < inset || x > 29 - inset) continue; const sh = ((x + (y & 1) * 2) % 4 === 0); o.set(x, y, y === 5 ? P.red[1] : sh ? P.red[2] : y < 2 ? P.red[4] : P.red[3]); }
  o.hline(2, 27, 0, P.red[5]);
  // cork board with frame
  o.rect(4, 8, 22, 15, '#b07a48'); o.frame(4, 8, 22, 15, W[2]); o.hline(5, 24, 8, W[5]);
  for (let k = 0; k < 18; k++) o.set(5 + Math.floor(hash2(k, 1, 1) * 20), 9 + Math.floor(hash2(1, k, 2) * 13), k & 1 ? '#c8905a' : '#946036');
  const papers = [[6, 10, 6, 7, P.parchment, P.red[3]], [13, 9, 5, 6, P.parchment, P.blue[3]], [19, 11, 5, 8, ['#c8c0b8', '#d8d0c8', '#e8e0d8', '#f4ece4', '#fffaf2', '#ffffff'], P.green[3]], [8, 17, 7, 5, P.parchment, P.yellow[3]]];
  papers.forEach(([x, y, w, h, R, pin], i) => {
    o.rect(x, y, w, h, R[4]); o.hline(x, x + w - 1, y + h - 1, R[2]); o.vline(x + w - 1, y, y + h - 1, R[3]);
    scribble(o, x + 1, y + 2, w - 2, Math.floor((h - 2) / 2), R[1], i + 2); o.set(x + (w >> 1), y, pin); o.set(x + (w >> 1), y - 1, tone(pin, 0.2));
  });
  o.hline(4, 25, 23, W[1]);
  return fin(o, [15, 28.6, 13, 2.4, 0.32]);
}
function lanternPost() {
  const o = pc(12, 34);
  o.rect(4, 26, 4, 7, S[3]); o.vline(4, 26, 32, S[4]); o.hline(4, 7, 26, S[5]); o.set(7, 32, S[1]); o.hline(3, 8, 32, S[2]);
  o.rect(5, 11, 2, 15, W[3]); o.vline(5, 11, 25, W[4]); o.set(6, 18, W[2]); o.set(6, 22, W[2]);
  // lantern housing
  o.rect(2, 1, 8, 2, M[2]); o.hline(3, 8, 0, M[3]); o.hline(1, 10, 2, M[1]); o.set(5, 0, M[4]); o.set(6, 0, M[4]);
  lanternGlass(o, 3, 3, 6, 6);
  o.vline(2, 3, 8, M[2]); o.vline(9, 3, 8, M[1]); o.vline(5, 3, 8, M[2]);
  o.hline(2, 9, 9, M[2]); o.hline(3, 8, 10, M[1]);
  const out = fin(o, [6, 32.6, 4.4, 1.6, 0.36]);
  return compose(halo(o, '#ffc070', { r: 2, a: 0.22 }), out);
}
function compose(...layers) { const out = pc(layers[0].w, layers[0].h); for (const l of layers) out.draw(l); return out; }
function torchWall(f) {
  const o = pc(10, 20);
  o.rect(3, 12, 4, 5, M[2]); o.vline(3, 12, 16, M[3]); o.hline(3, 6, 12, M[4]); o.set(4, 13, M[5]); o.set(5, 15, M[1]);
  o.line(5, 17, 5, 9, W[3]); o.line(4, 16, 4, 10, W[4]); o.set(5, 18, W[2]);
  o.rect(3, 8, 4, 2, W[1]); o.hline(3, 6, 8, '#5a2a16');
  const fo = pc(10, 20); flame(fo, 5, 8, 8, 2.2, f);
  outlineAuto(o); const out = compose(halo(fo, '#ff9a40', { r: 2, a: 0.25 }), o, fo);
  return out;
}
function campfire(f) {
  const o = pc(20, 20);
  // embers bed
  for (let y = 12; y <= 16; y++) for (let x = 4; x <= 15; x++) if (inEll(x, y, 10, 14.2, 5.6, 2.4)) o.set(x, y, hash2(x, y, f) < 0.35 ? FL[2] : hash2(x, y, 9) < 0.5 ? FL[1] : '#5c1410');
  // crossed logs
  const log = (x0, y0, x1, y1) => { o.line(x0, y0, x1, y1, W[3]); o.line(x0, y0 - 1, x1, y1 - 1, W[5]); o.line(x0, y0 + 1, x1, y1 + 1, W[1]); o.set(x1, y1, '#2a1410'); o.set(x1, y1 - 1, FL[2]); };
  log(4, 16, 11, 12); log(16, 16, 9, 12); log(6, 12, 13, 15);
  // stone ring
  const stones = [[3, 15], [5, 17], [8, 18], [12, 18], [15, 17], [17, 15], [16, 12], [4, 12]];
  stones.forEach(([x, y], i) => { const r = i % 2 ? 1.6 : 2; for (let yy = y - 2; yy <= y + 2; yy++) for (let xx = x - 2; xx <= x + 2; xx++) if (inEll(xx, yy, x + .5, y + .5, r + .3, r * 0.8)) o.set(xx, yy, yy < y ? S[5] : yy === y ? S[4] : S[3]); o.set(x - 1, y - 1, S[6]); });
  outlineAuto(o);
  const fo = pc(20, 20); flame(fo, 10, 13, 10, 3, f); flame(fo, 8, 14, 5, 1.4, (f + 2) & 3); flame(fo, 12, 14, 6, 1.4, (f + 1) & 3);
  const out = pc(20, 20); groundShadow(out, 10, 16.5, 8.5, 2.6, 0.3);
  return compose(out, halo(fo, '#ff8a30', { r: 2, a: 0.22 }), o, fo);
}
function mineEntrance() {
  const w = 64, h = 54, o = pc(w, h);
  // craggy hill mass
  const mask = maskFn(w, h, (x, y) => {
    if (y > 49) return false;
    const a = inEll(x, y, 32, 30, 31, 22), b = inEll(x, y, 18, 18, 13, 12), c = inEll(x, y, 44, 16, 14, 12), d = inEll(x, y, 31, 9, 10, 8);
    return (a || b || c || d) && !(y < 6 && (x < 22 || x > 40));
  });
  rockPlanes(o, mask, w, h, ROCKR, 71, { lipFrac: 0.34, creaseEvery: 8, grit: 0.8 });
  // grass & moss lips on the hill top, a few hanging roots
  for (let x = 2; x < w - 2; x++) { let top = -1; for (let y = 0; y < h; y++) if (mask[y * w + x]) { top = y; break; } if (top < 0) continue; if (hash2(x, 3, 3) < 0.55) { o.set(x, top, P.grass[4]); o.set(x, top + 1, hash2(x, 4, 4) < 0.5 ? P.grass[3] : P.grass[2]); if (hash2(x, 5, 5) < 0.3) o.set(x, top - 1, P.grass[5]); } }
  for (const [x, y] of [[9, 30], [54, 28], [13, 40], [52, 41]]) tuft(o, x, y);
  // dark adit opening with receding tunnel
  for (let y = 22; y <= 49; y++) for (let x = 21; x <= 42; x++) {
    const depth = (y - 22) / 27, edge = Math.min(x - 21, 42 - x);
    let c = depth < 0.25 ? '#0d0a12' : depth < 0.55 ? '#140f1a' : depth < 0.8 ? '#1e1626' : '#2a2030';
    if (edge < 2 && depth > 0.3) c = '#2a2030';
    o.set(x, y, c);
  }
  // tunnel rails converging into the dark + a faint lamp deep inside
  for (let y = 30; y <= 49; y++) { const t = (y - 30) / 19; const l = Math.round(29 - t * 4), r = Math.round(34 + t * 4); o.set(l, y, t > 0.4 ? M[3] : M[1]); o.set(r, y, t > 0.4 ? M[3] : M[1]); if (y % 3 === 0) o.hline(l + 1, r - 1, y, t > 0.5 ? W[2] : W[1]); }
  o.set(31, 27, '#ffc060'); o.set(32, 27, '#e8902c'); o.set(31, 28, '#7a3a10');
  // timber frame: posts, lintel with end grain, knee braces
  for (const px of [17, 42]) { planks(o, px, 20, 5, 30, { dir: 'v', size: 5, base: 3, seed: px }); o.vline(px, 20, 49, W[4]); o.vline(px + 4, 20, 49, W[2]); o.hline(px, px + 4, 49, W[1]); }
  planks(o, 13, 15, 38, 6, { dir: 'h', size: 6, base: 3, seed: 9, seams: false });
  o.hline(13, 50, 15, W[5]); o.hline(13, 50, 20, W[1]);
  for (const ex of [13, 47]) { o.rect(ex, 15, 4, 6, W[4]); o.set(ex + 1, 17, W[2]); o.set(ex + 2, 17, W[2]); o.set(ex + 1, 18, W[2]); o.set(ex + 2, 18, W[3]); o.frame(ex, 15, 4, 6, W[2]); }
  o.line(22, 21, 25, 24, W[4]); o.line(22, 22, 24, 24, W[2]); o.line(41, 21, 38, 24, W[3]); o.line(41, 22, 39, 24, W[1]);
  strapV(o, 18, 26, 3); strapV(o, 45, 26, 3); strapH(o, 17, 16, 5); strapH(o, 42, 16, 5);
  // crossed-pick emblem on the lintel
  const pk = (x0, y0, x1, y1) => o.line(x0, y0, x1, y1, W[5]);
  pk(28, 19, 34, 16); pk(29, 16, 35, 19); o.hline(27, 30, 16, M[4]); o.hline(33, 36, 16, M[4]); o.set(27, 17, M[3]); o.set(36, 17, M[3]);
  // hanging lantern on the left post
  o.vline(14, 21, 24, M[2]); o.rect(12, 25, 5, 1, M[2]); lanternGlass(o, 12, 26, 5, 5); o.hline(12, 16, 31, M[1]); o.vline(14, 26, 30, M[2]);
  // rubble at the feet
  for (const [x, y, r] of [[11, 47, 2], [15, 49, 1.5], [50, 48, 2.2], [46, 50, 1.4], [8, 50, 1.4], [55, 50, 1.6]]) for (let yy = y - 3; yy <= y + 2; yy++) for (let xx = x - 3; xx <= x + 3; xx++) if (inEll(xx, yy, x + .5, y + .5, r + .4, r * .8)) o.set(xx, yy, yy < y ? ROCKR[5] : yy === y ? ROCKR[4] : ROCKR[3]);
  outlineAuto(o);
  const out = pc(w, h); groundShadow(out, 32, 50.5, 30, 3.4, 0.38);
  return compose(out, o, halo(lanternOnly(), '#ffc070', { r: 2, a: 0.25 }));
  function lanternOnly() { const l = pc(w, h); lanternGlass(l, 12, 26, 5, 5); return l; }
}
function lift() {
  const w = 36, h = 52, o = pc(w, h);
  // headframe legs + crossbeam
  const leg = (x0, y0, x1, y1, lit) => { o.line(x0, y0, x1, y1, W[3]); o.line(x0 + 1, y0, x1 + 1, y1, lit ? W[5] : W[2]); o.line(x0 + 2, y0, x1 + 2, y1, W[2]); };
  leg(2, 49, 9, 6, true); leg(31, 49, 24, 6, false);
  o.line(5, 30, 30, 30, null);
  planks(o, 6, 4, 24, 4, { dir: 'h', size: 4, base: 4, seed: 4 }); o.hline(6, 29, 4, W[6]); o.hline(6, 29, 7, W[1]);
  // pulley wheel
  for (let y = 0; y < 12; y++) for (let x = 12; x < 24; x++) { const d = Math.hypot(x + .5 - 18, y + .5 - 6); if (d <= 5) o.set(x, y, d > 4 ? M[2] : d > 3 ? M[4] : d < 1.3 ? M[5] : ((Math.round(Math.atan2(y - 6, x - 18) * 2) & 1) ? M[1] : null)); }
  o.set(16, 4, M[5]); o.set(17, 3, M[5]);
  o.vline(18, 11, 20, '#3a3036'); o.vline(19, 11, 20, '#5a5058');
  // cage
  const cx0 = 8, cx1 = 27;
  o.rect(cx0, 21, cx1 - cx0 + 1, 26, '#120e18');
  for (let y = 22; y < 46; y++) for (let x = cx0 + 1; x < cx1; x++) if (hash2(x, y, 3) < 0.04) o.set(x, y, '#241c2c');
  for (let x = cx0; x <= cx1; x += 3) { o.vline(x, 21, 46, M[2]); o.set(x, 22, M[4]); }
  for (let y = 26; y <= 42; y += 8) for (let x = cx0; x <= cx1; x++) o.set(x, y, M[3]);
  // scissor gate lattice on the front
  for (let x = cx0 + 1; x < cx1; x++) for (let y = 30; y < 44; y++) if (((x + y) % 6 === 0 || (x - y + 60) % 6 === 0)) o.set(x, y, M[4]);
  o.rect(cx0 - 1, 19, cx1 - cx0 + 3, 3, M[3]); o.hline(cx0 - 1, cx1 + 1, 19, M[5]); o.hline(cx0 - 1, cx1 + 1, 21, M[1]);
  planks(o, cx0 - 1, 45, cx1 - cx0 + 3, 4, { dir: 'v', size: 3, base: 3, seed: 6 }); o.hline(cx0 - 1, cx1 + 1, 45, W[5]); o.hline(cx0 - 1, cx1 + 1, 48, W[1]);
  // caged work lamp under the roof plate
  lanternGlass(o, 16, 23, 4, 3); o.hline(16, 19, 26, M[2]);
  // winch drum with rope coils + crank on the right
  o.rect(28, 38, 6, 8, W[3]); for (let y = 39; y < 45; y++) o.hline(28, 33, y, (y & 1) ? '#c8a060' : '#9a7840'); o.vline(28, 38, 45, M[3]); o.vline(33, 38, 45, M[2]);
  o.set(35, 40, M[3]); o.set(35, 41, M[3]); o.set(34, 42, M[2]); o.set(35, 43, W[4]);
  outlineAuto(o);
  const out = pc(w, h); groundShadow(out, 18, 48.6, 16, 3, 0.36);
  const gl = pc(w, h); lanternGlass(gl, 16, 23, 4, 3);
  return compose(out, o, halo(gl, '#ffd890', { r: 2, a: 0.25 }));
}
function ladderDown() {
  const o = pc(16, 16);
  for (let y = 1; y <= 14; y++) for (let x = 1; x <= 14; x++) {
    const t = (y - 1) / 13; let c = t < 0.15 ? '#3a2a30' : t < 0.4 ? '#211822' : t < 0.7 ? '#150f18' : '#0d0a12';
    if (x === 1 || x === 14) c = '#211822';
    o.set(x, y, c);
  }
  // timber collar around the hole
  o.hline(0, 15, 0, W[5]); o.hline(0, 15, 1, W[3]); o.vline(0, 1, 15, W[3]); o.vline(15, 1, 15, W[1]); o.hline(0, 15, 15, W[2]);
  o.set(1, 2, W[2]); o.set(14, 2, W[1]);
  // ladder fading into the dark
  for (let y = 2; y <= 13; y++) { const c = y < 6 ? W[4] : y < 10 ? W[2] : W[1]; o.set(5, y, c); o.set(10, y, c); if (y % 3 === 0) o.hline(6, 9, y, y < 6 ? W[5] : y < 10 ? W[3] : W[1]); }
  nail(o, 1, 15); nail(o, 14, 15);
  return o;
}
function ladderUp() {
  const o = pc(16, 32);
  // shaft of daylight falling from the opening above
  for (let y = 0; y < 30; y++) { const half = 3 + Math.round(y * 0.16); for (let x = 8 - half; x <= 7 + half; x++) { const e = Math.min(x - (8 - half), 7 + half - x); o.blend(x, y, '#ffe8b0', (y < 4 ? 0.38 : 0.24) * (e === 0 ? 0.5 : 1)); } }
  for (const [x, y] of [[4, 8], [11, 14], [6, 20], [10, 5], [3, 25]]) o.blend(x, y, '#fff8e0', 0.85);
  const L = pc(16, 32);
  for (let y = 0; y <= 28; y++) { L.set(3, y, W[4]); L.set(4, y, W[2]); L.set(11, y, W[3]); L.set(12, y, W[1]); }
  for (let y = 2; y <= 27; y += 4) { L.hline(5, 10, y, W[5]); L.hline(5, 10, y + 1, W[2]); }
  L.set(3, 0, W[6]); L.set(11, 0, W[5]); L.set(3, 1, W[5]);
  outlineAuto(L);
  const out = pc(16, 32); groundShadow(out, 8, 29, 6, 1.6, 0.35);
  return compose(o, out, L);
}
function railH() {
  const o = pc(16, 16);
  for (let k = 0; k < 4; k++) { const x = 1 + k * 4; o.rect(x, 4, 2, 10, W[3]); o.vline(x, 4, 13, W[4]); o.set(x, 4, W[5]); o.set(x + 1, 13, W[1]); o.blend(x + 2, 13, '#1c1029', 0.35); }
  for (const ry of [6, 10]) { o.hline(0, 15, ry - 1, M[4]); o.hline(0, 15, ry, M[3]); o.hline(0, 15, ry + 1, M[1]); for (let x = 0; x < 16; x++) o.blend(x, ry + 2, '#1c1029', 0.3); }
  for (let k = 0; k < 4; k++) o.set(2 + k * 4, 5, M[5]), o.set(2 + k * 4, 9, M[5]);
  return o;
}
function railV() {
  const o = pc(16, 16);
  for (let k = 0; k < 4; k++) { const y = 1 + k * 4; o.rect(2, y, 12, 2, W[3]); o.hline(2, 13, y, W[4]); o.set(2, y, W[5]); o.hline(2, 13, y + 1, W[2]); o.set(13, y + 1, W[1]); }
  for (const rx of [4, 10]) { o.vline(rx, 0, 15, M[4]); o.vline(rx + 1, 0, 15, M[2]); for (let y = 0; y < 16; y++) o.blend(rx + 2, y, '#1c1029', 0.3); }
  return o;
}
function minecart() {
  const o = pc(20, 18);
  // ore heap
  const ore = [[5, 4, 2.4, ROCKR], [9, 3, 2.8, ROCKR], [13, 4, 2.4, ROCKR]];
  for (const [x, y, r, R] of ore) for (let yy = y - 3; yy <= y + 2; yy++) for (let xx = x - 3; xx <= x + 3; xx++) if (inEll(xx, yy, x + .5, y + .5, r, r * .8)) o.set(xx, yy, yy < y - 1 ? R[5] : yy < y + 1 ? R[4] : R[3]);
  o.set(8, 2, '#f08c50'); o.set(9, 2, '#ffd8b0'); o.set(13, 3, '#d0dae4'); o.set(5, 3, '#f8d450'); o.set(11, 4, '#4f8fe6');
  // tub: rim + tapered riveted body
  o.rect(1, 5, 18, 2, M[4]); o.hline(1, 18, 5, M[5]); o.hline(1, 18, 6, M[3]);
  for (let y = 7; y <= 12; y++) { const inset = Math.floor((y - 7) / 3); for (let x = 2 + inset; x <= 17 - inset; x++) { const u = (x - 2) / 15; o.set(x, y, u < 0.25 ? P.red[3] : u < 0.75 ? P.red[2] : P.red[1]); } }
  o.hline(2, 17, 7, P.red[4]);
  for (const x of [3, 9, 16]) o.vline(x, 7, 12, M[2]);
  for (const x of [3, 9, 16]) { o.set(x, 8, M[5]); o.set(x, 11, M[4]); }
  o.hline(3, 16, 12, M[1]);
  // wheels
  for (const wx of [5, 14]) for (let y = 11; y <= 16; y++) for (let x = wx - 3; x <= wx + 3; x++) { const d = Math.hypot(x + .5 - wx - .5, y + .5 - 14); if (d <= 2.6) o.set(x, y, d < 1 ? M[4] : d < 1.9 ? M[1] : M[2]); }
  return fin(o, [10, 16.4, 9, 1.8, 0.4]);
}
function mineBeam() {
  const o = pc(22, 44);
  planks(o, 8, 6, 6, 37, { dir: 'v', size: 3, base: 3, seed: 2 }); o.vline(8, 6, 42, W[4]); o.vline(13, 6, 42, W[2]); o.hline(8, 13, 42, W[1]);
  planks(o, 0, 1, 22, 6, { dir: 'h', size: 3, base: 3, seed: 5 }); o.hline(0, 21, 1, W[5]); o.hline(0, 21, 6, W[1]);
  for (const ex of [0, 18]) { o.rect(ex, 1, 4, 6, W[4]); o.set(ex + 1, 3, W[2]); o.set(ex + 2, 4, W[2]); o.frame(ex, 1, 4, 6, W[2]); }
  const brace = (x0, x1, d) => { for (let i = 0; i < 6; i++) { o.set(x0 + i * d, 7 + i, W[4]); o.set(x0 + i * d, 8 + i, W[2]); o.set(x0 + i * d + d, 7 + i, W[3]); } };
  brace(3, 0, 1); brace(18, 0, -1);
  strapH(o, 8, 10, 6); strapH(o, 8, 34, 6); strapV(o, 10, 2, 4);
  o.set(9, 20, W[1]); o.set(10, 21, W[2]); o.set(11, 27, W[1]);
  return fin(o, [11, 42.6, 6, 1.8, 0.4]);
}
function shippingBin() {
  const o = pc(24, 22);
  planks(o, 1, 9, 22, 11, { dir: 'h', size: 4, base: 3, seed: 7 });
  o.frame(1, 9, 22, 11, W[2]); o.vline(1, 9, 19, W[4]);
  // lid: slanted top face, slightly ajar
  planks(o, 1, 2, 22, 6, { dir: 'v', size: 4, base: 5, seed: 8 }); o.hline(1, 22, 2, W[6]); o.hline(1, 22, 7, W[3]);
  o.hline(2, 21, 8, '#1a1018');
  // corner caps
  for (const [x, y] of [[1, 9], [20, 9], [1, 17], [20, 17]]) { o.rect(x, y, 3, 3, M[3]); o.set(x, y, M[5]); }
  for (const [x, y] of [[1, 2], [20, 2]]) { o.rect(x, y, 3, 2, M[3]); o.set(x, y, M[5]); }
  // painted coin emblem
  for (let y = 11; y <= 17; y++) for (let x = 8; x <= 15; x++) { const d = Math.hypot(x + .5 - 12, y + .5 - 14); if (d <= 3.5) o.set(x, y, d > 2.6 ? Y[2] : x < 12 && y < 14 ? Y[5] : Y[4]); }
  o.vline(12, 12, 16, Y[2]); o.set(11, 13, Y[2]); o.set(13, 15, Y[2]);
  o.hline(2, 21, 19, W[1]);
  return fin(o, [12, 20.5, 11, 2.2, 0.38]);
}
function chest(open = false) {
  const o = pc(16, 16);
  const R = ['#2a120c', '#4e2216', '#7a3a1e', '#a0522a', '#c47038', '#e09658'];
  // body
  planks(o, 1, 8, 14, 7, { ramp: R, dir: 'h', size: 3, base: 3, seed: 3 }); o.vline(1, 8, 14, R[4]); o.hline(1, 14, 14, R[1]);
  if (!open) {
    // rounded lid
    for (let y = 2; y <= 7; y++) for (let x = 1; x <= 14; x++) { if (y === 2 && (x < 3 || x > 12)) continue; o.set(x, y, y <= 3 ? R[5] : y <= 5 ? R[4] : R[3]); }
    o.hline(3, 12, 2, '#f4b878'); o.hline(1, 14, 7, R[1]);
    for (const bx of [3, 12]) { o.vline(bx, 2, 14, Y[3]); o.set(bx, 2, Y[5]); o.vline(bx + 1, 3, 14, Y[1]); }
    o.rect(6, 6, 4, 5, Y[3]); o.hline(6, 9, 6, Y[5]); o.vline(9, 6, 10, Y[1]); o.set(7, 8, '#1a1018'); o.set(7, 9, '#1a1018'); o.set(8, 8, Y[2]);
  } else {
    // lid swung back (seen from the front, upright behind the body), golden glow inside
    for (let y = 0; y <= 5; y++) for (let x = 1; x <= 14; x++) o.set(x, y, y === 0 ? R[2] : y < 3 ? R[3] : R[2]);
    o.hline(1, 14, 5, R[1]);
    o.rect(2, 6, 12, 3, '#1a0e10'); for (let x = 3; x <= 12; x++) if (hash2(x, 1, 1) < 0.6) o.set(x, 7, x & 1 ? Y[4] : Y[3]);
    o.set(5, 6, Y[5]); o.set(10, 7, '#ffffff'); o.set(8, 6, '#4f8fe6');
    for (const bx of [3, 12]) { o.vline(bx, 0, 5, Y[2]); o.vline(bx, 8, 14, Y[3]); o.vline(bx + 1, 9, 14, Y[1]); }
    o.rect(6, 8, 4, 3, Y[3]); o.hline(6, 9, 8, Y[5]);
  }
  return fin(o, [8, 14.6, 7.4, 1.8, 0.4]);
}
function bed() {
  const o = pc(20, 30);
  // frame + headboard
  planks(o, 1, 1, 18, 6, { dir: 'v', size: 3, base: 3, seed: 2 }); o.hline(1, 18, 1, W[5]); o.hline(1, 18, 6, W[1]);
  o.rect(1, 0, 3, 1, W[4]); o.rect(16, 0, 3, 1, W[3]);
  o.rect(1, 7, 18, 20, W[2]);
  // sheet + pillow
  o.rect(2, 7, 16, 6, '#e8e0e8'); o.hline(2, 17, 7, '#fff8ee'); o.hline(2, 17, 12, '#b8b0c8');
  for (let y = 8; y <= 11; y++) for (let x = 4; x <= 15; x++) if (inEll(x, y, 10, 9.8, 6.4, 2.4)) o.set(x, y, y < 9 ? '#ffffff' : y < 11 ? '#f0e8f0' : '#c8c0d4');
  // patchwork quilt (folded top edge)
  const Q = [[P.blue[2], P.blue[3], P.blue[4]], [P.red[2], P.red[3], P.red[4]], [P.yellow[2], P.yellow[3], P.yellow[4]], [P.green[2], P.green[3], P.green[4]]];
  for (let y = 13; y <= 25; y++) for (let x = 2; x <= 17; x++) {
    const qx = Math.floor((x - 2) / 4), qy = Math.floor((y - 13) / 4), q = Q[(qx + qy * 3) % 4];
    let c = x < 5 ? q[2] : x > 14 ? q[0] : q[1];
    if ((x - 2) % 4 === 3 || (y - 13) % 4 === 3) c = '#f0e0c8';
    o.set(x, y, c);
  }
  o.hline(2, 17, 13, '#fff0d8'); o.hline(2, 17, 14, P.blue[4]);
  o.hline(2, 17, 26, P.blue[1]); o.vline(17, 13, 26, P.blue[1]);
  // foot board + legs
  planks(o, 1, 26, 18, 2, { dir: 'v', size: 3, base: 4, seed: 4 }); o.hline(1, 18, 27, W[1]);
  o.set(1, 28, W[1]); o.set(18, 28, W[1]);
  return fin(o, [10, 27.6, 9.4, 2, 0.36]);
}
function furnace(f) {
  const o = pc(24, 32);
  // chimney
  brick(o, 14, 0, 6, 9, S, { seed: 3, bw: 3, bh: 2 }); o.hline(13, 20, 0, S[5]); o.vline(19, 0, 8, S[1]);
  // dome + body
  for (let y = 5; y <= 29; y++) for (let x = 1; x <= 22; x++) { if (y < 11 && !inEll(x, y, 11.5, 11, 11, 7)) continue; o.set(x, y, S[3]); }
  brick(o, 1, 5, 22, 25, S, { seed: 4, bw: 5, bh: 3 });
  for (let y = 5; y < 11; y++) for (let x = 1; x <= 22; x++) if (!inEll(x, y, 11.5, 11, 11, 7)) o.set(x, y, null);
  // lit left, shaded right
  for (let y = 5; y <= 29; y++) { const c = o.get(1, y); if (c >>> 24) o.set(1, y, S[5]); o.set(22, y, o.opaque(22, y) ? S[1] : null); }
  // stone plinth
  o.rect(0, 27, 24, 3, S[2]); o.hline(0, 23, 27, S[4]); o.hline(0, 23, 29, S[1]);
  // arched mouth with fire
  const glow = [['#5c1410', '#9a2412'], ['#7a1c10', '#b8341a'], ['#6a1810', '#a82c14'], ['#80200f', '#c43c1a']][f & 3];
  for (let y = 15; y <= 26; y++) for (let x = 6; x <= 17; x++) if (y > 19 || inEll(x, y, 11.5, 20, 6, 5.2)) o.set(x, y, '#140a0e');
  const fo = pc(24, 32);
  for (let x = 7; x <= 16; x++) fo.set(x, 26, hash2(x, f, 3) < 0.5 ? FL[2] : FL[1]);
  for (let x = 8; x <= 15; x++) fo.set(x, 25, hash2(x, f, 4) < 0.4 ? FL[3] : '#5c1410');
  flame(fo, 10, 25, 7, 2, f); flame(fo, 13, 25, 5, 1.5, (f + 2) & 3);
  // hot rim bricks around the mouth
  for (let y = 14; y <= 26; y++) for (let x = 5; x <= 18; x++) { if (o.get(x, y) === o.get(11, 20) || !o.opaque(x, y)) continue; const near = Math.hypot(x + .5 - 11.5, (y + .5 - 20) * 1.1); if (near < 7.5 && near > 5.4) o.set(x, y, hash2(x, y, 7) < 0.5 ? glow[1] : glow[0]); }
  for (let x = 5; x <= 18; x++) if (inEll(x, 14, 11.5, 20, 6.8, 6.2)) o.set(x, 14, S[5]);
  outlineAuto(o);
  const out = pc(24, 32); groundShadow(out, 12, 29.6, 11.5, 2.4, 0.36);
  return compose(out, o, halo(fo, '#ff7a30', { r: 2, a: 0.2 + (f & 1) * 0.06 }), fo);
}
function workbench() {
  const o = pc(28, 22);
  // legs + lower shelf
  for (const lx of [2, 23]) { o.rect(lx, 11, 3, 9, W[2]); o.vline(lx, 11, 19, W[3]); }
  planks(o, 3, 16, 22, 2, { dir: 'h', size: 2, base: 3, seed: 3 }); o.hline(3, 24, 17, W[1]);
  o.rect(6, 13, 6, 3, '#c49a64'); o.hline(6, 11, 13, '#e0bc88'); o.rect(13, 14, 5, 2, '#a87c4a');
  // top
  planks(o, 1, 5, 26, 6, { dir: 'h', size: 3, base: 5, seed: 6 }); o.hline(1, 26, 5, W[6]);
  o.rect(1, 11, 26, 2, W[3]); o.hline(1, 26, 12, W[1]); o.vline(1, 5, 12, W[5]);
  // vise (right)
  o.rect(21, 2, 5, 4, M[3]); o.hline(21, 25, 2, M[5]); o.vline(25, 2, 5, M[1]); o.rect(22, 3, 1, 2, M[1]); o.hline(19, 21, 4, M[4]);
  // hammer, saw, plane, shavings
  o.line(4, 8, 10, 6, W[4]); o.rect(9, 4, 3, 3, M[3]); o.set(9, 4, M[5]); o.set(11, 6, M[1]);
  for (let x = 12; x <= 18; x++) { o.set(x, 8, M[4]); if (x & 1) o.set(x, 9, M[2]); } o.rect(17, 7, 3, 2, P.red[3]); o.set(17, 7, P.red[4]);
  o.set(3, 9, '#f0d090'); o.set(4, 10, '#e0bc78'); o.set(6, 9, '#f0d090'); o.set(15, 10, '#e0bc78');
  return fin(o, [14, 20.5, 13, 2, 0.36]);
}
function anvil() {
  const o = pc(16, 15);
  // stump: bark sides + pale ring-cut top
  o.rect(4, 8, 8, 5, W[3]); o.vline(4, 8, 12, W[4]); o.vline(11, 8, 12, W[1]); o.vline(7, 9, 12, W[2]); o.hline(4, 11, 12, W[1]);
  for (let x = 4; x <= 11; x++) o.set(x, 8, x < 6 ? '#e0b880' : '#c89a62');
  o.set(3, 12, W[2]); o.set(12, 12, W[1]);
  // anvil
  o.rect(5, 6, 6, 2, M[2]); o.rect(3, 3, 11, 3, M[3]); o.hline(3, 13, 3, M[5]); o.hline(3, 13, 4, M[4]); o.hline(4, 12, 5, M[1]);
  o.set(1, 3, M[3]); o.set(2, 3, M[4]); o.set(2, 4, M[3]); o.rect(12, 2, 2, 1, M[3]); o.set(12, 2, M[4]);
  o.hline(5, 10, 6, M[1]); o.hline(4, 11, 7, M[2]); o.set(4, 7, M[3]);
  return fin(o, [8, 12.6, 6.4, 1.6, 0.38]);
}
function kitchen() {
  const o = pc(28, 26);
  // backsplash tiles
  for (let y = 0; y < 7; y++) for (let x = 1; x < 27; x++) o.set(x, y, (x % 4 === 0 || y % 4 === 3) ? '#a8b8b0' : ((x >> 2) + (y >> 2)) & 1 ? '#e8f0e8' : '#d0e0d8');
  // counter top
  o.rect(1, 7, 26, 4, '#c8b8a0'); o.hline(1, 26, 7, '#efe4d0'); o.hline(1, 26, 10, '#8a7a68');
  // stove block (left): iron top with pot
  o.rect(1, 7, 11, 4, M[2]); o.hline(1, 11, 7, M[4]);
  for (let y = 2; y <= 8; y++) for (let x = 2; x <= 10; x++) if (inEll(x, y, 6.5, 5.5, 4.2, 3.4)) o.set(x, y, y < 4 ? M[4] : y < 7 ? M[3] : M[1]);
  o.hline(3, 9, 2, '#5a3a2a'); o.rect(4, 3, 5, 1, '#c87a3a'); o.set(5, 3, '#f0b070'); o.set(1, 4, M[2]); o.set(11, 4, M[2]);
  // cutting board with vegetables
  o.rect(15, 8, 8, 2, '#d8b078'); o.hline(15, 22, 8, '#f0d098'); o.set(16, 7, P.red[4]); o.set(17, 7, P.red[3]); o.set(19, 7, P.green[4]); o.set(20, 7, P.green[3]); o.set(21, 8, '#f8f0e0');
  // cabinets
  planks(o, 1, 11, 26, 12, { dir: 'v', size: 13, base: 3, seed: 3, grain: true });
  o.rect(1, 11, 11, 12, M[2]); o.hline(1, 11, 11, M[3]); o.rect(3, 14, 7, 6, '#1a1018'); for (let x = 4; x <= 8; x++) o.set(x, 18, hash2(x, 2, 2) < 0.6 ? FL[2] : FL[1]); o.hline(3, 9, 13, M[4]);
  o.frame(13, 12, 6, 10, W[2]); o.frame(20, 12, 6, 10, W[2]); o.set(17, 16, Y[4]); o.set(21, 16, Y[4]);
  o.hline(1, 26, 22, W[1]); o.rect(1, 23, 26, 1, W[1]);
  return fin(o, [14, 24, 13, 1.6, 0.36]);
}
function storageBox() {
  const o = pc(24, 18);
  planks(o, 1, 6, 22, 10, { dir: 'h', size: 5, base: 3, seed: 11 }); o.vline(1, 6, 15, W[4]); o.hline(1, 22, 15, W[1]);
  planks(o, 1, 1, 22, 5, { dir: 'h', size: 5, base: 5, seed: 12, seams: false }); o.hline(1, 22, 1, W[6]); o.hline(1, 22, 5, W[2]);
  for (const bx of [4, 18]) { strapV(o, bx, 1, 15); }
  strapH(o, 1, 10, 22, { rivets: 4 });
  o.rect(10, 4, 4, 4, M[3]); o.hline(10, 13, 4, M[5]); o.set(11, 6, M[1]); o.set(12, 6, M[1]);
  // parchment label
  o.rect(14, 11, 3, 2, P.parchment[4]); o.set(14, 11, P.parchment[5]);
  return fin(o, [12, 16.6, 11, 1.8, 0.38]);
}
function rug() {
  const w = 32, h = 22, o = pc(w, h);
  const R = P.red, C = ['#f4e4c4', '#d8c09a'], B = P.blue;
  for (let y = 2; y < h - 1; y++) for (let x = 2; x < w - 2; x++) {
    const ex = Math.min(x - 2, w - 3 - x), ey = Math.min(y - 2, h - 2 - y);
    let c = R[3];
    if (ex === 0 || ey === 0) c = R[1]; else if (ex === 1 || ey === 1) c = C[0]; else if (ex === 2 || ey === 2) c = ((x + y) & 1) ? R[2] : B[2];
    else if (ex === 3 || ey === 3) c = C[1];
    else { const cx = Math.abs(x + .5 - w / 2), cy = Math.abs(y + .5 - (h + 1) / 2); const d = cx / 1.6 + cy; c = d < 2 ? C[0] : d < 3 ? B[3] : d < 5 ? R[4] : (d | 0) % 3 === 0 ? R[2] : R[3]; if ((cx | 0) % 6 === 4 && cy < 3) c = B[3]; }
    o.set(x, y, c);
  }
  for (let y = 3; y < h - 2; y += 2) { o.set(0, y, C[1]); o.set(1, y, C[0]); o.set(w - 1, y, C[1]); o.set(w - 2, y, C[0]); }
  for (let x = 2; x < w - 2; x++) o.blend(x, h - 1, '#1c1029', 0.3);
  return o;
}
function table() {
  const o = pc(22, 20), T = 2;
  for (const lx of [2, 18]) { o.rect(lx, 9 + T, 2, 7, W[2]); o.vline(lx, 9 + T, 15 + T, W[3]); }
  planks(o, 1, 2 + T, 20, 6, { dir: 'h', size: 3, base: 5, seed: 4 }); o.hline(1, 20, 2 + T, W[6]);
  o.rect(1, 8 + T, 20, 2, W[3]); o.hline(1, 20, 9 + T, W[1]); o.vline(1, 2 + T, 9 + T, W[5]);
  // little vase with a blossom + teacup on a saucer
  o.rect(5, 2, 3, 4, P.blue[3]); o.vline(5, 2, 5, P.blue[4]); o.hline(5, 7, 5, P.blue[1]); o.set(6, 1, P.green[3]);
  o.set(6, 0, P.blossom[4]); o.set(5, 0, P.blossom[3]); o.set(7, 0, P.blossom[3]); o.set(6, -1 + 1, P.blossom[5]);
  o.hline(12, 16, 7, '#d8d0c8'); o.rect(13, 5, 3, 2, '#f4ece4'); o.hline(13, 15, 5, '#fff8ee'); o.set(14, 5, '#8a5a3a'); o.set(16, 6, '#d8d0c8');
  return fin(o, [11, 18, 10, 1.8, 0.36]);
}
function shelf() {
  const o = pc(26, 34), T = 4;
  o.rect(1, T, 24, 28, W[2]); planks(o, 2, 1 + T, 22, 26, { dir: 'v', size: 22, base: 1, seed: 1, grain: false });
  o.vline(1, T, 27 + T, W[4]); o.vline(24, T, 27 + T, W[1]); o.hline(1, 24, T, W[5]);
  for (const sy of [8, 16, 24]) { o.hline(2, 23, sy + T, W[4]); o.hline(2, 23, sy + 1 + T, W[1]); }
  const BK = [P.red, P.blue, P.green, P.yellow, P.purple, P.cloth];
  let x = 3; for (let k = 0; x < 22; k++) { const bw = 1 + (hash2(k, 1, 1) < 0.5 ? 1 : 0), bh = 4 + Math.floor(hash2(k, 2, 2) * 3), R = BK[k % BK.length]; o.rect(x, 8 - bh + T, bw, bh, R[3]); o.vline(x, 8 - bh + T, 7 + T, R[4]); o.set(x, 8 - bh + 1 + T, R[5]); x += bw + (hash2(k, 3, 3) < 0.2 ? 1 : 0); if (k === 5) { o.line(x, 7 + T, x + 2, 4 + T, BK[2][3]); x += 3; } }
  for (const [jx, R] of [[3, P.green], [8, P.yellow], [13, P.red]]) { o.rect(jx, 12 + T, 3, 4, '#c8d8d8'); o.set(jx, 12 + T, '#ffffff'); o.rect(jx, 13 + T, 3, 3, R[3]); o.set(jx, 13 + T, R[4]); o.hline(jx, jx + 2, 11 + T, W[4]); }
  o.set(19, 14 + T, '#e8344a'); o.set(20, 13 + T, '#ffb0b8'); o.set(20, 14 + T, '#a01428'); o.set(19, 15 + T, '#a01428'); o.set(18, 15 + T, M[3]); o.set(21, 15 + T, M[3]);
  let bx = 3; for (let k = 0; k < 6; k++) { const R = BK[(k + 3) % BK.length]; o.rect(bx, 19 + T, 3, 5, R[2]); o.vline(bx, 19 + T, 23 + T, R[3]); o.hline(bx, bx + 2, 21 + T, R[4]); bx += 3; }
  // potted fern on top
  o.rect(17, 1, 4, 3, '#b0603a'); o.hline(17, 20, 1, '#d88458'); o.vline(20, 1, 3, '#7a3a20');
  for (const [px, py, c] of [[16, 0, 4], [17, -1, 5], [19, -1, 4], [20, 0, 3], [21, -1, 4], [18, 0, 3], [15, 1, 3], [22, 1, 3]]) o.set(px, py + 1, P.leaf[c]);
  o.hline(1, 24, 28 + T, W[1]);
  return fin(o, [13, 32.6, 12, 1.6, 0.34]);
}
function windowLight() {
  const o = pc(26, 18);
  for (let y = 1; y < 17; y++) for (let x = 0; x < 26; x++) {
    const sx = x - Math.round((16 - y) * 0.4); if (sx < 2 || sx > 21) continue;
    const bar = (sx >= 11 && sx <= 12) || (y >= 8 && y <= 9); if (bar) continue;
    const edge = sx < 3 || sx > 20 || y < 2 || y > 15;
    o.blend(x, y, '#ffe6a8', edge ? 0.12 : 0.22);
  }
  return o;
}
function sprinkler(iron) {
  // riser pipe in a ring of turned soil, flat rotor disc with spray nozzles on top;
  // copper = 2 nozzles, iron = wider disc with 4 nozzles and a blue valve gem
  const o = pc(12, 13), R = iron ? M : P.copper, rx = iron ? 5 : 4.2;
  for (let y = 9; y <= 12; y++) for (let x = 1; x <= 10; x++) if (inEll(x, y, 6, 11, 4.4, 1.5)) o.set(x, y, y >= 11 ? E[1] : E[2]);
  o.hline(3, 8, 10, E[3]);
  o.rect(5, 6, 2, 5, R[2]); o.vline(5, 6, 10, R[4]); o.set(6, 10, R[1]);
  o.hline(4, 7, 10, R[3]); o.set(4, 10, R[4]); o.set(7, 10, R[1]);
  for (let y = 3; y <= 7; y++) for (let x = 0; x <= 11; x++) if (inEll(x, y, 6, 5.4, rx, 1.8)) o.set(x, y, y <= 4 ? R[5] : y === 5 ? R[4] : y === 6 ? R[3] : R[1]);
  const L = Math.round(6 - rx), Rt = Math.round(6 + rx) - 1;
  // nozzles: small dark mouths on the rim
  o.set(L, 5, R[1]); o.set(Rt, 5, R[1]); o.set(L - 1 < 0 ? 0 : L - 1, 5, R[3]); o.set(Rt + 1 > 11 ? 11 : Rt + 1, 5, R[2]);
  if (iron) { o.set(3, 7, R[1]); o.set(8, 7, R[1]); o.set(3, 6, R[2]); o.set(8, 6, R[2]); }
  // centre cap with valve
  o.rect(5, 1, 2, 4, R[3]); o.vline(5, 1, 3, R[5]); o.set(6, 4, R[2]); o.set(5, 0, R[4]); o.set(6, 0, R[3]);
  if (iron) { o.set(5, 2, '#6cb0ff'); o.set(6, 2, '#2a5a9a'); o.set(5, 1, '#c8e8ff'); }
  const out = fin(o, [6, 11.4, 4.8, 1.4, 0.3]);
  // spray droplets arcing off the nozzles
  const Wt = P.water;
  out.set(0, 3, Wt[5]); out.set(1, 2, Wt[6]); out.set(11, 3, Wt[5]); out.set(10, 2, Wt[6]);
  if (iron) { out.set(1, 9, Wt[5]); out.set(10, 9, Wt[5]); out.set(3, 0, Wt[6]); out.set(8, 0, Wt[6]); }
  return out;
}
function crystalLamp(f) {
  const o = pc(14, 26);
  // tripod base + pole
  o.hline(3, 10, 24, M[1]); o.set(3, 23, M[2]); o.set(10, 23, M[2]); o.line(4, 23, 6, 20, M[3]); o.line(9, 23, 7, 20, M[2]);
  o.vline(6, 9, 21, M[3]); o.vline(7, 9, 21, M[1]); o.set(6, 14, M[4]);
  // claw cradle
  o.set(3, 9, M[3]); o.set(4, 10, M[3]); o.set(10, 9, M[2]); o.set(9, 10, M[2]); o.hline(5, 8, 11, M[2]);
  const K = P.crystal;
  const co = pc(14, 26);
  prismLamp(co, K, f);
  outlineAuto(o);
  outlineAuto(co, { color: K[0] });
  const out = pc(14, 26); groundShadow(out, 7, 24.4, 5, 1.4, 0.34);
  return compose(out, halo(co, '#9ad8ff', { r: 3, a: 0.16 + 0.06 * Math.sin(f * Math.PI / 2) }), o, co);
}
function prismLamp(o, K, f) {
  for (let y = 0; y <= 10; y++) { const hw = y < 3 ? y : y > 8 ? 10 - y : 3; for (let dx = -hw; dx <= hw; dx++) { const x = 7 + dx - (dx >= 0 ? 0 : 1) * 0; o.set(6 + dx, y + 1, dx < 0 ? K[4] : dx === 0 ? K[3] : K[2]); } }
  const hy = 2 + (f % 4) * 2; o.set(5, hy, K[5]); o.set(5, hy + 1, '#ffffff'); o.set(6, 5, K[5]);
}
function stonePath(v) {
  // angular flagstones set into the ground: pale worn tops, lit top-left rims, sunk shadowed edges
  const o = pc(16, 16);
  const F = ['#3a3038', '#6e646c', '#8e8488', '#aaa0a2', '#c2b9b8', '#d8d0cc'];
  const sets = [
    [[[1, 2], [7, 1], [8, 6], [3, 8], [0, 6]], [[10, 2], [15, 3], [15, 8], [11, 9], [9, 6]], [[2, 10], [8, 9], [10, 14], [5, 15], [1, 13]], [[11, 11], [15, 11], [14, 15], [11, 14]]],
    [[[2, 1], [9, 2], [8, 7], [1, 7]], [[11, 1], [15, 2], [14, 6], [10, 6]], [[0, 9], [5, 9], [6, 14], [1, 15]], [[8, 9], [15, 9], [15, 14], [9, 15], [7, 13]]],
    [[[4, 0], [12, 1], [11, 6], [5, 7], [3, 4]], [[0, 8], [6, 9], [5, 14], [0, 14]], [[8, 9], [14, 8], [15, 13], [12, 15], [8, 14]], [[13, 2], [15, 3], [15, 6], [13, 6]]],
  ][v % 3];
  sets.forEach((pts, k) => {
    const t = pc(16, 16); t.poly(pts, F[3]);
    for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) {
      if (!t.opaque(x, y)) continue;
      const up = t.opaque(x, y - 1), lf = t.opaque(x - 1, y), dn = t.opaque(x, y + 1), rt = t.opaque(x + 1, y);
      let c = 4;
      if (!dn || !rt) c = 2; else if (!up || !lf) c = 5;
      else if (hash2(x, y, k + v * 7) < 0.05) c = 3;
      o.set(x, y, F[c]);
    }
    const [ax, ay] = pts[0], [bx, by] = pts[2]; const mx = Math.round((ax * 2 + bx) / 3) + 1, my = Math.round((ay * 2 + by) / 3) + 1;
    if (t.opaque(mx, my) && t.opaque(mx + 1, my + 1)) { o.set(mx, my, F[1]); o.set(mx + 1, my + 1, F[1]); o.set(mx + 1, my, F[4]); }
  });
  const out = pc(16, 16);
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) if ((o.get(x, y) >>> 24) === 255 && !(o.get(x, y + 1) >>> 24) && y < 15) out.blend(x, y + 1, '#1c1029', 0.35);
  outlineAuto(o, { color: '#4a3e40' }); out.draw(o);
  return out;
}
function gardenStatue() {
  // a little stone mole miner (helmet + lamp) holding a ruby aloft, on a mossy plinth
  const o = pc(18, 28);
  brick(o, 2, 19, 14, 7, S, { seed: 5, bw: 7, bh: 4 }); o.rect(1, 17, 16, 2, S[4]); o.hline(1, 16, 17, S[6]); o.hline(2, 15, 25, S[1]); o.vline(2, 19, 25, S[4]);
  for (const [x, y] of [[3, 25], [4, 24], [14, 25], [5, 19], [15, 18]]) o.set(x, y, P.moss[3]);
  const V = ['#3a3440', '#5a5260', '#7c7482', '#a09aa4', '#c4bec4', '#e4e0e0'];
  const m = maskFn(18, 28, (x, y) => inEll(x, y, 8.5, 13.2, 4.8, 4.4) || inEll(x, y, 8.5, 7.6, 3.6, 3.2));
  shadeVolume(o, m, 18, 28, V, { base: 3, contrast: 2.2, facets: 0, dither: 0, round: 2.4, vgrad: 0.8 });
  // helmet dome + brim + lamp
  for (let y = 3; y <= 6; y++) for (let x = 4; x <= 13; x++) if (inEll(x, y, 8.5, 6, 4.2, 3)) o.set(x, y, y < 5 ? Y[4] : Y[3]);
  o.hline(4, 13, 6, Y[2]); o.set(6, 4, Y[5]); o.set(8, 3, Y[5]);
  o.set(8, 5, '#fff8d8'); o.set(9, 5, '#ffe08a');
  // face: pink snout, beady eyes, whiskers
  o.set(8, 9, '#e8a0a0'); o.set(9, 9, '#c87878'); o.set(8, 10, '#c87878');
  o.set(6, 8, V[0]); o.set(11, 8, V[0]); o.set(5, 10, V[2]); o.set(12, 10, V[2]);
  // paws + feet
  o.set(5, 15, V[4]); o.set(4, 15, V[3]); o.hline(5, 7, 17, V[2]); o.hline(10, 12, 17, V[2]); o.set(5, 17, V[4]); o.set(10, 17, V[4]);
  // raised right arm with a ruby
  o.line(12, 12, 14, 7, V[3]); o.line(13, 12, 15, 7, V[1]); o.set(14, 8, V[4]);
  o.set(14, 4, '#ffb0b8'); o.set(15, 4, '#e8344a'); o.set(14, 5, '#e8344a'); o.set(15, 5, '#a01428'); o.set(14, 6, '#a01428'); o.set(16, 4, '#a01428'); o.set(13, 5, '#c82838');
  const out = fin(o, [9, 25.6, 8, 1.8, 0.36]);
  out.set(14, 3, '#fff8ee');
  return out;
}
function oreSorter() {
  const o = pc(20, 28);
  // legs + frame
  for (const lx of [2, 16]) { o.rect(lx, 10, 2, 16, W[2]); o.vline(lx, 10, 25, W[3]); }
  // hopper with ore
  o.poly([[2, 2], [18, 2], [13, 9], [7, 9]], M[3]); o.hline(2, 17, 2, M[5]); o.line(2, 2, 7, 8, M[4]); o.line(17, 2, 13, 8, M[1]);
  for (const [x, y, c] of [[6, 1, '#837d85'], [8, 1, '#c0673a'], [10, 0, '#a7a0a3'], [12, 1, '#f2cd4c'], [14, 1, '#837d85'], [9, 1, '#4f8fe6']]) { o.set(x, y, c); o.set(x + 1, y, tone(c, 0.2)); }
  // sorting drum with slats + brass gear
  o.rect(4, 10, 12, 6, M[2]); o.hline(4, 15, 10, M[4]); for (let x = 5; x < 15; x += 2) o.vline(x, 11, 14, M[1]); o.hline(4, 15, 15, M[1]);
  for (let y = 9; y <= 16; y++) for (let x = 14; x <= 20; x++) { const d = Math.hypot(x + .5 - 17, y + .5 - 12.5); if (d <= 3.2) o.set(x, y, d < 1.2 ? Y[1] : d > 2.4 ? ((Math.round(Math.atan2(y - 12.5, x - 17) * 2.6) & 1) ? Y[3] : null) : Y[3]); }
  o.set(16, 11, Y[5]);
  // three chutes into bins
  const bins = [[3, '#c0673a', '#f5b98c'], [8, '#8792a2', '#e6edf2'], [13, '#2c4c98', '#6c9ce0']];
  for (const [bx, c1, c2] of bins) {
    o.line(bx + 2, 16, bx + 2, 18, M[3]);
    o.rect(bx, 19, 5, 6, W[3]); o.hline(bx, bx + 4, 19, W[5]); o.vline(bx + 4, 19, 24, W[1]); o.hline(bx, bx + 4, 24, W[1]);
    o.set(bx + 1, 18, c1); o.set(bx + 2, 18, c2); o.set(bx + 3, 18, c1);
  }
  return fin(o, [10, 25.6, 9.4, 1.8, 0.36]);
}
function autoSmelter(f) {
  const o = pc(20, 30);
  // chimney pipe with cap
  o.rect(12, 1, 4, 9, M[2]); o.vline(12, 1, 9, M[4]); o.vline(15, 1, 9, M[1]); o.rect(11, 0, 6, 2, M[3]); o.hline(11, 16, 0, M[5]);
  // domed riveted iron body with copper bands
  for (let y = 7; y <= 26; y++) for (let x = 2; x <= 17; x++) {
    if (y < 10 && !inEll(x, y, 9.5, 10.5, 8, 3.6)) continue;
    const u = (x - 2) / 15; o.set(x, y, u < 0.18 ? M[4] : u < 0.6 ? M[3] : u < 0.85 ? M[2] : M[1]);
  }
  for (let x = 4; x <= 15; x++) if (inEll(x, 7, 9.5, 10.5, 8, 3.6)) o.set(x, 7, M[5]);
  for (const by of [11, 23]) for (let x = 2; x <= 17; x++) { o.set(x, by, x < 6 ? P.copper[4] : x < 13 ? P.copper[3] : P.copper[2]); o.set(x, by + 1, P.copper[1]); }
  for (let x = 3; x <= 16; x += 3) o.set(x, 21, M[5]);
  // hatch frame + glowing window (animated)
  o.rect(4, 14, 9, 7, M[1]); o.hline(4, 12, 14, M[2]); o.set(4, 14, M[4]);
  const g = [['#9a2412', '#d44a12', '#f27d1c'], ['#b8341a', '#f27d1c', '#ffb53a'], ['#c43c1a', '#ffb53a', '#ffe58a'], ['#b8341a', '#f27d1c', '#ffb53a']][f & 3];
  const win = pc(20, 30);
  for (let y = 15; y <= 19; y++) for (let x = 5; x <= 11; x++) win.set(x, y, y === 19 ? g[0] : (x * 2 + y + f) % 5 === 0 ? g[2] : g[1]);
  win.set(5, 15, '#ffe9b0');
  // pressure gauge (rim, face, needle wobble)
  for (let y = 13; y <= 18; y++) for (let x = 13; x <= 18; x++) { const d = Math.hypot(x + .5 - 15.5, y + .5 - 15.5); if (d <= 2.6) o.set(x, y, d > 1.8 ? M[1] : '#f4ece4'); }
  o.set(15, 15, '#2a2030'); const nd = [[16, 14], [16, 15], [15, 14], [16, 14]][f & 3]; o.set(nd[0], nd[1], P.red[3]); o.set(14, 16, '#c8c0c0');
  // feed tray with ore + base skid
  o.rect(0, 24, 3, 2, M[2]); o.set(0, 24, M[4]); o.set(1, 23, '#c0673a'); o.set(0, 23, '#8792a2');
  o.rect(1, 26, 18, 2, M[1]); o.hline(1, 18, 26, M[2]); o.set(2, 27, M[0]); o.set(17, 27, M[0]);
  outlineAuto(o);
  const out = pc(20, 30); groundShadow(out, 10, 27.6, 9, 1.8, 0.38);
  return compose(out, o, halo(win, '#ff7a30', { r: 2, a: 0.2 }), win);
}
function cartStation() {
  const w = 38, h = 42, o = pc(w, h);
  // plank deck
  planks(o, 1, 31, 36, 8, { dir: 'v', size: 4, base: 4, seed: 9 }); o.hline(1, 36, 31, W[6]); o.hline(1, 36, 38, W[1]); o.vline(36, 31, 38, W[2]);
  // canopy posts + roof
  for (const px of [4, 32]) { o.rect(px, 8, 2, 24, W[3]); o.vline(px, 8, 31, W[4]); }
  for (let y = 0; y < 9; y++) for (let x = 0; x < w; x++) { const inset = Math.max(0, 3 - y); if (x < inset || x > w - 1 - inset) continue; o.set(x, y, y === 8 ? '#1e3a3a' : (x + (y >> 1) * 2) % 5 === 0 ? '#2a5a5a' : y < 3 ? '#5aa098' : '#3a7a76'); }
  o.hline(3, w - 4, 0, '#8cd0c0');
  // route map board
  o.rect(9, 11, 20, 14, W[2]); o.rect(10, 12, 18, 12, P.parchment[4]); o.hline(10, 27, 12, P.parchment[5]);
  const route = [[12, 21], [15, 18], [18, 19], [21, 15], [25, 14]];
  for (let k = 0; k + 1 < route.length; k++) o.line(route[k][0], route[k][1], route[k + 1][0], route[k + 1][1], P.red[2]);
  for (const [x, y] of route) { o.set(x, y, P.red[4]); }
  o.set(12, 21, '#4f8fe6'); o.set(25, 14, Y[4]); o.hline(11, 14, 14, P.parchment[2]); o.hline(19, 25, 22, P.parchment[2]);
  // bell under the roof
  o.set(28, 9, M[2]); o.rect(27, 10, 3, 2, Y[3]); o.set(27, 10, Y[5]); o.set(28, 12, Y[1]);
  // passenger cart on a short rail stub
  for (const ry of [36, 38]) o.hline(2, 16, ry, M[3]);
  o.rect(3, 27, 12, 7, P.blue[2]); o.hline(3, 14, 27, P.blue[4]); o.vline(3, 27, 33, P.blue[3]); o.rect(5, 29, 8, 3, P.blue[1]); o.hline(3, 14, 33, P.blue[0]);
  o.hline(2, 15, 26, Y[3]); o.set(2, 26, Y[5]);
  for (const wx of [5, 12]) { o.rect(wx, 34, 2, 2, M[1]); o.set(wx, 34, M[3]); }
  // bumper post
  o.rect(17, 33, 2, 4, P.red[3]); o.set(17, 33, P.red[5]);
  outlineAuto(o);
  const out = pc(w, h); groundShadow(out, 19, 39, 18, 2.6, 0.34);
  return compose(out, o);
}
function fenceH() {
  const o = pc(16, 16);
  for (const ry of [5, 9]) { o.hline(0, 15, ry, W[4]); o.hline(0, 15, ry + 1, W[2]); for (let x = 0; x < 16; x++) if (hash2(x, ry, 2) < 0.15) o.set(x, ry, W[3]); }
  o.rect(6, 2, 4, 12, W[3]); o.vline(6, 2, 13, W[5]); o.vline(9, 2, 13, W[1]); o.hline(6, 9, 2, W[6]); o.set(6, 1, W[4]); o.set(7, 1, W[5]); o.set(8, 1, W[4]); o.set(8, 7, W[2]);
  const out = pc(16, 16); groundShadow(out, 8, 14, 4, 1.2, 0.36); for (let x = 0; x < 16; x++) out.blend(x, 13, '#1c1029', 0.16);
  outlineAuto(o, { color: W[0] });
  // let rails run seamlessly across tiles: remove outline pixels on the left/right borders between rails
  for (const ry of [5, 6, 9, 10]) { o.set(0, ry, ry === 5 || ry === 9 ? W[4] : W[2]); o.set(15, ry, ry === 5 || ry === 9 ? W[4] : W[2]); }
  return compose(out, o);
}
function fenceV() {
  const o = pc(8, 32);
  o.rect(3, 0, 2, 22, W[3]); o.vline(3, 0, 21, W[5]); o.vline(4, 0, 21, W[2]);
  o.rect(2, 17, 4, 12, W[3]); o.vline(2, 17, 28, W[5]); o.vline(5, 17, 28, W[1]); o.hline(2, 5, 17, W[6]); o.set(3, 16, W[5]); o.set(4, 16, W[4]);
  outlineAuto(o, { color: W[0] });
  o.set(3, 0, W[5]); o.set(4, 0, W[2]);
  const out = pc(8, 32); groundShadow(out, 4, 29.4, 3.2, 1.1, 0.36);
  return compose(out, o);
}
function fencePost() {
  const o = pc(8, 16);
  o.rect(2, 2, 4, 12, W[3]); o.vline(2, 2, 13, W[5]); o.vline(5, 2, 13, W[1]); o.hline(2, 5, 2, W[6]); o.set(3, 1, W[5]); o.set(4, 1, W[4]);
  return fin(o, [4, 14, 3.4, 1.2, 0.36], { color: W[0] });
}
function gate() {
  const o = pc(16, 16);
  for (const px of [0, 14]) { o.rect(px, 1, 2, 13, W[3]); o.vline(px, 1, 13, W[5]); o.hline(px, px + 1, 1, W[6]); }
  for (const ry of [4, 10]) { o.hline(2, 13, ry, W[5]); o.hline(2, 13, ry + 1, W[3]); }
  for (let x = 3; x <= 12; x += 3) { o.vline(x, 3, 12, W[4]); o.vline(x + 1, 3, 12, W[2]); }
  o.line(2, 11, 13, 5, W[5]); o.line(2, 12, 13, 6, W[2]);
  o.rect(12, 7, 2, 2, M[3]); o.set(12, 7, M[5]);
  const out = pc(16, 16); groundShadow(out, 8, 14, 7, 1.2, 0.3);
  outlineAuto(o, { color: W[0] });
  return compose(out, o);
}
function well() {
  const o = pc(24, 34);
  // roof
  for (let y = 0; y < 8; y++) for (let x = 0; x < 24; x++) { const inset = Math.max(0, 7 - y * 2); if (x < inset || x > 23 - inset) continue; o.set(x, y, y === 7 ? W[1] : ((x + y) % 4 === 0) ? P.thatch[2] : y < 3 ? P.thatch[5] : x < 12 ? P.thatch[4] : P.thatch[3]); }
  o.hline(8, 15, 0, P.thatch[5]);
  for (const px of [3, 19]) { o.rect(px, 8, 2, 15, W[3]); o.vline(px, 8, 22, W[4]); }
  // crank axle + rope + bucket
  o.hline(3, 21, 10, W[4]); o.hline(3, 21, 11, W[2]); o.set(22, 10, M[3]); o.set(23, 11, M[3]); o.set(23, 12, W[4]);
  o.vline(12, 12, 15, '#c8a060'); o.rect(10, 16, 5, 3, W[3]); o.hline(10, 14, 16, M[4]); o.hline(10, 14, 18, W[1]);
  // stone ring + dark water
  for (let y = 18; y <= 23; y++) for (let x = 1; x <= 22; x++) if (inEll(x, y, 12, 20.5, 11, 3.2)) o.set(x, y, inEll(x, y, 12, 20.8, 8.4, 2) ? (y === 20 && x > 6 && x < 11 ? P.water[3] : P.water[1]) : S[5]);
  brick(o, 1, 22, 22, 9, S, { seed: 9, bw: 4, bh: 3 });
  for (let y = 22; y <= 30; y++) { o.set(1, y, S[5]); o.set(22, y, S[1]); }
  o.hline(2, 21, 30, S[1]);
  // redraw bucket over the rim
  o.rect(10, 16, 5, 4, W[3]); o.hline(10, 14, 16, M[4]); o.hline(10, 14, 17, W[4]); o.hline(10, 14, 19, W[1]); o.set(12, 15, '#c8a060');
  for (const [x, y] of [[3, 29], [20, 28], [6, 30]]) o.set(x, y, P.moss[3]);
  return fin(o, [12, 30.6, 11, 2.2, 0.36]);
}
function pebbles(v) {
  // a loose cluster of shaded pebbles (2-4 px) with tiny contact shadows
  const o = pc(16, 16), sh = pc(16, 16);
  const spots = [[[4, 6, 3], [7, 8, 2], [11, 5, 2], [9, 12, 3], [3, 11, 1]], [[5, 4, 2], [10, 9, 3], [12, 12, 2], [4, 10, 2], [8, 6, 1]], [[7, 5, 3], [3, 9, 2], [12, 7, 2], [6, 12, 2], [10, 13, 1], [13, 3, 1]]][v % 3];
  spots.forEach(([x, y, r], k) => {
    const R = hash2(k, v, 4) < 0.3 ? ['#5a4a3a', '#8a7058', '#b09070', '#d0b490'] : ['#4a4048', '#7a7078', '#a49a9c', '#cec6c4'];
    const w = r === 1 ? 2 : r === 2 ? 3 : 4, h = r === 1 ? 1 : r === 2 ? 2 : 3;
    for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) { if (r === 3 && (i === 0 || i === w - 1) && (j === 0)) continue; o.set(x + i, y + j, j === 0 ? R[3] : j === h - 1 ? R[1] : R[2]); }
    o.set(x + (r === 3 ? 1 : 0), y, r === 1 ? R[3] : '#ece4dc');
    for (let i = 0; i < w; i++) sh.blend(x + i, y + h, '#1c1029', 0.35);
  });
  outlineAuto(o, { color: '#3a3038' });
  sh.draw(o); return sh;
}
function digSpot() {
  // freshly churned soil mound with a dark burrow and three wriggling worm-tips poking out
  const o = pc(16, 16);
  for (let y = 5; y < 15; y++) for (let x = 1; x < 15; x++) {
    const d = ((x + .5 - 8) / 6) ** 2 + ((y + .5 - 10.5) / 3.8) ** 2 + (hash2(x, y, 1) - .5) * 0.3;
    if (d > 1) continue;
    o.set(x, y, d > 0.72 ? (y < 10 ? E[3] : E[2]) : d < 0.22 ? E[0] : d < 0.4 ? E[1] : E[2]);
  }
  // clods around the rim: lit top-left, shaded bottom-right
  for (const [x, y] of [[3, 8], [11, 7], [13, 11], [2, 12], [6, 14], [10, 14]]) {
    o.set(x, y, E[4]); o.set(x + 1, y, E[3]); o.set(x, y + 1, E[3]); o.set(x + 1, y + 1, E[1]);
  }
  const wc = ['#3a1c18', '#a8505a', '#e8848a', '#ffc4b8'];
  const worm = (x, y, h, lean) => {
    for (let i = 0; i < h; i++) {
      const xx = x + ((i >> 1) % 2 ? lean : 0), yy = y - i;
      o.set(xx, yy, i === h - 1 ? wc[3] : i === 0 ? wc[1] : wc[2]); o.set(xx + 1, yy, wc[0]);
    }
    o.set(x + 1, y + 1, wc[0]); o.set(x + 2, y, wc[0]);
  };
  worm(4, 11, 4, 1); worm(8, 10, 5, -1); worm(11, 12, 4, 1);
  return o;
}
function rock(big, v) {
  const w = big ? 26 : 14, h = big ? 22 : 12, o = pc(w, h);
  const cx = w / 2, by = h - 2;
  const mask = maskFn(w, h, big
    ? (x, y) => inEll(x, y, cx - 1 + v, by - 8, 11 - v, 8) || inEll(x, y, cx + 6 - v * 10, by - 4, 5, 4) || inEll(x, y, cx - 3, by - 14 + v, 5, 3.4)
    : (x, y) => inEll(x, y, cx + (v ? -1 : 0), by - 4, 5.6 - v, 4.2) || (v === 1 && inEll(x, y, cx + 4, by - 2, 2.4, 2)));
  rockPlanes(o, mask, w, h, ROCKR, 31 + v * 7 + (big ? 50 : 0), { creaseEvery: big ? 8 : 6, grit: big ? 0.9 : 0.6, fracture: big });
  if (big) {
    for (let x = 0; x < w; x++) { let top = -1; for (let y = 0; y < h; y++) if (mask[y * w + x]) { top = y; break; } if (top < 0 || x < 4 || x > w - 6) continue; if (hash2(x, v, 7) < 0.7) { o.set(x, top, P.moss[4]); o.set(x, top + 1, P.moss[3]); if (hash2(x, v, 8) < 0.4) o.set(x, top + 2, P.moss[2]); } }
    tuft(o, 3, by + 1); tuft(o, w - 4, by);
  }
  outlineAuto(o, { color: ROCKR[0] });
  const out = pc(w, h); groundShadow(out, cx, by + 0.6, big ? 11 : 5.6, big ? 2.6 : 1.6, 0.38);
  return compose(out, o);
}
function skullSign() {
  const o = pc(14, 24);
  o.rect(6, 8, 2, 15, W[3]); o.vline(6, 8, 22, W[4]); o.set(7, 22, W[1]);
  o.line(3, 6, 10, 9, W[3]); o.line(3, 7, 10, 10, W[2]);
  // horned skull
  const B = ['#5a4a3a', '#a89478', '#d8cab0', '#f4ecdc', '#fffaf0'];
  for (let y = 1; y <= 9; y++) for (let x = 3; x <= 10; x++) if (inEll(x, y, 7, 4.6, 3.6, 3.8) || (y > 6 && x > 4 && x < 9)) o.set(x, y, y < 3 ? B[4] : x < 6 ? B[3] : B[2]);
  o.set(5, 4, '#1a1018'); o.set(5, 5, '#2a1a20'); o.set(8, 4, '#1a1018'); o.set(8, 5, '#2a1a20'); o.set(6, 7, B[1]); o.set(7, 7, B[1]);
  for (let x = 5; x <= 8; x++) o.set(x, 9, (x & 1) ? B[2] : B[1]);
  o.line(3, 3, 0, 1, B[2]); o.set(0, 0, B[3]); o.line(10, 3, 13, 1, B[1]); o.set(13, 0, B[2]);
  // tattered red ribbon
  o.set(8, 11, P.red[3]); o.set(9, 12, P.red[3]); o.set(9, 13, P.red[2]); o.set(10, 14, P.red[3]); o.set(8, 12, P.red[4]);
  return fin(o, [7, 22.6, 4, 1.4, 0.36]);
}

// Hub merchant stall (Mosslight / Frostglass / Verdant / Starfall / Vein Below): two posts, a striped
// cloth awning, a plank counter with goods and a hanging coin sign. Variant = awning colour per hub.
const STALL_CLOTH = [P.red, P.blue, P.green, P.purple, P.yellow];
function tradeStall(v = 0) {
  const o = pc(34, 36), C = STALL_CLOTH[v % STALL_CLOTH.length], CR = P.parchment;
  // posts
  for (const px of [3, 29]) { o.rect(px, 9, 2, 25, W[3]); o.vline(px, 9, 33, W[4]); o.set(px + 1, 33, W[1]); }
  // awning: slanted roof face (rows 2..8) with alternating stripes, scalloped valance (rows 9..11)
  for (let y = 2; y <= 8; y++) for (let x = 1; x <= 32; x++) {
    const inset = Math.max(0, 3 - y); if (x < 1 + inset || x > 32 - inset) continue;
    const stripe = Math.floor((x - 1) / 4) & 1, R = stripe ? CR : C;
    o.set(x, y, y <= 3 ? R[5] : y <= 5 ? R[4] : R[3]);
  }
  for (let x = 1; x <= 32; x++) {
    const stripe = Math.floor((x - 1) / 4) & 1, R = stripe ? CR : C, k = (x - 1) % 4;
    o.set(x, 9, R[2]); o.set(x, 10, R[2]); if (k === 1 || k === 2) o.set(x, 11, R[1]);
  }
  o.hline(2, 31, 1, C[5]);
  // back shelf with jars, counter with crates of goods
  o.rect(5, 14, 24, 2, W[2]); o.hline(5, 28, 14, W[4]);
  const jars = [[7, P.green], [11, P.yellow], [15, P.red], [19, P.blue], [23, P.purple]];
  for (const [x, R] of jars) { o.rect(x, 11, 3, 3, R[3]); o.set(x, 11, R[5]); o.set(x + 2, 13, R[1]); o.hline(x, x + 2, 10, W[5]); }
  planks(o, 4, 21, 26, 11, { dir: 'h', size: 3, base: 3, seed: 11 });
  o.hline(3, 30, 20, W[6]); o.hline(3, 30, 21, W[4]); o.hline(4, 29, 31, W[1]);
  // goods on the counter: a basket of produce, an ore crate, a bread loaf
  for (let x = 6; x <= 12; x++) { o.set(x, 19, W[2]); if (x > 6 && x < 12) o.set(x, 18, (x & 1) ? P.red[4] : P.autumn[4]); }
  o.set(8, 17, P.green[4]); o.set(10, 17, P.red[5]);
  o.rect(15, 16, 6, 4, W[3]); o.hline(15, 20, 16, W[5]); o.set(16, 15, M[4]); o.set(18, 15, P.copper[4]); o.set(19, 15, M[5]);
  for (let x = 23; x <= 28; x++) o.set(x, 19, x === 23 || x === 28 ? E[3] : E[5]); o.hline(24, 27, 18, E[6]);
  // hanging coin sign on the right post
  o.rect(26, 23, 6, 5, W[4]); o.frame(26, 23, 6, 5, W[2]);
  for (let y = 24; y <= 26; y++) for (let x = 27; x <= 30; x++) if (Math.hypot(x + .5 - 29, y + .5 - 25.5) <= 1.6) o.set(x, y, x < 29 ? Y[5] : Y[3]);
  for (const [x, y] of [[5, 22], [28, 22], [5, 29], [28, 29]]) nail(o, x, y);
  return fin(o, [17, 33.6, 15, 2.6, 0.38]);
}

// Sprite table: id -> [w-agnostic painter(frame, variant), ox, oy]. Anchor (ox, oy) = feet.
const SPRITES = {
  sign: [sign, 8, 19], notice_board: [noticeBoard, 15, 29], crate: [crate, 8, 17], barrel: [barrel, 7, 18],
  lantern_post: [lanternPost, 6, 33], torch_wall: [torchWall, 5, 19], campfire: [campfire, 10, 17],
  mine_entrance: [mineEntrance, 32, 51], lift: [lift, 18, 49], ladder_down: [ladderDown, 8, 16], ladder_up: [ladderUp, 8, 30],
  rail_h: [railH, 8, 16], rail_v: [railV, 8, 16], minecart: [minecart, 10, 17], mine_beam: [mineBeam, 11, 43],
  shipping_bin: [shippingBin, 12, 21], chest: [() => chest(false), 8, 15], bed: [bed, 10, 28], furnace: [furnace, 12, 30],
  workbench: [workbench, 14, 21], anvil: [anvil, 8, 13], kitchen: [kitchen, 14, 24], storage_box: [storageBox, 12, 17],
  rug: [rug, 16, 19], table: [table, 11, 18], shelf: [shelf, 13, 33], window_light: [windowLight, 13, 16],
  sprinkler: [() => sprinkler(false), 6, 12], iron_sprinkler: [() => sprinkler(true), 6, 12], crystal_lamp: [crystalLamp, 7, 25],
  stone_path: [(f, v) => stonePath(v), 8, 16], garden_statue: [gardenStatue, 9, 26], ore_sorter: [oreSorter, 10, 26],
  auto_smelter: [autoSmelter, 10, 28], cart_station: [cartStation, 19, 39], fence_h: [fenceH, 8, 14], fence_v: [fenceV, 4, 30],
  fence_post: [fencePost, 4, 14], gate: [gate, 8, 14], well: [well, 12, 31], pebbles: [(f, v) => pebbles(v), 8, 16],
  dig_spot: [digSpot, 8, 16], rock_small: [(f, v) => rock(false, v), 7, 11], rock_big: [(f, v) => rock(true, v), 13, 21],
  skull_sign: [skullSign, 7, 23], trade_stall: [(f, v) => tradeStall(v), 17, 34],
};
// Extra named sprites systems may swap in (documented in the integrator report).
const EXTRA = { 'p:chest_open': [() => chest(true), 8, 15] };

registerBaker('props:common', A => {
  for (const id in SPRITES) {
    const def = PROPS[id] || {}; const [paint, ox, oy] = SPRITES[id];
    const vars = def.variants > 1 ? def.variants : 0, frames = def.anim ? def.anim.frames : 0;
    const base = 'p:' + id;
    const one = (name, v) => {
      if (frames) { for (let f = 0; f < frames; f++) { const c = paint(f, v); A.add(name + '.f' + f, c, { ox, oy }); if (f === 0) A.add(name, c, { ox, oy }); } }
      else A.add(name, paint(0, v), { ox, oy });
    };
    if (vars) { for (let v = 0; v < vars; v++) one(base + ':' + v, v); if (!A.has(base)) one(base, 0); }
    else one(base, 0);
  }
  for (const n in EXTRA) { const [paint, ox, oy] = EXTRA[n]; A.add(n, paint(0, 0), { ox, oy }); }
});
