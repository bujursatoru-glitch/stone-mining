// Frostglass Ridge props (atlas group 'zone:frostglass'): snow-laden pines and birches, glowing
// ice crystals, the frozen waterfall, ice pillars, the ring of frozen statues, the surveyors' cabin
// and the small life of a snowed-in camp. Terrain lives in ../tiles/frostglass.js. Every sprite is
// baked from src/data/props/frostglass.js (variants x frames), anchored at the feet.
//
// Look: cool blue-white with crisp ice highlights, aurora-tinted accents (cyan/violet glints),
// warm firelight as the only hot colour; blue contact shadows; snow heaped against every base.
import { registerBaker } from '../../render/atlas.js';
import { P } from '../palette.js';
import {
  hash2, jit, mulberry32, SWAY, opq, layer, outline, groundShadow, eachEllipse, halo, rowShade, cylIndex,
  paintPuffs, trunk, bakeProps, chunks,
} from './sf-kit.js';
import DEFS from '../../data/props/frostglass.js';

// --- ramps (dark -> light; [0] = outline) ---------------------------------------------------------
const PINE = ['#0a161c', '#10282c', '#183a38', '#225044', '#30664e', '#448060', '#62a078'];
const SN = ['#4c5a8c', '#7a8cbc', '#a6b6da', '#c8d6ec', '#e6eef8', '#ffffff'];                  // snow on objects
const ICEP = ['#1a3a6a', '#2a5a94', '#3e80bc', '#62a8dc', '#98d4f0', '#d4f4fc', '#ffffff'];
const SLATE = ['#1e2438', '#343c56', '#4c5674', '#667292', '#808caa', '#a0aac4'];
const BIRCH = ['#2a2a34', '#5c5a66', '#a8a4a8', '#cfcac6', '#ece8e2', '#fffaf2'];
const GOLDLEAF = ['#3a2a10', '#6a4a14', '#a0741e', '#cca030', '#ecc858', '#fae69a', '#fff4c8'];
const JUNIPER = ['#0e1e22', '#18323a', '#22484c', '#30605e', '#467a70', '#64968a', '#8cb4a8'];
const GRANITE = ['#1e2030', '#33364a', '#4c5066', '#686c82', '#868aa0', '#a6aabc'];
const WD = P.wood;
const BARK = ['#1e1416', '#34221e', '#4c342a', '#664634', '#825c42', '#9e7652'];
const STONE = ['#22222e', '#3a3a48', '#545462', '#6e6e7a', '#8a8894', '#aaa6ae'];
const FIRE = ['#7a2a10', '#c4561a', '#f0922c', '#ffc860', '#fff0b0'];
const SHADOW = '#22306a40', SHADOW_IN = '#22306a66';
const shadowB = (p, cx, cy, rx, ry) => groundShadow(p, cx, cy, rx, ry, SHADOW, SHADOW_IN);

/** Snow mound heaped against a base (drawn in front). */
function snowHeap(p, cx, cy, rx, ry, seed = 1) {
  eachEllipse(cx, cy, rx, ry, (x, y, dx, dy) => {
    if (dy > 0.2) return;
    p.set(x, y, dy < -0.6 ? (dx < 0.3 ? SN[5] : SN[4]) : dx > 0.55 ? SN[2] : hash2(x, y, seed) < 0.1 ? SN[5] : SN[3]);
  });
  for (let x = Math.round(cx - rx + 1); x <= Math.round(cx + rx - 1); x++) if (hash2(x, cy, seed + 1) < 0.4) p.set(x, Math.round(cy), SN[2]);
}
/** Snow cap over the opaque top of layer L: depth px of snow following the silhouette top. */
function snowCap(L, depth, seed, x0 = 0, x1 = L.w) {
  for (let x = x0; x < x1; x++) {
    let top = -1; for (let y = 0; y < L.h; y++) if (opq(L, x, y)) { top = y; break; }
    if (top < 0) continue;
    const d = depth + Math.floor(hash2(x, 0, seed) * 2);
    for (let k = 0; k < d; k++) if (opq(L, x, top + k)) L.set(x, top + k, k === 0 ? SN[x < L.w / 2 ? 5 : 4] : k === d - 1 ? SN[2] : SN[x < L.w / 2 ? 4 : 3]);
  }
}

