// Pet sprites (owner: ART creatures): chibi cats and dogs, 4 coats each.
// Bakes a:<variant>:<anim>:<d|u|s>:<f> (CONTRACTS §16: idle 4, walk 4, sit 2, sleep 2, eat 4, happy 4).
// Big heads, anime eyes with glints, ear/tail twitches, breathing sleep (no zzz: the life system adds
// emotes). Exports PET_VARIANTS (ids used by src/systems/pets.js and saved in state.petStrays).
import { registerBaker } from '../../render/atlas.js';
import { PixelCanvas } from '../pixel.js';
import { reg, ball, oval, put, layer, outline, bake, bakeDone, DIRS, CRIT_ANIMS, INK, WHITE } from './kit.js';

export const PET_W = 32, PET_H = 28, PX = 16, PY = 26;

// coat: ramp [ol, dk, base, lt, hi], light (belly / muzzle / socks), pattern + accents
const R = a => reg(a);
export const PET_COATS = {
  cat_ginger: { kind: 'cat', fur: R(['#4a1a10', '#a0461e', '#de7a36', '#f4a45a', '#ffd08a']), light: R(['#6a3a20', '#e8c8a0', '#fbe6cc', '#fff4e4', '#ffffff']), pattern: 'tabby', stripe: '#b0501e', eye: ['#2a5a1a', '#6ab83a'], nose: '#e88a8a', ear: '#f0a0a0', belly: true },
  cat_grey: { kind: 'cat', fur: R(['#1e2234', '#4a5470', '#7a88a4', '#a6b2c8', '#d0d8e6']), light: R(['#3a4058', '#c8ccd8', '#eceef4', '#ffffff', '#ffffff']), pattern: 'socks', eye: ['#7a4a08', '#e8b02a'], nose: '#d89aa8', ear: '#e0a8b4', belly: true },
  cat_black: { kind: 'cat', fur: R(['#0c0a14', '#1c1828', '#2c2640', '#423a5a', '#62587e']), light: R(['#0c0a14', '#1c1828', '#2c2640', '#423a5a', '#62587e']), pattern: 'none', eye: ['#6a5a08', '#f0d43a'], nose: '#8a5a6a', ear: '#7a4a5a', belly: false },
  cat_calico: { kind: 'cat', fur: R(['#4a3a3a', '#c8b8a8', '#f4ece0', '#fffaf2', '#ffffff']), light: R(['#4a3a3a', '#c8b8a8', '#f4ece0', '#fffaf2', '#ffffff']), pattern: 'calico', patch: ['#d8762e', '#3a2c30'], eye: ['#2a4a7a', '#5aa0e0'], nose: '#f0a0a0', ear: '#f0b0b0', belly: false },
  dog_brown: { kind: 'dog', fur: R(['#2e140a', '#6a3a1e', '#9a6034', '#c48a52', '#e6b47a']), light: R(['#5a3a20', '#d8b88c', '#f2dcb4', '#fff0d8', '#ffffff']), pattern: 'mask', eye: ['#1a1010', '#4a2a1a'], nose: '#2a1a1a', ear: '#7a4426', belly: true },
  dog_cream: { kind: 'dog', fur: R(['#5a3a18', '#b08048', '#e0b47a', '#f4d4a0', '#fff0d0']), light: R(['#6a4a28', '#f0dcbc', '#fff4e2', '#ffffff', '#ffffff']), pattern: 'mask', eye: ['#1a1010', '#4a2a1a'], nose: '#3a2420', ear: '#c0905a', belly: true },
  dog_black: { kind: 'dog', fur: R(['#0a0a10', '#1a1820', '#2a2834', '#403e4c', '#5e5a6c']), light: R(['#4a2410', '#a8602e', '#d0884a', '#e8aa6a', '#f8cc90']), pattern: 'tan', eye: ['#1a1010', '#5a3418'], nose: '#100c10', ear: '#22202a', belly: true },
  dog_spotted: { kind: 'dog', fur: R(['#3a3036', '#bcb2ae', '#f2ece4', '#fffaf4', '#ffffff']), light: R(['#3a3036', '#bcb2ae', '#f2ece4', '#fffaf4', '#ffffff']), pattern: 'spots', patch: ['#6a4028', '#2e2628'], eye: ['#1a1010', '#4a2a1a'], nose: '#2a1a1a', ear: '#7a4a30', belly: false },
};
export const PET_VARIANTS = { cat: ['cat_ginger', 'cat_grey', 'cat_black', 'cat_calico'], dog: ['dog_brown', 'dog_cream', 'dog_black', 'dog_spotted'] };
export const PET_VARIANT_LIST = [...PET_VARIANTS.cat, ...PET_VARIANTS.dog];

