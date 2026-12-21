// Monsters part B (owner: ART creatures): mossling, magma_crab, sand_skink, dust_wisp, ice_golemite.
// Conventions as in mon_a.js: paint(p, dir, P) into a FW x FH frame, feet at (FX, FY), s faces right.
import { reg, glowRamp, ball, oval, put, layer, limb, bevel, h2, mix, INK, WHITE } from './kit.js';
import { FW, FH, FX, FY, monEye } from './mon_a.js';
import { MONSTERS_C } from './mon_c.js';

// facing offsets: forward shift along the facing direction
const fw = (dir, v) => (dir === 's' ? [v, 0] : dir === 'd' ? [0, v] : [0, -v]);
// shaded stubby leg (2-3 px wide): lit left column, shaded right column
function stub(L, x, y0, y1, w, R) {
  for (let y = y0; y <= y1; y++) for (let i = 0; i < w; i++) L.set(x + i, y, i === 0 ? R[3] : i === w - 1 ? R[1] : R[2]);
  L.set(x, y1, R[2]);
}
// common motion parameters for ground monsters
function gpose(P, dir) {
  let fwd = 0, by = P.bob || 0, sq = 1, head = 0, sw = 0, lift = [0, 0, 0, 0];
  if (P.anim === 'idle') by = [0, 0, 1, 0][P.f];
  if (P.anim === 'move') { sw = [1, 0, -1, 0][P.f]; lift = [[1, 0, 0, 1], [0, 0, 0, 0], [0, 1, 1, 0], [0, 0, 0, 0]][P.f]; by = [0, -1, 0, -1][P.f]; }
  if (P.wind) { fwd = -Math.round(1 + P.wind); by = 1; head = 1; lift = P.wind > 0.8 ? [1, 0, 0, 0] : [0, 0, 0, 0]; }
  if (P.strike) { fwd = Math.round(3 * P.strike); sq = 1 + 0.1 * P.strike; head = -1; lift = [1, 1, 0, 0]; }
  if (P.hurt) { fwd = -Math.round(2 * P.hurt); head = -1; by = -1; }
  return { fwd, by, sq, head, sw, lift };
}

