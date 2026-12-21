// Monsters part C (owner: ART creatures): spore_puff, vine_lurker, star_mote, void_hound, warden_shade.
// Conventions as in mon_a.js: paint(p, dir, P) into a FW x FH frame, feet at (FX, FY), s faces right.
import { reg, glowRamp, ball, oval, put, layer, limb, h2, mix, INK, WHITE } from './kit.js';
import { FW, FH, FX, FY, monEye } from './mon_a.js';

// ======================================================================================================
// SPORE PUFF — a drifting bioluminescent puffball with dangling roots and a sleepy face
// ======================================================================================================
const SP = reg(['#0c2828', '#185850', '#26887a', '#46bca0', '#9cf0d0']);
const SPOT = ['#c8fff0', '#ffffff'];
const STEM = reg(['#4a3a40', '#a88e84', '#dcc8b4', '#f2e4d0', '#fff8ec']);
const BLUSH = '#f0909a';
function paintSpore(p, dir, P) {
  const L = layer(FW, FH);
  const bob = P.anim === 'idle' || P.anim === 'move' ? [0, -1, -1, 0][P.f] : 0;
  const inf = P.wind ? 0.8 + P.wind : P.strike ? -0.8 : P.hurt ? -0.4 : [0, 0.2, 0.4, 0.2][P.f & 3] * (P.anim === 'idle' ? 1 : 0);
  const cx = FX, cy = FY - 9 + bob, sway = [0, 1, 0, -1][P.f & 3];
  // dangling root tendrils
  for (const [x0, len, ph] of [[-2, 5, 0], [1, 7, 1], [3, 4, 2]]) {
    for (let i = 0; i < len; i++) { const x = cx + x0 + Math.round(Math.sin(i * 0.8 + ph + sway) * 0.8 * (i / len)); L.set(x, cy + 4 + i, i === len - 1 ? SP[3] : STEM[1]); }
  }
  // stem-face under the cap
  const S = layer(FW, FH); ball(S, cx + 0.5, cy + 2, 4.3, 3, STEM); put(L, S, 'dk');
  // cap
  const C = layer(FW, FH), rx = 7.4 + inf, ry = 5 + inf * 0.6, ccy = cy - 2 - inf * 0.4;
  ball(C, cx + 0.5, ccy, rx, ry, SP, { rim: true, clip: (x, y) => y > ccy + ry * 0.55 });
  for (let x = Math.floor(cx - rx); x <= cx + rx + 1; x++) { const y = Math.round(ccy + ry * 0.55); if (C.opaque(x, y)) C.set(x, y, SP[1]); }  // gill rim
  // glowing spots
  const glow = P.glow > 0.6 || P.wind;
  for (const [dx, dy, s] of [[-4, -2, 1], [1, -4, 1], [4, -1, 0], [-1, 0, 0], [5, -4, 0], [-6, 0, 0]]) {
    const x = Math.round(cx + dx * (rx / 7.4)), y = Math.round(ccy + dy * (ry / 5));
    if (!C.opaque(x, y)) continue; C.set(x, y, glow ? SPOT[1] : SPOT[0]); if (s) { C.set(x + 1, y, SPOT[0]); C.set(x, y + 1, SP[3]); if (glow) { C.set(x + 1, y + 1, SPOT[0]); } }
  }
  put(L, C, 'dk');
  if (dir !== 'u') {
    const fx = dir === 's' ? cx + 2 : cx, ey = cy + 2;
    if (P.eyes === 'open' && !P.blink && !P.wind && !P.strike) { // sleepy curved lids
      L.set(fx - 2, ey, STEM[0]); L.set(fx - 1, ey + 1, STEM[0]); if (dir !== 's') { L.set(fx + 2, ey, STEM[0]); L.set(fx + 1, ey + 1, STEM[0]); } else { L.set(fx + 2, ey, STEM[0]); L.set(fx + 3, ey + 1, STEM[0]); }
    } else if (P.eyes === 'shut') { L.set(fx - 2, ey, STEM[0]); L.set(fx - 1, ey + 1, STEM[0]); L.set(fx - 2, ey + 2, STEM[0]); L.set(fx + 2, ey, STEM[0]); L.set(fx + 1, ey + 1, STEM[0]); L.set(fx + 2, ey + 2, STEM[0]); }
    else { monEye(L, fx - 2, ey, P, -1, { iris: INK, brow: STEM[0] }); monEye(L, fx + 2, ey, P, 1, { iris: INK, brow: STEM[0] }); }
    L.set(fx - 3, ey + 2, BLUSH); L.set(fx + 3, ey + 2, BLUSH);
    if (P.strike || P.hurt) { L.set(fx, ey + 2, STEM[0]); L.set(fx, ey + 3, STEM[0]); } else if (P.wind) { L.set(fx, ey + 2, STEM[1]); }
  }
  // spore burst
  if (P.strike > 0.5 || P.wind > 0.8) for (let i = 0; i < 16; i++) {
    const a = i / 16 * 6.283 + 0.3, r = (P.strike ? 10 : 9) + (i % 3) * 1.6, x = Math.round(cx + Math.cos(a) * r), y = Math.round(cy - 1 + Math.sin(a) * r * 0.7);
    if (!L.opaque(x, y)) L.set(x, y, i % 3 ? SP[3] : SPOT[0]);
  }
  put(p, L, 0);
}

