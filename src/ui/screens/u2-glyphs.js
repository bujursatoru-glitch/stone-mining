// Map glyphs (UI screens B): small inked pixel-art pictograms used on the local/world map, the lift
// and travel screens. 13x13 art px each, coloured fills + ink outline, cached as data URLs per scale.
// Pure painting (no DOM at import time). Owner: UI screens B.
import { PixelCanvas, makeCanvas } from '../../art/pixel.js';
import { P } from '../../art/palette.js';

const INK = '#2a1a14';
const S = 13;
const G_ = {
  shop(p) {           // coin pouch
    p.ellipse(6, 8, 4, 3, P.gold[3]); p.ellipse(5, 7, 2, 2, P.gold[4]); p.set(4, 6, P.gold[5]);
    p.rect(5, 3, 3, 2, P.gold[2]); p.hline(4, 8, 2, P.wood[3]); p.set(9, 1, P.wood[3]); p.set(10, 1, P.wood[4]);
    p.rect(6, 8, 2, 2, P.gold[5]); p.set(8, 10, P.gold[2]); p.hline(4, 9, 11, P.gold[2]);
  },
  forge(p) {          // anvil
    p.rect(2, 4, 9, 2, P.metal[3]); p.hline(2, 10, 4, P.metal[5]); p.set(1, 4, P.metal[4]); p.set(0, 4, P.metal[3]);
    p.rect(5, 6, 3, 2, P.metal[2]); p.rect(3, 8, 7, 2, P.metal[2]); p.hline(3, 9, 8, P.metal[3]);
    p.set(9, 2, P.ember[5]); p.set(10, 1, P.ember[6]); p.set(7, 2, P.ember[4]);
  },
  museum(p) {
    p.poly([[1, 4], [6, 0], [11, 4]], P.stone[5]); p.hline(1, 11, 4, P.stone[4]); p.set(6, 2, P.gold[4]);
    for (const x of [2, 5, 7, 10]) { p.vline(x, 5, 9, P.stone[6] || P.stone[5]); }
    for (const x of [2, 5, 7, 10]) p.set(x, 9, P.stone[4]);
    p.rect(1, 10, 11, 2, P.stone[4]); p.hline(1, 11, 10, P.stone[5]);
  },
  board(p) {
    p.rect(5, 8, 1, 4, P.wood[2]); p.rect(7, 8, 1, 4, P.wood[2]);
    p.rect(1, 1, 11, 7, P.wood[4]); p.hline(1, 11, 1, P.wood[5]);
    p.rect(2, 2, 4, 4, P.parchment[5]); p.rect(7, 3, 4, 4, P.parchment[4]); p.set(3, 2, P.red[4]); p.set(8, 3, P.blue[4]);
    p.hline(3, 4, 4, P.parchment[2]); p.hline(8, 9, 5, P.parchment[2]);
  },
  cart(p) {
    p.ellipse(6, 3, 4, 2, P.stone[4]); p.set(4, 2, P.gold[4]); p.set(7, 2, P.copper[4]); p.set(6, 1, P.stone[5]);
    p.poly([[1, 4], [11, 4], [10, 8], [2, 8]], P.wood[3]); p.hline(1, 11, 4, P.wood[5]); p.hline(2, 10, 6, P.wood[2]);
    p.circle(3, 9, 1.6, P.metal[2]); p.circle(9, 9, 1.6, P.metal[2]); p.set(3, 9, P.metal[4]); p.set(9, 9, P.metal[4]);
    p.hline(0, 12, 11, P.metal[3]);
  },
  mine(p) {
    p.rect(3, 3, 7, 8, P.cave[0]); p.rect(4, 4, 5, 2, P.cave[1]);
    p.rect(1, 1, 11, 2, P.wood[4]); p.hline(1, 11, 1, P.wood[5]); p.rect(2, 3, 2, 9, P.wood[3]); p.rect(9, 3, 2, 9, P.wood[3]);
    p.vline(2, 3, 11, P.wood[4]); p.hline(4, 8, 10, P.metal[3]); p.set(5, 11, P.wood[2]); p.set(7, 11, P.wood[2]);
    p.set(6, 6, P.gold[4]); p.set(5, 7, P.gold[3]);
  },
  lift(p) {
    p.vline(6, 0, 2, P.metal[3]);
    p.rect(2, 3, 9, 9, P.cave[1]); p.frame(2, 3, 9, 9, P.metal[3]); p.hline(2, 10, 3, P.metal[5]);
    for (const x of [4, 6, 8]) p.vline(x, 4, 10, P.metal[2]);
    p.hline(3, 9, 7, P.metal[4]); p.set(6, 1, P.gold[4]);
  },
  ladder_down(p) {
    p.vline(2, 0, 12, P.wood[4]); p.vline(5, 0, 12, P.wood[4]); for (let y = 1; y < 12; y += 3) p.hline(2, 5, y, P.wood[3]);
    p.rect(9, 1, 1, 7, P.gold[4]); p.poly([[7, 7], [12, 7], [9.5, 11]], P.gold[4]); p.set(9, 2, P.gold[5]);
  },
  ladder_up(p) {
    p.vline(2, 0, 12, P.wood[4]); p.vline(5, 0, 12, P.wood[4]); for (let y = 1; y < 12; y += 3) p.hline(2, 5, y, P.wood[3]);
    p.rect(9, 5, 1, 7, P.vein ? P.biolum[4] : P.biolum[4]); p.poly([[7, 5], [12, 5], [9.5, 1]], P.biolum[4]); p.set(9, 6, P.biolum[5]);
  },
  chest(p) {
    p.rect(1, 5, 11, 6, P.wood[3]); p.rect(1, 2, 11, 3, P.wood[4]); p.hline(1, 11, 2, P.wood[5]);
    p.vline(3, 2, 10, P.metal[3]); p.vline(9, 2, 10, P.metal[3]); p.hline(1, 11, 5, P.wood[1]);
    p.rect(5, 4, 3, 3, P.gold[4]); p.set(6, 5, P.gold[1]);
  },
  home(p) {
    p.poly([[0, 6], [6, 0], [12, 6]], P.red[3]); p.line(1, 5, 6, 0, P.red[4]); p.hline(0, 12, 6, P.red[2]);
    p.rect(2, 7, 9, 5, P.parchment[4]); p.rect(5, 8, 3, 4, P.wood[3]); p.set(7, 10, P.gold[4]); p.rect(8, 8, 2, 2, P.blue[4]); p.set(3, 8, P.blue[4]); p.set(3, 9, P.blue[4]);
  },
  house(p) {
    p.poly([[1, 6], [6, 1], [11, 6]], P.blue[3]); p.line(2, 5, 6, 1, P.blue[4]); p.hline(1, 11, 6, P.blue[2]);
    p.rect(2, 7, 9, 5, P.parchment[5]); p.rect(5, 8, 3, 4, P.wood[2]); p.rect(8, 8, 2, 2, P.yellow[4]);
  },
  furnace(p) {
    p.rect(2, 2, 9, 10, P.stone[3]); p.hline(2, 10, 2, P.stone[5]); p.rect(4, 0, 2, 2, P.stone[2]);
    p.rect(4, 6, 5, 4, P.ember[3]); p.rect(5, 7, 3, 3, P.ember[5]); p.set(6, 8, P.ember[6] || P.yellow[5]);
    p.hline(2, 10, 11, P.stone[2]);
  },
  workshop(p) {     // hammer over a plank
    p.line(2, 10, 8, 4, P.wood[4]); p.line(3, 10, 9, 4, P.wood[3]);
    p.poly([[6, 1], [10, 0], [12, 4], [8, 5]], P.metal[3]); p.line(7, 1, 10, 0, P.metal[5]);
    p.rect(0, 11, 13, 2, P.wood[3]); p.hline(0, 12, 11, P.wood[5]);
  },
  kitchen(p) {      // pot
    p.ellipse(6, 7, 5, 4, P.metal[2]); p.hline(1, 11, 4, P.metal[4]); p.rect(2, 5, 9, 2, P.metal[3]);
    p.set(0, 5, P.metal[3]); p.set(12, 5, P.metal[3]); p.set(4, 1, P.cloth[5]); p.set(6, 0, P.cloth[5]); p.set(8, 1, P.cloth[5]); p.set(5, 2, P.cloth[4]); p.set(7, 2, P.cloth[4]);
  },
  bin(p) {
    p.rect(1, 4, 11, 8, P.wood[4]); p.rect(0, 2, 13, 3, P.wood[3]); p.hline(0, 12, 2, P.wood[5]);
    p.line(2, 5, 10, 11, P.wood[2]); p.line(10, 5, 2, 11, P.wood[2]); p.set(6, 3, P.gold[4]);
  },
  greenhouse(p) {
    p.poly([[1, 5], [6, 1], [11, 5]], P.ice[4]); p.rect(1, 5, 11, 7, P.ice[3]); p.frame(1, 5, 11, 7, P.metal[4]); p.vline(6, 1, 11, P.metal[4]);
    p.set(3, 9, P.green[4]); p.set(4, 8, P.green[5]); p.set(8, 9, P.green[4]); p.set(9, 8, P.green[5]); p.hline(2, 10, 10, P.earth[3]);
  },
  hen(p) {
    p.ellipse(6, 8, 5, 3.5, P.cloth[5]); p.ellipse(4, 5, 2.5, 2.5, P.cloth[5]); p.rect(9, 5, 3, 3, P.cloth[4]); p.set(11, 4, P.cloth[5]);
    p.set(3, 2, P.red[4]); p.set(4, 2, P.red[4]); p.set(4, 1, P.red[5]); p.set(3, 7, P.red[4]); p.set(1, 5, P.yellow[4]); p.set(0, 5, P.yellow[3]); p.set(3, 4, P.ink);
    p.line(5, 8, 8, 9, P.cloth[3]); p.set(5, 12, P.yellow[3]); p.set(7, 12, P.yellow[3]);
  },
  barn(p) {
    p.poly([[0, 5], [3, 1], [9, 1], [12, 5]], P.red[2]); p.line(1, 4, 3, 1, P.red[4]); p.hline(3, 9, 1, P.red[4]);
    p.rect(1, 5, 11, 7, P.red[3]); p.rect(4, 7, 5, 5, P.parchment[5]); p.line(4, 7, 8, 11, P.red[3]); p.line(8, 7, 4, 11, P.red[3]); p.rect(5, 3, 3, 2, P.parchment[5]);
  },
  animal(p) {       // paw print
    p.ellipse(6, 8, 3, 2.5, P.wood[4]); p.set(5, 7, P.wood[5]);
    p.circle(2, 4, 1.2, P.wood[4]); p.circle(5, 2, 1.2, P.wood[4]); p.circle(8, 2, 1.2, P.wood[4]); p.circle(11, 4, 1.2, P.wood[4]);
  },
  star(p) {
    p.poly([[6, 0], [8, 4], [12, 5], [9, 8], [10, 12], [6, 10], [2, 12], [3, 8], [0, 5], [4, 4]], P.gold[4]);
    p.poly([[6, 2], [7, 5], [5, 5]], P.gold[5]); p.set(6, 6, P.white);
  },
  mail(p) {
    p.rect(1, 3, 11, 8, P.parchment[5]); p.line(1, 3, 6, 7, P.parchment[2]); p.line(11, 3, 6, 7, P.parchment[2]);
    p.rect(5, 6, 3, 2, P.red[3]); p.set(6, 6, P.red[5]);
  },
  bridge(p) {
    p.hline(0, 12, 5, P.wood[5]); for (let x = 0; x <= 12; x += 2) p.vline(x, 5, 7, P.wood[3]);
    p.hline(0, 12, 8, P.wood[2]); p.vline(1, 2, 11, P.wood[4]); p.vline(11, 2, 11, P.wood[4]); p.line(1, 2, 6, 4, P.cloth[4]); p.line(11, 2, 6, 4, P.cloth[4]);
    p.hline(2, 10, 11, P.water[4]); p.hline(3, 9, 12, P.water[3]);
  },
  well(p) {
    p.poly([[1, 4], [6, 0], [11, 4]], P.red[3]); p.vline(2, 4, 8, P.wood[3]); p.vline(10, 4, 8, P.wood[3]);
    p.rect(1, 8, 11, 4, P.stone[4]); p.hline(1, 11, 8, P.stone[5]); p.rect(3, 9, 7, 1, P.water[3]); p.vline(6, 4, 7, P.metal[3]);
  },
  exit(p) {        // arrow pointing right (rotate in CSS for other edges)
    p.rect(1, 5, 6, 3, P.parchment[5]); p.poly([[6, 1], [12, 6.5], [6, 12]], P.parchment[5]); p.line(7, 3, 10, 6, P.white);
  },
  quest(p) {
    p.poly([[6, 0], [12, 6], [6, 12], [0, 6]], P.gold[4]); p.poly([[6, 1], [11, 6], [6, 6]], P.gold[5]);
    p.rect(5, 3, 3, 5, P.ink); p.rect(5, 9, 3, 2, P.ink);
  },
  npc(p) {         // villager bust
    p.ellipse(6, 11, 5, 3, P.blue[3]); p.circle(6, 5, 3.4, P.skin[4]); p.rect(3, 1, 7, 3, P.wood[2]); p.set(3, 4, P.wood[2]); p.set(9, 4, P.wood[2]);
    p.set(5, 5, P.ink); p.set(7, 5, P.ink); p.set(5, 4, P.white);
  },
  gate(p) {
    p.rect(1, 2, 11, 10, P.stone[3]); p.rect(3, 4, 7, 8, P.cosmic[1]); p.poly([[3, 4], [6, 1.5], [9, 4]], P.stone[3]);
    p.set(6, 7, P.red[4]); p.set(6, 8, P.red[5]); p.hline(1, 11, 2, P.stone[5]);
  },
  pin(p) {         // map pin (player)
    p.ellipse(6, 5, 4.5, 4.5, P.biolum[4]); p.poly([[2, 7], [10, 7], [6, 12]], P.biolum[4]); p.circle(6, 5, 1.8, P.white); p.set(4, 3, P.biolum[5]);
  },
};
export const GLYPHS = Object.keys(G_);
const cache = new Map();
function paint(name) {
  const f = G_[name] || G_.star; const p = new PixelCanvas(S + 2, S + 2);
  const q = new PixelCanvas(S, S); f(q); p.draw(q, 1, 1); p.outline(INK); return p;
}
// Canvas of a glyph at art scale (15x15 including the outline)
export function glyphCanvas(name) {
  const k = 'c:' + name; let c = cache.get(k); if (c) return c;
  c = paint(name).toCanvas(); cache.set(k, c); return c;
}
export function glyphURL(name, scale = 2) {
  const k = name + '@' + scale; let u = cache.get(k); if (u) return u;
  const src = glyphCanvas(name); const c = makeCanvas(src.width * scale, src.height * scale);
  const x = c.getContext('2d'); x.imageSmoothingEnabled = false; x.drawImage(src, 0, 0, c.width, c.height);
  u = c.toDataURL(); cache.set(k, u); return u;
}
export function glyphImg(name, scale = 2, cls = 'ico glyph') {
  const el = document.createElement('img'); el.className = cls; el.alt = ''; el.draggable = false; el.src = glyphURL(name, scale); return el;
}
