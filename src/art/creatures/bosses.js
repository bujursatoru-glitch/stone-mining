// Boss sprites (owner: ART creatures). Bakes b:<id>:<anim>:<f> (single facing; the engine flips for
// left sweeps) per CONTRACTS §16: idle 4, move 6, slam 8 (impact 5), sweep 6 (impact 3), summon 6,
// hurt 2, die 8, intro 8 (frame 0 = dormant in its arena), enrage 4. Frames up to 80x80, feet anchored.
//   ember_golem  — a hunched basalt colossus split by molten cracks, furnace grate in its chest.
//   deep_warden  — the hooded guardian of the Mythic Vein: stone mask, cyan brow crystal, mossy stone
//                  pauldrons, floating stone hands and violet vein light running through its robe.
import { registerBaker } from '../../render/atlas.js';
import { PixelCanvas } from '../pixel.js';
import { reg, glowRamp, ball, oval, put, layer, limb, bevel, outline, dissolve, bake, bakeDone, h2, mix, hexOf, pack, BOSS_ANIMS, WHITE } from './kit.js';

const BW = 84, BH = 84, BX = 42, BY = 80;

// --- shared: molten / vein crack networks ---------------------------------------------------------
// Deterministic branching random walks (relative coordinates), cached per seed.
const crackCache = new Map();
function crackNet(seed, len, branches, dirA = 0, spread = 1.3) {
  const key = seed * 1000 + len * 10 + branches; let c = crackCache.get(key); if (c) return c;
  c = [];
  const walk = (x, y, a, n, depth, s) => {
    for (let i = 0; i < n; i++) {
      a += (h2(i, s, seed) - 0.5) * spread; x += Math.cos(a); y += Math.sin(a);
      c.push([Math.round(x), Math.round(y), depth]);
      if (depth < branches && h2(i, s + 9, seed) < 0.16) walk(x, y, a + (h2(i, s, seed + 3) < 0.5 ? 0.9 : -0.9), Math.floor(n * 0.45), depth + 1, s * 7 + i);
    }
  };
  walk(0, 0, dirA, len, 0, 1);
  crackCache.set(key, c); return c;
}
// Draw a crack net onto the opaque pixels of L (centre x,y). heat 0..1.5 brightens the core.
function drawCracks(L, x, y, net, R, heat, bleed = true) {
  const hot = heat > 1.05 ? R[4] : heat > 0.6 ? R[3] : heat > 0.25 ? R[2] : R[1];
  for (const [dx, dy, depth] of net) {
    const X = x + dx, Y = y + dy; if (!L.opaque(X, Y)) continue;
    L.set(X, Y, depth ? (heat > 0.6 ? R[2] : R[1]) : hot);
    if (bleed && heat > 0.3 && !depth) for (const [ox, oy] of [[1, 0], [0, 1]]) if (L.opaque(X + ox, Y + oy)) L.blend(X + ox, Y + oy, R[1], 0.5 * Math.min(1, heat));
  }
}
function desat(p, k, tint = '#6a6670') {
  if (k <= 0) return p;
  const t = pack(tint), tr = t & 255, tg = (t >>> 8) & 255, tb = (t >>> 16) & 255;
  for (let i = 0; i < p.data.length; i++) {
    const v = p.data[i]; const a = v >>> 24; if (!a) continue;
    const r = v & 255, g = (v >>> 8) & 255, b = (v >>> 16) & 255, l = (r * 0.3 + g * 0.55 + b * 0.15) / 255;
    const gr = tr * (0.35 + l * 1.1), gg = tg * (0.35 + l * 1.1), gb = tb * (0.35 + l * 1.1);
    const R = Math.min(255, Math.round(r + (gr - r) * k)), Gc = Math.min(255, Math.round(g + (gg - g) * k)), B = Math.min(255, Math.round(b + (gb - b) * k));
    p.data[i] = ((a << 24) | (B << 16) | (Gc << 8) | R) >>> 0;
  }
  return p;
}

// Emissive crescent smear along an ellipse (cx,cy,rx,ry) from angle t0 (faint tail) to t1 (bright head).
// Thickness grows toward the head; blends over the body so a frontal swipe reads in front of it.
function smearArc(p, cx, cy, rx, ry, t0, t1, R, thick, amt = 1) {
  const n = Math.ceil(Math.abs(t1 - t0) * rx * 1.6);
  for (let i = 0; i <= n; i++) {
    const u = i / n, t = t0 + (t1 - t0) * u, c = Math.cos(t), sn = Math.sin(t), w = 1 + Math.round(u * u * (thick - 1));
    for (let j = 0; j < w; j++) {
      const x = Math.round(cx + c * (rx - j)), y = Math.round(cy + sn * (ry - j));
      const col = j === 0 ? (u > 0.72 ? R[4] : u > 0.35 ? R[3] : R[2]) : (j === w - 1 && w > 2 ? R[1] : R[2]);
      p.blend(x, y, col, Math.min(1, (0.25 + 0.85 * u) * amt) * (p.opaque(x, y) ? 0.8 : 1));
    }
  }
}

