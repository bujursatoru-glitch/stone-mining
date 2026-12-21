// Companion pet entity (owner: SYS life). Follows the player to a spot just behind them with
// smooth steering (terrain collision only; never solid, so it can never block the player or an
// interaction), takes a tile path when blocked, sprints to catch up and "poofs" next to the
// player when left far behind. Idles, sits, then sleeps when the player stands still; hops when
// petted; carries found items. Strays (not adopted yet) wait near the homestead.
import { Entity } from './entity.js';
import { G } from '../../G.js';
import { moveBody } from '../collision.js';
import { DIR_VEC, dirFromVec } from '../../core/math.js';
import { critterFrames, drawCritter } from './animal.js';
import { LIFE_ANIMS } from '../../systems/life/critters-art.js';
import { PET_TUNING } from '../../data/crops.js';
import { atlas } from '../../render/atlas.js';
import { findPath, nearestWalkable, walkable } from '../../systems/life/path.js';

const FPS = { idle: 3, walk: 9, sit: 1.5, sleep: 1, eat: 5, happy: 9 };
const T = PET_TUNING;

export class Pet extends Entity {
  constructor(rec, x, y, { stray = false, speed = 92, sfx = 'meow' } = {}) {
    super(x, y);
    this.kind = 'pet'; this.rec = rec; this.stray = stray; this.speedBase = speed; this.sfx = sfx;
    this.frames = critterFrames(rec.v);
    this.body = { w: 6, h: 4 }; this.solid = false; this.shadow = 'sm';
    this.dir = 'down'; this.anim = 'idle'; this.ft = 0; this.frame = 0;
    this.stillT = 0; this.mood = 0; this.path = null; this.pi = 0; this.blockedT = 0; this.repathT = 0;
    this.side = Math.random() < 0.5 ? -1 : 1; this.sideT = 6; this.zzT = 0; this.wanderT = 2;
    this.promptKey = stray ? 'prompt.pet' : 'prompt.pet';
    this.home = { x, y };
  }
  setAnim(a) { if (this.anim !== a) { this.anim = a; this.frame = 0; this.ft = 0; } }
  interact(player) { G.systems.pets?.interactPet?.(this, player); }
  happy(n = 2) { this.setAnim('happy'); this.mood = n; this.stillT = 0; }
  teleportNear(p) {
    const [dx, dy] = DIR_VEC[p.dir] || [0, 1];
    const z = this.zone; let x = p.x - dx * 14 + this.side * 6, y = p.y - dy * 10;
    if (z && z.solidTile(Math.floor(x / 16), Math.floor((y - 2) / 16))) { x = p.x; y = p.y; }
    G.particles?.emit('dust', this.x, this.y, { n: 4 });
    this.x = this.px = x; this.y = this.py = y; this.path = null;
    G.particles?.emit('dust', x, y, { n: 5 });
  }
  update(dt) {
    this.ft += dt * (FPS[this.anim] || 4);
    const n = LIFE_ANIMS[this.anim] || 4;
    while (this.ft >= 1) { this.ft -= 1; this.frame++; if (this.frame >= n) { this.frame = 0; if (this.anim === 'happy' && --this.mood <= 0) this.setAnim('idle'); } }
    if (this.anim === 'happy') return;
    const p = G.player; if (!p || !this.zone) return;
    if (this.stray) return this.updateStray(dt, p);
    // follow target: behind the player, a little to one side
    this.sideT -= dt; if (this.sideT <= 0) { this.sideT = 5 + Math.random() * 6; this.side = -this.side; }
    const [fx, fy] = DIR_VEC[p.dir] || [0, 1];
    const tx = p.x - fx * T.followGap + (fy ? this.side * 14 : 0), ty = p.y - fy * (T.followGap * 0.45) + (fx ? 5 : 0);
    const dpx = p.x - this.x, dpy = p.y - this.y, dp = Math.hypot(dpx, dpy);
    if (dp > T.teleport || (this.blockedT > 2.5 && dp > T.catchUp)) { this.teleportNear(p); this.blockedT = 0; return; }
    const dx = tx - this.x, dy = ty - this.y, d = Math.hypot(dx, dy);
    const pm = Math.abs(p.vx) + Math.abs(p.vy) > 6;
    // too close to the player's feet while they walk: step aside (never in the way)
    let ax = 0, ay = 0;
    if (dp < 11 && pm) { ax = -dpx / (dp || 1) * 40; ay = -dpy / (dp || 1) * 40; }
    if (d > 6 || ax || ay) {
      const run = dp > T.catchUp;
      const sp = this.speedBase * (run ? 1.45 : Math.min(1, 0.45 + d / 40));
      let vx = dx / (d || 1) * sp + ax, vy = dy / (d || 1) * sp + ay;
      // path following when blocked by walls / props
      if (this.path) {
        const wp = this.path[this.pi]; const wx = wp[0] * 16 + 8, wy = wp[1] * 16 + 12; const wd = Math.hypot(wx - this.x, wy - this.y);
        if (wd < 4) { this.pi++; if (this.pi >= this.path.length) this.path = null; }
        else { vx = (wx - this.x) / wd * sp; vy = (wy - this.y) / wd * sp; }
      }
      const ox = this.x, oy = this.y;
      moveBody(this.zone, this, vx * dt, vy * dt);
      const moved = Math.hypot(this.x - ox, this.y - oy);
      if (moved < sp * dt * 0.3) { this.blockedT += dt; this.repathT -= dt; if (this.repathT <= 0 && !this.path) { this.repathT = 0.8; this.planPath(p); } }
      else this.blockedT = Math.max(0, this.blockedT - dt);
      if (moved > 0.05) this.dir = Math.abs(vx) > Math.abs(vy) * 0.8 ? (vx < 0 ? 'left' : 'right') : (vy < 0 ? 'up' : 'down');
      this.setAnim(moved > 0.05 ? 'walk' : 'idle'); this.stillT = 0;
      return;
    }
    this.path = null; this.blockedT = 0;
    // resting: idle -> sit -> sleep (sooner at night)
    this.stillT += dt;
    const night = !!G.systems.time?.isNight?.();
    const sleepAfter = night ? T.sleepAfter * 0.5 : T.sleepAfter;
    if (this.stillT > sleepAfter) {
      this.setAnim('sleep');
      this.zzT -= dt; if (this.zzT <= 0 && (G.settings?.graphics || 'medium') !== 'low') { this.zzT = 1.6; G.particles?.emit('bubble', this.x + 4, this.y - 10, { n: 1, color: '#dfe8ff' }); }
    } else if (this.stillT > T.sitAfter) this.setAnim('sit');
    else { this.setAnim('idle'); if (this.stillT > 0.4) this.dir = dirFromVec(dpx, dpy, this.dir); }
  }
  planPath(p) {
    const z = this.zone; const g = G.systems.npcs?.walkGrid?.(z); if (!g) return;
    let sx = Math.floor(this.x / 16), sy = Math.floor((this.y - 3) / 16);
    if (!walkable(g, z.w, z.h, sx, sy)) { const s = nearestWalkable(g, z.w, z.h, sx, sy, 2); if (!s) return; sx = s[0]; sy = s[1]; }
    const goal = nearestWalkable(g, z.w, z.h, Math.floor(p.x / 16), Math.floor((p.y - 3) / 16), 3); if (!goal) return;
    const path = findPath(g, z.w, z.h, sx, sy, goal[0], goal[1], 4000);
    if (path && path.length) { this.path = path; this.pi = 0; }
  }
  updateStray(dt, p) {
    // a stray waits near its spot: looks at the player, wanders a little, naps
    const dpx = p.x - this.x, dpy = p.y - this.y, dp = Math.hypot(dpx, dpy);
    if (this.goal) {
      const dx = this.goal.x - this.x, dy = this.goal.y - this.y, d = Math.hypot(dx, dy);
      if (d < 2) { this.goal = null; this.setAnim('idle'); }
      else { moveBody(this.zone, this, dx / d * 30 * dt, dy / d * 30 * dt); this.dir = Math.abs(dx) > Math.abs(dy) ? (dx < 0 ? 'left' : 'right') : (dy < 0 ? 'up' : 'down'); this.setAnim('walk'); return; }
    }
    if (dp < 44) { this.dir = dirFromVec(dpx, dpy, this.dir); this.setAnim(dp < 24 ? 'sit' : 'idle'); this.stillT = 0; return; }
    this.stillT += dt; this.wanderT -= dt;
    if (this.wanderT <= 0) {
      this.wanderT = 4 + Math.random() * 6;
      if (Math.random() < 0.6) this.goal = { x: this.home.x + (Math.random() * 2 - 1) * 20, y: this.home.y + (Math.random() * 2 - 1) * 10 };
    }
    this.setAnim(this.stillT > 12 ? 'sleep' : this.stillT > 5 ? 'sit' : 'idle');
  }
  draw(ctx, x, y) {
    drawCritter(ctx, this.frames, this.anim, this.dir, this.frame, x, y);
    if (this.rec.find && !this.stray) {
      const bob = Math.round(Math.sin((G.renderer?.time || 0) * 4) * 1.5);
      atlas.draw(ctx, 'cine:emote:spark:1', x + 1, y - 18 + bob);
    } else if (this.stray && G.systems.pets?.strayMark?.()) {
      const bob = Math.round(Math.sin((G.renderer?.time || 0) * 3) * 1.5);
      atlas.draw(ctx, 'cine:emote:heart:1', x + 1, y - 18 + bob);
    }
  }
}
