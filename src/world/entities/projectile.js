// Combat world objects (owner: SYS combat):
//   Projectile  enemy orb that flies over the ground (shadow + glow), dodge-able, breaks on walls
//   FxSprite    one-shot fx:<name>:<f> animation (sword arcs, impact stars, poofs) that can follow an entity
//   Drop        coin / heart that pops out of a defeated monster and magnets to the player
//   hazards     ground layer for telegraphs and area attacks: 'tele' (filling danger ellipse),
//               'half' (half-ellipse sweep), 'line' (beam lane), 'ring' (expanding shockwave),
//               'patch' (lingering fire/lava/spores/vein), 'flash' (bright burst). Drawn in two passes:
//               fill under entities (beforeEntities) + glowing outline after lighting (overlay), so
//               every danger area stays readable in the darkest mine.
// Ground shapes are ellipses squashed by GK to match the 3/4 top-down view; hit tests use the same maths.
import { Entity } from './entity.js';
import { G } from '../../G.js';
import { atlas } from '../../render/atlas.js';
import { PixelCanvas } from '../../art/pixel.js';
import { TILE } from '../../core/math.js';
import { FX_FRAMES, FX_FPS } from '../../art/fx.js';

export const GK = 0.7;                      // vertical squash of ground ellipses
const TAU = Math.PI * 2;
const graphics = () => G.settings?.graphics || 'medium';
const rnd = (a, b) => a + Math.random() * (b - a);

// --- helpers ---------------------------------------------------------------------------------------
export function wallAt(zone, x, y) {
  if (!zone) return true;
  const tx = Math.floor(x / TILE), ty = Math.floor(y / TILE);
  if (!zone.inb(tx, ty)) return true;
  const d = zone.tDef(tx, ty); return !!(d.wall || (d.solid && !d.liquid));
}
// Ground tile a walker can stand on (no wall, no liquid, no tile-blocking prop)
export function walkableAt(zone, x, y) {
  if (!zone) return false;
  const tx = Math.floor(x / TILE), ty = Math.floor(y / TILE);
  return zone.inb(tx, ty) && !zone.solidTile(tx, ty);
}
// Tile line of sight (walls block, liquids do not).
export function lineOfSight(zone, x0, y0, x1, y1) {
  const dx = x1 - x0, dy = y1 - y0, d = Math.hypot(dx, dy), n = Math.ceil(d / 6);
  for (let i = 1; i < n; i++) { const k = i / n; if (wallAt(zone, x0 + dx * k, y0 + dy * k)) return false; }
  return true;
}
export const inEllipse = (px, py, cx, cy, r) => { const dx = (px - cx) / r, dy = (py - cy) / (r * GK); return dx * dx + dy * dy <= 1; };
export const ellipseDist = (px, py, cx, cy) => Math.hypot(px - cx, (py - cy) / GK);

