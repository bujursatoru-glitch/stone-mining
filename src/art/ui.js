// UI art (atlas group 'ui', boot): glyphs `ui:<name>` (16x16), rarity badges (12x12, one shape per
// rarity), 9-slice frames (12x12, 3px corners), slots, buttons, bars and the title logo `ui:logo`.
// Anchor: top-left. Same painting kit and light direction as the item icons (src/art/icons.js).
// installUiCss(atlas) publishes frames/slots/buttons/bars as CSS custom properties (data URLs).
import { registerBaker } from '../render/atlas.js';
import { PixelCanvas } from './pixel.js';
import { P, RARITY, RARITIES } from './palette.js';
import { hash2 } from '../core/rng.js';
import { paintMap, outlineAuto, sparkle, halo, inPoly, rowsOf, lay, mask, ell, dseg, gearIcon, ICON_PAINTERS } from './icons.js';

const clamp = (v, a, b) => v < a ? a : v > b ? b : v;
const PC = (w = 16, h = 16) => new PixelCanvas(w, h);
const S = (r, o = {}) => ({ r, lo: 1, hi: r.length - 1, ...o });
const fin = (p, o) => outlineAuto(p, o);
const polyL = (p, pts, L) => mask(p, (x, y) => inPoly(x, y, pts), L);

// ---- ramps (dark -> light, hue shifted) -------------------------------------------------------
const U = {
  red: ['#2c0e16', '#5a1626', '#962436', '#d63a44', '#f2685a', '#ffb0a0'],
  socket: ['#120e18', '#1e1828', '#2c2438', '#3c3248', '#4e4460', '#625878'],
  lime: ['#1e2a08', '#3a5410', '#6a9018', '#9cc82a', '#cceb54', '#f4ffa8'],
  gold: P.gold, brass: ['#2e1c08', '#5a3c10', '#8a6420', '#b88c34', '#dcb454', '#f6dc8a'],
  cream: ['#4a3a30', '#8a7460', '#c4ae94', '#e4d4bc', '#f6ecdc', '#fffaf0'],
  sun: ['#6a2a08', '#b8501a', '#f08a1c', '#ffc23a', '#ffe680', '#fffbd0'],
  moon: ['#3a3250', '#6a6488', '#a8a8c0', '#dcdce4', '#f4f2e8', '#ffffff'],
  cloud: ['#2e3a5a', '#4a5a80', '#7a8ab0', '#aebcd6', '#dce6f2', '#ffffff'],
  storm: ['#14141e', '#22222e', '#363848', '#4e5266', '#6a7088', '#8e94aa'],
  rain: ['#123048', '#1c4a7a', '#2c74b0', '#4aa0dc', '#8ad0f4', '#d0f0ff'],
  ice: P.ice, leaf: P.leaf, grass: P.grass,
  blossom: ['#4a1f33', '#7a3350', '#b05475', '#d9809a', '#f0aebe', '#fbd7dd'],
  maple: ['#3a1008', '#6e1e10', '#a8361a', '#d85a24', '#f2903a', '#ffc870'],
  parch: P.parchment, wood: P.wood, iron: ['#1a1c24', '#2e323c', '#474c58', '#666c78', '#8a909c', '#b4bac2'],
  green: ['#0e2618', '#174226', '#246436', '#3a9048', '#62c060', '#a8e890'],
  teal: ['#0c2a2a', '#124444', '#1a6a64', '#2a9a88', '#5fe0c8', '#c8fff0'],
  blue: ['#101a38', '#1c2f66', '#2c4c98', '#4271c4', '#6c9ce0', '#a8ccf4'],
  book: ['#0e1a24', '#162c3c', '#20445a', '#2e5e78', '#447e98', '#68a4b8'],
  gift: ['#2c0e1e', '#5a1634', '#8e2448', '#c43a5c', '#e8667a', '#ffa0a8'],
  paw: ['#2a1810', '#4a2c1c', '#6e442a', '#94603c', '#b88050', '#d8a874'],
  shield: ['#0e1430', '#18265a', '#26408a', '#3a5cb4', '#5a84d8', '#8ab0f0'],
  grey: ['#1e1c26', '#34323e', '#4e4b58', '#6c6876', '#8e8a96', '#b6b2bc'],
  ember: P.ember, slate: ['#120e18', '#1e1828', '#2d2540', '#3a3150', '#4b4064', '#62567e'],
};

