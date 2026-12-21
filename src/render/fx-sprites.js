// Baked FX sprites (all lazily created once and cached):
//  - light/glow radial gradients tinted per colour (lighting mask, additive glow, particle halos)
//  - soft "puff" strips (dust, smoke, steam) tinted per colour
//  - a small fixed-palette sheet: leaves, petals, coins, hearts, ash flakes
import { canvas, rgb, hasCanvas } from './fx-common.js';

const GRAD = 128;              // gradient sprite size (scaled when drawn)
// per-shape caches keyed by colour (no string building in the per-frame lookup)
const caches = { light: new Map(), glow: new Map(), soft: new Map() };
let cached = 0;
const MAX_CACHED = 96;         // ~64 KB each

// shape: 'light' (broad lantern falloff with soft banding) | 'glow' (tight hot core) | 'soft' (gaussian-ish)
export function gradSprite(color, shape = 'light') {
  const cache = caches[shape] || caches.light;
  let c = cache.get(color); if (c) return c;
  if (!hasCanvas()) return null;
  if (cached >= MAX_CACHED) { for (const k in caches) { for (const v of caches[k].values()) { v.width = v.height = 1; } caches[k].clear(); } cached = 0; }
  c = canvas(GRAD, GRAD); const x = c.getContext('2d');
  const img = x.createImageData(GRAD, GRAD), d = img.data;
  const [r, g, b] = rgb(color); const h = GRAD / 2;
  for (let j = 0; j < GRAD; j++) for (let i = 0; i < GRAD; i++) {
    const dx = (i + 0.5 - h) / h, dy = (j + 0.5 - h) / h; const dist = Math.sqrt(dx * dx + dy * dy);
    let f = 0;
    if (dist < 1) {
      if (shape === 'glow') { f = Math.pow(1 - dist, 2.4); }
      else if (shape === 'soft') { f = Math.exp(-dist * dist * 4.2) * (1 - dist * dist); }
      else {
        const s = 1 - dist; f = s * s * (3 - 2 * s); f = Math.pow(f, 1.15);
        const band = Math.round(f * 7) / 7; f = f * 0.72 + band * 0.28;   // gentle pixel-art plateaus
      }
    }
    const o = (j * GRAD + i) * 4; d[o] = r; d[o + 1] = g; d[o + 2] = b; d[o + 3] = Math.round(Math.max(0, Math.min(1, f)) * 255);
  }
  x.putImageData(img, 0, 0); cache.set(color, c); cached++;
  return c;
}
export const GRAD_SIZE = GRAD;

// --- soft puffs: 7 frames, radius 1..7 in 15x15 cells, dithered rims ---
export const PUFF_CELL = 15, PUFF_FRAMES = 7;
const puffCache = new Map();
const BAYER = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
export function puffStrip(color) {
  let c = puffCache.get(color); if (c) return c;
  if (!hasCanvas()) return null;
  c = canvas(PUFF_CELL * PUFF_FRAMES, PUFF_CELL); const x = c.getContext('2d');
  const [r, g, b] = rgb(color);
  const lr = Math.min(255, r + 40), lg = Math.min(255, g + 36), lb = Math.min(255, b + 26);
  for (let f = 0; f < PUFF_FRAMES; f++) {
    const rad = 1 + f, cx = f * PUFF_CELL + 7.5, cy = 7.5;
    for (let j = 0; j < PUFF_CELL; j++) for (let i = 0; i < PUFF_CELL; i++) {
      const px = f * PUFF_CELL + i, dx = px + 0.5 - cx, dy = j + 0.5 - cy; const dd = Math.sqrt(dx * dx + dy * dy) / (rad + 0.5);
      if (dd > 1) continue;
      const th = (BAYER[(j & 3) * 4 + (i & 3)] + 0.5) / 16;
      if (dd > 0.72 && th < (dd - 0.72) / 0.28) continue;                 // dithered soft rim
      const hi = dx < -rad * 0.2 && dy < -rad * 0.2 && rad > 2;             // top-left highlight
      x.fillStyle = hi ? `rgb(${lr},${lg},${lb})` : `rgb(${r},${g},${b})`;
      x.fillRect(px, j, 1, 1);
    }
  }
  puffCache.set(color, c);
  return c;
}

