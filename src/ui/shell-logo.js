// Title logo. Uses the ART `ui:logo` sprite when it exists; otherwise paints an original
// pixel logo: chunky carved-stone letters (STONE / MINING) with a bevelled top face,
// a warm copper rim, and one glowing teal crystal vein running through every letter.
// paintLogo() -> PixelCanvas (1x). The vein glow can be animated by redrawing with t.
import { PixelCanvas } from '../art/pixel.js';
import { P } from '../art/palette.js';
import { hash2 } from '../core/rng.js';

const GL = {
  S: ['.######.', '##....##', '##......', '##......', '.######.', '......##', '......##', '##....##', '.######.'],
  T: ['########', '########', '...##...', '...##...', '...##...', '...##...', '...##...', '...##...', '...##...'],
  O: ['.######.', '##....##', '##....##', '##....##', '##....##', '##....##', '##....##', '##....##', '.######.'],
  N: ['##....##', '###...##', '####..##', '##.##.##', '##..####', '##...###', '##....##', '##....##', '##....##'],
  E: ['########', '##......', '##......', '##......', '#######.', '##......', '##......', '##......', '########'],
  M: ['##......##', '###....###', '####..####', '##.####.##', '##..##..##', '##......##', '##......##', '##......##', '##......##'],
  I: ['######', '..##..', '..##..', '..##..', '..##..', '..##..', '..##..', '..##..', '######'],
  G: ['.######.', '##....##', '##......', '##......', '##..####', '##....##', '##....##', '##....##', '.######.'],
};
const K = 2;            // glyph pixel -> logo pixels
const GAP = 3;          // letter spacing (logo px)
const DEPTH = 4;        // extrusion depth

function wordMask(word) {
  let w = 0; for (const ch of word) w += GL[ch][0].length * K + GAP; w -= GAP;
  const h = 9 * K; const m = new Uint8Array(w * h); let x0 = 0;
  for (const ch of word) {
    const g = GL[ch];
    for (let y = 0; y < 9; y++) for (let x = 0; x < g[0].length; x++) if (g[y][x] === '#') for (let j = 0; j < K; j++) for (let i = 0; i < K; i++) m[(y * K + j) * w + x0 + x * K + i] = 1;
    x0 += g[0].length * K + GAP;
  }
  return { m, w, h };
}

// Stone ramp (violet-grey, hue-shifted) and accents.
const ST = ['#2a2436', '#3e3650', '#57506a', '#757088', '#9b95aa', '#c7c0cf', '#ece6ea'];
const RIM = P.copper;
const VEIN = P.biolum;

export function paintLogo({ glow = 1 } = {}) {
  const top = wordMask('STONE'), bot = wordMask('MINING');
  const W = Math.max(top.w, bot.w) + 10, LH = top.h + DEPTH + 4, H = LH * 2 + 6;
  const p = new PixelCanvas(W, H);
  const lines = [{ ...top, ox: Math.floor((W - top.w) / 2), oy: 3 }, { ...bot, ox: Math.floor((W - bot.w) / 2), oy: 3 + LH + 3 }];
  const solid = new Uint8Array(W * H);    // letter face mask in canvas coords
  for (const L of lines) for (let y = 0; y < L.h; y++) for (let x = 0; x < L.w; x++) if (L.m[y * L.w + x]) solid[(L.oy + y) * W + L.ox + x] = 1;
  const S = (x, y) => x >= 0 && y >= 0 && x < W && y < H && solid[y * W + x] === 1;
  // 1) extrusion (darker stone below the face, shifted down-right)
  for (let d = DEPTH; d >= 1; d--) for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) if (S(x - (d > 2 ? 1 : 0), y - d) && !S(x, y)) p.set(x, y, d === 1 ? ST[1] : ST[0]);
  // 2) face: stone texture with top-left light
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    if (!S(x, y)) continue;
    const edgeT = !S(x, y - 1), edgeL = !S(x - 1, y), edgeB = !S(x, y + 1), edgeR = !S(x + 1, y);
    const n = hash2(x >> 1, y >> 1, 7);
    let c = n < .18 ? ST[3] : n > .86 ? ST[5] : ST[4];
    if (edgeT || edgeL) c = ST[6]; else if (edgeB || edgeR) c = ST[3];
    if (!edgeT && !edgeL && (hash2(x, y, 3) < .05)) c = ST[2];      // pits
    p.set(x, y, c);
  }
  // 3) cracks: short diagonal fissures inside the faces
  for (let i = 0; i < 26; i++) {
    let x = Math.floor(hash2(i, 1, 11) * W), y = Math.floor(hash2(i, 2, 11) * H);
    if (!S(x, y)) continue;
    const dx = hash2(i, 3, 11) < .5 ? 1 : -1;
    for (let k = 0; k < 4; k++) { if (S(x, y) && S(x, y - 1) && S(x - 1, y)) p.set(x, y, ST[2]); x += k % 2 ? dx : 0; y += 1; }
  }
  // 4) the vein: a meandering teal line across both words (glows)
  const veinPts = [];
  for (const L of lines) {
    let y = L.oy + Math.floor(L.h * .55);
    for (let x = L.ox - 2; x < L.ox + L.w + 2; x++) {
      const r = hash2(x, L.oy, 5);
      if (r < .22) y--; else if (r > .78) y++;
      y = Math.max(L.oy + 3, Math.min(L.oy + L.h - 3, y));
      if (S(x, y)) veinPts.push([x, y]);
    }
  }
  for (const [x, y] of veinPts) {
    p.set(x, y, VEIN[4]);
    if (S(x, y + 1)) p.set(x, y + 1, VEIN[2]);
    if (S(x, y - 1) && hash2(x, y, 9) < .4 * glow + .1) p.set(x, y - 1, VEIN[3]);
  }
  for (let i = 0; i < veinPts.length; i += 9) { const [x, y] = veinPts[i]; p.set(x, y, VEIN[5]); }
  // 5) coloured outline: copper rim around everything, then ink
  p.outline((x, y) => (S(x, y + 1) || S(x + 1, y)) ? RIM[3] : RIM[1]);
  p.outline(P.ink);
  // 6) sparkles on the vein
  for (let i = 0; i < veinPts.length; i += 23) { const [x, y] = veinPts[i]; p.set(x, y - 2, VEIN[5]); }
  p.vein = veinPts;
  return p;
}
export const LOGO_ASPECT = () => { const p = paintLogo(); return p.w / p.h; };