// ============================================================================================
// Glyphs (16x16)
// ============================================================================================
const HEART = ['..hhh...hhh..', '.hhhhh.hhhhh.', 'hhhhhhhhhhhhh', 'hhhhhhhhhhhhh', 'hhhhhhhhhhhhh', '.hhhhhhhhhhh.', '..hhhhhhhhh..', '...hhhhhhh...', '....hhhhh....', '.....hhh.....', '......h......'];
function heart(kind) {
  const p = PC();
  lay(p, HEART, { h: S(kind === 'empty' ? U.socket : U.red, { b: 3, k: 3 }) }, 2, 3);
  if (kind === 'half') { const q = PC(); lay(q, HEART, { h: S(U.socket, { b: 3, k: 3 }) }, 2, 3); for (let y = 0; y < 16; y++) for (let x = 8; x < 16; x++) { const v = q.get(x, y); if (v >>> 24) p.data[y * 16 + x] = v; } p.vline(8, 4, 13, U.red[1]); }
  if (kind !== 'empty') { p.set(4, 5, '#ffffff'); p.set(5, 4, '#ffe8e0'); p.set(4, 6, U.red[5]); }
  else { p.set(4, 5, U.socket[5]); return fin(p, { color: '#7a6e90' }); }
  return fin(p);
}
function stamina() {
  const p = PC();
  lay(p, ['......bbbb', '.....bbbb.', '....bbbb..', '...bbbb...', '..bbbbbbbb', '.bbbbbbbb.', '.....bbb..', '....bbb...', '...bbb....', '..bbb.....', '.bbb......', '.bb.......', 'b.........'], { b: S(U.lime, { b: 1.6, k: 3 }) }, 3, 1);
  p.set(9, 2, '#ffffff'); p.set(5, 6, U.lime[5]);
  return fin(p);
}
function coin() {
  const p = PC(), g = U.gold;
  ell(p, 8, 9, 6, 6, S(g.slice(0, 4), { lo: 0, hi: 3, b: 1, k: 1.6 }));
  ell(p, 8, 8, 6, 6, S(g, { b: 2, k: 3 }));
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) { const d = Math.hypot(x + .5 - 8, y + .5 - 8); if (d > 3.9 && d < 4.7) p.set(x, y, x + y < 15 ? g[2] : g[5]); }
  // stamped vein crystal
  for (const [x, y, i] of [[7, 5, 5], [8, 5, 4], [6, 6, 5], [7, 6, 4], [8, 6, 3], [9, 6, 3], [6, 7, 4], [7, 7, 3], [8, 7, 3], [9, 7, 2], [7, 8, 3], [8, 8, 2], [7, 9, 2], [8, 9, 2], [7, 10, 2]]) p.set(x, y, g[i]);
  p.set(4, 4, '#fffbe0');
  return fin(p);
}
function clock() {
  const p = PC();
  ell(p, 8, 8, 6.4, 6.4, S(U.brass, { b: 1.6, k: 3 }));
  ell(p, 8, 8, 4.6, 4.6, S(U.cream, { b: 3, k: 1.6, lo: 3, hi: 5 }));
  for (const [x, y] of [[7, 4], [11, 7], [7, 11], [4, 7]]) p.set(x, y, U.cream[1]);
  p.line(7, 8, 7, 5, '#2a2030'); p.line(7, 8, 10, 8, '#2a2030'); p.set(7, 8, U.red[3]);
  p.set(4, 3, '#fff4c0');
  return fin(p);
}
function sunDisc(p, cx, cy, r, rays = true) {
  if (rays) for (let k = 0; k < 8; k++) { const a = k * Math.PI / 4; for (let d = r + 1.4; d < r + 3.4; d += 0.5) p.set(Math.floor(cx + Math.cos(a) * d), Math.floor(cy + Math.sin(a) * d), k % 2 ? U.sun[3] : U.sun[4]); }
  ell(p, cx, cy, r, r, S(U.sun, { b: 2, k: 2.6, lo: 2 }));
}
function sun() { const p = PC(); sunDisc(p, 8, 8, 3.8); p.set(6, 6, '#ffffff'); return fin(p); }
function day() {
  const p = PC();
  sunDisc(p, 8, 10, 4.2);
  for (let y = 10; y < 16; y++) for (let x = 0; x < 16; x++) p.data[y * 16 + x] = 0;
  lay(p, ['....gggg..........', '.gggggggggg...ggg', 'gggggggggggggggggg', 'gggggggggggggggggg'], { g: S(U.grass, { b: 1.4, k: 2.4, lo: 2 }) }, -1, 10);
  p.set(6, 8, '#ffffff');
  return fin(p);
}
function night() {
  const p = PC();
  mask(p, (x, y) => Math.hypot(x - 8, y - 8.4) < 6 && Math.hypot(x - 11, y - 6.4) > 4.8, S(U.moon, { b: 2.4, k: 2.6 }));
  p.set(5, 6, U.moon[2]); p.set(6, 10, U.moon[2]);
  const q = fin(p);
  sparkle(q, 13, 3, '#fff4c0', 1, '#ffffff'); q.set(12, 11, '#fff4c0');
  return q;
}
function cloudShape(p, ramp, dy = 0, o = {}) {
  mask(p, (x, y) => ((x - 5.4) / 3.6) ** 2 + ((y - 8.6 - dy) / 3) ** 2 <= 1 || ((x - 9) / 4.4) ** 2 + ((y - 6.6 - dy) / 4) ** 2 <= 1 || ((x - 12) / 3) ** 2 + ((y - 9 - dy) / 2.6) ** 2 <= 1 || (y >= 8.6 + dy && y <= 11.6 + dy && x > 2.4 && x < 14.4), S(ramp, { b: 3, k: 2.6, g: 0.6, ...o }));
  return p;
}
function cloud() { const p = cloudShape(PC(), U.cloud, 0); p.set(7, 4, '#ffffff'); p.set(6, 5, U.cloud[5]); return fin(p); }
function rain() {
  const p = cloudShape(PC(), U.cloud.map((c, i) => U.storm[Math.min(5, i + 1)]), -2);
  for (const [x, y] of [[4, 12], [8, 12], [12, 12], [6, 14], [10, 14]]) { p.set(x, y, U.rain[4]); p.set(x - 1, y + 1, U.rain[3]); }
  return fin(p);
}
function storm() {
  const p = cloudShape(PC(), U.storm, -2);
  lay(p, ['..yy', '.yy.', 'yyyy', '..y.', '.y..'], { y: S(U.sun, { b: 1, k: 2, lo: 3 }) }, 7, 10);
  p.set(5, 11, U.rain[3]); p.set(12, 12, U.rain[3]); p.set(4, 12, U.rain[2]); p.set(13, 13, U.rain[2]);
  return fin(p);
}
function flake(p, cx, cy, c, c2) { p.set(cx, cy, c); for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) p.set(cx + dx, cy + dy, c2); }
function snow() {
  const p = cloudShape(PC(), U.cloud, -2);
  const q = fin(p);
  for (const [x, y] of [[4, 12], [9, 13], [13, 11], [6, 15]]) flake(q, x, y, '#ffffff', '#b4d0e4');
  return q;
}
function fog() {
  const p = PC();
  const rows = [[3, 1, 11], [6, 3, 14], [9, 0, 10], [12, 4, 13]];
  for (const [y, x0, x1] of rows) mask(p, (x, yy) => Math.abs(yy - y - Math.sin(x * 0.7) * 0.6) < 0.9 && x > x0 && x < x1, S(U.cloud, { b: 1, k: 2, lo: 2 }));
  return fin(p);
}
function wind() {
  const p = PC(), c = ['#6a9ab0', '#a8d4e0', '#e0f6fa'];
  const stroke = (y, x0, x1, curl) => { p.hline(x0, x1, y, c[1]); p.hline(x0, x1 - 2, y + 0, c[1]); p.set(x1 + 1, y - 1, c[1]); p.set(x1 + 2, y - 2, c[1]); p.set(x1 + 1, y - 3, c[1]); p.set(x1, y - 3, c[0]); if (curl) p.set(x1 - 1, y - 2, c[0]); p.set(x0, y, c[2]); };
  stroke(6, 1, 10, true); stroke(10, 3, 12, true); p.hline(0, 6, 13, c[1]); p.set(0, 13, c[2]);
  return fin(p);
}
function blossom() {
  const p = PC();
  for (let k = 0; k < 5; k++) { const a = -Math.PI / 2 + k * Math.PI * 2 / 5; const q = PC(); ell(q, 8 + Math.cos(a) * 3.6, 8 + Math.sin(a) * 3.6, 2.6, 2.6, S(U.blossom, { b: 2, k: 2.6 })); q.set(Math.round(8 + Math.cos(a) * 5.4), Math.round(8 + Math.sin(a) * 5.4), U.blossom[2]); p.draw(q); }
  ell(p, 8, 8, 1.7, 1.7, S(U.sun, { b: 1, k: 2, lo: 3 }));
  p.set(7, 7, '#fffbe0');
  return fin(p);
}
function sunflower() {
  const p = PC();
  for (let k = 0; k < 10; k++) { const a = k * Math.PI / 5; const q = PC(); ell(q, 8 + Math.cos(a) * 4.4, 8 + Math.sin(a) * 4.4, 1.7, 1.7, S(U.sun, { b: 1.4, k: 2.4, lo: 2 })); p.draw(q); }
  ell(p, 8, 8, 3, 3, S(['#1e1008', '#3a2210', '#5a3618', '#7a4e24', '#9a6a34'], { b: 2, k: 2.4 }));
  for (const [x, y] of [[7, 7], [9, 8], [8, 9]]) p.set(x, y, '#3a2210');
  return fin(p);
}
function maple() {
  const p = PC();
  polyL(p, [[8, 0.6], [9.6, 4], [12.4, 2.8], [11.6, 6.2], [15.2, 6.4], [12.4, 9], [13.4, 11.2], [9.4, 10.6], [8.6, 13], [7.4, 13], [6.6, 10.6], [2.6, 11.2], [3.6, 9], [0.8, 6.4], [4.4, 6.2], [3.6, 2.8], [6.4, 4]], S(U.maple, { b: 2.4, k: 2.8 }));
  p.line(8, 4, 8, 15, U.maple[1]); p.line(8, 9, 4, 7, U.maple[2]); p.line(8, 9, 12, 7, U.maple[2]);
  return fin(p);
}
function snowflake() {
  const p = PC(), c = U.ice;
  for (let k = 0; k < 6; k++) { const a = k * Math.PI / 3 - Math.PI / 2; const ex = 8 + Math.cos(a) * 6.4, ey = 8 + Math.sin(a) * 6.4; p.line(8, 8, Math.round(ex), Math.round(ey), c[4]); const bx = 8 + Math.cos(a) * 4, by = 8 + Math.sin(a) * 4; for (const s of [-1, 1]) p.set(Math.round(bx + Math.cos(a + s * 1.1) * 1.6), Math.round(by + Math.sin(a + s * 1.1) * 1.6), c[3]); }
  p.set(8, 8, '#ffffff'); p.set(8, 2, c[5]); p.set(8, 1, '#ffffff');
  return fin(p);
}
function leafGlyph() {
  const p = PC();
  mask(p, (x, y) => { const t = clamp(((x - 2.6) * 0.7 + (13.4 - y) * 0.7) / 15.5, 0, 1), d = dseg(x, y, 2.6, 13.4, 13.6, 2.4); return d < 4.4 * Math.sin(Math.PI * t) ** 0.8 && t > 0.04; }, S(U.leaf, { b: 2.4, k: 2.8 }));
  p.line(3, 13, 12, 4, U.leaf[2]); for (const [x, y, ex, ey] of [[6, 10, 5, 7], [8, 8, 7, 5], [7, 9, 10, 10], [9, 7, 12, 8]]) p.line(x, y, ex, ey, U.leaf[3]);
  p.line(1, 15, 3, 13, U.leaf[2]);
  return fin(p);
}
function mapGlyph() {
  const p = PC();
  const panels = [[[1, 3], [6, 1.6], [6, 13], [1, 14.4]], [[6, 1.6], [10.4, 3], [10.4, 14.4], [6, 13]], [[10.4, 3], [15, 1.6], [15, 13], [10.4, 14.4]]];
  panels.forEach((pts, i) => { const q = PC(); polyL(q, pts, S(U.parch, { b: 1, k: 1.4, lo: i === 1 ? 2 : 3, hi: i === 1 ? 4 : 5, g: 0.4 })); p.draw(q); });
  for (const [x, y] of [[3, 11], [4, 10], [5, 9], [7, 8], [8, 7]]) p.set(x, y, '#8a5a3a');
  p.set(2, 6, '#3a7a40'); p.set(3, 5, '#4a9a48'); p.set(13, 10, '#3a6aa0'); p.set(12, 11, '#4a84c0');
  for (const [x, y] of [[10, 4], [12, 6], [11, 5], [12, 4], [10, 6]]) p.set(x, y, U.red[3]);
  return fin(p);
}
function bookGlyph(cover, ribbon = U.red[3]) {
  const p = PC();
  lay(p, ['pppppppppp', 'pppppppppp', 'pppppppppp', 'pppppppppp', 'pppppppppp', 'pppppppppp', 'pppppppppp', 'pppppppppp', 'pppppppppp', 'pppppppppp', 'pppppppppp'], { p: S(U.cream, { b: 1, k: 2, lo: 2 }) }, 4, 3);
  lay(p, ['cccccccccc', 'cccccccccc', 'cccccccccc', 'cccccccccc', 'cccccccccc', 'cccccccccc', 'cccccccccc', 'cccccccccc', 'cccccccccc', 'cccccccccc', 'cccccccccc', 'cccccccccc'], { c: S(cover, { b: 1.6, k: 2.6 }) }, 2, 2);
  p.vline(3, 2, 13, cover[1]);
  for (let y = 3; y < 14; y++) p.set(12, y, U.cream[y % 2 ? 3 : 4]);
  // gold corners + emblem + ribbon
  for (const [x, y] of [[11, 2], [11, 13], [10, 2]]) p.set(x, y, U.gold[4]);
  p.rect(6, 5, 3, 3, U.gold[3]); p.set(6, 5, U.gold[5]); p.set(8, 7, U.gold[1]);
  p.vline(9, 13, 15, ribbon); p.set(9, 15, U.red[1]);
  return fin(p);
}
function settings() { const p = gearIcon(U.iron, 8, 6.6, 4.6, 1.8); p.set(5, 4, '#e8eef2'); return fin(p); }
function quest() {
  const p = PC();
  lay(p, ['.rrrrrrrrr.', 'rrrrrrrrrrr', '.rrrrrrrrr.'], { r: S(U.parch, { b: 1, k: 2, lo: 1 }) }, 2, 1);
  lay(p, ['ppppppppp', 'ppppppppp', 'ppppppppp', 'ppppppppp', 'ppppppppp', 'ppppppppp', 'ppppppppp', 'ppppppppp', 'ppppppppp'], { p: S(U.parch, { b: 1.4, k: 1.8, lo: 2, hi: 5 }) }, 3, 4);
  lay(p, ['.rrrrrrrrr.', 'rrrrrrrrrrr', '.rrrrrrrrr.'], { r: S(U.parch, { b: 1, k: 2, lo: 1 }) }, 2, 12);
  lay(p, ['ee', 'ee', 'ee', 'ee', '..', 'ee'], { e: S(U.red, { b: 1, k: 2, lo: 2 }) }, 7, 5);
  return fin(p);
}
function pin() {
  const p = PC();
  mask(p, (x, y) => Math.hypot(x - 8, y - 6) < 4.8 || (y > 6 && y < 15 && Math.abs(x - 8) < (15 - y) * 0.5), S(U.red, { b: 2.4, k: 3 }));
  ell(p, 8, 6, 1.8, 1.8, S(U.cream, { b: 1, k: 1.6, lo: 3 }));
  p.set(5, 3, '#ffd0c0');
  return fin(p);
}
function lock() {
  const p = PC();
  mask(p, (x, y) => { const d = Math.hypot(x - 8, (y - 6.4) * 1.1); return d < 4.6 && d > 2.8 && y < 7.6; }, S(U.iron, { b: 1, k: 2.6 }));
  lay(p, ['bbbbbbbbbb', 'bbbbbbbbbb', 'bbbbbbbbbb', 'bbbbbbbbbb', 'bbbbbbbbbb', 'bbbbbbbbbb', '.bbbbbbbb.'], { b: S(U.gold, { b: 1.6, k: 2.8 }) }, 3, 7);
  p.set(8, 9, U.gold[0]); p.set(8, 10, U.gold[0]); p.set(7, 9, U.gold[1]); p.set(8, 11, U.gold[1]);
  return fin(p);
}
function check() {
  const p = PC();
  mask(p, (x, y) => dseg(x, y, 3, 8.4, 6.4, 11.8) < 1.6 || dseg(x, y, 6.4, 11.8, 13.4, 3.6) < 1.6, S(U.green, { b: 1.4, k: 3 }));
  p.set(12, 4, U.green[5]);
  return fin(p);
}
function cross() {
  const p = PC();
  mask(p, (x, y) => dseg(x, y, 3.6, 3.6, 12.4, 12.4) < 1.6 || dseg(x, y, 12.4, 3.6, 3.6, 12.4) < 1.6, S(U.red, { b: 1.4, k: 3 }));
  p.set(4, 3, U.red[5]);
  return fin(p);
}
const STAR_PTS = (() => { const pts = []; for (let k = 0; k < 10; k++) { const a = -Math.PI / 2 + k * Math.PI / 5, r = k % 2 ? 3 : 7; pts.push([8 + Math.cos(a) * r, 8.6 + Math.sin(a) * r]); } return pts; })();
function star(empty) {
  const p = PC();
  polyL(p, STAR_PTS, S(empty ? U.socket : U.gold, { b: 2.4, k: 3 }));
  if (!empty) { p.set(7, 5, '#fffbe0'); p.set(6, 7, U.gold[5]); }
  return fin(p, empty ? { color: '#8a8098' } : undefined);
}
function arrow(dir) {
  const p = PC();
  lay(p, ['.....aa.....', '....aaaa....', '...aaaaaa...', '..aaaaaaaa..', '.aaaaaaaaaa.', 'aaaaaaaaaaaa', '....aaaa....', '....aaaa....', '....aaaa....', '....aaaa....', '....aaaa....'], { a: S(U.cream, { b: 1.6, k: 2.6, lo: 2 }) }, 2, 2);
  const rot = { up: 0, right: 1, down: 2, left: 3 }[dir];
  let q = p;
  for (let k = 0; k < rot; k++) { const r = PC(); for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) r.data[x * 16 + (15 - y)] = q.data[y * 16 + x]; q = r; }
  // re-light after rotation so the light still comes from the top-left
  const rows = rowsOf(16, 16, (x, y) => q.opaque(x, y) ? 'a' : null);
  return fin(lay(PC(), rows, { a: S(U.cream, { b: 1.6, k: 2.6, lo: 2 }) }));
}
function plusMinus(plus) {
  const p = PC();
  mask(p, (x, y) => (Math.abs(y - 8) < 1.6 && Math.abs(x - 8) < 5.6) || (plus && Math.abs(x - 8) < 1.6 && Math.abs(y - 8) < 5.6), S(plus ? U.green : U.red, { b: 1.4, k: 3 }));
  return fin(p);
}
function sortGlyph() {
  const p = PC();
  for (const [y, w] of [[3, 7], [7, 5], [11, 3]]) lay(p, [Array(w).fill('b').join(''), Array(w).fill('b').join('')], { b: S(U.cream, { b: 1, k: 2, lo: 2 }) }, 1, y);
  lay(p, ['.aa.', '.aa.', '.aa.', '.aa.', '.aa.', 'aaaa', '.aa.'], { a: S(U.teal, { b: 1, k: 2.4, lo: 2 }) }, 10, 3);
  p.set(10, 9, U.teal[3]); p.set(13, 9, U.teal[3]); p.set(11, 10, U.teal[4]); p.set(12, 10, U.teal[3]); p.set(11, 11, U.teal[3]); p.set(12, 11, U.teal[3]); p.set(9, 8, U.teal[3]); p.set(14, 8, U.teal[2]);
  return fin(p);
}
function filter() {
  const p = PC();
  polyL(p, [[1.6, 2.4], [14.4, 2.4], [9.4, 8.4], [9.4, 13.4], [6.6, 15], [6.6, 8.4]], S(U.brass, { b: 1.6, k: 2.8 }));
  p.hline(2, 13, 3, U.brass[5]);
  return fin(p);
}
function trash() {
  const p = PC();
  lay(p, ['..hhhh..', 'hhhhhhhhhhhh'], { h: S(U.iron, { b: 1, k: 2.6 }) }, 2, 1);
  p.data[1 * 16 + 4] = 0; p.data[1 * 16 + 9] = 0;
  lay(p, ['....hhhh....'], { h: S(U.iron, { b: 1, k: 2 }) }, 2, 1);
  polyL(p, [[3, 4.2], [13, 4.2], [12, 15], [4, 15]], S(U.iron, { b: 2, k: 2.6 }));
  for (const x of [6, 8, 10]) for (let y = 6; y < 14; y++) p.set(x, y, U.iron[1]);
  return fin(p);
}
function keep() {
  const p = PC();
  polyL(p, [[3.6, 1], [12.4, 1], [12.4, 15], [8, 11], [3.6, 15]], S(U.teal, { b: 2, k: 2.8 }));
  for (const [x, y] of [[7, 4], [8, 4], [6, 5], [7, 5], [8, 5], [9, 5], [7, 6], [8, 6], [7, 7], [8, 7]]) p.set(x, y, '#fff4c0');
  p.set(6, 4, '#ffffff');
  return fin(p);
}
function sell() {
  const p = PC();
  polyL(p, [[1.4, 8], [6.4, 3], [14.6, 3], [14.6, 13], [6.4, 13]], S(U.parch, { b: 2, k: 2, lo: 2 }));
  ell(p, 5, 8, 1.2, 1.2, S(U.socket));
  p.line(0, 6, 4, 7, U.red[3]);
  ell(p, 10.4, 8, 2.8, 2.8, S(U.gold, { b: 1.4, k: 2.6 }));
  p.set(10, 7, U.gold[1]); p.set(10, 8, U.gold[1]); p.set(9, 6, U.gold[5]);
  return fin(p);
}
function buy() {
  const p = PC();
  mask(p, (x, y) => { const d = Math.hypot(x - 8, (y - 7) * 1.1); return d < 5.4 && d > 4.2 && y < 7; }, S(U.wood, { b: 1, k: 2.4 }));
  for (const [cx, cy, r] of [[6, 6.6, 1.9], [9.4, 6.2, 1.8]]) ell(p, cx, cy, r, r, S(cx < 8 ? U.red : U.lime, { b: 1.4, k: 2.6 }));
  polyL(p, [[1.4, 7], [14.6, 7], [12.6, 14.6], [3.4, 14.6]], S(['#2e1c08', '#5a3c14', '#86602a', '#b08a44', '#d4b062', '#ecd08c'], { b: 1.6, k: 2.4 }));
  for (let y = 8; y < 15; y++) for (let x = 2; x < 14; x++) if (p.opaque(x, y) && (x + (y & 1)) % 2 === 0) p.set(x, y, '#86602a');
  p.hline(2, 13, 7, '#ecd08c');
  return fin(p);
}
function upgrade() {
  const p = PC();
  for (const [y0, L] of [[2, U.lime], [7, U.green]]) mask(p, (x, y) => { const ty = y0 + Math.abs(x - 8) * 0.9; return y >= ty && y <= ty + 3.4 && Math.abs(x - 8) < 7; }, S(L, { b: 1.4, k: 2.8 }));
  lay(p, ['ss', 'ss', 'ss'], { s: S(U.green, { b: 1, k: 2 }) }, 7, 12);
  p.set(7, 3, '#ffffff');
  return fin(p);
}
function hammer() {
  const p = PC();
  mask(p, (x, y) => dseg(x, y, 2.6, 13.6, 9.4, 6.8) < 1.05, S(U.wood, { b: 1, k: 2.8 }));
  polyL(p, [[5.6, 4.6], [10.6, 0.6], [15.2, 5.2], [11.2, 10]], S(U.iron, { b: 2, k: 3 }));
  p.line(11, 1, 14, 4, U.iron[5]);
  return fin(p);
}
function flame() {
  const p = PC(), e = U.ember;
  mask(p, (x, y) => { const t = (y - 1) / 14; if (t < 0 || t > 1) return false; const w = t < 0.6 ? t * 9 : 5.4 - (t - 0.6) * 4 + Math.sqrt(Math.max(0, 1 - ((t - 0.75) / 0.25) ** 2)) * 0.6; return Math.abs(x - 8 - Math.sin(t * 5) * (1 - t) * 1.8) < w * 0.55 + 0.6; }, S(e, { b: 3, k: 2, lo: 2 }));
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) { if (!p.opaque(x, y)) continue; const d = Math.hypot((x + .5 - 8) * 1.3, y + .5 - 11.4); if (d < 2.4) p.set(x, y, e[6]); else if (d < 3.8) p.set(x, y, e[5]); }
  return fin(p, { color: '#4a1008' });
}
function gift() {
  const p = PC();
  lay(p, ['bbbbbbbbbbbb', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb', 'bbbbbbbbbbbb'], { b: S(U.gift, { b: 1.6, k: 2.6 }) }, 2, 8);
  lay(p, ['llllllllllllll', 'llllllllllllll'], { l: S(U.gift, { b: 1, k: 2.4, lo: 2 }) }, 1, 6);
  for (let y = 6; y < 15; y++) { p.set(7, y, U.gold[4]); p.set(8, y, U.gold[3]); }
  mask(p, (x, y) => Math.hypot((x - 5.6) * 0.9, y - 3.8) < 2.2 || Math.hypot((x - 10.4) * 0.9, y - 3.8) < 2.2, S(U.gold, { b: 1.2, k: 2.6 }));
  p.set(5, 4, U.gold[1]); p.set(10, 4, U.gold[1]); p.rect(7, 4, 2, 2, U.gold[4]);
  return fin(p);
}
function paw() {
  const p = PC();
  ell(p, 8, 10.6, 3.6, 3, S(U.paw, { b: 2, k: 2.6 }));
  for (const [x, y] of [[3.6, 6.6], [6.4, 3.8], [9.8, 3.8], [12.6, 6.6]]) { const q = PC(); ell(q, x, y, 1.6, 1.9, S(U.paw, { b: 1.4, k: 2.6 })); p.draw(q); }
  p.set(6, 9, '#f0b0a0'); p.set(7, 9, '#f8c8b8');
  return fin(p);
}
function gem() {
  const r = ['#0c2a2a', '#124444', '#1a6a64', '#2a9a88', '#5fe0c8', '#c8fff0', '#ffffff'];
  const p = PC();
  const rows = ['................', '................', '................', '....56666554....', '...5665665543...', '..556555544433..', '.44444443333332.', '..444433333222..', '...4443332222...', '....44332222....', '.....433222.....', '......4322......', '.......32.......'];
  for (let y = 0; y < rows.length; y++) for (let x = 0; x < 16; x++) { const ch = rows[y][x]; if (ch !== '.') p.set(x, y + 1, r[+ch]); }
  sparkle(p, 4, 5, '#ffffff', 1); p.set(6, 8, '#ffffff');
  const q = fin(p); halo(q, '#5fe0c8', 0.18);
  return q;
}
function shield() {
  const p = PC();
  mask(p, (x, y) => y > 1.4 && Math.abs(x - 8) < 6.2 - Math.max(0, y - 8) * 0.85 && y < 15.4, S(U.iron, { b: 1.4, k: 2.6 }));
  mask(p, (x, y) => y > 2.6 && Math.abs(x - 8) < 4.8 - Math.max(0, y - 8) * 0.85 && y < 13.8, S(U.shield, { b: 2.4, k: 2.6 }));
  for (const [x, y, i] of [[8, 5, 5], [7, 6, 5], [8, 6, 4], [9, 6, 3], [7, 7, 4], [8, 7, 3], [9, 7, 2], [8, 8, 3], [8, 9, 2]]) p.set(x, y, U.teal[i]);
  return fin(p);
}
function save() {
  const p = PC();
  polyL(p, [[2, 3], [11, 3], [11, 15], [2, 15]], S(U.parch, { b: 1.4, k: 1.8, lo: 2, hi: 5 }));
  for (const y of [6, 8, 10]) p.hline(4, 9, y, '#6a5a6a');
  p.hline(4, 6, 12, '#6a5a6a');
  // quill
  mask(p, (x, y) => dseg(x, y, 7, 13.6, 14.4, 1.6) < 0.7, S(U.cream, { b: 1, k: 2 }));
  polyL(p, [[13.6, 0.4], [15.6, 1.6], [11.4, 8.6], [10, 9]], S(['#3a1c5a', '#5a2c88', '#8044b0', '#a86ad4', '#d4a6f0'], { b: 1.2, k: 2.6 }));
  p.set(7, 13, '#1a1420'); p.set(6, 14, '#2a2030');
  return fin(p);
}
function cloudStatus(ok) {
  const p = cloudShape(PC(), ok ? U.cloud : U.grey, -1);
  const q = fin(p);
  if (ok) { const c = PC(); mask(c, (x, y) => dseg(x, y, 8.4, 11, 10.4, 13) < 1.1 || dseg(x, y, 10.4, 13, 14.4, 8.6) < 1.1, S(U.green, { b: 1, k: 2.6 })); q.draw(fin(c)); }
  else { const c = PC(); mask(c, (x, y) => dseg(x, y, 2, 14, 14, 2) < 1.1, S(U.red, { b: 1, k: 2.6 })); q.draw(fin(c)); }
  return q;
}
function sound() {
  const p = PC();
  polyL(p, [[1.4, 5.6], [4.6, 5.6], [8.6, 1.6], [8.6, 14.4], [4.6, 10.4], [1.4, 10.4]], S(U.cream, { b: 1.6, k: 2.6, lo: 2 }));
  const q = fin(p);
  for (const [r, c] of [[2.6, '#a8ccf4'], [5, '#6c9ce0']]) for (let a = -0.9; a <= 0.9; a += 0.12) q.set(Math.round(9 + Math.cos(a) * r), Math.round(8 + Math.sin(a) * r), c);
  return q;
}
function music() {
  const p = PC();
  lay(p, ['....bbbbbbbbb', '....bbbbbbbbb', '....bb.....bb', '....bb.....bb', '....bb.....bb', '....bb.....bb', '....bb.....bb', '....bb.....bb', '....bb...bbbb', '.bbbbb..bbbbb', 'bbbbbb..bbbb.', 'bbbbb........', '.bbb.........'], { b: S(U.cream, { b: 1.4, k: 2.6, lo: 2 }) }, 1, 2);
  return fin(p);
}
function vibrate() {
  const p = PC();
  lay(p, ['pppppp', 'pppppp', 'pppppp', 'pppppp', 'pppppp', 'pppppp', 'pppppp', 'pppppp', 'pppppp', 'pppppp', 'pppppp', 'pppppp'], { p: S(U.grey, { b: 1.2, k: 2.6 }) }, 5, 2);
  for (let y = 4; y <= 11; y++) for (let x = 6; x <= 9; x++) p.set(x, y, y === 4 ? '#8ad0f4' : '#4a84c0');
  p.set(7, 12, U.grey[4]); p.set(8, 12, U.grey[4]);
  const q = fin(p);
  for (const [x, y] of [[2, 5], [1, 7], [2, 9], [1, 11], [13, 5], [14, 7], [13, 9], [14, 11]]) q.set(x, y, '#f2cd4c');
  return q;
}
function globe() {
  const p = PC();
  ell(p, 8, 8, 6.4, 6.4, S(U.blue, { b: 3, k: 2.6 }));
  for (const [x, y] of [[4, 4], [5, 4], [4, 5], [5, 5], [6, 5], [4, 6], [5, 7], [9, 8], [10, 8], [10, 9], [11, 9], [9, 10], [10, 10], [11, 5], [12, 6]]) p.set(x, y, x + y < 12 ? '#62c060' : '#3a9048');
  for (let y = 2; y < 15; y++) { const w = Math.sqrt(Math.max(0, 41 - (y + .5 - 8) ** 2)); p.set(Math.round(8 - w * 0.45), y, '#a8ccf4'); p.set(Math.round(8 + w * 0.45) - 1, y, '#a8ccf4'); }
  p.hline(2, 13, 8, '#a8ccf4');
  return fin(p);
}
function gamepad() {
  const p = PC();
  mask(p, (x, y) => (y > 4.6 && y < 11.4 && x > 2.4 && x < 13.6) || Math.hypot(x - 3.6, y - 9.6) < 2.6 || Math.hypot(x - 12.4, y - 9.6) < 2.6, S(U.grey, { b: 2.4, k: 2.6 }));
  p.hline(3, 5, 8, '#1a1420'); p.vline(4, 7, 9, '#1a1420');
  p.set(11, 7, U.red[4]); p.set(12, 8, U.lime[4]); p.set(10, 8, '#6c9ce0'); p.set(11, 9, U.gold[4]);
  return fin(p);
}
function keyboard() {
  const p = PC();
  lay(p, ['kkkkkkkkkkkkkk', 'kkkkkkkkkkkkkk', 'kkkkkkkkkkkkkk', 'kkkkkkkkkkkkkk', 'kkkkkkkkkkkkkk', 'kkkkkkkkkkkkkk', 'kkkkkkkkkkkkkk', 'kkkkkkkkkkkkkk'], { k: S(U.grey, { b: 1.2, k: 2.4 }) }, 1, 4);
  for (const [y, xs] of [[5, [2, 4, 6, 8, 10, 12]], [7, [3, 5, 7, 9, 11]], [9, [2, 4, 10, 12]]]) for (const x of xs) { p.set(x, y, U.cream[4]); p.set(x, y + 1, U.cream[2]); }
  p.hline(5, 9, 9, U.cream[4]); p.hline(5, 9, 10, U.cream[2]);
  return fin(p);
}
function touch() {
  const p = PC();
  // tap rings
  for (let a = 0; a < Math.PI * 2; a += 0.2) { p.set(Math.round(6 + Math.cos(a) * 4.4), Math.round(5 + Math.sin(a) * 4.4), '#5fe0c8'); }
  const q = PC();
  mask(q, (x, y) => dseg(x, y, 6, 4.4, 6, 10) < 1.3 || (y > 8.6 && y < 15.4 && x > 4.4 && x < 12.8 - Math.max(0, 10 - y) * 0.4) || dseg(x, y, 8.6, 8.4, 8.6, 10) < 1.2 || dseg(x, y, 11, 9, 11, 10.4) < 1.2, S(['#3d2219', '#6b3b2a', '#a86448', '#d6906a', '#f0b98f', '#fadcc0'], { b: 1.4, k: 2.6 }));
  p.draw(q);
  p.set(6, 4, '#ffe8d8');
  return fin(p);
}
// generic extras used by the UI shell's icon() lookup
const fromItem = id => () => ICON_PAINTERS.item(id);
const fromTool = (k, lv) => () => ICON_PAINTERS.tool(k, lv);

const GLYPHS = {
  heart: () => heart('full'), heart_half: () => heart('half'), heart_empty: () => heart('empty'), stamina, coin, clock,
  day, night, sun, cloud, rain, storm, snow, fog, wind,
  season_0: blossom, season_1: sunflower, season_2: maple, season_3: snowflake,
  bag: fromTool('backpack', 1), map: mapGlyph, journal: () => bookGlyph(U.book), settings, quest, pin, lock, check, cross,
  star: () => star(false), star_empty: () => star(true),
  arrow_up: () => arrow('up'), arrow_down: () => arrow('down'), arrow_left: () => arrow('left'), arrow_right: () => arrow('right'),
  plus: () => plusMinus(true), minus: () => plusMinus(false), sort: sortGlyph, filter, trash, keep, sell, buy, upgrade, hammer, flame, gift, paw,
  leaf: leafGlyph, gem, pickaxe: fromTool('pickaxe', 2), sword: fromTool('sword', 2), shield, boot: fromTool('boots', 1), lantern: fromTool('lantern', 0),
  save, cloud_ok: () => cloudStatus(true), cloud_off: () => cloudStatus(false), sound, music, vibrate, globe, gamepad, keyboard, touch,
  // extras (shell aliases)
  hoe: fromTool('hoe', 0), can: fromTool('can', 0), seed: fromItem('turnip_seed'), ore: fromItem('copper_ore'), ingot: fromItem('iron_bar'), food: fromItem('rice_ball'),
};

// ============================================================================================
// Rarity badges (12x12): circle, square, diamond, hexagon, star, crown
// ============================================================================================
function badgeRamp(c, d) { return [d, mixHex(d, c, 0.4), mixHex(d, c, 0.72), c, mixHex(c, '#ffffff', 0.35), mixHex(c, '#fff8ee', 0.7)]; }
function mixHex(a, b, t) { const A = parseInt(a.slice(1), 16), B = parseInt(b.slice(1), 16); const ch = s => Math.round(((A >> s) & 255) + (((B >> s) & 255) - ((A >> s) & 255)) * t); return '#' + [16, 8, 0].map(s => ch(s).toString(16).padStart(2, '0')).join(''); }
function rarityBadge(r) {
  const R0 = RARITY[r], p = PC(12, 12), L = S(badgeRamp(R0.color, R0.dark), { b: 2.4, k: 2.8 }), c = 6;
  const shape = {
    circle: (x, y) => Math.hypot(x - c, y - c) < 4.6,
    square: (x, y) => Math.abs(x - c) < 4 && Math.abs(y - c) < 4,
    diamond: (x, y) => Math.abs(x - c) + Math.abs(y - c) < 5.4,
    hex: (x, y) => inPoly(x, y, [[6, 0.8], [10.8, 3.4], [10.8, 8.6], [6, 11.2], [1.2, 8.6], [1.2, 3.4]]),
    star: (x, y) => inPoly(x, y, (() => { const pts = []; for (let k = 0; k < 10; k++) { const a = -Math.PI / 2 + k * Math.PI / 5, rr = k % 2 ? 2.4 : 5.6; pts.push([c + Math.cos(a) * rr, c + 0.5 + Math.sin(a) * rr]); } return pts; })()),
    crown: (x, y) => inPoly(x, y, [[1.4, 3.4], [4, 6], [6, 1.6], [8, 6], [10.6, 3.4], [9.8, 10.4], [2.2, 10.4]]),
  }[R0.shape];
  mask(p, shape, L);
  if (R0.shape === 'crown') { p.hline(3, 9, 9, R0.dark); p.set(6, 7, '#ffffff'); }
  else p.set(4, 4, '#ffffff');
  return fin(p, { color: mixHex(R0.dark, '#000000', 0.35) });
}

// ============================================================================================
// 9-slice frames (12x12, 3px corners; transparent centre), slots, buttons, bars
// ============================================================================================
function ringFrame(W, H, fn) {
  const p = PC(W, H);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const dt = y, dl = x, db = H - 1 - y, dr = W - 1 - x, d = Math.min(dt, dl, db, dr); if (d >= 3) continue;
    const lit = (dt === d || dl === d) && !(db === d || dr === d) ? 1 : (db === d || dr === d) && !(dt === d || dl === d) ? -1 : (dt === d ? 1 : -1);
    const corner = Math.min(dt, db) < 3 && Math.min(dl, dr) < 3;
    const c = fn(d, lit, x, y, corner); if (c) p.set(x, y, c);
  }
  // rounded outer corners
  for (const [x, y] of [[0, 0], [W - 1, 0], [0, H - 1], [W - 1, H - 1]]) p.data[y * W + x] = 0;
  return p;
}
function frameWood() {
  const w = P.wood;
  const p = ringFrame(12, 12, (d, lit, x, y) => d === 0 ? w[0] : d === 1 ? (lit > 0 ? ((x + y) % 5 === 0 ? w[4] : w[5]) : ((x * 3 + y) % 5 === 0 ? w[2] : w[3])) : (lit > 0 ? w[1] : w[2]));
  for (const [x, y] of [[1, 1], [10, 1], [1, 10], [10, 10]]) p.set(x, y, U.brass[4]);
  p.set(1, 1, U.brass[5]); p.set(10, 10, U.brass[2]);
  return p;
}
function frameParch() {
  const c = P.parchment;
  const p = ringFrame(12, 12, (d, lit, x, y) => d === 0 ? c[0] : d === 1 ? (lit > 0 ? c[4] : c[2]) : (lit > 0 ? c[3] : c[3]));
  for (const [x, y] of [[1, 1], [10, 1], [1, 10], [10, 10]]) p.set(x, y, P.copper[3]);
  p.set(1, 1, P.copper[5]); p.set(2, 1, P.copper[2]); p.set(1, 2, P.copper[2]);
  return p;
}
function frameSlate() {
  const s = U.slate;
  const p = ringFrame(12, 12, (d, lit) => d === 0 ? '#0c0910' : d === 1 ? (lit > 0 ? s[5] : s[3]) : (lit > 0 ? s[2] : s[1]));
  p.set(1, 1, '#8a7eaa'); p.set(10, 10, U.teal[2]);
  return p;
}
function frameGold() {
  const g = P.gold;
  const p = ringFrame(12, 12, (d, lit, x, y, corner) => d === 0 ? g[0] : d === 1 ? (lit > 0 ? g[5] : g[3]) : (lit > 0 ? g[2] : g[1]));
  for (const [x, y] of [[1, 1], [10, 1], [1, 10], [10, 10]]) p.set(x, y, '#ea3f7e');
  p.set(1, 1, '#ffb0d0');
  // engraved midline dots repeat seamlessly along the edges
  for (let i = 4; i < 8; i += 2) { p.set(i, 1, g[4]); p.set(1, i, g[4]); }
  return p;
}
function slot(sel) {
  const W = 20, p = PC(W, W), s = U.slate;
  for (let y = 0; y < W; y++) for (let x = 0; x < W; x++) {
    const d = Math.min(x, y, W - 1 - x, W - 1 - y);
    let c;
    if (d === 0) c = sel ? U.gold[1] : '#0c0910';
    else if (d === 1) c = sel ? (x + y < W ? U.gold[5] : U.gold[3]) : (y === 1 || x === 1 ? '#0e0a14' : s[4]);   // inset bevel: dark top-left, lit bottom-right
    else c = (y === 2 || x === 2) ? '#17121f' : (hash2(x, y, 3) < 0.08 ? s[3] : s[2]);
    p.set(x, y, c);
  }
  for (const [x, y] of [[0, 0], [W - 1, 0], [0, W - 1], [W - 1, W - 1]]) p.data[y * W + x] = 0;
  if (sel) {
    // teal corner brackets (focus accent)
    for (const [x, y, dx, dy] of [[1, 1, 1, 1], [W - 2, 1, -1, 1], [1, W - 2, 1, -1], [W - 2, W - 2, -1, -1]]) { p.set(x, y, U.teal[5]); p.set(x + dx, y, U.teal[4]); p.set(x, y + dy, U.teal[4]); p.set(x + 2 * dx, y, U.teal[3]); p.set(x, y + 2 * dy, U.teal[3]); }
  }
  return p;
}
function button(pressed) {
  // 16x16 plate; slice 3 (top/left/right) and 4 (bottom: lip). Pressed: lip collapsed, face darker.
  const W = 16, H = 16, w = P.wood, p = PC(W, H), lip = pressed ? 1 : 3, top = pressed ? 2 : 0;
  for (let y = top; y < H; y++) for (let x = 0; x < W; x++) {
    const dt = y - top, dl = x, dr = W - 1 - x, db = H - 1 - y;
    let c;
    if (Math.min(dt, dl, dr, db) === 0) c = w[0];
    else if (db <= lip) c = db === 1 ? w[1] : w[2];         // front lip (thickness)
    else if (dt === 1) c = pressed ? w[3] : w[6];
    else if (dl === 1) c = pressed ? w[3] : w[5];
    else if (dr === 1) c = w[3];
    else c = pressed ? w[3] : ((x * 5 + y * 3) % 11 === 0 ? w[3] : w[4]);
    p.set(x, y, c);
  }
  for (const [x, y] of [[0, top], [W - 1, top], [0, H - 1], [W - 1, H - 1]]) p.data[y * W + x] = 0;
  return p;
}
function barBg() {
  const W = 32, H = 7, p = PC(W, H), s = U.slate;
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const d = Math.min(x, y, W - 1 - x, H - 1 - y); p.set(x, y, d === 0 ? '#0c0910' : y === 1 ? '#0e0a14' : y === H - 2 ? s[3] : s[1]); }
  for (const [x, y] of [[0, 0], [W - 1, 0], [0, H - 1], [W - 1, H - 1]]) p.data[y * W + x] = 0;
  return p;
}
function barFill(r) {
  // 30x5 fill strip (sits at (1,1) inside bar_bg); stretch horizontally
  const W = 30, H = 5, p = PC(W, H);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) p.set(x, y, y === 0 ? r[5] : y === 1 ? r[4] : y === H - 1 ? r[2] : r[3]);
  return p;
}

