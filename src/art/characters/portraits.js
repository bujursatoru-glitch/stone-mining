// Dialogue portraits: 48x48 anime busts, 6 expressions per character.
// Sprites: por:<npcId>:<neutral|happy|sad|surprised|angry|worried> (top-left anchor)
//          por:player:<expr> baked from the save look (bakePlayerPortraits).
// Painted with the same material/cel-shading rig as the sprites, with rim light,
// hair clumps + angel-ring highlight, layered anime eyes and per-expression brows/mouth.
import { registerBaker, atlas } from '../../render/atlas.js';
import { Rig } from './canvas.js';
import { M, INK, WHITE, ramp } from './palettes.js';
import { npcSpec, resolveLook, NPC_ART_IDS, lookKey } from './looks.js';
import { mix, pack as packC } from '../color.js';

let portraitKey = '';
export const EXPRESSIONS = ['neutral', 'happy', 'sad', 'surprised', 'angry', 'worried'];
const rig = new Rig(48, 48, 0, 0);
const CX = 24;

function ellClip(id, cx, cy, rx, ry, y0, y1) {
  for (let y = Math.max(y0, Math.floor(cy - ry - 1)); y <= Math.min(y1, Math.ceil(cy + ry + 1)); y++) for (let x = Math.floor(cx - rx - 1); x <= Math.ceil(cx + rx + 1); x++) {
    const dx = (x - cx) / (rx + 0.5), dy = (y - cy) / (ry + 0.5); if (dx * dx + dy * dy <= 1) rig.set(id, x, y);
  }
}
const tri = (id, a, b, c) => rig.poly(id, [a, b, c]);

// ---------------- hair (portrait scale) ----------------
// clumps: [xl, xr, tipX, tipY] hanging from the hairline (y=11)
const PH = {
  short: { clumps: [[11, 18, 12, 24], [15, 22, 18, 21], [20, 27, 23, 22], [24, 31, 28, 20], [28, 34, 31, 22], [32, 38, 36, 25]], side: 28, tufts: [[20, 4, 22, 0, 24, 4], [25, 4, 28, 1, 29, 5]], back: 'nape' },
  spiky: { clumps: [[11, 17, 11, 25], [14, 21, 17, 22], [18, 24, 21, 24], [22, 28, 25, 20], [26, 32, 30, 23], [30, 36, 34, 21], [33, 38, 37, 26]], side: 27, tufts: [[9, 16, 3, 9, 13, 8], [11, 10, 8, 1, 20, 6], [16, 6, 19, -2, 27, 5], [23, 5, 32, 0, 32, 8], [29, 7, 41, 4, 37, 13], [35, 11, 45, 11, 38, 18]], spikySide: true, back: 'nape' },
  bob: { clumps: [[11, 17, 12, 21], [15, 21, 17, 20], [19, 25, 22, 20], [23, 29, 26, 20], [27, 33, 31, 20], [31, 37, 36, 21]], side: 34, wide: true, back: 'bob' },
  ponytail: { clumps: [[11, 18, 12, 25], [15, 23, 17, 21], [20, 28, 22, 19], [26, 33, 30, 21], [31, 37, 35, 24]], side: 30, back: 'pony' },
  long: { clumps: [[12, 24, 13, 22], [17, 24, 19, 19], [24, 31, 29, 19], [24, 36, 35, 22]], side: 46, back: 'long', part: true },
  twintails: { clumps: [[11, 17, 12, 21], [15, 21, 18, 21], [19, 25, 22, 20], [23, 29, 26, 20], [27, 33, 30, 21], [31, 37, 36, 21]], side: 29, back: 'twin' },
  braid: { clumps: [[11, 19, 12, 24], [16, 24, 18, 21], [21, 29, 25, 20], [26, 33, 31, 21], [31, 37, 35, 23]], side: 29, back: 'braid' },
  bun: { clumps: [[12, 19, 13, 21], [17, 24, 19, 18], [23, 30, 27, 18], [28, 36, 34, 20]], side: 27, back: 'bun' },
  tied: { clumps: [[11, 18, 12, 22], [16, 23, 19, 19], [21, 28, 24, 19], [26, 33, 30, 19], [31, 37, 35, 22]], side: 27, back: 'low' },
  bald: { clumps: [], side: 0, back: 'bald', bald: true },
};

