// UI screens A art kit: painted 16×16 icons for tools (per level material), facilities and a few UI
// glyphs the screens need (flame, anvil, sort, trend arrows, keep lock, sell/buy). The atlas sprite
// from ART icons (`t:<key>:<lvl>`, `f:<key>:<lvl>`, `ui:<name>`) always wins when it exists; these
// painters are the polished fallback so the screens never show placeholders. Data URLs are cached.
import { G } from '../../G.js';
import { PixelCanvas, makeCanvas } from '../../art/pixel.js';
import { P } from '../../art/palette.js';
import { icon as shellIcon } from '../shell-icons.js';

const cache = new Map();
function toURL(pc, scale) {
  const src = pc.toCanvas(); const c = makeCanvas(src.width * scale, src.height * scale);
  const x = c.getContext('2d'); x.imageSmoothingEnabled = false; x.drawImage(src, 0, 0, c.width, c.height);
  return c.toDataURL();
}
const C = () => new PixelCanvas(16, 16);
const fin = (p, oc) => p.outline(oc || P.ink);

// material ramps per tool level (dark -> light, 6 tones)
const MAT = {
  wood: P.wood.slice(1), copper: P.copper, iron: P.metal, gold: P.gold,
  mythril: ['#0c2a2a', '#145050', '#1f7a72', '#38b0a0', '#7fe6d0', '#d8fff4'],
  eclipse: ['#120a22', '#2a1448', '#4a2478', '#7a3ab0', '#c060d8', '#ffb0e8'],
  silver: ['#2c3240', '#4c5668', '#7a8698', '#aab6c6', '#d4dde8', '#ffffff'],
  leather: ['#2a1610', '#4a2a1a', '#6e4026', '#94603a', '#b88454', '#dcb07a'],
};
const PICK_MAT = ['wood', 'copper', 'iron', 'gold', 'mythril', 'eclipse'];
const SWORD_MAT = ['iron', 'copper', 'iron', 'mythril', 'eclipse'];
const FARM_MAT = ['iron', 'copper', 'iron'];

