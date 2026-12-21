// Monster entity (owner: SYS combat). One class drives every ENEMIES entry; the `behavior` field picks
// the movement/attack pattern and `style` adds a variant (see src/data/enemies.js).
//
// States: idle (wander near home) -> notice ("!" + voice) -> chase -> windup (telegraph on the ground +
// blinking flash) -> attack (lunge / swoop / charge / slam / spit / spore cloud) -> recover -> chase ...
// plus hurt (knockback stagger), stun (charged into a wall: takes bonus damage), return (leashed home,
// regenerates) and dead (die anim -> drops + monster:killed). Every attack is readable and dodgeable:
// windups are >= 0.36 s, telegraphs show the exact danger area, nothing deals passive contact damage.
import { Entity } from './entity.js';
import { G } from '../../G.js';
import { events } from '../../core/events.js';
import { atlas } from '../../render/atlas.js';
import { moveBody } from '../collision.js';
import { COMBAT } from '../../data/enemies.js';
import { ITEMS } from '../../data/items.js';
import { hazards, Projectile, FxSprite, Drop, lineOfSight, walkableAt, alertGlyph, starGlyph, GK, ellipseDist } from './projectile.js';
import { monsterFrames, whiteFrame, atlasWhiteOf, drawFrame } from './creature-art.js';
import { Pickup } from './pickup.js';

const TAU = Math.PI * 2;
const rnd = (a, b) => a + Math.random() * (b - a);
const rndi = (a, b) => Math.floor(a + Math.random() * (b - a + 1));
const gfx = () => G.settings?.graphics || 'medium';
const DIR_I = { d: 0, u: 1, s: 2 };
const FPS = { idle: 5, move: 9, attack: 10, hurt: 10, die: 10 };
const FRAMES = { idle: 4, move: 4, attack: 4, hurt: 2, die: 5 };

// Sprite names per monster id (built once, no per-frame string building)
const NAMES = new Map();
function namesFor(id) {
  let n = NAMES.get(id); if (n) return n;
  n = {};
  for (const a in FRAMES) n[a] = ['d', 'u', 's'].map(d => { const l = []; for (let f = 0; f < FRAMES[a]; f++) l.push(`m:${id}:${a}:${d}:${f}`); return l; });
  NAMES.set(id, n); return n;
}
// reusable option objects
const DRAW_O = { flip: false, alpha: 1 };
const P_CHIPS = { n: 5, color: '#ffffff' }, P_DEBRIS = { n: 10, colors: null }, P_DUST = { n: 4 }, P_SPARK = { n: 6, color: '#ffffff' };
const P_MAGIC = { n: 6, color: '#ffffff' };