// ======================================================================================================
// VINE LURKER — a crawling pitcher-bulb with a fanged flower mouth and thorned whip vines
// ======================================================================================================
const VL = reg(['#10281a', '#1e4a2a', '#327a3a', '#58a850', '#98d878']);
const PETAL = reg(['#3a0c22', '#8a1e3e', '#c83a58', '#ec6a78', '#ffb0b0']);
const THROAT = glowRamp('#a86a10', '#f2c83a', '#fff6b0');
const THORN = '#e8dcb0';
function vine(L, pts, w = 2) {
  for (let i = 0; i + 1 < pts.length; i++) {
    L.line(Math.round(pts[i][0]), Math.round(pts[i][1]), Math.round(pts[i + 1][0]), Math.round(pts[i + 1][1]), null).forEach(([x, y]) => { L.set(x, y, VL[2]); if (w > 1 && i < pts.length - 2) L.set(x, y + 1, VL[1]); });
    if (i % 2 === 1) L.set(Math.round(pts[i][0]), Math.round(pts[i][1]) - 1, THORN);
  }
}
function curl(x, y, side, len, phase, out = 0) {
  // whip vine as a curling spiral (rest) or a straight lash (out = reach px along a direction)
  const pts = [];
  for (let i = 0; i <= len; i++) { const t = i / len, a = phase + t * 3.4 * (1 - out); const r = (1 - t * 0.5) * 3.5; pts.push([x + side * (t * (4 + out * 10)) + Math.cos(a) * r * (1 - out) * side, y - t * 4 * (1 - out) + Math.sin(a) * r * (1 - out)]); }
  return pts;
}
function paintLurker(p, dir, P) {
  // upright flytrap: ground leaves + root feet, a thick stalk, a spiked trap head; two whip vines
  const L = layer(FW, FH), f = P.f;
  const sway = P.anim === 'idle' ? [0, 1, 0, -1][f] : P.anim === 'move' ? [1, 0, -1, 0][f] : 0;
  let lean = sway * 0.5, open = P.anim === 'idle' ? [0.45, 0.65, 0.85, 0.65][f] : 0.5, snap = 0, rise = 0;
  if (P.wind) { lean = -1.5 - P.wind; open = 0.8 + P.wind * 0.3; rise = 1; }
  if (P.strike > 0.5) { lean = 3; open = 0.1; snap = 1; } else if (P.strike) { lean = 1; open = 0.4; }
  if (P.hurt) { lean = -2; open = 0.15; }
  const cx = FX, side = dir === 's';
  const [lx, ly] = side ? [lean, 0] : dir === 'd' ? [0, lean * 0.6] : [0, -lean * 0.6];
  // root feet (crawl)
  for (const [dx, k] of [[-5, 0], [-2, 1], [2, 2], [5, 3]]) { const lift = P.anim === 'move' && ((k + f) & 1) ? 1 : 0; L.set(cx + dx, FY - lift, VL[1]); L.set(cx + dx + Math.sign(dx), FY - lift, VL[2]); L.set(cx + dx, FY - 1 - lift, VL[1]); }
  // ground leaves (broad, with lit midribs)
  const G = layer(FW, FH);
  const leaf = (x0, y0, x1, y1, w) => { const n = Math.hypot(x1 - x0, y1 - y0), nx = -(y1 - y0) / n, ny = (x1 - x0) / n; G.poly([[x0 + nx * w * 0.4, y0 + ny * w * 0.4], [(x0 + x1) / 2 + nx * w, (y0 + y1) / 2 + ny * w], [x1, y1], [(x0 + x1) / 2 - nx * w, (y0 + y1) / 2 - ny * w], [x0 - nx * w * 0.4, y0 - ny * w * 0.4]], VL[2]); };
  leaf(cx - 1, FY - 2, cx - 10 - sway * 0.5, FY - 3, 2.2); leaf(cx + 1, FY - 2, cx + 10 - sway * 0.5, FY - 3, 2.2);
  if (dir !== 'd') leaf(cx, FY - 3, cx + 1, FY - 9, 1.8);
  for (let y = 0; y < G.h; y++) for (let x = 0; x < G.w; x++) { if (!G.opaque(x, y)) continue; if (!G.opaque(x, y - 1)) G.set(x, y, VL[3]); else if (!G.opaque(x, y + 1)) G.set(x, y, VL[1]); }
  G.line(cx - 2, FY - 2, cx - 9, FY - 3, null).forEach(([x, y]) => G.setIn(x, y, VL[4])); G.line(cx + 2, FY - 2, cx + 9, FY - 3, null).forEach(([x, y]) => G.setIn(x, y, VL[3]));
  put(L, G, 'dk');
  // whip vines behind the stalk
  const lash = P.strike > 0.5 ? 1 : 0;
  if (!(lash && !side)) vine(L, curl(cx - 3, FY - 4, -1, 7, sway * 0.3 + (P.wind ? 1.4 : 0)));
  if (!lash && !side) vine(L, curl(cx + 3, FY - 4, 1, 7, -sway * 0.3 + (P.wind ? 1.4 : 0)));
  // stalk
  const hx = cx + Math.round(lx), hy = FY - 12 - rise + Math.round(ly);
  const S = layer(FW, FH);
  for (let i = 0; i <= 10; i++) { const t = i / 10, x = Math.round(cx + (hx - cx) * t * t), y = Math.round(FY - 2 + (hy + 3 - (FY - 2)) * t); S.set(x - 1, y, VL[3]); S.set(x, y, VL[2]); S.set(x + 1, y, VL[1]); }
  S.set(cx + 2, FY - 6, VL[3]); S.set(cx + 3, FY - 7, VL[3]); S.set(cx + 3, FY - 6, VL[2]);   // little stalk leaf
  put(L, S, 'dk');
  // trap head
  const H = layer(FW, FH);
  if (side) {
    const g = Math.round(open * 4), sx = hx - 1;
    H.poly([[sx - 2, hy + 1], [sx - 1, hy - 3 - g * 0.6], [sx + 4, hy - 3 - g], [sx + 7, hy - 1 - g], [sx + 2, hy]], VL[3]);     // upper lobe
    H.poly([[sx - 2, hy + 1], [sx + 2, hy + 1], [sx + 7, hy + 1 + Math.round(g * 0.5)], [sx + 4, hy + 4], [sx - 1, hy + 4]], VL[2]); // lower lobe
    for (let x = sx; x <= sx + 6; x++) { const yu = hy - 1 - Math.round(g * (x - sx) / 7), yl = hy + 1 + Math.round(g * 0.5 * (x - sx) / 7); if (g > 0) { H.set(x, yu, PETAL[2]); H.set(x, yl, PETAL[1]); } if (x % 2 === 0) { H.set(x + 1, yu - 2 + (g ? 0 : 1), THORN); H.set(x + 1, yl + 2, THORN); } }
    if (g > 1) { H.set(sx + 1, hy, '#2a0814'); H.set(sx + 2, hy, THROAT[3]); }
    H.set(sx, hy - 2, VL[4]); H.set(sx + 1, hy - 3, VL[4]);
  } else if (dir === 'd') {
    const rx = 5.2 + open * 0.6, ry = 3.6 + open * 0.8;
    ball(H, hx + 0.5, hy, rx, ry, VL, { rim: true });
    oval(H, hx + 0.5, hy, rx - 1.6, (ry - 1.4) * Math.max(0.25, open), PETAL[2]);
    oval(H, hx + 0.5, hy + 0.5, rx - 2.6, (ry - 2.2) * Math.max(0.2, open), PETAL[1]);
    if (open > 0.5) { oval(H, hx + 0.5, hy + 0.5, 1.6, 1.1 * open, '#2a0814'); H.set(hx, hy, THROAT[4]); H.set(hx + 1, hy, THROAT[2]); }
    else H.hline(hx - 3, hx + 3, hy, '#5a1424');
    for (let i = 0; i < 12; i++) { const a = i / 12 * 6.283, x = Math.round(hx + 0.5 + Math.cos(a) * (rx + 0.9)), y = Math.round(hy + Math.sin(a) * (ry + 0.9)); if (i % 2 === 0) H.set(x, y, THORN); }
    H.set(hx - 3, hy - 3, VL[4]); H.set(hx - 2, hy - 3, VL[4]);
  } else {
    ball(H, hx + 0.5, hy, 5, 3.4, VL, { rim: true });
    H.line(hx - 3, hy + 1, hx + 4, hy + 1, VL[1]);
    for (let i = 0; i < 12; i++) { const a = i / 12 * 6.283, x = Math.round(hx + 0.5 + Math.cos(a) * 5.9), y = Math.round(hy + Math.sin(a) * 4.3); if (i % 2 === 0 && y < hy + 2) H.set(x, y, THORN); }
  }
  put(L, H, 'dk');
  if (snap && !side) { const yy = dir === 'd' ? hy + 5 : hy - 5; L.set(hx - 2, yy, THORN); L.set(hx + 3, yy, THORN); }
  // lashing vine in front
  if (lash) {
    if (side) vine(L, [[cx - 1, FY - 5], [cx + 6, FY - 6], [cx + 13, FY - 4], [cx + 20, FY - 2]]);
    else if (dir === 'd') vine(L, [[cx + 3, FY - 4], [cx + 6, FY - 1], [cx + 5, FY + 2], [cx + 3, FY + 3]]);
    else vine(L, [[cx + 3, FY - 5], [cx + 7, FY - 11], [cx + 6, FY - 19], [cx + 4, FY - 23]]);
  } else if (side) vine(L, curl(cx + 3, FY - 4, 1, 6, sway * 0.3 + 0.8 + (P.wind ? 1.2 : 0)));
  put(p, L, 0);
}