// ======================================================================================================
// MOSSLING — a mossy boulder-boar from Mosslight: stone body, moss blanket, glowcap on its back, tusks
// ======================================================================================================
const MOSS = reg(['#14301e', '#2a5a34', '#468a42', '#72b456', '#b0dc7a']);
const MSTONE = reg(['#1c2026', '#363c42', '#565e5e', '#7a847e', '#a4ae9e']);
const SNOUT = reg(['#1c2026', '#5a625e', '#7e8880', '#a4ae9e', '#c8d0bc']);
const GCAP = glowRamp('#14605e', '#34c0a8', '#e0fff0');
const TUSK = ['#9a8a6a', '#e8dcc0', '#fff8e4'];
const AMBER = ['#5a2a08', '#ffb43a', '#fff0b0'];
function mossOver(L, cx, cy, rx, ry, line, drip = true) {
  // moss blanket: re-shade body pixels above a wavy line with the moss ramp
  ball(L, cx, cy, rx + 0.3, ry + 0.3, MOSS, { clip: (x, y) => !L.opaque(x, y) || y > line(x) + (drip && h2(x, 7) < 0.3 ? 2 : 0) });
  for (let x = Math.floor(cx - rx); x <= cx + rx; x++) { const y = Math.round(line(x)); if (h2(x, 3) < 0.35 && L.opaque(x, y - 1)) L.set(x, y - 1, MOSS[4]); }
}
function glowcap(L, x, y, P, small = false) {
  L.set(x, y, '#d8d0b0'); L.set(x, y - 1, '#f0ead0');
  ball(L, x + 0.5, y - 2.5, small ? 2.4 : 3, small ? 1.8 : 2.1, GCAP);
  L.set(x - 1, y - 3, WHITE); if (P.glow > 0.5) L.set(x + 1, y - 2, GCAP[4]);
  L.set(x + 2, y - 2, GCAP[3]);
}
function paintMossling(p, dir, P) {
  const g = gpose(P, dir), [ox, oy] = fw(dir, g.fwd);
  const cx = FX + ox, by = g.by + oy, L = layer(FW, FH);
  if (dir === 's') {
    const cy = FY - 6 + by;
    stub(L, cx - 5 + g.sw, FY - 3, FY - g.lift[2], 2, MSTONE); stub(L, cx + 2 - g.sw, FY - 3, FY - g.lift[1], 2, MSTONE);   // far legs
    L.paint((x, y, v) => (v >>> 24 ? MSTONE[1] : null));
    const B = layer(FW, FH);
    ball(B, cx - 1, cy, 7.2 * g.sq, 5, MSTONE, { rim: true });
    ball(B, cx + 5, cy + 1 + g.head, 3, 2.6, SNOUT);                                   // snout
    mossOver(B, cx - 1, cy, 7.2 * g.sq, 5, x => cy - 1 + Math.sin(x * 0.9) * 0.8 + (x > cx + 3 ? 1 : 0));
    B.set(cx + 7, cy + 1 + g.head, MSTONE[0]); B.set(cx + 8, cy + 1 + g.head, MSTONE[3]);
    put(L, B, 'dk');
    const hy = cy + g.head;
    L.set(cx + 7, hy + 3, TUSK[1]); L.set(cx + 8, hy + 2, TUSK[2]); L.set(cx + 8, hy + 3, TUSK[0]);       // tusk
    if (P.eyes === 'shut') { L.set(cx + 4, hy - 1, AMBER[0]); L.set(cx + 5, hy, AMBER[0]); }
    else if (!P.blink) { L.set(cx + 4, hy - 1, P.eyes === 'angry' ? AMBER[2] : AMBER[1]); L.set(cx + 5, hy - 1, AMBER[0]); L.set(cx + 4, hy - 2, MOSS[1]); if (P.eyes === 'angry') L.set(cx + 5, hy - 2, MOSS[1]); }
    else L.set(cx + 4, hy - 1, MOSS[1]);
    if (P.mouth) { L.set(cx + 7, hy + 2, '#2a1418'); L.set(cx + 6, hy + 2, '#2a1418'); }
    const N = layer(FW, FH);
    stub(N, cx - 4 - g.sw, FY - 3, FY - g.lift[3], 3, MSTONE); stub(N, cx + 3 + g.sw, FY - 3, FY - g.lift[0], 3, MSTONE);
    put(L, N, 'dk');
    glowcap(L, cx - 3, cy - 5, P);
    put(p, L, 0); return;
  }
  const front = dir === 'd', cy = FY - 7 + by;
  stub(L, cx - 6, FY - 3, FY - g.lift[2], 2, MSTONE); stub(L, cx + 4, FY - 3, FY - g.lift[3], 2, MSTONE);
  L.paint((x, y, v) => (v >>> 24 ? MSTONE[1] : null));
  const B = layer(FW, FH);
  ball(B, cx, cy, 7.4 * g.sq, 5.6, MSTONE, { rim: true });
  mossOver(B, cx, cy, 7.4 * g.sq, 5.6, front ? (x => cy - 1 + Math.sin(x * 1.1) * 0.7) : (x => cy + 2 + Math.sin(x * 1.1) * 0.7));
  put(L, B, 'dk');
  if (front) {
    const hy = cy + 1 + g.head;
    const S = layer(FW, FH); ball(S, cx + 0.5, hy + 1.5, 3.2, 2.2, SNOUT); S.set(cx - 1, hy + 2, MSTONE[1]); S.set(cx + 1, hy + 2, MSTONE[1]); put(L, S, 'dk');
    for (const s of [-1, 1]) { const tx = cx + s * 4 - (s > 0 ? 1 : 0); L.set(tx, hy + 2, TUSK[1]); L.set(tx + s, hy + 1, TUSK[2]); L.set(tx, hy + 3, TUSK[0]); }
    monEye(L, cx - 4, hy - 2, P, -1, { iris: AMBER[0], glint: AMBER[2], w: 2, h: 1, brow: MOSS[0], glow: AMBER[1] });
    monEye(L, cx + 2, hy - 2, P, 1, { iris: AMBER[0], glint: AMBER[2], w: 2, h: 1, brow: MOSS[0], glow: AMBER[1] });
    if (P.mouth) { L.set(cx, hy + 4, '#2a1418'); L.set(cx - 1, hy + 4, '#2a1418'); }
  } else { L.set(cx, cy + 5, MOSS[3]); L.set(cx - 1, cy + 5, MOSS[2]); L.set(cx, cy + 6, MOSS[2]); }  // tail tuft
  const N = layer(FW, FH);
  stub(N, cx - 4, FY - 2, FY - g.lift[0], 3, MSTONE); stub(N, cx + 2, FY - 2, FY - g.lift[1], 3, MSTONE);
  put(L, N, 'dk');
  glowcap(L, cx - 3, cy - 4, P);
  if (!front) { L.set(cx + 3, cy - 3, MOSS[4]); L.set(cx + 4, cy - 2, MOSS[3]); }
  put(p, L, 0);
}

