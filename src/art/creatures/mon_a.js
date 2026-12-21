// Monsters part A (owner: ART creatures): slime family + bat family.
// Painters receive (p, dir, P) with p a FW x FH frame (feet at FX, FY), dir 'd'|'u'|'s' (s faces right)
// and P a pose from stdPose(). They paint parts back-to-front on pooled layers; the caller outlines.
import { reg, ramp5, glowRamp, ball, oval, put, layer, eye, glowDot, limb, tint, h2, mix, shade, INK, WHITE } from './kit.js';

export const FW = 48, FH = 44, FX = 24, FY = 40;

// --- generic pose table ------------------------------------------------------------------------------
export function stdPose(anim, f) {
  const p = { anim, f, sx: 1, sy: 1, bob: 0, wind: 0, strike: 0, hurt: 0, eyes: 'open', mouth: 0, glow: 0, step: f, blink: false };
  switch (anim) {
    case 'idle': p.sx = [1, 1.03, 1.06, 1.03][f]; p.sy = [1, 0.97, 0.94, 0.97][f]; p.bob = [0, 0, 1, 0][f]; p.blink = f === 3; p.glow = [0, 0.35, 0.7, 0.35][f]; break;
    case 'move': p.bob = [0, -1, 0, -1][f]; p.glow = [0.2, 0.5, 0.2, 0.5][f]; break;
    case 'attack':
      if (f === 0) { p.wind = 0.6; p.eyes = 'angry'; p.glow = 0.6; }
      else if (f === 1) { p.wind = 1; p.eyes = 'angry'; p.glow = 1; }
      else if (f === 2) { p.strike = 1; p.mouth = 1; p.eyes = 'angry'; p.glow = 0.8; }
      else { p.strike = 0.35; p.glow = 0.3; }
      break;
    case 'hurt': p.hurt = f ? 0.5 : 1; p.eyes = 'shut'; break;
  }
  return p;
}
// facing unit vector for strikes
export const FACE = { d: [0, 1], u: [0, -1], s: [1, 0] };

// --- eyes for small monsters (1-2 px wide), shared ----------------------------------------------------
// style: P.eyes ('open'|'angry'|'shut') + P.blink. side: -1 left eye, 1 right eye (for angry brows).
export function monEye(p, x, y, P, side, { iris = INK, glint = WHITE, w = 1, h = 2, brow = null, glow = null } = {}) {
  if (P.eyes === 'shut') { // > <  squeezed
    if (side < 0) { p.set(x, y, iris); p.set(x + 1, y + 1, iris); p.set(x, y + 2, iris); } else { p.set(x + w - 1, y, iris); p.set(x + w - 2, y + 1, iris); p.set(x + w - 1, y + 2, iris); }
    return;
  }
  if (P.blink) { p.hline(x, x + w - 1, y + h - 1, iris); return; }
  p.rect(x, y, w, h, glow || iris);
  p.set(side < 0 ? x : x + w - 1, y, glint);
  if (P.eyes === 'angry' && brow) { // slanted brow: outer high, inner low (cuts the eye's inner top)
    const inner = side < 0 ? x + w - 1 : x, outer = side < 0 ? x : x + w - 1;
    p.set(outer, y - 1, brow); p.set(inner, y, brow); if (w > 1) p.set(inner + (side < 0 ? 1 : -1), y, brow);
  }
}

