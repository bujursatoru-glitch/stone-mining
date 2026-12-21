// UI shell icons. Every DOM icon of the shell goes through icon(name, scale):
// it prefers the ART icons sprite `ui:<name>` (or a tool/item sprite) from the atlas and
// falls back to a small hand-painted glyph from this file, so the HUD/menus never show
// a broken image while art is still being produced. Results are cached data URLs.
import { G } from '../G.js';
import { PixelCanvas, makeCanvas } from '../art/pixel.js';
import { P } from '../art/palette.js';

const cache = new Map();
const INK = P.ink;

// Paint helper: fill rows (chars -> colours) into a 16x16 canvas at (dx,dy), then outline.
function rows(p, r, pal, dx = 0, dy = 0) { p.stamp(r, pal, dx, dy); return p; }
const C = () => new PixelCanvas(16, 16);
const fin = (p, oc = INK) => p.outline(oc);

const RED = { a: P.red[5], b: P.red[3], c: P.red[2] };
const GREY = { a: P.stone[4], b: P.stone[3], c: P.stone[2] };
const HEART = [
  '.ab...bb.',
  'aabb.bbbb',
  'abbbbbbbb',
  'bbbbbbbbc',
  '.bbbbbbc.',
  '..bbbbc..',
  '...bbc...',
  '....c....',
];
function heart(fill) {
  const p = C();
  const pal = fill === 'empty' ? GREY : RED;
  rows(p, HEART, pal, 3, 4);
  if (fill === 'half') {   // right half greyed
    for (let y = 4; y < 12; y++) for (let x = 8; x < 12; x++) if (p.opaque(x, y)) p.set(x, y, y > 8 ? GREY.c : GREY.b);
  }
  return fin(p, fill === 'empty' ? P.stone[1] : P.red[1]);
}
function coin() {
  const p = C();
  p.ellipse(7.5, 7.5, 5, 5, P.gold[3]);
  p.ellipse(7, 7, 4, 4, P.gold[4]);
  p.rect(6, 5, 3, 6, P.gold[2]); p.rect(7, 5, 1, 6, P.gold[5]);
  p.set(4, 5, P.gold[5]); p.set(5, 4, P.gold[5]);
  return fin(p, P.gold[1]);
}
function bolt() {
  const p = C();
  rows(p, [
    '....aab',
    '...aab.',
    '..aab..',
    '.aabbbb',
    'abbbbb.',
    '...bb..',
    '..bb...',
    '.bc....',
    'bc.....',
  ], { a: P.green[5], b: P.green[4], c: P.green[3] }, 4, 3);
  return fin(p, P.green[1]);
}
function sun() {
  const p = C();
  const c = P.yellow;
  for (const [x, y] of [[7, 1], [7, 13], [1, 7], [13, 7], [3, 3], [11, 3], [3, 11], [11, 11]]) p.rect(x, y, 2, 2, c[3]);
  p.circle(7.5, 7.5, 3.6, c[3]); p.circle(7, 7, 2.6, c[4]); p.set(6, 6, c[5]);
  return fin(p, P.autumn[2]);
}
function moon() {
  const p = C();
  p.circle(7.5, 7.5, 5, P.yellow[4]);
  const q = new PixelCanvas(16, 16); q.circle(10, 5.5, 4.2, '#000');
  for (let i = 0; i < 256; i++) if (q.data[i]) p.data[i] = 0;
  p.set(5, 6, P.yellow[5]); p.set(4, 8, P.yellow[5]); p.dither(3, 9, 5, 4, P.yellow[3], .5, true);
  p.set(12, 3, P.white); p.set(13, 9, P.yellow[5]);
  return fin(p, P.autumn[1]);
}
function cloudShape(p, dy = 0, col = P.snow) {
  p.ellipse(5, 8 + dy, 3, 2.5, col[4]); p.ellipse(9, 6.5 + dy, 3.5, 3.5, col[4]); p.ellipse(11.5, 9 + dy, 2.5, 2, col[4]);
  p.rect(3, 9 + dy, 10, 2, col[4]);
  p.rect(3, 10 + dy, 10, 1, col[3]); p.set(8, 4 + dy, col[5]); p.set(7, 5 + dy, col[5]); p.set(4, 7 + dy, col[5]);
}
function cloud() { const p = C(); cloudShape(p, 0); return fin(p, P.snow[1]); }
function rain() {
  const p = C(); cloudShape(p, -2, P.snow);
  for (const [x, y] of [[4, 11], [7, 12], [10, 11], [5, 14], [11, 14]]) { p.set(x, y, P.water[5]); p.set(x - 1, y + 1, P.water[4]); }
  return fin(p, P.water[1]);
}
function storm() {
  const p = C(); cloudShape(p, -2, { 3: P.cloth[3], 4: P.cloth[4], 5: P.cloth[5] });
  rows(p, ['..aa', '.aa.', 'aaaa', '..a.', '.a..'], { a: P.yellow[4] }, 6, 9);
  return fin(p, P.cloth[1]);
}
function snow() {
  const p = C(); cloudShape(p, -2);
  for (const [x, y] of [[4, 12], [8, 11], [11, 13], [6, 14]]) { p.set(x, y, P.white); p.set(x + 1, y, P.snow[4]); }
  return fin(p, P.snow[1]);
}
function fog() {
  const p = C();
  p.rect(2, 4, 10, 2, P.snow[4]); p.rect(4, 7, 10, 2, P.snow[3]); p.rect(1, 10, 9, 2, P.snow[4]); p.rect(11, 10, 3, 2, P.snow[3]);
  return fin(p, P.snow[1]);
}
function blossom() {
  const p = C(); const b = P.blossom;
  for (const [x, y] of [[7.5, 3.5], [3.5, 6.5], [11.5, 6.5], [5, 11], [10, 11]]) p.circle(x, y, 2.3, b[4]);
  p.circle(7.5, 7.5, 2, b[5]); p.rect(7, 7, 2, 2, P.yellow[4]);
  return fin(p, b[1]);
}
function leafSummer() {
  const p = C();
  p.poly([[3, 12], [5, 5], [11, 2], [13, 4], [11, 10], [5, 13]], P.leaf[4]);
  p.line(4, 12, 11, 4, P.leaf[2]); p.poly([[6, 6], [10, 3], [11, 4]], P.leaf[5]);
  return fin(p, P.leaf[1]);
}
function maple() {
  const p = C(); const a = P.autumn;
  rows(p, [
    '.....b.....',
    '....bbb....',
    '.b..bbb..b.',
    '.bbbbabbbb.',
    '..bbbabbb..',
    'bbbbbabbbbb',
    '.bbbbabbbb.',
    '..bbbabbb..',
    '...bbabb...',
    '.....a.....',
    '.....a.....',
  ], { a: a[2], b: a[4] }, 2, 2);
  p.set(4, 7, a[5]); p.set(5, 6, a[5]);
  return fin(p, a[1]);
}
function flake() {
  const p = C(); const c = P.ice[4];
  p.line(7, 2, 7, 13, c); p.line(2, 7, 13, 7, c); p.line(3, 3, 12, 12, P.ice[3]); p.line(12, 3, 3, 12, P.ice[3]);
  p.set(6, 3, c); p.set(8, 3, c); p.set(6, 12, c); p.set(8, 12, c); p.set(3, 6, c); p.set(3, 8, c); p.set(12, 6, c); p.set(12, 8, c);
  p.rect(7, 7, 1, 1, P.white);
  return fin(p, P.ice[1]);
}
function gem() {
  const p = C(); const v = P.biolum;
  p.poly([[3, 6], [6, 3], [10, 3], [13, 6], [8, 13]], v[4]);
  p.poly([[3, 6], [13, 6], [8, 13]], v[3]); p.line(6, 3, 5, 6, v[5]); p.line(8, 6, 8, 12, v[2]); p.set(6, 4, P.white);
  return fin(p, v[1]);
}
function save() {
  // a small leather-bound ledger with a gem clasp
  const p = C(); const w = P.copper;
  p.rect(3, 2, 10, 12, w[2]); p.rect(4, 2, 8, 11, w[3]); p.rect(4, 3, 1, 9, w[4]);
  p.rect(12, 3, 1, 10, P.parchment[4]); p.rect(3, 13, 10, 1, P.parchment[3]);
  p.rect(8, 6, 4, 3, P.gold[3]); p.set(9, 7, P.biolum[4]); p.set(10, 7, P.biolum[5]);
  return fin(p, w[1]);
}
function cloudOk() { const p = C(); cloudShape(p, -1); rows(p, ['....a', '...a.', 'a.a..', '.a...'], { a: P.green[3] }, 5, 7); return fin(p, P.snow[1]); }
function cloudOff() { const p = C(); cloudShape(p, -1, { 3: P.cloth[3], 4: P.cloth[4], 5: P.cloth[5] }); p.line(3, 3, 13, 13, P.red[3]); p.line(4, 3, 13, 12, P.red[4]); return fin(p, P.cloth[1]); }
function menu() { const p = C(); for (const y of [3, 7, 11]) { p.rect(3, y, 10, 2, P.parchment[5]); p.rect(3, y + 1, 10, 1, P.parchment[3]); } return fin(p); }
function map() {
  const p = C(); const c = P.parchment;
  p.poly([[2, 4], [6, 2], [10, 4], [14, 2], [14, 12], [10, 14], [6, 12], [2, 14]], c[4]);
  p.poly([[6, 2], [10, 4], [10, 14], [6, 12]], c[3]);
  p.set(4, 7, P.red[3]); p.set(5, 8, P.red[3]); p.set(4, 8, P.red[3]); p.set(5, 7, P.red[3]);
  p.line(7, 6, 9, 9, P.wood[3]); p.set(12, 9, P.green[3]); p.set(12, 10, P.green[3]);
  return fin(p, c[0]);
}
function journal() {
  const p = C();
  p.rect(3, 2, 10, 12, P.blue[2]); p.rect(4, 2, 8, 11, P.blue[3]); p.rect(4, 3, 1, 9, P.blue[4]);
  p.rect(12, 3, 1, 10, P.parchment[4]); p.rect(3, 13, 10, 1, P.parchment[3]);
  p.rect(9, 2, 2, 7, P.red[3]); p.set(9, 9, P.red[3]); p.set(10, 8, P.red[2]);
  return fin(p, P.blue[1]);
}
function quest() {
  const p = C(); const c = P.parchment;
  p.rect(4, 3, 8, 10, c[4]); p.rect(3, 2, 10, 2, c[3]); p.rect(3, 12, 10, 2, c[3]); p.rect(5, 3, 1, 9, c[5]);
  p.rect(7, 5, 2, 4, P.red[3]); p.rect(7, 10, 2, 1, P.red[3]);
  return fin(p, c[0]);
}
function bag() {
  const p = C(); const w = P.wood;
  p.ellipse(7.5, 9, 5.5, 4.5, w[4]); p.rect(5, 3, 6, 3, w[3]); p.rect(4, 5, 8, 2, w[2]);
  p.rect(6, 2, 4, 1, w[4]); p.dither(3, 10, 10, 4, w[3], .5, true); p.set(5, 7, w[5]); p.set(4, 8, w[5]);
  p.rect(7, 8, 2, 2, P.gold[4]);
  return fin(p, w[1]);
}
function pickaxe() {
  const p = C();
  p.line(3, 13, 10, 6, P.wood[4]); p.line(4, 13, 11, 6, P.wood[2]);
  rows(p, [
    '..aaaa...',
    '.abbbbaa.',
    'bb....bba',
    'b......bb',
    '........b',
  ], { a: P.metal[5], b: P.metal[3] }, 5, 1);
  return fin(p, P.metal[0]);
}
function sword() {
  const p = C();
  p.line(5, 10, 12, 3, P.metal[4]); p.line(6, 10, 13, 3, P.metal[3]); p.line(5, 9, 12, 2, P.metal[5]); p.set(13, 2, P.white);
  p.line(3, 9, 6, 12, P.gold[3]); p.line(4, 12, 2, 14, P.wood[3]); p.set(4, 11, P.wood[3]);
  return fin(p, P.metal[0]);
}
function hand() {
  const p = C(); const s = P.skin;
  rows(p, [
    '...a.a....',
    '..aa.aa.a.',
    '..aa.aa.aa',
    'a.aa.aa.aa',
    'aaabbbbbba',
    'aabbbbbbba',
    '.abbbbbbb.',
    '..bbbbbbc.',
    '...bbbbc..',
    '...cccc...',
  ], { a: s[5], b: s[4], c: s[3] }, 3, 3);
  return fin(p, s[1]);
}
function dodge() {
  const p = C(); const c = P.ice;
  rows(p, [
    '.....aa...',
    '......aa..',
    'bbbb...aa.',
    '........aa',
    'cccbbbbbaa',
    '........aa',
    'bbbb...aa.',
    '......aa..',
    '.....aa...',
  ], { a: c[5], b: c[4], c: c[3] }, 3, 3);
  return fin(p, c[1]);
}
function hoe() {
  const p = C();
  p.line(3, 13, 11, 5, P.wood[4]); p.line(4, 13, 12, 5, P.wood[2]);
  p.rect(9, 2, 5, 3, P.metal[4]); p.rect(9, 4, 5, 1, P.metal[2]); p.rect(12, 2, 2, 5, P.metal[3]);
  return fin(p, P.metal[0]);
}
function can() {
  const p = C();
  p.rect(4, 6, 7, 7, P.blue[4]); p.rect(4, 11, 7, 2, P.blue[3]); p.rect(5, 6, 1, 5, P.blue[5]);
  p.line(11, 8, 14, 5, P.blue[3]); p.line(11, 9, 14, 6, P.blue[3]); p.ring(7.5, 5, 2.5, P.blue[2]);
  p.set(15, 6, P.water[5]); p.set(15, 8, P.water[4]);
  return fin(p, P.blue[1]);
}
function seed() {
  const p = C();
  p.rect(4, 5, 8, 9, P.parchment[4]); p.rect(4, 5, 8, 2, P.parchment[3]); p.rect(5, 7, 1, 6, P.parchment[5]);
  p.ellipse(8, 10, 2, 2, P.green[4]); p.set(8, 8, P.green[5]); p.line(8, 4, 10, 2, P.green[3]);
  return fin(p, P.parchment[0]);
}
function gear() {
  const p = C(); const m = P.metal;
  p.circle(7.5, 7.5, 5, m[4]);
  for (const [x, y] of [[7, 1], [7, 13], [1, 7], [13, 7], [3, 3], [11, 3], [3, 11], [11, 11]]) p.rect(x, y, 2, 2, m[3]);
  p.circle(7.5, 7.5, 2, m[1]); p.set(5, 4, m[5]); p.set(4, 5, m[5]);
  return fin(p, m[0]);
}
function play() { const p = C(); p.poly([[4, 2], [13, 8], [4, 14]], P.gold[4]); p.line(5, 4, 5, 11, P.gold[5]); return fin(p, P.gold[1]); }
function plus() { const p = C(); p.rect(6, 2, 4, 12, P.green[4]); p.rect(2, 6, 12, 4, P.green[4]); p.rect(7, 3, 1, 4, P.green[5]); return fin(p, P.green[1]); }
function minus() { const p = C(); p.rect(2, 6, 12, 4, P.red[4]); return fin(p, P.red[1]); }
function book() {
  const p = C();
  p.rect(2, 3, 6, 10, P.parchment[5]); p.rect(8, 3, 6, 10, P.parchment[4]); p.rect(7, 3, 2, 10, P.parchment[2]);
  for (const y of [5, 7, 9]) { p.rect(3, y, 4, 1, P.parchment[2]); p.rect(9, y, 4, 1, P.parchment[2]); }
  p.rect(2, 13, 12, 1, P.copper[3]);
  return fin(p, P.parchment[0]);
}
function scroll() {
  const p = C(); const c = P.parchment;
  p.rect(4, 3, 8, 10, c[4]); p.rect(3, 2, 10, 2, c[3]); p.rect(3, 12, 10, 2, c[3]);
  for (const y of [5, 7, 9]) p.rect(5, y, 6, 1, c[1]);
  return fin(p, c[0]);
}
function trash() {
  const p = C(); const m = P.stone;
  p.rect(4, 5, 8, 9, m[4]); p.rect(3, 3, 10, 2, m[5]); p.rect(6, 2, 4, 1, m[4]);
  for (const x of [5, 7, 9]) p.rect(x + 1, 6, 1, 7, m[2]);
  return fin(p, m[0]);
}
function copy() {
  const p = C(); const c = P.parchment;
  p.rect(2, 2, 8, 9, c[3]); p.rect(6, 5, 8, 9, c[5]); for (const y of [7, 9, 11]) p.rect(8, y, 4, 1, c[2]);
  return fin(p, c[0]);
}
function download() {
  const p = C(); const g = P.green;
  p.rect(6, 1, 4, 7, g[4]); p.poly([[3, 7], [13, 7], [8, 12]], g[4]); p.rect(2, 13, 12, 2, P.stone[4]);
  return fin(p, g[1]);
}
function upload() {
  const p = C(); const b = P.blue;
  p.rect(6, 6, 4, 6, b[4]); p.poly([[3, 7], [13, 7], [8, 2]], b[4]); p.rect(2, 13, 12, 2, P.stone[4]);
  return fin(p, b[1]);
}
function check() { const p = C(); rows(p, ['........aa', '.......aa.', '......aa..', 'aa...aa...', '.aa.aa....', '..aaa.....', '...a......'], { a: P.green[4] }, 3, 4); return fin(p, P.green[1]); }
function cross() { const p = C(); for (let i = 0; i < 9; i++) { p.rect(3 + i, 3 + i, 2, 2, P.red[4]); p.rect(11 - i, 3 + i, 2, 2, P.red[4]); } return fin(p, P.red[1]); }
function lock() {
  const p = C();
  p.ring(7.5, 5.5, 3, P.metal[3]); p.rect(3, 7, 10, 7, P.gold[3]); p.rect(4, 7, 8, 1, P.gold[5]); p.rect(7, 9, 2, 3, P.gold[1]);
  return fin(p, P.gold[0]);
}
function arrow(dir) {
  const p = C(); const c = P.parchment;
  p.poly([[5, 2], [11, 8], [5, 14]], c[5]); p.poly([[5, 8], [11, 8], [5, 14]], c[3]);
  const out = fin(p, c[0]);
  return dir === 'left' ? out.flipX() : out;
}
function star(empty) {
  const p = C(); const c = empty ? P.stone : P.gold;
  p.poly([[8, 1], [10, 6], [15, 6], [11, 9], [13, 14], [8, 11], [3, 14], [5, 9], [1, 6], [6, 6]], c[4]);
  p.poly([[8, 1], [8, 11], [3, 14], [5, 9], [1, 6], [6, 6]], c[5]);
  return fin(p, c[1]);
}
function sound() {
  const p = C(); const c = P.parchment;
  p.rect(2, 6, 3, 4, c[4]); p.poly([[4, 6], [9, 2], [9, 14], [4, 10]], c[5]);
  p.line(11, 5, 12, 7, c[4]); p.line(12, 8, 11, 10, c[4]); p.line(13, 3, 14, 6, c[3]); p.line(14, 9, 13, 12, c[3]);
  return fin(p, c[0]);
}
function music() {
  const p = C(); const c = P.purple;
  p.rect(6, 3, 2, 9, c[4]); p.rect(12, 2, 2, 8, c[4]); p.rect(6, 2, 8, 2, c[5]);
  p.ellipse(4.5, 12, 2, 1.6, c[4]); p.ellipse(10.5, 10.5, 2, 1.6, c[4]);
  return fin(p, c[1]);
}
function keyboard() {
  const p = C(); const s = P.stone;
  p.rect(1, 4, 14, 9, s[2]);
  for (let y = 0; y < 3; y++) for (let x = 0; x < 6; x++) p.rect(2 + x * 2 + (y & 1), 5 + y * 2, 1, 1, s[5]);
  p.rect(4, 11, 8, 1, s[5]);
  return fin(p, s[0]);
}
function touch() {
  const p = C();
  p.rect(4, 1, 8, 14, P.stone[2]); p.rect(5, 2, 6, 10, P.water[3]); p.rect(7, 13, 2, 1, P.stone[4]);
  p.ring(8, 7, 2, P.white);
  return fin(p, P.stone[0]);
}
function gamepad() {
  const p = C(); const s = P.cloth;
  p.ellipse(4.5, 8.5, 3.5, 3.5, s[3]); p.ellipse(11.5, 8.5, 3.5, 3.5, s[3]); p.rect(4, 5, 8, 7, s[3]);
  p.rect(3, 8, 3, 1, s[5]); p.rect(4, 7, 1, 3, s[5]); p.set(11, 7, P.red[4]); p.set(13, 9, P.green[4]);
  return fin(p, s[0]);
}
function globe() {
  const p = C(); const w = P.water, g = P.green;
  p.circle(7.5, 7.5, 6, w[4]);
  p.poly([[4, 4], [8, 3], [9, 6], [6, 8], [4, 7]], g[4]); p.poly([[9, 9], [12, 8], [12, 12], [9, 12]], g[4]);
  p.set(5, 3, w[5]); p.set(4, 4, w[5]);
  return fin(p, w[1]);
}
function eye() {
  const p = C();
  p.ellipse(7.5, 7.5, 6.5, 3.5, P.white); p.circle(7.5, 7.5, 2.5, P.blue[3]); p.circle(7.5, 7.5, 1, P.ink); p.set(8, 6, P.white);
  return fin(p, P.blue[1]);
}
function monitor() {
  const p = C();
  p.rect(1, 2, 14, 10, P.stone[2]); p.rect(2, 3, 12, 8, P.water[2]);
  p.poly([[2, 11], [6, 6], [9, 9], [11, 7], [14, 11]], P.green[3]); p.rect(11, 4, 2, 2, P.yellow[4]);
  p.rect(6, 12, 4, 2, P.stone[3]); p.rect(4, 14, 8, 1, P.stone[4]);
  return fin(p, P.stone[0]);
}
function fullscreen() {
  const p = C(); const c = P.parchment[5];
  for (const [x, y, fx, fy] of [[2, 2, 1, 1], [13, 2, -1, 1], [2, 13, 1, -1], [13, 13, -1, -1]]) { p.rect(Math.min(x, x + fx * 3), y, 4, 1, c); p.rect(x, Math.min(y, y + fy * 3), 1, 4, c); }
  return fin(p);
}
function vibrate() {
  const p = C();
  p.rect(5, 2, 6, 12, P.stone[3]); p.rect(6, 3, 4, 9, P.water[3]);
  for (const x of [2, 13]) { p.line(x, 4, x + (x < 8 ? 1 : -1), 6, P.yellow[4]); p.line(x + (x < 8 ? 1 : -1), 7, x, 9, P.yellow[4]); }
  return fin(p, P.stone[0]);
}
function home() {
  const p = C();
  p.poly([[1, 8], [8, 1], [15, 8]], P.red[3]); p.rect(3, 8, 10, 6, P.wood[4]); p.rect(7, 10, 3, 4, P.wood[1]); p.rect(4, 9, 2, 2, P.yellow[4]);
  return fin(p, P.wood[0]);
}
function clock() {
  const p = C();
  p.circle(7.5, 7.5, 6, P.parchment[5]); p.ring(7.5, 7.5, 6, P.gold[3]);
  p.line(8, 8, 8, 4, P.ink); p.line(8, 8, 11, 8, P.ink); p.set(8, 8, P.red[3]);
  return fin(p, P.gold[1]);
}
function lantern() {
  const p = C();
  p.rect(5, 4, 6, 8, P.yellow[4]); p.rect(6, 5, 4, 6, P.yellow[5]); p.rect(4, 3, 8, 1, P.metal[2]); p.rect(4, 12, 8, 2, P.metal[2]);
  p.ring(8, 2, 1.5, P.metal[3]); p.rect(5, 4, 1, 8, P.metal[2]); p.rect(10, 4, 1, 8, P.metal[2]);
  return fin(p, P.metal[0]);
}
function wind() {
  const p = C(); const c = P.snow;
  p.rect(2, 5, 9, 1, c[4]); p.rect(10, 3, 2, 2, c[4]); p.rect(2, 9, 11, 1, c[5]); p.rect(12, 10, 2, 2, c[5]); p.rect(4, 12, 6, 1, c[3]);
  return fin(p, c[1]);
}

