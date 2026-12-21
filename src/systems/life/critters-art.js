// Companion / farm-animal sprites used by the life systems when the creature art pass has not
// provided 'a:<id>:<anim>:<d|u|s>:<f>' (CONTRACTS §16). Baked into the 'creatures' group as
// 'lf:<id>:<anim>:<d|u|s>:<f>' so they never collide with the real creature sprites; entities
// prefer 'a:' names whenever those exist. Painted procedurally: shaded volumes, coloured
// outlines (darkest ramp tone), top-left light, 1px eyes with highlights.
import { registerBaker } from '../../render/atlas.js';
import { PixelCanvas } from '../../art/pixel.js';

export const LIFE_CRITTERS = {
  cat_ginger: { kind: 'cat', c: ['#5a2414', '#a8481e', '#de7a36', '#f5aa66', '#fde4c4'], eye: '#3a6a2a', nose: '#e88a8a' },
  cat_grey:   { kind: 'cat', c: ['#26283a', '#55607a', '#8792a8', '#b9c4d4', '#eef2f6'], eye: '#c08a1a', nose: '#e8a0a8' },
  cat_black:  { kind: 'cat', c: ['#0e0a16', '#211b2e', '#352d46', '#544a66', '#c8bed6'], eye: '#d8b42c', nose: '#a86a7a' },
  dog_brown:  { kind: 'dog', c: ['#2a120a', '#6a3c24', '#9a6038', '#c88e56', '#f2d6a8'], eye: '#1a1014', nose: '#2a1a1a' },
  dog_cream:  { kind: 'dog', c: ['#4a3018', '#a07444', '#d8b47e', '#f0d8a8', '#fff6e6'], eye: '#1a1014', nose: '#3a2420' },
  dog_black:  { kind: 'dog', c: ['#0e0c14', '#25202e', '#3c3448', '#5c5268', '#d8a070'], eye: '#1a1014', nose: '#100c10' },
  chicken:    { kind: 'chicken', c: ['#6a5048', '#c8b4a8', '#efe6dc', '#fffaf2', '#ffffff'], eye: '#1a1014' },
  chicken_brown: { kind: 'chicken', c: ['#4a2414', '#8a4a24', '#c0763c', '#e4a464', '#f8d8a8'], eye: '#1a1014' },
  cow:        { kind: 'cow', c: ['#3a2a30', '#b0a6a4', '#ece6de', '#fffaf2', '#ffffff'], spot: '#3c3238', eye: '#1a1014', nose: '#e8a8a0' },
  cow_brown:  { kind: 'cow', c: ['#2e1610', '#a8907c', '#e6dccc', '#fbf4e6', '#ffffff'], spot: '#8a4a28', eye: '#1a1014', nose: '#e0a090' },
};
export const LIFE_ANIMS = { idle: 4, walk: 4, sit: 2, sleep: 2, eat: 4, happy: 4, produce: 2 };
const SIZE = { cat: [22, 18], dog: [24, 19], chicken: [16, 16], cow: [34, 25] };

// shaded ellipse volume: tones C[1] shadow, C[2] base, C[3] light
function vol(p, cx, cy, rx, ry, C, belly = null) {
  for (let y = Math.floor(cy - ry); y <= Math.ceil(cy + ry); y++) for (let x = Math.floor(cx - rx); x <= Math.ceil(cx + rx); x++) {
    const dx = (x - cx) / (rx + 0.5), dy = (y - cy) / (ry + 0.5); const d = dx * dx + dy * dy; if (d > 1) continue;
    let c = C[2];
    if (dy > 0.45 || (dy > 0.1 && dx > 0.55)) c = C[1];
    else if (dy < -0.35 && dx < 0.25 && d < 0.75) c = C[3];
    if (belly && dy > 0.25 && Math.abs(dx) < 0.45) c = belly;
    p.set(x, y, c);
  }
}
const rr = (p, x, y, w, h, c) => p.rect(Math.round(x), Math.round(y), Math.round(w), Math.round(h), c);
const ln = (p, a, b, c) => p.line(Math.round(a[0]), Math.round(a[1]), Math.round(b[0]), Math.round(b[1]), c);