// ============================================================================================
// Title logo: chiselled stone letters with a glowing vein + crystal-and-pickaxe emblem
// ============================================================================================
const FONT = {
  S: ['.####.', '##..##', '##....', '###...', '.####.', '...###', '....##', '##..##', '.####.'],
  T: ['######', '######', '..##..', '..##..', '..##..', '..##..', '..##..', '..##..', '..##..'],
  O: ['.####.', '##..##', '##..##', '##..##', '##..##', '##..##', '##..##', '##..##', '.####.'],
  N: ['##..##', '###.##', '###.##', '######', '##.###', '##.###', '##..##', '##..##', '##..##'],
  E: ['######', '##....', '##....', '##....', '#####.', '##....', '##....', '##....', '######'],
  M: ['##...##', '###.###', '#######', '##.#.##', '##...##', '##...##', '##...##', '##...##', '##...##'],
  I: ['####', '.##.', '.##.', '.##.', '.##.', '.##.', '.##.', '.##.', '####'],
  G: ['.####.', '##..##', '##....', '##....', '##.###', '##..##', '##..##', '##..##', '.#####'],
};
function wordMask(word, K = 2, gap = 2) {
  let w = 0; for (const ch of word) w += FONT[ch][0].length * K + gap; w -= gap;
  const h = 9 * K, m = new Uint8Array(w * h); let x0 = 0;
  for (const ch of word) {
    const g = FONT[ch], gw = g[0].length;
    for (let y = 0; y < 9; y++) for (let x = 0; x < gw; x++) if (g[y][x] === '#') for (let j = 0; j < K; j++) for (let i = 0; i < K; i++) m[(y * K + j) * w + x0 + x * K + i] = 1;
    // chisel: cut convex outer corners of each glyph cell
    for (let y = 0; y < 9; y++) for (let x = 0; x < gw; x++) {
      if (g[y][x] !== '#') continue; const on = (xx, yy) => yy >= 0 && yy < 9 && xx >= 0 && xx < gw && g[yy][xx] === '#';
      for (const [sx, sy] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) if (!on(x + sx, y) && !on(x, y + sy)) m[(y * K + (sy < 0 ? 0 : K - 1)) * w + x0 + x * K + (sx < 0 ? 0 : K - 1)] = 0;
    }
    x0 += gw * K + gap;
  }
  return { m, w, h };
}
function paintLogo() {
  const W = 188, H = 48, p = PC(W, H);
  const A = wordMask('STONE'), B = wordMask('MINING');
  const EW = 26, gap = 4, total = A.w + EW + B.w + gap * 2, ox = Math.floor((W - total) / 2), ty = 15;
  const ex = ox + A.w + gap + EW / 2;                     // emblem centre x
  const M = new Uint8Array(W * H);
  const put = (src, x0) => { for (let y = 0; y < src.h; y++) for (let x = 0; x < src.w; x++) if (src.m[y * src.w + x]) M[(y + ty) * W + x + x0] = 1; };
  put(A, ox); put(B, ox + A.w + EW + gap * 2);
  const inM = (x, y) => x >= 0 && y >= 0 && x < W && y < H && M[y * W + x];
  // --- emblem: crossed pickaxe behind a crystal cluster on a stone base ---
  const em = PC(W, H);
  const ux = -0.486, uy = -0.874, vx = 0.874, vy = -0.486;        // haft direction (up-left) and head direction
  const hx = ex - 8, hy = 9;                                       // head centre
  mask(em, (x, y) => dseg(x, y, ex + 12, 45, hx, hy) < 1.5, S(P.wood, { b: 1.4, k: 2.8 }));
  const head = []; for (let i = 0; i <= 60; i++) { const s = i / 30 - 1, bend = s * s * 4.2; head.push([hx + s * 10.5 * vx - ux * bend, hy + s * 10.5 * vy - uy * bend, s]); }
  mask(em, (x, y) => head.some(([px, py, s]) => Math.hypot(x - px, y - py) < 2.5 * (1 - Math.abs(s) ** 1.6 * 0.78)), S(['#1e2230', '#343a4a', '#525a6a', '#7a8494', '#a8b2c0', '#dce4ec'], { b: 1.6, k: 3 }));
  lay(em, ['.bb.', 'bbbb', 'bbbb', '.bb.'], { b: S(P.gold, { b: 1, k: 2.4 }) }, Math.round(hx) - 2, hy - 2);
  // crystals (hexagonal prisms, lit left face), drawn back to front
  const T = ['#0c2a2a', '#124444', '#1a6a64', '#2a9a88', '#3cc0a0', '#5fe0c8', '#a8f4e0', '#e8fff8'];
  const prism = (cx, base, height, hw, lean) => {
    const capH = hw * 1.3;
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
      const Y = y + .5, h = base - Y; if (h < 0 || h > height) continue;
      const X = x + .5 - lean * h, dx = X - cx, wAt = h > height - capH ? hw * (height - h) / capH : hw;
      if (Math.abs(dx) > wAt) continue;
      const cap = h > height - capH, f = dx / hw;
      const c = cap ? (f < -0.2 ? T[7] : f < 0.25 ? T[6] : T[4]) : (f < -0.55 ? T[6] : f < -0.2 ? T[5] : f < 0.35 ? T[4] : f < 0.7 ? T[3] : T[2]);
      em.set(x, y, h < 3 ? T[Math.max(1, T.indexOf(c) - 2)] : c);
    }
  };
  prism(ex - 6, 41, 17, 3.4, -0.32);
  prism(ex + 6.5, 41, 14, 3, 0.3);
  prism(ex, 42, 38, 5.6, 0);
  for (let y = 12; y < 36; y++) if (y % 6 !== 0) em.set(Math.round(ex - 3), y, T[7]);
  em.set(Math.round(ex - 2), 7, '#ffffff'); em.set(Math.round(ex - 3), 8, '#ffffff');
  for (const [x, y] of [[ex + 2, 22], [ex + 3, 23], [ex + 1, 30]]) em.set(Math.round(x), y, T[2]);
  // stone base
  const sb = PC(W, H);
  mask(sb, (x, y) => ((x - ex) / 12.5) ** 2 + ((y - 45.5) / 5) ** 2 <= 1 && y < 47.6, S(['#1e1a24', '#353039', '#4e4850', '#6b6468', '#8d8584', '#b0a69e'], { b: 2, k: 2.6 }));
  for (let x = Math.round(ex - 11); x < ex + 12; x += 3) sb.set(x, 44 + (x & 1), '#353039');
  em.draw(sb);
  outlineAuto(em, { color: '#08201e' });
  halo(em, '#5fe0c8', 0.26);
  p.draw(em);
  // --- letters: extrusion, face gradient with bevel, strata, glowing vein ---
  const ext = ['#2e2438', '#211a2c', '#18121f'];
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) if (inM(x, y)) for (let d = 1; d <= 3; d++) { const X = x + (d > 1 ? 1 : 0); if (!inM(X, y + d)) p.set(X, y + d, ext[d - 1]); }
  const face = ['#4e4658', '#6a6270', '#8a8288', '#aca29e', '#cdc2b6', '#e8dccb', '#fff4e2'];
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    if (!inM(x, y)) continue;
    const t = (y - ty) / 18;
    let i = Math.round(5.3 - t * 3.2);
    if (y - ty === 9) i -= 1;                                     // stratum line
    if (!inM(x, y - 1) || !inM(x - 1, y)) i += 1;
    if (!inM(x, y + 1) || !inM(x + 1, y)) i -= 2;
    if (hash2(x, y, 77) < 0.035) i -= 1;
    p.set(x, y, face[clamp(i, 0, 6)]);
  }
  // vein: a thin jagged teal crack running through every letter
  let vyy = ty + 12;
  for (let x = 0; x < W; x++) {
    const h = hash2(x >> 2, 3, 21); if ((x & 3) === 0) vyy = clamp(vyy + (h < 0.3 ? -1 : h > 0.7 ? 1 : 0), ty + 10, ty + 14);
    if (inM(x, vyy) && inM(x, vyy - 1) && inM(x, vyy + 1)) { p.set(x, vyy, hash2(x, 5, 3) < 0.25 ? '#c8fff0' : '#5fe0c8'); p.set(x, vyy + 1, '#2a9a88'); }
  }
  p.outline((x, y, nv) => (nv >>> 24) < 150 ? null : '#120c18');
  for (const [x, y] of [[ox + 2, ty - 2], [W - ox - 3, ty - 1]]) sparkle(p, x, y, '#fff4c0', 1, '#ffffff');
  sparkle(p, Math.round(ex + 9), 6, '#c8fff0', 1, '#ffffff');
  return p;
}

