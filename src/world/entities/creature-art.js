// Creature frames for combat entities (owner: SYS combat).
// The ART creatures pass bakes `m:<id>:<anim>:<d|u|s>:<f>` / `b:<id>:<anim>:<f>` into the 'creatures'
// atlas group; when a sprite is present the entity draws it. When it is not (yet) baked, the frames
// below are painted procedurally from the enemy colours so every monster stays a readable, shaded,
// outlined pixel creature instead of a magenta box. Frames are painted lazily once per monster type
// and cached (no per-frame allocation), plus a white silhouette per frame for hit flashes.
import { PixelCanvas, makeCanvas } from '../../art/pixel.js';
import { shade, mix } from '../../art/color.js';
import { atlas } from '../../render/atlas.js';

export const MON_ANIMS = { idle: 4, move: 4, attack: 4, hurt: 2, die: 5 };
export const BOSS_ANIMS = { idle: 4, move: 6, slam: 8, sweep: 6, summon: 6, hurt: 2, die: 8, intro: 8, enrage: 4 };
const DIRS = ['d', 'u', 's'];
const MW = 32, MH = 32, MOX = 16, MOY = 30;          // monster frame size / feet anchor
const BW = 80, BH = 80, BOX = 40, BOY = 76;          // boss frame size / feet anchor

const h2 = (x, y) => { let h = (x * 374761393 + y * 668265263) | 0; h = (h ^ (h >>> 13)) * 1274126177; return ((h ^ (h >>> 16)) >>> 0) / 4294967296; };
const INK = '#1a1020', WHITE = '#fff8f0';

// --- generic shaded shapes -----------------------------------------------------------------------
// Shaded ellipse lit from the top-left: dark / mid / light bands + a specular dot.
function blobFill(p, cx, cy, rx, ry, c, { spec = true, band = 0 } = {}) {
  for (let y = Math.floor(cy - ry - 1); y <= Math.ceil(cy + ry + 1); y++) for (let x = Math.floor(cx - rx - 1); x <= Math.ceil(cx + rx + 1); x++) {
    const nx = (x + .5 - cx) / (rx + .35), ny = (y + .5 - cy) / (ry + .35), d = nx * nx + ny * ny;
    if (d > 1) continue;
    const l = -nx * .55 - ny * .8 + band;
    p.set(x, y, l > .62 ? c.hi : l > -.25 ? c.mid : d > .55 || l < -.6 ? c.dk : c.mid2);
  }
  if (spec) { const sx = Math.round(cx - rx * .45), sy = Math.round(cy - ry * .5); p.set(sx, sy, c.spec); if (rx > 4) p.set(sx + 1, sy, c.spec); if (ry > 4) p.set(sx, sy + 1, c.hi); }
}
function polyFill(p, pts, c, tone = 'mid') { p.poly(pts, c[tone]); }
function ramp3(cols) {
  const [dk, mid, hi] = cols;
  return { ol: shade(dk, -.55), dk, mid2: mix(dk, mid, .55), mid, hi, spec: mix(hi, '#ffffff', .6), glow: hi };
}
function eyesFront(p, cx, cy, gap, c = INK, h = 2, glow = null) {
  for (const s of [-1, 1]) {
    const x = Math.round(cx + s * gap) - (s < 0 ? 1 : 0);
    p.rect(x, cy, 2, h, glow || c);
    p.set(x, cy, glow ? WHITE : WHITE);
  }
}
function eyeSide(p, x, y, c = INK, h = 2, glow = null) { p.rect(x, y, 2, h, glow || c); p.set(x + 1, y, WHITE); }
function finish(p, c) { p.outline(c.ol); return p; }
// Dissolve for death frames: knock out pixels by ordered noise as k grows, tint toward dark.
function dissolve(p, k, c) {
  if (k <= 0) return;
  for (let y = 0; y < p.h; y++) for (let x = 0; x < p.w; x++) {
    if (!p.opaque(x, y)) continue;
    const n = h2(x, y);
    if (n < k * .95 - (y / p.h) * .25) p.data[y * p.w + x] = 0;
    else if (n < k * 1.25) p.set(x, y, c.dk);
  }
}

// --- pose from anim/frame ------------------------------------------------------------------------
function pose(anim, f) {
  const P = { sq: 0, lift: 0, lean: 0, open: 0, hurt: false, die: 0, flap: 0, step: 0, glow: 0 };
  switch (anim) {
    case 'idle': P.sq = [0, .06, .1, .05][f]; P.flap = [0, 1, 2, 1][f]; P.step = 0; P.glow = [0, .3, .6, .3][f]; break;
    case 'move': P.sq = [.16, -.16, -.08, .1][f]; P.lift = [0, 3, 4, 1][f]; P.flap = [0, 1, 2, 1][f]; P.step = f; P.glow = .3; break;
    case 'attack': P.sq = [.26, .32, -.22, .06][f]; P.lean = [-1, -2, 3, 1][f]; P.open = [0, 0, 1, .5][f]; P.flap = [2, 2, 0, 1][f]; P.glow = [.6, 1, 1, .4][f]; P.lift = [0, 0, 2, 0][f]; break;
    case 'hurt': P.sq = [-.12, .08][f]; P.lean = -2; P.hurt = true; P.flap = 2; break;
    case 'die': P.sq = .1 + f * .1; P.die = f / 4; P.hurt = true; P.flap = 2; P.lift = 0; break;
  }
  return P;
}