// --- pose ----------------------------------------------------------------------------------------
function pose(anim, f) {
  const Q = { anim, f, bob: 0, step: -1, eyes: 'open', mouth: 0, tongue: 0, ear: 0, tail: 0, tailUp: 0, head: 0, sit: 0, sleep: 0, breath: 0 };
  switch (anim) {
    case 'idle': Q.ear = f === 1 ? 1 : 0; Q.tail = [0, 1, 2, 1][f]; Q.eyes = f === 3 ? 'blink' : 'open'; Q.breath = f === 2 ? 1 : 0; break;
    case 'walk': Q.step = f; Q.bob = [0, -1, 0, -1][f]; Q.tail = [0, 1, 0, -1][f]; break;
    case 'sit': Q.sit = 1; Q.tail = f; Q.eyes = f ? 'blink' : 'open'; Q.ear = f; break;
    case 'sleep': Q.sleep = 1; Q.breath = f; Q.eyes = 'sleep'; break;
    case 'eat': Q.head = [3, 4, 3, 4][f]; Q.eyes = 'happy'; Q.mouth = f & 1; Q.tail = [0, 1, 2, 1][f]; break;
    case 'happy': Q.bob = [0, -2, -3, -1][f]; Q.eyes = 'happy'; Q.mouth = 1; Q.tongue = 1; Q.tailUp = 1; Q.tail = f & 1 ? 2 : -1; Q.ear = f & 1; break;
  }
  return Q;
}
// --- parts ---------------------------------------------------------------------------------------
function coatPattern(L, C, cx, cy, rx, ry, region) {
  // markings painted onto already-shaded fur pixels of layer L
  const pat = C.pattern;
  L.paint((x, y, v) => {
    if (!(v >>> 24)) return null;
    const dx = x - cx, dy = y - cy;
    if (pat === 'tabby') { if (region === 'head' ? (x % 2 === 0 && dy < -1 && Math.abs(dx) <= 2) : (x % 3 === 0 && dy < ry * 0.25 && Math.abs(dx) < rx - 1)) return C.stripe; }
    if (pat === 'calico') { const a = Math.sin(x * 0.9 + 1.3) + Math.cos(y * 1.1 + (region === 'head' ? 2 : 0)); if (a > 1.1) return C.patch[0]; if (a < -1.25) return C.patch[1]; }
    if (pat === 'spots') { const a = Math.sin(x * 1.3 + 0.4) * Math.cos(y * 1.2 - 0.7); if (a > 0.62) return C.patch[(x + y) & 1 ? 0 : 1]; }
    return null;
  });
}
function eyes(L, x0, x1, y, Q, C, side = false) {
  const iris = C.eye[1], dark = C.eye[0];
  for (const x of side ? [x1] : [x0, x1]) {
    switch (Q.eyes) {
      case 'blink': L.hline(x, x + 1, y + 2, INK); break;
      case 'sleep': L.set(x, y + 1, INK); L.set(x + 1, y + 2, INK); if (!side) L.set(x + (x === x0 ? 0 : 1), y + 2, INK); break;
      case 'happy': L.set(x, y + 1, INK); L.set(x + 1, y, INK); L.set(x + 2 > x + 1 ? x + 1 : x, y, INK); L.set(x + 1, y + 1, INK); L.set(x, y + 1, INK); L.clear(x, y + 2, 2, 1); L.set(x, y + 1, INK); L.set(x + 1, y + 1, INK); L.set(x, y + 2, null); break;
      default:
        L.rect(x, y, 2, 3, dark); L.set(x, y + 2, iris); L.set(x + 1, y + 2, iris); L.set(x + 1, y + 1, iris);
        L.set(x, y, WHITE); L.set(x + 1, y, INK); L.set(x, y + 1, INK);
    }
  }
}
function happyEye(L, x, y) { L.set(x, y + 1, INK); L.set(x + 1, y, INK); L.set(x + 2, y + 1, INK); }

