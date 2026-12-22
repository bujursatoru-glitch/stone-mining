import { isMix, type Pig } from './colors.ts';
import type { Sim, Target } from './game.ts';
import { CELL, type AreaInfo } from './layout.ts';
import type { BossKind, EnemyKind } from './level.ts';
import { moveBody, type Body } from './physics.ts';

interface Phase { parts: Pig[]; core: Pig; shift?: boolean }
interface Part { pig: Pig; fill: number; alive: boolean; x: number; y: number; z: number; r: number }
type Attack = 'leap' | 'charge' | 'ring' | 'fan' | 'mortar' | 'summon';

export const BOSS_NAME: Record<BossKind, string> = { merpati: 'Merpati Batu', lampion: 'Nyonya Lampion', mandor: 'Mandor Cerobong' };

const SPEC: Record<BossKind, { r: number; h: number; coreY: number; coreR: number; speed: number; phases: Phase[]; attacks: Attack[]; minions: EnemyKind[]; rest: number }> = {
  merpati: {
    r: 1.3, h: 4, coreY: 2, coreR: 1.7, speed: 1.6, rest: 1.7,
    phases: [{ parts: [], core: 1 }, { parts: [], core: 4 }, { parts: [], core: 2 }, { parts: [], core: 3 }],
    attacks: ['leap', 'fan', 'leap', 'charge'], minions: ['kelabu', 'kelabu'],
  },
  lampion: {
    r: 1.1, h: 4.6, coreY: 2.6, coreR: 1.45, speed: 2.2, rest: 1.6,
    phases: [{ parts: [1, 2, 4], core: 3 }, { parts: [6, 3, 1], core: 6 }],
    attacks: ['ring', 'fan', 'mortar', 'ring'], minions: ['kelabu', 'pelompat'],
  },
  mandor: {
    r: 1.6, h: 4.4, coreY: 1.9, coreR: 1.8, speed: 1.4, rest: 1.5,
    phases: [{ parts: [3, 6], core: 5 }, { parts: [5, 3], core: 6 }, { parts: [6, 5, 3], core: 3, shift: true }],
    attacks: ['mortar', 'charge', 'ring', 'mortar', 'leap'], minions: ['kelabu', 'tameng'],
  },
};
/** Pistol hits per part and per core stage; the same for all three bosses. */
const PART_HP = 4, CORE_HP = 15;

export class Boss implements Body {
  readonly kind: BossKind;
  x: number; y = 0; z: number; vx = 0; vy = 0; vz = 0; r: number; h: number; grounded = true;
  px: number; py = 0; pz: number;
  yaw = 0;
  phase = 0;
  core: Pig;
  fill = 0;
  rage = 0;
  flash = 0;
  parts: Part[] = [];
  state: 'intro' | 'idle' | 'wind' | 'act' | 'stagger' | 'melt' = 'intro';
  st = 1.8;
  attack: Attack = 'leap';
  spin = 0;
  shiftT = 6;
  next: Pig;
  dead = false;
  private n = 0;
  private dx = 0;
  private dz = 0;
  private jump: { x0: number; z0: number; x1: number; z1: number } | null = null;
  private readonly sim: Sim;
  private readonly spec: (typeof SPEC)[BossKind];
  private readonly area: AreaInfo;

  constructor(sim: Sim, kind: BossKind, area: AreaInfo) {
    this.sim = sim; this.kind = kind; this.spec = SPEC[kind]; this.area = area;
    this.r = this.spec.r; this.h = this.spec.h;
    const s = area.spawns[0] ?? { x: (area.cx0 + area.cx1 + 1) * CELL / 2, z: (area.cz0 + area.cz1 + 1) * CELL / 2 };
    this.x = this.px = s.x; this.z = this.pz = s.z;
    this.core = this.next = this.spec.phases[0]!.core;
    this.loadPhase();
  }

  get phases(): number { return this.spec.phases.length; }
  /** Share of the whole fight still to go, for the HUD bar. */
  get left(): number { return 1 - (this.phase + this.stageFill()) / this.phases; }
  get locked(): boolean { return this.parts.some(p => p.alive); }

  private stageFill(): number {
    const n = this.parts.length;
    const parts = this.parts.reduce((s, p) => s + (p.alive ? p.fill : 1), 0);
    return Math.min(0.999, (parts * PART_HP + this.fill * CORE_HP) / (n * PART_HP + CORE_HP));
  }

  private loadPhase(): void {
    const ph = this.spec.phases[this.phase]!;
    this.core = this.next = ph.core; this.fill = 0; this.shiftT = 6;
    this.parts = ph.parts.map(pig => ({ pig, fill: 0, alive: true, x: this.x, y: 2, z: this.z, r: 0.75 }));
    this.placeParts();
  }

