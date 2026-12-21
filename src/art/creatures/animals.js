// Farm animal sprites (owner: ART creatures): chickens (+brown), chick, cows (+brown).
// Bakes a:<id>:<anim>:<d|u|s>:<f> (CONTRACTS §16: idle 4, walk 4, sit 2, sleep 2, eat 4, happy 4,
// produce 2). Cozy, round, readable at 1x; coloured outlines; top-left light.
import { registerBaker } from '../../render/atlas.js';
import { PixelCanvas } from '../pixel.js';
import { reg, ball, oval, put, layer, outline, bake, bakeDone, DIRS, CRIT_ANIMS, INK, WHITE } from './kit.js';

export const ANIMAL_ANIMS = { ...CRIT_ANIMS, produce: 2 };
const COMB = reg(['#5a0e14', '#a81e26', '#e03a3a', '#f8705a', '#ffa890']);
const BEAK = ['#a8601a', '#f2a62a', '#ffd86a'];
const LEG = ['#a8601a', '#e8902a'];
const EGG = reg(['#7a6048', '#d8c4a8', '#f6ead6', '#fffaf0', '#ffffff']);
export const ANIMAL_SPECS = {
  chicken: { kind: 'chicken', fur: reg(['#5a4a52', '#bcaeb0', '#ece4de', '#fff8f2', '#ffffff']), wing: '#d2c6c2' },
  chicken_brown: { kind: 'chicken', fur: reg(['#3e1a0e', '#8a4220', '#c0703a', '#e0a060', '#f8cc90']), wing: '#9a5028', neck: '#e0a060' },
  chick: { kind: 'chick', fur: reg(['#6a4a08', '#d8a81c', '#f6d84a', '#fff08a', '#fffcd0']), wing: '#e8c030' },
  cow: { kind: 'cow', fur: reg(['#4a3e48', '#b8b0b4', '#eeeae4', '#fbf8f2', '#ffffff']), patch: reg(['#14101a', '#22202c', '#34303e', '#4a4456', '#5e5868']) },
  cow_brown: { kind: 'cow', fur: reg(['#4a3a34', '#c0b0a2', '#f0e8dc', '#fcf6ee', '#ffffff']), patch: reg(['#2a1208', '#5a2a14', '#86441e', '#a8622e', '#c88448']) },
};
export const ANIMAL_IDS = Object.keys(ANIMAL_SPECS);
const MUZ = reg(['#7a3a40', '#d8888a', '#f2aaa6', '#fbc8c0', '#ffe4dc']);
const HORN = ['#8a7a5a', '#e8dcc0', '#fff8e8'];
const BELL = ['#6b4510', '#d9a12a', '#fff09a'];

function pose(anim, f) {
  const Q = { anim, f, bob: 0, step: -1, eyes: 'open', head: 0, headX: 0, low: 0, flap: 0, tail: 0, ear: 0, mouth: 0, egg: 0, breath: 0, tuck: 0 };
  switch (anim) {
    case 'idle': Q.headX = f === 1 ? 1 : 0; Q.tail = [0, 1, 0, -1][f]; Q.ear = f === 2 ? 1 : 0; Q.eyes = f === 3 ? 'blink' : 'open'; Q.mouth = f === 2 ? 1 : 0; break;
    case 'walk': Q.step = f; Q.bob = [0, -1, 0, -1][f]; Q.headX = [1, 0, -1, 0][f]; Q.tail = [0, 1, 0, -1][f]; break;
    case 'sit': Q.low = 1; Q.eyes = f ? 'blink' : 'open'; Q.tail = f; break;
    case 'sleep': Q.low = 1; Q.eyes = 'sleep'; Q.breath = f; Q.tuck = 1; break;
    case 'eat': Q.head = [2, 5, 3, 5][f]; Q.headX = [1, 2, 1, 2][f]; Q.mouth = f & 1; Q.tail = [0, 1, 0, -1][f]; break;
    case 'happy': Q.bob = [0, -2, -3, -1][f]; Q.flap = [1, 2, 1, 0][f]; Q.eyes = 'happy'; Q.mouth = 1; Q.tail = f & 1 ? 1 : -1; break;
    case 'produce': Q.low = 1; Q.eyes = 'happy'; Q.egg = f; break;
  }
  return Q;
}
function eyeDot(L, x, y, Q) {
  if (Q.eyes === 'blink' || Q.eyes === 'sleep') { L.set(x, y + 1, INK); return; }
  if (Q.eyes === 'happy') { L.set(x, y, INK); L.set(x - 1, y + 1, INK); L.set(x + 1, y + 1, INK); return; }
  L.set(x, y, INK); L.set(x, y + 1, INK);
}

