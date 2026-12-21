// Item pickup: pops out of a broken node with an arc + bounces, settles, then magnets to the
// player and goes into the bag (sound + merged "+n Item" popup). Stays on the ground (and is
// persisted by the mining system) when the bag is full.
import { Entity } from './entity.js';
import { G } from '../../G.js';
import { atlas } from '../../render/atlas.js';
import { ITEMS } from '../../data/items.js';
import { MINING } from '../../data/mine-tuning.js';
import { RARITY } from '../../art/palette.js';
import { TILE } from '../../core/math.js';
import { events } from '../../core/events.js';
import { glowSprite } from './node.js';
import { tr } from '../../i18n/i18n.js';
import { ORES } from '../../data/ores.js';

const RANK = { common: 0, uncommon: 1, rare: 2, epic: 3, legendary: 4, mythic: 5 };
let fullCd = 0;           // shared "bag full" feedback throttle
// Popup merge buffer (no per-frame allocation: fixed records reused)
const merge = Array.from({ length: 8 }, () => ({ id: null, q: 0, t: 0, x: 0, y: 0 }));
export function flushPopups(dt) {
  if (fullCd > 0) fullCd -= dt;
  for (const m of merge) {
    if (!m.id) continue; m.t -= dt;
    if (m.t <= 0) {
      const d = ITEMS[m.id]; const name = d ? tr(d.name) : m.id;
      G.particles?.popup('+' + m.q + ' ' + name, m.x, m.y - 22, RARITY[d?.rarity]?.color || '#ffffff');
      m.id = null; m.q = 0;
    }
  }
}
function pushPopup(id, q, x, y) {
  let slot = null;
  for (const m of merge) if (m.id === id) { slot = m; break; }
  if (!slot) { for (const m of merge) if (!m.id) { slot = m; break; } }
  if (!slot) { slot = merge[0]; flushOne(slot); }
  if (!slot.id) { slot.id = id; slot.q = 0; }
  slot.q += q; slot.t = MINING.popupMerge; slot.x = x; slot.y = y;
}
function flushOne(m) { m.t = 0; flushPopups(0); }