// Pixel-crisp filled ellipse: one rect per row.
export function fillEllipse(ctx, cx, cy, rx, ry) {
  cx = Math.round(cx); cy = Math.round(cy); rx = Math.round(rx); ry = Math.round(ry);
  if (rx < 1 || ry < 1) return;
  const iy = 1 / (ry + 0.5);
  for (let j = -ry; j <= ry; j++) { const k = j * iy; const w = Math.floor(rx * Math.sqrt(1 - k * k)); ctx.fillRect(cx - w, cy + j, w * 2 + 1, 1); }
}
// Ellipse ring of thickness th (px), at most two rects per row.
export function ringEllipse(ctx, cx, cy, rx, ry, th) {
  cx = Math.round(cx); cy = Math.round(cy); rx = Math.round(rx); ry = Math.round(ry); th = Math.max(1, Math.round(th));
  if (rx < 1 || ry < 1) return;
  const irx = rx - th, iry = ry - th; const oy = 1 / (ry + 0.5), iyy = iry > 0 ? 1 / (iry + 0.5) : 0;
  for (let j = -ry; j <= ry; j++) {
    const k = j * oy; const wo = Math.floor(rx * Math.sqrt(1 - k * k));
    if (irx > 0 && iry > 0 && j > -iry && j < iry) {
      const ki = j * iyy; const wi = Math.floor(irx * Math.sqrt(Math.max(0, 1 - ki * ki)));
      if (wo > wi) { ctx.fillRect(cx - wo, cy + j, wo - wi, 1); ctx.fillRect(cx + wi + 1, cy + j, wo - wi, 1); }
    } else ctx.fillRect(cx - wo, cy + j, wo * 2 + 1, 1);
  }
}
// Half ellipse on one side (side = 1 right, -1 left)
export function halfEllipse(ctx, cx, cy, rx, ry, side, outline = 0) {
  cx = Math.round(cx); cy = Math.round(cy); rx = Math.round(rx); ry = Math.round(ry);
  if (rx < 1 || ry < 1) return;
  const iy = 1 / (ry + 0.5);
  for (let j = -ry; j <= ry; j++) {
    const k = j * iy; const w = Math.floor(rx * Math.sqrt(1 - k * k));
    if (outline) { ctx.fillRect(side > 0 ? cx + w - outline + 1 : cx - w, cy + j, outline, 1); if (j === -ry || j === ry) ctx.fillRect(side > 0 ? cx : cx - w, cy + j, w + 1, 1); }
    else if (side > 0) ctx.fillRect(cx, cy + j, w + 1, 1); else ctx.fillRect(cx - w, cy + j, w + 1, 1);
  }
  if (outline) ctx.fillRect(cx, cy - ry, 1, ry * 2 + 1);
}
// Thick pixel line (beam lanes)
export function thickLine(ctx, x0, y0, x1, y1, w) {
  const dx = x1 - x0, dy = y1 - y0, n = Math.max(1, Math.ceil(Math.max(Math.abs(dx), Math.abs(dy)) / 2)); const hw = w / 2;
  for (let i = 0; i <= n; i++) { const k = i / n; ctx.fillRect(Math.round(x0 + dx * k - hw), Math.round(y0 + dy * k - hw * GK), Math.round(w), Math.max(1, Math.round(w * GK))); }
}
function segDist(px, py, x0, y0, x1, y1) {
  const dx = x1 - x0, dy = y1 - y0, l2 = dx * dx + dy * dy || 1;
  let k = ((px - x0) * dx + (py - y0) * dy) / l2; k = k < 0 ? 0 : k > 1 ? 1 : k;
  return Math.hypot(px - (x0 + dx * k), (py - (y0 + dy * k)) / GK);
}

// --- baked tiny sprites (coins, hearts, orbs, glyphs) -----------------------------------------------
const cache = new Map();
function baked(key, fn) { let c = cache.get(key); if (!c) { c = fn().toCanvas(); cache.set(key, c); } return c; }
// Enemy orb: 2 frames (pulse). cols = [dark, mid, light]
function orb(cols, f) {
  return baked('orb|' + cols.join() + '|' + f, () => {
    const p = new PixelCanvas(11, 11), r = f ? 4 : 3.5;
    p.ellipse(5, 5, r, r, cols[0]); p.ellipse(5, 5, r - 1, r - 1, cols[1]); p.ellipse(5, 5, r - 2.2, r - 2.2, cols[2]);
    p.set(4, 4, '#ffffff'); p.set(5, 4, '#ffffff'); p.set(4, 5, '#ffffff');
    if (f) { p.set(5, 0, cols[2]); p.set(10, 5, cols[2]); p.set(5, 10, cols[2]); p.set(0, 5, cols[2]); }
    return p;
  });
}
// Spinning coin: 4 frames (full, 3/4, edge, 3/4)
const COIN = ['#8a5418', '#e0a43a', '#ffd877', '#fff6d0'];
function coinSprite(f) {
  return baked('coin|' + f, () => {
    const p = new PixelCanvas(7, 7); const w = [3, 2, 0, 2][f];
    if (w === 0) { p.rect(3, 0, 1, 7, COIN[0]); p.rect(3, 1, 1, 5, COIN[2]); return p; }
    p.ellipse(3, 3, w + .5, 3.2, COIN[0]); p.ellipse(3, 3, w - .5, 2.2, COIN[1]);
    p.set(3 - (w > 2 ? 1 : 0), 2, COIN[3]); p.set(3, 1, COIN[2]); if (w > 2) p.set(4, 4, COIN[0]);
    return p;
  });
}
const HEART = ['#5a1424', '#c83a44', '#f06a6a', '#ffd0c8'];
function heartSprite() {
  return baked('heart', () => p_stamp(['.11.11.', '1221221', '1232221', '1222221', '.12221.', '..121..', '...1...'], { 1: HEART[0], 2: HEART[1], 3: HEART[3] }, 7, 7)
    .paint((x, y, c) => (c && y <= 3 && x >= 4 && x <= 5 && y >= 1 ? HEART[2] : c)));
}
function p_stamp(rows, pal, w, h) { const p = new PixelCanvas(w, h); for (let y = 0; y < rows.length; y++) for (let x = 0; x < rows[y].length; x++) { const c = pal[rows[y][x]]; if (c) p.set(x, y, c); } return p; }
// Alert "!" and stun stars
export function alertGlyph() {
  return baked('alert', () => p_stamp(['.111.', '12221', '12321', '12221', '.121.', '.121.', '.111.', '.121.', '.111.'], { 1: '#4a1410', 2: '#ff5a3a', 3: '#ffe0a0' }, 5, 9));
}
export function starGlyph() { return baked('star', () => p_stamp(['.1.', '121', '.1.'], { 1: '#c88a1a', 2: '#fff4b0' }, 3, 3)); }

