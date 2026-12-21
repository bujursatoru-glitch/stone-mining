// Cinematic art (owner: SYS story): emote bubbles and the title-card ornament, painted with
// PixelCanvas and baked into the boot 'ui' atlas group.
//   cine:emote:<kind>:<f>   f 0 = pop-in (small), 1 = full      anchor: bottom-centre (tail tip)
//   cine:ornament           title card divider (UI, scaled 3x in DOM)
//   cine:sparkle:<f>        4-frame shard flicker used in the opening and discovery beats
import { registerBaker } from '../render/atlas.js';
import { PixelCanvas } from '../art/pixel.js';
import { P } from '../art/palette.js';

export const EMOTES = ['exclaim', 'question', 'heart', 'dots', 'note', 'sweat', 'anger', 'idea', 'spark'];

// Glyphs drawn inside the bubble (7x7, centred). Palette keys below.
const GLYPH = {
  exclaim: ['...r...', '..rrr..', '..rrr..', '...r...', '...r...', '.......', '...r...'],
  question: ['..bbb..', '.b...b.', '.....b.', '....b..', '...b...', '.......', '...b...'],
  heart: ['.......', '.hh.hh.', 'hHhhhhh', 'hhhhhhh', '.hhhhh.', '..hhh..', '...h...'],
  dots: ['.......', '.......', '.......', 'k.k.k..', '.......', '.......', '.......'],
  note: ['...nnnn', '...n..n', '...n..n', '...n..n', '.nnn.nn', 'nnnn.nn', '.nn....'],
  sweat: ['...w...', '..ww...', '.wwWw..', '.wwww..', '..ww...', '.......', '.......'],
  anger: ['.r...r.', 'rr...rr', '.......', '.......', '.......', 'rr...rr', '.r...r.'],
  idea: ['..yyy..', '.yYyyy.', '.yyyyy.', '..yyy..', '..mmm..', '..mmm..', '...m...'],
  spark: ['...y...', '...y...', '.y.Y.y.', 'yyYYYyy', '.y.Y.y.', '...y...', '...y...'],
};
const GPAL = {
  r: P.red[3], b: P.blue[3], h: P.red[3], H: P.red[5], k: P.cloth[1], n: P.purple[3], w: P.water[4], W: P.white,
  y: P.yellow[4], Y: P.white, m: P.metal[3],
};

function bubble(kind, full) {
  const W = 13, H = 14;
  const p = new PixelCanvas(W, H);
  if (!full) {
    // pop-in frame: compact round bubble with the glyph hinted
    p.ellipse(6, 6, 4, 4, P.white);
    p.rect(6, 10, 1, 2, P.white);
    p.outline(P.ink);
    p.set(5, 4, P.parchment[3]);
    return p;
  }
  // body: rounded rect 11x10 with soft shading, tail at bottom centre
  p.rect(2, 1, 9, 10, P.white); p.rect(1, 2, 11, 8, P.white);
  p.rect(5, 11, 3, 1, P.white); p.set(6, 12, P.white);
  // shading: bottom/right edge warm-grey, top-left highlight stays white
  p.hline(2, 10, 10, P.parchment[4]); p.vline(11, 3, 9, P.parchment[4]); p.set(10, 9, P.parchment[4]);
  p.outline(P.ink);
  const g = GLYPH[kind] || GLYPH.exclaim;
  p.stamp(g, GPAL, 3, 2);
  return p;
}

function ornament() {
  const W = 97, H = 9, c = 48;
  const p = new PixelCanvas(W, H);
  // tapered gold rule
  for (let x = 4; x < W - 4; x++) {
    const d = Math.abs(x - c);
    if (d < 6) continue;
    const thick = d < 22 ? 2 : d < 38 ? 1 : (x % 2 ? 1 : 0);
    if (!thick) continue;
    p.set(x, 4, d < 30 ? P.gold[4] : P.gold[3]);
    if (thick > 1) p.set(x, 5, P.gold[2]);
  }
  // end curls
  for (const s of [-1, 1]) {
    const ex = s < 0 ? 2 : W - 3;
    p.set(ex, 4, P.copper[4]); p.set(ex + s, 3, P.copper[4]); p.set(ex, 2, P.copper[3]); p.set(ex - s, 3, P.copper[3]);
    // small diamonds along the rule
    for (const off of [14, 26]) { const x = c + s * off; p.set(x, 3, P.gold[5]); p.set(x, 6, P.gold[2]); p.set(x - 1, 4, P.gold[4]); p.set(x + 1, 4, P.gold[4]); }
  }
  // central heartstone gem
  const gem = ['...o...', '..oRo..', '.oRrro.', 'oRrrrdo', '.orrdo.', '..odo..', '...o...'];
  p.stamp(gem, { o: P.ink, R: P.red[5], r: P.red[3], d: P.red[1] }, c - 3, 1);
  p.set(c - 1, 3, P.white);
  // flanking leaves
  for (const s of [-1, 1]) { p.set(c + s * 5, 3, P.green[4]); p.set(c + s * 6, 4, P.green[3]); p.set(c + s * 5, 5, P.green[2]); }
  return p;
}

function sparkle(f) {
  const p = new PixelCanvas(9, 9);
  const col = [P.red[4], P.red[5], P.white, P.red[5]][f];
  const len = [1, 3, 4, 2][f];
  for (let i = -len; i <= len; i++) { p.set(4 + i, 4, i === 0 ? P.white : col); p.set(4, 4 + i, i === 0 ? P.white : col); }
  if (f === 2) { p.set(3, 3, P.red[4]); p.set(5, 5, P.red[4]); p.set(5, 3, P.red[4]); p.set(3, 5, P.red[4]); }
  return p;
}

registerBaker('ui', A => {
  for (const k of EMOTES) {
    A.add(`cine:emote:${k}:0`, bubble(k, false), { ox: 6, oy: 13 });
    A.add(`cine:emote:${k}:1`, bubble(k, true), { ox: 6, oy: 13 });
  }
  A.add('cine:ornament', ornament(), { ox: 0, oy: 0 });
  for (let f = 0; f < 4; f++) A.add(`cine:sparkle:${f}`, sparkle(f), { ox: 4, oy: 4 });
});