// ======================================================================================================
// EMBER GOLEM
// ======================================================================================================
const BAS = reg(['#140a10', '#2c1a1e', '#482c2a', '#6c4434', '#94644a']);
const BAS2 = reg(['#140a10', '#3a2420', '#5e3e30', '#86583e', '#b48058']);       // lit plates
const MAGMA = glowRamp('#6a1810', '#f0641c', '#fff2a0');
const FIRE = reg(['#5a0e08', '#c8361a', '#f6862a', '#ffc85a', '#fff6c8']);
const EYE_G = ['#ffb43a', '#fff0a0', '#ffffff'];

function golemPose(anim, f) {
  const cx = BX;
  const Q = { by: 0, bx: 0, lf: [cx - 22, BY - 13], rf: [cx + 22, BY - 13], lfoot: 0, rfoot: 0, head: 0, eyes: 'open', glow: 0.55, furnace: 0.5, sink: 0, kneel: 0, roar: 0, smear: 0, twist: 0 };
  switch (anim) {
    case 'idle': Q.by = [0, 0, 1, 1][f]; Q.glow = [0.5, 0.62, 0.72, 0.6][f]; Q.furnace = [0.45, 0.6, 0.7, 0.55][f]; Q.lf[1] += Q.by; Q.rf[1] += Q.by; if (f === 3) Q.eyes = 'dim'; break;
    case 'move': {
      const s = [1, 1, 0, -1, -1, 0][f]; Q.lfoot = s > 0 ? [0, 3, 0, 0, 0, 0][f] + (f === 1 ? 0 : 0) : 0; Q.rfoot = [0, 0, 0, 0, 3, 0][f];
      Q.lfoot = [2, 4, 0, 0, 0, 0][f]; Q.by = [0, -1, 1, 0, -1, 1][f]; Q.bx = [1, 1, 0, -1, -1, 0][f];
      Q.lf = [cx - 22 + [ -2, -3, -1, 2, 3, 1][f], BY - 13 + Q.by]; Q.rf = [cx + 22 + [2, 3, 1, -2, -3, -1][f], BY - 13 + Q.by]; Q.glow = 0.65; break;
    }
    case 'slam': {
      const up = [[-20, -26], [-16, -38], [-10, -52], [-7, -58], [-7, -60], [-8, -4], [-9, -4], [-14, -9]][f];
      Q.lf = [cx + up[0], BY + up[1]]; Q.rf = [cx - up[0], BY + up[1]];
      Q.by = [0, -1, -2, -3, -3, 4, 3, 1][f]; Q.head = [0, -1, -1, -2, -2, 2, 1, 0][f];
      Q.glow = [0.6, 0.75, 0.9, 1.05, 1.2, 1.4, 1.0, 0.75][f]; Q.furnace = Q.glow; Q.eyes = f >= 3 && f <= 5 ? 'blaze' : 'open';
      if (f === 5 || f === 6) { Q.lf = [cx - 9, BY - 5]; Q.rf = [cx + 9, BY - 5]; }
      break;
    }
    case 'sweep': {
      const r = [[-6, -24], [-12, -30], [2, -28], [32, -17], [29, -12], [24, -13]][f];
      Q.rf = [cx + r[0], BY + r[1]]; Q.lf = [cx - 20 - [0, 1, 1, 2, 1, 0][f], BY - 15];
      Q.bx = [-2, -3, 0, 4, 3, 1][f]; Q.twist = [-1, -1, 0, 1, 1, 0][f]; Q.glow = [0.7, 0.9, 1.0, 1.3, 0.9, 0.7][f]; Q.eyes = f === 3 ? 'blaze' : 'open';
      Q.smear = f === 3 ? 1 : f === 4 ? 0.5 : 0; break;
    }
    case 'summon': {
      const a = [[-24, -30], [-27, -42], [-28, -48], [-24, -20], [-23, -16], [-22, -13]][f];
      Q.lf = [cx + a[0], BY + a[1]]; Q.rf = [cx - a[0], BY + a[1]]; Q.head = [0, -1, -2, 0, 0, 0][f];
      Q.furnace = [0.7, 1.0, 1.4, 1.2, 0.8, 0.6][f]; Q.glow = [0.7, 0.9, 1.2, 1.1, 0.8, 0.6][f]; Q.roar = f === 2 ? 1 : 0; Q.eyes = f === 2 ? 'blaze' : 'open'; Q.by = [0, -1, -2, 1, 0, 0][f]; break;
    }
    case 'hurt': Q.by = f ? 1 : 2; Q.bx = f ? -1 : -2; Q.head = f ? 0 : 1; Q.eyes = 'shut'; Q.glow = f ? 0.8 : 1.15; Q.lf = [cx - 24, BY - 16]; Q.rf = [cx + 24, BY - 16]; break;
    case 'enrage': Q.lf = [cx - 30, BY - 40 - (f & 1)]; Q.rf = [cx + 30, BY - 40 - ((f + 1) & 1)]; Q.head = -2; Q.roar = 1; Q.eyes = 'blaze'; Q.glow = [1.1, 1.4, 1.2, 1.45][f]; Q.furnace = 1.4; Q.by = -2 + (f & 1); break;
    case 'intro': {
      Q.sink = [26, 26, 24, 17, 10, 4, 0, 0][f]; Q.eyes = f === 0 ? 'off' : f === 1 ? 'dim' : f >= 6 ? 'blaze' : 'open';
      Q.glow = [0.12, 0.25, 0.45, 0.6, 0.7, 0.8, 1.0, 1.3][f]; Q.furnace = Q.glow;
      if (f >= 6) { Q.lf = [cx - 29, BY - 36]; Q.rf = [cx + 29, BY - 36]; Q.head = -2; Q.roar = f === 7 ? 1 : 0; }
      else if (f >= 3) { Q.lf = [cx - 24, BY - 20]; Q.rf = [cx + 24, BY - 20]; }
      break;
    }
    case 'die': Q.kneel = Math.min(1, f / 2); Q.by = Math.round(Q.kneel * 8); Q.head = 2; Q.eyes = f < 2 ? 'shut' : 'dim'; Q.glow = [1.2, 1.35, 1.5, 1.2, 0.9, 0.6, 0.3, 0.1][f];
      Q.lf = [cx - 18, BY - 4]; Q.rf = [cx + 19, BY - 4]; Q.lfoot = 0; break;
  }
  return Q;
}
function rockPart(L, R, heat, seed, cx, cy, len = 10) { bevel(L, R, { depth: 2 }); drawCracks(L, cx, cy, crackNet(seed, len, 2, h2(seed, 1) * 6.28), MAGMA, heat); }
function paintGolem(Q) {
  const p = new PixelCanvas(BW, BH), cx = BX + Q.bx, by = Q.by;
  const hipY = BY - 15 + by;
  // legs (kneeling: left shin flat on the ground)
  for (const s of [-1, 1]) {
    const Lg = layer(BW, BH), lift = s < 0 ? Q.lfoot : Q.rfoot, lx = BX + s * 9;
    if (Q.kneel && s < 0) { Lg.poly([[lx - 5, hipY], [lx + 5, hipY], [lx + 7, BY - 1], [lx - 8, BY - 1]], BAS[2]); }
    else {
      Lg.poly([[lx - 6, hipY - 2], [lx + 6, hipY - 2], [lx + 6, BY - 5 - lift], [lx - 6, BY - 5 - lift]], BAS[2]);
      Lg.poly([[lx - 8 + (s < 0 ? -1 : 1), BY - 6 - lift], [lx + 8 + (s < 0 ? -1 : 1), BY - 6 - lift], [lx + 9, BY - lift], [lx - 9, BY - lift]], BAS[2]);
    }
    rockPart(Lg, BAS, Q.glow * 0.8, 20 + s, lx, BY - 9, 7);
    Lg.hline(lx - 5, lx + 5, BY - 7 - lift, BAS[1]);                                 // knee plate seam
    put(p, Lg, 'dk');
  }
  // torso
  const ty = BY - 32 + by, T = layer(BW, BH);
  T.poly([[cx - 10, hipY + 2], [cx + 10, hipY + 2], [cx + 13, ty + 6], [cx - 13, ty + 6]], BAS[2]);   // waist
  ball(T, cx + 0.5 + Q.twist, ty, 17, 12.5, BAS, { rim: true });
  bevel(T, BAS2, { depth: 1, hi: false, dark: 1 });
  // chest plates (lit, top-left)
  T.paint((x, y, v) => (v >>> 24 && y < ty - 6 && x < cx + 4 && h2(x >> 2, y >> 2, 5) < 0.55 ? pack(BAS2[3]) : null));
  drawCracks(T, cx - 9, ty + 2, crackNet(31, 16, 2, -0.6), MAGMA, Q.glow);
  drawCracks(T, cx + 8, ty - 3, crackNet(32, 14, 2, 2.4), MAGMA, Q.glow);
  drawCracks(T, cx + 2, hipY, crackNet(33, 9, 1, -1.8), MAGMA, Q.glow);
  // furnace grate in the chest
  const fx = cx + Q.twist - 4, fy = ty - 3, k = Q.furnace;
  T.rect(fx - 1, fy - 1, 11, 9, BAS[0]);
  for (let y = 0; y < 7; y++) for (let x = 0; x < 9; x++) { const hot = (y / 7) + h2(x, y, 7) * 0.4; T.set(fx + x, fy + y, k > 1.1 && hot > 0.35 ? FIRE[4] : hot > 0.75 ? FIRE[3] : hot > 0.4 ? FIRE[2] : k > 0.6 ? FIRE[2] : FIRE[1]); }
  for (let x = 1; x < 9; x += 3) T.vline(fx + x, fy - 1, fy + 7, BAS[1]);
  T.hline(fx - 1, fx + 9, fy - 2, BAS2[4]);
  put(p, T, 'dk');
  // shoulders (boulders) + head
  const shY = BY - 41 + by;
  for (const s of [-1, 1]) {
    const S = layer(BW, BH), sx = cx + s * 16;
    ball(S, sx + 0.5, shY, 8.6, 7, BAS, { rim: true });
    S.paint((x, y, v) => (v >>> 24 && y < shY - 2 && ((x - sx) * s < 3) && h2(x >> 1, y >> 1, 9 + s) < 0.6 ? pack(BAS2[3]) : null));
    drawCracks(S, sx - s * 2, shY + 1, crackNet(40 + s, 9, 1, s < 0 ? 3.6 : -0.6), MAGMA, Q.glow);
    put(p, S, 'dk');
  }
  const hy = BY - 47 + by + Q.head, H = layer(BW, BH);
  ball(H, cx + 0.5, hy, 6, 5, BAS, { rim: true });
  H.hline(cx - 5, cx + 5, hy - 2, BAS[1]); H.hline(cx - 4, cx + 4, hy - 3, BAS2[4]);                      // brow ridge
  const eyeC = Q.eyes === 'blaze' ? [EYE_G[2], EYE_G[1]] : Q.eyes === 'open' ? [EYE_G[1], EYE_G[0]] : Q.eyes === 'dim' ? [MAGMA[2], MAGMA[1]] : null;
  for (const s of [-1, 1]) { const ex = cx + (s < 0 ? -4 : 2); if (Q.eyes === 'shut') H.hline(ex, ex + 2, hy, MAGMA[1]); else if (eyeC) { H.hline(ex, ex + 2, hy - 1, eyeC[0]); H.set(ex + (s < 0 ? 2 : 0), hy - 1, eyeC[1]); H.hline(ex, ex + 2, hy, BAS[0]); } else H.hline(ex, ex + 2, hy - 1, BAS[0]); }
  if (Q.roar) { H.rect(cx - 2, hy + 2, 5, 2, BAS[0]); H.hline(cx - 1, cx + 1, hy + 3, FIRE[3]); } else H.hline(cx - 2, cx + 2, hy + 3, BAS[1]);
  drawCracks(H, cx + 3, hy - 3, crackNet(50, 5, 0, -1.2), MAGMA, Q.glow);
  put(p, H, 'dk');
  // arms (upper arm from shoulder, forearm to fist), drawn over the body
  for (const [s, F] of [[-1, Q.lf], [1, Q.rf]]) {
    const A = layer(BW, BH), sx = cx + s * 17, sy = shY + 3;
    const fxx = F[0], fyy = F[1];
    const ex = Math.round((sx + fxx) / 2 + s * 5), ey = Math.round((sy + fyy) / 2 + (fyy < sy ? 0 : 2));
    limb(A, sx, sy, ex, ey, 8, BAS); limb(A, ex, ey, Math.round(fxx), Math.round(fyy), 9, BAS);
    rockPart(A, BAS, Q.glow * 0.9, 60 + s, ex, ey, 8);
    // fist: a massive knuckled boulder
    const Fi = layer(BW, BH);
    ball(Fi, fxx + 0.5, fyy, 7, 6, BAS, { rim: true });
    for (let i = -1; i <= 1; i++) { const kx = Math.round(fxx + i * 3.5), ky = Math.round(fyy + (fyy < BY - 30 ? -4 : 4)); Fi.set(kx, ky, BAS[1]); }
    Fi.paint((x, y, v) => (v >>> 24 && y < fyy - 2 && x < fxx + 1 && h2(x >> 1, y >> 1, 70 + s) < 0.6 ? pack(BAS2[4]) : null));
    drawCracks(Fi, Math.round(fxx) + 2 * s, Math.round(fyy), crackNet(70 + s, 7, 1, 1.4), MAGMA, Q.glow);
    put(A, Fi, 'dk');
    put(p, A, 'dk');
  }
  // dormant: sunk into a rubble mound
  if (Q.sink) {
    const s = Q.sink, d = p.data;
    for (let y = BH - 1; y >= 0; y--) for (let x = 0; x < BW; x++) { const sy = y - s; d[y * BW + x] = sy >= 0 && y < BY - 3 ? d[sy * BW + x] : 0; }
    const M = layer(BW, BH);
    ball(M, BX + 0.5, BY - 1, 26, 8, BAS, { clip: (x, y) => y > BY });
    for (let i = 0; i < 18; i++) { const x = BX - 22 + Math.round(h2(i, 1, 3) * 44), y = BY - 5 + Math.round(h2(i, 2, 3) * 4); ball(M, x, y, 2 + h2(i, 3, 3) * 2.5, 1.6 + h2(i, 4, 3) * 1.4, BAS2); }
    bevel(M, BAS, { depth: 1 });
    if (Q.glow > 0.3) drawCracks(M, BX - 6, BY - 3, crackNet(90, 14, 2, 0.2), MAGMA, Q.glow * 0.8);
    put(p, M, 'dk');
  }
  return p;
}
// post (not outlined): sweep smear arc and rising embers over hot frames
function golemPost(p, Q, anim, f) {
  if (Q.smear) {
    const [fx, fy] = Q.rf;
    smearArc(p, BX, fy - 6, 31, 10, Q.smear > 0.7 ? 2.7 : 1.3, Q.smear > 0.7 ? 0.45 : 0.6, FIRE, 5, Q.smear > 0.7 ? 1 : 0.6);
    if (Q.smear > 0.7) { p.set(Math.round(fx) + 8, Math.round(fy) - 2, WHITE); p.set(Math.round(fx) + 9, Math.round(fy) - 1, FIRE[3]); }
  }
  if (Q.glow > 1 || Q.roar) for (let i = 0; i < 7; i++) { const x = BX - 18 + Math.round(h2(i, f, 41) * 36), y = BY - 50 - Math.round(h2(f, i, 42) * 14); if (!p.opaque(x, y)) p.set(x, y, i % 2 ? FIRE[3] : FIRE[4]); }
}