// --- Projectile ---------------------------------------------------------------------------------------
export class Projectile extends Entity {
  // o: {dmg, cols:[dark,mid,light], z, life, r, source}
  constructor(x, y, vx, vy, o = {}) {
    super(x, y);
    this.kind = 'projectile'; this.vx = vx; this.vy = vy; this.dmg = o.dmg || 1;
    this.z = o.z ?? 9; this.life = o.life ?? 3.4; this.r = o.r ?? 4; this.cols = o.cols || ['#5a2a1a', '#ff9a4a', '#fff0c0'];
    this.source = o.source || 'projectile'; this.shadow = 'xs'; this.body = { w: 4, h: 2 }; this.sortBias = 3; this.t = 0;
    this.trail = new Float32Array(8); for (let i = 0; i < 8; i += 2) { this.trail[i] = x; this.trail[i + 1] = y; }
    this.trailT = 0;
    this.light = { r: 18, color: this.cols[1], intensity: 0.6, flicker: 0.12, dy: -this.z };
  }
  update(dt) {
    if (G.mode !== 'play') return;
    this.t += dt; this.life -= dt; this.trailT += dt;
    if (this.trailT > 0.035) { this.trailT = 0; const tr = this.trail; for (let i = 7; i >= 2; i--) tr[i] = tr[i - 2]; tr[0] = this.x; tr[1] = this.y; }
    this.x += this.vx * dt; this.y += this.vy * dt;
    if (this.life <= 0 || wallAt(this.zone, this.x, this.y - 1)) return this.burst();
    const p = G.player; if (!p || p.state === 'dead') return;
    const dx = p.x - this.x, dy = (p.y - 2) - this.y;
    if (dx * dx + dy * dy < (this.r + 5) * (this.r + 5)) {
      if (p.state === 'dodge') return;                       // rolled through it
      if (p.damage(this.dmg, this.x - this.vx * 0.05, this.y - this.vy * 0.05, { source: this.source })) this.burst();
    }
  }
  burst() {
    if (!this.alive) return;
    G.particles?.emit('spark', this.x, this.y - this.z, BURST_OPTS(this.cols[2]));
    if (graphics() !== 'low') G.particles?.emit('magic', this.x, this.y - this.z, BURST2_OPTS(this.cols[1]));
    this.destroy();
  }
  draw(ctx, x, y) {
    const Y = y - Math.round(this.z), f = (this.t * 10 | 0) & 1;
    if (graphics() !== 'low') {
      const tr = this.trail; ctx.fillStyle = this.cols[1];
      for (let i = 0; i < 3; i++) { const a = 0.55 - i * 0.16; ctx.globalAlpha = a; const s = 3 - i; ctx.fillRect(Math.round(tr[i * 2 + 2] - s / 2), Math.round(tr[i * 2 + 3] - this.z - s / 2), s, s); }
      ctx.globalAlpha = 1;
    }
    const c = orb(this.cols, f); ctx.drawImage(c, x - 5, Y - 5);
  }
}
const _b1 = { n: 6, color: '#ffffff' }, _b2 = { n: 4, color: '#ffffff' };
function BURST_OPTS(c) { _b1.color = c; return _b1; }
function BURST2_OPTS(c) { _b2.color = c; return _b2; }