// ---------------------------------------------------------------- quadrupeds (cat, dog, cow)
function quad(spec, anim, dir, f) {
  const k = spec.kind, C = spec.c; const [W, H] = SIZE[k]; const p = new PixelCanvas(W, H); const G = H - 2;
  const big = k === 'cow';
  const legH = big ? 5 : 4, rx = big ? 9.5 : k === 'dog' ? 6.5 : 6, ry = big ? 5 : k === 'dog' ? 3.5 : 3, hr = big ? 4 : 3.5;
  let bob = 0, lift = [0, 0, 0, 0], headDY = 0, headDX = 0, eyes = 'open', tail = 0, crouch = 0;
  if (anim === 'idle') { bob = f === 2 ? 1 : 0; tail = [0, 1, 2, 1][f]; if (f === 3) eyes = 'blink'; }
  else if (anim === 'walk') { lift = [[1, 0, 0, 1], [0, 0, 0, 0], [0, 1, 1, 0], [0, 0, 0, 0]][f]; bob = f % 2 ? 0 : -1; tail = f % 2; }
  else if (anim === 'eat') { headDY = big ? 6 : 5; headDX = 1; bob = 0; if (f % 2) headDY -= 1; tail = f % 2; }
  else if (anim === 'happy') { bob = [0, -2, -3, -1][f]; eyes = 'happy'; tail = f % 2 ? 2 : -1; }
  else if (anim === 'sit') { crouch = 1; tail = f; }
  else if (anim === 'produce') { crouch = f ? 2 : 1; eyes = 'happy'; }
  if (anim === 'sleep') return curled(spec, f, W, H);
  const cy = G - legH - ry + 1 + bob + crouch;
  const cx = W / 2 - (dir === 's' ? 1 : 0);
  const belly = k === 'cow' ? null : C[4];
  if (dir === 's') {
    // far legs, tail, body, near legs, head
    const bx = cx - rx, fx = cx + rx;
    const legX = [bx + 2, fx - 3];
    const lw = k === 'cat' ? 1 : 2;
    for (let i = 0; i < 2; i++) { const x = legX[i] + lw + 1; const sitBack = anim === 'sit' && i === 0; if (!sitBack) rr(p, x, cy + ry - 1, lw, G - (cy + ry - 1) - lift[i * 2 + 1] + 1, C[1]); }
    // tail
    if (k === 'cat') { const tx = bx - 1, ty = cy - 1; const pts = [[tx, ty], [tx - 2, ty - 2 - tail * 0.5], [tx - 2, ty - 5 - tail * 0.5], [tx - 1 + (tail > 1 ? 1 : 0), ty - 7]]; for (let i = 0; i < 3; i++) { ln(p, pts[i], pts[i + 1], C[2]); ln(p, [pts[i][0] + 1, pts[i][1]], [pts[i + 1][0] + 1, pts[i + 1][1]], C[1]); } p.set(pts[3][0], pts[3][1], C[4]); }
    else if (k === 'dog') { const tx = bx, ty = cy - 1; ln(p, [tx, ty], [tx - 2, ty - 3 - (tail > 0 ? 1 : 0)], C[2]); ln(p, [tx + 1, ty], [tx - 1, ty - 3 - (tail > 0 ? 1 : 0)], C[1]); p.set(tx - 2, ty - 4 - (tail > 0 ? 1 : 0), C[3]); }
    else { ln(p, [bx, cy - 2], [bx - 1, cy + 4 + (tail ? 1 : 0)], C[1]); rr(p, bx - 2, cy + 4 + (tail ? 1 : 0), 2, 2, spec.spot); }
    vol(p, cx, cy, rx, ry, C, null);
    if (k !== 'cow') for (let x = Math.ceil(cx - rx + 2); x <= cx + rx - 2; x++) p.set(x, Math.round(cy + ry), C[3]);
    if (anim === 'sit') { vol(p, bx + 2, cy + ry - 1, 3, 2.5, C); }
    if (k === 'cow') { // spots
      p.ellipse(cx - 2, cy - 1, 2.5, 1.8, spec.spot); p.ellipse(cx + 4, cy + 1, 1.6, 1.4, spec.spot); p.set(cx + 1, cy - 3, spec.spot);
      rr(p, cx + 2, cy + ry, 3, 2, spec.nose); p.set(cx + 2, cy + ry + 1, '#c87a7a');      // udder
    }
    for (let i = 0; i < 2; i++) {
      const x = legX[i]; const sitBack = anim === 'sit' && i === 0;
      if (sitBack) { rr(p, x + 1, G - 1, 3, 2, C[2]); continue; }
      const y0 = cy + ry - 1, y1 = G - lift[i * 2];
      rr(p, x, y0, lw, y1 - y0 + 1, C[2]); p.set(x, Math.round(y1), C[3]);
      if (k === 'cow') { rr(p, x, y1 - 1, 2, 2, '#5a4a40'); }
    }
    // head
    const hx = Math.round(fx + (k === 'cow' ? 1 : 0.5) + headDX), hy = Math.round(cy - ry - (k === 'cow' ? 0 : 1.5) + headDY - (anim === 'sit' ? 2 : 0));
    vol(p, hx, hy, hr, hr - (k === 'cat' ? 0.5 : 0), C);
    if (k === 'cat') {
      p.poly([[hx - 3, hy - 2], [hx - 2, hy - 6], [hx, hy - 3]], C[2]); p.set(hx - 2, hy - 4, spec.nose);
      p.poly([[hx, hy - 3], [hx + 2, hy - 6], [hx + 3, hy - 2]], C[2]); p.set(hx + 2, hy - 4, C[1]);
      p.set(hx + 3, hy + 1, spec.nose); p.set(hx + 1, hy + 2, C[4]); p.set(hx + 2, hy + 2, C[4]);
    } else if (k === 'dog') {
      rr(p, hx + 2, hy, 3, 2, C[3]); p.set(hx + 4, hy, spec.nose); p.set(hx + 3, hy + 2, C[1]);
      rr(p, hx - 3, hy - 3, 2, 4 + (anim === 'happy' && f % 2 ? -1 : 0), C[1]); p.set(hx - 2, hy - 3, C[0]);
      if (anim === 'happy') p.set(hx + 3, hy + 2, '#e86a7a');
    } else {
      rr(p, hx + 1, hy + 1, 4, 3, spec.nose); p.set(hx + 4, hy + 2, '#b86a6a');
      rr(p, hx - 3, hy - 2, 2, 1, C[2]); p.set(hx - 4, hy - 2, C[1]);
      p.set(hx - 1, hy - 4, '#efe0b8'); p.set(hx, hy - 5, '#efe0b8'); p.set(hx + 1, hy - 4, '#d8c898');
      p.set(hx - 2, hy - 1, spec.spot); p.set(hx - 1, hy - 2, spec.spot);
    }
    eye(p, hx + (k === 'cow' ? 0 : 1), hy - 1, eyes, spec.eye);
  } else {
    // front (d) / back (u)
    const front = dir === 'd';
    const bodyRx = big ? 6 : k === 'dog' ? 4 : 3.5, bodyRy = big ? 5 : 3;
    const by = G - bodyRy - (big ? 2 : 0.5) + bob + crouch;
    const hr2 = big ? 2.5 : 2, hy2 = G - 1.5 + crouch * 0;
    // haunches (behind the body), then the tail from behind
    vol(p, cx - bodyRx + 0.5, hy2, hr2, 1.5, C); vol(p, cx + bodyRx - 0.5, hy2, hr2, 1.5, C);
    vol(p, cx, by, bodyRx, bodyRy, C, front && !big ? belly : null);
    if (!front) {
      if (k === 'cat') { const tw = tail > 1 ? 1 : 0; ln(p, [cx, by - 1], [cx + 1 + tw, by - 7], C[2]); ln(p, [cx + 1, by - 1], [cx + 2 + tw, by - 7], C[1]); p.set(cx + 1 + tw, by - 8, C[4]); }
      else if (k === 'dog') { ln(p, [cx, by - 1], [cx + (tail > 0 ? 2 : -1), by - 5], C[2]); p.set(cx + (tail > 0 ? 2 : -1), by - 6, C[3]); }
    }
    if (k === 'cow') { p.ellipse(cx - 3, by - 1, 1.6, 1.6, spec.spot); p.set(cx + 3, by + 1, spec.spot); p.set(cx + 4, by + 1, spec.spot); }
    if (!front && k === 'cow') { ln(p, [cx, by - 3], [cx, by + 3], C[1]); rr(p, cx - 1, by + 3, 2, 2, spec.spot); }
    // front legs
    const lw = big ? 2 : 1; const lx = [Math.round(cx - (big ? 3 : 2)), Math.round(cx + (big ? 1 : 1))];
    if (front || big) for (let i = 0; i < 2; i++) { const y0 = Math.round(by), y1 = G - lift[i]; rr(p, lx[i], y0, lw, y1 - y0 + 1, C[2]); p.set(lx[i], y1, C[3]); if (big) rr(p, lx[i], y1 - 1, 2, 2, '#5a4a40'); }
    // head
    const hx = cx, hy = Math.round(by - bodyRy - hr + (big ? 4 : 2.5) + headDY * (front ? 0.5 : 0.2) - (anim === 'sit' ? 1 : 0));
    vol(p, hx, hy, hr + (big ? 0.5 : 0), hr - 0.5, C);
    if (k === 'cat') {
      p.poly([[hx - 4, hy - 1], [hx - 3, hy - 6], [hx - 1, hy - 3]], C[2]); p.poly([[hx + 1, hy - 3], [hx + 3, hy - 6], [hx + 4, hy - 1]], C[2]);
      p.set(hx - 3, hy - 4, front ? spec.nose : C[1]); p.set(hx + 3, hy - 4, front ? spec.nose : C[1]);
    } else if (k === 'dog') {
      rr(p, hx - 5, hy - 2, 2, 4, C[1]); rr(p, hx + 3, hy - 2, 2, 4, C[1]);
    } else {
      rr(p, hx - 6, hy - 2, 2, 1, C[2]); rr(p, hx + 4, hy - 2, 2, 1, C[2]);
      p.set(hx - 3, hy - 4, '#efe0b8'); p.set(hx - 4, hy - 5, '#efe0b8'); p.set(hx + 3, hy - 4, '#efe0b8'); p.set(hx + 4, hy - 5, '#efe0b8');
      if (front) p.ellipse(hx + 1, hy - 2, 1.4, 1.2, spec.spot);
    }
    if (front) {
      eye(p, hx - 2, hy - 1, eyes, spec.eye); eye(p, hx + 2, hy - 1, eyes, spec.eye);
      if (k === 'cow') { rr(p, hx - 2, hy + 1, 5, 3, spec.nose); p.set(hx - 1, hy + 2, '#b86a6a'); p.set(hx + 1, hy + 2, '#b86a6a'); }
      else if (k === 'dog') { rr(p, hx - 1, hy + 1, 3, 2, C[3]); p.set(hx, hy + 1, spec.nose); if (anim === 'happy') p.set(hx, hy + 3, '#e86a7a'); }
      else { p.set(hx, hy + 1, spec.nose); p.set(hx - 1, hy + 2, C[4]); p.set(hx + 1, hy + 2, C[4]); }
    }
  }
  p.outline(C[0]);
  return p;
}
function eye(p, x, y, state, col) {
  const ink = '#1a1014';
  if (state === 'blink') { p.set(x, y + 1, ink); return; }
  if (state === 'happy') { p.set(x - 1, y + 1, ink); p.set(x, y, ink); p.set(x + 1, y + 1, ink); return; }
  p.set(x, y, ink); p.set(x, y + 1, col === ink ? ink : col);
}
// sleeping: a curled ball with the head tucked in, breathing frame
function curled(spec, f, W, H) {
  const k = spec.kind, C = spec.c; const p = new PixelCanvas(W, H); const G = H - 2;
  if (k === 'chicken') { vol(p, W / 2, G - 4 + f * 0, 5, 4 - f * 0.5, C); vol(p, W / 2 + 3, G - 8 + f, 2.5, 2.5, C); p.set(W / 2 + 3, G - 11 + f, '#d83a3a'); p.set(W / 2 + 4, G - 11 + f, '#d83a3a'); p.set(W / 2 + 5, G - 8 + f, '#1a1014'); p.outline(C[0]); return p; }
  const big = k === 'cow'; const rx = big ? 10 : 6.5, ry = big ? 5.5 - f * 0.5 : 3.5 - f * 0.5;
  const cx = W / 2, cy = G - ry;
  vol(p, cx, cy, rx, ry, C, big ? null : C[3]);
  if (big) { p.ellipse(cx - 3, cy - 1, 2.6, 1.8, spec.spot); p.set(cx + 4, cy, spec.spot); }
  // tail wrapped around the front
  if (k === 'cat') { ln(p, [cx - rx + 1, cy + ry - 1], [cx + 2, cy + ry], C[1]); p.set(cx + 3, cy + ry, C[4]); }
  const hx = cx + rx - (big ? 3 : 2), hy = cy - 1 + (big ? 1 : 0);
  vol(p, hx, hy, big ? 3.5 : 3, big ? 3 : 2.5, C);
  if (k === 'cat') { p.poly([[hx - 2, hy - 1], [hx - 1, hy - 5], [hx + 1, hy - 2]], C[2]); p.set(hx - 1, hy - 3, spec.nose); }
  else if (k === 'dog') { rr(p, hx - 2, hy - 1, 2, 3, C[1]); rr(p, hx + 2, hy, 2, 2, C[3]); p.set(hx + 3, hy, spec.nose); }
  else { rr(p, hx + 1, hy, 3, 2, spec.nose); p.set(hx - 1, hy - 3, '#efe0b8'); }
  p.set(hx, hy, '#1a1014'); p.set(hx + 1, hy, '#1a1014');
  p.outline(C[0]);
  return p;
}