// --- trees & shrubs ------------------------------------------------------------------------------------
function pineSnow(p, v) {
  // canvas 36x71, anchor (17, 68): conifer tiers bowed under snow
  const cx = 17, base = 68, tiers = v ? 6 : 5, topY = v ? 3 : 7, th = v ? 13 : 14, w = v ? 28 : 32;
  shadowB(p, cx + 3, base - 1, 12, 3.6);
  const tl = layer(p); trunk(tl, cx, base - 10, base - 1, 4, BARK, { seed: 71, flare: 2 }); outline(tl, BARK[0], BARK[1]); p.draw(tl);
  const cl = layer(p), step = (base - 12 - topY - th) / (tiers - 1);
  for (let t = tiers - 1; t >= 0; t--) {
    const ty = Math.round(topY + t * step), hw = (w / 2) * (0.3 + 0.7 * (t + 1) / tiers), bot = ty + th;
    for (let y = ty; y <= bot + 1; y++) for (let x = Math.floor(cx - hw - 1); x <= Math.ceil(cx + hw + 1); x++) {
      const dx = x + 0.5 - cx, ady = Math.abs(dx);
      const edge = bot - (Math.abs(((x % 4) + 4) % 4 - 1.5) > 1 ? 0 : 1) - (ady > hw * 0.8 ? 1 : 0);
      const upper = ty + ady * (th / hw) * 0.95;
      if (y < upper || y > edge || ady > hw) continue;
      const u = dx / hw, depth = y - upper;
      // snow mantle on the upper surface of each tier, thicker toward the middle, lumpy on the rim
      const sd = 2.2 + (1 - Math.abs(u)) * 2.2 + hash2(x, t, 73) * 1.6;
      if (depth < sd) { cl.set(x, y, depth < 1 ? SN[u < 0.15 ? 5 : 4] : u < -0.3 ? SN[4] : u < 0.35 ? SN[3] : SN[2]); continue; }
      let L = -u * 0.55 - (y - ty) / th * 0.35 + 0.25 + (hash2(x, y, 72 + t) - 0.5) * 0.3;
      let i = y >= edge - 1 ? 1 : L < -0.2 ? 2 : L < 0.12 ? 3 : L < 0.38 ? 4 : 5;
      if (i >= 4 && (x + y * 2) % 5 === 0) i = 3;
      cl.set(x, y, PINE[i]);
    }
  }
  outline(cl, PINE[0], PINE[1]); p.draw(cl);
  p.set(cx, topY - 1, SN[5]); p.set(cx, topY, SN[4]);
  // a few clumps sliding off the tips
  for (let k = 0; k < 3; k++) { const x = cx - w / 2 + 4 + k * 9, y = 30 + k * 9; if (opq(p, x, y - 1)) { p.set(x, y, SN[4]); p.set(x + 1, y, SN[3]); } }
  snowHeap(p, cx, base, 9, 2.6, 75 + v);
}
function birchSnow(p, v, f) {
  // canvas 38x63, anchor (18, 60): slender white birch, golden late leaves (v0) or bare and frosted (v1)
  const cx = 18, base = 60;
  shadowB(p, cx + 3, base - 1, 10, 3);
  const tl = layer(p);
  for (let y = 18; y < base; y++) { const hw = 1.6 + (y - 18) / 42 * 0.8 + (y > base - 3 ? 1 : 0), x0 = cx + Math.round(Math.sin(y * 0.12) * 0.8); for (let x = Math.round(x0 - hw); x < Math.round(x0 + hw); x++) tl.set(x, y, BIRCH[4]); }
  rowShade(tl, BIRCH, (u, x, y) => { let i = u < 0.35 ? 5 : u < 0.7 ? 4 : 3; if (hash2(x >> 1, y, 81) < 0.12) i = 1; return i; });   // black lenticel marks
  for (const [x0, y0, x1, y1] of [[cx, 30, cx - 10, 18], [cx, 26, cx + 9, 14], [cx, 36, cx + 11, 28], [cx, 40, cx - 9, 33], [cx, 22, cx - 3, 8]]) {
    for (const [x, y] of tl.line(x0, y0, x1 + Math.round(SWAY[f] * 0.5), y1, null)) { tl.set(x, y, BIRCH[3]); tl.set(x, y + 1, BIRCH[2]); }
  }
  outline(tl, BIRCH[0], BIRCH[1]); p.draw(tl);
  // snow resting on the branches
  for (let y = 4; y < 40; y++) for (let x = 2; x < 36; x++) if (opq(tl, x, y) && !opq(tl, x, y - 1) && hash2(x, y, 83) < 0.6 && (x < cx - 2 || x > cx + 2)) p.set(x, y - 1, SN[5]);
  if (v === 0) {
    const puffs = [[11, 17, 5], [24, 14, 5], [17, 10, 5.5], [28, 24, 4], [9, 28, 4], [18, 20, 4.5]].map(([x, y, r]) => ({ x: x + (y < 22 ? SWAY[f] : 0), y, r }));
    const cl = layer(p); paintPuffs(cl, puffs, GOLDLEAF, { top: 4, bottom: 32, seed: 85, flecks: 0.16, gaps: 0.22 });
    for (let y = 0; y < cl.h; y++) for (let x = 0; x < cl.w; x++) if (opq(cl, x, y) && !opq(cl, x, y - 1) && hash2(x, y, 87) < 0.55) cl.set(x, y, SN[5]);   // frost on top
    outline(cl, GOLDLEAF[0], GOLDLEAF[1]); p.draw(cl);
    for (let k = 0; k < 3; k++) { const st = (f + k) % 4, x = 8 + k * 10 + st, y = 36 + st * 4 + k * 2; if (!opq(p, x, y)) p.set(x, y, GOLDLEAF[4]); }   // drifting leaves
  } else {
    for (let k = 0; k < 5; k++) { const x = 6 + k * 6, y = 12 + (k % 2) * 6; p.set(x, y, '#c8f2ff'); p.set(x + 1, y, '#ffffff'); }   // hoarfrost glints
  }
  snowHeap(p, cx, base, 7, 2.2, 89);
}
function frostShrub(p, v) {
  // canvas 24x20, anchor (11, 18): juniper mound dusted with frost; v1 carries red winter berries
  shadowB(p, 13, 17, 10, 2.6);
  const puffs = [[6, 12, 4.4], [12, 9, 5], [17, 12, 4.2], [9, 14, 4], [15, 14, 3.8]].map(([x, y, r]) => ({ x, y, r }));
  const L = layer(p); paintPuffs(L, puffs, JUNIPER, { top: 3, bottom: 18, seed: 91 + v, flecks: 0.12 });
  snowCap(L, 2, 93 + v);
  for (let i = 0; i < 10; i++) { const x = 3 + Math.round(hash2(i, v, 95) * 17), y = 7 + Math.round(hash2(v, i, 96) * 9); if (opq(L, x, y) && L.get(x, y) !== 0) L.set(x, y, i % 3 ? '#a8d0dc' : '#e6f6fc'); }
  if (v) for (const [x, y] of [[6, 11], [10, 13], [14, 10], [17, 13], [12, 15]]) { L.set(x, y, '#d8324a'); L.set(x + 1, y, '#a01e34'); L.set(x, y - 1, '#ff8a9a'); }
  outline(L, JUNIPER[0], JUNIPER[1]); p.draw(L);
  snowHeap(p, 11, 19, 9, 2, 97);
}