// --- one-shot FX sprite ---------------------------------------------------------------------------
const FX_NAMES = new Map();
function fxNames(name) { let l = FX_NAMES.get(name); if (!l) { l = []; for (let i = 0; i < (FX_FRAMES[name] || 4); i++) l.push(`fx:${name}:${i}`); FX_NAMES.set(name, l); } return l; }
const FXO = { flip: false, alpha: 1 };
export class FxSprite extends Entity {
  // o: {flip, flipY, follow, ox, oy (draw offset from x,y), fps, sortBias, alpha, add (additive)}
  constructor(name, x, y, o = {}) {
    super(x, y);
    this.kind = 'fx'; this.names = fxNames(name); this.fps = o.fps || FX_FPS[name] || 20; this.t = 0; this.frame = 0;
    this.flip = !!o.flip; this.flipY = !!o.flipY; this.follow = o.follow || null; this.ox = o.ox || 0; this.oy = o.oy || 0;
    this.fx0 = this.follow ? x - this.follow.x : 0; this.fy0 = this.follow ? y - this.follow.y : 0;
    this.sortBias = o.sortBias || 0; this.alpha = o.alpha ?? 1; this.add = !!o.add; this.shadow = null;
  }
  update(dt) {
    this.t += dt; this.frame = Math.floor(this.t * this.fps);
    if (this.frame >= this.names.length) { this.destroy(); return; }
    if (this.follow) { this.x = this.follow.x + this.fx0; this.y = this.follow.y + this.fy0; }
  }
  draw(ctx, x, y) {
    const name = this.names[Math.min(this.frame, this.names.length - 1)];
    if (!atlas.has(name)) return;
    if (this.add) ctx.globalCompositeOperation = 'lighter';
    if (this.flipY) {
      const s = atlas.get(name); ctx.save(); ctx.translate(Math.round(x + this.ox), Math.round(y + this.oy)); ctx.scale(1, -1);
      FXO.flip = this.flip; FXO.alpha = this.alpha; atlas.draw(ctx, name, 0, 0 + (s.oy * 2 - s.h), FXO); ctx.restore();
    } else { FXO.flip = this.flip; FXO.alpha = this.alpha; atlas.draw(ctx, name, x + this.ox, y + this.oy, FXO); }
    if (this.add) ctx.globalCompositeOperation = 'source-over';
  }
}