// --- monster body plans ----------------------------------------------------------------------------
// Each painter draws one frame on a 32x32 canvas with the feet at (16, 30). dir: 'd' | 'u' | 's' (right).
const PLANS = {
  // Gel blob (slime, ember slime): squash & stretch, anime eyes, glossy top.
  blob(p, c, P, dir, v) {
    const R = v === 'ember' ? 8 : 7.5;
    const rx = R * (1 + P.sq * .9), ry = R * .82 * (1 - P.sq * .8);
    const cx = 16 + (dir === 's' ? P.lean * .6 : 0), cy = 30 - ry - P.lift;
    blobFill(p, cx, cy, rx, ry, c);
    // jelly foot
    p.rect(Math.round(cx - rx + 2), Math.round(cy + ry - 1), Math.round(rx * 2 - 3), 1, c.dk);
    if (v === 'ember') {
      // flame crest + glowing cracks
      const fl = [c.hi, '#fff0a0', c.mid];
      const top = Math.round(cy - ry);
      const hgt = 3 + ((P.flap + 1) % 3);
      p.poly([[cx - 3, top + 2], [cx - 1, top - hgt], [cx + 1, top + 1], [cx + 2, top - hgt + 1], [cx + 4, top + 2]], fl[0]);
      p.set(Math.round(cx), top - 1, fl[1]); p.set(Math.round(cx) + 1, top, fl[1]);
      p.set(Math.round(cx + rx * .4), Math.round(cy + ry * .4), '#ffd070'); p.set(Math.round(cx + rx * .4) + 1, Math.round(cy + ry * .4) - 1, '#ffd070');
    } else {
      // drop of gel on top
      p.set(Math.round(cx - 1), Math.round(cy - ry) - 1, c.mid); p.set(Math.round(cx), Math.round(cy - ry) - 1, c.hi);
    }
    const ey = Math.round(cy - ry * .05);
    if (dir === 'd') {
      if (P.hurt) { for (const s of [-1, 1]) { const x = Math.round(cx + s * 3); p.set(x - 1, ey - 1, INK); p.set(x + 1, ey + 1, INK); p.set(x, ey, INK); p.set(x + 1, ey - 1, INK); p.set(x - 1, ey + 1, INK); } }
      else eyesFront(p, cx, ey, 3, INK, 3);
      if (P.open) { p.rect(Math.round(cx - 1), ey + 3, 3, 2, '#5a1424'); p.set(Math.round(cx), ey + 4, '#f06a6a'); }
      else { p.set(Math.round(cx - 1), ey + 3, c.ol); p.set(Math.round(cx + 1), ey + 3, c.ol); p.set(Math.round(cx), ey + 4, c.ol); }
      p.set(Math.round(cx - 5), ey + 2, '#f0a0a0'); p.set(Math.round(cx + 5), ey + 2, '#f0a0a0');
    } else if (dir === 's') {
      const ex = Math.round(cx + rx * .45);
      if (P.hurt) { p.set(ex, ey, INK); p.set(ex + 1, ey + 1, INK); p.set(ex + 1, ey - 1, INK); }
      else eyeSide(p, ex, ey, INK, 3);
      if (P.open) p.rect(ex + 1, ey + 3, 2, 2, '#5a1424');
    }
    finish(p, c);
  },
  // Spore puff: round floating puffball with mushroom spots and a tiny cap.
  puff(p, c, P, dir) {
    const R = 8.5 * (1 + P.sq * .5), ry = 8 * (1 - P.sq * .5);
    const cx = 16, cy = 22 - P.lift - [0, 1, 1, 0][P.flap % 4];
    blobFill(p, cx, cy, R, ry, c);
    const spots = [[-4, -4, 2], [3, -5, 1], [5, 0, 1], [-6, 1, 1], [0, -1, 1]];
    for (const [sx, sy, s] of spots) { if (dir === 'u' || sx * (dir === 's' ? 1 : 1) > -9) { p.rect(Math.round(cx + sx), Math.round(cy + sy), s + 1, s, c.spec); } }
    // frill skirt
    for (let i = -6; i <= 6; i += 2) p.set(Math.round(cx + i), Math.round(cy + ry), i & 2 ? c.dk : c.mid2);
    if (dir !== 'u') {
      const ex = dir === 's' ? Math.round(cx + 3) : Math.round(cx); const ey = Math.round(cy + 1);
      if (dir === 'd') eyesFront(p, ex, ey, 3, INK, 2); else eyeSide(p, ex + 1, ey);
      if (P.open) p.rect(ex - 1, ey + 3, 3, 2, '#2a1a24');
    }
    if (P.glow > .5) for (let i = 0; i < 4; i++) { const a = i * 1.7 + P.glow; p.set(Math.round(cx + Math.cos(a) * (R + 3)), Math.round(cy + Math.sin(a) * (ry + 2)), c.hi); }
    finish(p, c);
  },
  // Cave bat / frost bat: round body, big ears, membrane wings flapping.
  bat(p, c, P, dir) {
    const cx = 16, cy = 18 - P.lift * .5;
    const up = [-5, -1, 3, -1][P.flap % 4];       // wing tip height offset
    const wing = (s, back) => {
      const w = c[back ? 'dk' : 'mid2'];
      const x0 = cx + s * 3, tipx = cx + s * 13, tipy = cy + up;
      p.poly([[x0, cy - 2], [cx + s * 8, cy - 4 + up * .5], [tipx, tipy], [cx + s * 10, cy + 2 + up * .3], [cx + s * 7, cy + 1], [cx + s * 5, cy + 3]], w);
      p.line(x0, cy - 2, tipx, tipy, c.dk);
      p.line(Math.round(cx + s * 8), Math.round(cy - 4 + up * .5), Math.round(cx + s * 7), cy + 1, c.dk);
    };
    if (dir === 's') { wing(-1, true); } else { wing(-1, false); wing(1, false); }
    blobFill(p, cx, cy, 4.5, 4.5 * (1 - P.sq * .3), c);
    // ears
    p.poly([[cx - 4, cy - 2], [cx - 3, cy - 8], [cx - 1, cy - 4]], c.mid); p.poly([[cx + 4, cy - 2], [cx + 3, cy - 8], [cx + 1, cy - 4]], c.mid);
    p.set(cx - 3, cy - 6, c.hi); p.set(cx + 3, cy - 6, c.hi);
    if (dir === 's') wing(1, false);
    if (dir === 'd') {
      eyesFront(p, cx, cy - 1, 2, INK, 2, P.hurt ? null : '#ff5a5a');
      p.set(cx - 1, cy + 3, WHITE); p.set(cx + 1, cy + 3, WHITE);
      if (P.open) p.rect(cx - 1, cy + 2, 3, 1, '#3a0a14');
    } else if (dir === 's') { eyeSide(p, cx + 2, cy - 1, INK, 2, P.hurt ? null : '#ff5a5a'); p.set(cx + 3, cy + 3, WHITE); }
    // feet
    p.set(cx - 1, cy + 5, c.dk); p.set(cx + 1, cy + 5, c.dk);
    finish(p, c);
  },
  // Four-legged critters: mossling (bushy), magma crab, sand skink, void hound.
  beast(p, c, P, dir, v) {
    const crab = v === 'crab', skink = v === 'skink', hound = v === 'hound', moss = v === 'moss';
    const L = P.step % 2 ? 1 : -1, cx = 16 + (dir === 's' ? P.lean : 0), base = 30;
    const legs = (pts) => { for (const [x, len, ph] of pts) { const o = (ph ? L : -L) * (P.step >= 0 && P.lift === 0 && P.step !== 0 ? 1 : 0); p.rect(Math.round(x), base - len + Math.min(0, o), 2, len, c.dk); p.set(Math.round(x), base - 1, c.ol); } };
    if (crab) {
      const ry = 4.5 * (1 - P.sq * .6), rx = 9 * (1 + P.sq * .4), cy = base - 6 - P.lift * .3;
      for (let i = 0; i < 3; i++) for (const s of [-1, 1]) { const lx = cx + s * (4 + i * 2.5), ly = cy + 2; p.line(Math.round(lx), Math.round(ly), Math.round(lx + s * 3), base - 1 + ((i + P.step) % 2 ? -1 : 0), c.dk); }
      // claws
      const cl = P.open ? 3 : 1, ch = dir === 's' ? 1 : 0;
      for (const s of (dir === 's' ? [1] : [-1, 1])) {
        const kx = cx + s * (dir === 's' ? 9 + P.lean : 10), ky = cy - 3 - (P.lean < 0 ? 2 : 0);
        blobFill(p, kx, ky, 3, 2.5, c, { spec: false });
        p.rect(Math.round(kx + s * 1), Math.round(ky - 2 - cl), 2, cl + 1, c.mid); p.set(Math.round(kx + s * 2), Math.round(ky - 3 - cl), c.hi);
      }
      blobFill(p, cx - ch, cy, rx, ry, c);
      // molten seams on the shell
      for (let i = -2; i <= 2; i++) p.set(Math.round(cx + i * 3), Math.round(cy + 1 + Math.abs(i) * .5), '#ffb050');
      if (dir !== 'u') { const ex = dir === 's' ? Math.round(cx + 5) : cx; p.rect(ex - 3, Math.round(cy - ry - 2), 1, 2, c.dk); p.rect(ex + 2, Math.round(cy - ry - 2), 1, 2, c.dk); p.set(ex - 3, Math.round(cy - ry - 3), WHITE); p.set(ex + 2, Math.round(cy - ry - 3), WHITE); }
      return finish(p, c);
    }
    if (skink) {
      const cy = base - 4 - P.lift * .3;
      if (dir === 's') {
        // long low lizard, tail to the left
        const sw = P.step % 2 ? 1 : -1;
        p.poly([[cx - 4, cy - 1], [cx - 13, cy + 1 + sw], [cx - 4, cy + 2]], c.mid2);
        blobFill(p, cx, cy, 7, 3 * (1 - P.sq * .4), c);
        blobFill(p, cx + 7 + P.lean * .5, cy - 2, 3.5, 2.8, c, { spec: false });
        legs([[cx - 4, 3, 0], [cx + 3, 3, 1]]);
        eyeSide(p, Math.round(cx + 8 + P.lean * .5), Math.round(cy - 3), INK, 1);
        if (P.open) p.rect(Math.round(cx + 9 + P.lean * .5), Math.round(cy - 1), 2, 1, '#5a1424');
        for (let i = -4; i <= 4; i += 3) p.set(Math.round(cx + i), Math.round(cy - 2), c.hi);
      } else {
        // low, wide lizard seen from the front/back: splayed legs, flat head
        const sp = P.step % 2 ? 1 : 0;
        for (const s2 of [-1, 1]) { p.line(cx + s2 * 4, cy, cx + s2 * 8, cy + 2 - (s2 > 0 ? sp : 1 - sp), c.dk); p.line(cx + s2 * 8, cy + 2 - (s2 > 0 ? sp : 1 - sp), cx + s2 * 8, base - 1, c.dk); }
        if (dir === 'u') p.poly([[cx - 1, cy + 1], [cx + (sp ? 3 : -3), base], [cx + 1, cy + 1]], c.mid2);
        blobFill(p, cx, cy - 1, 6 * (1 + P.sq * .3), 3.5 * (1 - P.sq * .3), c);
        if (dir === 'd') {
          blobFill(p, cx, cy - 2 + P.lift * .2, 4, 2.8, c, { spec: false });
          eyesFront(p, cx, cy - 3, 2.5, INK, 2);
          if (P.open) p.rect(cx - 1, cy, 3, 1, '#5a1424'); else p.rect(cx - 1, cy, 3, 1, c.ol);
        } else for (let i = -3; i <= 3; i += 3) p.set(cx + i, cy - 3, c.hi);
      }
      return finish(p, c);
    }
    if (hound) {
      const cy = base - 8 - P.lift * .4;
      if (dir === 's') {
        legs([[cx - 6, 6, 0], [cx - 3, 6, 1], [cx + 3, 6, 0], [cx + 6, 6, 1]]);
        p.poly([[cx - 7, cy - 1], [cx - 12, cy - 5 - (P.step % 2)], [cx - 11, cy - 3], [cx - 7, cy + 1]], c.mid2);
        blobFill(p, cx, cy, 7.5, 3.6 * (1 - P.sq * .3), c);
        const hx = cx + 8 + P.lean * .6, hy = cy - 3 - (P.lean < 0 ? 1 : 0);
        blobFill(p, hx, hy, 3.6, 3, c, { spec: false });
        p.poly([[hx + 1, hy], [hx + 6, hy + 1 + P.open], [hx + 1, hy + 2]], c.mid);
        p.poly([[hx - 2, hy - 2], [hx - 2, hy - 7], [hx + 1, hy - 3]], c.dk);
        eyeSide(p, Math.round(hx + 1), Math.round(hy - 1), INK, 1, P.hurt ? null : '#c8a0ff');
        if (P.open) { p.set(Math.round(hx + 4), Math.round(hy + 2), WHITE); }
      } else {
        legs([[cx - 5, 5, 0], [cx + 3, 5, 1]]);
        blobFill(p, cx, cy, 5.5, 5 * (1 - P.sq * .3), c);
        if (dir === 'd') {
          blobFill(p, cx, cy - 5, 4, 3.4, c, { spec: false });
          p.poly([[cx - 4, cy - 6], [cx - 5, cy - 12], [cx - 1, cy - 8]], c.dk); p.poly([[cx + 4, cy - 6], [cx + 5, cy - 12], [cx + 1, cy - 8]], c.dk);
          eyesFront(p, cx, cy - 6, 2, INK, 1, P.hurt ? null : '#c8a0ff');
          p.rect(cx - 1, cy - 3, 3, 1 + P.open, c.ol);
        } else { p.poly([[cx - 1, cy + 2], [cx, base - 1], [cx + 2, cy + 2]], c.mid2); p.poly([[cx - 4, cy - 4], [cx - 5, cy - 10], [cx - 1, cy - 6]], c.dk); p.poly([[cx + 4, cy - 4], [cx + 5, cy - 10], [cx + 1, cy - 6]], c.dk); }
      }
      // void wisps on the back
      p.set(cx - 2, Math.round(cy - 4), c.spec); p.set(cx + 1, Math.round(cy - 5), c.hi);
      return finish(p, c);
    }
    // mossling: round mossy body with leafy crest and stubby legs
    const ry = 6.5 * (1 - P.sq * .6), rx = 7.5 * (1 + P.sq * .5), cy = base - 2 - ry - P.lift * .4;
    legs(dir === 's' ? [[cx - 4, 3, 0], [cx + 2, 3, 1]] : [[cx - 5, 3, 0], [cx + 3, 3, 1]]);
    blobFill(p, cx, cy, rx, ry, c);
    for (let i = 0; i < 16; i++) { const x = Math.round(cx - rx + h2(i, 3) * rx * 2), y = Math.round(cy - ry + h2(i, 7) * ry * 1.6); if (p.opaque(x, y)) p.set(x, y, h2(i, 9) > .5 ? c.hi : c.dk); }
    // leaf crest
    p.poly([[cx - 2, cy - ry + 1], [cx - 6, cy - ry - 4], [cx - 1, cy - ry - 1]], '#7ac25a');
    p.poly([[cx + 1, cy - ry + 1], [cx + 4, cy - ry - 5], [cx + 2, cy - ry]], '#a8e070');
    p.set(Math.round(cx + 3), Math.round(cy - ry - 4), '#e0ffb0');
    if (moss && dir !== 'u') {
      const ex = dir === 's' ? Math.round(cx + 3 + P.lean * .4) : cx, ey = Math.round(cy - 1);
      if (dir === 'd') eyesFront(p, ex, ey, 3, INK, 2); else eyeSide(p, ex + 1, ey, INK, 2);
      if (P.open) p.rect(ex - (dir === 's' ? -1 : 1), ey + 3, 3, 2, '#2a1a10'); else p.rect(ex - 1, ey + 3, 3, 1, c.ol);
    }
    finish(p, c);
  },
  // Vine lurker: carnivorous bulb with a toothy maw and writhing vines.
  vine(p, c, P, dir) {
    const cx = 16, base = 30, sw = [-1, 0, 1, 0][P.flap % 4];
    for (const s of [-1, 1]) { let x = cx + s * 4, y = base - 2; for (let i = 0; i < 7; i++) { const nx = x + s * 1.2, ny = y - 1.4 + Math.sin(i + sw) * .6; p.line(Math.round(x), Math.round(y), Math.round(nx), Math.round(ny), i > 4 ? c.hi : c.mid2); x = nx; y = ny; } p.set(Math.round(x), Math.round(y) - 1, '#d070a0'); }
    p.ellipse(cx - .5, base - 2, 6, 2, c.dk);
    const ry = 7 * (1 - P.sq * .5), rx = 6.5 * (1 + P.sq * .4), cy = base - 4 - ry + P.lean * (dir === 's' ? 0 : 0) - P.lift * .3;
    blobFill(p, cx + (dir === 's' ? P.lean * .5 : 0), cy, rx, ry, c);
    const mx = cx + (dir === 's' ? 3 + P.lean * .5 : 0), my = Math.round(cy + 1);
    if (dir !== 'u') {
      const o = 1 + Math.round(P.open * 3);
      p.rect(Math.round(mx - 3), my - 1, 7, o + 1, '#3a0a1a');
      for (let i = -3; i <= 3; i += 2) { p.set(Math.round(mx + i), my - 1, WHITE); p.set(Math.round(mx + i + 1), my + o - 1, WHITE); }
      p.set(Math.round(mx - 2), Math.round(cy - ry + 3), '#ffe070'); p.set(Math.round(mx + 2), Math.round(cy - ry + 3), '#ffe070');
    }
    // petal frill
    for (let i = 0; i < 5; i++) { const a = -Math.PI * (.15 + i * .175); p.set(Math.round(cx + Math.cos(a) * (rx + 1)), Math.round(cy + Math.sin(a) * (ry + 1)), '#d070a0'); }
    finish(p, c);
  },
  // Ice golemite: blocky stone-and-ice guardian with crystal spikes.
  golem(p, c, P, dir) {
    const cx = 16, base = 30, crouch = Math.max(0, P.sq) * 4, L = P.step % 2;
    // legs
    p.rect(cx - 6, base - 5, 4, 5 - (L && P.step ? 1 : 0), c.dk); p.rect(cx + 2, base - 5, 4, 5 - (!L && P.step ? 1 : 0), c.dk);
    const ty = base - 17 + crouch - P.lift * .3;
    const lean = dir === 's' ? P.lean : 0;
    // torso block
    p.poly([[cx - 8 + lean, ty + 2], [cx - 6 + lean, ty - 1], [cx + 6 + lean, ty - 1], [cx + 8 + lean, ty + 2], [cx + 7, base - 4], [cx - 7, base - 4]], c.mid);
    p.rect(cx - 7 + lean, ty - 1, 4, 3, c.hi); p.rect(cx + 3, base - 8, 4, 4, c.dk);
    for (let i = 0; i < 10; i++) { const x = cx - 6 + Math.round(h2(i, 5) * 12), y = ty + 2 + Math.round(h2(i, 8) * 9); if (p.opaque(x, y)) p.set(x, y, c.mid2); }
    // crystal spikes on the back/shoulders (behind the head)
    const cr = ['#5a8ac8', '#a8e0ff', '#f0fcff'];
    for (const [sx, h] of [[-7, 5], [0, 7], [6, 4]]) { const x = Math.round(cx + sx + lean), y = ty; p.poly([[x - 1.5, y], [x + .5, y - h], [x + 2.5, y]], cr[1]); p.set(x, y - 2, cr[2]); p.set(x + 1, y - 1, cr[0]); }
    // head
    const hx = cx + lean * 1.2, hy = ty - 2;
    p.rect(Math.round(hx - 4), hy - 4, 8, 6, c.mid); p.rect(Math.round(hx - 4), hy - 4, 3, 2, c.hi); p.rect(Math.round(hx - 4), hy + 1, 8, 1, c.dk);
    if (dir === 'd') { p.rect(Math.round(hx - 3), hy - 2, 2, 2, '#a8e0ff'); p.rect(Math.round(hx + 1), hy - 2, 2, 2, '#a8e0ff'); p.set(Math.round(hx - 3), hy - 2, WHITE); p.set(Math.round(hx + 1), hy - 2, WHITE); }
    else if (dir === 's') { p.rect(Math.round(hx + 1), hy - 2, 2, 2, '#a8e0ff'); p.set(Math.round(hx + 1), hy - 2, WHITE); }
    // arms: raised during windup
    const raise = P.open ? -2 : P.lean < 0 ? 6 : 0;
    for (const s of [-1, 1]) {
      const ax = cx + s * 10 + (dir === 's' ? lean : 0), ay = ty + 4 - raise;
      p.rect(Math.round(ax - 2), Math.round(ay), 4, 8, c.mid2); p.rect(Math.round(ax - 2), Math.round(ay + 6), 5, 4, c.mid); p.set(Math.round(ax - 1), Math.round(ay + 6), c.hi);
    }
    finish(p, c);
  },
  // Wisps: dust wisp (sandy flame ghost), star mote (twinkling star), warden shade (hooded wraith).
  wisp(p, c, P, dir, v) {
    const cx = 16, cy = 16 - P.lift * .4 + [0, -1, -1, 0][P.flap % 4];
    if (v === 'star') {
      const r = 7.5 * (1 - P.sq * .3), r2 = 3.4, sp = P.flap * .2;
      const pts = []; for (let i = 0; i < 10; i++) { const a = -Math.PI / 2 + i * Math.PI / 5 + sp * .3; const rr = i % 2 ? r2 : r; pts.push([cx + .5 + Math.cos(a) * rr, cy + .5 + Math.sin(a) * rr]); }
      p.poly(pts, c.mid); blobFill(p, cx, cy, 3.8, 3.8, c);
      if (dir !== 'u') { if (dir === 'd') eyesFront(p, cx, cy - 1, 1.5, INK, 2); else eyeSide(p, cx + 1, cy - 1); }
      for (let i = 0; i < 3; i++) { const a = i * 2.1 + P.flap; p.set(Math.round(cx + Math.cos(a) * 9), Math.round(cy + Math.sin(a) * 7), c.spec); }
      return finish(p, c);
    }
    if (v === 'shade') {
      // hooded wraith with a glowing mask and tattered hem
      const sw = [-1, 0, 1, 0][P.flap % 4];
      p.poly([[cx - 6, cy - 3], [cx, cy - 11], [cx + 6, cy - 3], [cx + 7, cy + 7], [cx + 4 + sw, cy + 11], [cx + 1, cy + 8], [cx - 2 + sw, cy + 12], [cx - 4, cy + 8], [cx - 7, cy + 9]], c.mid);
      p.poly([[cx - 6, cy - 3], [cx, cy - 11], [cx - 1, cy + 8], [cx - 4, cy + 8], [cx - 7, cy + 9]], c.mid2);
      p.poly([[cx + 2, cy - 9], [cx + 6, cy - 3], [cx + 4, cy - 2]], c.hi);
      if (dir !== 'u') {
        const mx = dir === 's' ? cx + 2 : cx;
        p.ellipse(mx - .5, cy - 4, 3, 3, INK);
        p.set(mx - 2, cy - 4, '#ffb0e8'); p.set(mx + 1, cy - 4, '#ffb0e8'); if (P.glow > .5) { p.set(mx - 2, cy - 5, WHITE); p.set(mx + 1, cy - 5, WHITE); }
      }
      // hands with orbs while casting
      if (P.open || P.glow > .7) { p.ellipse(cx - 8, cy + 1, 1.5, 1.5, c.hi); p.ellipse(cx + 8, cy + 1, 1.5, 1.5, c.hi); p.set(cx - 8, cy, WHITE); p.set(cx + 8, cy, WHITE); }
      return finish(p, c);
    }
    // dust wisp: teardrop flame of sand
    const sw = [-1, 0, 1, 0][P.flap % 4];
    p.poly([[cx - 6, cy + 1], [cx - 3, cy - 6], [cx + sw, cy - 12], [cx + 3, cy - 6], [cx + 6, cy + 1], [cx + 3, cy + 6], [cx - 3, cy + 6]], c.mid2);
    blobFill(p, cx, cy + 1, 5.5 * (1 + P.sq * .3), 5 * (1 - P.sq * .3), c);
    p.poly([[cx - 2, cy - 4], [cx + sw, cy - 10], [cx + 2, cy - 4]], c.hi);
    p.line(cx - 3, cy + 6, cx - 5 - sw, cy + 10, c.mid2); p.line(cx + 3, cy + 6, cx + 4 - sw, cy + 9, c.mid2);
    if (dir !== 'u') { if (dir === 'd') eyesFront(p, cx, cy, 2, INK, 2); else eyeSide(p, cx + 2, cy); if (P.open) p.rect(cx - 1, cy + 3, 3, 2, c.ol); }
    finish(p, c);
  },
};
const PLAN_OF = {
  slime: ['blob'], ember_slime: ['blob', 'ember'], spore_puff: ['puff'], bat: ['bat'], frost_bat: ['bat'],
  mossling: ['beast', 'moss'], magma_crab: ['beast', 'crab'], sand_skink: ['beast', 'skink'], void_hound: ['beast', 'hound'],
  vine_lurker: ['vine'], ice_golemite: ['golem'], dust_wisp: ['wisp', 'dust'], star_mote: ['wisp', 'star'], warden_shade: ['wisp', 'shade'],
};