function handle(p, x0, y0, x1, y1) {
  const w = P.wood; p.line(x0, y0, x1, y1, w[3]); p.line(x0 + 1, y0, x1 + 1, y1, w[2]);
  p.set(x0, y0, w[1]); p.set(x0 + 1, y0, w[1]);
}
function pickaxe(lv) {
  const p = C(); const r = MAT[PICK_MAT[lv] || 'wood'];
  handle(p, 2, 14, 10, 6);
  // curved head (2px thick) perpendicular to the handle
  const pts = [[4, 3], [5, 2], [6, 2], [7, 2], [8, 2], [9, 3], [10, 3], [11, 4], [12, 5], [12, 6], [13, 7], [13, 8], [13, 9], [14, 10], [14, 11]];
  for (const [x, y] of pts) { p.set(x, y, r[3]); p.set(x, y + 1, r[2]); }
  for (const [x, y] of pts.slice(2, 9)) p.set(x, y, r[4]);
  p.set(6, 2, r[5]); p.set(7, 2, r[5]); p.set(4, 3, r[4]); p.set(14, 11, r[2]); p.set(14, 12, r[1]);
  p.rect(9, 5, 3, 3, r[2]); p.set(10, 5, r[3]); p.set(9, 5, r[4]);
  if (lv >= 4) { p.set(10, 6, lv === 5 ? '#ff6aa8' : '#c2ecff'); }
  return fin(p, r[0]);
}
function sword(lv) {
  const p = C(); const r = MAT[SWORD_MAT[lv] || 'iron'];
  // blade diagonal from bottom-left hilt to top-right tip
  for (let i = 0; i < 9; i++) { const x = 5 + i, y = 10 - i; p.set(x, y, r[3]); p.set(x + 1, y, r[4]); p.set(x, y + 1, r[2]); }
  p.set(14, 1, r[5]); p.set(13, 2, r[5]); p.set(12, 3, r[5]);
  if (lv === 0) { p.set(8, 7, P.copper[2]); p.set(10, 5, P.copper[3]); p.set(7, 9, P.copper[2]); }
  // guard + grip + pommel
  const g = lv >= 3 ? P.gold : P.wood; p.line(2, 8, 6, 12, g[3]); p.line(3, 8, 6, 11, g[4]);
  p.line(2, 13, 4, 11, P.wood[2]); p.set(3, 12, P.wood[3]);
  p.rect(1, 13, 2, 2, g[3]); p.set(1, 13, g[4]);
  if (lv >= 3) p.set(4, 10, lv === 4 ? '#ff6aa8' : '#ea3f4e');
  return fin(p, r[0]);
}
function backpack(lv) {
  const p = C(); const r = lv >= 4 ? MAT.mythril : lv >= 2 ? MAT.leather : P.cloth;
  const acc = lv >= 5 ? P.gold : lv >= 3 ? P.metal : P.wood;
  p.rect(3, 4, 10, 11, r[3]); p.rect(3, 4, 10, 2, r[4]); p.rect(4, 2, 8, 3, r[3]); p.rect(5, 2, 6, 1, r[4]);
  p.rect(3, 13, 10, 2, r[2]); p.rect(12, 5, 1, 9, r[2]);
  p.rect(4, 7, 8, 4, r[2]); p.rect(4, 7, 8, 1, r[4]); p.rect(5, 8, 6, 3, r[3]);
  p.rect(7, 8, 2, 2, acc[4]); p.set(7, 8, acc[5]);
  p.line(6, 1, 9, 1, r[2]); p.set(5, 2, r[2]); p.set(10, 2, r[2]);
  if (lv >= 1) { p.rect(1, 9, 2, 5, r[2]); p.rect(13, 9, 2, 5, r[2]); p.set(1, 9, r[3]); p.set(13, 9, r[3]); }
  return fin(p, r[0]);
}
function lantern(lv) {
  const p = C(); const m = lv >= 3 ? P.gold : lv >= 1 ? P.copper : P.metal;
  const glow = [['#ffd890', '#fff4c0'], ['#ffe8a0', '#fffbe0'], ['#a8f0ff', '#e8ffff'], ['#d8b0ff', '#fff0ff']][lv] || ['#ffd890', '#fff4c0'];
  p.ring(8, 2, 2, m[3]); p.set(8, 0, m[4]);
  p.rect(5, 4, 6, 2, m[3]); p.rect(5, 4, 6, 1, m[4]);
  p.rect(4, 6, 8, 7, m[2]); p.rect(5, 6, 6, 7, glow[0]); p.rect(6, 7, 3, 4, glow[1]);
  p.vline(8, 6, 12, m[2]); p.set(7, 8, '#ffffff');
  p.rect(4, 13, 8, 2, m[3]); p.rect(4, 13, 8, 1, m[4]); p.rect(5, 15, 6, 1, m[1]);
  fin(p, m[0]);
  if (lv >= 1) for (const [x, y] of [[2, 8], [13, 8], [8, 15]]) if (!p.opaque(x, y)) p.blend(x, y, glow[1], 0.55);
  return p;
}
function hoe(lv) {
  const p = C(); const r = MAT[FARM_MAT[lv] || 'iron'];
  handle(p, 3, 14, 11, 6);
  p.rect(9, 2, 6, 3, r[3]); p.rect(9, 2, 6, 1, r[4]); p.rect(13, 5, 2, 3, r[2]); p.set(14, 5, r[3]);
  p.rect(10, 4, 2, 3, r[2]); p.set(10, 2, r[5]);
  return fin(p, r[0]);
}
function can(lv) {
  const p = C(); const r = MAT[FARM_MAT[lv] || 'iron'];
  p.rect(3, 6, 8, 8, r[3]); p.rect(3, 6, 8, 2, r[4]); p.rect(3, 12, 8, 2, r[2]); p.set(4, 7, r[5]);
  p.ring(7, 5, 3, r[2]); p.clear(4, 6, 7, 3); p.rect(3, 6, 8, 2, r[4]);
  p.line(11, 9, 14, 6, r[3]); p.line(11, 10, 14, 7, r[2]); p.rect(13, 4, 2, 2, r[4]);
  p.set(14, 2, P.water[5]); p.set(15, 3, P.water[4]);
  return fin(p, r[0]);
}
function boots(lv) {
  const p = C(); const r = lv === 2 ? MAT.mythril : lv === 1 ? MAT.leather : P.wood;
  p.rect(4, 3, 5, 8, r[3]); p.rect(4, 3, 5, 2, r[4]); p.rect(4, 10, 9, 3, r[3]); p.rect(8, 9, 4, 2, r[3]);
  p.rect(4, 13, 10, 2, r[1]); p.rect(4, 12, 10, 1, r[2]); p.set(5, 4, r[5]);
  if (lv >= 1) { p.hline(5, 7, 6, r[2]); p.hline(5, 7, 8, r[2]); }
  if (lv === 2) { p.line(1, 6, 3, 6, '#d8fff4'); p.line(0, 9, 3, 9, '#7fe6d0'); }
  return fin(p, r[0]);
}
function lift(lv) {
  const p = C(); const m = lv === 0 ? ['#2a1a14', '#4a2e20', '#6a4430', '#7a5a40', '#9a7a58', '#b89a70'] : lv >= 3 ? P.gold : P.metal;
  p.vline(8, 0, 3, P.stone[4]);
  p.rect(3, 3, 10, 12, m[2]); p.rect(4, 4, 8, 10, P.cave[1]); p.rect(3, 3, 10, 1, m[4]);
  for (let x = 5; x <= 11; x += 2) p.vline(x, 4, 13, m[3]);
  p.rect(3, 14, 10, 1, m[1]); p.rect(3, 9, 10, 1, m[3]);
  if (lv === 0) { p.line(4, 5, 11, 12, '#c83a44'); p.line(11, 5, 4, 12, '#c83a44'); }
  else p.rect(7, 11, 2, 2, lv >= 2 ? '#ffd877' : '#e0a43a');
  return fin(p, m[0]);
}
function furnace(lv) {
  const p = C(); const s = lv >= 3 ? P.metal : lv >= 2 ? MAT.iron : lv >= 1 ? P.copper : P.stone;
  p.rect(2, 4, 12, 11, s[3]); p.rect(2, 4, 12, 2, s[4]); p.rect(2, 13, 12, 2, s[2]);
  p.rect(5, 0, 3, 4, s[2]); p.rect(5, 0, 3, 1, s[3]);
  p.rect(4, 7, 8, 6, P.ember[1]); p.rect(5, 9, 6, 4, P.ember[3]); p.rect(6, 10, 4, 3, P.ember[5]); p.rect(7, 11, 2, 2, P.ember[6]);
  p.hline(4, 11, 7, s[1]);
  if (lv === 0) { p.set(3, 8, s[2]); p.set(12, 10, s[2]); p.set(4, 5, s[5] || s[4]); }
  else { p.set(3, 6, s[5] || s[4]); p.set(12, 6, s[5] || s[4]); }
  return fin(p, s[0]);
}
function workshop(lv) {
  const p = C(); const w = P.wood; const m = lv >= 2 ? MAT.mythril : lv >= 1 ? P.metal : P.stone;
  p.rect(1, 9, 14, 2, w[4]); p.rect(1, 9, 14, 1, w[5]); p.rect(2, 11, 2, 4, w[2]); p.rect(12, 11, 2, 4, w[2]); p.rect(2, 13, 12, 1, w[2]);
  // anvil on the bench
  p.rect(4, 6, 8, 3, m[3]); p.rect(4, 6, 8, 1, m[4]); p.rect(2, 6, 2, 1, m[3]); p.rect(6, 8, 4, 1, m[2]);
  // hammer
  p.line(10, 1, 13, 4, w[3]); p.rect(8, 1, 3, 2, P.metal[3]); p.set(8, 1, P.metal[4]);
  if (lv >= 2) p.set(7, 7, '#7fe6d0');
  return fin(p, w[0]);
}
function home(lv) {
  const p = C(); const roof = lv >= 3 ? P.blue : lv >= 1 ? P.red : P.stone; const wall = lv >= 1 ? P.parchment : P.wood;
  p.poly([[0, 8], [8, 1], [15, 8]], roof[3]); p.line(0, 8, 8, 1, roof[4]); p.line(8, 1, 15, 8, roof[2]);
  p.rect(2, 8, 12, 7, wall[3]); p.rect(2, 8, 12, 1, wall[2]); p.rect(2, 14, 12, 1, wall[1]);
  p.rect(7, 10, 3, 5, P.wood[2]); p.set(9, 12, P.gold[4]);
  p.rect(3, 10, 3, 2, lv >= 1 ? '#ffe08a' : P.cave[1]); p.rect(11, 10, 2, 2, lv >= 1 ? '#ffe08a' : P.cave[1]);
  if (lv === 0) { p.set(5, 5, P.cave[2]); p.set(6, 6, P.cave[2]); p.set(11, 4, P.cave[2]); }
  if (lv >= 2) { p.rect(11, 2, 2, 4, P.stone[3]); p.set(11, 2, P.stone[5]); }
  return fin(p, roof[0]);
}
function hammer() {
  const p = C(); const w = P.wood, m = P.metal;
  p.line(3, 14, 10, 7, w[3]); p.line(4, 14, 11, 7, w[2]); p.set(3, 14, w[1]);
  p.poly([[6, 4], [10, 0], [15, 5], [11, 9]], m[3]); p.line(10, 0, 15, 5, m[5]); p.line(6, 4, 10, 0, m[4]); p.line(11, 9, 15, 5, m[2]);
  p.set(12, 3, m[5]);
  return fin(p, m[0]);
}
// --- glyphs ------------------------------------------------------------------------------------
function flame() {
  const p = C(); const e = P.ember;
  p.poly([[8, 1], [12, 6], [13, 10], [11, 14], [5, 14], [3, 10], [4, 6], [6, 7]], e[3]);
  p.poly([[8, 5], [11, 9], [10, 13], [6, 13], [5, 10]], e[5]); p.poly([[8, 9], [9, 11], [8, 13], [7, 11]], e[6]);
  return fin(p, e[0]);
}
function anvil() {
  const p = C(); const m = P.metal;
  p.rect(2, 5, 12, 3, m[3]); p.rect(2, 5, 12, 1, m[5]); p.rect(0, 5, 2, 2, m[3]); p.set(0, 5, m[4]);
  p.rect(5, 8, 6, 3, m[2]); p.rect(3, 11, 10, 3, m[2]); p.rect(3, 11, 10, 1, m[3]);
  return fin(p, m[0]);
}
function arrowV(up, col) {
  const p = C(); const r = col;
  const rows = up ? [[8, 2], [7, 3], [9, 3], [6, 4], [10, 4], [5, 5], [11, 5], [4, 6], [12, 6]] : [[8, 13], [7, 12], [9, 12], [6, 11], [10, 11], [5, 10], [11, 10], [4, 9], [12, 9]];
  p.poly(up ? [[8, 2], [13, 8], [10, 8], [10, 14], [6, 14], [6, 8], [3, 8]] : [[8, 14], [13, 8], [10, 8], [10, 2], [6, 2], [6, 8], [3, 8]], r[3]);
  for (const [x, y] of rows.slice(0, 3)) p.set(x, y, r[5]);
  p.vline(7, up ? 9 : 3, up ? 13 : 7, r[4]);
  return fin(p, r[0]);
}
function sortG() {
  const p = C(); const a = P.parchment;
  p.rect(2, 3, 7, 2, a[4]); p.rect(2, 7, 5, 2, a[4]); p.rect(2, 11, 3, 2, a[4]);
  p.vline(12, 2, 12, a[5]); p.vline(11, 2, 11, a[3]); p.line(9, 10, 11, 13, a[5]); p.line(14, 10, 12, 13, a[5]); p.set(11, 13, a[5]); p.set(12, 13, a[5]);
  return fin(p, a[0]);
}
function keepG() {
  const p = C(); const g = P.gold;
  p.ring(8, 5, 3, g[3]); p.clear(5, 6, 7, 2); p.vline(5, 5, 7, g[3]); p.vline(11, 5, 7, g[3]);
  p.rect(3, 7, 10, 7, g[3]); p.rect(3, 7, 10, 1, g[5]); p.rect(3, 13, 10, 1, g[2]);
  p.rect(7, 9, 2, 3, g[1]); p.set(7, 9, g[0]);
  return fin(p, g[0]);
}
function sellG(buy) {
  const p = C(); const g = P.gold; const a = buy ? P.blue : P.green;
  p.ellipse(7, 9, 5, 5, g[3]); p.ellipse(6, 8, 3, 3, g[4]); p.ring(7, 9, 3, g[2]); p.set(5, 6, g[5]);
  p.rect(6, 8, 2, 3, g[2]);
  if (buy) p.poly([[13, 1], [16, 4], [14, 4], [14, 7], [12, 7], [12, 4], [10, 4]], a[4]);
  else p.poly([[13, 7], [16, 4], [14, 4], [14, 1], [12, 1], [12, 4], [10, 4]], a[4]);
  return fin(p, g[0]);
}
function shapeG(kind, col) {
  const p = new PixelCanvas(9, 9); const c = col;
  if (kind === 'circle') p.ellipse(4, 4, 3, 3, c);
  else if (kind === 'square') p.rect(1, 1, 7, 7, c);
  else if (kind === 'diamond') p.poly([[4, 0], [8, 4], [4, 8], [0, 4]], c);
  else if (kind === 'hex') p.poly([[2, 0], [6, 0], [8, 4], [6, 8], [2, 8], [0, 4]], c);
  else if (kind === 'star') p.poly([[4, 0], [5, 3], [8, 3], [6, 5], [7, 8], [4, 6], [1, 8], [2, 5], [0, 3], [3, 3]], c);
  else p.poly([[0, 2], [2, 4], [4, 0], [6, 4], [8, 2], [7, 8], [1, 8]], c);
  return p.outline(P.ink);
}