// ======================================================================================================
// DEEP WARDEN
// ======================================================================================================
const ROBE = reg(['#0c081c', '#1c1636', '#2c244e', '#41386a', '#5c5288']);
const VOID = reg(['#06040e', '#0e0a1c', '#16102a', '#221a3c', '#2e2450']);
const WSTONE = reg(['#1e1c26', '#3a3844', '#5a5864', '#7e7c86', '#a6a2a8']);
const WMOSS = reg(['#102418', '#1e4026', '#2e6234', '#4a8a44', '#78b85a']);
const WMASK = reg(['#3a3238', '#7e7470', '#b0a69c', '#d6ccbe', '#f6eee0']);
const VEINR = glowRamp('#6a28a8', '#c060ff', '#ffe0fa');
const CYAN = ['#1a6a8a', '#4ad0f0', '#c8fbff', '#ffffff'];

function wardenPose(anim, f) {
  const cx = BX;
  const Q = { by: 0, lh: [cx - 21, BY - 24], rh: [cx + 21, BY - 24], lean: 0, eyes: 'open', glow: 0.6, crystal: 0.6, stone: 0, collapse: 0, hood: 0, runes: 0, smear: 0, fist: 0, sway: f & 3 };
  switch (anim) {
    case 'idle': Q.by = [0, -1, -2, -1][f]; Q.lh[1] += [0, -1, -1, 0][f]; Q.rh[1] += [-1, 0, 0, -1][f]; Q.glow = [0.55, 0.65, 0.75, 0.65][f]; if (f === 3) Q.eyes = 'dim'; break;
    case 'move': Q.by = [0, -1, -2, -2, -1, 0][f]; Q.lean = 1; Q.lh = [cx - 20, BY - 22 + [0, 1, 2, 1, 0, -1][f]]; Q.rh = [cx + 22, BY - 26 - [0, 1, 2, 1, 0, -1][f]]; Q.sway = f; Q.glow = 0.7; break;
    case 'slam': {
      const u = [[-20, -32], [-17, -44], [-13, -56], [-11, -62], [-11, -64], [-10, -5], [-11, -6], [-16, -14]][f];
      Q.lh = [cx + u[0], BY + u[1]]; Q.rh = [cx - u[0], BY + u[1]]; Q.fist = 1;
      Q.by = [0, -1, -2, -3, -3, 2, 1, 0][f]; Q.glow = [0.7, 0.8, 0.95, 1.1, 1.25, 1.4, 1.0, 0.8][f]; Q.crystal = Q.glow; Q.eyes = f >= 3 && f <= 5 ? 'blaze' : 'open'; break;
    }
    case 'sweep': {
      const r = [[-4, -30], [-10, -36], [4, -32], [32, -20], [29, -16], [23, -22]][f];
      Q.rh = [cx + r[0], BY + r[1]]; Q.lh = [cx - 22, BY - 26]; Q.lean = [-1, -2, 0, 2, 2, 1][f]; Q.fist = f >= 2 && f <= 4 ? 1 : 0;
      Q.glow = [0.7, 0.9, 1.0, 1.3, 0.9, 0.7][f]; Q.eyes = f === 3 ? 'blaze' : 'open'; Q.smear = f === 3 ? 1 : f === 4 ? 0.5 : 0; break;
    }
    case 'summon': {
      const a = [[-24, -34], [-27, -46], [-28, -52], [-27, -50], [-24, -36], [-22, -26]][f];
      Q.lh = [cx + a[0], BY + a[1]]; Q.rh = [cx - a[0], BY + a[1]]; Q.runes = [0.3, 0.7, 1, 1, 0.6, 0.2][f];
      Q.glow = [0.7, 1.0, 1.3, 1.2, 0.9, 0.7][f]; Q.crystal = 0.6 + Q.runes; Q.eyes = f === 2 || f === 3 ? 'blaze' : 'open'; Q.by = [0, -1, -3, -3, -1, 0][f]; break;
    }
    case 'hurt': Q.by = f ? 0 : 1; Q.lean = f ? -1 : -2; Q.eyes = 'shut'; Q.glow = f ? 0.9 : 1.2; Q.lh = [cx - 24, BY - 30]; Q.rh = [cx + 24, BY - 30]; break;
    case 'enrage': Q.lh = [cx - 29, BY - 46 - (f & 1)]; Q.rh = [cx + 29, BY - 46 - ((f + 1) & 1)]; Q.hood = 1; Q.eyes = 'blaze'; Q.glow = [1.1, 1.4, 1.2, 1.45][f]; Q.crystal = 1.4; Q.by = -2 + (f & 1); Q.runes = f & 1 ? 0.8 : 0.5; Q.fist = 1; break;
    case 'intro': {
      Q.stone = [1, 0.9, 0.7, 0.5, 0.3, 0.15, 0, 0][f]; Q.eyes = f === 0 ? 'off' : f < 3 ? 'dim' : 'open'; if (f === 7) Q.eyes = 'blaze';
      Q.by = [14, 14, 12, 9, 5, 2, 0, -1][f]; Q.glow = [0, 0.2, 0.4, 0.6, 0.7, 0.8, 1.0, 1.2][f]; Q.crystal = [0, 0.4, 0.7, 0.8, 0.9, 1, 1.2, 1.4][f];
      if (f < 3) { Q.lh = [cx - 15, BY - 4]; Q.rh = [cx + 15, BY - 4]; } else if (f < 6) { Q.lh = [cx - 20, BY - 14 - (f - 3) * 4]; Q.rh = [cx + 20, BY - 14 - (f - 3) * 4]; }
      else { Q.lh = [cx - 28, BY - 42]; Q.rh = [cx + 28, BY - 42]; Q.runes = f === 7 ? 1 : 0.5; }
      break;
    }
    case 'die': Q.collapse = [0, 0.15, 0.35, 0.55, 0.72, 0.85, 0.94, 1][f]; Q.eyes = f < 3 ? 'shut' : 'off'; Q.glow = [1.2, 1.0, 0.8, 0.6, 0.45, 0.3, 0.2, 0.1][f]; Q.crystal = [1.3, 1.1, 0.9, 0.8, 0.6, 0.5, 0.4, 0.3][f];
      Q.lh = [cx - 19, BY - 20 + Math.round(Q.collapse * 17)]; Q.rh = [cx + 20, BY - 20 + Math.round(Q.collapse * 17)]; Q.stone = Q.collapse * 0.6; break;
  }
  return Q;
}
function stoneHand(L, x, y, s, fist, glow, stone) {
  const H = layer(BW, BH);
  ball(H, x + 0.5, y, 5.4, 4.6, WSTONE, { rim: true });
  if (fist) { for (let i = -1; i <= 1; i++) H.set(Math.round(x + i * 2.5), Math.round(y + 3), WSTONE[1]); }
  else for (let i = 0; i < 3; i++) { const fx = Math.round(x - 3 + i * 3), fy = Math.round(y + 4); H.rect(fx, fy, 2, 3 + (i === 1 ? 1 : 0), WSTONE[2]); H.set(fx, fy, WSTONE[3]); H.set(fx + 1, fy + 2 + (i === 1 ? 1 : 0), WSTONE[1]); }
  H.set(Math.round(x + s * 5), Math.round(y - 1), WSTONE[3]); H.set(Math.round(x + s * 5), Math.round(y), WSTONE[2]);   // thumb
  drawCracks(H, Math.round(x), Math.round(y), crackNet(100 + (s > 0 ? 1 : 0), 7, 1, 0.8), VEINR, glow * (1 - stone));
  put(L, H, 'dk');
}
function paintWarden(Q) {
  const p = new PixelCanvas(BW, BH), cx = BX + Q.lean, k = Q.collapse;
  const by = Q.by + Math.round(k * 22), top = BY - 58 + by;
  const hemY = Math.min(BY - 4, BY - 6 + Q.by + Math.round(k * 4));
  // robe with tattered hem (strands sway)
  const R = layer(BW, BH), wide = 15 + Math.round(k * 7);
  R.poly([[cx - 9, top + 16], [cx + 10, top + 16], [BX + wide + 1, hemY], [BX - wide, hemY]], ROBE[2]);
  for (let i = -wide + 1; i < wide; i += 2) { const len = 2 + ((i * 7 + 13) % 5) + ((i + Q.sway) & 1), x = BX + i; for (let j = 0; j < len; j++) { const y = hemY + j; if (y > BY) break; R.set(x + (j > 2 ? ((i + Q.sway) & 1 ? 1 : 0) : 0), y, j === len - 1 ? ROBE[1] : ROBE[2]); } }
  for (let y = 0; y < BH; y++) for (let x = 0; x < BW; x++) { if (!R.opaque(x, y)) continue; if (!R.opaque(x - 1, y) || !R.opaque(x - 2, y)) R.set(x, y, ROBE[3]); else if (!R.opaque(x + 1, y) || !R.opaque(x + 2, y) || !R.opaque(x + 3, y)) R.set(x, y, ROBE[1]); }
  // fold lines
  for (const fx of [-6, 5]) R.line(cx + fx, top + 20, BX + fx * 2, hemY - 1, null).forEach(([x, y]) => { if (R.opaque(x, y)) R.set(x, y, ROBE[1]); });
  // front opening: the void, threaded by the mythic vein
  R.poly([[cx - 2, top + 17], [cx + 3, top + 17], [BX + 7, hemY], [BX - 6, hemY]], VOID[2]);
  for (let i = 0; i < 6; i++) { const x = Math.round(BX - 4 + h2(i, 5, 7) * 9), y = Math.round(top + 24 + h2(i, 6, 7) * (hemY - top - 26)); if (R.get(x, y) === pack(VOID[2])) R.set(x, y, i % 2 ? CYAN[1] : VEINR[3]); }
  const vh = Q.glow > 1.05 ? VEINR[4] : Q.glow > 0.6 ? VEINR[3] : VEINR[2];
  for (let y = top + 19; y < hemY - 1; y++) {                                     // one sinuous seam
    const t = (y - top) / (hemY - top), x = Math.round(cx + (BX - cx) * t + Math.sin(y * 0.42) * 1.6);
    if (!R.opaque(x, y)) continue; R.set(x, y, vh);
    if (R.opaque(x + 1, y)) R.blend(x + 1, y, VEINR[2], 0.65); if (R.opaque(x - 1, y)) R.blend(x - 1, y, VEINR[1], 0.6);
  }
  for (const [ox, oy, a, sd] of [[-1, 27, 2.4, 121], [1, 35, 0.8, 122], [-1, 43, 2.5, 123], [8, 24, 1.3, 124], [-8, 30, 1.9, 125]]) drawCracks(R, cx + ox, top + oy, crackNet(sd, oy > 26 && Math.abs(ox) < 2 ? 6 : 5, 0, a, 0.5), VEINR, Q.glow * 0.75, false);
  put(p, R, 'dk');
  // mossy stone pauldrons
  for (const s of [-1, 1]) {
    const S = layer(BW, BH), sx = cx + s * 11, sy = top + 17;
    ball(S, sx + 0.5, sy, 7.4, 5.4, WSTONE, { rim: true });
    ball(S, sx + 0.5, sy - 2, 7, 3, WMOSS, { clip: (x, y) => y > sy - 2 + (h2(x, 3, 5 + s) < 0.35 ? 2 : 0) || !S.opaque(x, y) });
    for (let x = sx - 6; x <= sx + 6; x += 3) if (S.opaque(x, sy - 5)) S.set(x, sy - 5, WMOSS[4]);
    put(p, S, 'dk');
  }
  // hood
  const H = layer(BW, BH), hy = top + 9;
  ball(H, cx + 0.5, hy, 9.4, 9.6, ROBE, { rim: true });
  H.poly([[cx - 4, hy - 7], [cx + 1 - Q.hood * 3, top - 3 - Q.hood * 2], [cx + 6, hy - 6]], ROBE[3]);
  H.set(cx, top - 1, ROBE[4]); H.set(cx - 1, top + 1, ROBE[4]);
  oval(H, cx + 0.5, hy + 1, 6, 6.6, VOID[1]);                                    // hood opening
  put(p, H, 'dk');
  // stone mask + brow crystal + eyes
  const M = layer(BW, BH), my = hy + 1.5 + Math.round(k * 2);
  ball(M, cx + 0.5, my, 4.4, 5.4, WMASK);
  M.set(cx - 2, my + 3, WMASK[1]); M.set(cx + 3, my + 3, WMASK[1]); M.hline(cx - 1, cx + 2, my + 4, WMASK[1]);
  if (k > 0.5) { M.line(cx + 2, Math.round(my) - 4, cx, Math.round(my) + 1, WMASK[0]); }                  // cracked mask
  put(p, M, 0);
  const ey = Math.round(my) - 1;
  for (const s of [-1, 1]) {
    const ex = cx + (s < 0 ? -3 : 2);
    if (Q.eyes === 'shut') p.hline(ex, ex + 1, ey + 1, WMASK[0]);
    else if (Q.eyes === 'off') p.hline(ex, ex + 1, ey, WMASK[1]);
    else { const c = Q.eyes === 'blaze' ? CYAN[3] : Q.eyes === 'dim' ? CYAN[1] : CYAN[2]; p.hline(ex, ex + 1, ey, c); p.set(ex + (s < 0 ? 1 : 0), ey + 1, CYAN[1]); }
  }
  const cyy = Math.round(my) - 6, ck = Q.crystal;
  p.set(cx, cyy - 1, ck > 1 ? CYAN[3] : CYAN[2]); p.set(cx + 1, cyy - 1, CYAN[1]); p.set(cx, cyy, CYAN[2]); p.set(cx + 1, cyy, ck > 0.5 ? CYAN[2] : CYAN[1]); p.set(cx, cyy + 1, CYAN[1]); p.set(cx + 1, cyy + 1, CYAN[0]); p.set(cx - 1, cyy, CYAN[1]); p.set(cx + 2, cyy, CYAN[0]);
  if (ck <= 0.1) for (const [x, y] of [[cx, cyy - 1], [cx + 1, cyy - 1], [cx, cyy], [cx + 1, cyy], [cx, cyy + 1], [cx + 1, cyy + 1], [cx - 1, cyy], [cx + 2, cyy]]) p.set(x, y, WSTONE[2]);
  // floating stone hands
  stoneHand(p, Q.lh[0], Q.lh[1], -1, Q.fist, Q.glow, Q.stone); stoneHand(p, Q.rh[0], Q.rh[1], 1, Q.fist, Q.glow, Q.stone);
  if (Q.stone) desat(p, Q.stone, '#6e6a78');
  return p;
}
function wardenPost(p, Q, anim, f) {
  // brow crystal glint + rune circles + sweep smear: emissive, never outlined
  if (Q.crystal > 0.9) { const k = Q.by + Math.round(Q.collapse * 22), y = BY - 58 + k + 9 + 1 - 6 - 1 + 1; for (const [dx, dy] of [[0, -3], [0, 3], [-3, 0], [3, 0]]) if (!p.opaque(BX + Q.lean + dx, y + dy)) p.blend(BX + Q.lean + dx, y + dy, CYAN[2], 0.75); }
  if (Q.runes) for (const H of [Q.lh, Q.rh]) {
    const r = 6 + Q.runes * 3; for (let i = 0; i < 16; i++) { const a = i / 16 * 6.283 + f * 0.4, x = Math.round(H[0] + Math.cos(a) * r), y = Math.round(H[1] + Math.sin(a) * r * 0.5); if (!p.opaque(x, y) && (i % 4 !== 3)) p.set(x, y, i % 4 === 0 ? VEINR[4] : VEINR[3]); }
  }
  if (Q.smear) {
    const [fx, fy] = Q.rh;
    smearArc(p, BX, fy - 5, 32, 10, Q.smear > 0.7 ? 2.7 : 1.3, Q.smear > 0.7 ? 0.42 : 0.6, VEINR, 5, Q.smear > 0.7 ? 1 : 0.6);
    if (Q.smear > 0.7) { p.set(Math.round(fx) + 7, Math.round(fy) - 1, WHITE); p.set(Math.round(fx) + 8, Math.round(fy), VEINR[4]); }
  }
  if (anim === 'die' && f >= 2) for (let i = 0; i < 10; i++) { const x = BX - 16 + Math.round(h2(i, f, 51) * 32), y = BY - 20 - Math.round(h2(f, i, 52) * 30) - f * 2; if (!p.opaque(x, y)) p.set(x, y, i % 3 ? VEINR[3] : CYAN[2]); }
}

// ======================================================================================================
const BOSS_ART = {
  ember_golem: { pose: golemPose, paint: paintGolem, post: golemPost, die: 'crumble', mote: '#ffb53a' },
  deep_warden: { pose: wardenPose, paint: paintWarden, post: wardenPost, die: 'fade', mote: '#c060ff' },
};
export function paintBoss(id, anim, f) {
  const def = BOSS_ART[id]; const Q = def.pose(anim, f);
  let p = def.paint(Q); outline(p);
  if (anim === 'die' && f >= 3) p = dissolve(p, (f - 2) / 5.5, def.die, { feet: BY, mote: def.mote, seed: 23, cx: BX });
  def.post(p, Q, anim, f);
  return p;
}
for (const id in BOSS_ART) registerBaker('creatures', A => {
  for (const anim in BOSS_ANIMS) for (let f = 0; f < BOSS_ANIMS[anim]; f++) bake(A, `b:${id}:${anim}:${f}`, paintBoss(id, anim, f), BX, BY);
  bakeDone();
});