export class Pickup extends Entity {
  // opts: {vx, vy, vz, z, settled, delay}
  constructor(id, q, x, y, opts = {}) {
    super(x, y);
    this.kind = 'pickup'; this.item = id; this.q = q; this.def = ITEMS[id];
    this.rank = RANK[this.def?.rarity] || 0; this.shadow = 'xs';
    this.vx = opts.vx || 0; this.vy = opts.vy || 0; this.vz = opts.vz || 0; this.z = opts.z || 0;
    this.settled = !!opts.settled; this.t = opts.settled ? 1 : 0; this.delay = opts.delay ?? MINING.pickup.magnetDelay;
    this.magnet = false; this.blocked = 0; this.spaceT = 0; this.hasSpace = true; this.phase = (x + y) % 6;
    this.body = { w: 6, h: 4 }; this.solid = false; this.sortBias = 1;
    this.spr = 'i:' + id;                                    // cached sprite name (no per-frame string building)
    this.cols = ORES[id]?.colors || null;                    // fallback nugget colours while an icon is missing
    if (this.rank >= 3) this.light = { r: 14 + this.rank * 3, color: RARITY[this.def.rarity].glow || '#ffffff', intensity: 0.4, flicker: 0.05, dy: -6 };
  }
  update(dt) {
    const P = MINING.pickup; this.t += dt;
    if (!this.settled) {
      // arc + bounce; stop at walls
      const nx = this.x + this.vx * dt, ny = this.y + this.vy * dt, z = this.zone;
      if (z && z.solidTile(Math.floor(nx / TILE), Math.floor((this.y - 1) / TILE))) this.vx = -this.vx * 0.4; else this.x = nx;
      if (z && z.solidTile(Math.floor(this.x / TILE), Math.floor((ny - 1) / TILE))) this.vy = -this.vy * 0.4; else this.y = ny;
      this.vz -= P.gravity * dt; this.z += this.vz * dt;
      if (this.z <= 0) {
        this.z = 0;
        if (this.vz < -40) { this.vz = -this.vz * P.bounce; this.vx *= P.friction; this.vy *= P.friction; if (this.rank >= 2) G.particles?.emit('sparkle', this.x, this.y - 2, { color: RARITY[this.def.rarity].glow }); }
        else { this.vz = 0; this.vx = 0; this.vy = 0; this.settled = true; }
      }
      return;
    }
    const p = G.player; if (!p || !p.alive) return;
    if (this.blocked > 0) { this.blocked -= dt; return; }
    // bag space check a few times a second (not every frame)
    this.spaceT -= dt;
    if (this.spaceT <= 0) { this.spaceT = 0.25; this.hasSpace = (G.inventory?.space(this.item) || 0) > 0; }
    const dx = p.x - this.x, dy = (p.y - 4) - this.y, d = Math.hypot(dx, dy);
    if (this.t < this.delay) return;
    if (!this.hasSpace) {
      this.magnet = false;
      if (d < 20 && fullCd <= 0) { fullCd = 3; events.emit('inventory:full', { id: this.item, left: this.q }); G.particles?.popup('✕', this.x, this.y - 14, '#ff8a8a'); G.audio?.sfx('ui_error', { vol: 0.5 }); }
      return;
    }
    if (d < P.magnetRange || this.magnet) {
      this.magnet = true;
      const sp = P.magnetSpeed * (0.5 + Math.min(1.5, (this.t - this.delay) * 2.2));
      this.x += dx / (d || 1) * sp * dt; this.y += dy / (d || 1) * sp * dt; this.z = Math.min(6, this.z + dt * 20);
      if (d < P.collectDist) this.collect();
    }
  }
  collect() {
    const added = G.inventory?.add(this.item, this.q, { source: 'mine' }) || 0;
    if (added > 0) {
      this.q -= added;
      G.audio?.sfx(this.rank >= 2 ? 'pickup_rare' : 'pickup', { x: this.x, y: this.y, pitch: 0.95 + Math.random() * 0.15 });
      pushPopup(this.item, added, G.player.x, G.player.y);
      if (this.rank >= 2) G.particles?.emit('sparkle', G.player.x, G.player.y - 12, { color: RARITY[this.def.rarity].glow, n: 4 + this.rank });
    }
    if (this.q <= 0) this.destroy();
    else { this.magnet = false; this.blocked = 1.2; this.hasSpace = false; this.vz = 70; this.settled = false; this.vx = (Math.random() - 0.5) * 30; this.vy = 18; }
  }
  draw(ctx, x, y) {
    const bob = this.settled && !this.magnet ? Math.round(Math.sin(this.t * 3 + this.phase) * 1) : 0;
    const Y = Math.round(y - 7 - this.z + bob);
    if (this.rank >= 2) {
      const g = glowSprite(RARITY[this.def.rarity].glow || '#ffffff', 6 + this.rank);
      ctx.globalCompositeOperation = 'lighter'; ctx.globalAlpha = 0.5 + 0.25 * Math.sin(this.t * 4);
      ctx.drawImage(g, Math.round(x - g.width / 2), Math.round(Y - g.height / 2)); ctx.globalAlpha = 1; ctx.globalCompositeOperation = 'source-over';
    }
    if (atlas.has(this.spr)) atlas.draw(ctx, this.spr, x, Y);
    else drawNugget(ctx, x, Y, this.cols, RARITY[this.def?.rarity]?.color || '#c8c0b0');
    if (this.q > 1 && this.settled) { ctx.fillStyle = '#1a1424'; ctx.fillRect(x + 3, Y + 1, 5, 7); ctx.fillStyle = '#fff4dc'; drawDigit(ctx, Math.min(9, this.q), x + 4, Y + 2); }
  }
}
// Pixel nugget drawn when the item icon is not baked (keeps drops readable instead of a placeholder).
function drawNugget(ctx, x, y, cols, tint) {
  const dark = cols ? cols[0] : '#2a2230', mid = cols ? cols[1] || tint : tint, hi = cols ? cols[3] || cols[2] || '#ffffff' : '#ffffff';
  ctx.fillStyle = dark; ctx.fillRect(x - 3, y - 2, 7, 5); ctx.fillRect(x - 2, y - 3, 5, 7);
  ctx.fillStyle = mid; ctx.fillRect(x - 2, y - 2, 5, 4); ctx.fillRect(x - 1, y - 3 + 1, 3, 5);
  ctx.fillStyle = hi; ctx.fillRect(x - 1, y - 1, 2, 1); ctx.fillRect(x - 1, y, 1, 1);
}
// 3x5 pixel digits for stack counts on the ground.
const DIGITS = ['111101101101111', '010110010010111', '111001111100111', '111001111001111', '101101111001001', '111100111001111', '111100111101111', '111001010010010', '111101111101111', '111101111001111'];
function drawDigit(ctx, n, x, y) {
  const g = DIGITS[n]; for (let j = 0; j < 5; j++) for (let i = 0; i < 3; i++) if (g[j * 3 + i] === '1') ctx.fillRect(x + i, y + j, 1, 1);
}
