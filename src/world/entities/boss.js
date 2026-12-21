// Boss entity (owner: SYS combat): ember_golem (Emberdeep last floor) and deep_warden (Vein Below).
// Lifecycle: dormant (half buried / veiled, waiting in its arena) -> rising (intro anim; also plays while
// the story's boss cinematic pans to it) -> awake -> fight (emits boss:start, boss bar, boss music)
// -> dead (die anim, loot shower, boss:defeated, flag boss_<id>, victory pose).
// Fight: 3 phases (HP thresholds in BOSSES[id].phases). Each phase change plays an enrage roar
// (knock-back wave, no damage) and unlocks faster / extra patterns. Patterns, all telegraphed:
//   slam    arms overhead -> ground ellipse fills -> impact + 1..3 expanding shockwave rings (dodge-roll through)
//           -> short "stagger" window afterwards (takes bonus damage: the reward for reading the pattern)
//   sweep   half-ellipse on the player's side -> arm sweep (phase 3: double sweep, both sides)
//   summon  adds rise from the ground at telegraphed spots (capped by maxAdds); adds may drop hearts
//   hazard  ember_golem: lava pools burst under/near the player; deep_warden: vein beams radiate outward
//   volley  fan of orbs in waves (deep_warden)
//   blink   fades out, re-appears near the player and slams (deep_warden phase 3)
import { Entity } from './entity.js';
import { G } from '../../G.js';
import { events } from '../../core/events.js';
import { atlas } from '../../render/atlas.js';
import { moveBody } from '../collision.js';
import { ENEMIES, COMBAT } from '../../data/enemies.js';
import { ZONES } from '../../data/zones.js';
import { ITEMS } from '../../data/items.js';
import { hazards, Projectile, FxSprite, Drop, walkableAt, lineOfSight, starGlyph, GK } from './projectile.js';
import { bossFrames, whiteFrame, atlasWhiteOf, drawFrame, BOSS_ANIMS } from './creature-art.js';
import { Monster } from './monster.js';
import { Pickup } from './pickup.js';
import * as bar from '../../ui/combat-bossbar.js';

const TAU = Math.PI * 2;
const rnd = (a, b) => a + Math.random() * (b - a);
const rndi = (a, b) => Math.floor(a + Math.random() * (b - a + 1));
const gfx = () => G.settings?.graphics || 'medium';
const DRAW_O = { flip: false, alpha: 1 };
const P_DEBRIS = { n: 12, colors: null }, P_EMBER = { n: 3, color: '#ffffff' }, P_RING = { color: '#ffffff', r: 40, r0: 6, life: 0.5 }, P_MAGIC = { n: 8, color: '#ffffff' };
const HZ = { source: 'boss' };

// Names per boss: names[anim][f]
const NAMES = new Map();
function namesFor(id) {
  let n = NAMES.get(id); if (n) return n; n = {};
  for (const a in BOSS_ANIMS) { n[a] = []; for (let f = 0; f < BOSS_ANIMS[a]; f++) n[a].push(`b:${id}:${a}:${f}`); }
  NAMES.set(id, n); return n;
}
const even = (n, total) => { const a = []; for (let i = 0; i < n; i++) a.push(total / n); return a; };