function paintMonster(id, cols, anim, f, dir) {
  const p = new PixelCanvas(MW, MH), c = ramp3(cols), P = pose(anim, f);
  const [plan, v] = PLAN_OF[id] || ['blob'];
  PLANS[plan](p, c, P, dir, v);
  if (P.die > 0) dissolve(p, P.die, c);
  return p;
}

// --- bosses ----------------------------------------------------------------------------------------
function bossPose(anim, f) {
  // armL/armR: raise 0 (down) .. 1 (overhead), -1 swing forward; crouch px; glow 0..1; crack 0..1
  const P = { armL: 0, armR: 0, crouch: 0, glow: .4, lean: 0, step: 0, die: 0, open: 0, hurt: false, rise: 0 };
  switch (anim) {
    case 'idle': P.crouch = [0, 1, 1, 0][f]; P.glow = [.4, .55, .7, .55][f]; break;
    case 'move': P.step = f; P.crouch = [0, 1, 2, 0, 1, 2][f]; P.armL = [.1, 0, -.1, -.1, 0, .1][f]; P.armR = -P.armL; P.glow = .5; break;
    case 'slam': { const r = [.3, .6, .9, 1, 1, -.2, -.3, 0][f]; P.armL = P.armR = r; P.crouch = [1, 0, -1, -2, -2, 5, 4, 2][f]; P.glow = [.5, .7, .9, 1, 1, 1, .7, .5][f]; P.open = f >= 3 && f <= 5 ? 1 : 0; break; }
    case 'sweep': P.armR = [.2, .7, 1, -1, -.8, 0][f]; P.armL = [0, -.2, -.3, .4, .2, 0][f]; P.lean = [0, -2, -3, 4, 3, 0][f]; P.crouch = [0, 1, 2, 2, 1, 0][f]; P.glow = [.5, .7, .9, 1, .7, .5][f]; break;
    case 'summon': P.armL = P.armR = [.2, .6, 1, 1, 1, .4][f]; P.glow = [.6, .8, 1, 1, 1, .7][f]; P.open = f >= 2 && f <= 4 ? 1 : 0; P.crouch = [0, -1, -2, -2, -2, 0][f]; break;
    case 'hurt': P.hurt = true; P.lean = -3; P.crouch = [2, 1][f]; P.armL = P.armR = -.3; P.glow = .9; break;
    case 'die': P.die = f / 7; P.hurt = true; P.crouch = Math.min(10, f * 2); P.armL = P.armR = -.4; P.glow = Math.max(0, 1 - f / 6); break;
    case 'intro': P.rise = 1 - f / 7; P.crouch = Math.round((1 - f / 7) * 10); P.armL = P.armR = f >= 6 ? 1 : f / 10; P.glow = f / 7; P.open = f >= 6 ? 1 : 0; break;
    case 'enrage': P.armL = P.armR = [.8, 1, 1, .8][f]; P.open = 1; P.glow = 1; P.crouch = [-1, -2, -2, -1][f]; break;
  }
  return P;
}
function arm(p, c, sx, sy, raise, side, len, thick, fist, colsFist) {
  // raise: 0 hangs down, 1 overhead, negative = swung forward/out
  const a = Math.PI / 2 - raise * Math.PI * .95 * side * -1;   // angle from shoulder
  const ang = side > 0 ? Math.PI / 2 - raise * 2.6 : Math.PI / 2 + raise * 2.6;
  const ex = sx + Math.cos(ang) * len, ey = sy + Math.sin(ang) * len;
  for (let i = 0; i <= len; i++) { const k = i / len; p.ellipse(sx + (ex - sx) * k, sy + (ey - sy) * k, thick * (1 - k * .25), thick * (1 - k * .25), c.mid2); }
  blobFill(p, ex, ey, fist, fist, colsFist || c);
  return [ex, ey, a];
}
const BOSS_PLANS = {
  ember_golem(p, c0, P) {
    const c = ramp3(['#2e1a1c', '#5e3c34', '#a07a5c']);
    const cx = BOX, base = BOY, cr = Math.max(-3, P.crouch), L = P.step % 3;
    const lava = ['#7a2418', '#ff7a2a', '#ffd070', '#fff6c0'];
    // legs (thick pillars)
    const legTop = base - 24 + Math.max(0, cr);
    for (const [lx, up] of [[cx - 15, L === 1], [cx + 5, L === 2]]) {
      p.rect(lx, legTop + (up ? 1 : 0), 10, base - legTop - (up ? 2 : 0), c.mid2); p.rect(lx, legTop, 3, base - legTop - 2, c.mid);
      p.rect(lx - 1, base - 4 - (up ? 1 : 0), 12, 4, c.dk); p.rect(lx - 1, base - 4 - (up ? 1 : 0), 12, 1, c.mid);
      p.set(lx + 6, legTop + 8, '#ff7a2a'); p.set(lx + 7, legTop + 9, '#ffb050');
    }
    // torso: huge rounded boulder
    const ty = base - 36 + cr, lean = P.lean;
    blobFill(p, cx + lean, ty, 20, 16, c);
    // shoulder boulders
    blobFill(p, cx - 17 + lean, ty - 7, 8, 7, c); blobFill(p, cx + 17 + lean, ty - 7, 8, 7, c);
    // lava cracks
    const glowC = P.glow > .75 ? lava[3] : P.glow > .45 ? lava[2] : lava[1];
    const cracks = [[[-12, -6], [-7, -1], [-9, 5]], [[10, -8], [6, -2], [9, 6]], [[-3, 8], [2, 11], [6, 9]], [[-16, -9], [-19, -4]], [[16, -10], [19, -5]]];
    for (const cr2 of cracks) for (let i = 0; i + 1 < cr2.length; i++) p.line(Math.round(cx + lean + cr2[i][0]), Math.round(ty + cr2[i][1]), Math.round(cx + lean + cr2[i + 1][0]), Math.round(ty + cr2[i + 1][1]), glowC);
    // molten core
    const coreR = 4 + P.glow * 2;
    p.ellipse(cx + lean - .5, ty + 1, coreR + 1, coreR, lava[0]); p.ellipse(cx + lean - .5, ty + 1, coreR, coreR - 1, lava[1]); p.ellipse(cx + lean - .5, ty, coreR * .55, coreR * .5, lava[2]); p.set(cx + lean - 1, ty - 1, lava[3]);
    // head: small craggy dome sunk between shoulders
    const hx = cx + lean * 1.2, hy = ty - 15;
    blobFill(p, hx, hy, 8, 6, c);
    p.rect(Math.round(hx - 5), hy - 1, 10, 3, c.ol);
    const eye = P.hurt ? lava[1] : lava[2];
    p.rect(Math.round(hx - 4), hy, 3, 1, eye); p.rect(Math.round(hx + 1), hy, 3, 1, eye); p.set(Math.round(hx - 4), hy, lava[3]); p.set(Math.round(hx + 3), hy, lava[3]);
    if (P.open) { p.rect(Math.round(hx - 2), hy + 3, 4, 2, lava[0]); p.rect(Math.round(hx - 1), hy + 3, 2, 1, lava[2]); }
    // arms with giant fists
    const fist = { ...c, mid: c.mid, hi: c.hi };
    for (const [side, r] of [[-1, P.armL], [1, P.armR]]) {
      const [fx, fy] = arm(p, c, cx + lean + side * 22, ty - 5, r, side, 15, 4, 6.5, fist);
      p.set(Math.round(fx + side), Math.round(fy), glowC); p.set(Math.round(fx), Math.round(fy + 2), glowC);
    }
    // rubble crown spikes
    for (const [sx, h] of [[-5, 4], [0, 6], [5, 4]]) p.poly([[hx + sx - 2, hy - 4], [hx + sx, hy - 4 - h], [hx + sx + 2, hy - 4]], c.mid2);
    p.outline(c.ol);
    if (P.die > 0) dissolve(p, P.die * .9, c);
  },
  deep_warden(p, c0, P) {
    const c = ramp3(['#2a2444', '#5c5488', '#b4acd8']), robe = ramp3(['#140a22', '#2e1a4a', '#56387e']);
    const cx = BOX, base = BOY, cr = Math.max(-3, P.crouch);
    const vein = ['#3a0a4a', '#c060ff', '#ffd0f8', '#ffffff'];
    const glowC = P.glow > .75 ? vein[2] : vein[1];
    const ty = base - 40 + cr, lean = P.lean;
    // robe/cloak hem (no legs, floats slightly)
    const sw = (P.step % 3) - 1;
    p.poly([[cx - 16 + lean, ty], [cx + 16 + lean, ty], [cx + 20, base - 4], [cx + 12 + sw, base - 1], [cx + 5, base - 4], [cx - 2 + sw, base], [cx - 9, base - 4], [cx - 15 + sw, base - 1], [cx - 21, base - 4]], robe.mid);
    p.poly([[cx - 16 + lean, ty], [cx - 4 + lean, ty], [cx - 6, base - 3], [cx - 9, base - 4], [cx - 15 + sw, base - 1], [cx - 21, base - 4]], robe.dk);
    p.poly([[cx + 6 + lean, ty], [cx + 16 + lean, ty], [cx + 20, base - 4], [cx + 15, base - 3]], robe.hi);
    // glowing vein runes down the robe
    for (let i = 0; i < 5; i++) { const y = ty + 6 + i * 6; p.line(cx + lean - 1, y, cx + lean + 1 + (i % 2 ? 2 : -2), y + 3, glowC); }
    // armored chest
    blobFill(p, cx + lean, ty - 2, 14, 10, c);
    p.poly([[cx + lean - 6, ty - 6], [cx + lean, ty + 4], [cx + lean + 6, ty - 6], [cx + lean, ty - 9]], c.dk);
    p.ellipse(cx + lean - .5, ty - 4, 2.5 + P.glow, 2.5 + P.glow, vein[1]); p.set(cx + lean - 1, ty - 5, vein[3]);
    // pauldrons with crystal spikes
    for (const s of [-1, 1]) {
      blobFill(p, cx + lean + s * 15, ty - 7, 7, 5, c);
      p.poly([[cx + lean + s * 13, ty - 10], [cx + lean + s * 19, ty - 22], [cx + lean + s * 17, ty - 9]], vein[1]);
      p.set(Math.round(cx + lean + s * 18), ty - 18, vein[2]);
    }
    // hood + mask
    const hx = cx + lean * 1.3, hy = ty - 18;
    p.poly([[hx - 9, hy + 6], [hx - 7, hy - 6], [hx, hy - 11], [hx + 7, hy - 6], [hx + 9, hy + 6]], robe.mid);
    p.poly([[hx + 1, hy - 10], [hx + 7, hy - 6], [hx + 9, hy + 6], [hx + 5, hy + 5]], robe.hi);
    p.ellipse(hx - .5, hy + 1, 5, 5.5, INK);
    p.ellipse(hx - .5, hy + 1, 3.5, 4, '#e8dcf0'); p.rect(Math.round(hx - 3), hy + 4, 6, 1, '#b8a8c8');
    const eyeC = P.hurt ? vein[2] : vein[1];
    p.rect(Math.round(hx - 1), hy, 2, 2, eyeC); p.set(Math.round(hx - 1), hy, vein[3]);
    if (P.open) p.rect(Math.round(hx - 1), hy + 4, 2, 2, vein[0]);
    // floating halo of vein shards
    for (let i = 0; i < 6; i++) { const a = -Math.PI * (.1 + i * .16), R = 14 + P.glow * 2; const x = Math.round(hx + Math.cos(a) * R), y = Math.round(hy - 2 + Math.sin(a) * R * .7); p.rect(x, y, 2, 3, vein[1]); p.set(x, y, vein[2]); }
    // long arms with claw blades
    for (const [side, r] of [[-1, P.armL], [1, P.armR]]) {
      const [fx, fy] = arm(p, c, cx + lean + side * 17, ty - 4, r, side, 17, 3, 4, c);
      p.line(Math.round(fx), Math.round(fy), Math.round(fx + side * 5), Math.round(fy + 6), vein[2]);
      p.line(Math.round(fx - side), Math.round(fy + 1), Math.round(fx + side * 2), Math.round(fy + 7), vein[1]);
    }
    p.outline(c.ol);
    if (P.die > 0) dissolve(p, P.die * .9, c);
  },
};
function paintBoss(id, cols, anim, f) {
  const p = new PixelCanvas(BW, BH), c = ramp3(cols), P = bossPose(anim, f);
  (BOSS_PLANS[id] || BOSS_PLANS.ember_golem)(p, c, P);
  if (P.rise > 0) {          // intro: emerging from the ground (cut off below the floor line)
    const cut = Math.round(P.rise * 30);
    const q = new PixelCanvas(BW, BH); q.draw(p, 0, cut); for (let y = BOY + 1; y < BH; y++) for (let x = 0; x < BW; x++) q.data[y * BW + x] = 0; return q;
  }
  return p;
}