function backHair(spec, st, id) {
  const b = st.back;
  if (b === 'bob') { rig.ellipse(id, CX, 20, 15.5, 14); rig.poly(id, [[9, 20], [39, 20], [40, 31], [38, 35], [33, 34], [15, 34], [10, 35], [8, 31]]); }
  else if (b === 'long') { rig.ellipse(id, CX, 20, 15.5, 14); rig.poly(id, [[9, 20], [39, 20], [43, 48], [5, 48]]); }
  else if (b === 'pony') { rig.ellipse(id, CX, 19, 14, 13); rig.poly(id, [[33, 8], [40, 10], [43, 22], [42, 34], [39, 42], [36, 34], [37, 20]]); }
  else if (b === 'twin') {
    rig.ellipse(id, CX, 19, 14, 13);
    // tails: separate shading group so they read as gathered bunches, not ears
    const t = rig.def(spec.hair, { shape: 'tail', sh: [1, 1], edge: 'd', rim: true });
    for (const s of [1, -1]) {
      const X = x => s > 0 ? x : 48 - x;
      rig.poly(t, [[X(9), 7], [X(5), 9], [X(2), 18], [X(2), 31], [X(4), 41], [X(7), 46], [X(8), 38], [X(10), 27], [X(11), 15]].map(p => s > 0 ? p : [p[0] - 1, p[1]]));
    }
  } else if (b === 'braid') { rig.ellipse(id, CX, 19, 14, 13); }
  else if (b === 'bun') { rig.ellipse(id, CX, 19, 13.5, 13); }
  else if (b === 'low') { rig.ellipse(id, CX, 19, 13.5, 13); rig.poly(id, [[33, 26], [37, 27], [39, 36], [36, 34]]); }
  else if (b === 'nape') { rig.ellipse(id, CX, 19, 13.5, 13); rig.rect(id, 13, 24, 22, 8); }
}

function frontHair(spec, st, id) {
  if (st.bald) return;
  // cap above the hairline
  ellClip(id, CX, 17, 13.8, 13, -5, 12);
  if (st.wide) ellClip(id, CX, 18, 15, 13.5, -5, 14);
  if (st.tufts) for (const t of st.tufts) tri(id, [t[0], t[1]], [t[2], t[3]], [t[4], t[5]]);
  for (const c of st.clumps) tri(id, [c[0], 10], [c[1], 10], [c[2], c[3]]);
  // side locks framing the face
  const sd = st.side;
  if (sd) {
    const w = st.wide ? 5 : 4;
    rig.poly(id, [[10, 11], [10 + w + 1, 12], [12 + (st.wide ? 1 : 0), Math.min(sd, 40)], [9, Math.min(sd, 40) - 3]]);
    rig.poly(id, [[38, 11], [37 - w, 12], [36 - (st.wide ? 1 : 0), Math.min(sd, 40)], [39, Math.min(sd, 40) - 3]]);
    if (st.spikySide) { tri(id, [10, 14], [6, 18], [10, 20]); tri(id, [38, 15], [42, 19], [38, 21]); }
    if (sd > 40) { rig.poly(id, [[9, 30], [13, 30], [14, 46], [8, 44]]); rig.poly(id, [[39, 30], [35, 30], [34, 46], [40, 44]]); }
  }
  if (st.back === 'twin' || st.back === 'pony') {
    const tie = rig.def(spec.accent, { shape: 'tie', sh: [1, 1], edge: 'd', rim: true });
    if (st.back === 'twin') { rig.ellipse(tie, 8, 9, 2, 1.5); rig.ellipse(tie, 40, 9, 2, 1.5); }
    else rig.ellipse(tie, 38, 10, 1.6, 2);
  }
  if (st.back === 'braid') {
    // braid over the right shoulder (viewer's left)
    for (let i = 0; i < 6; i++) rig.ellipse(id, 12 - (i > 3 ? 1 : 0), 28 + i * 3.2, 2.6, 1.9);
  }
  if (st.back === 'bun') { const b = rig.def(spec.hair, { shape: 'bun', sh: [1, 1], edge: 'd', rim: true }); rig.ellipse(b, CX, 2.5, 5.5, 4); }
}