// ======================================================================================================
// SLIMES — gumdrop bodies (translucent jelly) with a crown motif per zone
// ======================================================================================================
// Gumdrop silhouette, shaded as a soft jelly: hw(y) profile, normal from profile, top-left light.
function gumdrop(L, cx, feet, rx, h, R, { lean = 0, core = null, hot = false } = {}) {
  const top = feet - h + 1;
  for (let y = top; y <= feet; y++) {
    const v = (y - top + 0.5) / h;
    let hw = v < 0.7 ? rx * Math.sqrt(Math.max(0, 1 - ((0.7 - v) / 0.7) ** 2)) : rx * (1 - ((v - 0.7) / 0.3) ** 3 * 0.14);
    if (hw < 0.6) continue;
    const sh = lean * (1 - v) * (1 - v);
    const xa = Math.round(cx - hw + sh), xb = Math.round(cx + hw + sh);
    for (let x = xa; x < xb; x++) {
      const nx = (x + 0.5 - (cx + sh)) / hw, ny = Math.max(-1, Math.min(1, (v - 0.56) * 1.9));
      const nz = Math.sqrt(Math.max(0, 1 - nx * nx * 0.9 - ny * ny * 0.55));
      let I = nx * -0.5 + ny * -0.66 + nz * 0.56;
      let t = I > 0.86 ? 4 : I > 0.44 ? 3 : I > 0.0 ? 2 : 1;
      if (y >= feet - 1 && t > 1) t = Math.max(1, t - 1);               // ground contact AO
      if (t === 1 && nx > 0.55 && v > 0.45 && v < 0.9) t = 2;              // reflected light (jelly)
      L.set(x, y, R[t]);
    }
  }
  // subsurface: a lighter inner core low in the body
  if (core) {
    const ccx = cx + 1, ccy = feet - h * 0.36, crx = rx * 0.45, cry = h * 0.2;
    for (let y = Math.floor(ccy - cry); y <= Math.ceil(ccy + cry); y++) for (let x = Math.floor(ccx - crx); x <= Math.ceil(ccx + crx); x++) {
      const a = ((x + 0.5 - ccx) / crx) ** 2 + ((y + 0.5 - ccy) / cry) ** 2; if (a > 1 || !L.opaque(x, y)) continue;
      if (a < 0.62) L.set(x, y, a < 0.28 && hot ? core[1] : core[0]);
    }
  }
  return top;
}
function jellySpec(L, cx, top, rx, h, R) {
  // curved specular streak top-left + a white glint
  const sx = Math.round(cx - rx * 0.5), sy = top + Math.max(2, Math.round(h * 0.2));
  L.set(sx, sy + 1, R[4]); L.set(sx, sy, R[4]); L.set(sx + 1, sy - 1, R[4]); L.set(sx + 1, sy, WHITE); if (h > 9) { L.set(sx, sy + 2, R[3]); L.set(sx + 2, sy - 1, R[3]); }
}
function slimeShape(P, dir) {
  let sx = P.sx, sy = P.sy, lean = 0;
  if (P.anim === 'move') [sx, sy] = [[1.16, 0.8], [0.86, 1.16], [0.95, 1.05], [0.9, 1.1]][P.f];
  if (P.wind) { sx = 1.06 + 0.1 * P.wind; sy = 0.94 - 0.12 * P.wind; lean = dir === 's' ? -1.5 * P.wind : 0; }
  if (P.strike) { sx = 1 - 0.14 * P.strike; sy = 1 + 0.18 * P.strike; lean = dir === 's' ? 3 * P.strike : 0; }
  if (P.hurt) { sx = 1 + 0.16 * P.hurt; sy = 1 - 0.16 * P.hurt; lean = dir === 's' ? -2 * P.hurt : 0; }
  return { sx, sy, lean };
}
function slimeFace(p, dir, P, cx, top, h, lean, { iris = INK, mouth = '#1d3a24', blush = '#f08a8a', tongue = '#e85a6a', glint = WHITE } = {}) {
  if (dir === 'u') return;
  const ey = top + Math.round(h * 0.4), sh = Math.round(lean * 0.5);
  const ex = dir === 's' ? [cx + 1 + sh, cx + 5 + sh] : [cx - 4 + sh, cx + 2 + sh];
  monEye(p, ex[0], ey, P, -1, { iris, glint, brow: mouth, w: dir === 's' ? 1 : 2 });
  monEye(p, ex[1], ey, P, 1, { iris, glint, brow: mouth, w: 2 });
  const mx = dir === 's' ? cx + 4 + sh : cx + sh, my = ey + 3;
  if (P.mouth || P.hurt) { p.rect(mx - 1, my, 2, 2, mouth); p.set(mx - 1 + (P.hurt ? 1 : 0), my + 1, tongue); }
  else if (!P.blink && P.eyes !== 'angry') { p.set(mx - 1, my, mouth); p.set(mx, my, mouth); }
  else p.set(mx - (dir === 's' ? 0 : 1), my, mouth);
  if (blush && P.eyes !== 'angry') {
    if (dir === 's') { if (p.opaque(ex[1] + 2, ey + 2)) p.set(ex[1] + 1, ey + 2, blush); p.set(ex[0] - 1, ey + 2, blush); }
    else { p.set(ex[0] - 1, ey + 2, blush); p.set(ex[1] + 2, ey + 2, blush); }
  }
}

