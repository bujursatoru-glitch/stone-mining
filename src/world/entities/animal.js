// Farm animal entity (owner: SYS life): chickens / cows roaming their yard by day. Simple wander
// AI inside the yard rectangle (tile walk grid, never on the building's door tile), grazes / pecks,
// reacts to the player (looks up, hops when petted), shows a glint when its product is ready.
// interact(): collect the product if ready, else pet it (G.systems.animals.interactAnimal).
// Also exports the sprite-name resolver shared with pets ('a:' creature art, else 'lf:' fallback).
import { Entity } from './entity.js';
import { atlas } from '../../render/atlas.js';
import { G } from '../../G.js';
import { dirFromVec } from '../../core/math.js';
import { LIFE_ANIMS, LIFE_CRITTERS } from '../../systems/life/critters-art.js';

const DK = { down: 'd', up: 'u', left: 's', right: 's' };
const FLIP = { flip: true }, FLIP_A = { flip: true, alpha: 0.5 }, ALPHA = { alpha: 0.5 };
const frameCache = new Map();
// names[anim][d|u|s][f] -> sprite name ('a:<id>' preferred, 'lf:<id>' fallback, base kind last)
export function critterFrames(id) {
  let t = frameCache.get(id); if (t && t.ok) return t;
  t = { ok: atlas.loaded('creatures') };
  const base = LIFE_CRITTERS[id] ? id : (id.startsWith('cat') ? 'cat_ginger' : id.startsWith('dog') ? 'dog_brown' : id.startsWith('cow') ? 'cow' : 'chicken');
  for (const anim in LIFE_ANIMS) {
    t[anim] = {};
    for (const d of ['d', 'u', 's']) {
      const arr = t[anim][d] = [];
      for (let f = 0; f < LIFE_ANIMS[anim]; f++) {
        const a = `a:${id}:${anim}:${d}:${f}`;
        if (atlas.has(a)) { arr.push(a); continue; }
        const l = `lf:${base}:${anim}:${d}:${f}`;
        arr.push(atlas.has(l) ? l : `lf:${base}:idle:${d}:${f % 4}`);
      }
    }
  }
  frameCache.set(id, t);
  return t;
}
export function drawCritter(ctx, frames, anim, dir, frame, x, y, ghost = false) {
  const set = frames[anim] || frames.idle; const arr = set[DK[dir] || 'd']; const name = arr[frame % arr.length];
  const flip = dir === 'left';
  atlas.draw(ctx, name, x, y, ghost ? (flip ? FLIP_A : ALPHA) : (flip ? FLIP : undefined));
}
const FPS = { idle: 3, walk: 8, sit: 2, sleep: 1.2, eat: 5, happy: 8, produce: 3 };

export class Animal extends Entity {
  constructor(rec, x, y, yard) {
    super(x, y);
    this.kind = 'animal'; this.rec = rec; this.species = rec.kind; this.yard = yard;
    this.frames = critterFrames(rec.v || rec.kind);
    this.body = rec.kind === 'cow' ? { w: 16, h: 6 } : { w: 8, h: 4 }; this.solid = false;
    this.shadow = rec.kind === 'cow' ? 'md' : 'sm';
    this.dir = Math.random() < 0.5 ? 'left' : 'right'; this.anim = 'idle'; this.ft = 0; this.frame = 0;
    this.goal = null; this.thinkT = 0.5 + Math.random() * 2; this.mood = 0; this.glintT = Math.random() * 3;
    this.speed = rec.kind === 'cow' ? 14 : 22; this.promptKey = 'prompt.pet';
    this.leaving = false; this.door = null;
  }
  setAnim(a) { if (this.anim !== a) { this.anim = a; this.frame = 0; this.ft = 0; } }
  interact(player) { G.systems.animals?.interactAnimal?.(this, player); }
  goHome(door) { this.leaving = true; this.door = door; this.goal = { x: door[0] * 16 + 8, y: door[1] * 16 + 14 }; }
  update(dt) {
    // animation clock
    this.ft += dt * (FPS[this.anim] || 4);
    const n = LIFE_ANIMS[this.anim] || 4;
    while (this.ft >= 1) { this.ft -= 1; this.frame++; if (this.frame >= n) { this.frame = 0; if (this.anim === 'happy' && --this.mood <= 0) this.setAnim('idle'); } }
    this.promptKey = this.rec.prod > 0 ? 'prompt.collect' : 'prompt.pet';
    if (this.rec.prod > 0 && (G.settings?.graphics || 'medium') !== 'low') {
      this.glintT -= dt;
      if (this.glintT <= 0) { this.glintT = 1.6 + Math.random() * 2; G.particles?.emit('glint', this.x + (Math.random() * 10 - 5), this.y - (this.species === 'cow' ? 20 : 12), { color: '#fff4c0' }); }
    }
    if (this.anim === 'happy') return;
    if (this.goal) {
      const dx = this.goal.x - this.x, dy = this.goal.y - this.y, d = Math.hypot(dx, dy);
      const sp = this.speed * (this.leaving ? 1.6 : 1);
      if (d < 1.5) {
        this.goal = null;
        if (this.leaving) { this.alive = false; G.particles?.emit('dust', this.x, this.y, { n: 3 }); return; }
        this.setAnim(Math.random() < 0.55 ? 'eat' : 'idle'); this.thinkT = 2 + Math.random() * 4;
      } else {
        this.x += dx / d * sp * dt; this.y += dy / d * sp * dt;
        this.dir = Math.abs(dx) > Math.abs(dy) * 0.7 ? (dx < 0 ? 'left' : 'right') : (dy < 0 ? 'up' : 'down');
        this.setAnim('walk');
      }
      return;
    }
    // the player comes close: look at them
    const p = G.player;
    if (p && Math.abs(p.x - this.x) < 26 && Math.abs(p.y - this.y) < 20) {
      this.dir = dirFromVec(p.x - this.x, p.y - this.y, this.dir); if (this.anim !== 'idle') this.setAnim('idle'); this.thinkT = Math.max(this.thinkT, 1); return;
    }
    this.thinkT -= dt;
    if (this.thinkT <= 0) {
      this.thinkT = 2.5 + Math.random() * 5;
      const r = Math.random();
      if (r < 0.6) { const t = G.systems.animals?.yardPoint?.(this); if (t) this.goal = t; }
      else this.setAnim(r < 0.85 ? 'eat' : (this.species === 'chicken' ? 'sit' : 'idle'));
    }
  }
  draw(ctx, x, y) { drawCritter(ctx, this.frames, this.anim, this.dir, this.frame, x, y); }
}