// --- coin / heart drops ---------------------------------------------------------------------------
export class Drop extends Entity {
  // kind 'coin' (value = coins) | 'heart' (value = HP)
  constructor(kind, value, x, y, delay = 0) {
    super(x, y);
    this.kind = 'drop'; this.type = kind; this.value = value; this.shadow = 'xs'; this.body = { w: 4, h: 2 };
    const a = Math.random() * TAU, sp = rnd(22, 48);
    this.vx = Math.cos(a) * sp; this.vy = Math.sin(a) * sp * 0.6; this.vz = rnd(80, 120); this.z = 4; this.settled = false;
    this.t = -delay; this.life = 45; this.magnet = false; this.phase = Math.random() * 6; this.sortBias = 1;
  }
  update(dt) {
    this.t += dt; if (this.t < 0) return;
    if (G.mode !== 'play') return;
    if (!this.settled) {
      const nx = this.x + this.vx * dt, ny = this.y + this.vy * dt;
      if (wallAt(this.zone, nx, this.y - 1)) this.vx = -this.vx * 0.4; else this.x = nx;
      if (wallAt(this.zone, this.x, ny - 1)) this.vy = -this.vy * 0.4; else this.y = ny;
      this.vz -= 420 * dt; this.z += this.vz * dt;
      if (this.z <= 0) { this.z = 0; if (this.vz < -45) { this.vz = -this.vz * 0.42; this.vx *= 0.6; this.vy *= 0.6; } else { this.vz = this.vx = this.vy = 0; this.settled = true; } }
      return;
    }
    this.life -= dt; if (this.life <= 0) { this.destroy(); return; }
    const p = G.player; if (!p || p.state === 'dead') return;
    if (this.type === 'heart' && G.state.player.hp >= G.state.player.hpMax && !this.magnet) return;   // stays for later
    const dx = p.x - this.x, dy = (p.y - 4) - this.y, d = Math.hypot(dx, dy);
    if (this.t < 0.45) return;
    if (d < 34 || this.magnet) {
      this.magnet = true; const sp = 90 + Math.min(160, (this.t - 0.45) * 220);
      this.x += dx / (d || 1) * sp * dt; this.y += dy / (d || 1) * sp * dt; this.z = Math.min(5, this.z + dt * 18);
      if (d < 6) this.collect();
    }
  }
  collect() {
    const p = G.player, st = G.state;
    if (this.type === 'coin') {
      G.systems.economy?.addCoins?.(this.value, 'monster');
      G.audio?.sfx('coin', { x: this.x, y: this.y, vol: 0.55, pitch: 0.95 + Math.random() * 0.2 });
      G.particles?.popup('+' + this.value, p.x + 6, p.y - 20, '#ffd877', COIN_POP);
    } else {
      const pl = st.player; const before = pl.hp; pl.hp = Math.min(pl.hpMax, pl.hp + this.value);
      G.audio?.sfx('pickup', { x: this.x, y: this.y, pitch: 1.25 });
      G.particles?.emit('heart', p.x, p.y - 14, HEART_P);
      if (pl.hp > before) G.particles?.popup('+' + Math.round(pl.hp - before), p.x - 6, p.y - 22, '#ff8a8a', HEART_POP);
    }
    this.destroy();
  }
  draw(ctx, x, y) {
    if (this.t < 0) return;
    if (this.life < 5 && ((this.life * 8) | 0) % 2 === 0) return;     // blink before vanishing
    const bob = this.settled && !this.magnet ? Math.round(Math.sin(this.t * 3 + this.phase)) : 0;
    const Y = Math.round(y - this.z - 4 + bob);
    if (this.type === 'coin') ctx.drawImage(coinSprite((this.t * 9 | 0) & 3), x - 3, Y - 3);
    else ctx.drawImage(heartSprite(), x - 3, Y - 3);
  }
}
const COIN_POP = { icon: 'ui:coin' }, HEART_POP = { icon: 'ui:heart' }, HEART_P = { n: 3 };

// --- hazard layer -----------------------------------------------------------------------------------
// h = {kind, x, y, r, t, dur, dmg, color, color2, ...}; onEnd(h) fires when a telegraph completes.
const list = [];
const playerPt = { x: 0, y: 0 };
function pPoint() { const p = G.player; playerPt.x = p.x; playerPt.y = p.y - 2; return playerPt; }
function hurt(h, dmg, x, y) { const p = G.player; if (!p || p.state === 'dead') return false; return p.damage(dmg, x, y, { source: h.source || 'hazard' }); }
const _pe = { n: 1, color: '#ffffff' };
function pe(c, n = 1) { _pe.color = c; _pe.n = n; return _pe; }