  private placeParts(): void {
    const n = this.parts.length;
    this.parts.forEach((p, i) => {
      if (this.kind === 'lampion') {
        const a = this.spin + (i / n) * Math.PI * 2;
        p.x = this.x + Math.cos(a) * 2.7; p.z = this.z + Math.sin(a) * 2.7; p.y = this.y + 1.9 + Math.sin(a * 2) * 0.4;
      } else {
        // chimneys across the shoulders
        const o = (i - (n - 1) / 2) * 1.5, c = Math.cos(this.yaw), s = Math.sin(this.yaw);
        p.x = this.x + o * c; p.z = this.z - o * s; p.y = this.y + 4.3;
      }
    });
  }

  targets(): Target[] {
    if (this.dead || this.state === 'intro' || this.state === 'melt') return [];
    const out: Target[] = [];
    this.parts.forEach((p, i) => { if (p.alive) out.push({ x: p.x, y: p.y, z: p.z, r: p.r, pig: p.pig, vx: this.vx, vz: this.vz, hidden: false, ref: this, part: i }); });
    out.push({ x: this.x, y: this.y + this.spec.coreY, z: this.z, r: this.spec.coreR, pig: this.core, vx: this.vx, vz: this.vz, hidden: this.locked, ref: this, part: -1 });
    return out;
  }

  hit(part: number, pig: Pig, dmg: number, x: number, y: number, z: number): void {
    const sim = this.sim;
    if (this.dead || this.state === 'melt') return;
    if (this.rage > 0 || (part < 0 && this.locked)) { sim.emit({ t: 'blocked', x, y, z }); return; }
    const p = part >= 0 ? this.parts[part] : undefined;
    if (part >= 0 && !p?.alive) return;
    const want = p ? p.pig : this.core;
    if (pig !== want) { sim.wrong(this, pig, want, x, y, z); return; }
    this.flash = 0.12;
    if (p) {
      p.fill += dmg / PART_HP;
      sim.emit({ t: 'match', x, y, z, pig, fill: p.fill });
      if (p.fill >= 0.999) {
        p.alive = false;
        sim.paint.splat(sim.area, p.x, 0, p.z, 2.6, pig);
        sim.emit({ t: 'melt', x: p.x, y: p.y, z: p.z, pig, kind: 'kelabu' });
      }
      return;
    }
    this.fill += Math.min(dmg, 2.5) / CORE_HP;
    sim.emit({ t: 'match', x, y, z, pig, fill: this.fill });
    if (this.fill < 0.999) return;
    sim.paint.splat(sim.area, this.x, 0, this.z, 4.6, pig);
    this.phase++;
    this.jump = null; this.y = 0;
    if (this.phase >= this.phases) {
      this.state = 'melt'; this.st = 1.6; this.phase = this.phases - 1; this.fill = 1;
      sim.ash = []; sim.marks = [];
      for (const e of sim.enemies) if (!e.dead) sim.melt(e);
      sim.emit({ t: 'bossDown', x: this.x, y: this.y + 2, z: this.z, pig });
    } else {
      this.loadPhase();
      this.state = 'stagger'; this.st = 1.5;
      sim.emit({ t: 'bossPhase', x: this.x, y: this.y + 2, z: this.z, pig });
      this.summon();
    }
  }

  private summon(): void {
    const sim = this.sim;
    if (sim.enemies.length > 2) return;
    const kinds = this.spec.minions;
    kinds.forEach(k => sim.spawn(k, sim.randomPig(k)));
  }

