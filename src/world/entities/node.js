// Ore node entity: a breakable rock with an ore overlay. Feet anchor, solid feet box.
// Visual feedback: hit shake + white flash, crack overlays (nc:1, nc:2), "too hard" bounce,
// rarity presentation (uncommon highlight, rare sparkle, epic glow + light, legendary aura,
// mythic unique prismatic aura). Composite sprites are baked once and cached.
import { Entity } from './entity.js';
import { G } from '../../G.js';
import { atlas } from '../../render/atlas.js';
import { makeCanvas } from '../../art/pixel.js';
import { nodeInfo } from '../../systems/mine-drops.js';
import { MINING } from '../../data/mine-tuning.js';

const comp = new Map();      // composite cache: key -> {c, ox, oy, w, h} | null
const glowCache = new Map(); // color -> canvas
const TAU = Math.PI * 2;

// Bake rock + ore overlay into one canvas (and its white silhouette for hit flashes).
function composite(rock, overlay) {
  const key = rock + '|' + overlay;
  if (comp.has(key)) return comp.get(key);
  const layers = [rock, overlay].filter(n => n && atlas.has(n)).map(n => atlas.get(n));
  if (!layers.length || !atlas.has(rock) && rock) { return null; }      // art not baked yet: draw live (no cache)
  let x0 = Infinity, y0 = Infinity, x1 = -Infinity, y1 = -Infinity;
  for (const s of layers) { x0 = Math.min(x0, -s.ox); y0 = Math.min(y0, -s.oy); x1 = Math.max(x1, s.w - s.ox); y1 = Math.max(y1, s.h - s.oy); }
  const w = x1 - x0, h = y1 - y0;
  const c = makeCanvas(w, h), x = c.getContext('2d'); x.imageSmoothingEnabled = false;
  for (const s of layers) x.drawImage(s.img, s.sx, s.sy, s.w, s.h, -s.ox - x0, -s.oy - y0, s.w, s.h);
  const wc = makeCanvas(w, h), wx = wc.getContext('2d');
  wx.drawImage(c, 0, 0); wx.globalCompositeOperation = 'source-in'; wx.fillStyle = '#ffffff'; wx.fillRect(0, 0, w, h);
  const rec = { c, white: wc, ox: -x0, oy: -y0, w, h };
  comp.set(key, rec); return rec;
}
// Pixel-stepped glow disc (3 bands, dithered edge) so emission stays in the pixel style.
export function glowSprite(color, r = 14) {
  const k = color + r; let c = glowCache.get(k); if (c) return c;
  const s = r * 2 + 1; c = makeCanvas(s, s); const x = c.getContext('2d');
  const n = parseInt(color.slice(1), 16), R = n >> 16 & 255, Gc = n >> 8 & 255, B = n & 255;
  const img = x.createImageData(s, s);
  for (let j = 0; j < s; j++) for (let i = 0; i < s; i++) {
    const dx = (i - r) / r, dy = (j - r) / (r * 0.8), d = Math.sqrt(dx * dx + dy * dy); if (d > 1) continue;
    let a = d < 0.35 ? 0.55 : d < 0.65 ? 0.32 : 0.14;
    if (d > 0.85 && ((i + j) & 1)) continue;          // dithered rim
    const o = (j * s + i) * 4; img.data[o] = R; img.data[o + 1] = Gc; img.data[o + 2] = B; img.data[o + 3] = Math.round(a * 255);
  }
  x.putImageData(img, 0, 0); glowCache.set(k, c); return c;
}
const CRACK_SPR = [null, 'nc:1', 'nc:2'];
export function clearNodeCache() { comp.clear(); }