// ---------------- outfit (bust) ----------------
function bust(spec) {
  const shirt = rig.def(spec.coat || spec.shirt, { shape: 'body', sh: [1, 0], edge: 'd', recv: { head: 1, hair: 1, beard: 1 } });
  rig.poly(shirt, [[5, 48], [8, 41], [15, 37], [33, 37], [40, 41], [43, 48]]);
  if (spec.coat) {
    // inner shirt V between lapels
    const inner = rig.def(spec.shirt, { shape: 'inner', sh: [1, 0], edge: 'd', recv: { head: 1 } });
    rig.poly(inner, [[18, 37], [30, 37], [26, 48], [22, 48]]);
    const lap = rig.def(spec.trim || spec.coat, { shape: 'lapel', sh: [1, 1], edge: 'd', rim: true });
    rig.poly(lap, [[17, 37], [20, 37], [23, 46], [21, 47]]); rig.poly(lap, [[31, 37], [28, 37], [25, 46], [27, 47]]);
  }
  if (spec.vest) { const v = rig.def(spec.vest, { shape: 'vest', sh: [1, 0], edge: 'd' }); rig.poly(v, [[8, 42], [15, 38], [20, 38], [22, 48], [6, 48]]); rig.poly(v, [[40, 42], [33, 38], [28, 38], [26, 48], [42, 48]]); }
  if (spec.apron) { const a = rig.def(spec.apron, { shape: 'apron', sh: [1, 1], edge: 'd' }); rig.rect(a, 16, 42, 16, 6); rig.line(a, 17, 38, 17, 42, 2); rig.line(a, 30, 38, 30, 42, 2); }
  if (spec.hood) { const h = rig.def(spec.shirt, { shape: 'hood', sh: [1, 1], edge: 'd', rim: true }); rig.poly(h, [[11, 40], [16, 34], [32, 34], [37, 40], [30, 42], [18, 42]]); }
  if (spec.strap) { const s = rig.def(spec.strap, { shape: 'strap', sh: null, edge: 'd' }); rig.line(s, 13, 39, 33, 48, 2); }
  if (spec.scarf) {
    const sc = rig.def(spec.accent, { shape: 'scarf', sh: [1, 1], edge: 'd', rim: true });
    rig.poly(sc, [[15, 35], [33, 35], [35, 39], [24, 42], [13, 39]]);
    rig.poly(sc, [[14, 38], [19, 39], [17, 47], [12, 46]]);
  }
  if (spec.collar === 'high' && !spec.coat) { const c = rig.def(spec.shirt, { shape: 'collar', sh: [1, 1], edge: 'd', rim: true }); rig.rect(c, 18, 35, 12, 4); }
}

// ---------------- face ----------------
function head(spec) {
  const ear = rig.def(spec.skin, { shape: 'ear', sh: [1, 1], edge: 's' });
  rig.ellipse(ear, 11.5, 23.5, 1.6, 2.6); rig.ellipse(ear, 36.5, 23.5, 1.6, 2.6);
  const neck = rig.def(spec.skin, { shape: 'neck', sh: [1, 0], edge: 's', recv: { head: 2, hair: 1 } });
  rig.rect(neck, 20, 30, 8, 9);
  const f = rig.def(spec.skin, { shape: 'head', sh: [1, 1], edge: 's', recv: { hair: 2, hat: 2 } });
  rig.ellipse(f, CX, 19, 12, 12);
  rig.poly(f, [[12, 21], [36, 21], [33, 29], [28, 34], [20, 34], [15, 29]]);
  return f;
}

function eye(x0, y0, side, ex, spec) {
  // x0 = left column of a 6x7 eye box; side -1 = viewer-left eye
  const er = spec.eye; const lash = mix(er.dark, INK, 0.6); const sk = spec.skin;
  const d = (x, y, c) => rig.dot(x, y, c);
  const outer = side < 0 ? x0 : x0 + 5, inner = side < 0 ? x0 + 5 : x0;
  if (ex === 'happy') {
    // closed smiling arcs ^ ^
    for (const [dx, dy] of [[0, 4], [1, 3], [2, 2], [3, 2], [4, 3], [5, 4]]) d(x0 + dx, y0 + dy, lash);
    for (const [dx, dy] of [[1, 2], [4, 2]]) d(x0 + dx, y0 + dy, lash);
    d(outer + (side < 0 ? -1 : 1), y0 + 4, lash);
    return;
  }
  let top = 0, bot = 6; if (ex === 'angry' || ex === 'sad') top = 2; if (ex === 'worried') top = 1; if (ex === 'surprised') top = -1;
  // sclera
  for (let y = y0 + top + 1; y < y0 + bot; y++) for (let x = x0; x <= x0 + 5; x++) d(x, y, '#fbf6f2');
  // iris (4 wide) with vertical gradient
  const ix = ex === 'surprised' ? x0 + 2 : x0 + 1, iw = ex === 'surprised' ? 2 : 4;
  for (let y = y0 + top + 1; y < y0 + bot; y++) for (let x = ix; x < ix + iw; x++) {
    const k = (y - y0 - top) / (bot - top); d(x, y, k < 0.4 ? er.dark : k < 0.75 ? er.base : er.light);
  }
  // pupil + highlights
  if (ex !== 'surprised') { d(x0 + 2, y0 + 3, mix(er.dark, INK, 0.5)); d(x0 + 3, y0 + 3, mix(er.dark, INK, 0.5)); d(x0 + 2, y0 + 4, mix(er.dark, INK, 0.3)); d(x0 + 3, y0 + 4, mix(er.dark, INK, 0.3)); }
  d(x0 + 1, y0 + top + 1, WHITE); d(x0 + 1, y0 + top + 2, WHITE); if (iw === 4) d(x0 + 4, y0 + bot - 2, '#ffffff');
  // upper lash line (thick), lid shape per expression
  for (let x = x0 - (side < 0 ? 1 : 0); x <= x0 + 5 + (side > 0 ? 1 : 0); x++) {
    let y = y0 + top;
    if (ex === 'angry') y += (side < 0 ? (x - x0) >= 3 ? 1 : 0 : (x - x0) <= 2 ? 1 : 0);
    if (ex === 'sad' || ex === 'worried') y += (side < 0 ? (x - x0) <= 1 ? 1 : 0 : (x - x0) >= 4 ? 1 : 0);
    d(x, y, lash); if (x !== outer + (side < 0 ? -1 : 1)) d(x, y - 0, lash);
  }
  d(outer + (side < 0 ? -1 : 1), y0 + top - 1, lash);            // lash flick
  if (spec.lash) { d(outer + (side < 0 ? -2 : 2), y0 + top - 1, lash); d(outer, y0 + top + 1, lash); }
  // lid crease + lower lash
  if (ex !== 'neutral') for (let x = x0 + 1; x <= x0 + 4; x++) d(x, y0 + top - 1 - (ex === 'surprised' ? 1 : 0), sk.s);
  for (let x = x0 + 1; x <= x0 + 4; x++) d(x, y0 + bot, sk.d);
  d(outer, y0 + bot - 1, sk.d);
}