// --- ice & rock ----------------------------------------------------------------------------------------
/** One faceted ice prism (hexagonal column with a pointed tip) into layer L. */
function prism(L, x, base, h, w, lean, glow = 0) {
  const top = base - h, hw = w / 2;
  for (let y = Math.floor(top); y <= base; y++) {
    const t = (base - y) / h, sx = lean * t * h * 0.35, tipT = (y - top) / (w * 0.9);
    const half = tipT < 1 ? hw * Math.max(0, tipT) : hw;
    for (let xx = Math.round(x + sx - half); xx < Math.round(x + sx + half); xx++) {
      const u = (xx - (x + sx - half) + 0.5) / (half * 2 || 1);
      let i = u < 0.34 ? 5 : u < 0.6 ? 4 : u < 0.85 ? 3 : 2;
      if (tipT < 1 && u < 0.5) i = 6;
      if (glow && Math.abs(u - 0.5) < 0.16 && t > 0.2 && t < 0.7) i = Math.min(6, i + 1);   // bright core
      L.set(xx, y, ICEP[i]);
    }
  }
}
function iceCrystal(p, v, f) {
  // canvas 24x33, anchor (11, 30): a cluster of glowing prisms with a glint sweeping the facets
  halo(p, 11.5, 20, 9, '#7fd0ff', 0.1);
  shadowB(p, 13, 29.5, 9, 2.2);
  const L = layer(p);
  const set = v ? [[6, 30, 12, 4, -0.5], [16, 30, 13, 4, 0.45], [11, 30, 22, 6, 0], [3, 30, 7, 3, -0.8], [19, 30, 8, 3, 0.8]]
                : [[7, 30, 14, 5, -0.4], [15, 30, 11, 4, 0.5], [11, 30, 24, 7, 0.05]];
  for (const [x, b, h, w, lean] of set) prism(L, x, b, h, w, lean, 1);
  outline(L, ICEP[1], ICEP[2]); p.draw(L);
  // travelling glint on the tallest prism + twinkles
  const gy = 10 + f * 4; p.set(10, gy, '#ffffff'); p.set(10, gy + 1, ICEP[5]); p.set(11, gy - 1, ICEP[5]);
  if (f === 2) { p.set(4, 21, '#ffffff'); p.set(3, 21, '#c8f2ff'); p.set(5, 21, '#c8f2ff'); p.set(4, 20, '#c8f2ff'); }
  if (f === 0) p.set(18, 20, '#e8d8ff');                                             // aurora-tinted spark
  // rock chunks + snow at the root
  for (const [x, y] of [[3, 29], [17, 29]]) { p.set(x, y, SLATE[3]); p.set(x + 1, y, SLATE[2]); p.set(x, y - 1, SLATE[4]); p.set(x + 1, y + 1, SLATE[1]); }
  snowHeap(p, 11, 31, 9, 2, 101 + v);
}
function frozenWaterfall(p, f) {
  // canvas 54x77, anchor (27, 74): a cascade frozen mid-fall out of a notch in a slate cliff;
  // a shimmer runs down the columns and a bead of still-liquid water slides inside the ice.
  shadowB(p, 29, 72, 25, 3);
  // --- columnar slate (same blue slate as the Frostglass cliffs): rounded lip, tapering flanks
  const R = layer(p), SL = ['#141a2e', '#2a3452', '#46526e', '#5e6c8a', '#7c8aa6', '#9aa6c0'];
  for (let y = 2; y < 72; y++) {
    const wl = y < 13 ? 27 : Math.max(3, Math.round(9 - (y - 13) / 10 - hash2(y >> 1, 1, 112) * 2));
    const wr = y < 13 ? 27 : Math.max(3, Math.round(9 - (y - 13) / 10 - hash2(y >> 1, 2, 113) * 2));
    for (let x = 1; x < 53; x++) {
      const ex = Math.min(x - 1, 52 - x);                                             // distance from the outer edge
      if (y < 13 && y < 2 + hash2(x >> 2, 0, 111) * 2 + Math.max(0, 6 - ex) * 0.9) continue;
      if (y >= 13 && x > wl && x < 53 - wr) continue;
      R.set(x, y, SL[3]);
    }
  }
  for (let y = 0; y < R.h; y++) for (let x = 0; x < R.w; x++) {
    if (!opq(R, x, y)) continue;
    const off = y < 13 ? 0 : Math.floor(y / 13) * 2, c = Math.floor((x + off) / 5), cx = (x + off) % 5;
    const n = hash2(c, y >> 2, 114) + jit(x, y, 115, 0.3);
    let i = cx === 0 ? 1 : cx === 1 ? 4 : n > 0.66 ? 3 : n < 0.3 ? 2 : 3;
    if (x > 27) i = Math.max(1, i - 1);                                               // right flank in shade
    if (y > 60) i = Math.max(1, i - 1);
    R.set(x, y, SL[i]);
  }
  for (let y = 14; y < 72; y++) for (let x = 1; x < 53; x++) if (opq(R, x, y) && !opq(R, x, y - 1)) { R.set(x, y, SN[4]); if (opq(R, x, y + 1)) R.set(x, y + 1, SN[2]); }   // snow on ledges
  snowCap(R, 3, 118);
  outline(R, SL[0], SL[1]); p.draw(R);
  // --- ice curtain: rounded columns divided by deep-blue grooves, draping over the lip
  const I = layer(p), rnd = mulberry32(119);
  let x = 12;
  while (x < 43) {
    const w = 3 + Math.floor(rnd() * 3), y0 = 9 + Math.floor(rnd() * 3), y1 = 61 + Math.floor(rnd() * 7);
    const knob = 18 + Math.floor(rnd() * 34), knob2 = 20 + Math.floor(rnd() * 30);
    for (let y = y0; y <= y1; y++) {
      const flare = Math.max(0, (y - 44) / 10);                                     // columns widen toward the foot
      const taper = y > y1 - 3 ? y1 - y : 9;                                         // icicle tip
      const k = (Math.abs(y - knob) < 2 || Math.abs(y - knob2) < 2 ? 1 : 0);
      const xl = x - Math.floor(flare * (x < 27 ? 1 : 0)) - k, xr = x + w - 1 + Math.floor(flare * (x >= 27 ? 1 : 0)) + k;
      const cut = taper < 3 ? 3 - taper : 0;
      for (let xx = xl + cut; xx <= xr - cut; xx++) {
        const u = (xx - xl + 0.5) / (xr - xl + 1);
        let i = u < 0.2 ? 4 : u < 0.42 ? 6 : u < 0.62 ? 5 : u < 0.86 ? 4 : 3;
        if (y < y0 + 2) i = 6;                                                       // rounded drape over the lip
        I.set(xx, y, ICEP[i]);
      }
      if (xr + 1 < 47 && y > y0 + 2) I.set(xr + 1, y, ICEP[hash2(x, y >> 2, 120) < 0.5 ? 1 : 2]);   // groove
    }
    x += w + 1;
  }
  // a thin pane between the columns where moving water still shows through (animated bead)
  for (let y = 16; y < 58; y++) { I.set(26, y, ICEP[2]); I.set(27, y, ICEP[3]); }
  for (let k = 0; k < 2; k++) { const by = 16 + ((f * 7 + k * 21) % 42); I.set(26, by, '#ffffff'); I.set(27, by, ICEP[6]); I.set(27, by - 1, ICEP[5]); }
  // shimmer: a diagonal bright band sweeping down the curtain (lights the lit side of each column)
  const sy = 6 + f * 10;
  for (let y = 0; y < I.h; y++) for (let xx = 0; xx < I.w; xx++) {
    if (!opq(I, xx, y)) continue;
    const d = y - (sy + (xx - 12) * 0.35);
    if (d >= 0 && d < 3 && I.get(xx, y) !== I.get(xx + 1, y)) I.set(xx, y, ICEP[6]);
    else if (d >= 0 && d < 3) I.blend(xx, y, '#ffffff', 0.45);
  }
  outline(I, ICEP[1], ICEP[2]); p.draw(I);
  // icicle fringe hanging from the lip in front of the curtain top
  for (let xx = 10; xx < 45; xx++) { const len = Math.floor(hash2(xx, 3, 121) * 4); for (let k = 0; k < len; k++) p.set(xx, 10 + k, k === len - 1 ? ICEP[6] : ICEP[5]); }
  // --- frozen plunge mound + splash crystals
  const M = layer(p);
  eachEllipse(27, 68, 22, 6.5, (xx, y, dx, dy) => { if (dy < 0.55) M.set(xx, y, dy < -0.55 ? ICEP[6] : dy < -0.1 ? (dx < 0.2 ? ICEP[5] : ICEP[4]) : dx > 0.55 ? ICEP[2] : ICEP[3]); });
  for (let xx = 8; xx < 47; xx++) if (hash2(xx, 9, 122) < 0.3) M.set(xx, 64 + Math.floor(hash2(xx, 10, 123) * 2), ICEP[6]);
  outline(M, ICEP[1], ICEP[2]); p.draw(M);
  const S = layer(p);
  for (const [px, h, w, lean] of [[12, 9, 3, -0.7], [17, 6, 2, -0.4], [37, 7, 3, 0.4], [42, 10, 3, 0.8], [30, 5, 2, 0.1], [23, 4, 2, -0.2]]) prism(S, px, 71, h, w, lean, 0);
  outline(S, ICEP[1], ICEP[2]); p.draw(S);
  if (f % 3 === 0) { p.set(14, 63, '#ffffff'); p.set(13, 63, '#c8f2ff'); p.set(15, 63, '#c8f2ff'); p.set(14, 62, '#c8f2ff'); }
  if (f % 3 === 1) p.set(40, 62, '#e8d8ff');
  snowHeap(p, 5, 73, 6, 2.6, 124); snowHeap(p, 49, 73, 6, 2.6, 125);
}
function snowRock(p, v) {
  // canvas 26x22, anchor (12, 20): slate boulder under a thick snow cap
  shadowB(p, 14, 19.5, 11, 2.6);
  const L = layer(p);
  if (v === 0) { eachEllipse(12, 14, 9, 6.5, (x, y) => L.set(x, y, SLATE[3])); eachEllipse(18, 16, 5, 4, (x, y) => L.set(x, y, SLATE[3])); }
  else { L.poly([[3, 20], [5, 9], [10, 5], [16, 6], [21, 11], [22, 20]], SLATE[3]); }
  for (let y = 0; y < L.h; y++) for (let x = 0; x < L.w; x++) {
    if (!opq(L, x, y)) continue;
    const l = -(x - 12) / 10 * 0.6 - (y - 13) / 7 * 0.6 + (hash2(x, y, 121) - 0.5) * 0.3;
    L.set(x, y, SLATE[l > 0.5 ? 5 : l > 0.15 ? 4 : l > -0.25 ? 3 : l > -0.6 ? 2 : 1]);
  }
  snowCap(L, 3, 123 + v);
  if (v) for (const x of [7, 11, 16]) { const len = 2 + (x % 3); for (let k = 0; k < len; k++) if (!opq(L, x, 11 + k) || k > 0) L.set(x, 10 + k, k === len - 1 ? ICEP[6] : ICEP[4]); }   // icicles
  outline(L, SLATE[0], SLATE[1]); p.draw(L);
  snowHeap(p, 12, 21, 11, 2.4, 125 + v);
}
function icePillar(p) {
  // canvas 24x57, anchor (11, 54): a tall translucent ice column, faceted, cold light in its core
  shadowB(p, 13, 53, 9, 2.4);
  const L = layer(p);
  for (let y = 4; y < 54; y++) {
    const t = (y - 4) / 50, hw = 2 + t * 4 + Math.sin(y * 0.4) * 0.5, sx = Math.sin(y * 0.09) * 1.2;
    for (let x = Math.round(11.5 + sx - hw); x < Math.round(11.5 + sx + hw); x++) L.set(x, y, ICEP[4]);
  }
  for (let x = 9; x < 14; x++) for (let y = 0; y < 6; y++) if (Math.abs(x - 11.5) < (y + 1) * 0.5) L.set(x, y, ICEP[5]);
  rowShade(L, ICEP, (u, x, y) => {
    let i = u < 0.25 ? 6 : u < 0.45 ? 5 : u < 0.62 ? 4 : u < 0.84 ? 3 : 2;
    if ((y * 3 + x) % 13 === 0 && i > 3) i = 3;
    if (u > 0.45 && u < 0.6 && y > 14 && y < 44 && (y >> 2) % 2) i = 2;               // dark inner fracture
    return i;
  });
  outline(L, ICEP[1], ICEP[2]); p.draw(L);
  for (const [x, y] of [[9, 12], [10, 26], [9, 38]]) { p.set(x, y, '#ffffff'); p.set(x, y + 1, ICEP[5]); }
  p.set(14, 20, '#e4d4ff'); p.set(13, 33, '#c8f2ff');                                // aurora glints
  snowHeap(p, 11, 55, 9, 3, 131);
}
function iceShards(p, v) {
  const pieces = v ? [[2, 6, 5, 3], [9, 4, 4, 3], [7, 11, 6, 3]] : [[3, 8, 7, 4], [11, 5, 3, 2], [12, 12, 3, 2]];
  for (const [x, y, w, h] of pieces) {
    for (let yy = 0; yy < h; yy++) for (let xx = 0; xx < w - yy; xx++) p.set(x + xx + yy, y + yy, yy === 0 ? ICEP[6] : xx === 0 ? ICEP[5] : ICEP[4]);
    for (let xx = 0; xx < w; xx++) p.set(x + xx + h, y + h, '#3a4a8a40');
  }
}
function snowDrift(p, v) {
  // wind-shaped drift decals: a rounded windward head and a long feathered lee tail (to the right)
  const drifts = [[[3, 10, 11, 3.2]], [[2, 7, 7, 2.6], [6, 13, 8, 2.2]], [[2, 9, 6, 2.2], [8, 6, 6, 2], [9, 13, 5, 1.8]]][v];
  for (const [x0, cy, len, h] of drifts) {
    for (let x = x0; x < x0 + len; x++) {
      const t = (x - x0) / len, hh = h * (t < 0.3 ? Math.sqrt(t / 0.3) : 1 - (t - 0.3) / 0.75) + 0.4;
      for (let y = Math.round(cy - hh); y <= Math.round(cy + hh * 0.5); y++) {
        const dy = (y - cy) / (hh || 1);
        p.set(x, y, dy < -0.5 ? (t < 0.5 ? SN[5] : SN[4]) : dy > 0.2 ? SN[2] : SN[3]);
      }
      p.blend(x, Math.round(cy + hh * 0.5) + 1, '#3a4a8a', 0.22);
    }
  }
  p.set(drifts[0][0] + 2, drifts[0][1] - 1, '#ffffff');
}

