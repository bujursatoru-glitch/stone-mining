// Pooled particle system + floating text popups.
// Contract: createParticles() -> { emit(type, x, y, opts), update(dt), draw(ctx, cam), clear(), popup(text, x, y, color, opts) }
//
// Types (CONTRACTS §3): chips{color,n} dust spark sparkle{color} leaf petal snow ember firefly magic{color} smoke
// splash coin glint{color} ring{color} debris{colors,n}; extras: mote{color,glow} spore{color} ash star steam heart
// trail{color} bubble confetti shard{colors}.
// Common opts: n, color, colors, life, speed, dir (radians), spread, size, z (start height), vx, vy, ambient (bool), r (ring radius).
//
// No allocations per frame: particles live in a fixed array of preallocated records (swap-remove),
// colour strings are cached, and emissive particles (sparks, embers, fireflies, magic, popups) draw in the
// renderer's 'overlay' pass after lighting so they glow inside dark mines.
import { G } from '../G.js';
import { events } from '../core/events.js';
import { quality, adaptive, updateAdaptive, rnd, rr, shades, reduceMotion } from './fx-common.js';
import { gradSprite, GRAD_SIZE, puffStrip, PUFF_CELL, PUFF_FRAMES, fxSheet, SHEET_ROWS, SHEET_FRAMES, CELL } from './fx-sprites.js';
import { bakeText } from './fx-font.js';

const CAP = 1000;           // hard pool size (High); lower tiers stop earlier
const POP_CAP = 28;
const TAU = Math.PI * 2;
// render kinds
const K_PIX = 0, K_PUFF = 1, K_SHEET = 2, K_STAR = 3, K_DOT = 4, K_RING = 5, K_SPARK = 6;
const LUT_N = 64, COS = new Float32Array(LUT_N), SIN = new Float32Array(LUT_N);
for (let i = 0; i < LUT_N; i++) { COS[i] = Math.cos(i / LUT_N * TAU); SIN[i] = Math.sin(i / LUT_N * TAU); }

// Default colours (palette-aligned, hue-shifted)
const C = {
  dust: '#cdb894', smoke: '#6e6878', steam: '#e8eef4', spark: '#ffd870', sparkCore: '#fff8d8', water: '#7ccbc8', waterLight: '#c4ece0',
  ember: ['#ffe58a', '#ffb53a', '#f27d1c'], firefly: '#e4ff8a', spore: '#7ef0d0', star: '#e8d8ff', snow: '#f4fbff', snowFar: '#c8dcf0',
  magic: '#a86ad4', confetti: ['#f2cd4c', '#e8665a', '#6c9ce0', '#58b060', '#d9809a', '#fff8ee'], gold: '#f2cd4c', white: '#fff8ee',
  debris: ['#47444f', '#635f69', '#837d85'],
};
// 8 random-but-stable small offsets for sway phases
function newP() {
  return { t: '', k: 0, lay: 0, x: 0, y: 0, z: 0, vx: 0, vy: 0, vz: 0, ax: 0, ay: 0, g: 0, drag: 0, bounce: 0, age: 0, life: 1,
    size: 1, s2: 0, c: '#fff', c2: '#fff', c3: '#fff', row: 0, nf: 1, fr: 0, fs: 0, ph: 0, amb: false, halo: 0, a: 1, fin: 0, fout: 0.3,
    sway: 0, swf: 0, img: null, land: false };
}