// ======================================================================================================
// MAGMA CRAB — basalt carapace veined with lava, crimson pincers, periscope eyes
// ======================================================================================================
const CRAB = reg(['#2a0a12', '#6a1a22', '#a8342c', '#d8643c', '#f6a060']);
const CSHELL = reg(['#140a10', '#2a1a22', '#422b30', '#604442', '#86655c']);
const LAVA = glowRamp('#7a1a0a', '#ff7a1a', '#fff0a0');
const CEYE = ['#3a1a08', '#ffd84a', '#fff8d0'];
function claw(L, x, y, side, open, R, big = 1) {
  const C = layer(L.w, L.h);
  ball(C, x, y, 3.2 * big, 2.6 * big, R, { rim: true });
  // pincer fingers: upper (movable) and lower
  const gap = open ? 2 : 0;
  for (let i = 0; i < 3; i++) { C.set(Math.round(x + side * (2 + i)), Math.round(y - 2 - gap * 0.5 - (i === 2 ? 1 : 0)), i === 2 ? R[1] : R[3]); C.set(Math.round(x + side * (2 + i)), Math.round(y - 1 - gap * 0.5), R[2]); }
  for (let i = 0; i < 2; i++) C.set(Math.round(x + side * (2 + i)), Math.round(y + 1 + gap * 0.5), R[2]);
  C.set(Math.round(x + side * 4), Math.round(y + 1 + gap * 0.5), R[1]);
  C.set(Math.round(x - side * 1), Math.round(y - 1), R[4]);
  put(L, C, 'dk');
}
function crabLegs(L, cx, cy, side, P, n = 3, far = false) {
  const tone = far ? CRAB[1] : CRAB[2];
  for (let i = 0; i < n; i++) {
    const ph = P.anim === 'move' ? ((P.f + i) & 1) : 0;
    const bx = cx + side * (4 + i * 1.5), kx = cx + side * (8 + i * 1.5), ky = cy - 1 - ph + i, fx = cx + side * (9 + i * 1.6), fy = FY - (P.anim === 'move' && ph ? 1 : 0);
    L.line(Math.round(bx), cy + 1 + i, Math.round(kx), ky, tone); L.line(Math.round(kx), ky, Math.round(fx), fy, tone);
    L.set(Math.round(kx), ky - 1, far ? CRAB[2] : CRAB[3]);
  }
}
function cracks(L, cx, cy, P, seed) {
  // forking lava fissures over the shell, brighter with P.glow
  const hot = P.glow > 0.6 ? LAVA[4] : LAVA[3];
  const paths = [[[-5, 0], [-3, -1], [-1, 1], [1, 0]], [[1, 0], [3, -2], [5, -1]], [[1, 0], [2, 2]], [[-3, -1], [-4, -3]]];
  for (const pth of paths) for (let i = 0; i + 1 < pth.length; i++) L.line(cx + pth[i][0], cy + pth[i][1], cx + pth[i + 1][0], cy + pth[i + 1][1], null).forEach(([x, y], k) => { if (L.opaque(x, y)) L.set(x, y, k % 3 === 1 ? hot : LAVA[2]); });
  L.set(cx + 1, cy, LAVA[4]);
}
function paintCrab(p, dir, P) {
  const g = gpose(P, dir), [ox, oy] = fw(dir, Math.round(g.fwd * 0.6));
  const cx = FX + ox, cy = FY - 6 + g.by + oy, L = layer(FW, FH);
  const raise = P.wind ? -2 - Math.round(P.wind * 2) : P.strike ? 1 : P.hurt ? -1 : [0, 0, -1, 0][P.f & 3] * (P.anim === 'idle' ? 1 : 0);
  const open = P.wind > 0.8 || (P.anim === 'idle' && P.f === 2) || P.hurt > 0;
  if (dir === 's') {
    crabLegs(L, cx, cy, -1, P, 3, true); crabLegs(L, cx + 1, cy, 1, P, 2, true);
    claw(L, cx + 6 + (P.strike ? 2 : 0), cy - 2 + raise, 1, open, CRAB, 0.85);                               // far claw
    const B = layer(FW, FH);
    ball(B, cx, cy + 1, 7.2, 4.6, CRAB);                                                                  // underside
    ball(B, cx - 0.5, cy - 0.5, 7, 4.2, CSHELL, { rim: true, clip: (x, y) => y > cy + 1 });
    for (let x = cx - 6; x <= cx + 6; x++) if (B.opaque(x, cy + 2)) B.set(x, cy + 2, x % 2 ? LAVA[2] : LAVA[1]);  // glowing seam
    cracks(B, cx - 1, cy - 2, P, 1);
    put(L, B, 'dk');
    L.set(cx + 3, cy - 5, CRAB[2]); L.set(cx + 3, cy - 6, CRAB[2]); L.set(cx + 4, cy - 7, CEYE[1]); L.set(cx + 3, cy - 7, CEYE[2]); L.set(cx + 4, cy - 6, CEYE[0]);
    if (P.eyes === 'shut') { L.set(cx + 4, cy - 7, CEYE[0]); L.set(cx + 3, cy - 7, CEYE[0]); }
    crabLegs(L, cx - 1, cy + 1, -1, { anim: P.anim, f: P.f + 1 }, 2);
    claw(L, cx + 8 + (P.strike ? 3 : 0), cy + 1 + raise, 1, open, CRAB, 1.05);
    put(p, L, 0); return;
  }
  const front = dir === 'd';
  crabLegs(L, cx, cy, -1, P); crabLegs(L, cx, cy, 1, { anim: P.anim, f: P.f + 1 });
  const B = layer(FW, FH);
  ball(B, cx, cy + 1, 8.2, 4.8, CRAB);
  ball(B, cx, cy - 0.5, 8, front ? 4.2 : 4.8, CSHELL, { rim: true, clip: (x, y) => front && y > cy + 1 });
  if (front) { for (let x = cx - 7; x <= cx + 7; x++) if (B.opaque(x, cy + 2)) B.set(x, cy + 2, x % 2 ? LAVA[2] : LAVA[1]); }
  cracks(B, cx, cy - 2, P, 2);
  if (!front) cracks(B, cx - 2, cy + 1, P, 3);
  put(L, B, 'dk');
  for (const s of [-1, 1]) {                                                              // eye stalks
    const x = cx + s * 2 - (s > 0 ? 1 : 0), y = cy - 5 + (P.hurt ? 1 : 0);
    L.set(x, y + 1, CRAB[2]); L.set(x, y, CRAB[3]);
    if (P.eyes === 'shut') { L.set(x, y - 1, CEYE[0]); L.set(x + s, y - 1, CEYE[0]); }
    else { L.set(x, y - 1, CEYE[1]); L.set(x + s, y - 1, CEYE[1]); L.set(x, y - 2, CEYE[2]); L.set(x + s, y - 2, CEYE[1]); if (front) L.set(x + s, y - 1, CEYE[0]); }
  }
  if (front) { L.set(cx - 1, cy + 3, '#2a0a12'); L.set(cx, cy + 3, '#2a0a12'); L.set(cx + 1, cy + 3, CRAB[3]); if (P.mouth) { L.set(cx - 1, cy + 4, LAVA[3]); L.set(cx, cy + 4, '#2a0a12'); } }
  const sy = front ? (P.strike ? 3 : 0) : (P.strike ? -2 : 0);
  claw(L, cx - 10, cy - 1 + raise + sy, -1, open, CRAB); claw(L, cx + 10, cy - 1 + raise + sy, 1, open, CRAB);
  put(p, L, 0);
}