  step(dt: number): void {
    const sim = this.sim, p = sim.player;
    this.rage = Math.max(0, this.rage - dt); this.flash = Math.max(0, this.flash - dt);
    const fast = this.rage > 0 ? 1.6 : 1;
    this.st -= dt * fast;
    this.spin += dt * 0.9 * fast;
    const dx = p.x - this.x, dz = p.z - this.z, dist = Math.hypot(dx, dz) || 1e-3;
    if (this.state === 'melt') {
      if (this.st <= 0 && !this.dead) { this.dead = true; sim.boss = null; sim.finishArea(); }
      return;
    }
    if (this.state !== 'act' || this.attack !== 'charge') {
      const want = Math.atan2(-dx, -dz);
      this.yaw += Math.atan2(Math.sin(want - this.yaw), Math.cos(want - this.yaw)) * (1 - Math.exp(-4 * dt));
    }
    if (this.spec.phases[this.phase]?.shift && !this.locked) {
      this.shiftT -= dt;
      if (this.shiftT < 1.2 && this.next === this.core) {
        const pool = sim.def.colors.filter(c => isMix(c) && c !== this.core);
        this.next = pool[Math.floor(sim.rng() * pool.length)]!;
      }
      if (this.shiftT <= 0) { this.core = this.next; this.shiftT = 6; sim.emit({ t: 'shift', x: this.x, y: 2, z: this.z }); }
    }
    let wx = 0, wz = 0;
    switch (this.state) {
      case 'intro': case 'stagger':
        if (this.st <= 0) { this.state = 'idle'; this.st = 1; }
        break;
      case 'idle': {
        const hover = this.kind === 'lampion';
        const s = this.spec.speed * fast, want = hover ? 7 : 3;
        const k = dist > want ? 1 : hover && dist < 5 ? -1 : 0;
        wx = (dx / dist) * s * k + (hover ? -dz / dist * s * 0.7 : 0); wz = (dz / dist) * s * k + (hover ? dx / dist * s * 0.7 : 0);
        if (!hover && dist < this.r + 0.6) sim.hurt(this.x, this.z);
        if (this.st <= 0) this.begin();
        break;
      }
      case 'wind':
        if (this.st <= 0) this.act(dx / dist, dz / dist);
        break;
      case 'act':
        if (this.attack === 'charge') {
          wx = this.dx * 9.5; wz = this.dz * 9.5;
          if (dist < this.r + 0.5) sim.hurt(this.x, this.z);
        } else if (this.attack === 'leap' && this.jump) {
          const k = Math.max(0, Math.min(1, 1 - this.st / 1.05)), j = this.jump;
          this.x = j.x0 + (j.x1 - j.x0) * k; this.z = j.z0 + (j.z1 - j.z0) * k; this.y = Math.sin(k * Math.PI) * 5;
        }
        if (this.st <= 0) { this.state = 'idle'; this.st = this.spec.rest; this.jump = null; if (this.attack === 'leap') this.y = 0; }
        break;
    }
    if (!this.jump) {
      const k = 1 - Math.exp(-8 * dt);
      this.vx += (wx - this.vx) * k; this.vz += (wz - this.vz) * k;
      moveBody(sim.near, this, dt);
    } else this.vx = this.vz = 0;
    this.placeParts();
  }

  private begin(): void {
    const list = this.spec.attacks;
    this.attack = list[this.n++ % list.length]!;
    this.state = 'wind';
    this.st = this.attack === 'charge' ? 1 : this.attack === 'leap' ? 0.55 : 0.7;
    this.sim.emit({ t: 'swing', x: this.x, y: 2, z: this.z });
  }

  private act(ux: number, uz: number): void {
    const sim = this.sim, p = sim.player;
    this.state = 'act';
    const ball = (a: number, v: number): void => {
      sim.ash.push({ x: this.x + Math.sin(a) * (this.r + 0.4), y: 1, z: this.z + Math.cos(a) * (this.r + 0.4), vx: Math.sin(a) * v, vy: 0, vz: Math.cos(a) * v, life: 4, r: 0.32 });
    };
    const to = Math.atan2(ux, uz);
    switch (this.attack) {
      case 'charge': this.st = 0.95; this.dx = ux; this.dz = uz; sim.emit({ t: 'dash', x: this.x, y: 1, z: this.z }); break;
      case 'leap':
        this.st = 1.05;
        this.jump = { x0: this.x, z0: this.z, x1: p.x, z1: p.z };
        sim.marks.push({ x: p.x, y: 0, z: p.z, r: 3, t: 0, delay: 1.05, fall: false, done: false });
        sim.emit({ t: 'leap', x: this.x, y: 0, z: this.z });
        break;
      case 'ring': this.st = 0.4; for (let i = 0; i < 10; i++) ball(to + (i / 10) * Math.PI * 2 + 0.31, 5.5); sim.emit({ t: 'spit', x: this.x, y: 2, z: this.z }); break;
      case 'fan': this.st = 0.4; for (let i = -2; i <= 2; i++) ball(to + i * 0.2, 8); sim.emit({ t: 'spit', x: this.x, y: 2, z: this.z }); break;
      case 'mortar':
        this.st = 0.9;
        for (let i = 0; i < 5; i++) {
          const a = sim.rng() * 6.283, d = i === 0 ? 0 : 2 + sim.rng() * 3.5;
          const x = p.x + Math.cos(a) * d, z = p.z + Math.sin(a) * d, m = this.area;
          if (x < m.cx0 * CELL || z < m.cz0 * CELL || x > (m.cx1 + 1) * CELL || z > (m.cz1 + 1) * CELL) continue;
          sim.marks.push({ x, y: 0, z, r: 1.7, t: 0, delay: 1.25 + i * 0.18, fall: true, done: false });
        }
        sim.emit({ t: 'spit', x: this.x, y: 4, z: this.z });
        break;
      case 'summon': this.st = 0.5; this.summon(); break;
    }
  }
}
