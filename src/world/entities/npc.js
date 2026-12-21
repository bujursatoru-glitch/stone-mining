// NPC entity (owner: SYS life). Follows the daily route from src/data/schedules.js (resolved by
// src/systems/npcs.js), walks between points with tile pathing (A*, smoothed), wanders around
// its spot, works / idles / faces the player, goes indoors at its home door at night.
// Never solid: it waits briefly when the player stands in its way, then steps around.
// interact() -> G.systems.npcs.talk(id). Drawn with drawNpc (character rig).
import { Entity } from './entity.js';
import { Animator } from '../../anim/animator.js';
import { NPC_ANIMS } from '../../anim/defs.js';
import { drawNpc } from '../../art/characters/rig.js';
import { atlas } from '../../render/atlas.js';
import { G } from '../../G.js';
import { dirFromVec } from '../../core/math.js';
import { findPath, nearestWalkable, walkable } from '../../systems/life/path.js';

const MARK = { quest: 'exclaim', offer: 'exclaim', request: 'note', deliver: 'question' };
const TILE = 16;
const tc = v => v * TILE + 8, tf = v => v * TILE + 13;

export class Npc extends Entity {
  constructor(id, x, y, opts = {}) {
    super(x, y);
    this.kind = 'npc'; this.npcId = id; this.charId = id;
    this.anim = new Animator(NPC_ANIMS); this.anim.play('idle');
    this.dir = opts.dir || 'down'; this.solid = false; this.body = { w: 10, h: 6 }; this.shadow = 'sm';
    this.promptKey = 'prompt.talk';
    this.speed = opts.speed || 38;
    this.path = null; this.pi = 0; this.goal = null; this.entry = null; this.entryKey = '';
    this.inside = false; this.wanderT = 2 + Math.random() * 3; this.anchor = null; this.waitT = 0;
    this.thinkT = Math.random() * 0.5; this.faceT = 0; this.talking = false; this.markT = Math.random() * 6;
    this.stuckT = 0; this.lastX = x; this.lastY = y;
  }
  grid() { const z = this.zone; return z ? G.systems.npcs?.walkGrid?.(z) : null; }
  tileX() { return Math.floor(this.x / TILE); }
  tileY() { return Math.floor((this.y - 3) / TILE); }
  setInside(v) {
    this.inside = v; this.hidden = v;
    if (v) { this.interact = null; this.path = null; } else delete this.interact;
  }
  // Place directly on a schedule entry (zone spawn / catch-up).
  placeAt(entry, door) {
    this.entry = entry; this.entryKey = entry ? entry.key : 'in';
    if (!entry || entry.indoor) {
      if (door) { this.x = this.px = tc(door[0]); this.y = this.py = tf(door[1]); }
      this.setInside(true); return;
    }
    this.setInside(false);
    const g = this.grid(); const z = this.zone;
    let t = [entry.tx, entry.ty];
    if (g) t = nearestWalkable(g, z.w, z.h, entry.tx, entry.ty, 6) || t;
    this.anchor = t; this.x = this.px = tc(t[0]); this.y = this.py = tf(t[1]);
    this.arrive();
  }
  // Walk to a tile (A* on the zone walk grid); falls back to a direct line.
  walkTo(tx, ty) {
    const z = this.zone; const g = this.grid(); if (!z) return;
    let goal = [tx, ty];
    if (g) goal = nearestWalkable(g, z.w, z.h, tx, ty, 6) || goal;
    let sx = this.tileX(), sy = this.tileY();
    if (g && !walkable(g, z.w, z.h, sx, sy)) { const s = nearestWalkable(g, z.w, z.h, sx, sy, 3); if (s) { sx = s[0]; sy = s[1]; } }
    const p = g ? findPath(g, z.w, z.h, sx, sy, goal[0], goal[1], 12000) : null;
    this.path = p && p.length ? p : [goal]; this.pi = 0; this.goal = goal; this.stuckT = 0;
  }
  // Called when the schedule entry changes.
  setEntry(entry, door) {
    this.entry = entry; this.entryKey = entry ? entry.key : 'in';
    if (!entry || entry.indoor) {
      if (this.inside) return;
      if (door) { this.walkTo(door[0], door[1]); this.goingIn = true; } else this.setInside(true);
      return;
    }
    this.goingIn = false;
    if (this.inside) {
      // step out of the front door
      if (door) { this.x = this.px = tc(door[0]); this.y = this.py = tf(door[1]); }
      this.setInside(false); this.anim.play('idle'); this.dir = 'down';
    }
    this.anchor = [entry.tx, entry.ty];
    this.walkTo(entry.tx, entry.ty);
  }
  arrive() {
    this.path = null; this.goal = null;
    if (this.goingIn) { this.goingIn = false; this.setInside(true); G.audio?.sfx?.('door', { x: this.x, y: this.y, vol: 0.35 }); return; }
    const o = (this.entry && this.entry.opts) || {};
    if (o.face && !this.wandering) this.dir = o.face;
    this.anim.play(o.anim === 'work' && !this.wandering ? 'work' : 'idle');
    this.wandering = false;
    this.wanderT = 3 + Math.random() * 5;
  }
  interact() { G.systems.npcs?.talk?.(this.npcId); }
  update(dt) {
    // schedule check (cheap, a few times per second)
    this.thinkT -= dt;
    if (this.thinkT <= 0 && !this.talking) { this.thinkT = 0.5; G.systems.npcs?.think?.(this); }
    if (this.inside) return;
    this.anim.update(dt);
    const p = G.player;
    if (this.talking) {
      if (this.anim.name !== 'idle') this.anim.play('idle');
      return;
    }
    if (this.path) {
      if (this.waitT > 0) { this.waitT -= dt; if (this.anim.name !== 'idle') this.anim.play('idle'); return; }
      const wp = this.path[this.pi];
      const gx = tc(wp[0]), gy = tf(wp[1]);
      const dx = gx - this.x, dy = gy - this.y, d = Math.hypot(dx, dy);
      // the player is right in the way: pause politely, then carry on (NPCs are never solid)
      if (p && !this.politeDone) {
        const ax = this.x + Math.sign(dx) * 10, ay = this.y + Math.sign(dy) * 8;
        if (Math.abs(p.x - ax) < 9 && Math.abs(p.y - ay) < 7) { this.waitT = 0.7; this.politeDone = true; this.dir = dirFromVec(p.x - this.x, p.y - this.y, this.dir); return; }
      }
      const step = this.speed * dt;
      if (d <= step) {
        this.x = gx; this.y = gy; this.pi++; this.politeDone = false;
        if (this.pi >= this.path.length) { this.arrive(); return; }
      } else {
        this.x += dx / d * step; this.y += dy / d * step;
        this.dir = dirFromVec(dx, dy, this.dir);
      }
      if (this.anim.name !== 'walk') this.anim.play('walk');
      return;
    }
    // idle at the spot: face the player when close, occasionally wander a little
    if (p && G.mode === 'play') {
      const dx = p.x - this.x, dy = p.y - this.y, d2 = dx * dx + dy * dy;
      if (d2 < 30 * 30) {
        this.faceT += dt;
        if (this.faceT > 0.35) { this.dir = dirFromVec(dx, dy, this.dir); if (this.anim.name === 'work') this.anim.play('idle'); }
        return;
      } else if (this.faceT > 0) {
        this.faceT = 0; const o = (this.entry && this.entry.opts) || {};
        if (o.face) this.dir = o.face; if (o.anim === 'work') this.anim.play('work');
      }
    }
    const o = (this.entry && this.entry.opts) || {};
    if (o.wander && this.anchor) {
      this.wanderT -= dt;
      if (this.wanderT <= 0) {
        const z = this.zone, g = this.grid();
        const tx = this.anchor[0] + Math.round((Math.random() * 2 - 1) * o.wander), ty = this.anchor[1] + Math.round((Math.random() * 2 - 1) * o.wander);
        if (g && walkable(g, z.w, z.h, tx, ty)) { this.wandering = true; this.path = [[tx, ty]]; this.pi = 0; }
        this.wanderT = 4 + Math.random() * 6;
      }
    }
  }
  draw(ctx, x, y) {
    drawNpc(ctx, this.charId, this.anim.name, this.dir, this.anim.frame, x, y, this.flash > 0 ? { flash: true } : undefined);
    if (this.talking) return;
    const m = G.systems.story?.npcMark?.(this.npcId);
    const k = m && MARK[m];
    if (k) {
      this.markT += 1 / 60;
      const bob = Math.round(Math.sin(this.markT * 3.2) * 1.5);
      atlas.draw(ctx, 'cine:emote:' + k + ':1', x + 1, y - 30 + bob);
    }
  }
}