// --- relics & life --------------------------------------------------------------------------------------
function frozenStatue(p) {
  // canvas 28x49, anchor (13, 46): a hooded wayfarer in granite holding a lantern-staff, half
  // swallowed by a crust of blue ice; snow on hood and shoulders, icicles from the sleeve.
  shadowB(p, 15, 45.5, 12, 2.6);
  const B = layer(p);                                                               // two-tier plinth
  for (let y = 41; y < 47; y++) for (let x = 3; x < 25; x++) B.set(x, y, y === 41 ? STONE[5] : x < 5 ? STONE[4] : x > 22 ? STONE[2] : STONE[3]);
  for (let y = 37; y < 41; y++) for (let x = 6; x < 22; x++) B.set(x, y, y === 37 ? STONE[5] : x < 8 ? STONE[4] : x > 19 ? STONE[2] : STONE[3]);
  for (let x = 4; x < 24; x += 5) B.set(x, 44, STONE[1]);
  outline(B, STONE[0], STONE[1]); p.draw(B);
  const F = layer(p);
  F.poly([[7, 37], [9, 23], [11, 18], [17, 18], [19, 23], [21, 37]], GRANITE[3]);   // robe
  eachEllipse(14, 14, 4.2, 4.6, (x, y) => F.set(x, y, GRANITE[3]));               // hood
  F.poly([[12, 8], [14, 5], [16, 8]], GRANITE[3]);                                  // hood peak
  rowShade(F, GRANITE, (u, x, y) => {
    let i = cylIndex(u, 4);
    if (y > 24 && (x === 11 || x === 15 || x === 18) && i > 1) i -= 1;              // robe folds
    if (y === 36) i = 1;
    return i;
  });
  eachEllipse(14, 15, 2.3, 2.6, (x, y) => F.set(x, y, GRANITE[0]));               // face in shadow
  F.set(13, 15, '#7fd8ff'); F.set(15, 15, '#7fd8ff');                               // faint cold eyes
  for (let y = 20; y < 26; y++) { F.set(17 + ((y - 20) >> 1), y, GRANITE[4]); F.set(18 + ((y - 20) >> 1), y, GRANITE[2]); }   // arm
  F.rect(19, 24, 2, 2, GRANITE[4]);                                                 // hand
  for (let y = 6; y < 37; y++) { F.set(21, y, GRANITE[4]); F.set(22, y, GRANITE[2]); }   // staff
  F.rect(20, 3, 4, 4, GRANITE[2]); F.set(21, 4, '#bfe8ff'); F.set(22, 4, '#7fc8f0'); F.set(21, 5, '#7fc8f0'); F.set(22, 5, '#3e80bc');   // lantern, cold
  F.set(21, 2, GRANITE[4]); F.set(22, 2, GRANITE[3]);
  snowCap(F, 2, 141, 9, 20);
  outline(F, GRANITE[0], GRANITE[1]); p.draw(F);
  // ice crust grown over the lower-left of figure and plinth
  const crust = [[2, 47], [2, 31], [5, 26], [8, 28], [10, 33], [13, 35], [17, 38], [22, 40], [25, 43], [25, 47]];
  const C = layer(p); C.poly(crust, ICEP[3]);
  for (let y = 0; y < C.h; y++) for (let x = 0; x < C.w; x++) {
    if (!opq(C, x, y)) continue;
    const facet = ((x * 2 + y) % 9 === 0) || ((x - y * 2 + 60) % 13 === 0);
    if (opq(p, x, y)) p.blend(x, y, facet ? ICEP[6] : ICEP[4], facet ? 0.8 : 0.5);
    else p.set(x, y, facet ? ICEP[6] : x < 8 ? ICEP[4] : ICEP[3]);
  }
  for (let y = 0; y < C.h; y++) for (let x = 0; x < C.w; x++) if (opq(C, x, y) && !opq(C, x, y - 1)) { p.set(x, y, ICEP[6]); p.set(x, y - 1, ICEP[2]); }
  for (let y = 30; y < 47; y++) if (opq(C, 2, y)) p.set(1, y, ICEP[1]);
  // icicles from the sleeve and the hood rim, frost glints
  for (const [x, y, n] of [[17, 26, 3], [19, 26, 2], [11, 19, 2], [16, 19, 2]]) for (let k = 0; k < n; k++) p.set(x, y + k, k === n - 1 ? ICEP[6] : ICEP[4]);
  p.set(6, 30, '#ffffff'); p.set(5, 31, '#c8f2ff'); p.set(10, 12, '#e4d4ff'); p.set(23, 3, '#ffffff');
  snowHeap(p, 13, 47, 12, 2.4, 143);
}
function snowman(p) {
  // canvas 24x32, anchor (11, 29)
  shadowB(p, 13, 28.5, 8, 2.2);
  const L = layer(p);
  for (const [cy, r] of [[23, 6], [14.5, 4.6], [8, 3.6]]) eachEllipse(11, cy, r, r * 0.95, (x, y, dx, dy) => { const l = -dx * 0.6 - dy * 0.6; L.set(x, y, SN[l > 0.5 ? 5 : l > 0 ? 4 : l > -0.5 ? 3 : 2]); });
  outline(L, SN[0], SN[1]); p.draw(L);
  // knit cap, scarf, face, buttons, twig arms
  for (let x = 8; x < 15; x++) { p.set(x, 4, '#2c4c98'); p.set(x, 5, x % 2 ? '#4271c4' : '#2c4c98'); }
  for (let x = 9; x < 14; x++) p.set(x, 3, '#4271c4'); p.set(11, 2, '#f0f0ff'); p.set(10, 2, '#c8d0f0');
  for (let x = 7; x < 16; x++) p.set(x, 11, x < 11 ? '#e8665a' : '#c83a44');
  p.set(13, 12, '#c83a44'); p.set(14, 13, '#962436'); p.set(14, 14, '#c83a44'); p.set(15, 15, '#962436');
  p.set(10, 7, '#1a1420'); p.set(12, 7, '#1a1420'); p.set(12, 8, '#f27d1c'); p.set(13, 8, '#d44a12'); p.set(14, 9, '#d44a12');
  for (const y of [14, 17, 21]) p.set(11, y, '#2a2030');
  for (const [x0, y0, x1, y1] of [[7, 14, 2, 10], [15, 14, 20, 11]]) for (const [x, y] of p.line(x0, y0, x1, y1, null)) p.set(x, y, WD[2]);
  p.set(2, 9, WD[3]); p.set(1, 10, WD[2]); p.set(21, 10, WD[3]);
  snowHeap(p, 11, 30, 8, 2, 151);
}
function snowLog(p) {
  // canvas 32x18, anchor (15, 16)
  shadowB(p, 16, 15.5, 14, 2);
  const L = layer(p);
  for (let y = 7; y < 15; y++) for (let x = 5; x < 29; x++) L.set(x, y, BARK[y < 9 ? 4 : y < 12 ? 3 : 2]);
  for (let x = 6; x < 28; x += 4) for (let y = 9; y < 14; y++) if (hash2(x, y, 161) < 0.5) L.set(x, y, BARK[1]);
  eachEllipse(4.5, 10.5, 2.4, 4, (x, y, dx, dy) => L.set(x, y, dx * dx + dy * dy < 0.25 ? WD[3] : dx * dx + dy * dy < 0.6 ? WD[5] : WD[4]));
  snowCap(L, 3, 163);
  for (const x of [10, 17, 23]) { L.set(x, 15, ICEP[5]); L.set(x, 16, ICEP[6]); }
  outline(L, BARK[0], BARK[1]); p.draw(L);
  p.set(4, 10, WD[2]); p.set(5, 11, WD[2]);
}
function sled(p) {
  // canvas 30x22, anchor (14, 20): a supply sled, tarp-lashed bundle, brass runners
  shadowB(p, 15, 19.5, 13, 2);
  const L = layer(p);
  for (let x = 3; x < 26; x++) { L.set(x, 18, P.metal[3]); L.set(x, 19, P.metal[1]); }
  L.set(26, 17, P.metal[3]); L.set(27, 16, P.metal[3]); L.set(27, 15, P.metal[4]);
  for (const x of [6, 13, 20]) for (let y = 15; y < 18; y++) L.set(x, y, WD[3]);
  for (let x = 4; x < 25; x++) { L.set(x, 14, WD[5]); L.set(x, 15, WD[3]); }
  for (let y = 6; y < 14; y++) for (let x = 6; x < 22; x++) if (Math.abs(x - 14) < 8 - (y < 8 ? 8 - y : 0)) L.set(x, y, y < 8 ? '#6a8a6a' : x < 10 ? '#5a7a5c' : x > 18 ? '#3a5040' : '#4a6650');   // tarp
  for (const x of [9, 15, 19]) for (let y = 6; y < 14; y++) if (opq(L, x, y)) L.set(x, y, '#c4a470');   // lashing
  snowCap(L, 2, 171, 6, 22);
  outline(L, WD[0], WD[1]); p.draw(L);
  p.set(24, 12, WD[4]); p.set(24, 11, '#ffc860'); p.set(25, 11, '#c88a2a');               // little lantern hook
}
function cabin(p, f) {
  // canvas 76x79, anchor (38, 76): snowed-in log cabin of the surveyors
  shadowB(p, 40, 75, 34, 3.4);
  const W = layer(p);
  // front wall of horizontal logs (y 46..75), log-ends stacked at both corners
  for (let y = 46; y < 76; y++) for (let x = 8; x < 68; x++) {
    const r = (y - 46) % 5, g = hash2(x >> 2, y, 181);
    W.set(x, y, r === 0 ? WD[5] : r === 1 ? WD[4] : r === 4 ? WD[1] : g < 0.15 ? WD[2] : WD[3]);
  }
  for (let k = 0; k < 6; k++) for (const cx of [8, 67]) eachEllipse(cx, 48.5 + k * 5, 2.4, 2.4, (x, y, dx, dy) => W.set(x, y, dx * dx + dy * dy < 0.3 ? WD[2] : dx + dy < 0 ? WD[6] : WD[4]));
  // windows: warm glow, cross mullions, shutters, snow on the sills
  for (const wx of [16, 50]) {
    for (let y = 55; y < 65; y++) for (let x = wx; x < wx + 10; x++) {
      const edge = x === wx || x === wx + 9 || y === 55 || y === 64, mull = x === wx + 4 || x === wx + 5 || y === 59;
      W.set(x, y, edge ? WD[1] : mull ? WD[2] : (f === 2 && y < 59) ? FIRE[4] : y < 59 ? FIRE[3] : FIRE[2]);
    }
    for (let y = 55; y < 65; y++) { W.set(wx - 3, y, y % 3 ? '#4a6a9a' : '#2e4670'); W.set(wx - 2, y, '#3a5682'); W.set(wx + 10, y, '#3a5682'); W.set(wx + 11, y, '#2e4670'); }
    for (let x = wx - 1; x < wx + 11; x++) { W.set(x, 65, SN[4]); W.set(x, 66, SN[2]); }
  }
  // door (interaction point) with frame, iron straps, snow at the threshold
  for (let y = 56; y < 76; y++) for (let x = 32; x < 44; x++) {
    const frame = x === 32 || x === 43 || y === 56;
    W.set(x, y, frame ? WD[1] : (x - 32) % 3 === 0 ? WD[2] : y < 58 ? WD[5] : WD[4]);
  }
  for (const y of [60, 70]) for (let x = 34; x < 42; x++) W.set(x, y, P.metal[2]);
  W.set(41, 66, P.metal[4]); W.set(41, 65, P.metal[3]);
  outline(W, WD[0], WD[1]); p.draw(W);
  halo(p, 21, 60, 9, '#ffb860', 0.12); halo(p, 55, 60, 9, '#ffb860', 0.12);
  // door lantern
  p.set(46, 58, P.metal[2]); p.rect(45, 59, 3, 4, f === 1 ? FIRE[4] : FIRE[3]); p.set(45, 59, '#fff4c0'); p.hline(45, 47, 63, P.metal[2]);
  // chimney (behind the roof ridge), smoke puffs rising per frame
  const C = layer(p);
  for (let y = 9; y < 30; y++) for (let x = 54; x < 62; x++) C.set(x, y, (y + (x >> 2)) % 4 === 0 ? STONE[1] : x < 56 ? STONE[4] : x > 59 ? STONE[2] : STONE[3]);
  for (let x = 53; x < 63; x++) { C.set(x, 8, SN[5]); C.set(x, 9, SN[4]); }
  outline(C, STONE[0], STONE[1]); p.draw(C);
  for (let k = 0; k < 3; k++) {
    const t = (f + k * 1.3) % 4, sx = 58 + Math.round(t * 1.5 - k), sy = 6 - Math.round(t * 1.5);
    const r = 1.2 + t * 0.4;
    eachEllipse(sx, sy + 1, r, r * 0.8, (x, y, dx, dy) => { if (y >= 0) p.blend(x, y, dx + dy < 0 ? '#e8eef8' : '#a8b4cc', 0.7 - t * 0.12); });
  }
  // roof: front slope under deep snow — bright ridge, soft drift waves, lumpy eave, icicles
  const R = layer(p);
  for (let y = 19; y < 48; y++) {
    const t = (y - 19) / 29, xl = Math.round(10 - t * 8), xr = Math.round(66 + t * 8);
    for (let x = xl; x <= xr; x++) R.set(x, y, SN[3]);
  }
  for (let x = 10; x < 67; x++) { const d = hash2(x >> 2, 0, 182) < 0.5 ? 1 : 0; for (let k = 1; k <= d; k++) R.set(x, 19 - k, SN[4]); }   // lumpy ridge
  for (let y = 0; y < R.h; y++) {
    let xl = -1, xr = -1; for (let x = 0; x < R.w; x++) if (opq(R, x, y)) { if (xl < 0) xl = x; xr = x; }
    if (xl < 0) continue;
    for (let x = xl; x <= xr; x++) {
      const t = (y - 19) / 29, wave = Math.sin(x * 0.16 + y * 0.05) * 1.2;
      let i = t < 0.12 ? 5 : 4;
      if (Math.abs(((y + wave) % 9) - 8) < 0.6 && hash2(x >> 3, y, 183) < 0.7) i = 3;   // gentle drift ridges
      if (x - xl < 2) i = 5; else if (xr - x < 3) i = xr - x < 1 ? 2 : 3;              // lit left gable edge, shaded right
      if (t > 0.85) i = Math.min(i, 4);
      if (hash2(x, y, 184) < 0.015) i = 5;                                              // sparkle
      R.set(x, y, SN[i]);
    }
  }
  for (let x = 2; x < 75; x++) {                                                     // lumpy eave
    const d = 1 + Math.floor(hash2(x >> 1, 0, 186) * 2.5);
    for (let k = 0; k < d; k++) if (x > 2 && x < 74) R.set(x, 48 + k, SN[k === d - 1 ? 2 : 3]);
  }
  outline(R, SN[0], SN[1]); p.draw(R);
  // cold shadow cast by the eave across the top logs, then icicles
  for (let y = 49; y < 53; y++) for (let x = 8; x < 68; x++) if (opq(p, x, y) && !opq(R, x, y)) p.blend(x, y, '#1a2a5c', y < 51 ? 0.45 : 0.25);
  for (let x = 6; x < 70; x += 2) { const len = Math.floor(hash2(x, 1, 187) * 5); for (let k = 0; k < len; k++) p.set(x, 50 + k, k === len - 1 ? ICEP[6] : k === 0 ? ICEP[3] : ICEP[4]); }
  // snow banked against the wall
  snowHeap(p, 14, 77, 9, 4, 189); snowHeap(p, 62, 77, 10, 4.5, 190); snowHeap(p, 38, 77, 7, 1.6, 191);
}

