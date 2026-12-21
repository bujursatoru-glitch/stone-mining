// Crops (atlas group 'farm', boot):
//   cr:<cropId>:<stage>   stage 0..N where N = CROPS[id].days.length (0 = seeds, 1 = sprout, N = ripe)
//   cr:dead               withered plant (missed season / not watered)
//   cr:wet                watered-soil overlay (16x16)
//   cr:tilled             tilled furrow overlay (16x16) for soil that is not a tillable terrain painter
//   cr:fert               fertiliser granules overlay (16x16)
// Anchor = tile bottom-centre (draw at tx*16+8, ty*16+16): plants are rooted ~4 px above the
// tile bottom, so a full plant sits inside its tile and tall crops (corn, tomato) rise above it.
import { registerBaker } from '../../render/atlas.js';
import { CROPS } from '../../data/crops.js';
import { PixelCanvas, P, hash2, outlineAuto, groundShadow, halo, star, tone } from './kit.js';

const LEAF = ['#123020', '#1d4a2a', '#2e6a34', '#46893c', '#68a848', '#96c860', '#c8e48a'];
const LEAF_B = ['#14302e', '#1e4844', '#2e6660', '#468a80', '#68ac9c', '#9cd0bc', '#d0f0e0'];   // frost / blue-green
const LEAF_Y = ['#3a3014', '#5e4e1e', '#86702a', '#a8923a', '#c8b04c', '#e0cc6c', '#f4e6a0'];   // ripening / dry
const SOIL = ['#2a1810', '#3e2416', '#583420', '#74482c'];

const pc = (w, h) => new PixelCanvas(w, h);
// Leaf blade from (x0,y0) toward angle a (radians, 0 = right, -PI/2 = up), length len, max half-width hw.
function leaf(o, x0, y0, a, len, hw, R, { rib = true, sep = hw >= 1.8 } = {}) {
  if (sep) {   // paint on its own layer and outline it, so overlapping leaves stay separated
    const t = pc(o.w, o.h); leaf(t, x0, y0, a, len, hw, R, { rib, sep: false });
    outlineAuto(t, { color: R[1] }); o.draw(t); return;
  }
  const ca = Math.cos(a), sa = Math.sin(a);
  const r = Math.ceil(len + hw + 1);
  for (let y = Math.floor(y0 - r); y <= y0 + r; y++) for (let x = Math.floor(x0 - r); x <= x0 + r; x++) {
    const dx = x + .5 - (x0 + .5), dy = y + .5 - (y0 + .5);
    const u = dx * ca + dy * sa, v = -dx * sa + dy * ca;
    if (u < 0 || u > len) continue;
    const w = hw * Math.sin(Math.PI * Math.min(1, u / len) * 0.92 + 0.08); if (Math.abs(v) > w + 0.15) continue;
    const upper = (v * (Math.cos(a) >= 0 ? -1 : 1)) > 0 || (Math.abs(Math.cos(a)) < 0.3 && v < 0);
    let c = upper ? R[4] : R[3];
    if (Math.abs(v) > w - 0.6 && !upper) c = R[2];
    if (rib && Math.abs(v) < 0.45 && u < len * 0.75 && u > 0.8) c = R[2];
    if (u > len - 1.2) c = R[5];
    o.set(x, y, c);
  }
}
function ball(o, cx, cy, r, R, { hi = true } = {}) {
  for (let y = Math.floor(cy - r - 1); y <= Math.ceil(cy + r); y++) for (let x = Math.floor(cx - r - 1); x <= Math.ceil(cx + r); x++) {
    const dx = (x + .5 - cx) / r, dy = (y + .5 - cy) / r, d = dx * dx + dy * dy; if (d > 1) continue;
    const l = -dx * 0.6 - dy * 0.8;
    o.set(x, y, l > 0.45 ? R[3] : l > -0.3 ? R[2] : d > 0.6 ? R[0] : R[1]);
  }
  if (hi) o.set(Math.round(cx - r * 0.45 - .5), Math.round(cy - r * 0.5 - .5), R[4]);
}
function stem(o, x, y0, y1, R, lean = 0) { for (let y = y0; y >= y1; y--) { const t = (y0 - y) / Math.max(1, y0 - y1); o.set(x + Math.round(lean * t * t), y, (y & 1) ? R[2] : R[3]); } }
function seeds(o, by, col) {
  for (let y = by - 2; y <= by + 1; y++) for (let x = 4; x <= 11; x++) { const d = ((x + .5 - 8) / 4) ** 2 + ((y + .5 - by) / 1.8) ** 2; if (d <= 1) o.set(x, y, d > 0.6 ? SOIL[1] : y < by ? SOIL[3] : SOIL[2]); }
  o.set(6, by - 1, col); o.set(8, by, col); o.set(10, by - 1, col); o.set(7, by - 1, tone(col, 0.3));
}
function sprout(o, by, R = LEAF, h = 3) {
  stem(o, 8, by, by - h, R);
  leaf(o, 8, by - h, -Math.PI * 0.85, 3, 1.3, R, { rib: false }); leaf(o, 8, by - h, -Math.PI * 0.15, 3, 1.3, R, { rib: false });
}
// Finish: outline (coloured) + small soil contact shadow under the stem.
function finish(o, by, rx = 4) {
  outlineAuto(o);
  const out = pc(o.w, o.h); groundShadow(out, 8, by + 1.2, rx, 1.3, 0.32); out.draw(o); return out;
}