export class Boss extends Entity {
  constructor(def, x, y) {
    super(x, y);
    this.kind = 'boss'; this.bossId = def.id; this.def = def;
    this.hpMax = def.hp; this.hp = def.hp; this.r = def.r; this.hh = def.hh; this.z = 0;
    this.body = { w: def.body[0], h: def.body[1] }; this.solid = true; this.shadow = def.shadow || 'xl';
    this.homeX = x; this.homeY = y; this.st = 'dormant'; this.phase = 0; this.flip = false;
    this.anim = 'intro'; this.frame = 0; this.at = 0; this.seq = null; this.flash = 0; this.alpha = 1;
    this.idleT = 0; this.lastAtk = null; this.adds = []; this.lostT = 0; this.staggerT = 0; this.deathT = 0;
    this.light = def.light ? { r: def.light.r, color: def.light.color, intensity: def.light.intensity * 0.5, flicker: 0.12, dy: def.light.dy } : null;
    this.names = namesFor(def.id);
    this.useAtlas = atlas.has(this.names.idle[0]);
    this.frames = this.useAtlas ? null : bossFrames(def.id, def.colors);
    this.prompt = null;
  }
  get cy() { return this.y - this.hh * 0.5; }
  get stunned() { return this.staggerT > 0; }
  get speedUp() { return this.def.speedUp[this.phase] || 1; }
  // --- sequencing: play an anim with per-frame durations and frame events -----------------------------
  play(anim, durs, evs = null, done = null) { this.seq = { anim, durs, t: 0, i: 0, evs, done }; this.anim = anim; this.frame = 0; if (evs && evs[0]) evs[0](); }
  stepSeq(dt) {
    const s = this.seq; if (!s) return;
    s.t += dt;
    while (s && this.seq === s && s.t >= s.durs[s.i]) {
      s.t -= s.durs[s.i]; s.i++;
      if (s.i >= s.durs.length) { this.seq = null; this.frame = s.durs.length - 1; s.done && s.done(); return; }
      this.frame = s.i;
      if (s.evs && s.evs[s.i]) s.evs[s.i]();
    }
  }
  // ---------------------------------------------------------------------------------------------
  update(dt) {
    if (G.mode === 'cinematic') {
      // the story's intro cinematic looks at us: rise from the ground while the camera pans in
      if (this.st === 'dormant' && cine.id === 'boss_' + this.bossId) this.rise(false);
      if (this.st === 'rising') this.stepSeq(dt);
      else if (this.st === 'awake') this.idleAnim();
      this.at += dt; return;
    }
    if (G.mode !== 'play') return;
    this.at += dt; if (this.flash > 0) this.flash -= dt;
    const p = G.player;
    switch (this.st) {
      case 'dormant': {
        this.anim = 'intro'; this.frame = 0;
        if (p && p.state !== 'dead' && Math.hypot(p.x - this.x, p.y - this.y) < 128) this.rise(true);
        break;
      }
      case 'rising': this.stepSeq(dt); break;
      case 'awake': {
        this.idleAnim();
        if (p && p.state !== 'dead' && Math.hypot(p.x - this.x, p.y - this.y) < 118) this.startFight();
        break;
      }
      case 'fight': this.updFight(dt, p); break;
      case 'dead': this.updDead(dt); break;
    }
    if (this.light) {
      const glow = this.st === 'fight' ? (this.seq && this.seq.anim !== 'move' ? 1.15 : 0.85) : this.st === 'dead' ? Math.max(0, 1.4 - this.deathT * 0.5) : 0.45;
      this.light.intensity = this.def.light.intensity * glow;
    }
  }
  rise(thenFight) {
    this.st = 'rising';
    G.audio?.sfx('rock_break', { x: this.x, y: this.y, pitch: 0.5 });
    G.camera?.shake(0.3);
    this.play('intro', even(8, 1.7), { 2: () => this.debris(10), 5: () => { this.debris(12); G.audio?.sfx('boss_roar', { x: this.x, y: this.y, vol: 0.6 }); } }, () => {
      this.st = 'awake'; this.idleAnim();
      if (thenFight) this.startFight();
    });
  }
  startFight() {
    if (this.st === 'fight') return;
    this.st = 'fight'; this.idleT = 0.8; this.lostT = 0;
    bar.showBossBar({ id: this.bossId, name: this.def.name, title: this.def.title, phases: this.def.phases });
    bar.setBossHP(this.hp / this.hpMax, this.phase);
    G.audio?.music?.(this.def.music || 'boss');
    G.audio?.sfx('boss_roar', { x: this.x, y: this.y });
    G.camera?.shake(0.45);
    events.emit('boss:start', { id: this.bossId });
  }
  reset() {
    // player fled or fell: the guardian returns to its post, fully healed
    this.st = 'awake'; this.hp = this.hpMax; this.phase = 0; this.seq = null; this.staggerT = 0; this.alpha = 1;
    for (const a of this.adds) if (a.alive && a.st !== 'dead') { a.noDrops = true; a.die(); }
    this.adds.length = 0; bar.hideBossBar(); this.restoreMusic();
    this.x = this.homeX; this.y = this.homeY;
  }
  restoreMusic() { const z = G.zone; const zid = z?.def?.zone || z?.def?.parent; G.audio?.music?.(z?.def?.music || ZONES[zid]?.mine?.music || 'mine'); }
  idleAnim() { this.anim = 'idle'; this.frame = Math.floor(this.at * 4) % 4; }
  // --- fight loop -------------------------------------------------------------------------------------
  updFight(dt, p) {
    if (!p || p.state === 'dead') { this.seq = null; this.idleAnim(); return; }
    const dPl = Math.hypot(p.x - this.homeX, p.y - this.homeY);
    if (dPl > 300) { this.lostT += dt; if (this.lostT > 4) { this.reset(); return; } } else this.lostT = 0;
    if (this.staggerT > 0) this.staggerT -= dt;
    // phase transitions
    const k = this.hp / this.hpMax; const ph = k <= this.def.phases[1] ? 2 : k <= this.def.phases[0] ? 1 : 0;
    if (ph > this.phase && (!this.seq || this.seq.anim === 'move' || this.seq.anim === 'idle')) { this.phase = ph; this.enrage(); return; }
    // adds bookkeeping
    for (let i = this.adds.length - 1; i >= 0; i--) if (!this.adds[i].alive || this.adds[i].st === 'dead') this.adds.splice(i, 1);
    if (this.seq) { this.stepSeq(dt); if (this.seq && this.seq.anim === 'move') this.walkTo(p, dt); return; }
    if (this.staggerT > 0) { this.anim = 'hurt'; this.frame = 1; return; }
    this.idleT -= dt;
    const d = Math.hypot(p.x - this.x, p.y - this.y);
    if (this.idleT > 0) {
      if (d > 46) this.walkTo(p, dt); else this.idleAnim();
      this.flip = false;
      return;
    }
    this.choose(p, d);
  }
  walkTo(p, dt) {
    const dx = p.x - this.x, dy = p.y - this.y, d = Math.hypot(dx, dy) || 1;
    if (d < 40) { this.idleAnim(); return; }
    const sp = this.def.speed * this.speedUp;
    moveBody(this.zone, this, dx / d * sp * dt, dy / d * sp * dt);
    this.anim = 'move'; this.frame = Math.floor(this.at * 7) % 6;
    if ((this.frame === 0 || this.frame === 3) && this._stepF !== this.frame) { this._stepF = this.frame; G.camera?.shake(0.06); G.audio?.sfx('step_stone', { x: this.x, y: this.y, vol: 0.6, pitch: 0.5 }); if (gfx() !== 'low') G.particles?.emit('dust', this.x + (this.frame ? 10 : -10), this.y, P_EMBER); }
    if (this.frame !== 0 && this.frame !== 3) this._stepF = -1;
  }
  choose(p, d) {
    const W = this.def.attacks; let total = 0;
    const opts = [];
    for (const name in W) {
      let w = W[name][this.phase] || 0; if (!w) continue;
      if (name === this.lastAtk) w *= 0.35;
      if (name === 'summon' && this.adds.length >= this.def.maxAdds) continue;
      if (name === 'sweep' && d > 70) w *= 0.3;
      if (name === 'slam' && d > 90) w *= 0.5;
      if ((name === 'hazard' || name === 'volley') && d < 40) w *= 0.6;
      opts.push(name, w); total += w;
    }
    let r = Math.random() * total, pick = 'slam';
    for (let i = 0; i < opts.length; i += 2) { r -= opts[i + 1]; if (r <= 0) { pick = opts[i]; break; } }
    this.lastAtk = pick;
    this[pick](p);
  }
  recover(t = 0.8) { this.idleT = t / this.speedUp; this.flip = false; this.alpha = 1; }
  // --- patterns -----------------------------------------------------------------------------------------
  slam(p, fast = false) {
    const D = this.def, s = this.speedUp, W = (fast ? 0.7 : 1.05) / s, R = 46;
    const tele = hazards.add('tele', { x: this.x, y: this.y, r: R, dur: W, color: D.tele, color2: D.ring[1] });
    const pre = W / 5;
    this.play('slam', [pre, pre, pre, pre, pre, 0.12, 0.3, 0.3], {
      5: () => {
        tele.dur = 0;
        hazards.hitEllipse(HZ, this.x, this.y, R, D.dmg);
        this.impact(R);
        const n = D.rings[this.phase] || 1;
        for (let i = 0; i < n; i++) later(this, i * 0.42, () => hazards.add('ring', { x: this.x, y: this.y, r: 18, speed: D.ringSpeed * s, max: D.ringMax, th: 5, dmg: D.ringDmg, dur: 99, color: D.ring[0], color2: D.ring[1], source: this.bossId }));
      },
    }, () => { this.staggerT = 0.9; this.anim = 'hurt'; this.frame = 1; this.recover(1.0); });
  }
  sweep(p, second = false) {
    const D = this.def, s = this.speedUp, W = 0.8 / s, R = 62;
    const side = second ? -this.lastSide : (p.x >= this.x ? 1 : -1); this.lastSide = side; this.flip = side < 0;
    const tele = hazards.add('half', { x: this.x, y: this.y - 2, r: R, side, dur: W, color: D.tele, color2: D.ring[1] });
    this.play('sweep', [W / 3, W / 3, W / 3, 0.14, 0.22, 0.22], {
      3: () => {
        tele.dur = 0;
        hazards.hitHalf(HZ, this.x, this.y - 2, R, side, D.dmg);
        G.audio?.sfx('whoosh', { x: this.x, y: this.y, pitch: 0.6, vol: 0.9 });
        this.zone.add(new FxSprite('heavy_s', this.x + side * 18, this.y - 14, { flip: side < 0, sortBias: 40 }));
        hazards.add('flash', { x: this.x + side * R * 0.5, y: this.y, r: R * 0.6, dur: 0.25, color: D.ring[0], color2: D.ring[1] });
        G.camera?.shake(0.25);
      },
    }, () => { if (!second && this.phase >= 2) this.sweep(p, true); else this.recover(0.7); });
  }
  summon(p) {
    const D = this.def, n = Math.min(D.maxAdds - this.adds.length, 1 + this.phase);
    const spots = [];
    for (let k = 0; k < 24 && spots.length < n; k++) {
      const a = Math.random() * TAU, d = rnd(34, 70), x = this.x + Math.cos(a) * d, y = this.y + Math.sin(a) * d * 0.75;
      if (walkableAt(this.zone, x, y - 2) && Math.hypot(x - p.x, y - p.y) > 26) spots.push([x, y]);
    }
    for (const [x, y] of spots) hazards.add('tele', { x, y, r: 12, dur: 0.9, color: D.tele, color2: D.ring[1] });
    this.play('summon', [0.22, 0.22, 0.3, 0.3, 0.3, 0.2], {
      2: () => { G.audio?.sfx('boss_roar', { x: this.x, y: this.y, vol: 0.5, pitch: 1.3 }); G.lighting?.flashAt?.(this.x, this.y - 30, 70, D.ring[0], 0.5, 0.7); },
      3: () => {
        for (const [x, y] of spots) {
          const id = D.adds[Math.floor(Math.random() * D.adds.length)]; const def = ENEMIES[id]; if (!def) continue;
          const m = new Monster(def, x, y, { hpMul: 0.75, dmgMul: 1, summoned: true, owner: this, dark: this.zone.dark, onDeath: mm => { if (Math.random() < 0.4) this.zone.add(new Drop('heart', 3, mm.x, mm.y - 2)); } });
          m.noDrops = true; this.zone.add(m); this.adds.push(m);
          this.zone.add(new FxSprite('poof', x, y - 6));
          P_MAGIC.color = D.ring[1]; G.particles?.emit('magic', x, y - 4, P_MAGIC);
        }
      },
    }, () => this.recover(0.9));
  }
  hazard(p) {
    const D = this.def, s = this.speedUp;
    if (D.hazard === 'vein') return this.veins(p);
    // ember golem: lava geysers under and around the player
    const n = 3 + this.phase * 2, W = 1.15 / s;
    const spots = [[p.x, p.y]];
    for (let k = 0; k < 30 && spots.length < n; k++) {
      const a = Math.random() * TAU, d = rnd(18, 64), x = p.x + Math.cos(a) * d, y = p.y + Math.sin(a) * d * 0.75;
      if (!walkableAt(this.zone, x, y - 2) || Math.hypot(x - this.homeX, y - this.homeY) > 170) continue;
      if (spots.some(q => Math.hypot(q[0] - x, q[1] - y) < 24)) continue;
      spots.push([x, y]);
    }
    this.play('slam', [0.16, 0.16, 0.16, 0.16, 0.16, 0.12, 0.3, 0.3], {
      5: () => {
        this.impact(30);
        spots.forEach(([x, y], i) => hazards.add('tele', { x, y, r: 15, dur: W + i * 0.12, color: '#ff4a1a', color2: '#ffd070', onEnd: () => {
          hazards.add('flash', { x, y, r: 18, dur: 0.3, color: '#ff8a3c', color2: '#fff0a0' });
          hazards.hitEllipse(HZ, x, y, 15, Math.max(2, D.dmg - 2));
          hazards.add('patch', { x, y, r: 14, dur: 4 + this.phase, dmg: 1, tick: 0.8, color: '#c2401a', color2: '#ffb050', fx: 'ember', fxEvery: 5, glow: 26, source: this.bossId });
          P_EMBER.color = '#ffd070'; P_EMBER.n = 6; G.particles?.emit('spark', x, y - 4, P_EMBER);
          G.audio?.sfx('blast', { x, y, vol: 0.45, pitch: 1.2 });
        } }));
      },
    }, () => this.recover(0.9));
  }
  veins(p) {
    const D = this.def, s = this.speedUp, n = 3 + this.phase * 2, W = 1.0 / s, L = 170;
    const base = Math.atan2(p.y - this.y, p.x - this.x), spread = this.phase >= 2 ? TAU / n : 0.42;
    const lines = [];
    for (let i = 0; i < n; i++) {
      const a = base + (i - (n - 1) / 2) * spread;
      lines.push([this.x + Math.cos(a) * L, this.y + Math.sin(a) * L * GK]);
    }
    const x0 = this.x, y0 = this.y;
    this.play('summon', [0.2, 0.2, W - 0.4 > 0.1 ? W - 0.4 : 0.1, 0.12, 0.3, 0.3], {
      0: () => { for (const [x, y] of lines) hazards.add('line', { x: x0, y: y0 - 2, x2: x, y2: y - 2, w: 12, dur: W, color: D.tele, color2: D.ring[1] }); },
      3: () => {
        for (const [x, y] of lines) {
          const h = { source: this.bossId }; hazards.hitLine(h, x0, y0, x, y, 12, D.dmg);
          for (let k = 1; k <= 4; k++) {
            const px = x0 + (x - x0) * k / 4.5, py = y0 + (y - y0) * k / 4.5;
            hazards.add('flash', { x: px, y: py, r: 12, dur: 0.3, color: D.ring[0], color2: D.ring[1] });
            if (this.phase >= 1 && k % 2 === 0 && walkableAt(this.zone, px, py - 2)) hazards.add('patch', { x: px, y: py, r: 10, dur: 2.6, dmg: 1, tick: 0.9, color: '#6a1a9a', color2: '#e0a0ff', fx: 'magic', fxEvery: 6, glow: 20, source: this.bossId });
          }
        }
        G.audio?.sfx('blast', { x: this.x, y: this.y, vol: 0.6, pitch: 0.8 }); G.camera?.shake(0.3);
      },
    }, () => this.recover(0.9));
  }
  volley(p) {
    const D = this.def, waves = 2 + (this.phase >= 1 ? 1 : 0), n = 5 + this.phase * 2;
    const fire = (off) => {
      const pl = G.player; if (!pl || this.st !== 'fight') return;
      const base = Math.atan2(pl.y - (this.y - 6), pl.x - this.x) + off, sp = 1.1 / (n - 1);
      for (let i = 0; i < n; i++) {
        const a = base + (i - (n - 1) / 2) * sp;
        this.zone.add(new Projectile(this.x + Math.cos(a) * 14, this.y - 6 + Math.sin(a) * 8, Math.cos(a) * 78, Math.sin(a) * 78, { dmg: Math.max(2, D.dmg - 3), cols: ['#3a0a4a', '#c060ff', '#ffd0f8'], z: 22, r: 4, life: 3.2, source: this.bossId }));
      }
      G.audio?.sfx('blast', { x: this.x, y: this.y, vol: 0.3, pitch: 1.6 });
    };
    const tele = hazards.add('tele', { x: this.x, y: this.y, r: 26, dur: 0.7, color: D.tele, color2: D.ring[1] });
    this.play('summon', [0.25, 0.25, 0.25, 0.4, 0.4, 0.3], {
      3: () => { tele.dur = 0; for (let w = 0; w < waves; w++) later(this, w * 0.42, () => fire(w % 2 ? 0.1 : 0)); },
    }, () => this.recover(0.8));
  }
  blink(p) {
    const D = this.def;
    let tx = null, ty = null;
    for (let k = 0; k < 16; k++) {
      const a = Math.random() * TAU, d = rnd(48, 64), x = p.x + Math.cos(a) * d, y = p.y + Math.sin(a) * d * 0.75;
      if (walkableAt(this.zone, x - 10, y - 2) && walkableAt(this.zone, x + 10, y - 2) && walkableAt(this.zone, x, y - 8) && Math.hypot(x - this.homeX, y - this.homeY) < 160) { tx = x; ty = y; break; }
    }
    if (tx == null) return this.slam(p);
    P_MAGIC.color = D.ring[1];
    this.play('idle', [0.1, 0.1, 0.1, 0.1], { 0: () => { G.audio?.sfx('whoosh', { x: this.x, y: this.y, pitch: 0.5 }); G.particles?.emit('magic', this.x, this.y - 20, P_MAGIC); } }, () => {
      this.zone.add(new FxSprite('poof', this.x, this.y - 20));
      this.x = this.px = tx; this.y = this.py = ty;
      this.zone.add(new FxSprite('poof', tx, ty - 20)); G.particles?.emit('magic', tx, ty - 20, P_MAGIC);
      this.alpha = 1; this.slam(p, true);
    });
    this.alpha = 0.35;
  }
  enrage() {
    const D = this.def;
    hazards.list.length = 0;                          // clear pending telegraphs: the roar is the next beat
    this.play('enrage', [0.25, 0.3, 0.3, 0.3], {
      1: () => {
        G.audio?.sfx('boss_roar', { x: this.x, y: this.y });
        G.camera?.shake(0.7); G.fx?.flash?.(D.ring[1], 0.2, 0.35);
        P_RING.color = D.ring[0]; P_RING.r = 70; G.particles?.emit('ring', this.x, this.y - 4, P_RING);
        // a harmless push-back so the player gets breathing room
        const p = G.player; if (p && p.state !== 'dead') { const dx = p.x - this.x, dy = p.y - this.y, d = Math.hypot(dx, dy) || 1; if (d < 90) { p.vx += dx / d * 160; p.vy += dy / d * 160; } }
        bar.setBossHP(this.hp / this.hpMax, this.phase);
        bar.flashPhase?.(this.phase);
      },
    }, () => { this.recover(0.5); if (this.def.attacks.summon[this.phase] && this.adds.length < this.def.maxAdds) this.idleT = 0.2; });
  }
  impact(R) {
    const D = this.def;
    G.camera?.shake(0.55); G.audio?.sfx('blast', { x: this.x, y: this.y, vol: 0.8, pitch: 0.7 }); G.audio?.sfx('rock_break', { x: this.x, y: this.y, pitch: 0.5 });
    hazards.add('flash', { x: this.x, y: this.y, r: R, dur: 0.35, color: D.ring[0], color2: D.ring[1] });
    this.debris(gfx() === 'low' ? 6 : 14);
    G.lighting?.flashAt?.(this.x, this.y - 10, 90, D.ring[0], 0.4, 0.8);
  }
  debris(n) { P_DEBRIS.colors = this.def.colors; P_DEBRIS.n = n; G.particles?.emit('debris', this.x, this.y - 6, P_DEBRIS); }
  // --- damage ---------------------------------------------------------------------------------------------
  hit(dmg, fromX, fromY, o = {}) {
    if (this.st === 'dead' || this.st === 'dormant' || this.st === 'rising') return 0;
    if (this.st === 'awake') this.startFight();
    let d = dmg; if (this.staggerT > 0) d *= COMBAT.stunBonus;
    d = Math.max(1, Math.round(d - (this.def.armor || 0)));
    this.hp = Math.max(0, this.hp - d); this.flash = 0.12;
    bar.setBossHP(this.hp / this.hpMax, this.phase);
    if (this.hp <= 0) this.die();
    return d;
  }
  die() {
    this.st = 'dead'; this.deathT = 0; this.seq = null; this.solid = false; this.alpha = 1;
    hazards.list.length = 0;
    for (const a of this.adds) if (a.alive && a.st !== 'dead') { a.noDrops = true; a.die(); }
    this.adds.length = 0;
    G.audio?.sfx('boss_roar', { x: this.x, y: this.y, pitch: 0.7 });
    G.hitstop = Math.max(G.hitstop | 0, 14); G.camera?.shake(0.9); G.fx?.flash?.('#ffffff', 0.3, 0.55);
    bar.setBossHP(0, this.phase);
    this.play('die', even(8, 2.4), {
      1: () => this.boom(), 3: () => this.boom(), 5: () => this.boom(), 7: () => this.boom(true),
    }, () => this.finishDeath());
  }
  boom(big) {
    const D = this.def, x = this.x + rnd(-14, 14), y = this.y - rnd(8, 40);
    G.audio?.sfx('blast', { x, y, vol: big ? 1 : 0.6, pitch: big ? 0.6 : 1 }); G.camera?.shake(big ? 0.8 : 0.4);
    P_DEBRIS.colors = D.colors; P_DEBRIS.n = big ? 20 : 10; G.particles?.emit('debris', x, y, P_DEBRIS);
    P_RING.color = D.ring[1]; P_RING.r = big ? 80 : 30; G.particles?.emit('ring', x, y, P_RING);
    G.lighting?.flashAt?.(x, y, big ? 140 : 70, D.ring[0], 0.5, 1);
    this.zone.add(new FxSprite('impact', x, y));
  }
  updDead(dt) { this.deathT += dt; this.stepSeq(dt); }
  finishDeath() {
    const D = this.def, z = this.zone, x = this.x, y = this.y;
    this.destroy();
    G.fx?.flash?.(D.ring[1], 0.3, 0.3);
    for (let i = 0; i < 3; i++) z.add(new FxSprite('poof', x + rnd(-16, 16), y - rnd(4, 30)));
    // loot shower
    let k = 0;
    for (const [id, ch, mn, mx] of D.drops) {
      if (!ITEMS[id] || Math.random() >= ch) continue;
      const q = rndi(mn, mx), a = Math.random() * TAU, sp = rnd(20, 46);
      const pk = new Pickup(id, q, x, y - 4, { vx: Math.cos(a) * sp, vy: Math.sin(a) * sp * 0.6 + 6, vz: rnd(110, 160), z: 10, delay: 1.2 + k * 0.1 }); pk.magnet = true; z.add(pk); k++;
    }
    let coins = rndi(D.coins[0], D.coins[1]); const pieces = 12;
    for (let i = 0; i < pieces; i++) { const v = i === pieces - 1 ? coins : Math.round(coins / (pieces - i)); coins -= v; const c = new Drop('coin', v, x, y - 4, i * 0.04); c.magnet = true; z.add(c); }
    z.add(new Drop('heart', 6, x, y - 4, 0.2)); z.add(new Drop('heart', 6, x, y - 4, 0.3));
    const st = G.state; if (st?.player) st.player.xp = (st.player.xp || 0) + (D.xp || 0);
    bar.hideBossBar(800);
    bar.banner?.(D.name);
    this.restoreMusic();
    events.emit('monster:killed', { id: D.id, x, y, zone: z.id, boss: true });
    events.emit('boss:defeated', { id: D.id });
    if (st) { st.flags ??= {}; if (!st.flags['boss_' + D.id]) { if (G.systems.quests?.setFlag) G.systems.quests.setFlag('boss_' + D.id); else st.flags['boss_' + D.id] = true; } }
    G.systems.combat?.victory?.();
    G.systems.save?.autosave?.('boss');
  }
  // --- drawing --------------------------------------------------------------------------------------
  draw(ctx, x, y) {
    const n = this.anim, f = this.frame, alpha = this.alpha;
    const blink = this.flash > 0;
    const shake = this.st === 'dead' ? Math.round(Math.sin(this.at * 60) * 1.2) : 0;
    if (this.useAtlas) {
      const name = this.names[n]?.[f] || this.names.idle[0];
      DRAW_O.flip = this.flip; DRAW_O.alpha = alpha; atlas.draw(ctx, name, x + shake, y, DRAW_O);
      if (blink) { const w = atlasWhiteOf(name); if (w) drawFrame(ctx, w.img, w.ox, w.w, w.oy, x + shake, y, this.flip, 0.6); }
    } else {
      const fr = (this.frames[n] || this.frames.idle)[f] || this.frames.idle[0];
      drawFrame(ctx, fr.img, fr.ox, fr.w, fr.oy, x + shake, y, this.flip, alpha);
      if (blink) drawFrame(ctx, whiteFrame(fr), fr.ox, fr.w, fr.oy, x + shake, y, this.flip, 0.6);
    }
  }
  drawOverlay(ctx) {
    if (this.staggerT > 0 && this.st === 'fight') {
      const s = starGlyph(), t = G.time || 0, x = Math.round(this.ix ?? this.x), top = Math.round((this.iy ?? this.y) - this.hh - 8);
      for (let i = 0; i < 4; i++) { const a = t * 4 + i * 1.57; ctx.drawImage(s, Math.round(x - 1 + Math.cos(a) * 12), Math.round(top + Math.sin(a) * 3)); }
    }
  }
}
// Id of the cinematic currently playing (set by the combat system from cinematic:start/end)
export const cine = { id: null };
// Delayed callback tied to a boss (cancelled when the boss leaves the zone or dies)
const timers = [];
function later(owner, t, fn) { timers.push({ owner, t, fn }); }
export function updateBossTimers(dt) {
  for (let i = timers.length - 1; i >= 0; i--) {
    const k = timers[i];
    if (!k.owner.alive || k.owner.st !== 'fight' || k.owner.zone !== G.zone) { timers.splice(i, 1); continue; }
    k.t -= dt; if (k.t <= 0) { timers.splice(i, 1); try { k.fn(); } catch (e) { console.error(e); } }
  }
}
export function clearBossTimers() { timers.length = 0; }