// ======================================================================================================
// STAR MOTE — a fallen star-sprite with a comet tail; blinks between spots
// ======================================================================================================
const STAR = reg(['#3a2a6a', '#9a84e8', '#f4d890', '#fff0c0', '#fffbea']);
const HALO = '#c8b4ff';
function starPts(cx, cy, ro, ri, rot, sx = 1, sy = 1) { const out = []; for (let i = 0; i < 10; i++) { const a = rot - Math.PI / 2 + i * Math.PI / 5, r = i % 2 ? ri : ro; out.push([cx + Math.cos(a) * r * sx, cy + Math.sin(a) * r * sy]); } return out; }
function paintStar(p, dir, P) {
  const L = layer(FW, FH);
  const bob = P.anim === 'idle' || P.anim === 'move' ? [0, -1, -1, 0][P.f] : 0;
  let rot = [0, 0.08, 0, -0.08][P.f & 3], sx = 1, sy = 1;
  if (P.wind) rot = 0.3 + P.wind * 0.35;
  if (P.strike) { if (dir === 's') { sx = 1.25; sy = 0.85; } else { sy = 1.22; sx = 0.86; } rot = 0.63; }
  if (P.hurt) { rot = -0.3; sx = 0.92; sy = 0.92; }
  const cx = FX + (P.strike && dir === 's' ? 2 : 0), cy = FY - 7 + bob;
  const k = P.glow || 0;
  const S = layer(FW, FH);
  S.poly(starPts(cx + 0.5, cy + 0.5, 7, 3.2, rot, sx, sy), STAR[2]);
  // facet shading: tones by direction from centre (lit top-left)
  for (let y = 0; y < S.h; y++) for (let x = 0; x < S.w; x++) {
    if (!S.opaque(x, y)) continue; const dx = x + 0.5 - cx - 0.5, dy = y + 0.5 - cy - 0.5, d = Math.hypot(dx, dy), l = (-dx * 0.6 - dy * 0.8) / (d || 1);
    S.set(x, y, d < 2 ? STAR[4] : l > 0.45 ? STAR[3] : l < -0.55 && d > 3 ? STAR[1] : STAR[2]);
  }
  put(L, S, 'dk');
  if (dir !== 'u') {
    const fx = dir === 's' ? cx + 2 : cx, ey = cy - 1;
    monEye(L, fx - 2, ey, P, -1, { iris: '#3a2a6a', brow: '#3a2a6a' }); monEye(L, fx + 2, ey, P, 1, { iris: '#3a2a6a', brow: '#3a2a6a' });
    if (P.mouth || P.hurt) L.set(fx, ey + 2, '#3a2a6a'); else { L.set(fx, ey + 3, '#3a2a6a'); L.set(fx - 1, ey + 2, '#8a5a8a'); L.set(fx + 1, ey + 2, '#8a5a8a'); }
    L.set(fx - 3, ey + 2, '#f6a0b0'); L.set(fx + 3, ey + 2, '#f6a0b0');
  }
  put(p, L, 0);
}
// after the outline: comet tail sparkles + twinkles + a soft inner glow (never outlined)
function starPost(p, dir, P) {
  const bob = P.anim === 'idle' || P.anim === 'move' ? [0, -1, -1, 0][P.f] : 0;
  const cx = FX + (P.strike && dir === 's' ? 2 : 0), cy = FY - 7 + bob;
  const [tx, ty] = dir === 's' ? [-1, -0.25] : dir === 'd' ? [0.25, -1] : [0.25, 1];
  const n = P.strike ? 6 : 4;
  for (let i = 1; i <= n; i++) {
    const x = Math.round(cx + tx * (6 + i * 2.4) + (i === 2 ? 1 : 0)), y = Math.round(cy + ty * (6 + i * 2.4));
    if (p.opaque(x, y)) continue;
    const c = i < 2 ? STAR[4] : i < 4 ? STAR[3] : HALO; p.set(x, y, c);
    if (i === 2 && (P.f & 1)) { p.blend(x - 1, y, HALO, 0.7); p.blend(x + 1, y, HALO, 0.7); p.blend(x, y - 1, HALO, 0.7); p.blend(x, y + 1, HALO, 0.7); }
  }
  if (P.wind > 0.8 || (P.anim === 'idle' && P.f === 2)) {
    for (const [x, y, big] of [[cx + 8, cy - 6, 1], [cx - 8, cy + 4, 0]]) { p.set(x, y, STAR[4]); if (big) { p.blend(x - 1, y, HALO, 0.8); p.blend(x + 1, y, HALO, 0.8); p.blend(x, y - 1, HALO, 0.8); p.blend(x, y + 1, HALO, 0.8); } }
  }
  if (P.glow > 0.6) for (let y = cy - 9; y <= cy + 9; y++) for (let x = cx - 9; x <= cx + 9; x++) { const d = Math.hypot(x + 0.5 - cx, y + 0.5 - cy); if (d > 7.5 && d < 9 && !p.opaque(x, y) && ((x * 3 + y * 5) % 7 === 0)) p.set(x, y, HALO); }
}