// ======================================================================================================
// SAND SKINK — banded desert lizard; flares an orange neck frill as its bite telegraph
// ======================================================================================================
const SKIN = reg(['#3a2412', '#8a5a2a', '#c8964a', '#e8c070', '#fbe8b0']);
const BAND = '#7a4a22', BELLY = '#f4e2b4';
const FRILL = reg(['#5a1a10', '#b8442a', '#ec7a3a', '#ffb060', '#ffe0a0']);
const SPINE = '#d0602a';
function frill(L, x, y, r, dir) {
  // fan of spokes around the neck
  if (r <= 0) return;
  const F = layer(L.w, L.h);
  if (dir === 's') { oval(F, x, y, 2 + r * 0.6, 2.5 + r, FRILL[2]); }
  else oval(F, x, y, 3 + r, 2 + r * 0.6, FRILL[2]);
  for (let yy = 0; yy < F.h; yy++) for (let xx = 0; xx < F.w; xx++) {
    if (!F.opaque(xx, yy)) continue; const a = Math.atan2(yy - y, xx - x), d = Math.hypot(xx - x, yy - y);
    if (Math.abs(Math.sin(a * 4)) < 0.25) F.set(xx, yy, FRILL[3]); else if (d > r + 1.2) F.set(xx, yy, FRILL[1]);
  }
  put(L, F, 'dk');
}
function paintSkink(p, dir, P) {
  const g = gpose(P, dir); const L = layer(FW, FH);
  const fr = P.wind ? (P.wind > 0.8 ? 3 : 2) : P.strike ? 2 : 0, open = P.wind > 0.8 || P.strike > 0.5 || P.hurt > 0;
  const tongue = P.anim === 'idle' && P.f === 2;
  const tail = P.anim === 'move' ? [1, 0, -1, 0][P.f] : P.anim === 'idle' ? [0, 1, 1, 0][P.f] : 0;
  if (dir === 's') {
    const st = Math.round(g.fwd), cy = FY - 4 + (P.wind ? 0 : 0), cx = FX + st;
    // tail: tapering S-curve behind
    for (let i = 0; i < 11; i++) { const x = cx - 6 - i, y = cy + 1 + Math.round(Math.sin(i * 0.5 + tail) * 1.2 * (i / 10)); const w = i < 4 ? 2 : 1; for (let k = 0; k < w; k++) L.set(x, y - k, k ? SKIN[3] : (i % 3 === 0 ? BAND : SKIN[2])); }
    // far legs
    for (const [lx, l] of [[cx - 3, g.lift[2]], [cx + 4, g.lift[1]]]) { L.set(lx - g.sw, cy + 1, SKIN[1]); L.set(lx - g.sw + 1, cy + 2 - l, SKIN[1]); L.set(lx - g.sw + 1, cy + 3 - l, SKIN[1]); }
    const B = layer(FW, FH);
    ball(B, cx - 1, cy - 0.5, 6.4, 2.8, SKIN, { rim: true });
    for (let x = cx - 6; x <= cx + 4; x += 3) for (let y = cy - 3; y <= cy; y++) if (B.opaque(x, y) && B.get(x, y) !== 0) B.set(x, y, BAND);
    for (let x = cx - 5; x <= cx + 4; x++) if (B.opaque(x, cy + 2)) B.set(x, cy + 2, BELLY);
    const hx = cx + 7 + (P.strike ? 1 : 0), hy = cy - 1 - (P.wind ? 1 : 0);
    put(L, B, 'dk');
    frill(L, hx - 2, hy, fr, 's');
    const H = layer(FW, FH);
    ball(H, hx, hy, 3.4, 2.3, SKIN);
    if (open) { H.set(hx + 2, hy + 1, '#5a1a1a'); H.set(hx + 3, hy + 1, '#5a1a1a'); H.set(hx + 3, hy + 2, SKIN[2]); H.set(hx + 2, hy + 2, SKIN[1]); }
    put(L, H, 'dk');
    for (let x = cx - 4; x <= cx + 3; x += 2) L.set(x, cy - 4 + (x % 4 === 0 ? 0 : 1), SPINE);              // dorsal spines
    if (P.eyes === 'shut') { L.set(hx, hy - 1, INK); L.set(hx + 1, hy - 1, INK); }
    else if (!P.blink) { L.set(hx, hy - 1, INK); L.set(hx + 1, hy - 1, WHITE); L.set(hx, hy - 2, SKIN[1]); }
    if (tongue) { L.set(hx + 4, hy + 1, '#e04a5a'); L.set(hx + 5, hy, '#e04a5a'); L.set(hx + 5, hy + 2, '#e04a5a'); }
    for (const [lx, l] of [[cx - 4, g.lift[3]], [cx + 3, g.lift[0]]]) { const x = lx + g.sw; L.set(x, cy + 2, SKIN[2]); L.set(x + 1, cy + 3 - l, SKIN[2]); L.set(x + 1, cy + 4 - l, SKIN[1]); L.set(x + 2, cy + 4 - l, SKIN[1]); }
    put(p, L, 0); return;
  }
  // top-down front/back: body extends away from the camera, legs splayed sideways
  const front = dir === 'd', cx = FX, s = front ? 1 : -1;
  const hy = front ? FY - 3 + g.fwd : FY - 15 - g.fwd;       // head position (near camera = low)
  const by = front ? FY - 8 : FY - 9;                          // body centre
  const ty0 = front ? FY - 13 : FY - 4;
  // tail
  for (let i = 0; i < 9; i++) { const y = front ? ty0 - i : ty0 + Math.min(i, 3); const x = cx + Math.round(Math.sin(i * 0.55 + tail) * (i / 3)) + (front ? 0 : i > 3 ? i - 3 : 0); L.set(x, y, i % 3 === 0 ? BAND : SKIN[2]); if (i < 4) L.set(x + 1, y, SKIN[1]); }
  // legs (4, splayed)
  const legs = [[-1, by + 3 * s, g.lift[0]], [1, by + 3 * s, g.lift[1]], [-1, by - 3 * s, g.lift[2]], [1, by - 3 * s, g.lift[3]]];
  for (const [side, ly, l] of legs) { const x0 = cx + side * 3 - (side > 0 ? 0 : 1), x1 = cx + side * 6; L.line(x0, ly, x1, ly - 1 + l, SKIN[1]); L.set(x1, ly + l, SKIN[2]); L.set(x1 + side, ly - 1 + l, SKIN[1]); }
  const B = layer(FW, FH);
  ball(B, cx + 0.5, by, 3.4, 5.2, SKIN, { rim: true });
  for (let y = by - 4; y <= by + 4; y += 3) for (let x = cx - 2; x <= cx + 3; x++) if (B.opaque(x, y)) B.set(x, y, BAND);
  if (!front) for (let y = by - 4; y <= by + 3; y += 2) B.set(cx + (y & 1), y, SPINE);
  put(L, B, 'dk');
  if (front) frill(L, cx + 0.5, hy - 1, fr, 'd');
  const H = layer(FW, FH);
  ball(H, cx + 0.5, hy, 3, 2.4, SKIN);
  if (front) {
    if (P.eyes === 'shut') { H.set(cx - 2, hy - 1, INK); H.set(cx + 3, hy - 1, INK); }
    else if (!P.blink) { H.set(cx - 2, hy - 1, INK); H.set(cx + 3, hy - 1, INK); H.set(cx - 2, hy - 2, WHITE); H.set(cx + 3, hy - 2, WHITE); }
    if (open) { H.set(cx, hy + 1, '#5a1a1a'); H.set(cx + 1, hy + 1, '#5a1a1a'); H.set(cx, hy + 2, '#e04a5a'); }
    else H.set(cx, hy + 1, SKIN[1]);
    if (tongue) { H.set(cx, hy + 2, '#e04a5a'); H.set(cx + 1, hy + 3, '#e04a5a'); H.set(cx, hy + 3, '#e04a5a'); }
  } else { H.set(cx, hy - 1, SKIN[4]); H.set(cx + 1, hy, BAND); }
  put(L, H, 'dk');
  if (!front && fr) frill(L, cx + 0.5, hy + 1, fr - 1, 'd');
  put(p, L, 0);
}