const RED = ['#5a1018', '#a01e28', '#d83a3a', '#f87a6a', '#ffd0c0'];
const ORANGE = ['#5a2408', '#a84a12', '#e07a1c', '#f8aa44', '#ffe0a0'];
const PURPLE = ['#1e0e2e', '#3e1c5a', '#6a2e8a', '#9a56b8', '#d8b0f0'];
const YELLOWC = ['#6a4a08', '#b08a1c', '#e8c43a', '#fae078', '#fff8c8'];
const WHITE = ['#5a5068', '#a8a0b8', '#e0dcea', '#fcfaff', '#ffffff'];

// Each painter: (o, stage, last, by) -> draws the plant. stage 0 / 1 are handled generically.
const CROP_ART = {
  turnip: { seed: '#d8c8a0', paint(o, s, last, by) {
    const ripe = s === last;
    const n = ripe ? 5 : 4, L = ripe ? 7 : 5;
    for (let i = 0; i < n; i++) { const a = -Math.PI / 2 + (i - (n - 1) / 2) * 0.55; leaf(o, 8, by - (ripe ? 3 : 1), a, L, 2, LEAF); }
    if (ripe) {   // plump bulb pushing out of the soil, purple shoulders, white belly
      const t = pc(o.w, o.h);
      for (let y = by - 4; y <= by + 1; y++) for (let x = 4; x <= 12; x++) { const dx = (x + .5 - 8.5) / 3.6, dy = (y + .5 - (by - 1.2)) / 2.9, d = dx * dx + dy * dy; if (d <= 1) t.set(x, y, y < by - 2 ? (dx < -0.2 ? PURPLE[4] : PURPLE[3]) : dx < -0.3 ? WHITE[4] : dx < 0.4 ? WHITE[3] : WHITE[2]); }
      t.set(6, by - 3, '#f0d8ff'); t.set(8, by + 2, WHITE[2]); outlineAuto(t, { color: PURPLE[1] }); o.draw(t);
    }
  } },
  potato: { seed: '#b08858', paint(o, s, last, by) {
    const ripe = s === last, flower = s === last - 1 && last >= 4;
    const R = ripe ? LEAF_Y : LEAF, k = s >= 3 ? 1 : 0.7;
    if (ripe) {   // rounded, half-yellowed bush slumping over its mound
      for (let i = 0; i < 9; i++) { const a = -Math.PI / 2 + (i - 4) * 0.36; leaf(o, 8, by - 2, a, 5.2 - Math.abs(i - 4) * 0.15, 2.4, i % 3 === 1 ? LEAF : R); }
    } else for (let i = 0; i < 7; i++) { const a = -Math.PI / 2 + (i - 3) * 0.42; leaf(o, 8, by - 1, a, (5 + (i % 2) * 2) * k, 2, R); }
    if (flower) for (const [x, y] of [[5, by - 7], [9, by - 9], [12, by - 6]]) { o.set(x, y, WHITE[3]); o.set(x + 1, y, PURPLE[4]); o.set(x, y + 1, PURPLE[3]); o.set(x + 1, y + 1, YELLOWC[3]); }
    if (ripe) for (const [x, y, r] of [[4, by, 2], [12, by + 1, 1.8], [8, by + 1, 2.2]]) {
      const t = pc(o.w, o.h); ball(t, x + .5, y + .5, r, ['#3e2412', '#6a4422', '#9a6a3a', '#c48e58', '#e8b880']); t.set(x, y + 1, '#6a4628');
      outlineAuto(t, { color: '#4a2e18' }); o.draw(t);
    }
  } },
  strawberry: { seed: '#e8c070', paint(o, s, last, by) {
    const ripe = s === last, flower = s === last - 1;
    const tri = (x, y, a, l) => { leaf(o, x, y, a - 0.5, l, 1.6, LEAF); leaf(o, x, y, a, l + 1, 1.8, LEAF); leaf(o, x, y, a + 0.5, l, 1.6, LEAF); };
    tri(7, by - 1, -Math.PI * 0.7, s >= 3 ? 4 : 3); tri(9, by - 1, -Math.PI * 0.3, s >= 3 ? 4 : 3); if (s >= 3) tri(8, by - 2, -Math.PI / 2, 4);
    if (flower) for (const [x, y] of [[4, by - 4], [12, by - 5], [8, by - 8]]) { o.set(x, y, YELLOWC[3]); o.set(x - 1, y, WHITE[3]); o.set(x + 1, y, WHITE[2]); o.set(x, y - 1, WHITE[3]); o.set(x, y + 1, WHITE[2]); }
    if (ripe) for (const [x, y] of [[4, by - 1], [11, by - 2], [7, by + 1], [13, by]]) { for (let j = 0; j < 3; j++) for (let i = 0; i < 3 - (j === 2 ? 1 : 0); i++) o.set(x + i + (j === 2 ? 1 : 0) - 1, y + j, j === 0 && i === 0 ? RED[3] : RED[2]); o.set(x - 1, y, RED[3]); o.set(x, y + 1, RED[4]); o.set(x, y - 1, LEAF[3]); o.set(x + 1, y + 1, YELLOWC[3]); }
  } },
  corn: { seed: '#f0c840', paint(o, s, last, by) {
    const ripe = s === last, h = s === 2 ? 8 : s === 3 ? 17 : 22;
    const R = ripe ? ['#2a3014', '#46521e', '#6a7a2e', '#8ea040', '#b4c05a', '#d8dc84', '#eef0b0'] : LEAF;
    for (const [sx, lean, hh] of [[7, -1, h], [9, 1, h - 2]]) {
      stem(o, sx, by, by - hh, R, lean);
      for (let k = 0; k < Math.floor(hh / 4); k++) { const y = by - 2 - k * 4, left = (k + sx) % 2 === 0; leaf(o, sx, y, left ? -Math.PI * 0.82 : -Math.PI * 0.18, 5 + (k === 0 ? 1 : 0), 1.3, R); }
    }
    if (ripe) {
      for (const [tx, ty] of [[6, by - 23], [10, by - 21]]) { o.set(tx, ty, YELLOWC[3]); o.set(tx - 1, ty - 1, '#d8b06a'); o.set(tx + 1, ty - 1, '#d8b06a'); o.set(tx, ty - 2, '#f0d08a'); o.set(tx - 2, ty - 2, '#c8a058'); o.set(tx + 2, ty - 1, '#c8a058'); }
      for (const [cx, cy, d] of [[10, by - 10, 1], [5, by - 13, -1]]) { for (let j = 0; j < 5; j++) { o.set(cx, cy + j, j % 2 ? YELLOWC[2] : YELLOWC[3]); o.set(cx + d, cy + j, YELLOWC[1]); } o.set(cx, cy - 1, YELLOWC[4]); o.set(cx - d, cy + 1, R[4]); o.set(cx - d, cy + 3, R[3]); o.set(cx + d * 2, cy + 2, R[3]); o.set(cx, cy - 2, '#c89048'); }
    } else if (s === 3) { o.set(10, by - 9, R[5]); o.set(10, by - 8, R[4]); }
  } },
  tomato: { seed: '#e8d8a0', paint(o, s, last, by) {
    const ripe = s === last, green = s === last - 1, h = s === 2 ? 7 : 13;
    // bamboo stake + twine
    const B = ['#5a4a20', '#8a7438', '#b8a050', '#d8c478'];
    if (s >= 2) { for (let y = by + 1; y >= by - h - 4; y--) { o.set(11, y, B[2]); o.set(12, y, B[1]); } o.set(11, by - h - 4, B[3]); for (const y of [by - 4, by - 10]) { o.set(10, y, '#e8dcc0'); o.set(13, y, '#c8bca0'); } }
    stem(o, 8, by, by - h, LEAF, 1);
    for (let k = 0; k < Math.ceil(h / 3); k++) { const y = by - 1 - k * 3, left = k % 2 === 0; leaf(o, 8 + (k > 2 ? 1 : 0), y, left ? -Math.PI * 0.85 : -Math.PI * 0.3, 4, 1.8, LEAF); }
    if (green || ripe) for (const [x, y] of [[6, by - 4], [10, by - 7], [6, by - 10], [9, by - 2]]) { ball(o, x + .5, y + .5, 1.8, ripe ? RED : ['#1e4a1e', '#3a7a2a', '#5aa03a', '#88c85a', '#c8f0a0']); o.set(x, y - 2, LEAF[2]); }
    if (s === last - 1 && !green) {}
  } },
  chili: { seed: '#f0e0b0', paint(o, s, last, by) {
    const ripe = s === last;
    stem(o, 8, by, by - 6, LEAF);
    for (let i = 0; i < 6; i++) { const a = -Math.PI / 2 + (i - 2.5) * 0.5; leaf(o, 8, by - 2 - (i % 3), a, 4 + (i % 2), 1.6, LEAF); }
    if (ripe) for (const [x, y, d] of [[5, by - 4, -1], [11, by - 5, 1], [8, by - 2, 1], [3, by - 1, -1]]) { o.set(x, y, LEAF[2]); for (let j = 1; j <= 4; j++) o.set(x + (j > 2 ? d : 0), y + j, j === 1 ? RED[3] : j === 4 ? RED[1] : RED[2]); o.set(x - d * 0 + (d < 0 ? 1 : -1) * 0, y + 1, RED[3]); }
    else if (s >= 2) for (const [x, y] of [[5, by - 5], [11, by - 6]]) { o.set(x, y, WHITE[3]); }
  } },
  rice: { seed: '#e8dcb0', paint(o, s, last, by) {
    const ripe = s === last, panicle = s >= last - 1, h = s === 2 ? 7 : 11;
    const R = ripe ? LEAF_Y : LEAF;
    const blades = [[5, -0.5], [7, -0.15], [8, 0.1], [10, 0.4], [11, 0.75], [6, -0.9]];
    for (const [x, lean] of blades) { for (let i = 0; i < h - Math.abs(lean) * 3; i++) { const t = i / h; o.set(x + Math.round(lean * t * t * 5), by - i, i < 2 ? R[2] : t > 0.7 ? R[5] : (i & 1) ? R[3] : R[4]); } }
    if (panicle) for (const [x, y, d] of [[6, by - h, -1], [9, by - h - 1, 1], [12, by - h + 2, 1]]) {
      const C = ripe ? ['#8a6a20', '#c8a040', '#f0d070', '#fff0b0'] : ['#3a6a2a', '#5a8a3a', '#8ab45a', '#c0dc8a'];
      for (let j = 0; j < 5; j++) { const px = x + (ripe ? d * Math.floor(j / 2) : 0), py = y + (ripe ? j : -j + 2); o.set(px, py, (j & 1) ? C[1] : C[2]); if (j % 2 === 0) o.set(px + d, py, C[ripe ? 3 : 2]); }
    }
    // paddy water glint at the base
    o.set(4, by + 1, '#7ccbc8'); o.set(12, by + 1, '#7ccbc8'); o.set(5, by + 1, '#c4ece0');
  } },
  pumpkin: { seed: '#f4e8c0', paint(o, s, last, by) {
    const ripe = s === last, small = s === last - 1 && last >= 4;
    // creeping vine + broad leaves
    for (let x = 2; x <= 14; x++) o.set(x, by - Math.round(Math.sin(x * 0.8) * 0.8), LEAF[2]);
    leaf(o, 4, by - 1, -Math.PI * 0.75, s >= 3 ? 5 : 4, 2.6, LEAF); leaf(o, 12, by - 1, -Math.PI * 0.2, s >= 3 ? 5 : 4, 2.6, LEAF);
    if (s >= 3) { leaf(o, 8, by - 2, -Math.PI / 2, 5, 2.6, LEAF); o.set(13, by - 4, YELLOWC[3]); o.set(14, by - 4, YELLOWC[4]); o.set(13, by - 5, YELLOWC[2]); }
    if (small) ball(o, 8.5, by - 1.5, 2.4, ['#1e4a1e', '#3a7a2a', '#5aa03a', '#88c85a', '#c8f0a0']);
    if (ripe) {
      for (let y = by - 7; y <= by + 1; y++) for (let x = 2; x <= 14; x++) {
        const dx = (x + .5 - 8.5) / 6, dy = (y + .5 - (by - 2.6)) / 4.4, d = dx * dx + dy * dy; if (d > 1) continue;
        const rib = Math.abs(((x - 2) % 4) - 1.5) < 0.6; const l = -dx * 0.6 - dy * 0.8;
        o.set(x, y, rib ? ORANGE[1] : l > 0.4 ? ORANGE[3] : l > -0.35 ? ORANGE[2] : ORANGE[1]);
      }
      o.set(5, by - 6, ORANGE[4]); o.set(6, by - 6, ORANGE[3]);
      o.set(8, by - 8, '#5a6a20'); o.set(9, by - 8, '#3a4a14'); o.set(8, by - 9, '#7a8a30'); o.set(9, by - 10, '#5a6a20');
    }
  } },
  eggplant: { seed: '#e0d0a0', paint(o, s, last, by) {
    const ripe = s === last, flower = s === last - 1 && last >= 4;
    const R = ['#1a2620', '#28402e', '#3a5a3a', '#527a4a', '#76985e', '#a0bc80', '#d0e4b0'];
    stem(o, 8, by, by - 8, ['#2a1430', '#3e1c4a', '#5a2a6a', '#7a3a8a']);
    for (let i = 0; i < 6; i++) { const a = -Math.PI / 2 + (i - 2.5) * 0.55; leaf(o, 8, by - 2 - (i % 3) * 2, a, 4 + (i % 2) * 2, 2.2, R); }
    if (flower) for (const [x, y] of [[5, by - 7], [11, by - 9]]) { o.set(x, y, PURPLE[4]); o.set(x + 1, y, PURPLE[3]); o.set(x, y + 1, PURPLE[3]); o.set(x + 1, y + 1, YELLOWC[3]); }
    if (ripe) for (const [x, y] of [[5, by - 5], [11, by - 6]]) { for (let j = 0; j < 6; j++) for (let i = 0; i < (j > 1 && j < 5 ? 3 : 2); i++) o.set(x + i - 1, y + j, i === 0 && j < 4 ? PURPLE[3] : PURPLE[1]); o.set(x - 1, y + 2, PURPLE[4]); o.set(x, y, '#3a6a2a'); o.set(x - 1, y, '#5a8a3a'); o.set(x + 1, y, '#3a6a2a'); o.set(x, y + 4, PURPLE[2]); }
  } },
  sweet_potato: { seed: '#d8a070', paint(o, s, last, by) {
    const ripe = s === last;
    const heart = (x, y, R) => { o.set(x, y, R[4]); o.set(x + 2, y, R[3]); o.set(x, y + 1, R[3]); o.set(x + 1, y + 1, R[4]); o.set(x + 2, y + 1, R[3]); o.set(x + 1, y + 2, R[2]); o.set(x + 1, y, R[3]); };
    for (let x = 2; x <= 14; x++) o.set(x, by - Math.round(Math.cos(x * 0.9) * 0.7), '#5a3a5a');
    const spots = s >= 2 ? [[2, by - 4], [5, by - 6], [9, by - 7], [11, by - 4], [7, by - 3], [13, by - 6]] : [[5, by - 4], [9, by - 5]];
    for (const [x, y] of spots) { o.set(x + 1, y + 3, LEAF[2]); heart(x, y, LEAF); }
    if (ripe) for (const [x, y] of [[4, by], [10, by + 1]]) { for (let i = 0; i < 4; i++) { o.set(x + i, y, i === 0 ? '#e0708a' : '#b04060'); o.set(x + i, y + 1, '#7a2a44'); } o.set(x + 1, y - 1, '#c85070'); }
  } },
  frost_cabbage: { seed: '#c8d8e0', paint(o, s, last, by) {
    const ripe = s === last;
    const n = ripe ? 7 : 5;
    for (let i = 0; i < n; i++) { const a = -Math.PI / 2 + (i - (n - 1) / 2) * 0.62; leaf(o, 8, by - 1, a, ripe ? 6 : 4, ripe ? 2.6 : 2, LEAF_B); }
    if (ripe) {
      for (let y = by - 7; y <= by; y++) for (let x = 4; x <= 12; x++) { const dx = (x + .5 - 8.5) / 4.2, dy = (y + .5 - (by - 3.2)) / 3.6, d = dx * dx + dy * dy; if (d > 1) continue; const l = -dx * 0.6 - dy * 0.8; o.set(x, y, l > 0.45 ? LEAF_B[5] : l > -0.2 ? LEAF_B[4] : LEAF_B[3]); }
      o.line(6, by - 6, 9, by - 1, LEAF_B[3]); o.line(10, by - 6, 9, by - 2, LEAF_B[3]);
      for (const [x, y] of [[6, by - 5], [10, by - 6], [3, by - 3], [12, by - 2], [8, by - 7]]) o.set(x, y, '#ffffff');
    }
  } },
  moonbloom: { seed: '#c8e0ff', paint(o, s, last, by) {
    const SV = ['#1a2440', '#2a3a5e', '#405a80', '#5e7ea0', '#88a8c8', '#b8d0e8', '#e8f4ff'];
    const h = s === 2 ? 6 : 11;
    stem(o, 8, by, by - h, SV, s >= 3 ? 0 : 1);
    for (let k = 0; k < (s >= 3 ? 3 : 2); k++) leaf(o, 8, by - 1 - k * 3, k % 2 ? -Math.PI * 0.2 : -Math.PI * 0.8, 4, 1.6, SV);
    const G2 = ['#1e1840', '#4a4aa0', '#8aa8f0', '#d8e8ff', '#ffffff'];
    if (s === last - 1 && last >= 4) { ball(o, 8.5, by - h - 1.5, 2, G2); o.set(8, by - h - 4, G2[4]); }
    if (s === last) {
      const cy = by - h - 2;
      for (let i = 0; i < 6; i++) { const a = i * Math.PI / 3 - Math.PI / 2; leaf(o, 8, cy, a, 4, 1.6, ['#1e1840', '#5a6ac0', '#a8c0f8', '#d8e8ff', '#f4f8ff', '#ffffff', '#ffffff'], { rib: false }); }
      o.set(8, cy, '#fff8c0'); o.set(9, cy, '#ffe890'); o.set(8, cy + 1, '#ffe890');
    }
  } },
};
// Cooler/greener sprout palettes for a few crops so even stage 1 reads differently.
const SPROUT = { frost_cabbage: LEAF_B, moonbloom: ['#1a2440', '#2a3a5e', '#405a80', '#5e7ea0', '#88a8c8', '#b8d0e8', '#e8f4ff'] };
const TALL = { corn: 32, tomato: 28, moonbloom: 26, rice: 24 };