// Greenhaven slime: mint jelly with a two-leaf sprout (farm valley critter)
const SL = reg(['#1c4630', '#2f7a46', '#4ea952', '#86d06a', '#d2f59a']);
const SL_CORE = ['#9adc78', '#c8f0a0'];
const SPROUT = reg(['#1a3a1c', '#2d6a2a', '#4a9a34', '#7cc04a', '#b8e070']);
function sprout(p, x, y, sway, P) {
  // stem + two leaves; sway -1..1
  p.set(x, y, SPROUT[2]); p.set(x, y - 1, SPROUT[3]); const tx = x + (sway > 0.5 ? 1 : sway < -0.5 ? -1 : 0);
  p.set(tx, y - 2, SPROUT[2]);
  // left leaf (lit) and right leaf
  p.set(tx - 1, y - 3, SPROUT[3]); p.set(tx - 2, y - 3, SPROUT[4]); p.set(tx - 3, y - 4, SPROUT[3]); p.set(tx - 2, y - 4, SPROUT[4]); p.set(tx - 1, y - 2, SPROUT[2]);
  p.set(tx + 1, y - 3, SPROUT[2]); p.set(tx + 2, y - 3, SPROUT[3]); p.set(tx + 3, y - 4, SPROUT[2]); p.set(tx + 2, y - 4, SPROUT[3]); p.set(tx + 1, y - 2, SPROUT[1]);
}
function paintSlime(p, dir, P) {
  const { sx, sy, lean } = slimeShape(P, dir);
  const rx = 7.2 * sx, h = Math.max(5, Math.round(11.5 * sy)), cx = FX;
  const L = layer(FW, FH);
  const top = gumdrop(L, cx, FY, rx, h, SL, { lean, core: SL_CORE });
  jellySpec(L, cx + lean * 0.6, top, rx, h, SL);
  // seed speckles inside the jelly
  L.setIn(cx + 3, FY - 3, SL[1]); L.setIn(cx - 4, FY - 4, SL[3]);
  put(p, L, 0);
  sprout(p, Math.round(cx + lean * 0.9), top - 1, P.anim === 'idle' ? [0, 0.6, 1, 0.6][P.f] : P.anim === 'move' ? [0, -1, 0, 1][P.f] : P.strike ? -1 : 0, P);
  slimeFace(p, dir, P, cx, top, h, lean);
}