// ======================================================================================================
// CHICKENS + CHICK
// ======================================================================================================
const CW = 26, CH = 26, CX = 13, CY = 23;
function paintBird(id, anim, dir, f) {
  const S = ANIMAL_SPECS[id], Q = pose(anim, f), fur = S.fur, chick = S.kind === 'chick';
  const p = new PixelCanvas(CW, CH), L = layer(CW, CH);
  const k = chick ? 0.62 : 1, cx = CX, fy = CY;
  const low = Q.low ? (chick ? 2 : 3) : 0, by = Q.bob + low;
  const lift = Q.step >= 0 ? [[1, 0], [0, 0], [0, 1], [0, 0]][Q.step] : [0, 0];
  const legs = (x0, x1) => { if (low) return; for (const [x, l] of [[x0, lift[0]], [x1, lift[1]]]) { L.vline(x, fy - (chick ? 1 : 2) - l, fy - l, LEG[1]); L.set(x + 1, fy - l, LEG[0]); L.set(x - 1, fy - l, LEG[1]); } };
  const side = dir === 's', front = dir === 'd';
  const bcx = side ? cx - 1 : cx, bcy = fy - (chick ? 3.2 : 5) + by + (low ? 1 : 0);
  if (!chick && !front) { // tail feathers (behind body in side / in front in back view)
    const T = layer(CW, CH), tx = side ? bcx - 4 : bcx, ty = bcy - 2 + (side ? 0 : 1), sw = Q.tail;
    const fan = side ? [[-3, -5], [-4, -3], [-4, -1]] : [[-3, -4], [0, -6], [3, -4]];
    for (const [dx, dy] of fan) { T.line(tx, ty, tx + dx + (side ? 0 : sw), ty + dy, fur[2]); T.line(tx + 1, ty, tx + dx + 1 + (side ? 0 : sw), ty + dy, fur[1]); }
    if (side) put(L, T, 0); else { var tailL = T; }
  }
  if (!chick && front) { const T = layer(CW, CH); for (const s of [-1, 1]) T.line(bcx + s * 3, bcy - 1, bcx + s * 4, bcy - 5, fur[1]); put(L, T, 0); }
  legs(side ? cx - 2 : cx - 2, side ? cx + 1 : cx + 1);
  const B = layer(CW, CH);
  ball(B, bcx + 0.5, bcy, (chick ? 3.6 : 5.2) + (low ? 1 : 0) + Q.breath * 0.3, chick ? 3 : 4.2, fur, { rim: true });
  if (S.neck && !side) oval(B, bcx + 0.5, bcy - 2.5, 3, 1.4, S.neck);
  // wings
  const fl = Q.flap;
  if (side) { const W = layer(CW, CH); ball(W, bcx - 0.5, bcy + 0.5 - fl, chick ? 2.2 : 3.4, chick ? 1.6 : 2.2, fur); W.paint((x, y, v) => (v >>> 24 && y > bcy + 1 - fl ? S.wing : null)); put(B, W, 'dk'); if (fl > 1) { B.set(bcx - 3, bcy - 4, fur[3]); B.set(bcx - 2, bcy - 5, fur[3]); } }
  else for (const s of [-1, 1]) { const wx = bcx + s * (chick ? 3.5 : 5) + (s > 0 ? 1 : 0), wy = bcy - fl; B.set(wx, wy, S.wing); B.set(wx, wy + 1, fur[1]); if (fl) { B.set(wx + s, wy - 1, fur[2]); B.set(wx + s, wy, S.wing); } }
  put(L, B, 'dk');
  if (tailL) put(L, tailL, 'dk');
  // head
  const hx = side ? bcx + (chick ? 2 : 3) + Q.headX : bcx + (Q.anim === 'idle' ? Q.headX : 0), hy = Math.round(bcy - (chick ? 2.5 : 5) + Q.head + Q.tuck * 2);
  if (!chick) {
    const H = layer(CW, CH); ball(H, hx + 0.5, hy, 2.8, 2.7, fur); if (S.neck) H.paint((x, y, v) => (v >>> 24 && y > hy ? S.neck : null)); put(L, H, 'dk');
    // comb + wattle
    const cxx = side ? hx : hx;
    L.set(cxx, hy - 3, COMB[2]); L.set(cxx + 1, hy - 3, COMB[3]); L.set(cxx - 1, hy - 3, COMB[2]); L.set(cxx, hy - 4, COMB[3]); L.set(cxx + (side ? -1 : 1), hy - 4, COMB[2]);
  }
  if (dir !== 'u') {
    const ex = side ? hx + 1 : hx - 1, ex2 = hx + 2;
    if (side) eyeDot(L, hx + 1, hy - 1, Q); else { eyeDot(L, hx - 1, hy - 1, Q); eyeDot(L, hx + 2, hy - 1, Q); }
    if (side) { L.set(hx + 3, hy, BEAK[1]); L.set(hx + 4, hy, BEAK[2]); L.set(hx + 3, hy + 1, BEAK[0]); if (!chick) { L.set(hx + 2, hy + 2, COMB[2]); L.set(hx + 2, hy + 1, COMB[3]); } if (Q.mouth) L.set(hx + 4, hy + 1, BEAK[0]); }
    else { L.set(hx, hy + 1, BEAK[2]); L.set(hx + 1, hy + 1, BEAK[1]); if (Q.mouth) { L.set(hx, hy + 2, BEAK[0]); L.set(hx + 1, hy + 2, BEAK[1]); } else if (!chick) { L.set(hx, hy + 2, COMB[2]); L.set(hx + 1, hy + 2, COMB[3]); } }
    if (chick) { L.set(ex - 1, hy + 1, '#f8a0a0'); if (!side) L.set(ex2 + 1, hy + 1, '#f8a0a0'); }
  }
  put(p, L, 0);
  // egg (produce frame 1) beside the hen
  if (Q.egg) { const E = new PixelCanvas(CW, CH); ball(E, cx + (side ? -6 : 6), fy - 1.5, 1.8, 2.2, EGG); outline(E); outline(p); p.draw(E); return p; }
  outline(p);
  return p;
}