function brows(ex, spec) {
  const c = spec.hair.d; const hat = rig.shapeId('hat'), band = rig.shapeId('band');
  const d = (x, y) => { const s = rig.shapeAt(x, y); if (s !== hat && s !== band) rig.dot(x, y, c); };
  const L = { neutral: [[14, 15], [15, 14], [16, 14], [17, 14], [18, 15]], happy: [[14, 15], [15, 13], [16, 13], [17, 13], [18, 14]],
    sad: [[14, 15], [15, 15], [16, 14], [17, 13], [18, 13]], surprised: [[14, 13], [15, 12], [16, 12], [17, 12], [18, 13]],
    angry: [[14, 13], [15, 14], [16, 14], [17, 15], [18, 16]], worried: [[14, 15], [15, 14], [16, 14], [17, 13], [18, 12]] }[ex];
  for (const [x, y] of L) { d(x, y); d(x + 1, y); d(47 - x, y); d(46 - x, y); }
}

function mouth(ex, spec) {
  const sk = spec.skin; const lip = mix(sk.o, '#8a2a3a', 0.4); const inside = '#7a2232', tongue = '#e0707a';
  const d = (x, y, c) => rig.dot(x, y, c);
  const y = 29;
  switch (ex) {
    case 'happy':
      for (let x = 21; x <= 27; x++) d(x, y, lip);
      for (let x = 22; x <= 26; x++) d(x, y + 1, inside); for (let x = 23; x <= 25; x++) d(x, y + 2, inside);
      d(23, y + 2, tongue); d(24, y + 2, tongue); d(22, y + 1, lip); d(26, y + 1, lip); d(23, y + 3, lip); d(24, y + 3, lip); d(25, y + 3, lip);
      d(21, y - 1, sk.s); d(27, y - 1, sk.s); break;
    case 'sad': d(22, y + 1, lip); d(23, y, lip); d(24, y, lip); d(25, y, lip); d(26, y + 1, lip); break;
    case 'surprised': d(23, y, lip); d(24, y, lip); d(22, y + 1, lip); d(25, y + 1, lip); d(23, y + 1, inside); d(24, y + 1, inside); d(23, y + 2, lip); d(24, y + 2, lip); break;
    case 'angry':
      for (let x = 21; x <= 27; x++) { d(x, y, lip); d(x, y + 2, lip); }
      for (let x = 22; x <= 26; x++) d(x, y + 1, '#fbf6f2'); d(21, y + 1, lip); d(27, y + 1, lip); d(24, y + 1, sk.s); break;
    case 'worried': d(21, y + 1, lip); d(22, y, lip); d(23, y + 1, lip); d(24, y, lip); d(25, y + 1, lip); d(26, y, lip); break;
    default: d(22, y, lip); d(23, y, lip); d(24, y, lip); d(25, y, lip); d(23, y + 1, sk.s); d(24, y + 1, sk.s);
  }
}