// Ember slime: molten jelly under a cracked basalt crust, a live flame on top
const EM = glowRamp('#9a2a12', '#f2742a', '#ffe08a');
const EM_CORE = ['#ffc25a', '#fff2b0'];
const BASALT = reg(['#170c12', '#2a1820', '#3e2a30', '#5a4044', '#7a5c58']);
const FLAME = reg(['#7a1a0c', '#d4421a', '#f8862a', '#ffc85a', '#fff4c0']);
function flame(p, x, y, f, size = 1) {
  // small 3-tone flame licking upward; f animates
  const hgt = [5, 6, 4, 6][f & 3] * size, sw = [0, 1, 0, -1][f & 3];
  for (let i = 0; i < hgt; i++) {
    const t = i / hgt, w = Math.max(0, Math.round((1 - t) * 2.2 * size - 0.2));
    const xx = x + Math.round(sw * t * 1.5);
    for (let k = -w; k <= w; k++) p.set(xx + k, y - i, t > 0.7 || Math.abs(k) === w ? FLAME[2] : t > 0.35 ? FLAME[3] : FLAME[4]);
  }
  p.set(x + sw, y - hgt, FLAME[1]);
}
function paintEmberSlime(p, dir, P) {
  const { sx, sy, lean } = slimeShape(P, dir);
  const rx = 7.6 * sx, h = Math.max(5, Math.round(11.5 * sy)), cx = FX;
  const L = layer(FW, FH);
  const top = gumdrop(L, cx, FY, rx, h, EM, { lean, core: EM_CORE, hot: true });
  jellySpec(L, cx + lean * 0.6, top + 1, rx, h, EM);
  put(p, L, 0);
  // basalt crust plates on the crown (cooled lava), with glowing seams
  const C = layer(FW, FH), ct = top, cw = Math.round(rx * (dir === 'u' ? 0.95 : 0.85));
  for (let y = ct; y < ct + Math.round(h * (dir === 'u' ? 0.55 : 0.36)); y++) for (let x = cx - cw; x < cx + cw; x++) {
    if (!p.opaque(x, y)) continue; const n = h2(x >> 1, y, 3);
    if (y > ct + 1 && n < 0.32) continue;                     // ragged crust edge
    C.set(x, y, BASALT[2]);
  }
  for (let y = 0; y < FH; y++) for (let x = 0; x < FW; x++) {     // bevel the plates
    if (!C.opaque(x, y)) continue;
    if (!C.opaque(x, y - 1) || !C.opaque(x - 1, y)) C.set(x, y, BASALT[3]);
    if (!C.opaque(x, y + 1)) C.set(x, y, BASALT[1]);
  }
  // seams between plates glow
  for (let x = cx - cw + 2; x < cx + cw - 1; x += 4) { const y0 = ct + 1 + ((x >> 2) & 1); if (C.opaque(x, y0)) { C.set(x, y0, EM[3]); C.set(x, y0 + 1, EM[2]); } }
  C.set(cx - 2, ct + 1, BASALT[4]);
  put(p, C, 'dk');
  flame(p, Math.round(cx + lean * 0.9), top - 1, P.anim === 'idle' || P.anim === 'move' ? P.f : P.wind ? 1 : 2, P.wind ? 1.3 : 1);
  if (dir !== 'u') {
    // molten creature: dark ember eyes with hot glints read best in the bright body
    const ey = top + Math.round(h * 0.5), sh = Math.round(lean * 0.4);
    const ex = dir === 's' ? [cx + 1 + sh, cx + 5 + sh] : [cx - 3 + sh, cx + 2 + sh];
    monEye(p, ex[0], ey, P, -1, { iris: '#3a0c0c', glint: '#fff4c0', brow: '#3a0c0c' });
    monEye(p, ex[1], ey, P, 1, { iris: '#3a0c0c', glint: '#fff4c0', brow: '#3a0c0c' });
    const mx = dir === 's' ? cx + 3 + sh : cx + sh, my = ey + 3;
    if (P.mouth || P.hurt) { p.rect(mx - 1, my, 2, 2, '#4a100c'); p.set(mx, my + 1, '#ffd070'); }
    else p.set(mx, my, '#5a160c');
  }
}