// ---------------------------------------------------------------- chicken
function chicken(spec, anim, dir, f) {
  const C = spec.c; const [W, H] = SIZE.chicken; const p = new PixelCanvas(W, H); const G = H - 2;
  if (anim === 'sleep') return curled(spec, f, W, H);
  let bob = 0, peck = 0, lift = [0, 0], eyes = 'open', crouch = 0, flap = 0;
  if (anim === 'idle') { bob = f === 2 ? 1 : 0; if (f === 3) eyes = 'blink'; }
  else if (anim === 'walk') { lift = [[1, 0], [0, 0], [0, 1], [0, 0]][f]; bob = f % 2 ? 0 : -1; }
  else if (anim === 'eat') peck = [2, 5, 3, 5][f];
  else if (anim === 'happy') { bob = [0, -2, -3, -1][f]; flap = f % 2 ? 1 : 0; eyes = 'happy'; }
  else if (anim === 'sit' || anim === 'produce') { crouch = 2 + (anim === 'produce' ? f : 0); }
  const cx = W / 2, cy = G - 5 + bob + crouch;
  const comb = '#d8323a', combD = '#a01c28', beak = '#f2b030', leg = '#e88a2a';
  // legs
  if (!crouch) for (let i = 0; i < 2; i++) { const x = cx - 2 + i * 3; p.vline(x, cy + 3, G - lift[i], leg); p.set(x + (dir === 's' ? 1 : (i ? 1 : -1)), G - lift[i], leg); }
  if (dir === 's') {
    // tail feathers
    p.poly([[cx - 4, cy - 1], [cx - 7, cy - 6], [cx - 5, cy - 6], [cx - 2, cy - 2]], C[2]); p.set(cx - 6, cy - 5, C[3]);
    vol(p, cx, cy, 5, 4, C);
    // wing
    p.ellipse(cx - 1, cy + 0 - flap, 2.5, 1.6, C[1]); p.hline(cx - 2, cx, cy - 1 - flap, C[3]);
    const hx = cx + 3 + (peck ? 1 : 0), hy = cy - 5 + peck;
    vol(p, hx, hy, 2.5, 2.5, C);
    p.set(hx - 1, hy - 3, comb); p.set(hx, hy - 4, comb); p.set(hx + 1, hy - 3, comb); p.set(hx, hy - 3, combD);
    p.set(hx + 3, hy, beak); p.set(hx + 4, hy, beak); p.set(hx + 3, hy + 1, '#c07818'); p.set(hx + 2, hy + 2, comb);
    eye(p, hx + 1, hy - 1, eyes, spec.eye);
  } else {
    const front = dir === 'd';
    if (!front) { p.poly([[cx - 2, cy - 2], [cx - 1, cy - 8], [cx + 2, cy - 8], [cx + 2, cy - 2]], C[2]); p.set(cx, cy - 7, C[3]); }
    vol(p, cx, cy, 4.5, 4, C, front ? C[3] : null);
    p.set(cx - 5, cy - flap, C[1]); p.set(cx + 4, cy - flap, C[1]); p.vline(cx - 5, cy - flap, cy + 1 - flap, C[1]); p.vline(cx + 4, cy - flap, cy + 1 - flap, C[1]);
    const hx = cx - 0.5, hy = cy - 5 + peck * (front ? 0.6 : 0.2);
    vol(p, hx, hy, 2.5, 2.5, C);
    p.set(Math.round(hx), Math.round(hy - 3), comb); p.set(Math.round(hx), Math.round(hy - 4), comb); p.set(Math.round(hx) - 1, Math.round(hy - 3), combD);
    if (front) {
      eye(p, Math.round(hx) - 2, Math.round(hy) - 1, eyes, spec.eye); eye(p, Math.round(hx) + 1, Math.round(hy) - 1, eyes, spec.eye);
      p.set(Math.round(hx), Math.round(hy) + 1, beak); p.set(Math.round(hx) - 1, Math.round(hy) + 1, beak); p.set(Math.round(hx), Math.round(hy) + 2, comb);
    }
  }
  p.outline(C[0]);
  return p;
}

const DIRS = ['d', 'u', 's'];
registerBaker('creatures', A => {
  for (const id in LIFE_CRITTERS) {
    const spec = LIFE_CRITTERS[id]; const [W, H] = SIZE[spec.kind];
    for (const anim in LIFE_ANIMS) {
      if (anim === 'produce' && (spec.kind === 'cat' || spec.kind === 'dog')) continue;
      for (const d of DIRS) for (let f = 0; f < LIFE_ANIMS[anim]; f++) {
        const p = spec.kind === 'chicken' ? chicken(spec, anim, d, f) : quad(spec, anim, d, f);
        A.add(`lf:${id}:${anim}:${d}:${f}`, p, { ox: Math.floor(W / 2), oy: H - 1 });
      }
    }
  }
});
export const _paintCritter = (id, anim, dir, f) => { const s = LIFE_CRITTERS[id]; return s.kind === 'chicken' ? chicken(s, anim, dir, f) : quad(s, anim, dir, f); };