// ======================================================================================================
// VOID HOUND — a lean shadow wolf threaded with glowing violet veins; smoke mane and tail
// ======================================================================================================
const VH = reg(['#08050f', '#160d26', '#281a40', '#3e2a60', '#5e4488']);
const VEIN = ['#8a5ad8', '#c8a0ff', '#f4e8ff'];
const SMOKE = ['#3a2858', '#5a3a8a', '#7a5aaa'];
const VEYE = ['#e8d8ff', '#ffffff'];
function smoke(L, x, y, n, dx, dy, f, spread = 1) {
  for (let i = 0; i < n; i++) { const t = i / n, xx = Math.round(x + dx * t * n + Math.sin(i * 1.7 + f * 1.6) * spread), yy = Math.round(y + dy * t * n + Math.cos(i * 1.3 + f) * spread * 0.6); L.set(xx, yy, SMOKE[i % 3 === 0 ? 2 : i % 2]); if (t < 0.6) L.set(xx + 1, yy, SMOKE[1]); }
}
function houndLeg(L, x, y, len, ang, R, far) {
  const x1 = Math.round(x + Math.sin(ang) * len), y1 = Math.round(y + Math.cos(ang) * len);
  L.line(x, y, x1, y1, far ? R[1] : R[2]); L.line(x + 1, y, x1 + 1, y1, far ? R[1] : R[3]); L.set(x1 + 1, y1, far ? R[2] : R[4]);
}
function paintHound(p, dir, P) {
  const L = layer(FW, FH), f = P.f;
  let crouch = 0, fwd = 0, open = false, run = P.anim === 'move' ? f : -1;
  if (P.anim === 'idle') crouch = [0, 0, 1, 0][f];
  if (P.wind) { crouch = 1 + Math.round(P.wind); fwd = -1; }
  if (P.strike > 0.5) { fwd = 3; open = true; run = 1; } else if (P.strike) fwd = 1;
  if (P.hurt) { fwd = -2; crouch = -1; open = true; }
  const gl = P.glow > 0.6;
  if (dir === 's') {
    const cx = FX + fwd, cy = FY - 7 + crouch;
    const ang = run >= 0 ? [[0.5, -0.4], [0.2, -0.1], [-0.4, 0.5], [0.1, 0.2]][run] : P.strike > 0.5 ? [-0.7, 0.8] : [0, 0];
    houndLeg(L, cx - 4, cy + 2, 5 - Math.max(0, crouch - 1), ang[1] + 0.25, VH, true); houndLeg(L, cx + 4, cy + 2, 5 - Math.max(0, crouch - 1), ang[0] - 0.25, VH, true);
    smoke(L, cx - 7, cy - 1, 8, -0.7, -0.5, f, 1.2);                                // smoke tail
    const B = layer(FW, FH);
    ball(B, cx - 1.5, cy, 6, 3.1, VH, { rim: true });
    ball(B, cx + 3.5, cy - 0.5, 3.4, 3.6, VH);                                       // chest
    const hx = cx + 7 + (P.strike > 0.5 ? 1 : 0), hy = cy - 4 + (P.wind ? 1 : 0);
    ball(B, hx, hy, 2.8, 2.5, VH);
    B.rect(hx + 2, hy, 3, 2, VH[2]); B.set(hx + 4, hy, VH[3]); B.set(hx + 5, hy, VH[1]);  // muzzle
    B.poly([[hx - 2, hy - 1], [hx - 1, hy - 7 + (P.wind ? 1 : 0)], [hx + 1, hy - 2]], VH[2]); B.set(hx - 1, hy - 5, VH[4]);
    if (open) { B.rect(hx + 2, hy + 2, 4, 1, '#1a0a20'); B.set(hx + 3, hy + 1, WHITE); B.set(hx + 5, hy + 2, VH[2]); B.set(hx + 3, hy + 3, VH[2]); B.set(hx + 4, hy + 3, WHITE); }
    put(L, B, 'dk');
    // veins: spine line + ribs, brighter when charging
    L.line(cx - 6, cy - 1, cx + 3, cy - 2, null).forEach(([x, y], i) => L.set(x, y, i % 4 === 2 && gl ? VEIN[2] : VEIN[0]));
    L.set(cx + 1, cy, VEIN[1]); L.set(cx + 1, cy + 1, VEIN[0]); L.set(cx - 2, cy, VEIN[1]); L.set(cx - 2, cy + 1, VEIN[0]); L.set(cx + 4, cy - 1, VEIN[1]);
    if (P.eyes === 'shut') { L.set(hx, hy - 1, VEIN[0]); L.set(hx + 1, hy, VEIN[0]); } else if (!P.blink) { L.set(hx + 1, hy - 1, VEYE[1]); L.set(hx, hy - 1, VEYE[0]); if (P.eyes === 'angry') L.set(hx - 1, hy - 2, VEYE[0]); }
    smoke(L, cx + 1, cy - 4, 6, 0.6, -0.4, f + 1, 1.1);                               // mane
    const N = layer(FW, FH);
    houndLeg(N, cx - 3, cy + 2, 5 - Math.max(0, crouch - 1), ang[0] + 0.3, VH, false); houndLeg(N, cx + 5, cy + 2, 5 - Math.max(0, crouch - 1), ang[1] - 0.2, VH, false);
    put(L, N, 'dk');
    put(p, L, 0); return;
  }
  const front = dir === 'd', cx = FX, cy = FY - 7 + crouch + (front ? fwd : -fwd);
  const lift = run >= 0 ? [[1, 0], [0, 0], [0, 1], [0, 0]][run] : [0, 0];
  if (!front) smoke(L, cx, cy + 4, 7, 0.3, 0.6, f, 1.4);
  // back legs (peeking) + body
  houndLeg(L, cx - 4, cy + 1, 5, 0.1, VH, true); houndLeg(L, cx + 3, cy + 1, 5, -0.1, VH, true);
  const B = layer(FW, FH);
  ball(B, cx + 0.5, cy, front ? 4.6 : 4.4, front ? 3.6 : 5, VH, { rim: true });
  if (!front) { L.line(cx, cy - 4, cx + 1, cy + 3, null); for (let y = cy - 4; y <= cy + 3; y++) B.set(cx + (y & 1), y, y % 3 === 0 && gl ? VEIN[2] : VEIN[0]); }
  put(L, B, 'dk');
  // front legs
  const N = layer(FW, FH);
  if (front) { houndLeg(N, cx - 3, cy + 2, 5 - lift[0], 0, VH, false); houndLeg(N, cx + 2, cy + 2, 5 - lift[1], 0, VH, false); }
  put(L, N, 'dk');
  // head
  const H = layer(FW, FH), hy = front ? cy - 2 : cy - 6;
  ball(H, cx + 0.5, hy, 3.6, 3, VH);
  const eu = P.wind ? 1 : 0;
  // ears: tall, tilted outward (wolf, not owl tufts)
  H.poly([[cx - 3, hy - 1], [cx - 5, hy - 7 + eu], [cx - 1, hy - 3]], VH[2]); H.poly([[cx + 4, hy - 1], [cx + 6, hy - 7 + eu], [cx + 2, hy - 3]], VH[2]);
  H.set(cx - 4, hy - 5 + eu, VH[4]); H.set(cx + 5, hy - 5 + eu, VH[3]);
  if (front) { H.set(cx - 3, hy - 3 + eu, VEIN[0]); H.set(cx + 4, hy - 3 + eu, VEIN[0]); }       // ear glow
  if (front) {                                                                     // long muzzle toward the viewer
    H.rect(cx - 1, hy + 1, 4, 3, VH[3]); H.hline(cx, cx + 1, hy + 1, VH[4]); H.set(cx - 1, hy + 3, VH[2]); H.set(cx + 2, hy + 3, VH[2]);
    H.hline(cx, cx + 1, hy + 3, VH[0]); H.set(cx, hy + 2, VH[4]); H.hline(cx, cx + 1, hy + 4, VH[1]);   // nose + chin
  }
  put(L, H, 'dk');
  if (front) {
    for (const [x, s] of [[cx - 2, -1], [cx + 2, 1]]) {
      if (P.eyes === 'shut') L.hline(x, x + 1, hy, VEIN[0]);
      else if (!P.blink) { const o = s < 0 ? x : x + 1, i = s < 0 ? x + 1 : x; L.set(o, hy - 1, VEYE[0]); L.set(i, hy, VEYE[1]); L.set(o, hy, VEIN[0]); if (P.eyes === 'angry') { L.set(o, hy - 2, VH[0]); L.set(i, hy - 1, VH[0]); } }
    }
    L.set(cx, hy - 2, VEIN[1]); L.set(cx + 1, hy - 3, VEIN[0]); L.set(cx, hy - 4, VEIN[0]);       // brow vein
    L.set(cx, cy + 2, VEIN[0]); L.set(cx + 1, cy + 3, gl ? VEIN[2] : VEIN[1]);                   // chest vein
    if (open) { L.rect(cx - 1, hy + 4, 4, 2, '#1a0a20'); L.set(cx - 1, hy + 4, WHITE); L.set(cx + 2, hy + 4, WHITE); }
    smoke(L, cx - 3, hy + 3, 4, -0.5, 0.5, f, 0.6); smoke(L, cx + 4, hy + 3, 4, 0.5, 0.5, f + 2, 0.6);  // ruff
  } else smoke(L, cx, hy + 2, 6, 0, 0.5, f, 1.5);
  put(p, L, 0);
}