// ======================================================================================================
// BATS — fuzzball body, big ears, membrane wings with finger bones
// ======================================================================================================
const BAT = {
  fur: reg(['#24142c', '#4a2c56', '#6e4a7e', '#9a76a8', '#c8a8d4']),
  wing: reg(['#1c0f24', '#2e1a3a', '#46284f', '#62406c', '#86608e']),
  belly: '#c8a4d0', eye: '#ff7ab4', eyeDk: '#c83a7a', eyeIris: '#3a0c2a', fang: '#fff0e8', inner: '#c86a96', ice: null,
};
const FBAT = {
  fur: reg(['#16263e', '#2e4e74', '#4c7aa4', '#86b4d8', '#d4eefa']),
  wing: reg(['#101c34', '#1c3252', '#2c4c74', '#4a72a0', '#78a4cc']),
  belly: '#e8f6ff', eye: '#8ef0ff', eyeDk: '#2a9ad0', eyeIris: '#1a3a6a', fang: '#ffffff', inner: '#7ab8e8',
  ice: reg(['#2a5888', '#5aa0d4', '#94d4f0', '#c8f0fc', '#ffffff']),
};
// One membrane wing as a fan rotated to angle `ang` (leading-edge direction), side ±1 picks the
// trailing-edge normal. Finger bones from the shoulder; scalloped trailing edge between fingers.
function wing(L, sx, sy, ang, span, side, S, back = false) {
  const dx = Math.cos(ang), dy = Math.sin(ang);
  const nx = side > 0 ? -dy : dy, ny = side > 0 ? dx : -dx;      // trailing normal
  const P = (u, v) => [sx + dx * u * span + nx * v, sy + dy * u * span + ny * v];
  const loc = [[0, -1.2], [0.5, -2.3], [1, -0.6], [0.97, 1.6], [0.74, 3.6], [0.63, 2.2], [0.44, 4.3], [0.32, 2.9], [0.14, 4.4], [0, 3.2]];
  const pts = loc.map(([u, v]) => P(u, v));
  const W = layer(L.w, L.h);
  W.poly(pts, S.wing[back ? 1 : 2]);
  // leading edge lit, trailing scallops shaded
  for (let y = 0; y < W.h; y++) for (let x = 0; x < W.w; x++) {
    if (!W.opaque(x, y)) continue;
    const rx = x + 0.5 - sx, ry = y + 0.5 - sy, v = rx * nx + ry * ny;
    if (v < -0.4) W.set(x, y, S.wing[back ? 2 : 3]);
    else if (v > 2.6) W.set(x, y, S.wing[1]);
  }
  const bone = (u, v, c) => { const [ex, ey] = P(u, v); W.line(Math.round(sx), Math.round(sy), Math.round(ex), Math.round(ey), null).forEach(([x, y]) => W.setIn(x, y, c)); };
  bone(0.97, -0.6, S.wing[back ? 3 : 4]); bone(0.74, 3.0, S.wing[3]); bone(0.44, 3.6, S.wing[back ? 2 : 3]);
  const [tx, ty] = P(1, -0.6); W.set(Math.round(tx), Math.round(ty), S.wing[4]);   // claw tip
  if (S.ice) { // frost crystals grow along the leading edge and finger tips
    for (const [u, v, c] of [[1.08, -0.9, 4], [1.0, -2.0, 3], [0.74, 4.6, 4], [0.44, 5.2, 3], [0.6, -2.8, 3]]) { const [x, y] = P(u, v); W.set(Math.round(x), Math.round(y), S.ice[c]); }
    const [ix, iy] = P(1.16, -1.2); W.set(Math.round(ix), Math.round(iy), S.ice[2]);
  }
  put(L, W, 'dk');
}
function batPose(P) {
  // wing angle (0 = horizontal, negative = raised), body bob
  let a = [-0.95, -0.25, 0.42, -0.25][P.f & 3], body = [0, 1, 2, 1][P.f & 3];
  if (P.anim === 'idle') { a = [-0.85, -0.3, 0.3, -0.2][P.f]; body = [0, 1, 2, 1][P.f]; }
  if (P.wind) { a = -1.05 - 0.2 * P.wind; body = -1 - Math.round(P.wind); }
  if (P.strike) { a = P.strike > 0.5 ? 0.75 : 0.1; body = P.strike > 0.5 ? 3 : 1; }
  if (P.hurt) { a = P.hurt > 0.7 ? 0.65 : -0.1; body = 1; }
  return { a, body };
}
function batEyes(L, x, y, P, S, side) {
  if (P.eyes === 'shut') { L.set(x, y, S.eyeIris); L.set(x + side, y + 1, S.eyeIris); return; }
  if (P.blink) { L.set(x, y + 1, S.eyeIris); L.set(x + side, y + 1, S.eyeIris); return; }
  L.set(x, y, WHITE); L.set(x + side, y, S.eye); L.set(x, y + 1, S.eye); L.set(x + side, y + 1, S.eyeDk);
  if (P.eyes === 'angry') { L.set(x - side, y - 1, S.fur[0]); L.set(x, y - 1, S.fur[0]); }
}
function paintBat(p, dir, P, S) {
  const { a, body } = batPose(P);
  const cx = FX, cy = FY - 7 + body, fur = S.fur;
  const L = layer(FW, FH);
  if (dir === 's') {
    // far wing behind (darker, shorter), body + head in profile, near wing over the body
    wing(L, cx, cy - 2, -Math.PI / 2 - 0.55 - a * 0.9, 9, -1, S, true);
    const B = layer(FW, FH);
    ball(B, cx - 0.5, cy + 0.5, 4.6, 4.2, fur, { rim: true });
    ball(B, cx + 3, cy - 1.5, 3.2, 3, fur);
    B.set(cx + 6, cy - 1, fur[2]); B.set(cx + 6, cy, fur[1]);                           // snout
    const eu = P.wind ? 1 : 0;
    B.poly([[cx + 1, cy - 3], [cx + 2, cy - 10 - eu], [cx + 5, cy - 3]], fur[2]);
    B.set(cx + 2, cy - 8 - eu, fur[3]); B.set(cx + 3, cy - 7, S.inner); B.set(cx + 3, cy - 6, S.inner); B.set(cx + 3, cy - 5, S.inner);
    B.set(cx - 2, cy + 4, fur[1]); B.set(cx + 1, cy + 5, fur[1]); B.set(cx + 1, cy + 4, fur[1]);   // feet
    B.set(cx + 1, cy + 1, S.belly); B.set(cx + 2, cy + 2, S.belly); B.set(cx + 1, cy + 2, fur[3]);
    if (S.ice) { B.set(cx - 1, cy - 4, S.ice[3]); B.set(cx - 2, cy - 4, S.ice[2]); B.set(cx - 1, cy - 5, S.ice[4]); B.set(cx - 3, cy - 3, S.ice[3]); }
    put(L, B, 'dk');
    batEyes(L, cx + 4, cy - 2, P, S, 1);
    if (P.mouth) { L.set(cx + 5, cy + 1, S.eyeIris); L.set(cx + 6, cy + 1, S.fang); L.set(cx + 4, cy + 1, S.fang); }
    wing(L, cx - 1, cy - 1, -Math.PI / 2 - 0.75 - a, 11, -1, S);
    put(p, L, 0);
    return;
  }
  const front = dir === 'd';
  wing(L, cx - 3, cy - 1, Math.PI + a * -1 + 0, 12, -1, S, !front);
  wing(L, cx + 3, cy - 1, -a * -1 + 0, 12, 1, S, !front);
  const B = layer(FW, FH);
  const eu = P.wind ? 1 : 0;
  B.poly([[cx - 5, cy - 2], [cx - 5, cy - 11 - eu], [cx - 1, cy - 4]], fur[2]);
  B.poly([[cx + 6, cy - 2], [cx + 6, cy - 11 - eu], [cx + 2, cy - 4]], fur[2]);
  if (front) { for (const [x, y] of [[-4, -8], [-4, -7], [-4, -6], [-3, -5], [4, -8], [4, -7], [4, -6], [3, -5]]) B.set(cx + x + (x > 0 ? 1 : 0), cy + y - eu * (y < -7 ? 1 : 0), S.inner); }
  B.set(cx - 5, cy - 10 - eu, fur[3]); B.set(cx - 5, cy - 9 - eu, fur[3]);
  ball(B, cx + 0.5, cy + 0.5, 5.2, 4.8, fur, { rim: true });
  if (front) { // fluffy chest tuft
    B.set(cx, cy + 2, S.belly); B.set(cx + 1, cy + 2, S.belly); B.set(cx, cy + 3, S.belly); B.set(cx + 1, cy + 3, fur[3]); B.set(cx - 1, cy + 3, fur[3]); B.set(cx + 2, cy + 3, fur[3]); B.set(cx, cy + 4, fur[3]);
  } else { B.set(cx - 2, cy - 2, fur[3]); B.set(cx - 1, cy - 3, fur[4]); B.set(cx + 1, cy + 1, fur[1]); B.set(cx, cy + 2, fur[1]); }
  B.set(cx - 2, cy + 5, fur[1]); B.set(cx + 3, cy + 5, fur[1]);
  if (S.ice) { B.set(cx, cy - 5, S.ice[3]); B.set(cx - 1, cy - 4, S.ice[2]); B.set(cx + 1, cy - 5, S.ice[4]); B.set(cx, cy - 6, S.ice[4]); B.set(cx + 2, cy - 4, S.ice[3]); }
  put(L, B, 'dk');
  if (front) {
    batEyes(L, cx - 2, cy - 2, P, S, -1); batEyes(L, cx + 3, cy - 2, P, S, 1);
    L.set(cx, cy, fur[1]); L.set(cx + 1, cy, fur[1]);
    if (P.mouth) { L.rect(cx, cy + 1, 2, 2, S.eyeIris); L.set(cx - 1, cy + 1, S.fang); L.set(cx + 2, cy + 1, S.fang); L.set(cx + 2, cy + 2, S.fang); L.set(cx - 1, cy + 2, S.fang); }
    else { L.set(cx, cy + 1, S.eyeIris); L.set(cx + 1, cy + 1, S.fang); }
  }
  put(p, L, 0);
}

export const MONSTERS_A = {
  slime: { paint: paintSlime, die: 'melt', flash: '#e8ffd0' },
  ember_slime: { paint: paintEmberSlime, die: 'melt', flash: '#fff0b0' },
  bat: { paint: (p, d, P) => paintBat(p, d, P, BAT), die: 'fade', flash: '#f0d8ff', mote: '#c8a8d8', fly: true },
  frost_bat: { paint: (p, d, P) => paintBat(p, d, P, FBAT), die: 'burst', flash: '#ffffff', mote: '#d4eefa', fly: true },
};