function paintPet(id, anim, dir, f) {
  const C = PET_COATS[id], Q = pose(anim, f), cat = C.kind === 'cat';
  const p = new PixelCanvas(PET_W, PET_H), L = layer(PET_W, PET_H);
  const cx = PX, fy = PY;
  const fur = C.fur, lt = C.light;
  const by = Q.bob;
  // ---- sleeping loaf (all directions share the curled pose; face shown for d / s) -------------------
  if (Q.sleep) {
    const T = layer(PET_W, PET_H);
    for (let i = 0; i < 9; i++) { const a = 0.2 + i * 0.32, x = Math.round(cx + Math.cos(a) * 7), y = Math.round(fy - 2 + Math.sin(a) * 1.6); T.set(x, y, fur[2]); T.set(x, y - 1, fur[3]); }   // tail wrapped around the front
    const B = layer(PET_W, PET_H);
    ball(B, cx + 0.5, fy - 3.5 - Q.breath * 0.5, 7.2, 3.8 + Q.breath * 0.5, fur, { rim: true });
    coatPattern(B, C, cx, fy - 4, 7, 4, 'body');
    put(L, B, 'dk');
    if (dir !== 'u') {
      const H = layer(PET_W, PET_H), hx = dir === 's' ? cx + 4 : cx - 2, hy = fy - 4;
      ball(H, hx + 0.5, hy, cat ? 4.2 : 4.4, 3.2, fur);
      coatPattern(H, C, hx, hy, 4, 3, 'head');
      if (C.belly || C.pattern === 'tan') oval(H, hx + 0.5, hy + 1.5, 2.4, 1.3, lt[2]);
      // ears folded flat
      if (cat) { H.poly([[hx - 4, hy - 1], [hx - 4, hy - 5], [hx - 1, hy - 2]], fur[2]); H.poly([[hx + 5, hy - 1], [hx + 5, hy - 5], [hx + 2, hy - 2]], fur[2]); }
      else { H.rect(hx - 4, hy - 2, 2, 4, C.ear); H.rect(hx + 3, hy - 2, 2, 4, C.ear); }
      put(L, H, 'dk');
      L.set(hx - 2, hy, INK); L.set(hx - 1, hy + 1, INK); L.set(hx + 2, hy + 1, INK); L.set(hx + 3, hy, INK);   // closed curved eyes
      L.set(hx, hy + 2, C.nose); if (!cat) L.set(hx + 1, hy + 2, C.nose);
    } else {
      const H = layer(PET_W, PET_H); ball(H, cx - 3.5, fy - 6 - Q.breath * 0.5, 3.6, 2.8, fur); coatPattern(H, C, cx - 4, fy - 6, 3, 3, 'head');
      if (cat) H.poly([[cx - 7, fy - 6], [cx - 6, fy - 10], [cx - 4, fy - 8]], fur[2]); else H.rect(cx - 7, fy - 8, 2, 3, C.ear);
      put(L, H, 'dk');
    }
    put(p, L, 0); outline(p); return p;
  }
  // ---- awake poses ------------------------------------------------------------------------------
  const walk = Q.step >= 0, lift = walk ? [[1, 0, 0, 1], [0, 0, 0, 0], [0, 1, 1, 0], [0, 0, 0, 0]][Q.step] : [0, 0, 0, 0];
  if (dir === 's') {
    const sit = Q.sit, bx = cx - 1, bcy = fy - 4 - (sit ? 1 : 0) + by;
    // tail
    const T = layer(PET_W, PET_H), tb = [bx - 5, bcy - 1];
    const tw = Q.tail, up = Q.tailUp;
    const tpts = cat ? [[0, 0], [-2, -1], [-3, -3 - up], [-3 + (tw > 1 ? 1 : 0), -5 - up], [-2 + (tw > 0 ? 1 : 0), -7 - up], [-1 + tw, -8 - up]] : [[0, 0], [-2, -2], [-2, -4 - up], [-1 + (tw > 0 ? 1 : -1) * (up ? 1 : 0), -5 - up]];
    for (let i = 0; i + 1 < tpts.length; i++) T.line(tb[0] + tpts[i][0], tb[1] + tpts[i][1], tb[0] + tpts[i + 1][0], tb[1] + tpts[i + 1][1], fur[2]);
    for (let i = 0; i + 1 < tpts.length; i++) T.line(tb[0] + tpts[i][0] + 1, tb[1] + tpts[i][1], tb[0] + tpts[i + 1][0] + 1, tb[1] + tpts[i + 1][1], i > 1 ? fur[3] : fur[1]);
    const tip = tpts[tpts.length - 1]; if (C.pattern === 'tabby') T.set(tb[0] + tip[0], tb[1] + tip[1], C.stripe); if (!cat && C.belly) T.set(tb[0] + tip[0], tb[1] + tip[1], lt[2]);
    put(L, T, 0);
    // far legs
    const legH = sit ? 2 : 4;
    if (!sit) { for (const [lx, l] of [[bx - 3, lift[2]], [bx + 3, lift[1]]]) L.rect(lx, fy - legH - l + 1, 2, legH, fur[1]); }
    // body
    const B = layer(PET_W, PET_H);
    if (sit) { ball(B, bx + 0.5, bcy - 1, 4.4, 4.4, fur, { rim: true }); ball(B, bx - 1.5, fy - 2.5, 3.6, 2.6, fur); }
    else ball(B, bx + 0.5, bcy, cat ? 5.6 : 6, cat ? 3 : 3.4, fur, { rim: true });
    coatPattern(B, C, bx, bcy, 6, 3, 'body');
    if (C.belly || C.pattern === 'tan') B.paint((x, y, v) => (v >>> 24 && y >= bcy + 2 && x > bx - 3 ? null : null));
    if (C.belly) for (let x = bx - 3; x <= bx + 4; x++) if (B.opaque(x, bcy + 2)) B.set(x, bcy + 2, lt[1]);
    if (C.pattern === 'socks' || C.pattern === 'tan') B.set(bx + 4, bcy + 1, lt[2]);
    put(L, B, 'dk');
    // near legs
    const N = layer(PET_W, PET_H);
    const legC = C.pattern === 'socks' || C.pattern === 'tan' ? lt : fur;
    if (sit) { N.rect(bx + 2, fy - 4, 2, 4, fur[2]); N.set(bx + 2, fy - 4, fur[3]); N.rect(bx + 2, fy - 1, 2, 1, legC[2]); N.rect(bx - 4, fy - 1, 3, 1, legC[2]); }
    else for (const [lx, l] of [[bx - 4, lift[3]], [bx + 2, lift[0]]]) { N.rect(lx, fy - legH - l + 1, 2, legH, fur[2]); N.set(lx, fy - legH - l + 1, fur[3]); N.set(lx, fy - l, legC[3]); N.set(lx + 1, fy - l, legC[2]); }
    put(L, N, 'dk');
    // head
    const hx = bx + (cat ? 4 : 5), hy = (sit ? fy - 11 : fy - 9) + by + Q.head + (Q.head ? 1 : 0);
    const H = layer(PET_W, PET_H);
    ball(H, hx + 0.5, hy, cat ? 4.6 : 4.4, cat ? 4 : 4, fur);
    if (!cat) { ball(H, hx + 4, hy + 1.5, 2.4, 1.8, C.pattern === 'spots' ? fur : lt); H.set(hx + 6, hy + 1, C.nose); H.set(hx + 6, hy + 2, C.nose); }
    coatPattern(H, C, hx, hy, 4, 4, 'head');
    if (cat && C.belly) { H.set(hx + 3, hy + 2, lt[2]); H.set(hx + 4, hy + 2, lt[2]); H.set(hx + 2, hy + 3, lt[2]); H.set(hx + 3, hy + 3, lt[3]); }
    if (C.pattern === 'tan') { H.set(hx + 1, hy - 2, lt[3]); }
    // ears
    const ew = Q.ear;
    if (cat) {
      H.poly([[hx - 3, hy - 2], [hx - 2 + ew, hy - 8], [hx + 1, hy - 3]], fur[2]); H.set(hx - 2 + ew, hy - 7, fur[3]);
      H.poly([[hx + 1, hy - 3], [hx + 3, hy - 8], [hx + 4, hy - 2]], fur[2]); H.set(hx + 3, hy - 6, C.ear); H.set(hx + 3, hy - 5, C.ear);
    } else {
      H.poly([[hx - 3, hy - 3], [hx + 1, hy - 4], [hx - 1, hy + 2 - ew], [hx - 3, hy + 1 - ew]], C.ear); H.set(hx - 2, hy - 3, fur[3]);
    }
    put(L, H, 'dk');
    if (Q.eyes === 'happy') happyEye(L, hx + 1, hy - 1);
    else eyes(L, hx + 1, hx + 1, hy - 1, Q, C, true);
    if (cat) { L.set(hx + 5, hy + 1, C.nose); L.set(hx + 4, hy + 2, INK); if (Q.mouth) { L.set(hx + 4, hy + 3, '#c85a6a'); } }
    else { L.set(hx + 4, hy + 3, INK); L.set(hx + 5, hy + 3, INK); if (Q.tongue || Q.mouth) { L.set(hx + 4, hy + 4, '#e8707a'); L.set(hx + 5, hy + 4, '#f0909a'); } }
    L.set(hx + 2, hy + 2, '#f4a0a8');                                          // blush
    put(p, L, 0); outline(p); return p;
  }
  // ---- front / back --------------------------------------------------------------------------------
  const front = dir === 'd', sit = Q.sit;
  const bcy = fy - 4 + by;
  // tail (behind in front view, in front-up in back view)
  const tail = () => {
    const T = layer(PET_W, PET_H), sx = front ? cx + 4 : cx, sy = bcy + (front ? 0 : 1), tw = Q.tail, up = Q.tailUp;
    let pts;
    if (front) pts = cat ? [[0, 0], [2, -1], [3, -3], [3 + (tw > 1 ? 1 : 0), -5 - up], [2 + (tw > 0 ? 1 : 0), -7 - up]] : [[0, 0], [2, -1], [2 + (tw > 0 ? 1 : 0), -3 - up]];
    else pts = cat ? [[0, 0], [0, -2], [tw - 1, -4 - up], [tw, -6 - up], [tw - 1, -8 - up]] : [[0, 0], [tw > 0 ? 1 : -1, -2], [tw > 0 ? 1 : -1, -3 - up]];
    for (let i = 0; i + 1 < pts.length; i++) { T.line(sx + pts[i][0], sy + pts[i][1], sx + pts[i + 1][0], sy + pts[i + 1][1], fur[2]); T.line(sx + pts[i][0] + 1, sy + pts[i][1], sx + pts[i + 1][0] + 1, sy + pts[i + 1][1], fur[3]); }
    const tip = pts[pts.length - 1]; if (C.pattern === 'tabby') T.set(sx + tip[0], sy + tip[1], C.stripe);
    put(L, T, 0);
  };
  if (front || sit) tail();
  // body
  const B = layer(PET_W, PET_H);
  if (sit) { ball(B, cx + 0.5, fy - 4.5, 4.6, 4.6, fur, { rim: true }); ball(B, cx + 0.5, fy - 2, 5.4, 2.4, fur); }
  else ball(B, cx + 0.5, bcy, cat ? 4.6 : 5, front ? 3.2 : 4, fur, { rim: true });
  coatPattern(B, C, cx, bcy, 5, 4, 'body');
  if (front && (C.belly || C.pattern === 'tan')) oval(B, cx + 0.5, (sit ? fy - 4 : bcy + 0.5), 2.2, sit ? 3 : 2, lt[2]);
  put(L, B, 'dk');
  // legs
  const N = layer(PET_W, PET_H), legC = C.pattern === 'socks' || C.pattern === 'tan' ? lt : fur;
  if (sit) { for (const x of [cx - 2, cx + 2]) { N.rect(x, fy - 4, 2, 4, fur[2]); N.set(x, fy - 4, fur[3]); N.rect(x, fy - 1, 2, 1, legC[3]); } }
  else {
    for (const [x, l] of [[cx - 3, lift[0]], [cx + 3, lift[1]]]) { N.rect(x, fy - 3 - l, 2, 3, fur[2]); N.set(x, fy - 3 - l, fur[3]); N.set(x, fy - 1 - l, legC[3]); N.set(x + 1, fy - 1 - l, legC[2]); }
    if (!front) for (const [x, l] of [[cx - 4, lift[2]], [cx + 4, lift[3]]]) { N.rect(x, fy - 2 - l, 2, 2, fur[1]); }
  }
  put(L, N, 'dk');
  if (!front && !sit) tail();
  // head
  const hy = (sit ? fy - 12 : fy - 10) + by + Q.head + (front ? 0 : -1), H = layer(PET_W, PET_H);
  const hrx = cat ? 5.6 : 5.4, hry = cat ? 4.6 : 4.4;
  ball(H, cx + 0.5, hy, hrx, hry, fur, { rim: true });
  if (cat) { H.set(cx - 5, hy + 1, fur[2]); H.set(cx + 6, hy + 1, fur[1]); }                       // cheek fluff
  coatPattern(H, C, cx, hy, 5, 4, 'head');
  if (front) {
    if (!cat) ball(H, cx + 0.5, hy + 2, 2.6, 1.8, C.pattern === 'spots' ? fur : lt);
    else if (C.belly) oval(H, cx + 0.5, hy + 2.2, 2.6, 1.4, lt[2]);
    if (C.pattern === 'tan') { H.set(cx - 2, hy - 3, lt[3]); H.set(cx + 3, hy - 3, lt[3]); }
  }
  // ears
  const ew = Q.ear;
  if (cat) {
    for (const s of [-1, 1]) {
      const bx = s < 0 ? cx - 5 : cx + 6, tx = s < 0 ? cx - 4 + (s < 0 ? ew : 0) : cx + 5, ix = s < 0 ? cx - 1 : cx + 2;
      H.poly([[bx, hy - 1], [tx, hy - 8], [ix, hy - 3]], fur[2]); H.set(tx, hy - 7, fur[3]);
      if (front) { H.set(tx + (s < 0 ? 1 : 0), hy - 5, C.ear); H.set(tx + (s < 0 ? 1 : 0), hy - 4, C.ear); H.set(tx + (s < 0 ? 2 : -1), hy - 4, C.ear); }
    }
  } else {
    for (const s of [-1, 1]) {
      const ox = s < 0 ? cx - 5 : cx + 6, flop = s < 0 ? ew : 0;
      H.poly([[ox - s * 1, hy - 4], [ox + s * 2, hy - 4], [ox + s * 2, hy + 1 - flop], [ox, hy + 2 - flop]], C.ear); H.set(ox, hy - 3, fur[3]);
    }
  }
  put(L, H, 'dk');
  if (front) {
    const ey = hy - 1;
    if (Q.eyes === 'happy') { happyEye(L, cx - 4, ey); happyEye(L, cx + 3, ey); }
    else eyes(L, cx - 3, cx + 3, ey, Q, C);
    if (cat) {
      L.set(cx, hy + 2, C.nose); L.set(cx + 1, hy + 2, C.nose);
      L.set(cx - 1, hy + 3, INK); L.set(cx + 2, hy + 3, INK); if (Q.mouth) { L.set(cx, hy + 3, '#c85a6a'); L.set(cx + 1, hy + 3, '#c85a6a'); } else { L.set(cx, hy + 4, null); }
    } else {
      L.set(cx, hy + 1, C.nose); L.set(cx + 1, hy + 1, C.nose); L.set(cx, hy + 2, INK); L.set(cx + 1, hy + 2, INK);
      if (Q.tongue || Q.mouth) { L.set(cx, hy + 3, '#e8707a'); L.set(cx + 1, hy + 3, '#f0909a'); L.set(cx + 1, hy + 4, '#e8707a'); }
    }
    L.set(cx - 4, hy + 2, '#f4a0a8'); L.set(cx + 5, hy + 2, '#f4a0a8');
  }
  put(p, L, 0); outline(p);
  return p;
}

for (const id of PET_VARIANT_LIST) registerBaker('creatures', A => {
  for (const anim in CRIT_ANIMS) for (const d of DIRS) for (let f = 0; f < CRIT_ANIMS[anim]; f++) bake(A, `a:${id}:${anim}:${d}:${f}`, paintPet(id, anim, d, f), PX, PY);
  bakeDone();
});
export { paintPet };