// --- registry -------------------------------------------------------------------------------------
// [painter(p, v, f), w, h, ox, oy]  (ox, oy = feet anchor inside the sprite)
const ART = {
  pine_snow: [(p, v) => pineSnow(p, v), 36, 71, 17, 68],
  birch_snow: [birchSnow, 38, 63, 18, 60],
  frost_shrub: [(p, v) => frostShrub(p, v), 24, 20, 11, 18],
  ice_crystal: [iceCrystal, 24, 33, 11, 30],
  frozen_waterfall: [(p, v, f) => frozenWaterfall(p, f), 54, 77, 27, 74],
  snow_rock: [(p, v) => snowRock(p, v), 26, 22, 12, 20],
  ice_pillar: [p => icePillar(p), 24, 57, 11, 54],
  ice_shards: [(p, v) => iceShards(p, v), 16, 16, 8, 16],
  snow_drift: [(p, v) => snowDrift(p, v), 16, 16, 8, 16],
  frozen_statue: [p => frozenStatue(p), 28, 49, 13, 46],
  snowman: [p => snowman(p), 24, 32, 11, 29],
  snow_log: [p => snowLog(p), 32, 18, 15, 16],
  sled: [p => sled(p), 30, 22, 14, 20],
  cabin_snow: [(p, v, f) => cabin(p, f), 76, 79, 38, 76],
};
for (const ids of chunks(Object.keys(ART), 3)) registerBaker('zone:frostglass', A => bakeProps(A, ART, DEFS, ids));