// ======================================================================================================
// DUST WISP — a hooded swirl of desert sand around an amber relic core
// ======================================================================================================
const DUST = reg(['#4a3018', '#8a6438', '#c8a064', '#e8cc90', '#fff0c8']);
const CORE = glowRamp('#a8601a', '#ffc05a', '#fffbe0');
function paintWisp(p, dir, P) {
  const L = layer(FW, FH);
  const t = P.f / 4, bob = P.anim === 'idle' || P.anim === 'move' ? [0, -1, -1, 0][P.f] : 0;
  const grow = P.wind ? 0.6 + P.wind * 0.6 : P.strike ? 0.4 : 0;
  const lean = P.strike ? 2 : P.hurt ? -1 : 0, [lx, ly] = dir === 's' ? [lean, 0] : [0, dir === 'd' ? lean * 0.5 : -lean * 0.5];
  const cx = FX + lx, cy = FY - 10 + bob + ly;
  // swirling tail: spiral of sand streaks below the hood
  const T = layer(FW, FH);
  for (let i = 0; i < 18; i++) {
    const a = i * 0.55 + t * Math.PI * 2, r = 4.5 - i * 0.22, x = cx + Math.cos(a) * r, y = cy + 4 + i * 0.42;
    T.set(Math.round(x), Math.round(y), i % 3 === 0 ? DUST[3] : DUST[2]); if (i < 9) T.set(Math.round(x) + 1, Math.round(y), DUST[1]);
  }
  put(L, T, 0);
  // hood body
  const B = layer(FW, FH);
  ball(B, cx + 0.5, cy, 5.2 + grow, 5.6 + grow * 0.6, DUST, { rim: true });
  B.poly([[cx - 4, cy + 2], [cx + 5, cy + 2], [cx + 2, cy + 8], [cx - 1, cy + 7]], DUST[2]);
  // hood tip swept back
  const tip = dir === 's' ? -1 : 0;
  B.set(cx + tip, cy - 6 - Math.round(grow), DUST[3]); B.set(cx + tip - 1, cy - 7 - Math.round(grow), DUST[3]); B.set(cx + tip - 2, cy - 7 - Math.round(grow), DUST[2]);
  // streak bands
  for (let x = cx - 4; x <= cx + 5; x++) { const y = cy - 2 + Math.round(Math.sin(x * 0.8 + t * 6) * 1); if (B.opaque(x, y)) B.set(x, y, DUST[3]); const y2 = cy + 3 + Math.round(Math.sin(x * 0.7 - t * 6)); if (B.opaque(x, y2)) B.set(x, y2, DUST[1]); }
  put(L, B, 'dk');
  if (dir !== 'u') {
    // face hollow + glowing eyes
    const fx = dir === 's' ? cx + 2 : cx + 0.5, F = layer(FW, FH);
    oval(F, fx, cy - 1, dir === 's' ? 2.6 : 3.4, 2.4, '#3a2410');
    put(L, F, 0);
    const ex = dir === 's' ? [Math.round(fx), Math.round(fx) + 2] : [Math.round(fx) - 2, Math.round(fx) + 1];
    for (const x of ex) { if (P.eyes === 'shut') L.set(x, cy - 1, CORE[2]); else if (P.blink) L.set(x, cy, CORE[1]); else { L.set(x, cy - 1, CORE[4]); L.set(x, cy, CORE[2]); } }
    if (P.eyes === 'angry') { L.set(ex[0], cy - 2, '#3a2410'); L.set(ex[1], cy - 2, '#3a2410'); }
  }
  // amber relic core in the chest, pulsing
  const k = P.glow || 0, ccy = cy + 4;
  if (dir !== 'u' || k > 0.5) {
    const cxc = dir === 's' ? cx + 2 : cx;
    L.set(cxc, ccy, k > 0.6 ? CORE[4] : CORE[3]); L.set(cxc + 1, ccy, CORE[2]); L.set(cxc, ccy + 1, CORE[2]); L.set(cxc + 1, ccy + 1, CORE[1]);
    if (k > 0.6) { L.blend(cxc - 1, ccy, CORE[3], 0.6); L.blend(cxc + 2, ccy, CORE[3], 0.6); L.blend(cxc, ccy - 1, CORE[3], 0.6); }
  }
  // orbiting pebbles / gathered sand ring when charging
  const orb = [[Math.cos(t * 6.28) * 8, Math.sin(t * 6.28) * 3], [Math.cos(t * 6.28 + 3.1) * 8, Math.sin(t * 6.28 + 3.1) * 3]];
  for (const [x, y] of orb) { const X = Math.round(cx + x), Y = Math.round(cy + 2 + y); if (!L.opaque(X, Y) || y > 0) { L.set(X, Y, DUST[1]); L.set(X + 1, Y, DUST[2]); L.set(X, Y - 1, DUST[3]); } }
  if (grow > 0.5) for (let i = 0; i < 14; i++) { const a = i / 14 * 6.28 + P.f, X = Math.round(cx + Math.cos(a) * (9 + grow * 2)), Y = Math.round(cy + Math.sin(a) * (6 + grow)); if (!L.opaque(X, Y)) L.set(X, Y, i % 2 ? DUST[3] : CORE[3]); }
  put(p, L, 0);
}