function extras(ex, spec) {
  const d = (x, y, c) => rig.dot(x, y, c);
  const bl = spec.blush;
  if (ex === 'happy' || ex === 'neutral' || ex === 'surprised') {
    const n = ex === 'happy' ? 3 : 1;
    for (let i = 0; i < n; i++) { d(14 + i * 2, 26, bl); d(15 + i * 2, 25, bl); d(29 + i * 2, 26, bl); d(30 + i * 2, 25, bl); }
  }
  if (ex === 'sad') { d(13, 25, '#c4ece0'); d(13, 26, '#7ccbc8'); d(13, 27, '#7ccbc8'); d(12, 28, '#c4ece0'); }
  if (ex === 'worried') { for (const [x, y, c] of [[39, 12, '#e8fcff'], [39, 13, '#9adcec'], [38, 14, '#9adcec'], [39, 14, '#5ab4d0'], [40, 14, '#9adcec'], [39, 15, '#5ab4d0']]) d(x, y, c); }
  if (ex === 'angry') { for (const [x, y] of [[36, 5], [37, 6], [39, 6], [40, 5], [36, 8], [37, 7], [39, 7], [40, 8]]) d(x, y, '#e8445a'); d(38, 6, '#ff8a8a'); }
  if (ex === 'surprised') { for (const [x, y] of [[40, 8], [41, 6], [42, 4], [8, 8], [7, 6], [6, 4]]) d(x, y, '#fff4a0'); }
}

// Rim light: a thin cool back-light on the shadow (right) silhouette edge of hair,
// headwear and clothing, plus a warm bounce on the jaw's lower-left.
const RIM_SHAPES = ['hair', 'bun', 'hat', 'body', 'hood', 'scarf', 'lapel', 'beard', 'vest'];
function rimLight(spec) {
  const w = 48, part = rig.part, defs = rig.defs, out = rig.pc.data;
  const ids = new Map(); for (const n of RIM_SHAPES) ids.set(rig.shapeId(n), n);
  const cache = new Map();
  for (let y = 2; y < 46; y++) for (let x = 1; x < 47; x++) {
    const i = y * w + x, p = part[i]; if (!p) continue;
    if (part[i + 1] || part[i - w + 1]) continue;      // right / up-right must be outside
    const D = defs[p]; if (!ids.has(D.shape)) continue;
    let c = cache.get(p); if (c == null) { c = packC(mix(D.ramp.l, '#cfe6ff', 0.35)); cache.set(p, c); }
    out[i] = c;
  }
}

function hairShine(spec, st) {
  if (st.bald) return; const r = spec.hair;
  const d = (x, y, c) => rig.dot(x, y, c, 'hair');
  // angel ring arc
  for (let x = 13; x <= 34; x++) {
    const t = (x - 23.5) / 11; const y = Math.round(9 - Math.cos(t * 1.2) * 3.2 + (t > 0 ? 1 : 0));
    if (x % 5 === 3) continue;
    d(x, y, x < 22 ? r.h : r.l); if (x < 20) d(x, y + 1, r.l);
  }
  // clump separation lines
  for (const c of st.clumps) {
    const [xl, , tx, ty] = c; const n = Math.max(2, ty - 11);
    for (let i = 1; i < n - 1; i++) { const x = Math.round(xl + (tx - xl) * i / n), y = 10 + i; d(x, y, r.d); }
    d(tx, ty - 1, r.s);
  }
  if (st.back === 'twin') for (const s of [1, -1]) {
    const X = x => s > 0 ? x : 47 - x; const dt = (x, y, c) => rig.dot(X(x), y, c, 'tail');
    for (let y = 12; y < 40; y++) { dt(5 + ((y / 9) | 0) % 2, y, y < 24 ? r.l : r.s); }
    dt(4, 14, r.h); dt(4, 15, r.h); dt(8, 30, r.d); dt(8, 31, r.d); dt(7, 36, r.d);
  }
  if (st.back === 'braid') for (let i = 0; i < 6; i++) { const y = Math.round(28 + i * 3.2); d(11 - (i > 3 ? 1 : 0), y - 1, r.l); d(13 - (i > 3 ? 1 : 0), y + 1, r.d); }
}

function headwear(spec) {
  const A = spec.acc || {};
  if (A.helmet) {
    const h = rig.def(M.helmet, { shape: 'hat', sh: [1, 1], edge: 'd', rim: true });
    ellClip(h, CX, 13, 14.5, 11, -5, 13); rig.rect(h, 7, 12, 34, 3);
    const lamp = rig.def(M.lamp, { shape: 'lamp', sh: null, edge: null, rim: true }); rig.ellipse(lamp, CX, 6, 3, 2.5);
  }
  if (A.sunhat) {
    const h = rig.def(M.straw, { shape: 'hat', sh: [1, 1], edge: 'd', rim: true });
    ellClip(h, CX, 9, 11, 8, -5, 10); rig.poly(h, [[1, 13], [10, 9], [38, 9], [47, 13], [40, 15], [8, 15]]);
    const band = rig.def(M.blossom, { shape: 'band', sh: [0, 1], edge: null }); rig.rect(band, 13, 7, 22, 2);
  }
  if (A.bandana) {
    const b = rig.def(A.bandana, { shape: 'hat', sh: [1, 1], edge: 'd', rim: true });
    ellClip(b, CX, 13, 14, 11, 1, 9); rig.poly(b, [[37, 6], [43, 9], [41, 13], [38, 10]]);
  }
  if (A.goggles) {
    const st = rig.def(M.darkLeather, { shape: 'gstrap', sh: null, edge: null }); rig.rect(st, 10, 7, 28, 2);
    const rim = rig.def(M.brass, { shape: 'grim', sh: [1, 1], edge: 'd', rim: true }); rig.ellipse(rim, 18, 7, 4, 3); rig.ellipse(rim, 30, 7, 4, 3);
    const lens = rig.def(M.glass, { shape: 'glens', sh: [1, 1], edge: null, rim: true }); rig.ellipse(lens, 18, 7, 2.5, 1.6); rig.ellipse(lens, 30, 7, 2.5, 1.6);
  }
}