function cropSprite(id, stage, last) {
  const H = TALL[id] || 24, by = H - 4, o = pc(16, H), art = CROP_ART[id];
  if (stage === 0) { seeds(o, by, art.seed); return { c: finish(o, by, 4.5), H }; }
  if (stage === 1) { sprout(o, by, SPROUT[id] || LEAF, id === 'corn' || id === 'rice' ? 4 : 3); return { c: finish(o, by, 3), H }; }
  art.paint(o, stage, last, by);
  let c = finish(o, by, stage === last ? 6 : 5);
  if (id === 'moonbloom' && stage >= last - 1) {   // the moon flower glows softly
    const src = c.clone(); src.clear(0, by - 10, 16, H);          // glow only around the bloom
    const g = pc(16, H); g.draw(halo(src, '#b8d4ff', { r: 2, a: stage === last ? 0.26 : 0.16 })); g.draw(c); c = g;
  }
  return { c, H };
}
function dead() {
  const H = 24, by = H - 4, o = pc(16, H), D = ['#2a1e14', '#4a3420', '#6e5030', '#8e6c44', '#a88858', '#c4a674'];
  stem(o, 8, by, by - 6, D, -2);
  leaf(o, 7, by - 5, Math.PI * 0.85, 4, 1.4, D, { rib: false }); leaf(o, 8, by - 3, Math.PI * 0.2, 4, 1.4, D, { rib: false }); leaf(o, 6, by - 7, Math.PI * 0.95, 3, 1.2, D, { rib: false });
  o.set(10, by, D[2]); o.set(4, by, D[3]);
  return finish(o, by, 4);
}
function wet() {
  const o = pc(16, 16);
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) {
    const e = Math.min(x, y, 15 - x, 15 - y); const a = e === 0 ? 0.16 : 0.3;
    o.blend(x, y, '#1a0e18', a);
    if (y % 4 === 3 && hash2(x, y, 3) < 0.5) o.blend(x, y, '#0e0812', 0.25);
  }
  for (const [x, y] of [[3, 2], [11, 5], [6, 10], [13, 13], [2, 13], [9, 1]]) { o.blend(x, y, '#9cd0e0', 0.6); o.blend(x + 1, y, '#9cd0e0', 0.3); }
  return o;
}
function tilled() {
  // hoed furrows that wobble a little so they read as soil, not planks; ragged edges; a few clods
  const o = pc(16, 16), E = P.earth;
  const wob = (x, y) => Math.round(Math.sin(x * 0.5 + (y >> 2) * 1.7) * 0.75);
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) {
    const e = Math.min(x, y, 15 - x, 15 - y); if (e === 0 && hash2(x, y, 7) < 0.55) continue; if (e === 1 && hash2(x, y, 8) < 0.12) continue;
    const r = ((y + wob(x, y)) % 4 + 4) % 4, n = hash2(x, y, 9);
    const c = r === 0 ? (n < 0.2 ? E[5] : n < 0.85 ? E[4] : E[3]) : r === 1 ? (n < 0.15 ? E[4] : E[3]) : r === 2 ? (n < 0.3 ? E[3] : E[2]) : (n < 0.12 ? E[2] : E[1]);
    o.set(x, y, c);
  }
  for (const [x, y] of [[3, 2], [11, 6], [6, 10], [12, 13]]) { o.set(x, y, E[5]); o.set(x + 1, y, E[4]); o.set(x, y + 1, E[2]); o.set(x + 1, y + 1, E[1]); }
  return o;
}
function fert() {
  const o = pc(16, 16);
  for (let k = 0; k < 16; k++) { const x = 1 + Math.floor(hash2(k, 1, 1) * 14), y = 1 + Math.floor(hash2(1, k, 2) * 14); o.set(x, y, k % 3 ? '#c8d8a0' : '#f0f4d8'); if (k % 4 === 0) o.set(x + 1, y, '#8aa070'); }
  return o;
}

registerBaker('farm', A => {
  for (const id in CROPS) {
    const last = CROPS[id].days.length;
    for (let s = 0; s <= last; s++) { const { c, H } = cropSprite(CROP_ART[id] ? id : 'turnip', s, last); A.add(`cr:${id}:${s}`, c, { ox: 8, oy: H }); }
  }
  A.add('cr:dead', dead(), { ox: 8, oy: 24 });
  A.add('cr:wet', wet(), { ox: 8, oy: 16 });
  A.add('cr:tilled', tilled(), { ox: 8, oy: 16 });
  A.add('cr:fert', fert(), { ox: 8, oy: 16 });
});
