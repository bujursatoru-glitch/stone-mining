// Tiny original pixel font (5 px cap height, variable width) for in-world floating text
// (damage numbers, +items, coin gains, status words). Lower-case renders as small caps.
// bakeText(text, color) returns a cached canvas with a coloured outline and a lit top edge.
import { canvas, shades, rgb, hasCanvas } from './fx-common.js';

const G5 = {
  '0': ['.#.', '#.#', '#.#', '#.#', '.#.'], '1': ['.#', '##', '.#', '.#', '.#'], '2': ['##.', '..#', '.#.', '#..', '###'],
  '3': ['##.', '..#', '.#.', '..#', '##.'], '4': ['#.#', '#.#', '###', '..#', '..#'], '5': ['###', '#..', '##.', '..#', '##.'],
  '6': ['.##', '#..', '##.', '#.#', '.#.'], '7': ['###', '..#', '.#.', '.#.', '.#.'], '8': ['.#.', '#.#', '.#.', '#.#', '.#.'],
  '9': ['.#.', '#.#', '.##', '..#', '##.'],
  'A': ['.#.', '#.#', '###', '#.#', '#.#'], 'B': ['##.', '#.#', '##.', '#.#', '##.'], 'C': ['.##', '#..', '#..', '#..', '.##'],
  'D': ['##.', '#.#', '#.#', '#.#', '##.'], 'E': ['###', '#..', '##.', '#..', '###'], 'F': ['###', '#..', '##.', '#..', '#..'],
  'G': ['.##', '#..', '#.#', '#.#', '.##'], 'H': ['#.#', '#.#', '###', '#.#', '#.#'], 'I': ['###', '.#.', '.#.', '.#.', '###'],
  'J': ['..#', '..#', '..#', '#.#', '.#.'], 'K': ['#.#', '#.#', '##.', '#.#', '#.#'], 'L': ['#..', '#..', '#..', '#..', '###'],
  'M': ['#...#', '##.##', '#.#.#', '#...#', '#...#'], 'N': ['#..#', '##.#', '#.##', '#..#', '#..#'], 'O': ['.##.', '#..#', '#..#', '#..#', '.##.'],
  'P': ['##.', '#.#', '##.', '#..', '#..'], 'Q': ['.##.', '#..#', '#..#', '#.#.', '.#.#'], 'R': ['##.', '#.#', '##.', '#.#', '#.#'],
  'S': ['.##', '#..', '.#.', '..#', '##.'], 'T': ['###', '.#.', '.#.', '.#.', '.#.'], 'U': ['#.#', '#.#', '#.#', '#.#', '.##'],
  'V': ['#.#', '#.#', '#.#', '.#.', '.#.'], 'W': ['#...#', '#...#', '#.#.#', '##.##', '#...#'], 'X': ['#.#', '#.#', '.#.', '#.#', '#.#'],
  'Y': ['#.#', '#.#', '.#.', '.#.', '.#.'], 'Z': ['###', '..#', '.#.', '#..', '###'],
  '+': ['...', '.#.', '###', '.#.', '...'], '-': ['...', '...', '###', '...', '...'], '×': ['...', '#.#', '.#.', '#.#', '...'],
  '!': ['#', '#', '#', '.', '#'], '?': ['##.', '..#', '.#.', '...', '.#.'], '.': ['.', '.', '.', '.', '#'],
  ',': ['.', '.', '.', '#', '#'], ':': ['.', '#', '.', '#', '.'], '/': ['..#', '..#', '.#.', '#..', '#..'],
  '%': ['#.#', '..#', '.#.', '#..', '#.#'], '(': ['.#', '#.', '#.', '#.', '.#'], ')': ['#.', '.#', '.#', '.#', '#.'],
  "'": ['#', '#', '.', '.', '.'], '"': ['#.#', '#.#', '...', '...', '...'], '*': ['...', '#.#', '.#.', '#.#', '...'],
  '#': ['.#.#.', '#####', '.#.#.', '#####', '.#.#.'], '&': ['.#..', '#.#.', '.#.#', '#.#.', '.#.#'], '=': ['...', '###', '...', '###', '...'],
  '<': ['..#', '.#.', '#..', '.#.', '..#'], '>': ['#..', '.#.', '..#', '.#.', '#..'], '★': ['..#..', '#####', '.###.', '.#.#.', '#...#'],
  '♥': ['##.##', '#####', '#####', '.###.', '..#..'], '_': ['...', '...', '...', '...', '###'],
};
const ALIAS = { 'x': '×', '’': "'", '‘': "'", '“': '"', '”': '"', '–': '-', '—': '-' };
const H = 5, SPACE = 2, GAP = 1;

function glyph(ch) {
  if (ch === 'x' || ch === 'X') return G5['X'];
  const a = ALIAS[ch]; if (a && G5[a]) return G5[a];
  return G5[ch] || G5[ch.toUpperCase()] || G5[(ch.normalize ? ch.normalize('NFD')[0] : ch).toUpperCase()] || null;
}
export function measure(text) {
  let w = 0;
  for (const ch of String(text)) { if (ch === ' ') { w += SPACE + GAP; continue; } const g = glyph(ch); w += (g ? g[0].length : 3) + GAP; }
  return Math.max(0, w - GAP);
}

const cache = new Map();   // LRU of baked text canvases
// Returns { c: canvas, w, h } with 1px outline (canvas includes the outline border).
export function bakeText(text, color = '#fff8ee', outline) {
  text = String(text);
  const key = text + '\u0001' + color + '\u0001' + (outline || '');
  let e = cache.get(key);
  if (e) { cache.delete(key); cache.set(key, e); return e; }
  if (!hasCanvas()) return null;
  const tw = measure(text), w = tw + 2, h = H + 3;
  const c = canvas(Math.max(1, w), h); const x = c.getContext('2d');
  // mask of glyph pixels
  const mask = new Uint8Array(w * h);
  let cx = 1;
  for (const ch of text) {
    if (ch === ' ') { cx += SPACE + GAP; continue; }
    const g = glyph(ch); if (!g) { cx += 3 + GAP; continue; }
    for (let j = 0; j < H; j++) { const row = g[j]; for (let i = 0; i < row.length; i++) if (row[i] === '#') mask[(j + 1) * w + cx + i] = 1; }
    cx += g[0].length + GAP;
  }
  const S = shades(color); const ol = outline || S.outline;
  // outline (8-neighbour) + 1px drop shadow under it
  x.fillStyle = ol;
  for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
    if (mask[j * w + i]) continue;
    let n = false;
    for (let dy = -1; dy <= 1 && !n; dy++) for (let dx = -1; dx <= 1; dx++) { const xx = i + dx, yy = j + dy; if (xx >= 0 && yy >= 0 && xx < w && yy < h && mask[yy * w + xx]) { n = true; break; } }
    if (!n && j > 0 && mask[(j - 2) * w + i] && j - 2 >= 0) n = true;           // shadow below the outline
    if (n) x.fillRect(i, j, 1, 1);
  }
  // fill: lit top row, base body, slightly darker bottom row (hue-shifted)
  const [r, g, b] = rgb(color);
  for (let j = 0; j < h; j++) {
    const row = j - 1;
    x.fillStyle = row === 0 ? S.light : row === H - 1 ? `rgb(${Math.round(r * 0.86)},${Math.round(g * 0.82)},${Math.round(b * 0.9)})` : color;
    for (let i = 0; i < w; i++) if (mask[j * w + i]) x.fillRect(i, j, 1, 1);
  }
  e = { c, w, h };
  cache.set(key, e);
  if (cache.size > 64) cache.delete(cache.keys().next().value);
  return e;
}