export function createParticles() {
  const P = new Array(CAP); for (let i = 0; i < CAP; i++) P[i] = newP();
  let n = 0, nAmb = 0;
  const pops = new Array(POP_CAP); for (let i = 0; i < POP_CAP; i++) pops[i] = { e: null, x: 0, y: 0, by: 0, age: 0, life: 1, vx: 0, icon: null, big: false };
  let np = 0;
  let q = quality();
  let hooked = false, time = 0;
  let lastFill = '';
  const iconOpts = { alpha: 1 };

  events.on('settings:changed', ({ key }) => { if (key === 'graphics') { q = quality(); while (n > q.maxParticles) kill(n - 1); } });

  function kill(i) {
    const p = P[i]; if (p.amb) nAmb--;
    const last = n - 1; if (i !== last) { P[i] = P[last]; P[last] = p; } n--;
  }
  function alloc(ambient) {
    const cap = Math.floor(q.maxParticles * (ambient ? 1 : Math.max(0.6, adaptive())));
    if (n >= cap) return null;
    if (ambient && nAmb >= Math.ceil(q.ambientCap * adaptive())) return null;
    const p = P[n++];
    p.k = K_PIX; p.lay = 0; p.z = 0; p.vx = p.vy = p.vz = p.ax = p.ay = p.g = p.drag = p.bounce = 0; p.age = 0; p.life = 1; p.size = 1; p.s2 = 0;
    p.fr = 0; p.fs = 0; p.ph = rnd() * TAU; p.amb = !!ambient; p.halo = 0; p.a = 1; p.fin = 0; p.fout = 0.3; p.sway = 0; p.swf = 0; p.img = null; p.land = false; p.nf = 1;
    if (ambient) nAmb++;
    return p;
  }
  const pick = arr => arr[(rnd() * arr.length) | 0];
  const scaleN = (base, min = 1) => Math.max(min, Math.round(base * q.particles * Math.max(0.5, adaptive())));
  // radial launch helper
  function launch(p, opts, spMin, spMax) {
    const dir = opts && opts.dir != null ? opts.dir : -Math.PI / 2;
    const spread = opts && opts.spread != null ? opts.spread : TAU;
    const a = dir + (rnd() - 0.5) * spread, sp = rr(spMin, spMax) * (opts && opts.speed != null ? opts.speed : 1);
    p.vx = Math.cos(a) * sp; p.vy = Math.sin(a) * sp * 0.6;
  }

  function spawn(type, x, y, o) {
    const amb = !!(o && o.ambient);
    let count = 0;
    switch (type) {
      case 'chips': {
        const base = (o && o.color) || '#837d85', S = shades(base);
        const m = scaleN(o && o.n != null ? o.n : 6, 2);
        for (let i = 0; i < m; i++) {
          const p = alloc(false); if (!p) break; count++;
          p.t = type; p.k = K_PIX; p.x = x + rr(-2, 2); p.y = y + rr(-1, 1); p.z = (o && o.z) != null ? o.z : rr(3, 9);
          launch(p, o, 18, 55); p.vz = rr(35, 85); p.g = 240; p.bounce = 0.38; p.drag = 1.2;
          const r = rnd(); p.c = r < 0.3 ? S.dark : r < 0.8 ? S.base : S.light; p.size = rnd() < 0.3 ? 2 : 1;
          p.life = rr(0.55, 1.0); p.fout = 0.3;
        }
        break;
      }
      case 'debris': case 'shard': {
        const cols = (o && o.colors) || (o && o.color ? [shades(o.color).dark, o.color, shades(o.color).light] : C.debris);
        const m = scaleN(o && o.n != null ? o.n : 10, 3);
        for (let i = 0; i < m; i++) {
          const p = alloc(false); if (!p) break; count++;
          p.t = type; p.k = K_PIX; p.x = x + rr(-4, 4); p.y = y + rr(-2, 2); p.z = (o && o.z) != null ? o.z : rr(4, 12);
          launch(p, o, 25, 80); p.vz = rr(50, 110); p.g = 260; p.bounce = 0.42; p.drag = 1.4;
          p.c = pick(cols); p.size = rnd() < 0.55 ? 2 : (rnd() < 0.5 ? 3 : 1); p.life = rr(0.9, 1.5); p.fout = 0.25;
          if (type === 'shard') { p.c3 = '#ffffff'; p.lay = 0; }
        }
        if (type === 'shard') spawn('glint', x, y - 6, { color: cols[cols.length - 1] });
        break;
      }
      case 'dust': case 'smoke': case 'steam': {
        const col = (o && o.color) || C[type];
        const m = type === 'dust' ? scaleN(o && o.n != null ? o.n : 3) : scaleN(o && o.n != null ? o.n : 2);
        const img = puffStrip(col);
        for (let i = 0; i < m; i++) {
          const p = alloc(amb); if (!p) break; count++;
          p.t = type; p.k = K_PUFF; p.img = img; p.c = col; p.x = x + rr(-3, 3); p.y = y + rr(-1.5, 1.5);
          if (type === 'dust') { launch(p, o, 6, 22); p.vy -= 4; p.drag = 3.2; p.life = rr(0.35, 0.6); p.size = rr(0, 1.5); p.s2 = 2.6; p.a = 0.6; }
          else if (type === 'smoke') { p.vx = rr(-5, 5); p.vy = rr(-16, -9); p.drag = 0.6; p.life = rr(1.1, 1.8); p.size = rr(0.5, 1.5); p.s2 = 4.5; p.a = 0.42; p.fin = 0.12; }
          else { p.vx = rr(-4, 4); p.vy = rr(-30, -18); p.drag = 1.1; p.life = rr(0.6, 1.0); p.size = 0; p.s2 = 4; p.a = 0.38; p.fin = 0.1; }
          p.fout = 0.55;
        }
        break;
      }
      case 'spark': {
        const col = (o && o.color) || C.spark;
        const m = scaleN(o && o.n != null ? o.n : 5, 2);
        for (let i = 0; i < m; i++) {
          const p = alloc(false); if (!p) break; count++;
          p.t = type; p.k = K_SPARK; p.lay = 1; p.x = x; p.y = y; launch(p, o, 50, 140); p.vy *= 1.5; p.ay = 220; p.drag = 2.2;
          p.c = col; p.c2 = C.sparkCore; p.life = rr(0.18, 0.42); p.fout = 0.5; p.halo = 5;
        }
        break;
      }
      case 'sparkle': case 'star': {
        const col = (o && o.color) || (type === 'star' ? pick(['#e8d8ff', '#c9a6f2', '#fff4c8']) : '#fff4a0');
        const m = scaleN(o && o.n != null ? o.n : 1);
        for (let i = 0; i < m; i++) {
          const p = alloc(amb); if (!p) break; count++;
          p.t = type; p.k = K_STAR; p.lay = 1; p.c = col; p.c2 = C.white; p.x = x + (m > 1 ? rr(-6, 6) : 0); p.y = y + (m > 1 ? rr(-6, 6) : 0);
          if (type === 'star') { p.vy = rr(-7, -3); p.vx = rr(-2, 2); p.life = rr(2.2, 4); p.fin = 0.2; p.fout = 0.4; p.s2 = 1; p.halo = 6; p.fs = rr(1.5, 3); }
          else if (o && o.ground) { p.life = rr(0.6, 1.0); p.s2 = 2; p.halo = 0; p.fs = 0; }
          else { p.vy = rr(-10, -4); p.vx = rr(-3, 3); p.life = rr(0.55, 0.9); p.s2 = 2; p.halo = 4; p.fs = 0; }
        }
        break;
      }
      case 'glint': {
        const p = alloc(false); if (!p) break; count++;
        p.t = type; p.k = K_STAR; p.lay = 1; p.c = (o && o.color) || C.white; p.c2 = C.white; p.x = x; p.y = y; p.life = 0.42; p.s2 = 3; p.halo = 7; p.fout = 0;
        break;
      }
      case 'ring': {
        const p = alloc(false); if (!p) break; count++;
        p.t = type; p.k = K_RING; p.lay = 1; p.c = (o && o.color) || C.white; p.x = x; p.y = y;
        p.size = (o && o.r0) || 2; p.s2 = (o && o.r) || 14; p.life = (o && o.life) || 0.45; p.fout = 0.6;
        break;
      }
      case 'leaf': case 'petal': {
        const pal = type === 'petal' ? (o && o.palette === 'white' ? 'petal_white' : 'petal') : (o && o.palette === 'autumn' ? (rnd() < 0.5 ? 'leaf_autumn' : 'leaf_red') : 'leaf');
        const m = amb ? 1 : scaleN(o && o.n != null ? o.n : 4);
        for (let i = 0; i < m; i++) {
          const p = alloc(amb); if (!p) break; count++;
          p.t = type; p.k = K_SHEET; p.row = SHEET_ROWS[pal]; p.nf = SHEET_FRAMES[pal]; p.x = x; p.y = y; p.fr = (rnd() * 4) | 0; p.fs = rr(3, 7);
          if (amb) { const w = (o && o.wind) || 0; p.vx = rr(6, 14) + w * 30; p.vy = rr(8, 15); p.sway = rr(8, 16); p.swf = rr(1.2, 2.4); p.life = rr(5, 8); p.fin = 0.12; p.fout = 0.2; }
          else { launch(p, o, 15, 40); p.vy -= 18; p.ay = 34; p.drag = 1.6; p.sway = rr(5, 10); p.swf = rr(2, 3.5); p.life = rr(0.9, 1.5); p.fout = 0.35; }
        }
        break;
      }
      case 'ash': {
        const m = amb ? 1 : scaleN(o && o.n != null ? o.n : 4);
        for (let i = 0; i < m; i++) {
          const p = alloc(amb); if (!p) break; count++;
          p.t = type; p.k = K_SHEET; p.row = SHEET_ROWS.ash; p.nf = SHEET_FRAMES.ash; p.x = x + (amb ? 0 : rr(-4, 4)); p.y = y; p.fr = (rnd() * 4) | 0; p.fs = rr(2, 4);
          p.vx = rr(-3, 5); p.vy = rr(5, 11); p.sway = rr(3, 7); p.swf = rr(1, 2); p.life = rr(4, 7); p.fin = 0.15; p.fout = 0.25; p.a = 0.85;
        }
        break;
      }
      case 'snow': {
        const m = amb ? 1 : scaleN(o && o.n != null ? o.n : 6);
        for (let i = 0; i < m; i++) {
          const p = alloc(amb); if (!p) break; count++;
          p.t = type; p.k = K_PIX; p.x = x + (amb ? 0 : rr(-8, 8)); p.y = y + (amb ? 0 : rr(-4, 4)); p.c = rnd() < 0.7 ? C.snow : C.snowFar; p.size = rnd() < 0.25 ? 2 : 1;
          p.vx = rr(-4, 6); p.vy = rr(10, 22); p.sway = rr(4, 9); p.swf = rr(1, 2.5); p.life = amb ? rr(4, 7) : rr(1, 1.8); p.fin = 0.1; p.fout = 0.25;
        }
        break;
      }
      case 'ember': {
        const m = amb ? 1 : scaleN(o && o.n != null ? o.n : 5);
        for (let i = 0; i < m; i++) {
          const p = alloc(amb); if (!p) break; count++;
          p.t = type; p.k = K_DOT; p.lay = 1; p.x = x + (amb ? 0 : rr(-4, 4)); p.y = y + (amb ? 0 : rr(-2, 2)); p.c = (o && o.color) || pick(C.ember); p.c2 = C.ember[0];
          p.vx = rr(-6, 6); p.vy = amb ? rr(-16, -8) : rr(-34, -14); p.sway = rr(4, 10); p.swf = rr(1.5, 3.5); p.life = amb ? rr(2.5, 4.5) : rr(0.8, 1.6);
          p.fin = 0.1; p.fout = 0.45; p.halo = 5; p.size = rnd() < 0.2 ? 2 : 1;
        }
        break;
      }
      case 'firefly': {
        const m = amb ? 1 : scaleN(o && o.n != null ? o.n : 3);
        for (let i = 0; i < m; i++) {
          const p = alloc(amb); if (!p) break; count++;
          p.t = type; p.k = K_DOT; p.lay = 1; p.x = x + (amb ? 0 : rr(-10, 10)); p.y = y + (amb ? 0 : rr(-8, 8)); p.c = (o && o.color) || C.firefly; p.c2 = '#ffffff';
          p.vx = rr(-6, 6); p.vy = rr(-6, 6); p.life = rr(5, 9); p.fin = 0.12; p.fout = 0.2; p.halo = 8; p.fs = rr(1.1, 2.2);
        }
        break;
      }
      case 'spore': case 'mote': {
        const glow = type === 'spore' || !!(o && o.glow);
        const m = amb ? 1 : scaleN(o && o.n != null ? o.n : 4);
        for (let i = 0; i < m; i++) {
          const p = alloc(amb); if (!p) break; count++;
          p.t = type; p.k = K_DOT; p.lay = glow ? 1 : 0; p.x = x + (amb ? 0 : rr(-6, 6)); p.y = y + (amb ? 0 : rr(-4, 4));
          p.c = (o && o.color) || (type === 'spore' ? pick(['#7ef0d0', '#a0ffd8', '#60e0ff']) : '#efe4c8'); p.c2 = '#ffffff';
          p.vx = rr(-4, 4); p.vy = type === 'spore' ? rr(-9, -3) : rr(-3, 3); p.sway = rr(2, 6); p.swf = rr(0.6, 1.4);
          p.life = rr(3.5, 6.5); p.fin = 0.25; p.fout = 0.35; p.halo = glow ? 6 : 0; p.a = glow ? 1 : 0.75;
        }
        break;
      }
      case 'magic': {
        const col = (o && o.color) || C.magic, S = shades(col);
        const m = scaleN(o && o.n != null ? o.n : 8, 2);
        for (let i = 0; i < m; i++) {
          const p = alloc(false); if (!p) break; count++;
          p.t = type; p.k = K_DOT; p.lay = 1; const a = (i / m) * TAU + rnd() * 0.5, sp = rr(14, 34) * ((o && o.speed) || 1);
          p.x = x + Math.cos(a) * 2; p.y = y + Math.sin(a) * 2; p.vx = Math.cos(a) * sp; p.vy = Math.sin(a) * sp * 0.7 - 12; p.drag = 2.2; p.ay = -10;
          p.c = rnd() < 0.4 ? S.light : col; p.c2 = C.white; p.life = rr(0.6, 1.1); p.fout = 0.5; p.halo = 6; p.size = rnd() < 0.3 ? 2 : 1; p.swf = rr(4, 7); p.sway = 0;
        }
        break;
      }
      case 'splash': {
        const m = scaleN(o && o.n != null ? o.n : 7, 3);
        const col = (o && o.color) || C.water;
        for (let i = 0; i < m; i++) {
          const p = alloc(false); if (!p) break; count++;
          p.t = type; p.k = K_PIX; p.x = x + rr(-2, 2); p.y = y; p.z = 1; launch(p, null, 12, 34); p.vz = rr(40, 75); p.g = 300; p.bounce = 0;
          p.c = rnd() < 0.5 ? C.waterLight : col; p.life = rr(0.35, 0.6); p.fout = 0.3; p.land = true;
        }
        spawn('ring', x, y, { color: C.waterLight, r0: 1, r: 7, life: 0.5 });
        break;
      }
      case 'coin': {
        const m = scaleN(o && o.n != null ? o.n : 1);
        for (let i = 0; i < m; i++) {
          const p = alloc(false); if (!p) break; count++;
          p.t = type; p.k = K_SHEET; p.row = SHEET_ROWS.coin; p.nf = 4; p.fs = rr(10, 14); p.x = x + rr(-2, 2); p.y = y; p.z = (o && o.z) || 4;
          launch(p, o, 8, 26); p.vz = rr(70, 100); p.g = 300; p.bounce = 0.45; p.drag = 1.5; p.life = rr(0.9, 1.2); p.fout = 0.25;
        }
        break;
      }
      case 'heart': {
        const m = scaleN(o && o.n != null ? o.n : 1);
        for (let i = 0; i < m; i++) {
          const p = alloc(false); if (!p) break; count++;
          p.t = type; p.k = K_SHEET; p.lay = 1; p.row = SHEET_ROWS.heart; p.nf = 1; p.x = x + rr(-4, 4); p.y = y; p.vy = rr(-22, -14); p.vx = rr(-3, 3); p.drag = 1.2;
          p.sway = 4; p.swf = 3; p.life = rr(0.9, 1.3); p.fout = 0.4;
        }
        break;
      }
      case 'trail': {
        const p = alloc(false); if (!p) break; count++;
        p.t = type; p.k = K_PIX; p.lay = 1; p.x = x; p.y = y; p.c = (o && o.color) || C.white; p.size = (o && o.size) || 1; p.life = (o && o.life) || 0.16; p.fout = 1;
        break;
      }
      case 'bubble': {
        const m = scaleN(o && o.n != null ? o.n : 2);
        for (let i = 0; i < m; i++) {
          const p = alloc(amb); if (!p) break; count++;
          p.t = type; p.k = K_RING; p.c = (o && o.color) || C.waterLight; p.x = x + rr(-3, 3); p.y = y; p.vy = rr(-14, -8); p.sway = 3; p.swf = 3;
          p.size = 1; p.s2 = rnd() < 0.5 ? 1 : 2; p.life = rr(0.6, 1.1); p.fout = 0.2;
        }
        break;
      }
      case 'confetti': {
        const m = scaleN(o && o.n != null ? o.n : 24, 8);
        for (let i = 0; i < m; i++) {
          const p = alloc(false); if (!p) break; count++;
          p.t = type; p.k = K_PIX; p.lay = 1; p.x = x + rr(-4, 4); p.y = y; launch(p, { dir: -Math.PI / 2, spread: 1.6 }, 40, 110); p.vy *= 1.8; p.ay = 90; p.drag = 2.4;
          p.c = pick(C.confetti); p.size = 1; p.s2 = 2; p.sway = rr(5, 10); p.swf = rr(3, 6); p.life = rr(1.2, 1.9); p.fout = 0.3;
        }
        break;
      }
      default: return 0;
    }
    return count;
  }

  // --- update ---
  function update(dt) {
    updateAdaptive(dt);
    if (G.paused && G.mode === 'play') return;
    time += dt;
    for (let i = n - 1; i >= 0; i--) {
      const p = P[i]; p.age += dt;
      if (p.age >= p.life) { kill(i); continue; }
      if (p.drag) { const k = 1 - p.drag * dt; p.vx *= k; p.vy *= k; }
      p.vx += p.ax * dt; p.vy += p.ay * dt;
      let sx = 0;
      if (p.sway) sx = Math.sin(p.age * p.swf * TAU + p.ph) * p.sway;
      if (p.t === 'firefly') {
        p.vx += (rnd() - 0.5) * 60 * dt; p.vy += (rnd() - 0.5) * 60 * dt;
        const sp = p.vx * p.vx + p.vy * p.vy; if (sp > 144) { const k = 12 / Math.sqrt(sp); p.vx *= k; p.vy *= k; }
      }
      p.x += (p.vx + sx) * dt; p.y += p.vy * dt;
      if (p.g) {
        p.vz -= p.g * dt; p.z += p.vz * dt;
        if (p.z <= 0) {
          p.z = 0;
          if (p.land) { kill(i); continue; }
          if (p.vz < -14 && p.bounce) { p.vz = -p.vz * p.bounce; p.vx *= 0.55; p.vy *= 0.55; }
          else { p.vz = 0; p.g = 0; p.vx *= 0.2; p.vy *= 0.2; p.drag = 6; }
        }
      }
      if (p.fs) p.fr += p.fs * dt;
    }
    for (let i = np - 1; i >= 0; i--) {
      const o = pops[i]; o.age += dt;
      if (o.age >= o.life) { const last = --np; if (i !== last) { pops[i] = pops[last]; pops[last] = o; } }
    }
  }

  function alphaOf(p) {
    const t = p.age / p.life; let a = p.a;
    if (p.fin && t < p.fin) a *= t / p.fin;
    if (p.fout && t > 1 - p.fout) a *= (1 - t) / p.fout;
    return a < 0 ? 0 : a;
  }
  function setFill(ctx, c) { if (c !== lastFill) { ctx.fillStyle = c; lastFill = c; } }

  // Draw one layer. ctx is in world space. halos=true draws additive glows only.
  function drawLayer(ctx, cam, lay, halos) {
    const x0 = cam.ox - 16, y0 = cam.oy - 16, x1 = cam.ox + cam.w + 16, y1 = cam.oy + cam.h + 24;
    const sheet = fxSheet();
    const shadows = q.shadows && !halos && lay === 0;
    for (let i = 0; i < n; i++) {
      const p = P[i]; if (p.lay !== lay) continue;
      const x = p.x, y = p.y - p.z;
      if (x < x0 || x > x1 || y < y0 || y > y1) continue;
      let a = alphaOf(p); if (a <= 0.02) continue;
      if (halos) {
        if (!p.halo) continue;
        let hr = p.halo;
        if (p.t === 'firefly') a *= 0.35 + 0.65 * Math.max(0, Math.sin(p.age * p.fs * TAU + p.ph));
        else if (p.t === 'ember') a *= 0.7 + 0.3 * Math.sin(p.age * 17 + p.ph);
        else if (p.k === K_STAR) { const tt = p.age / p.life; hr *= 0.5 + Math.sin(tt * Math.PI) * 0.8; }
        const img = gradSprite(p.c, 'glow'); if (!img) continue;
        ctx.globalAlpha = a * 0.55;
        ctx.drawImage(img, 0, 0, GRAD_SIZE, GRAD_SIZE, x - hr, y - hr - 0.5, hr * 2, hr * 2);
        continue;
      }
      const rx = Math.round(x), ry = Math.round(y);
      switch (p.k) {
        case K_PIX: {
          if (shadows && p.z > 1.5) { ctx.globalAlpha = 0.25 * a; setFill(ctx, '#1a1420'); ctx.fillRect(Math.round(p.x), Math.round(p.y), p.size, 1); }
          ctx.globalAlpha = a; setFill(ctx, p.c);
          if (p.t === 'confetti') { const ph = Math.sin(p.age * p.swf * TAU + p.ph) > 0; ctx.fillRect(rx, ry, ph ? 2 : 1, ph ? 1 : 2); }
          else ctx.fillRect(rx, ry, p.size, p.size);
          break;
        }
        case K_PUFF: {
          if (!p.img) break;
          const tt = p.age / p.life; let f = Math.round(p.size + (p.s2 - p.size) * Math.sqrt(tt)); if (f < 0) f = 0; if (f >= PUFF_FRAMES) f = PUFF_FRAMES - 1;
          ctx.globalAlpha = a; ctx.drawImage(p.img, f * PUFF_CELL, 0, PUFF_CELL, PUFF_CELL, rx - 7, ry - 7, PUFF_CELL, PUFF_CELL);
          break;
        }
        case K_SHEET: {
          if (!sheet) break;
          const f = p.nf > 1 ? ((p.fr | 0) % p.nf) : 0;
          if (shadows && p.z > 1.5) { ctx.globalAlpha = 0.22 * a; setFill(ctx, '#1a1420'); ctx.fillRect(Math.round(p.x) - 2, Math.round(p.y), 4, 1); }
          ctx.globalAlpha = a; ctx.drawImage(sheet, f * CELL, p.row, CELL, CELL, rx - 2, ry - 2, CELL, CELL);
          break;
        }
        case K_STAR: {
          const tt = p.age / p.life;
          let arm;
          if (p.t === 'star') { const tw = 0.5 + 0.5 * Math.sin(p.age * p.fs * TAU + p.ph); arm = tw > 0.75 ? 1 : 0; a *= 0.45 + 0.55 * tw; }
          else arm = Math.round(Math.sin(tt * Math.PI) * p.s2);
          ctx.globalAlpha = a; setFill(ctx, p.c);
          if (arm > 0) { ctx.fillRect(rx - arm, ry, arm * 2 + 1, 1); ctx.fillRect(rx, ry - arm, 1, arm * 2 + 1); }
          if (arm >= 3) { ctx.globalAlpha = a * 0.6; ctx.fillRect(rx - 1, ry - 1, 1, 1); ctx.fillRect(rx + 1, ry - 1, 1, 1); ctx.fillRect(rx - 1, ry + 1, 1, 1); ctx.fillRect(rx + 1, ry + 1, 1, 1); ctx.globalAlpha = a; }
          setFill(ctx, p.c2); ctx.fillRect(rx, ry, 1, 1);
          break;
        }
        case K_DOT: {
          if (p.t === 'firefly') a *= 0.25 + 0.75 * Math.max(0, Math.sin(p.age * p.fs * TAU + p.ph));
          else if (p.t === 'ember') a *= 0.75 + 0.25 * Math.sin(p.age * 21 + p.ph);
          ctx.globalAlpha = a; setFill(ctx, p.c); ctx.fillRect(rx, ry, p.size, p.size);
          if (p.lay === 1 && p.size === 1 && a > 0.6 && p.t !== 'mote') { ctx.globalAlpha = a * 0.5; setFill(ctx, p.c2); ctx.fillRect(rx, ry, 1, 1); }
          break;
        }
        case K_SPARK: {
          ctx.globalAlpha = a; setFill(ctx, p.c);
          const tx = Math.round(x - p.vx * 0.025), ty = Math.round(y - p.vy * 0.025);
          ctx.fillRect(tx, ty, 1, 1); setFill(ctx, p.c2); ctx.fillRect(rx, ry, 1, 1);
          break;
        }
        case K_RING: {
          const tt = p.age / p.life, e = 1 - (1 - tt) * (1 - tt);
          const r = p.t === 'bubble' ? p.s2 : p.size + (p.s2 - p.size) * e;
          ctx.globalAlpha = a; setFill(ctx, p.c);
          if (r <= 1.2) { ctx.fillRect(rx - 1, ry, 1, 1); ctx.fillRect(rx + 1, ry, 1, 1); ctx.fillRect(rx, ry - 1, 1, 1); ctx.fillRect(rx, ry + 1, 1, 1); break; }
          const steps = r < 4 ? 16 : r < 9 ? 32 : 64, st = LUT_N / steps;
          ctx.beginPath();
          for (let s = 0; s < LUT_N; s += st) ctx.rect(Math.round(x + COS[s] * r), Math.round(y + SIN[s] * r * 0.8), 1, 1);
          ctx.fill();
          break;
        }
      }
    }
    ctx.globalAlpha = 1;
  }

  function drawPopups(ctx) {
    for (let i = 0; i < np; i++) {
      const o = pops[i]; if (!o.e) continue;
      const t = o.age;
      const rise = t < 0.42 ? easeOutBack(t / 0.42) : 1;
      const yy = o.by - (o.big ? 16 : 12) * rise - Math.max(0, t - 0.42) * 6;
      const xx = o.x + o.vx * Math.min(t, 0.6);
      let a = 1; if (t > o.life - 0.35) a = Math.max(0, (o.life - t) / 0.35);
      if (t < 0.06) a *= t / 0.06;
      ctx.globalAlpha = a;
      const w = o.e.w + (o.icon ? o.iw + 1 : 0);
      const left = Math.round(xx - w / 2), top = Math.round(yy - o.e.h / 2);
      if (o.icon && G.atlas) { const s = G.atlas.get(o.icon); if (s) { iconOpts.alpha = a; G.atlas.draw(ctx, o.icon, left + s.ox, top + Math.round((o.e.h - s.h) / 2) + s.oy, a < 1 ? iconOpts : undefined); ctx.globalAlpha = a; } }
      ctx.drawImage(o.e.c, left + (o.icon ? o.iw + 1 : 0), top);
    }
    ctx.globalAlpha = 1;
  }

  function drawOverlay(ctx, cam) {
    if (!n && !np) return;
    ctx.setTransform(1, 0, 0, 1, -cam.ox, -cam.oy);
    lastFill = '';
    if (q.particleGlow) {
      ctx.globalCompositeOperation = 'lighter';
      drawLayer(ctx, cam, 1, true);
      ctx.globalCompositeOperation = 'source-over';
    }
    drawLayer(ctx, cam, 1, false);
    if (np) drawPopups(ctx);
    ctx.setTransform(1, 0, 0, 1, 0, 0);
  }

  const api = {
    get count() { return n; },
    get ambientCount() { return nAmb; },
    get capacity() { return CAP; },
    // Gameplay burst. Returns the number of particles spawned.
    emit(type, x, y, opts) {
      if (!isFinite(x) || !isFinite(y)) return 0;
      return spawn(type, x, y, opts);
    },
    // Environmental particle (counts against the ambient budget, never starves gameplay bursts).
    ambient(type, x, y, opts) {
      if (!isFinite(x) || !isFinite(y)) return 0;
      ambOpts.ambient = true; ambOpts.color = opts && opts.color; ambOpts.palette = opts && opts.palette; ambOpts.glow = opts && opts.glow; ambOpts.wind = (opts && opts.wind) || 0; ambOpts.ground = opts && opts.ground; ambOpts.n = 1;
      return spawn(type, x, y, ambOpts);
    },
    // Floating text: popup('+3', x, y, '#f2cd4c', {icon:'ui:coin', big:true, life:1.1})
    popup(text, x, y, color = '#fff8ee', opts) {
      if (text == null || !isFinite(x) || !isFinite(y)) return;
      const e = bakeText(String(text), color, opts && opts.outline); if (!e) return;
      let o;
      if (np < POP_CAP) o = pops[np++];
      else { o = pops[0]; for (let i = 1; i < np; i++) if (pops[i].age > o.age) o = pops[i]; }
      // stack on top of recent popups at the same spot so numbers never overlap
      let by = y - 14;
      for (let i = 0; i < np; i++) { const p = pops[i]; if (p !== o && p.age < 0.5 && Math.abs(p.x - x) < 14 && Math.abs(p.by - by) < 7) by = p.by - 8; }
      o.e = e; o.x = x; o.y = y; o.by = by; o.age = 0; o.life = (opts && opts.life) || (opts && opts.big ? 1.3 : 1.0); o.big = !!(opts && opts.big);
      o.vx = reduceMotion() ? 0 : rr(-5, 5); o.icon = (opts && opts.icon) || null;
      const s = o.icon && G.atlas && G.atlas.get(o.icon); o.iw = s ? s.w : 0; if (o.icon && !s) o.icon = null;
    },
    update,
    draw(ctx, cam) {
      if (!hooked && G.renderer && G.renderer.on) { G.renderer.on('overlay', drawOverlay); hooked = true; }
      lastFill = '';
      drawLayer(ctx, cam, 0, false);
      if (!hooked) { drawLayer(ctx, cam, 1, false); if (np) drawPopups(ctx); }
    },
    clear() { while (n) kill(n - 1); np = 0; nAmb = 0; },
    // internal: lighting reads emissive particles to light up their surroundings
    forEachEmissive(fn, max) {
      let k = 0;
      for (let i = 0; i < n && k < max; i++) { const p = P[i]; if (p.lay === 1 && p.halo && p.t !== 'trail') { fn(p.x, p.y - p.z, p.halo, p.c, alphaOf(p)); k++; } }
      return k;
    },
    types: ['chips', 'dust', 'spark', 'sparkle', 'leaf', 'petal', 'snow', 'ember', 'firefly', 'magic', 'smoke', 'splash', 'coin', 'glint', 'ring', 'debris',
      'mote', 'spore', 'ash', 'star', 'steam', 'heart', 'trail', 'bubble', 'confetti', 'shard'],
  };
  const ambOpts = { ambient: true, color: undefined, palette: undefined, glow: false, wind: 0, ground: false, n: 1 };
  return api;
}
function easeOutBack(t) { const c = 1.70158; return 1 + (c + 1) * ((t - 1) ** 3) + c * ((t - 1) ** 2); }