// ============================================================================================
// Bake + CSS
// ============================================================================================
export function bakeUi(add) {
  for (const n in GLYPHS) add('ui:' + n, GLYPHS[n]());
  for (const r of RARITIES) add('ui:rarity_' + r, rarityBadge(r));
  add('ui:frame_wood', frameWood()); add('ui:frame_parch', frameParch()); add('ui:frame_slate', frameSlate()); add('ui:frame_gold', frameGold());
  add('ui:slot', slot(false)); add('ui:slot_sel', slot(true));
  add('ui:btn', button(false)); add('ui:btn_pressed', button(true));
  add('ui:bar_bg', barBg()); add('ui:bar_hp', barFill(U.red)); add('ui:bar_st', barFill(U.lime));
  add('ui:logo', paintLogo());
}
registerBaker('ui', A => bakeUi((n, p) => A.add(n, p, { ox: 0, oy: 0 })));

// CSS custom properties for DOM UI (9-slice border-image sources). Slices in art px:
// frames 3 (--ui-frame-n), slot 3, btn 3/3/4/3 (top,right,bottom,left), bars 2.
const CSS_SPRITES = {
  'frame-wood': 'ui:frame_wood', 'frame-parch': 'ui:frame_parch', 'frame-slate': 'ui:frame_slate', 'frame-gold': 'ui:frame_gold',
  slot: 'ui:slot', 'slot-sel': 'ui:slot_sel', btn: 'ui:btn', 'btn-pressed': 'ui:btn_pressed',
  'bar-bg': 'ui:bar_bg', 'bar-hp': 'ui:bar_hp', 'bar-st': 'ui:bar_st',
};
export function installUiCss(atlas) {
  if (typeof document === 'undefined' || !atlas?.dataURL) return;
  const st = document.documentElement.style;
  for (const k in CSS_SPRITES) {
    const n = CSS_SPRITES[k]; if (atlas.has && !atlas.has(n)) continue;
    st.setProperty('--img-' + k, `url(${atlas.dataURL(n, 3)})`);
    st.setProperty('--img-' + k + '-2', `url(${atlas.dataURL(n, 2)})`);
  }
  st.setProperty('--ui-frame-n', '3'); st.setProperty('--ui-slot-n', '3'); st.setProperty('--ui-bar-n', '2');
}