// ======================================================================================================
// ICE GOLEMITE — stocky golem of packed snow and blue ice, shard crystals, glowing core
// ======================================================================================================
const ICE = reg(['#16284a', '#2c5288', '#4a86bc', '#86c0e4', '#d4f2fc']);
const SNOW = reg(['#3a4a6a', '#8aa2c4', '#c4d8ec', '#eef6fc', '#ffffff']);
const IROCK = reg(['#1a1e30', '#343a54', '#525a78', '#747e9c', '#9aa4bc']);
const ICORE = glowRamp('#2a8ac8', '#7ae8ff', '#f0ffff');
const ICED = reg(['#0e1a34', '#16284a', '#2c5288', '#4a86bc', '#86c0e4']);
// faceted crystal shard (triangle) leaning outward: lit left face, shaded right face
function shard(L, x, y, h, lean, R, w = 2) {
  const S = layer(L.w, L.h);
  S.poly([[x - w, y + 1], [x + lean + 0.5, y - h], [x + w + 1, y + 1]], R[3]);
  for (let yy = 0; yy < S.h; yy++) for (let xx = 0; xx < S.w; xx++) { if (!S.opaque(xx, yy)) continue; const tip = x + lean * (y - yy) / h; if (xx > tip + 0.4) S.set(xx, yy, R[2]); if (!S.opaque(xx - 1, yy)) S.set(xx, yy, R[4]); }
  put(L, S, 'dk');
}
function paintGolemite(p, dir, P) {
  const L = layer(FW, FH);
  let arm = 0, crouch = 0, step = 0;              // arm: 0 rest, 1 shoulder, 2 overhead, 3 slammed
  if (P.anim === 'idle') crouch = [0, 0, 1, 0][P.f];
  if (P.anim === 'move') { step = [1, 0, -1, 0][P.f]; crouch = [0, 1, 0, 1][P.f]; }
  if (P.wind) arm = P.wind > 0.8 ? 2 : 1;
  if (P.strike) { arm = P.strike > 0.5 ? 3 : 1; crouch = P.strike > 0.5 ? 2 : 0; }
  if (P.hurt) crouch = -1;
  const cx = FX, side = dir === 's', front = dir === 'd', back = dir === 'u';
  const ty = FY - 10 + crouch;                     // torso centre
  // legs: short pillars of frozen stone
  for (const [s, st] of [[-1, step], [1, -step]]) {
    const lx = side ? cx - 2 + s * 2 + st : cx + (s < 0 ? -6 : 3), lift = P.anim === 'move' && st > 0 ? 1 : 0;
    const Lg = layer(FW, FH); Lg.rect(lx, FY - 5, 4, 6 - lift, IROCK[2]); Lg.rect(lx - 1, FY - 1 - lift, 6, 2, IROCK[2]); bevel(Lg, IROCK); put(L, Lg, 'dk');
  }
  const armPos = s => {
    if (arm === 2) return [cx + s * 4, ty - 13];
    if (arm === 1) return [cx + s * 11, ty - 6];
    if (arm === 3) return side ? [cx + 9 + (s > 0 ? 2 : -3), FY - 3] : [cx + s * 7, back ? ty - 3 : FY - 2];
    return [cx + s * 11, ty + 3 + (P.anim === 'idle' ? [0, 0, 1, 0][P.f] : 0) + (P.anim === 'move' ? s * step : 0)];
  };
  const drawArm = (s, far) => {
    const [fx, fy] = armPos(s), A = layer(FW, FH);
    const shx = side ? cx + (s > 0 ? 4 : -2) : cx + s * 7, shy = ty - 4;
    limb(A, shx, shy, Math.round(fx), Math.round(fy), 4, far ? ICED : IROCK, { tone: far ? 1 : 2 });
    ball(A, fx, fy, 3.8, 3.4, far ? ICED : ICE, { rim: true });
    if (!far) { A.set(Math.round(fx) - 2, Math.round(fy) - 2, ICE[4]); A.set(Math.round(fx) - 1, Math.round(fy) - 3, ICE[4]); A.set(Math.round(fx), Math.round(fy) + 1, ICE[1]); A.set(Math.round(fx) - 1, Math.round(fy) + 1, ICE[1]); }
    put(L, A, 'dk');
  };
  if (side) drawArm(-1, true);
  if (arm === 2 && !back) { drawArm(-1, false); drawArm(1, false); }
  if (back && !side) { shard(L, cx - 3, ty - 4, 7, -1, ICE); shard(L, cx + 3, ty - 5, 8, 1, ICE); }
  // torso: a chunky rounded block of blue ice with a frosted mantle
  const T = layer(FW, FH);
  ball(T, cx + 0.5, ty, side ? 7.2 : 8.4, 7, ICE, { rim: true });
  for (const [x, y] of [[-4, 2], [3, -1], [-1, 4], [5, 3], [-6, -2]]) { const X = cx + x, Y = ty + y; if (T.opaque(X, Y) && T.opaque(X + 1, Y + 1)) { T.set(X, Y, ICE[1]); T.set(X + 1, Y + 1, ICE[1]); T.set(X + 1, Y, ICE[3]); } }
  ball(T, cx - 4.5, ty - 5, 3.4, 2.2, SNOW); ball(T, cx + 5.5, ty - 5, 3.4, 2.2, SNOW);
  if (!side) { const k = P.glow || 0, ky = ty + 1; if (front) { T.set(cx, ky, k > 0.5 ? ICORE[4] : ICORE[3]); T.set(cx + 1, ky, ICORE[3]); T.set(cx, ky + 1, ICORE[2]); T.set(cx + 1, ky + 1, ICORE[2]); T.set(cx - 1, ky, ICORE[1]); T.set(cx + 2, ky + 1, ICORE[1]); T.set(cx, ky - 1, ICORE[1]); T.set(cx + 1, ky + 2, ICORE[1]); } }
  else { const k = P.glow || 0; T.set(cx + 5, ty, k > 0.5 ? ICORE[4] : ICORE[3]); T.set(cx + 6, ty, ICORE[2]); T.set(cx + 5, ty + 1, ICORE[2]); }
  put(L, T, 'dk');
  if (!back) { shard(L, cx - 7, ty - 5, 5, -2, ICE, 1); shard(L, cx + 8, ty - 5, 5, 2, ICE, 1); }
  // head: ice block with a dark visor band and glowing eyes, snow cap
  const H = layer(FW, FH), hx = side ? cx + 2.5 : cx + 0.5, hy = ty - 8 + (P.hurt ? 1 : 0);
  ball(H, hx, hy, side ? 3.6 : 4, 3.2, ICE);
  if (!back) { for (let x = Math.round(hx - (side ? 2 : 3)); x <= Math.round(hx + 3); x++) if (H.opaque(x, hy)) { H.set(x, hy, IROCK[1]); H.set(x, hy + 1, IROCK[0]); } }
  ball(H, hx, hy - 2.5, side ? 3.4 : 3.8, 1.6, SNOW, { clip: (x, y) => y > hy - 2 });
  put(L, H, 'dk');
  if (!back) {
    const ex = side ? [Math.round(hx) + 1] : [Math.round(hx) - 2, Math.round(hx) + 1];
    for (const x of ex) { if (P.eyes === 'shut') L.set(x, hy + 1, ICE[2]); else if (P.blink) L.set(x, hy + 1, ICORE[1]); else { L.set(x, hy, ICORE[4]); L.set(x + (side ? 1 : 0), hy, ICORE[3]); L.set(x, hy + 1, ICORE[2]); } }
    if (P.eyes === 'angry' && !side) { L.set(ex[0] + 1, hy - 1, IROCK[0]); L.set(ex[1] - 1, hy - 1, IROCK[0]); }
  }
  if (!(arm === 2 && !back)) { if (!side) drawArm(-1, false); drawArm(1, false); }
  if (arm === 2 && back) { drawArm(-1, true); drawArm(1, true); }
  put(p, L, 0);
}

export const MONSTERS_B = {
  mossling: { paint: paintMossling, die: 'crumble', flash: '#e8ffd8' },
  magma_crab: { paint: paintCrab, die: 'crumble', flash: '#fff0c0' },
  sand_skink: { paint: paintSkink, die: 'fade', flash: '#fff4d8', mote: '#e8cc90' },
  dust_wisp: { paint: paintWisp, die: 'fade', flash: '#fff8e0', mote: '#e8cc90', fly: true },
  ice_golemite: { paint: paintGolemite, die: 'crumble', flash: '#ffffff' },
  ...MONSTERS_C,
};