// ======================================================================================================
// COWS
// ======================================================================================================
const KW = 46, KH = 36, KX = 23, KY = 33;
function patchesOn(L, S, cx, cy, seed) {
  L.paint((x, y, v) => {
    if (!(v >>> 24)) return null;
    const a = Math.sin((x + seed) * 0.62) * Math.cos((y - seed) * 0.7) + Math.sin((x - y + seed * 2) * 0.33) * 0.6;
    if (a > 0.7) { const t = v === L.data[0] ? 2 : 2; return S.patch[a > 1.05 ? 1 : t]; }
    return null;
  });
}
function paintCow(id, anim, dir, f) {
  const S = ANIMAL_SPECS[id], Q = pose(anim, f), fur = S.fur;
  const p = new PixelCanvas(KW, KH), L = layer(KW, KH);
  const cx = KX, fy = KY, low = Q.low ? 4 : 0, by = Q.bob + low;
  const lift = Q.step >= 0 ? [[1, 0, 0, 1], [0, 0, 0, 0], [0, 1, 1, 0], [0, 0, 0, 0]][Q.step] : [0, 0, 0, 0];
  const leg = (T, x, l, far) => { if (low) return; T.rect(x, fy - 6 - l + 1, 3, 6 - (l ? 1 : 0), far ? fur[1] : fur[2]); T.set(x, fy - 5 - l, far ? fur[1] : fur[3]); T.rect(x, fy - l, 3, 1, '#3a2a2a'); T.set(x, fy - l, '#5a4440'); };
  if (dir === 's') {
    const bcx = cx - 3, bcy = fy - 10 + by;
    // tail
    const tw = Q.tail; L.line(bcx - 10, bcy - 3, bcx - 11 + tw, bcy + 4, fur[1]); L.set(bcx - 11 + tw, bcy + 5, S.patch[2]); L.set(bcx - 12 + tw, bcy + 5, S.patch[1]); L.set(bcx - 11 + tw, bcy + 6, S.patch[1]);
    const T = layer(KW, KH); leg(T, bcx - 7, lift[2], true); leg(T, bcx + 5, lift[1], true); put(L, T, 0);
    const B = layer(KW, KH);
    ball(B, bcx + 0.5, bcy, 10.4, 6.2 + Q.breath * 0.4, fur, { rim: true });
    patchesOn(B, S, bcx, bcy, id === 'cow' ? 3 : 7);
    if (!low) { oval(B, bcx - 5, bcy + 6, 2.2, 1.2, MUZ[2]); B.set(bcx - 6, bcy + 7, MUZ[1]); B.set(bcx - 4, bcy + 7, MUZ[1]); }      // udder
    put(L, B, 'dk');
    const N = layer(KW, KH); leg(N, bcx - 9, lift[3], false); leg(N, bcx + 3, lift[0], false); put(L, N, 'dk');
    // head
    const hx = bcx + 11 + (Q.head ? 1 : 0), hy = bcy - 4 + Q.head + (Q.tuck ? 3 : 0);
    const H = layer(KW, KH);
    ball(H, hx + 0.5, hy, 4.2, 3.8, fur);
    patchesOn(H, S, hx, hy, id === 'cow' ? 11 : 2);
    ball(H, hx + 4, hy + 2, 2.6, 2.2, MUZ);
    H.set(hx + 5, hy + 2, MUZ[0]); if (Q.mouth) { H.set(hx + 4, hy + 4, MUZ[0]); H.set(hx + 5, hy + 4, MUZ[0]); }
    // ear + horn
    H.poly([[hx - 4, hy - 2], [hx - 7, hy - 1 - Q.ear], [hx - 4, hy + 1]], fur[2]); H.set(hx - 5, hy - 1 - Q.ear, MUZ[2]);
    H.set(hx - 1, hy - 4, HORN[1]); H.set(hx - 1, hy - 5, HORN[2]); H.set(hx, hy - 5, HORN[1]);
    put(L, H, 'dk');
    eyeDot(L, hx + 1, hy - 1, Q); if (Q.eyes === 'open') L.set(hx + 1, hy - 1, INK);
    // collar + bell
    if (!Q.tuck) { L.set(hx - 3, hy + 3, '#c83a3a'); L.set(hx - 2, hy + 4, '#c83a3a'); L.set(hx - 2, hy + 5, BELL[1]); L.set(hx - 1, hy + 5, BELL[2]); L.set(hx - 2, hy + 6, BELL[0]); }
    put(p, L, 0); outline(p);
    if (Q.egg) sparkle(p, bcx - 5, bcy + 3);
    return p;
  }
  const front = dir === 'd', bcy = fy - 10 + by;
  if (!front) { const tw = Q.tail; L.line(cx, bcy - 2, cx + tw, bcy + 5, fur[1]); }
  const T = layer(KW, KH); leg(T, cx - 7, lift[2], true); leg(T, cx + 5, lift[3], true); put(L, T, 0);
  const B = layer(KW, KH);
  ball(B, cx + 0.5, bcy, 8.6, 6.4 + Q.breath * 0.4, fur, { rim: true });
  patchesOn(B, S, cx, bcy, front ? 5 : 9);
  put(L, B, 'dk');
  if (!front) { const tw = Q.tail, TT = layer(KW, KH); TT.line(cx, bcy - 3, cx + tw, bcy + 4, fur[1]); TT.set(cx + tw, bcy + 5, S.patch[2]); TT.set(cx + tw + 1, bcy + 5, S.patch[1]); TT.set(cx + tw, bcy + 6, S.patch[1]); put(L, TT, 'dk'); }
  const N = layer(KW, KH); leg(N, cx - 5, lift[0], false); leg(N, cx + 3, lift[1], false); put(L, N, 'dk');
  // head
  const hy = front ? bcy - 3 + Q.head + (Q.tuck ? 3 : 0) : bcy - 7, H = layer(KW, KH);
  if (front) {
    ball(H, cx + 0.5, hy, 5, 4.6, fur, { rim: true });
    patchesOn(H, S, cx, hy, id === 'cow' ? 1 : 4);
    ball(H, cx + 0.5, hy + 4, 3.8, 2.4, MUZ);
    H.set(cx - 1, hy + 4, MUZ[0]); H.set(cx + 2, hy + 4, MUZ[0]); if (Q.mouth) H.hline(cx, cx + 1, hy + 6, MUZ[0]);
  } else ball(H, cx + 0.5, hy, 4.4, 3.4, fur);
  for (const s of [-1, 1]) {
    const ex = s < 0 ? cx - 5 : cx + 6;
    H.poly([[ex, hy - 2], [ex + s * 4, hy - 1 - Q.ear * (s < 0 ? 1 : 0)], [ex, hy + 1]], fur[2]); if (front) H.set(ex + s * 2, hy - 1, MUZ[2]);
    H.set(cx + (s < 0 ? -3 : 4), hy - 4, HORN[1]); H.set(cx + (s < 0 ? -3 : 4), hy - 5, HORN[2]); H.set(cx + (s < 0 ? -4 : 5), hy - 5, HORN[1]);
  }
  put(L, H, 'dk');
  if (front) {
    eyeDot(L, cx - 2, hy - 1, Q); eyeDot(L, cx + 3, hy - 1, Q);
    if (Q.eyes === 'open') { L.set(cx - 2, hy - 1, WHITE); L.set(cx + 3, hy - 1, WHITE); }
    if (!Q.tuck) { L.hline(cx - 2, cx + 3, hy + 7, '#c83a3a'); L.set(cx, hy + 8, BELL[1]); L.set(cx + 1, hy + 8, BELL[2]); L.set(cx, hy + 9, BELL[0]); L.set(cx + 1, hy + 9, BELL[1]); }
  }
  put(p, L, 0); outline(p);
  if (Q.egg) sparkle(p, cx + 7, bcy - 2);
  return p;
}
// small 4-point twinkle (fresh milk ready), drawn after the outline
function sparkle(p, x, y) { p.set(x, y, WHITE); for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) p.set(x + dx, y + dy, '#fff0a0'); p.set(x + 2, y, '#ffe070'); p.set(x - 2, y, '#ffe070'); p.set(x, y - 2, '#ffe070'); p.set(x, y + 2, '#ffe070'); }

export function paintAnimal(id, anim, dir, f) { return ANIMAL_SPECS[id].kind === 'cow' ? paintCow(id, anim, dir, f) : paintBird(id, anim, dir, f); }
for (const id of ANIMAL_IDS) registerBaker('creatures', A => {
  const cow = ANIMAL_SPECS[id].kind === 'cow';
  for (const anim in ANIMAL_ANIMS) for (const d of DIRS) for (let f = 0; f < ANIMAL_ANIMS[anim]; f++) bake(A, `a:${id}:${anim}:${d}:${f}`, paintAnimal(id, anim, d, f), cow ? KX : CX, cow ? KY : CY);
  bakeDone();
});