// --- fixed palette sheet: each sprite is a cell in one canvas ---
const PAL = {
  leaf: { d: '#2a5638', b: '#5c9447', l: '#b8d873' },
  leaf_autumn: { d: '#a04a22', b: '#e89a3c', l: '#f4c25e' },
  leaf_red: { d: '#6a2c1a', b: '#cc6e2c', l: '#f0a050' },
  petal: { d: '#b05475', b: '#f0aebe', l: '#fbd7dd' },
  petal_white: { d: '#c890a8', b: '#fbe8ec', l: '#ffffff' },
  coin: { o: '#6b4510', d: '#a8701a', b: '#f2cd4c', l: '#fff09a' },
  heart: { d: '#962436', b: '#e8665a', l: '#fbd7dd' },
  ash: { d: '#2f2d36', b: '#635f69', l: '#a7a0a3' },
};
const LEAF = [
  ['...lb', '..bbd', '.bbd.', '.dd..', 'd....'],
  ['.....', '.....', 'dbbbl', '.....', '.....'],
  ['bl...', 'dbb..', '.dbb.', '..dd.', '....d'],
  ['..l..', '..b..', '..b..', '..d..', '..d..'],
];
const PETAL = [
  ['.lb..', 'lbbd.', '.bd..', '.....', '.....'],
  ['.....', 'lbbd.', '.....', '.....', '.....'],
  ['.bl..', 'dbbl.', '.db..', '.....', '.....'],
  ['.l...', '.b...', '.d...', '.....', '.....'],
];
const COIN = [
  ['.ooo.', 'oblbo', 'olbdo', 'obddo', '.ooo.'],
  ['.oo..', 'olbo.', 'olbo.', 'obdo.', '.oo..'],
  ['..o..', '..l..', '..b..', '..d..', '..o..'],
  ['..oo.', '.obdo', '.obdo', '.oldo', '..oo.'],
];
const HEART = [['.d.d.', 'dlbbd', 'dbbbd', '.dbd.', '..d..']];
const ASH = [['l.', '.d'], ['bd', '..'], ['.b', 'd.'], ['d.', '.b']];
const SHEET_DEF = [
  ['leaf', LEAF, 'leaf'], ['leaf_autumn', LEAF, 'leaf_autumn'], ['leaf_red', LEAF, 'leaf_red'],
  ['petal', PETAL, 'petal'], ['petal_white', PETAL, 'petal_white'],
  ['coin', COIN, 'coin'], ['heart', HEART, 'heart'], ['ash', ASH, 'ash'],
];
export const CELL = 5;
let sheet = null; const sheetIndex = {};   // name -> { y, frames }
export function fxSheet() {
  if (sheet) return sheet;
  if (!hasCanvas()) return null;
  sheet = canvas(CELL * 4, CELL * SHEET_DEF.length); const x = sheet.getContext('2d');
  SHEET_DEF.forEach(([name, frames, pal], row) => {
    sheetIndex[name] = { y: row * CELL, frames: frames.length };
    const P = PAL[pal];
    frames.forEach((rows, f) => rows.forEach((line, j) => { for (let i = 0; i < line.length; i++) { const k = line[i]; if (k === '.' || !P[k]) continue; x.fillStyle = P[k]; x.fillRect(f * CELL + i, row * CELL + j, 1, 1); } }));
  });
  return sheet;
}
export function sheetRow(name) { fxSheet(); return sheetIndex[name] || null; }
// Rows are fixed at build time; expose the y offsets for hot loops without lookups.
export const SHEET_ROWS = Object.fromEntries(SHEET_DEF.map(([n], i) => [n, i * CELL]));
export const SHEET_FRAMES = Object.fromEntries(SHEET_DEF.map(([n, f]) => [n, f.length]));