// ======================================================================================================
// WARDEN SHADE — a fragment of the Deep Warden: hooded wraith, stone mask, magenta vein, floating hands
// ======================================================================================================
const SH = reg(['#10061a', '#22102e', '#40195a', '#662a84', '#9046ac']);
const MASK = reg(['#3a3040', '#7a707c', '#b4aab0', '#dcd2ce', '#fff2ea']);
const MAG = glowRamp('#a02a90', '#ff5ad8', '#fff0fc');
function hand(L, x, y, s, open) {
  const H = layer(L.w, L.h); ball(H, x, y, 2, 1.8, MASK);
  H.set(Math.round(x + s * 2), Math.round(y) - 1, MASK[3]); H.set(Math.round(x + s * 2), Math.round(y), MASK[2]); if (open) H.set(Math.round(x + s * 2), Math.round(y) - 2, MASK[3]);
  put(L, H, 'dk');
}
function paintShade(p, dir, P) {
  const L = layer(FW, FH), f = P.f;
  const bob = P.anim === 'idle' || P.anim === 'move' ? [0, -1, -1, 0][f] : 0;
  const cx = FX + (P.hurt && dir === 's' ? -1 : 0), top = FY - 19 + bob, side = dir === 's';
  // ragged hem strands
  const R = layer(FW, FH);
  for (let i = -4; i <= 4; i++) { const len = 3 + ((i * 7 + 3) % 4) + ((f + i) & 1), x = cx + i + Math.round(Math.sin(i + f * 1.6) * 0.6); for (let k = 0; k < len; k++) R.set(x + (k > 2 ? ((i + f) & 1 ? 1 : -1) * (k > 3 ? 1 : 0) : 0), top + 13 + k, k === len - 1 ? SH[1] : SH[2]); }
  put(L, R, 0);
  // robe
  const B = layer(FW, FH);
  B.poly([[cx - 5, top + 6], [cx + 6, top + 6], [cx + 6 + 1, top + 15], [cx - 6, top + 15]], SH[2]);
  ball(B, cx + 0.5, top + 5, 5.4, 5.4, SH, { rim: true });                           // hood
  for (let y = 0; y < B.h; y++) for (let x = 0; x < B.w; x++) { if (!B.opaque(x, y) || y < top + 8) continue; if (!B.opaque(x - 1, y)) B.set(x, y, SH[3]); else if (!B.opaque(x + 1, y) || !B.opaque(x + 2, y)) B.set(x, y, SH[1]); }
  if (side) B.set(cx - 5, top + 2, SH[3]);
  // magenta vein down the robe, branching
  const vx = side ? cx - 1 : cx, gl = P.glow > 0.6;
  for (let y = top + 9; y <= top + 15; y++) B.set(vx + (y % 3 === 0 ? 1 : 0), y, y % 2 && gl ? MAG[4] : MAG[2]);
  B.set(vx - 1, top + 12, MAG[2]); B.set(vx - 2, top + 13, MAG[1]); B.set(vx + 2, top + 11, MAG[1]);
  put(L, B, 'dk');
  if (dir !== 'u') {
    // face hollow + stone mask with glowing eyes + forehead crystal
    const fx = side ? cx + 2.5 : cx + 0.5, F = layer(FW, FH);
    oval(F, fx, top + 5.5, side ? 2.6 : 3.4, 3.4, SH[0]); put(L, F, 0);
    const M = layer(FW, FH); ball(M, fx + (side ? 0.5 : 0), top + 6, side ? 2 : 2.6, 2.8, MASK); put(L, M, 0);
    const ex = side ? [Math.round(fx)] : [Math.round(fx) - 2, Math.round(fx) + 1];
    for (const x of ex) { if (P.eyes === 'shut') L.set(x, top + 6, MASK[1]); else { L.set(x, top + 5, MAG[4]); L.set(x, top + 6, MAG[2]); if (!side) L.set(x + 1 - (x < fx ? 0 : 1) * 0, top + 6, MAG[1]); } }
    L.set(Math.round(fx) - (side ? 0 : 0), top + 3, '#ffb0ee'); L.set(Math.round(fx), top + 2, '#ffe0fa');
    if (P.mouth) L.set(Math.round(fx), top + 8, MASK[0]);
  } else { L.set(cx, top + 3, SH[3]); L.set(cx + 1, top + 2, SH[4]); L.set(cx - 1, top + 4, SH[3]); }
  // hands + charging orb
  const charge = P.wind ? (P.wind > 0.8 ? 2 : 1) : P.strike > 0.5 ? 3 : 0;
  const hy = top + 10 + (bob ? 0 : 1);
  let hl = [cx - 8, hy + [0, 1, 0, -1][f & 3]], hr = [cx + 9, hy - [0, 1, 0, -1][f & 3]];
  if (charge) { const ox = side ? 6 : 0, oy = dir === 'd' ? 3 : dir === 'u' ? -3 : 0; hl = [cx - 4 + ox, hy + oy - 1]; hr = [cx + 5 + ox, hy + oy - 1]; if (charge === 3) { hl[0] += side ? 3 : -1; hr[0] += side ? 3 : 1; hl[1] += oy; hr[1] += oy; } }
  if (P.hurt) { hl = [cx - 9, hy - 3]; hr = [cx + 10, hy - 3]; }
  if (dir === 'u' && !charge) { hl[1] -= 1; hr[1] -= 1; }
  hand(L, hl[0], hl[1], -1, charge > 1); hand(L, hr[0], hr[1], 1, charge > 1);
  if (charge && dir !== 'u') {
    const ox = Math.round((hl[0] + hr[0]) / 2), oy = Math.round((hl[1] + hr[1]) / 2) - 1, r = charge === 1 ? 1.2 : charge === 2 ? 2.2 : 2.8;
    for (let y = Math.floor(oy - r - 1); y <= oy + r + 1; y++) for (let x = Math.floor(ox - r - 1); x <= ox + r + 1; x++) { const d = Math.hypot(x - ox, y - oy); if (d <= r) L.set(x, y, d < r * 0.45 ? MAG[4] : MAG[3]); else if (d <= r + 1.2) L.blend(x, y, MAG[2], 0.6); }
  }
  put(p, L, 0);
}

export const MONSTERS_C = {
  spore_puff: { paint: paintSpore, die: 'burst', flash: '#e0fff4', mote: '#9cf0d0', fly: true },
  vine_lurker: { paint: paintLurker, die: 'crumble', flash: '#e8ffd8' },
  star_mote: { paint: paintStar, post: starPost, die: 'burst', flash: '#ffffff', mote: '#fff0c0', fly: true },
  void_hound: { paint: paintHound, die: 'fade', flash: '#e8d8ff', mote: '#7a5aaa' },
  warden_shade: { paint: paintShade, die: 'fade', flash: '#ffe0fa', mote: '#ff5ad8', fly: true },
};
