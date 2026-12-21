// Crop entity (owner: SYS life): one planted farm tile. Draws cr:<crop>:<stage> (or cr:dead),
// sways when something walks through it, glints when ripe and becomes interactable (harvest)
// only while ripe. The tile record (state.farm.tiles[key]) is the source of truth; the farming
// system calls sync() after it changes the record.
import { Entity } from './entity.js';
import { atlas } from '../../render/atlas.js';
import { G } from '../../G.js';
import { CROPS } from '../../data/crops.js';

const RIPE_GLINT = '#fff6c8';
function harvestHere(player) { G.systems.farming?.harvestAt?.(this.zone, this.tx, this.ty, player); }

export class Crop extends Entity {
  constructor(key, rec, tx, ty) {
    super(tx * 16 + 8, ty * 16 + 15);
    this.kind = 'crop'; this.key = key; this.rec = rec; this.tx = tx; this.ty = ty;
    this.solid = false; this.shadow = null; this.body = { w: 12, h: 6 };
    this.sortBias = -1; this.sway = 0; this.swayV = 0; this.glintT = 1 + ((tx * 7 + ty * 3) % 9) * 0.37;
    this.pop = 0; this.sprite = ''; this.ripe = false;
    this.sync();
  }
  // Refresh sprite / ripeness from the tile record.
  sync() {
    const r = this.rec;
    if (!r || !r.c) { this.alive = false; return; }
    const N = CROPS[r.c] ? CROPS[r.c].days.length : 0;
    const stage = Math.min(r.s | 0, N);
    const name = r.d ? 'cr:dead' : 'cr:' + r.c + ':' + stage;
    if (name !== this.sprite) { if (this.sprite) this.pop = 0.25; this.sprite = name; }
    const ripe = !r.d && stage >= N;
    if (ripe !== this.ripe) {
      this.ripe = ripe;
      if (ripe) { this.interact = harvestHere; this.promptKey = 'prompt.harvest'; }
      else { delete this.interact; this.promptKey = null; }
    }
  }
  bump(strength = 1) { this.swayV += (Math.random() < 0.5 ? -1 : 1) * 9 * strength; }
  update(dt) {
    // spring sway (player or a pet brushing through the leaves)
    const p = G.player;
    if (p && Math.abs(p.x - this.x) < 7 && Math.abs(p.y - this.y) < 6 && (Math.abs(p.vx) + Math.abs(p.vy)) > 20 && Math.abs(this.sway) < 0.3) this.bump(0.7);
    this.swayV += -this.sway * 90 * dt; this.swayV *= Math.max(0, 1 - 7 * dt); this.sway += this.swayV * dt;
    if (this.pop > 0) this.pop -= dt;
    if (this.ripe && (G.settings?.graphics || 'medium') !== 'low') {
      this.glintT -= dt;
      if (this.glintT <= 0) { this.glintT = 2.2 + Math.random() * 2.8; G.particles?.emit('glint', this.x + (Math.random() * 8 - 4), this.y - 8 - Math.random() * 6, { color: RIPE_GLINT }); }
    }
  }
  draw(ctx, x, y) {
    const s = atlas.get(this.sprite); if (!s) { atlas.draw(ctx, this.sprite, x, y + 1); return; }
    const off = Math.round(this.sway);
    let sy = 0;
    if (this.pop > 0) sy = Math.round(Math.sin((0.25 - this.pop) / 0.25 * Math.PI) * -2);
    if (!off) { atlas.draw(ctx, this.sprite, x, y + 1 + sy); return; }
    // sway: draw the upper half shifted (cheap 2-slice shear, keeps crisp pixels)
    const dx = Math.round(x) - s.ox, dy = Math.round(y + 1 + sy) - s.oy, cut = Math.floor(s.h * 0.55);
    ctx.drawImage(s.img, s.sx, s.sy, s.w, cut, dx + off, dy, s.w, cut);
    ctx.drawImage(s.img, s.sx, s.sy + cut, s.w, s.h - cut, dx, dy + cut, s.w, s.h - cut);
  }
}