export const hazards = {
  list,
  add(kind, o) {
    const h = { kind, x: 0, y: 0, r: 10, t: 0, dur: 1, dmg: 0, color: '#ff5a3a', color2: '#ffd070', hit: false, tick: 0.8, cd: 0, light: null, ...o };
    if (h.glow && G.lighting?.add) h.light = G.lighting.add({ x: h.x, y: h.y - 2, r: h.glow, color: h.color, intensity: 0.55, life: h.dur + (kind === 'patch' ? 0 : 0.4) });
    list.push(h); return h;
  },
  clear() { list.length = 0; },
  get count() { return list.length; },
  // Any hazard of these kinds containing the point? (AI uses it to avoid walking into fire)
  dangerAt(x, y) { for (const h of list) if ((h.kind === 'patch' || h.kind === 'tele') && inEllipse(x, y, h.x, h.y, h.r + 4)) return true; return false; },
  update(dt) {
    if (G.mode !== 'play') return;
    const p = G.player; const pp = p ? pPoint() : null;
    for (let i = list.length - 1; i >= 0; i--) {
      const h = list[i]; h.t += dt; let done = h.t >= h.dur;
      switch (h.kind) {
        case 'ring': {
          const R = h.r + h.speed * h.t; h.cur = R;
          if (pp && !h.hit && p.state !== 'dodge') { const d = ellipseDist(pp.x, pp.y, h.x, h.y); if (Math.abs(d - R) < h.th * 0.5 + 3) { if (hurt(h, h.dmg, h.x, h.y)) h.hit = true; } }
          if (R >= h.max) done = true;
          if (graphics() === 'high' && ((G.frame + i) & 3) === 0) { const a = Math.random() * TAU; G.particles?.emit('dust', h.x + Math.cos(a) * R, h.y + Math.sin(a) * R * GK, pe(h.color2)); }
          break;
        }
        case 'patch': {
          h.cd -= dt;
          if (pp && h.dmg && h.cd <= 0 && h.t > 0.15 && inEllipse(pp.x, pp.y, h.x, h.y, h.r)) { if (hurt(h, h.dmg, h.x, h.y)) h.cd = h.tick; }
          if (graphics() !== 'low' && ((G.frame + i) % (h.fxEvery || 6)) === 0 && h.t < h.dur - 0.3) {
            const a = Math.random() * TAU, rr = Math.sqrt(Math.random()) * h.r;
            G.particles?.emit(h.fx || 'ember', h.x + Math.cos(a) * rr, h.y + Math.sin(a) * rr * GK, pe(h.color2));
          }
          break;
        }
        default: break;
      }
      if (done) {
        list.splice(i, 1);
        if (h.onEnd) { try { h.onEnd(h); } catch (e) { console.error(e); } }
      }
    }
  },
  // helpers used by attacks at the moment of impact
  hitEllipse(h, x, y, r, dmg) { const p = G.player; if (!p) return false; const pp = pPoint(); if (inEllipse(pp.x, pp.y, x, y, r)) return hurt(h, dmg, x, y); return false; },
  hitHalf(h, x, y, r, side, dmg) { const p = G.player; if (!p) return false; const pp = pPoint(); if ((pp.x - x) * side >= -4 && inEllipse(pp.x, pp.y, x, y, r)) return hurt(h, dmg, x, y); return false; },
  hitLine(h, x0, y0, x1, y1, w, dmg) { const p = G.player; if (!p) return false; const pp = pPoint(); if (segDist(pp.x, pp.y, x0, y0, x1, y1) < w * 0.5 + 3) return hurt(h, dmg, x0, y0); return false; },
  // fill pass (under entities)
  drawGround(ctx) {
    if (!list.length) return;
    const time = G.time || 0;
    for (const h of list) {
      const k = Math.min(1, h.t / h.dur);
      switch (h.kind) {
        case 'tele': {
          const pulse = 0.5 + 0.5 * Math.sin(time * 18);
          ctx.fillStyle = h.color; ctx.globalAlpha = 0.16 + 0.06 * pulse; fillEllipse(ctx, h.x, h.y, h.r, h.r * GK);
          ctx.globalAlpha = 0.34; fillEllipse(ctx, h.x, h.y, h.r * k, h.r * GK * k);
          break;
        }
        case 'half': {
          const pulse = 0.5 + 0.5 * Math.sin(time * 18);
          ctx.fillStyle = h.color; ctx.globalAlpha = 0.15 + 0.06 * pulse; halfEllipse(ctx, h.x, h.y, h.r, h.r * GK, h.side);
          ctx.globalAlpha = 0.32; halfEllipse(ctx, h.x, h.y, h.r * k, h.r * GK * k, h.side);
          break;
        }
        case 'line': {
          ctx.fillStyle = h.color; ctx.globalAlpha = 0.12 + 0.18 * k; thickLine(ctx, h.x, h.y, h.x2, h.y2, h.w * (0.35 + 0.65 * k));
          break;
        }
        case 'patch': {
          const fade = Math.min(1, h.t / 0.15, (h.dur - h.t) / 0.4);
          ctx.fillStyle = h.color; ctx.globalAlpha = 0.32 * fade; fillEllipse(ctx, h.x, h.y, h.r, h.r * GK);
          ctx.fillStyle = h.color2; ctx.globalAlpha = 0.22 * fade * (0.7 + 0.3 * Math.sin(time * 6 + h.x)); fillEllipse(ctx, h.x, h.y, h.r * 0.6, h.r * GK * 0.6);
          break;
        }
        case 'flash': {
          ctx.fillStyle = h.color; ctx.globalAlpha = 0.5 * (1 - k); fillEllipse(ctx, h.x, h.y, h.r * (0.6 + 0.4 * k), h.r * GK * (0.6 + 0.4 * k));
          break;
        }
        default: break;
      }
    }
    ctx.globalAlpha = 1;
  },
  // glow pass (after lighting): crisp bright outlines so telegraphs read in the dark
  drawOverlay(ctx) {
    if (!list.length) return;
    const time = G.time || 0;
    ctx.globalCompositeOperation = 'lighter';
    for (const h of list) {
      const k = Math.min(1, h.t / h.dur);
      switch (h.kind) {
        case 'tele': {
          const blink = k > 0.7 ? (Math.sin(time * 40) > 0 ? 1 : 0.5) : 0.75;
          ctx.fillStyle = h.color; ctx.globalAlpha = 0.55 * blink; ringEllipse(ctx, h.x, h.y, h.r, h.r * GK, 1);
          ctx.fillStyle = h.color2; ctx.globalAlpha = 0.35; ringEllipse(ctx, h.x, h.y, Math.max(1, h.r * k), Math.max(1, h.r * GK * k), 1);
          break;
        }
        case 'half': {
          const blink = k > 0.7 ? (Math.sin(time * 40) > 0 ? 1 : 0.5) : 0.75;
          ctx.fillStyle = h.color; ctx.globalAlpha = 0.55 * blink; halfEllipse(ctx, h.x, h.y, h.r, h.r * GK, h.side, 1);
          break;
        }
        case 'line': {
          const blink = k > 0.7 ? (Math.sin(time * 40) > 0 ? 1 : 0.55) : 0.7;
          ctx.fillStyle = h.color2; ctx.globalAlpha = 0.4 * blink; thickLine(ctx, h.x, h.y, h.x2, h.y2, 1.5);
          break;
        }
        case 'ring': {
          const R = h.cur || h.r; const fade = 1 - Math.max(0, (R - h.max * 0.7) / (h.max * 0.3));
          ctx.fillStyle = h.color; ctx.globalAlpha = 0.75 * fade; ringEllipse(ctx, h.x, h.y, R, R * GK, h.th);
          ctx.fillStyle = h.color2; ctx.globalAlpha = 0.85 * fade; ringEllipse(ctx, h.x, h.y, R - h.th * 0.35, (R - h.th * 0.35) * GK, 1);
          break;
        }
        case 'patch': {
          const fade = Math.min(1, h.t / 0.15, (h.dur - h.t) / 0.4);
          ctx.fillStyle = h.color2; ctx.globalAlpha = 0.18 * fade; ringEllipse(ctx, h.x, h.y, h.r, h.r * GK, 1);
          break;
        }
        case 'flash': {
          ctx.fillStyle = h.color2; ctx.globalAlpha = 0.7 * (1 - k); fillEllipse(ctx, h.x, h.y, h.r * 0.5 * (1 - k * 0.5), h.r * 0.5 * GK * (1 - k * 0.5));
          break;
        }
        default: break;
      }
    }
    ctx.globalAlpha = 1; ctx.globalCompositeOperation = 'source-over';
  },
};