export class Node extends Entity {
  // ore: ORES id or SPECIAL_NODES id. opts: {style, v, idx, key, bonus}
  constructor(ore, x, y, { style = 'greenhaven', v = 0, idx = 0, key = '', fixed = false } = {}) {
    super(x, y);
    this.kind = 'node'; this.ore = ore; this.info = nodeInfo(ore);
    this.solid = true; this.body = { w: 12, h: 6 }; this.shadow = null;
    this.idx = idx; this.key = key; this.fixed = fixed;
    this.maxHp = this.info.hp; this.hp = this.maxHp;
    const rockStyle = this.info.rock || style;
    this.rock = atlas.has(`n:${rockStyle}:${v}`) ? `n:${rockStyle}:${v}` : (atlas.has(`n:${style}:${v}`) ? `n:${style}:${v}` : `n:greenhaven:${v % 3}`);
    this.overlay = this.info.overlay && this.info.overlay !== 'stone' && atlas.has('no:' + this.info.overlay) ? 'no:' + this.info.overlay : null;
    this.shakeT = 0; this.shakeDir = 1; this.flashT = 0; this.bounceT = 0; this.t = (x * 13 + y * 7) % 100 / 10;
    this.sparkT = 1 + (idx % 7) * 0.3; this.glintCd = 0; this.near = false; this.dying = 0;
    this.rank = this.info.rank;
    const glow = this.info.glow;
    if (glow && this.rank >= 3) this.light = { r: 22 + this.rank * 5, color: glow, intensity: 0.45 + this.rank * 0.05, flicker: 0.06, dy: -8 };
    this.sortBias = 0;
  }
  get crack() { const k = this.hp / this.maxHp; return k <= 0.34 ? 2 : k <= 0.67 ? 1 : 0; }
  // Apply damage (already validated against hardness). Returns true when broken.
  hit(dmg, fromX) {
    this.hp = Math.max(0, this.hp - dmg);
    this.shakeT = 0.16; this.shakeDir = fromX < this.x ? 1 : -1; this.flashT = MINING.flashTime;
    return this.hp <= 0;
  }
  bounce(fromX) { this.bounceT = 0.22; this.shakeT = 0.1; this.shakeDir = fromX < this.x ? 1 : -1; }
  // Lantern detection makes rare nodes faintly emit in dark mines.
  setDetect(level) {
    if (this.rank === 2 && this.info.glow) this.light = level >= 1 ? { r: 16 + level * 3, color: this.info.glow, intensity: 0.3 + level * 0.05, flicker: 0.05, dy: -8 } : null;
  }
  update(dt) {
    this.t += dt;
    if (this.shakeT > 0) this.shakeT -= dt;
    if (this.flashT > 0) this.flashT -= dt;
    if (this.bounceT > 0) this.bounceT -= dt;
    if (this.rank < 2) return;
    const gfx = G.settings?.graphics || 'medium'; if (gfx === 'low') return;
    // ambient sparkle only while visible
    const cam = G.camera; if (!cam || this.x < cam.ox - 16 || this.x > cam.ox + cam.w + 16 || this.y < cam.oy - 8 || this.y > cam.oy + cam.h + 24) return;
    this.sparkT -= dt * (1 + (this.rank - 2) * 0.8) * (gfx === 'high' ? 1.3 : 1);
    if (this.sparkT <= 0) {
      const a = MINING.ambient.sparkleEvery; this.sparkT = a[0] + ((this.t * 7.13) % 1) * (a[1] - a[0]);
      const ox = ((this.t * 31.7) % 1) * 10 - 5, oy = ((this.t * 17.3) % 1) * 10;
      G.particles?.emit('sparkle', this.x + ox, this.y - 5 - oy, { color: this.info.glow || this.info.colors[3] });
      if (this.rank >= 4) G.particles?.emit('magic', this.x + ox * 0.6, this.y - 3, { color: this.info.glow });
    }
    // proximity glint (sound + glint) once per approach
    const p = G.player; if (!p) return;
    if (this.glintCd > 0) this.glintCd -= dt;
    const d2 = (p.x - this.x) ** 2 + (p.y - this.y) ** 2, R = MINING.ambient.glintRange;
    if (d2 < R * R) {
      if (!this.near && this.glintCd <= 0) {
        this.near = true; this.glintCd = MINING.ambient.glintCooldown;
        G.audio?.sfx('pickup_rare', { x: this.x, y: this.y, vol: 0.18 + this.rank * 0.04, pitch: 1.7 });
        G.particles?.emit('glint', this.x + 3, this.y - 12, { color: this.info.colors[3] });
      }
    } else if (d2 > R * R * 3) this.near = false;
  }
  draw(ctx, x, y) {
    let dx = 0, dy = 0;
    if (this.shakeT > 0) dx = Math.round(Math.sin(this.shakeT * 90) * 1.6 * (this.shakeT / 0.16)) * this.shakeDir;
    if (this.bounceT > 0) { const k = this.bounceT / 0.22; dy = -Math.round(Math.sin(k * Math.PI) * 2); }
    const X = x + dx, Y = y + dy, t = this.t, rank = this.rank;
    // contact shadow (own, so the bounce lifts the rock off it)
    ctx.fillStyle = 'rgba(16,10,24,0.32)'; ctx.fillRect(x - 6, y - 2, 12, 2); ctx.fillRect(x - 5, y - 1, 10, 1);
    // emission behind the rock (epic+)
    if (rank >= 3 && this.info.glow) {
      const g = glowSprite(this.info.glow, 10 + rank * 2); const pulse = 0.55 + 0.25 * Math.sin(t * (rank >= 4 ? 3.2 : 2.2));
      ctx.globalCompositeOperation = 'lighter'; ctx.globalAlpha = pulse * (rank >= 5 ? 1 : 0.8);
      ctx.drawImage(g, Math.round(X - g.width / 2), Math.round(Y - 8 - g.height / 2));
      ctx.globalAlpha = 1; ctx.globalCompositeOperation = 'source-over';
    }
    if (rank >= 4) this.drawAura(ctx, X, Y, t, true);
    // rock + ore
    // composite cached on the instance; while art is missing retry about once a second (no per-frame work)
    let rec = this._rec;
    if (!rec && t >= (this._recRetry || 0)) { rec = this._rec = composite(this.rock, this.overlay); this._recRetry = t + 1; }
    if (rec) ctx.drawImage(rec.c, Math.round(X - rec.ox), Math.round(Y - rec.oy));
    else { atlas.draw(ctx, this.rock, X, Y); if (this.overlay) atlas.draw(ctx, this.overlay, X, Y); }
    // rare+ ore shimmer frames (no:<id>.f0..f3 from the nodes art), ~6 fps, off on low graphics
    if (rank >= 2 && this.overlay && G.settings?.graphics !== 'low') {
      if (this._shim === undefined) { const n = []; for (let f = 0; f < 4; f++) if (atlas.has(this.overlay + '.f' + f)) n.push(this.overlay + '.f' + f); this._shim = n.length ? n : null; }
      if (this._shim) atlas.draw(ctx, this._shim[Math.floor(t * 6 + this.idx) % this._shim.length], X, Y);
    }
    // rarity highlight: uncommon soft pulse, rare+ brighter pulse of the ore veins
    if (rank >= 1 && this.overlay) {
      const k = rank === 1 ? 0.12 + 0.1 * Math.sin(t * 2) : 0.18 + 0.16 * Math.sin(t * 3 + 1);
      if (k > 0.02) { ctx.globalCompositeOperation = 'lighter'; atlas.draw(ctx, this.overlay, X, Y, { alpha: k }); ctx.globalCompositeOperation = 'source-over'; }
    }
    // glint star on rare+ (pixel cross that blinks)
    if (rank >= 2) {
      const ph = (t * (0.6 + rank * 0.15)) % 1;
      if (ph < 0.18) {
        const a = 1 - Math.abs(ph - 0.09) / 0.09, gx = Math.round(X + 3 - (this.idx % 3) * 3), gy = Math.round(Y - 12 + (this.idx % 2) * 3);
        ctx.globalAlpha = Math.max(0, a); ctx.fillStyle = this.info.colors[3];
        ctx.fillRect(gx, gy - 2, 1, 5); ctx.fillRect(gx - 2, gy, 5, 1); ctx.fillStyle = '#ffffff'; ctx.fillRect(gx, gy, 1, 1);
        ctx.globalAlpha = 1;
      }
    }
    if (rank >= 4) this.drawAura(ctx, X, Y, t, false);
    // cracks
    const cr = this.crack; if (cr) atlas.draw(ctx, CRACK_SPR[cr] || 'nc:' + cr, X, Y);
    // white hit flash
    if (this.flashT > 0 && rec) { ctx.globalAlpha = Math.min(1, this.flashT / MINING.flashTime) * 0.85; ctx.drawImage(rec.white, Math.round(X - rec.ox), Math.round(Y - rec.oy)); ctx.globalAlpha = 1; }
  }
  // Legendary: golden motes orbiting the base. Mythic: prismatic double orbit + pulse ring.
  // back=true draws the far half of the orbit (behind the rock).
  drawAura(ctx, X, Y, t, back) {
    const mythic = this.rank >= 5; const c = this.info.colors;
    const n = mythic ? 7 : 4, rx = mythic ? 11 : 9, ry = mythic ? 4 : 3;
    for (let i = 0; i < n; i++) {
      const a = t * (mythic ? 1.6 : 1.1) + i * TAU / n; const s = Math.sin(a);
      if ((s < 0) !== back) continue;
      const px = Math.round(X + Math.cos(a) * rx), py = Math.round(Y - 6 + s * ry - Math.sin(t * 2 + i) * 2);
      ctx.fillStyle = mythic ? (i % 3 === 0 ? '#ffffff' : i % 3 === 1 ? this.info.glow : c[2]) : (i % 2 ? c[3] : this.info.glow || c[2]);
      ctx.fillRect(px, py, 1, 1); if (!back) { ctx.globalAlpha = 0.5; ctx.fillRect(px, py + 1, 1, 1); ctx.globalAlpha = 1; }
    }
    if (mythic && !back) {
      // counter-rotating inner orbit + expanding pulse ellipse every 1.6 s
      for (let i = 0; i < 3; i++) {
        const a = -t * 2.4 + i * TAU / 3; ctx.fillStyle = c[3];
        ctx.fillRect(Math.round(X + Math.cos(a) * 6), Math.round(Y - 10 + Math.sin(a) * 6), 1, 1);
      }
      const ph = (t / 1.6) % 1, R = 4 + ph * 14; ctx.globalAlpha = (1 - ph) * 0.8; ctx.fillStyle = this.info.glow;
      const steps = Math.ceil(R * 2.2);
      for (let i = 0; i < steps; i++) { const a = i / steps * TAU; ctx.fillRect(Math.round(X + Math.cos(a) * R), Math.round(Y - 2 + Math.sin(a) * R * 0.38), 1, 1); }
      ctx.globalAlpha = 1;
    }
  }
}