export class Monster extends Entity {
  // o: {hpMul, dmgMul, coinMul, idx (spawn index for persistence), onDeath, summoned, owner}
  constructor(def, x, y, o = {}) {
    super(x, y);
    this.kind = 'monster'; this.def = def; this.mid = def.id;
    this.hpMax = Math.max(1, Math.round(def.hp * (o.hpMul || 1))); this.hp = this.hpMax;
    this.dmg = Math.max(1, Math.round(def.dmg * (o.dmgMul || 1))); this.coinMul = o.coinMul || 1;
    this.idx = o.idx ?? -1; this.onDeath = o.onDeath || null; this.summoned = !!o.summoned; this.owner = o.owner || null;
    this.r = def.r; this.hh = def.hh; this.flyH = def.fly || 0; this.z = this.flyH;
    this.body = { w: Math.max(6, Math.round(def.r * 1.4)), h: 5 }; this.shadow = def.shadow || 'sm';
    this.homeX = x; this.homeY = y; this.dirK = 'd'; this.flip = false;
    this.st = o.summoned ? 'spawn' : 'idle'; this.stT = o.summoned ? 0.6 : rnd(0, 1.5);
    this.cd = rnd(0.6, 1.2); this.anim = 'idle'; this.at = Math.random() * 2; this.frame = 0;
    this.tx = x; this.ty = y; this.vx = 0; this.vy = 0; this.vz = 0;
    this.flash = 0; this.hpShow = 0; this.tele = null; this.hitDone = false; this.aim = 0; this.aimX = 0; this.aimY = 0;
    this.travel = 0; this.combo = 0; this.hopT = rnd(0.2, 0.6); this.strafe = Math.random() < 0.5 ? 1 : -1; this.detour = 0; this.detourA = 0;
    this.seeT = Math.random() * 0.2; this.lastHitBy = 0; this.deathT = 0; this.alertT = 0; this.phase = Math.random() * TAU;
    this.light = def.light ? { r: def.light.r, color: def.light.color, intensity: def.light.intensity, flicker: 0.1, dy: -Math.round(def.hh * 0.5 + this.flyH) } : null;
    // in dark mines every monster keeps a faint glow (eyes/body sheen) so it never hides in pure black
    if (!this.light && o.dark) this.light = { r: 10 + def.r, color: def.colors[2], intensity: 0.2, flicker: 0, dy: -Math.round(def.hh * 0.5 + this.flyH) };
    this.baseLight = this.light ? this.light.intensity : 0;
    this.names = namesFor(def.id);
    this.useAtlas = atlas.has(this.names.idle[0][0]);
    this.frames = this.useAtlas ? null : monsterFrames(def.id, def.colors);
    this.sortBias = this.flyH ? 2 : 0;
  }
  get alive2() { return this.alive && this.st !== 'dead'; }
  get cx() { return this.x; }
  get cy() { return this.y - this.hh * 0.5 - this.z; }
  get stunned() { return this.st === 'stun'; }
  // ---------------------------------------------------------------------------------------------
  update(dt) {
    if (G.mode !== 'play') return;
    this.at += dt; this.stT -= dt; this.cd -= dt;
    if (this.flash > 0) this.flash -= dt;
    if (this.hpShow > 0) this.hpShow -= dt;
    if (this.alertT > 0) this.alertT -= dt;
    const p = G.player;
    switch (this.st) {
      case 'spawn': this.z = this.flyH; if (this.stT <= 0) this.go('chase'); break;
      case 'idle': this.updIdle(dt, p); break;
      case 'notice': this.friction(dt); this.faceTo(p.x, p.y); if (this.stT <= 0) this.go('chase'); break;
      case 'chase': this.updChase(dt, p); break;
      case 'windup': this.updWindup(dt, p); break;
      case 'attack': this.updAttack(dt, p); break;
      case 'recover': this.friction(dt); if (this.stT <= 0) { this.cd = rnd(this.def.cd[0], this.def.cd[1]); this.go('chase'); } break;
      case 'hurt': this.friction(dt, 520); if (this.stT <= 0) this.go('chase'); break;
      case 'stun': this.friction(dt, 800); if (this.stT <= 0) { this.cd = rnd(0.5, 1); this.go('chase'); } break;
      case 'return': this.updReturn(dt); break;
      case 'dead': this.updDead(dt); return;
    }
    // hover height (flyers bob, hop arcs handled by vz)
    if (this.flyH && this.st !== 'attack') this.z += ((this.flyH + Math.sin(this.at * 4 + this.phase) * 2) - this.z) * Math.min(1, dt * 8);
    else if (!this.flyH && this.z > 0) { this.vz -= 520 * dt; this.z += this.vz * dt; if (this.z <= 0) { this.z = 0; this.vz = 0; this.onLand(); } }
    this.separate();
    this.pickAnim(dt);
    if (this.light) this.light.intensity = this.baseLight * (this.st === 'windup' ? 1.6 : 1);
  }
  go(st, t = 0) {
    this.lastSt = this.st; this.st = st; this.stT = t;
    if (st === 'chase') { this.tele = null; }
  }
  // --- idle wander + aggro ---------------------------------------------------------------------------
  updIdle(dt, p) {
    if (this.stT <= 0) {
      this.stT = rnd(1.6, 3.6);
      const a = Math.random() * TAU, d = rnd(10, 40);
      const nx = this.homeX + Math.cos(a) * d, ny = this.homeY + Math.sin(a) * d * 0.7;
      if (walkableAt(this.zone, nx, ny - 2)) { this.tx = nx; this.ty = ny; }
    }
    const dx = this.tx - this.x, dy = this.ty - this.y, d = Math.hypot(dx, dy);
    if (d > 3) this.steer(dx / d, dy / d, this.def.speed * 0.45, dt, this.def.behavior === 'hop'); else this.friction(dt);
    this.seeT -= dt;
    if (this.seeT <= 0) { this.seeT = 0.2; if (this.canSee(p, this.def.aggro)) this.notice(); }
  }
  canSee(p, r) {
    if (!p || p.state === 'dead' || G.mode !== 'play' || p.zone !== this.zone) return false;
    const dx = p.x - this.x, dy = p.y - this.y; if (dx * dx + dy * dy > r * r) return false;
    return lineOfSight(this.zone, this.x, this.y - 4, p.x, p.y - 4);
  }
  notice() {
    this.go('notice', 0.45); this.alertT = 0.9; this.faceTo(G.player.x, G.player.y);
    if (!this.flyH) { this.vz = 70; this.z = 0.1; }
    if (this.def.voice) G.audio?.sfx(this.def.voice, { x: this.x, y: this.y, vol: 0.6, pitch: rnd(0.9, 1.15) });
    // wake nearby pack members
    for (const e of this.zone.entities) if (e !== this && e.kind === 'monster' && e.st === 'idle' && Math.abs(e.x - this.x) < 56 && Math.abs(e.y - this.y) < 48) { e.go('notice', 0.3 + Math.random() * 0.3); e.alertT = 0.8; }
  }
  // --- chase: per behaviour approach ---------------------------------------------------------------------
  updChase(dt, p) {
    const D = this.def;
    if (!p || p.state === 'dead') { this.go('return'); return; }
    const dx = p.x - this.x, dy = p.y - this.y, d = Math.hypot(dx, dy) || 1;
    const hd = Math.hypot(this.x - this.homeX, this.y - this.homeY);
    if (!this.summoned && (hd > D.leash || d > D.aggro * 2.4)) { this.go('return'); return; }
    this.faceTo(p.x, p.y);
    const ux = dx / d, uy = dy / d;
    const range = D.style === 'tank' ? D.slamR + 12 : D.range;
    const ready = this.cd <= 0 && d <= range && (this.seeT -= dt) <= 0 && (this.seeT = 0.15, lineOfSight(this.zone, this.x, this.y - 4, p.x, p.y - 4));
    if (ready) { this.startWindup(p); return; }
    switch (D.behavior) {
      case 'hop': {
        // hop toward the player in little arcs
        if (this.z <= 0) { this.hopT -= dt; if (this.hopT <= 0) { this.hopT = rnd(0.4, 0.65); this.vz = 95; this.z = 0.1; this.hopX = ux; this.hopY = uy; } }
        if (this.z > 0) this.steer(this.hopX, this.hopY, D.speed * 2.1, dt); else this.friction(dt, 900);
        break;
      }
      case 'fly': {
        // circle the player at a comfortable radius
        const want = Math.max(26, D.range * 0.7); const tang = this.strafe;
        let mx = ux * (d - want) * 0.06 + -uy * tang, my = uy * (d - want) * 0.06 + ux * tang;
        const l = Math.hypot(mx, my) || 1; this.steer(mx / l, my / l, D.speed, dt);
        if (Math.random() < dt * 0.25) this.strafe = -this.strafe;
        break;
      }
      case 'crawl': {
        const zz = Math.sin(this.at * 7 + this.phase) * 0.6;
        const mx = ux - uy * zz, my = uy + ux * zz, l = Math.hypot(mx, my) || 1;
        this.steer(mx / l, my / l, D.speed, dt);
        break;
      }
      case 'float': this.steer(ux, uy, D.speed * (d > D.range * 0.8 ? 1 : 0.3), dt); break;
      case 'ranged': {
        const [k0, k1] = D.keep; let mx, my;
        if (d < k0) { mx = -ux; my = -uy; } else if (d > k1) { mx = ux; my = uy; } else { mx = -uy * this.strafe; my = ux * this.strafe; }
        if (Math.random() < dt * 0.4) this.strafe = -this.strafe;
        this.steer(mx, my, D.speed * (d >= k0 && d <= k1 ? 0.6 : 1), dt);
        break;
      }
      default: this.steer(ux, uy, D.speed, dt); break;     // charge
    }
  }
  updReturn(dt) {
    const dx = this.homeX - this.x, dy = this.homeY - this.y, d = Math.hypot(dx, dy);
    this.hp = Math.min(this.hpMax, this.hp + this.hpMax * 0.25 * dt);
    if (d < 6) { this.go('idle', rnd(1, 2)); return; }
    this.faceTo(this.homeX, this.homeY);
    this.steer(dx / d, dy / d, this.def.speed * 0.8, dt, this.def.behavior === 'hop');
    if ((this.seeT -= dt) <= 0) { this.seeT = 0.3; if (this.canSee(G.player, this.def.aggro * 0.7) && Math.hypot(G.player.x - this.homeX, G.player.y - this.homeY) < this.def.leash) this.notice(); }
  }
  // --- windup: telegraph ----------------------------------------------------------------------------
  startWindup(p) {
    const D = this.def; const style = D.style;
    let t = D.windup;
    const ax = p.x - this.x, ay = p.y - this.y, a = Math.atan2(ay, ax); this.aim = a;
    this.hitDone = false; this.travel = 0; this.vx *= 0.2; this.vy *= 0.2;
    const tc = D.colors[1], tc2 = '#fff0c0';
    if (D.behavior === 'fly' && style === 'blink' && Math.random() < 0.6) this.blinkNear(p, 44);
    switch (D.behavior) {
      case 'hop': {
        const reach = Math.min(Math.hypot(ax, ay), D.range + 10);
        this.aimX = this.x + Math.cos(a) * reach; this.aimY = this.y + Math.sin(a) * reach;
        this.tele = hazards.add('tele', { x: this.aimX, y: this.aimY, r: this.r + 7, dur: t, color: '#ff5a3a', color2: tc2 });
        break;
      }
      case 'fly': case 'charge': {
        if (style === 'tank') {
          const off = Math.min(16, Math.hypot(ax, ay) * 0.5);
          this.aimX = this.x + Math.cos(a) * off; this.aimY = this.y + Math.sin(a) * off;
          this.tele = hazards.add('tele', { x: this.aimX, y: this.aimY, r: D.slamR, dur: t, color: '#ff5a3a', color2: '#d8f4ff' });
          break;
        }
        const len = D.behavior === 'fly' ? D.range + 34 : D.chargeDist;
        this.aimX = this.x + Math.cos(a) * len; this.aimY = this.y + Math.sin(a) * len;
        this.tele = hazards.add('line', { x: this.x, y: this.y - 2, x2: this.aimX, y2: this.aimY - 2, w: this.r * 2 + 6, dur: t, color: '#ff5a3a', color2: tc2 });
        break;
      }
      case 'crawl': {
        if (style === 'lash') {
          this.side = ax >= 0 ? 1 : -1;
          this.tele = hazards.add('half', { x: this.x, y: this.y - 2, r: D.lashR, side: this.side, dur: t, color: '#ff5a3a', color2: tc2 });
        } else {
          const reach = Math.min(Math.hypot(ax, ay), D.range * 0.75);
          this.aimX = this.x + Math.cos(a) * reach; this.aimY = this.y + Math.sin(a) * reach;
          this.tele = hazards.add('tele', { x: this.aimX, y: this.aimY, r: 12, dur: t, color: '#ff5a3a', color2: tc2 });
        }
        break;
      }
      case 'float': this.tele = hazards.add('tele', { x: this.x, y: this.y, r: D.cloudR, dur: t, color: '#3ad08a', color2: '#d0fff0' }); break;
      case 'ranged': {
        this.aimX = p.x; this.aimY = p.y;
        this.tele = hazards.add('line', { x: this.x, y: this.y - 2, x2: this.x + Math.cos(a) * (D.range + 20), y2: this.y + Math.sin(a) * (D.range + 20) - 2, w: 3, dur: t, color: tc, color2: D.colors[2] });
        break;
      }
    }
    this.go('windup', t); this.windT = t;
    if (this.def.voice && Math.random() < 0.5) G.audio?.sfx(this.def.voice, { x: this.x, y: this.y, vol: 0.45, pitch: 1.2 });
  }
  updWindup(dt, p) {
    this.friction(dt, 900);
    if (this.def.behavior === 'ranged' || this.def.behavior === 'float') this.faceTo(this.aimX || p.x, this.aimY || p.y);
    // telegraph shiver
    this.shake = this.stT < this.windT * 0.5 ? (Math.random() - 0.5) * 1.6 : 0;
    if (this.stT <= 0) { this.shake = 0; this.beginAttack(p); }
  }
  // --- attack -----------------------------------------------------------------------------------------
  beginAttack(p) {
    const D = this.def; this.tele = null; this.hitDone = false; this.travel = 0;
    const a = this.aim;
    switch (D.behavior) {
      case 'hop': {
        const dist = Math.hypot(this.aimX - this.x, this.aimY - this.y); const T = 0.34;
        this.vx = (this.aimX - this.x) / T; this.vy = (this.aimY - this.y) / T; this.vz = 150; this.z = 0.1; this.attackT = T + 0.1;
        if (dist < 2) { this.vx = this.vy = 0; }
        G.audio?.sfx('whoosh', { x: this.x, y: this.y, vol: 0.4, pitch: 1.4 });
        break;
      }
      case 'fly': this.vx = Math.cos(a) * 175; this.vy = Math.sin(a) * 175; this.attackT = (D.range + 34) / 175; G.audio?.sfx('whoosh', { x: this.x, y: this.y, vol: 0.5, pitch: 1.3 }); break;
      case 'charge': {
        if (D.style === 'tank') { this.attackT = 0.35; this.slam(); break; }
        this.vx = Math.cos(a) * D.chargeSpeed; this.vy = Math.sin(a) * D.chargeSpeed; this.attackT = D.chargeDist / D.chargeSpeed + 0.05;
        G.audio?.sfx('whoosh', { x: this.x, y: this.y, vol: 0.5, pitch: 0.8 });
        break;
      }
      case 'crawl': {
        if (D.style === 'lash') {
          this.attackT = 0.3;
          this.hitDone = hazards.hitHalf(HZ, this.x, this.y - 2, D.lashR, this.side, this.dmg);
          G.audio?.sfx('whoosh', { x: this.x, y: this.y, pitch: 0.9 });
          G.zone.add(new FxSprite('slash_s', this.x, this.y - 6, { flip: this.side < 0, sortBias: 4 }));
        } else {
          const T = 0.14; this.vx = (this.aimX - this.x) / T; this.vy = (this.aimY - this.y) / T; this.attackT = T + 0.12;
          G.audio?.sfx('whoosh', { x: this.x, y: this.y, vol: 0.4, pitch: 1.5 });
        }
        break;
      }
      case 'float': {
        this.attackT = 0.4;
        hazards.add('patch', { x: this.x, y: this.y, r: D.cloudR, dur: 3.2, dmg: Math.max(1, Math.ceil(this.dmg * 0.5)), tick: 0.9, color: '#2a8a6a', color2: '#b8ffe0', fx: 'spore', fxEvery: 4, glow: 30, source: this.mid });
        hazards.add('flash', { x: this.x, y: this.y, r: D.cloudR, dur: 0.35, color: '#7ef0d0', color2: '#ffffff' });
        G.audio?.sfx('splash', { x: this.x, y: this.y, vol: 0.5, pitch: 0.6 });
        break;
      }
      case 'ranged': {
        this.attackT = 0.35;
        const n = D.shots, sp = D.spread, base = this.aim;
        for (let i = 0; i < n; i++) {
          const ang = base + (n > 1 ? (i - (n - 1) / 2) * sp : 0);
          this.zone.add(new Projectile(this.x + Math.cos(ang) * 6, this.y + Math.sin(ang) * 4, Math.cos(ang) * D.projSpeed, Math.sin(ang) * D.projSpeed, { dmg: this.dmg, cols: D.colors, z: Math.max(6, this.z + this.hh * 0.5), source: this.mid }));
        }
        G.audio?.sfx('blast', { x: this.x, y: this.y, vol: 0.25, pitch: 1.8 });
        break;
      }
    }
    this.go('attack', this.attackT);
  }
  updAttack(dt, p) {
    const D = this.def;
    switch (D.behavior) {
      case 'hop': case 'fly': case 'charge': case 'crawl': {
        if (D.style === 'tank' || D.style === 'lash') { this.friction(dt, 900); break; }
        const r = moveBody(this.zone, this, this.vx * dt, this.vy * dt);
        this.travel += Math.hypot(this.vx, this.vy) * dt;
        if (!this.hitDone && this.contact(p, this.r + 5)) this.hitDone = p.damage(this.dmg, this.x, this.y, { source: this.mid }) || this.hitDone;
        if ((r.hitX || r.hitY) && D.behavior === 'charge') { this.wallSlam(); return; }
        if (D.behavior === 'fly') { this.z = Math.max(3, this.z - dt * 30); }
        if (gfx() !== 'low' && D.behavior === 'charge' && ((G.frame + this.id) & 3) === 0) G.particles?.emit('dust', this.x, this.y, P_DUST);
        break;
      }
      default: this.friction(dt); break;
    }
    if (this.stT <= 0) {
      if (D.style === 'pack' && D.behavior === 'charge' && !this.combo) { this.combo = 1; this.vx *= 0.2; this.vy *= 0.2; const pl = G.player; if (pl && pl.state !== 'dead') { this.startWindupQuick(pl); return; } }
      this.combo = 0;
      if (D.behavior === 'hop' && this.z > 0) return;              // land first
      if ((D.behavior === 'ranged' || D.behavior === 'fly') && D.style === 'blink' && Math.random() < 0.7) this.blinkNear(G.player, rnd(D.keep?.[0] || 40, D.keep?.[1] || 70));
      this.vx *= 0.3; this.vy *= 0.3; this.go('recover', D.behavior === 'charge' ? 0.55 : 0.4);
    }
  }
  startWindupQuick(p) {
    const D = this.def, a = Math.atan2(p.y - this.y, p.x - this.x); this.aim = a;
    this.aimX = this.x + Math.cos(a) * D.chargeDist; this.aimY = this.y + Math.sin(a) * D.chargeDist;
    const t = Math.max(0.32, D.windup * 0.7);
    this.tele = hazards.add('line', { x: this.x, y: this.y - 2, x2: this.aimX, y2: this.aimY - 2, w: this.r * 2 + 6, dur: t, color: '#ff5a3a', color2: '#fff0c0' });
    this.go('windup', t); this.windT = t;
  }
  contact(p, r) { if (!p || p.state === 'dead') return false; return ellipseDist(p.x, p.y - 2, this.x, this.y - 2) < r; }
  slam() {
    const D = this.def;
    this.hitDone = hazards.hitEllipse(HZ, this.aimX, this.aimY, D.slamR, this.dmg);
    hazards.add('flash', { x: this.aimX, y: this.aimY, r: D.slamR, dur: 0.3, color: D.colors[2], color2: '#ffffff' });
    G.particles?.emit('ring', this.aimX, this.aimY, { color: D.colors[2], r: D.slamR, r0: 4, life: 0.4 });
    P_DEBRIS.colors = D.colors; P_DEBRIS.n = 8; G.particles?.emit('debris', this.aimX, this.aimY, P_DEBRIS);
    G.camera?.shake(0.25); G.audio?.sfx('rock_break', { x: this.x, y: this.y, pitch: 0.7 });
  }
  wallSlam() {
    this.vx = -this.vx * 0.25; this.vy = -this.vy * 0.25;
    G.camera?.shake(0.18); G.audio?.sfx('rock_break', { x: this.x, y: this.y, vol: 0.7, pitch: 0.8 });
    P_DEBRIS.colors = this.def.colors; P_DEBRIS.n = 6; G.particles?.emit('debris', this.x, this.y - 4, P_DEBRIS);
    this.combo = 0; this.go('stun', 1.4);
  }
  onLand() {
    if (this.st === 'attack' && this.def.behavior === 'hop') {
      this.vx *= 0.15; this.vy *= 0.15;
      if (gfx() !== 'low') G.particles?.emit('dust', this.x, this.y, P_DUST);
      if (this.def.style === 'ember') hazards.add('patch', { x: this.x, y: this.y, r: 11, dur: 2.6, dmg: 1, tick: 0.9, color: '#c2401a', color2: '#ffb050', fx: 'ember', glow: 22, source: this.mid });
      this.stT = Math.min(this.stT, 0.05);
    }
  }
  blinkNear(p, dist) {
    if (!p) return;
    for (let k = 0; k < 8; k++) {
      const a = Math.random() * TAU, nx = p.x + Math.cos(a) * dist, ny = p.y + Math.sin(a) * dist * 0.75;
      if (!walkableAt(this.zone, nx, ny - 2) || !lineOfSight(this.zone, nx, ny - 4, p.x, p.y - 4)) continue;
      this.zone.add(new FxSprite('poof', this.x, this.y - this.hh * 0.5 - this.z));
      P_MAGIC.color = this.def.colors[2]; G.particles?.emit('magic', this.x, this.y - 6, P_MAGIC);
      this.x = this.px = nx; this.y = this.py = ny;
      this.zone.add(new FxSprite('poof', nx, ny - this.hh * 0.5 - this.z));
      G.audio?.sfx('whoosh', { x: nx, y: ny, vol: 0.35, pitch: 1.8 });
      return;
    }
  }
  // --- movement helpers ------------------------------------------------------------------------------
  steer(ux, uy, speed, dt, hopOnly = false) {
    if (hopOnly) {
      if (this.z <= 0) {
        this.hopT -= dt;
        if (this.hopT <= 0) { this.hopT = rnd(0.45, 0.8); this.vz = 80; this.z = 0.1; this.hopX = ux; this.hopY = uy; }
        this.friction(dt, 900); return;
      }
      ux = this.hopX; uy = this.hopY; speed *= 1.8;
    }
    if (this.detour > 0) { this.detour -= dt; const c = Math.cos(this.detourA), s = Math.sin(this.detourA); const nx = ux * c - uy * s, ny = ux * s + uy * c; ux = nx; uy = ny; }
    // step around lingering hazards (fire, spores) instead of walking into them
    if (hazards.count && hazards.dangerAt(this.x + ux * 10, this.y + uy * 10)) { const nx = -uy * this.strafe, ny = ux * this.strafe; ux = nx; uy = ny; }
    const k = Math.min(1, dt * 10);
    this.vx += (ux * speed - this.vx) * k; this.vy += (uy * speed - this.vy) * k;
    const r = moveBody(this.zone, this, this.vx * dt, this.vy * dt);
    if ((r.hitX || r.hitY) && this.detour <= 0) { this.detour = 0.5; this.detourA = (Math.random() < 0.5 ? 1 : -1) * 1.2; }
  }
  friction(dt, f = 600) {
    const sp = Math.hypot(this.vx, this.vy); if (sp < 0.5) { this.vx = this.vy = 0; return; }
    const k = Math.max(0, sp - f * dt) / sp; this.vx *= k; this.vy *= k;
    const r = moveBody(this.zone, this, this.vx * dt, this.vy * dt); if (r.hitX) this.vx = 0; if (r.hitY) this.vy = 0;
  }
  separate() {
    const L = this.zone.entities;
    for (let i = 0; i < L.length; i++) {
      const e = L[i]; if (e === this || (e.kind !== 'monster' && e.kind !== 'boss') || !e.alive || e.st === 'dead') continue;
      const dx = this.x - e.x, dy = this.y - e.y, rr = this.r + e.r; if (Math.abs(dx) > rr || Math.abs(dy) > rr) continue;
      const d = Math.hypot(dx, dy); if (d >= rr || d < 0.01) continue;
      if (e.kind === 'boss') { moveBody(this.zone, this, dx / d * (rr - d) * 0.5, dy / d * (rr - d) * 0.5); continue; }
      const push = (rr - d) * 0.15; moveBody(this.zone, this, dx / d * push, dy / d * push);
    }
  }
  faceTo(x, y) {
    const dx = x - this.x, dy = y - this.y;
    if (Math.abs(dx) > Math.abs(dy) * 0.8) { this.dirK = 's'; this.flip = dx < 0; }
    else { this.dirK = dy > 0 ? 'd' : 'u'; this.flip = false; }
  }
  // --- getting hit ------------------------------------------------------------------------------------
  // Returns damage dealt (0 if immune). o: {knock, heavy, crit}
  hit(dmg, fromX, fromY, o = {}) {
    if (this.st === 'dead' || this.st === 'spawn') return 0;
    let d = dmg; if (this.st === 'stun') d *= COMBAT.stunBonus;
    d = Math.max(1, Math.round(d - (this.def.armor || 0)));
    this.hp -= d; this.flash = 0.14; this.hpShow = 3;
    const dx = this.x - fromX, dy = this.y - fromY, l = Math.hypot(dx, dy) || 1;
    const kb = (o.knock || 90) * this.def.knock;
    const armored = (this.st === 'attack' || this.st === 'windup') && this.def.knock < 0.8 && !o.heavy;
    if (this.hp <= 0) { this.vx = dx / l * kb * 1.2; this.vy = dy / l * kb * 1.2; this.die(); return d; }
    if (!armored) {
      this.vx = dx / l * kb; this.vy = dy / l * kb;
      if (this.tele) { this.tele.t = this.tele.dur + 1; this.tele.dur = 0; this.tele = null; }      // interrupted telegraph vanishes
      // remove a pending telegraph immediately (hazard list drops it on its next update)
      if (this.st === 'idle' || this.st === 'return') this.alertT = 0.6;
      this.go('hurt', o.heavy ? 0.4 : 0.24); this.cd = Math.max(this.cd, 0.45);
      if (this.flyH) this.z = Math.max(2, this.z - 3);
    }
    return d;
  }
  die() {
    this.go('dead'); this.deathT = 0; this.tele = null; this.light && (this.light.intensity = this.baseLight * 2);
    G.audio?.sfx('monster_die', { x: this.x, y: this.y, pitch: rnd(0.9, 1.1) });
    P_DEBRIS.colors = this.def.colors; P_DEBRIS.n = gfx() === 'low' ? 5 : 10; G.particles?.emit('debris', this.x, this.cy, P_DEBRIS);
  }
  updDead(dt) {
    this.deathT += dt; this.friction(dt, 300);
    if (this.flyH) { this.z = Math.max(0, this.z - dt * 40); }
    if (this.deathT >= FRAMES.die / FPS.die + 0.08) this.finishDeath();
  }
  finishDeath() {
    const D = this.def, z = this.zone, x = this.x, y = this.y;
    z.add(new FxSprite('poof', x, y - 6));
    P_SPARK.color = D.colors[2]; G.particles?.emit('sparkle', x, y - 6, P_SPARK);
    this.destroy();
    if (this.light) this.light = null;
    // drops: items (bag pickups), coins and a small heart now and then
    if (!this.noDrops) {
      let k = 0;
      for (const [id, ch, mn, mx] of D.drops) {
        if (!ITEMS[id] || Math.random() >= ch) continue;
        const q = rndi(mn, mx), a = Math.random() * TAU, sp = rnd(18, 40);
        z.add(new Pickup(id, q, x, y - 2, { vx: Math.cos(a) * sp, vy: Math.sin(a) * sp * 0.6 + 4, vz: rnd(90, 130), z: 6, delay: 0.5 + k * 0.08 })); k++;
      }
      let coins = Math.round(rndi(D.coins[0], D.coins[1]) * this.coinMul);
      const pieces = Math.min(4, Math.max(1, Math.ceil(coins / 4)));
      for (let i = 0; i < pieces && coins > 0; i++) { const v = i === pieces - 1 ? coins : Math.max(1, Math.round(coins / (pieces - i))); coins -= v; z.add(new Drop('coin', v, x, y - 2, i * 0.05)); }
      if (Math.random() < D.heart) z.add(new Drop('heart', 3, x, y - 2, 0.1));
      const st = G.state; if (st?.player) st.player.xp = (st.player.xp || 0) + (D.xp || 0);
    }
    events.emit('monster:killed', { id: D.id, x, y, zone: z.id, summoned: this.summoned });
    this.onDeath && this.onDeath(this);
  }
  // --- animation + drawing --------------------------------------------------------------------------
  pickAnim(dt) {
    let a = 'idle', f = 0;
    const sp = Math.abs(this.vx) + Math.abs(this.vy);
    switch (this.st) {
      case 'windup': a = 'attack'; f = this.stT > this.windT * 0.5 ? 0 : 1; break;
      case 'attack': a = 'attack'; f = this.stT > this.attackT * 0.5 ? 2 : 3; break;
      case 'recover': a = 'attack'; f = 3; break;
      case 'hurt': a = 'hurt'; f = this.stT > 0.12 ? 0 : 1; break;
      case 'stun': a = 'hurt'; f = 1; break;
      case 'dead': a = 'die'; f = Math.min(FRAMES.die - 1, Math.floor(this.deathT * FPS.die)); break;
      default:
        if (this.z > 0.5 && !this.flyH) { a = 'move'; f = this.vz > 40 ? 1 : this.vz > -40 ? 2 : 3; }
        else if (sp > 6 || this.flyH) { a = 'move'; f = Math.floor(this.at * FPS.move) % FRAMES.move; }
        else { a = 'idle'; f = Math.floor(this.at * FPS.idle) % FRAMES.idle; }
    }
    this.anim = a; this.frame = f;
  }
  draw(ctx, x, y) {
    const Y = y - Math.round(this.z) + (this.shake ? Math.round(this.shake) : 0), X = x + (this.shake ? Math.round(this.shake * 0.5) : 0);
    const di = DIR_I[this.dirK];
    let alpha = 1;
    if (this.st === 'spawn') alpha = Math.max(0.15, 1 - this.stT / 0.6);
    const blink = this.flash > 0 || (this.st === 'windup' && this.stT < this.windT * 0.6 && ((this.stT * 14) | 0) % 2 === 0);
    if (this.useAtlas) {
      const name = this.names[this.anim][di][this.frame];
      DRAW_O.flip = this.flip; DRAW_O.alpha = alpha; atlas.draw(ctx, name, X, Y, DRAW_O);
      if (blink) { const w = atlasWhiteOf(name); if (w) drawFrame(ctx, w.img, w.ox, w.w, w.oy, X, Y, this.flip, this.flash > 0 ? 0.85 : 0.5); }
    } else {
      const fr = this.frames[this.anim][di][this.frame];
      drawFrame(ctx, fr.img, fr.ox, fr.w, fr.oy, X, Y, this.flip, alpha);
      if (blink) drawFrame(ctx, whiteFrame(fr), fr.ox, fr.w, fr.oy, X, Y, this.flip, this.flash > 0 ? 0.85 : 0.5);
    }
  }
  // Drawn after lighting (readable in dark mines): HP bar, alert, stun stars.
  drawOverlay(ctx) {
    const x = Math.round(this.ix ?? this.x), top = Math.round((this.iy ?? this.y) - this.z - this.hh - 6);
    if (this.alertT > 0 && this.st !== 'dead') { const g = alertGlyph(); const bob = this.alertT > 0.7 ? Math.round((this.alertT - 0.7) * 10) : 0; ctx.drawImage(g, x - 2, top - 10 - bob); }
    if (this.st === 'stun') { const s = starGlyph(), t = G.time || 0; for (let i = 0; i < 3; i++) { const a = t * 5 + i * 2.1; ctx.drawImage(s, Math.round(x - 1 + Math.cos(a) * 6), Math.round(top + 1 + Math.sin(a) * 2)); } }
    if (this.hpShow > 0 && this.st !== 'dead' && this.hp < this.hpMax) {
      const w = Math.max(12, Math.min(22, Math.round(this.r * 2.4))), k = Math.max(0, this.hp / this.hpMax), a = Math.min(1, this.hpShow * 2);
      ctx.globalAlpha = a; ctx.fillStyle = '#1a1020'; ctx.fillRect(x - (w >> 1) - 1, top - 1, w + 2, 4);
      ctx.fillStyle = '#4a2030'; ctx.fillRect(x - (w >> 1), top, w, 2);
      ctx.fillStyle = k > 0.5 ? '#7ad85a' : k > 0.25 ? '#f2cd4c' : '#ff5a4a'; ctx.fillRect(x - (w >> 1), top, Math.max(1, Math.round(w * k)), 2);
      ctx.fillStyle = '#ffffff'; ctx.globalAlpha = a * 0.35; ctx.fillRect(x - (w >> 1), top, Math.max(1, Math.round(w * k)), 1);
      ctx.globalAlpha = 1;
    }
  }
}
// Pseudo hazard used for direct melee hits (source label)
const HZ = { source: 'monster' };