function beard(spec) {
  if (!spec.acc || !spec.acc.beard) return;
  const b = rig.def(spec.hair, { shape: 'beard', sh: [1, 1], edge: 'd', rim: true });
  rig.poly(b, [[12, 22], [16, 27], [21, 27], [24, 28], [27, 27], [32, 27], [36, 22], [36, 30], [31, 37], [24, 40], [17, 37], [12, 30]]);
  // mustache
  rig.poly(b, [[18, 27], [24, 26], [30, 27], [28, 29], [24, 28], [20, 29]]);
}

export function paintPortrait(spec, ex) {
  rig.reset();
  const st = PH[spec.hairStyle] || PH.short;
  const hb = rig.def(spec.hair, { shape: 'hair', sh: [1, 1], edge: 'd' }); if (!st.bald) backHair(spec, st, hb);
  if (st.bald) { const fr = rig.def(spec.hair, { shape: 'hair', sh: [1, 1], edge: 'd' }); rig.ellipse(fr, 11, 20, 3, 6); rig.ellipse(fr, 37, 20, 3, 6); }
  bust(spec); head(spec); beard(spec);
  const hf = rig.def(spec.hair, { shape: 'hair', sh: [1, 1], edge: 'd', recv: { hat: 2 } }); frontHair(spec, st, hf);
  headwear(spec);
  rig.resolve();
  hairShine(spec, st);
  // face features
  eye(14, 18, -1, ex, spec); eye(28, 18, 1, ex, spec);
  brows(ex, spec);
  rig.dot(24, 26, spec.skin.s); rig.dot(25, 25, spec.skin.l);          // nose
  if (!(spec.acc && spec.acc.beard)) mouth(ex, spec); else { if (ex === 'happy' || ex === 'surprised' || ex === 'angry') { rig.dot(23, 29, '#7a2232'); rig.dot(24, 29, '#7a2232'); rig.dot(25, 29, '#7a2232'); } }
  extras(ex, spec);
  const A = spec.acc || {};
  if (A.glasses) {
    const fr = '#cfc6e0', frd = '#6a5a80';
    // rounded frames around each eye (lit top-left, darker bottom-right) + lens glints
    for (const x0 of [12, 27]) {
      for (let x = x0 + 1; x <= x0 + 7; x++) { rig.dot(x, 17, fr); rig.dot(x, 25, frd); }
      for (let y = 18; y <= 24; y++) { rig.dot(x0, y, fr); rig.dot(x0 + 8, y, frd); }
      rig.dot(x0 + 6, 18, '#ffffff'); rig.dot(x0 + 7, 19, '#e8f4ff'); rig.dot(x0 + 1, 24, '#e8f4ff');
    }
    rig.dot(21, 19, fr); rig.dot(22, 18, fr); rig.dot(23, 18, fr); rig.dot(24, 18, fr); rig.dot(25, 18, fr); rig.dot(26, 19, fr);
    rig.dot(11, 19, frd); rig.dot(36, 19, frd);
  }
  if (A.hairpin) { for (const [x, y, c] of [[29, 1, '#f2cd4c'], [30, 0, '#fff09a'], [28, 2, '#a8701a'], [27, 3, '#a8701a']]) rig.dot(x, y, c); }
  if (A.flower && !A.sunhat) { for (const [x, y] of [[35, 12], [37, 12], [36, 11], [36, 13]]) rig.dot(x, y, A.flower); rig.dot(36, 12, '#fff4a0'); }
  if (A.sunhat) { for (const [x, y] of [[33, 6], [35, 6], [34, 5], [34, 7]]) rig.dot(x, y, A.flower || '#f0aebe'); rig.dot(34, 6, '#fff4a0'); }
  if (A.earring) { rig.dot(11, 27, '#f2cd4c'); rig.dot(11, 28, '#fff09a'); rig.dot(37, 27, '#f2cd4c'); rig.dot(37, 28, '#fff09a'); }
  if (spec.collar === 'v' && !spec.coat && !spec.scarf) { rig.dot(23, 38, spec.skin.s); rig.dot(24, 38, spec.skin.s); rig.dot(23, 39, spec.skin.d); }
  if (A.pouch || spec.sash) { /* bust crop hides the belt */ }
  rimLight(spec);
  return rig.pc;
}