const TOOL_PAINT = { pickaxe, sword, backpack, lantern, hoe, can, boots };
const FAC_PAINT = { lift, furnace, workshop, home };
const GLYPHS = {
  flame, anvil, hammer, sort: sortG, keep: keepG, sell: () => sellG(false), buy: () => sellG(true),
  trend_up: () => arrowV(true, P.green), trend_down: () => arrowV(false, P.red), arrow_up: () => arrowV(true, P.parchment), arrow_down: () => arrowV(false, P.parchment),
  upgrade: () => arrowV(true, P.gold), boot: () => boots(1),
};
const SHAPES = { common: 'circle', uncommon: 'square', rare: 'diamond', epic: 'hex', legendary: 'star', mythic: 'crown' };
const SHAPE_COL = { common: '#a7a0a3', uncommon: '#66b84a', rare: '#4f8fe6', epic: '#a65fe0', legendary: '#f2b630', mythic: '#ea3f7e' };

function cached(key, scale, paint) {
  const k = key + '@' + scale; let u = cache.get(k); if (u) return u;
  let pc = null; try { pc = paint(); } catch (_) { pc = null; }
  u = pc ? toURL(pc, scale) : ''; if (u) cache.set(k, u); return u;
}
// Tool (`pickaxe`, lvl) or facility (`furnace`, lvl) icon URL.
export function upgradeIconURL(key, lvl = 0, scale = 3) {
  const isTool = !!TOOL_PAINT[key]; const name = (isTool ? 't:' : 'f:') + key + ':' + lvl;
  if (G.atlas?.has?.(name)) return shellIcon(name, scale);
  const f = TOOL_PAINT[key] || FAC_PAINT[key];
  return f ? cached(name, scale, () => f(lvl)) : shellIcon('gear', scale);
}
// UI glyph URL: atlas `ui:<name>` first, then these painters, then the shell's painted set.
export function glyphURL(name, scale = 2) {
  if (G.atlas?.has?.('ui:' + name)) return shellIcon('ui:' + name, scale);
  if (GLYPHS[name]) return cached('g:' + name, scale, GLYPHS[name]);
  return shellIcon(name, scale);
}
export function rarityShapeURL(r, scale = 2) {
  if (G.atlas?.has?.('ui:rarity_' + r)) return shellIcon('ui:rarity_' + r, scale);
  return cached('rs:' + r, scale, () => shapeG(SHAPES[r] || 'circle', SHAPE_COL[r] || SHAPE_COL.common));
}
export function glyphImg(name, scale = 2, cls = 'ico') {
  const img = document.createElement('img'); img.className = cls; img.alt = ''; img.draggable = false;
  const u = glyphURL(name, scale); if (u) img.src = u; else img.hidden = true; return img;
}
export function upgradeIcon(key, lvl, scale = 3, cls = 'it-ico') {
  const img = document.createElement('img'); img.className = cls; img.alt = ''; img.draggable = false; img.style.setProperty('--k', scale);
  const u = upgradeIconURL(key, lvl, scale); if (u) img.src = u; else img.hidden = true; return img;
}