// --- caches ------------------------------------------------------------------------------------------
// frame = {img, white, w, h, ox, oy}
const monCache = new Map(), bossCache = new Map();
function whiteOf(img) {
  const c = makeCanvas(img.width, img.height), x = c.getContext('2d');
  x.drawImage(img, 0, 0); x.globalCompositeOperation = 'source-in'; x.fillStyle = '#ffffff'; x.fillRect(0, 0, c.width, c.height);
  return c;
}
// Frames for one monster type: frames[anim][dirIndex][f]
export function monsterFrames(id, cols) {
  let set = monCache.get(id); if (set) return set;
  set = {};
  for (const anim in MON_ANIMS) {
    set[anim] = DIRS.map(dir => { const out = []; for (let f = 0; f < MON_ANIMS[anim]; f++) { const img = paintMonster(id, cols, anim, f, dir).toCanvas(); out.push({ img, white: null, w: MW, h: MH, ox: MOX, oy: MOY }); } return out; });
  }
  monCache.set(id, set);
  return set;
}
export function bossFrames(id, cols) {
  let set = bossCache.get(id); if (set) return set;
  set = {};
  for (const anim in BOSS_ANIMS) { const out = []; for (let f = 0; f < BOSS_ANIMS[anim]; f++) out.push({ img: paintBoss(id, cols, anim, f).toCanvas(), white: null, w: BW, h: BH, ox: BOX, oy: BOY }); set[anim] = out; }
  bossCache.set(id, set);
  return set;
}
// White silhouette of a baked fallback frame (lazy).
export function whiteFrame(fr) { if (!fr.white) fr.white = whiteOf(fr.img); return fr.white; }
// White silhouette of an atlas sprite (lazy, cached by name).
const atlasWhite = new Map();
export function atlasWhiteOf(name) {
  let c = atlasWhite.get(name); if (c !== undefined) return c;
  const s = atlas.get(name); if (!s) { atlasWhite.set(name, null); return null; }
  const cv = makeCanvas(s.w, s.h), x = cv.getContext('2d');
  x.drawImage(s.img, s.sx, s.sy, s.w, s.h, 0, 0, s.w, s.h); x.globalCompositeOperation = 'source-in'; x.fillStyle = '#ffffff'; x.fillRect(0, 0, s.w, s.h);
  c = { img: cv, ox: s.ox, oy: s.oy, w: s.w, h: s.h }; atlasWhite.set(name, c);
  return c;
}
export function clearCreatureCache() { monCache.clear(); bossCache.clear(); atlasWhite.clear(); }
// Draw a frame (fallback or white) with feet at (x, y). flip mirrors around the anchor.
export function drawFrame(ctx, img, ox, w, oy, x, y, flip, alpha = 1) {
  const dx = Math.round(x) - (flip ? w - ox : ox), dy = Math.round(y) - oy;
  if (alpha < 1) ctx.globalAlpha = alpha;
  if (flip) { ctx.save(); ctx.translate(dx + w, dy); ctx.scale(-1, 1); ctx.drawImage(img, 0, 0); ctx.restore(); }
  else ctx.drawImage(img, dx, dy);
  if (alpha < 1) ctx.globalAlpha = 1;
}