// ---------------- the Deep Warden (story spirit; por:warden:<expr>) ----------------
// A hooded guardian of the lost vein: weathered stone mask in a dark hood, a mythril
// shard on the brow, glowing eyes whose shape and colour carry the expression.
const W_HOOD = ramp('#3c3a5e'), W_MASK = ramp('#bdb4a2'), W_VOID = ramp('#1a1628'), W_STONE = ramp('#6c6a7c'), W_MOSS = ramp('#5a7a4a');
const W_EYE = { neutral: ['#e4fff8', '#6ae4d4', '#2a8a96'], happy: ['#f4fff0', '#a8f0b0', '#3a8a6a'], sad: ['#d8ecff', '#6aa8e4', '#2a4a8a'],
  surprised: ['#ffffff', '#9cfff0', '#3ab4b4'], angry: ['#fff0d8', '#ff9a5a', '#a8342a'], worried: ['#ecf4ff', '#8ac8f0', '#3a6aa0'] };
export function paintWarden(ex) {
  rig.reset();
  const hood = rig.def(W_HOOD, { shape: 'hood', sh: [1, 1], edge: 'd', rim: true });
  rig.poly(hood, [[24, 1], [33, 4], [39, 12], [41, 24], [44, 36], [46, 48], [2, 48], [4, 36], [7, 24], [9, 12], [15, 4]]);
  const pl = rig.def(W_STONE, { shape: 'stone', sh: [1, 1], edge: 'd', rim: true });
  rig.ellipse(pl, 7, 43, 7, 5); rig.ellipse(pl, 41, 43, 7, 5);
  const moss = rig.def(W_MOSS, { shape: 'moss', sh: [0, 1], edge: null });
  rig.ellipse(moss, 5, 40, 3, 1.5); rig.ellipse(moss, 43, 40, 2.5, 1.5);
  const vd = rig.def(W_VOID, { shape: 'void', sh: null, edge: null, outline: false });
  rig.ellipse(vd, 24, 22, 12, 14);
  const mk = rig.def(W_MASK, { shape: 'mask', sh: [1, 1], edge: 'd', rim: true });
  rig.ellipse(mk, 24, 22, 9, 11); rig.poly(mk, [[17, 26], [31, 26], [28, 34], [24, 36], [20, 34]]);
  const gem = rig.def(M.mythril, { shape: 'gem', sh: [1, 1], edge: 'd', rim: true });
  rig.poly(gem, [[24, 9], [27, 13], [24, 18], [21, 13]]);
  rig.resolve();
  const d = (x, y, c) => rig.dot(x, y, c);
  // the hood's cast shadow across the top of the mask
  for (let y = 11; y <= 15; y++) for (let x = 14; x <= 34; x++) if (rig.isShape(x, y, 'mask') && (y < 13 || x < 18 || x > 30)) d(x, y, y < 12 ? W_MASK.d : W_MASK.s);
  // carved brow ridge + cracks
  for (let x = 16; x <= 32; x++) if (x < 21 || x > 27) d(x, 18 + (ex === 'angry' ? (x < 24 ? (x - 16) >> 2 : (32 - x) >> 2) : ex === 'sad' || ex === 'worried' ? (x < 24 ? (20 - x) >> 2 : (x - 28) >> 2) : 0), W_MASK.d);
  for (const [x, y] of [[30, 12], [31, 13], [31, 14], [32, 15], [18, 28], [17, 29], [17, 30], [26, 31], [27, 32]]) d(x, y, W_MASK.s);
  for (const [x, y] of [[30, 13], [32, 16], [18, 30]]) d(x, y, W_MASK.d);
  // eyes
  const [core, mid, edge] = W_EYE[ex] || W_EYE.neutral;
  for (const s of [-1, 1]) {
    const cx = s < 0 ? 19 : 29; const E = (x, y, c) => d(s < 0 ? cx + x : cx - x, y, c);
    for (let x = -2; x <= 2; x++) for (let y = 20; y <= 24; y++) E(x, y, W_VOID.b);      // socket
    if (ex === 'happy') { E(-2, 23, mid); E(-1, 22, core); E(0, 21, core); E(1, 22, core); E(2, 23, mid); }
    else if (ex === 'surprised') { for (let y = 20; y <= 24; y++) for (let x = -1; x <= 1; x++) E(x, y, y === 20 || y === 24 || x !== 0 ? mid : core); E(0, 22, '#ffffff'); }
    else if (ex === 'angry') { E(-2, 21, edge); E(-1, 22, mid); E(0, 22, core); E(1, 23, core); E(2, 23, mid); }
    else if (ex === 'sad') { E(-2, 23, mid); E(-1, 23, core); E(0, 22, core); E(1, 22, mid); E(2, 21, edge); E(0, 25, edge); E(0, 26, W_EYE.sad[1]); }
    else if (ex === 'worried') { E(-2, 23, edge); E(-1, 22, mid); E(0, 22, core); E(1, 22, mid); E(2, 21, edge); }
    else { E(-2, 22, edge); E(-1, 22, mid); E(0, 22, core); E(1, 22, core); E(2, 22, mid); E(-1, 21, edge); E(0, 21, edge); E(1, 21, edge); }
    E(0, 19, edge);                                                                  // glow bleeding onto the brow
  }
  // mouth slit
  const my = 30; if (ex === 'surprised') { d(23, my, W_VOID.b); d(24, my, W_VOID.b); d(23, my + 1, W_VOID.b); d(24, my + 1, W_VOID.b); }
  else if (ex === 'happy') { d(21, my, W_MASK.d); d(22, my + 1, W_MASK.d); d(23, my + 1, W_MASK.d); d(24, my + 1, W_MASK.d); d(25, my + 1, W_MASK.d); d(26, my, W_MASK.d); }
  else if (ex === 'sad' || ex === 'worried') { d(21, my + 1, W_MASK.d); d(22, my, W_MASK.d); d(23, my, W_MASK.d); d(24, my, W_MASK.d); d(25, my, W_MASK.d); d(26, my + 1, W_MASK.d); }
  else for (let x = 21; x <= 26; x++) d(x, my, W_MASK.d);
  // gem inner light + drifting vein motes
  d(23, 12, '#ffffff'); d(24, 11, M.mythril.h);
  const motes = ex === 'angry' ? [[6, 10], [42, 7], [40, 18]] : [[5, 14], [42, 9], [44, 20], [3, 26]];
  for (const [x, y] of motes) { d(x, y, mid); d(x + 1, y, edge); d(x, y + 1, edge); }
  // cool rim on the hood's shadow side
  for (let y = 4; y < 46; y++) for (let x = 46; x > 24; x--) { if (rig.at(x, y) && rig.isShape(x, y, 'hood')) { d(x, y, mix(W_HOOD.l, '#9adcec', 0.4)); break; } }
  return rig.pc;
}
registerBaker('portraits', A => { for (const ex of EXPRESSIONS) A.add(`por:warden:${ex}`, paintWarden(ex), { ox: 0, oy: 0 }); });