function ore() {
  // grey rock chunk with bright mineral flecks
  const p = C(); const r = P.stone || P.metal;
  p.poly([[2, 10], [4, 5], [8, 3], [12, 5], [14, 10], [11, 13], [5, 13]], r[2]);
  p.poly([[4, 5], [8, 3], [12, 5], [9, 7], [5, 8]], r[3]); p.line(5, 5, 8, 3, r[4]);
  for (const [x, y] of [[6, 9], [9, 6], [11, 10], [7, 11]]) { p.set(x, y, P.copper[4]); p.set(x + 1, y, P.copper[5]); }
  return fin(p, r[0]);
}
function ingot() {
  const p = C(); const g = P.copper;
  p.poly([[2, 11], [5, 6], [14, 6], [12, 11]], g[3]); p.poly([[5, 6], [14, 6], [13, 8], [6, 8]], g[4]);
  p.line(6, 6, 13, 6, g[5]); p.rect(2, 11, 11, 2, g[2]);
  return fin(p, g[0]);
}
function food() {
  // round loaf
  const p = C(); const b = P.wood;
  p.ellipse(8, 9, 6, 4, b[3]); p.ellipse(8, 8, 5, 3, b[4]); p.line(5, 7, 6, 9, b[2]); p.line(8, 6, 9, 9, b[2]); p.line(11, 7, 11, 9, b[2]);
  return fin(p, b[0]);
}
// Item icon: atlas 'i:<id>' when the art exists, else a category glyph (kept separate in the cache,
// so the real icon wins as soon as it is baked).
const CAT_GLYPH = { ore: 'ore', bar: 'ingot', geode: 'gem', drop: 'gem', fossil: 'scroll', relic: 'star', crop: 'leaf', seed: 'seed', forage: 'leaf', animal: 'heart', food: 'food', material: 'bag', machine: 'gear', deco: 'star', quest: 'quest' };
export function itemIcon(id, scale = 2, cat = '') {
  return icon('i:' + id, scale) || icon(CAT_GLYPH[cat] || 'bag', scale);
}