// ---------------- baking ----------------
for (const id of NPC_ART_IDS) registerBaker('portraits', A => {
  const spec = npcSpec(id);
  for (const ex of EXPRESSIONS) A.add(`por:${id}:${ex}`, paintPortrait(spec, ex), { ox: 0, oy: 0 });
});
let playerLook = null;            // last look requested (baked when the group loads)
registerBaker('portraits', A => {
  const spec = resolveLook(playerLook); portraitKey = lookKey(playerLook);
  for (const ex of EXPRESSIONS) A.add(`por:player:${ex}`, paintPortrait(spec, ex), { ox: 0, oy: 0 });
});
// Re-bake player portraits in place for a new look (same 48x48 slots).
export function bakePlayerPortraits(look, force) {
  playerLook = look || null; const key = lookKey(look);
  if (!force && key === portraitKey && atlas.has('por:player:neutral')) return;
  if (!atlas.loaded('portraits')) return;
  portraitKey = key; const spec = resolveLook(look);
  for (const ex of EXPRESSIONS) {
    const name = `por:player:${ex}`; const pc = paintPortrait(spec, ex); const s = atlas.get(name);
    if (s && s.w === 48 && s.h === 48) { const c = s.img.getContext('2d'); c.clearRect(s.sx, s.sy, 48, 48); c.drawImage(pc.toCanvas(), s.sx, s.sy); }
    else atlas.addTo('portraits', name, pc, { ox: 0, oy: 0 });
  }
}
// Canvas for UI (character creation / dialogue preview) at any scale.
export function portraitCanvas(look, ex = 'neutral', scale = 2) {
  const pc = paintPortrait(look && look.id ? look : resolveLook(look), ex).toCanvas();
  const c = typeof document !== 'undefined' ? document.createElement('canvas') : new OffscreenCanvas(48 * scale, 48 * scale);
  c.width = 48 * scale; c.height = 48 * scale; const x = c.getContext('2d'); x.imageSmoothingEnabled = false; x.drawImage(pc, 0, 0, 48 * scale, 48 * scale);
  return c;
}