const PAINTERS = {
  heart: () => heart('full'), heart_half: () => heart('half'), heart_empty: () => heart('empty'),
  stamina: bolt, coin, sun, day: sun, night: moon, cloud, rain, storm, snow, fog, wind,
  season_0: blossom, season_1: leafSummer, season_2: maple, season_3: flake,
  gem, save, cloud_ok: cloudOk, cloud_off: cloudOff, menu, map, journal, quest, bag,
  pickaxe, sword, hand, dodge, hoe, can, seed, leaf: leafSummer, settings: gear, gear,
  play, plus, minus, book, scroll, trash, copy, download, upload, check, cross, lock,
  arrow_left: () => arrow('left'), arrow_right: () => arrow('right'), star: () => star(false), star_empty: () => star(true),
  sound, music, keyboard, touch, gamepad, globe, eye, monitor, fullscreen, vibrate, home, clock, lantern,
  ore, ingot, food,
};
// Atlas sprite to prefer for a shell icon (ART icons agent), when it exists.
const ATLAS_ALIAS = { gear: 'ui:settings', hand: null, dodge: null, menu: null, play: null, book: null, scroll: null, copy: null, download: null, upload: null, eye: null, monitor: null, fullscreen: null, home: null };

function paintFallback(name) {
  const f = PAINTERS[name]; if (!f) return null;
  try { return f(); } catch (_) { return null; }
}
function toURL(pc, scale) {
  const src = pc.toCanvas(); const c = makeCanvas(src.width * scale, src.height * scale);
  const x = c.getContext('2d'); x.imageSmoothingEnabled = false; x.drawImage(src, 0, 0, c.width, c.height);
  return c.toDataURL();
}
// Returns a data URL for a shell icon. `name` may also be a full atlas name ('i:copper_ore', 't:pickaxe:2').
export function icon(name, scale = 2) {
  const key = name + '@' + scale; const hit = cache.get(key); if (hit) return hit;
  const A = G.atlas;
  let url = '';
  if (name.includes(':')) { if (A && A.has(name)) url = A.dataURL(name, scale); }
  else {
    const alias = name in ATLAS_ALIAS ? ATLAS_ALIAS[name] : 'ui:' + name;
    if (alias && A && A.has(alias)) url = A.dataURL(alias, scale);
    else { const pc = paintFallback(name); if (pc) url = toURL(pc, scale); }
  }
  if (url) cache.set(key, url);
  return url;
}
// <img> element for an icon (decorative by default).
export function iconImg(name, scale = 2, cls = 'ico') {
  const img = document.createElement('img'); img.className = cls; img.alt = ''; img.draggable = false;
  const u = icon(name, scale); if (u) img.src = u; else img.hidden = true;
  return img;
}
export const hasIcon = name => !!PAINTERS[name] || !!G.atlas?.has('ui:' + name);
export function clearIconCache() { cache.clear(); }
export { PAINTERS as ICON_PAINTERS };
