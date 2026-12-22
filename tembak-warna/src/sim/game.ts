import { Boss } from './boss.ts';
import { ALL_PIGS, isMix, pigFromLetter, recipe, type Base, type Pig } from './colors.ts';
import { makeEnemy, stepEnemy, type Enemy } from './enemies.ts';
import { buildLayout, CELL, type AreaInfo, type Box, type Layout } from './layout.ts';
import type { EnemyKind, LevelDef } from './level.ts';
import { Mixer } from './mixer.ts';
import { FlowField } from './nav.ts';
import { PaintField } from './paint.ts';
import { groundAt, moveBody, raycast, type Body } from './physics.ts';
import { makeRng, type Rng } from './rng.ts';
import { Tutorial } from './tutorial.ts';

export const GOAL = 0.8;
export const MAX_HEARTS = 3;
export const TANK = 100;
export const RAGE_TIME = 3;
export const PLAYER_SPEED = 5.6;
export const RUN_SPEED = 8;
/** Take-off speed: reaches crates and decks (1.1 m), never a fence. */
export const JUMP_V = 7.2;
/** The player can stand on nothing taller than this. */
export const CLIMB = 1.3;
export const ROLL_T = 0.36;
const ROLL_V = 12, ROLL_WAIT = 0.95;
export const SWIPE_T = 0.4;
/** The brush lands this long after the key press. */
export const SWIPE_HIT = 0.1;
const SWIPE_WAIT = 0.55, SWIPE_REACH = 1.45;
/** Pistol hits needed for any normal enemy. Never raised by later levels. */
export const ENEMY_HP = 3;
const MAX_ALIVE = 5;
const PUDDLE = 3.4;

export interface WeaponStats { name: string; short: string; every: number; cost: number; dmg: number; splat: number; note: string; unlockAfter: number }
export const WEAPONS: readonly WeaponStats[] = [
  { name: 'Pistol Cat', short: 'Pistol', every: 0.2, cost: 2.2, dmg: 1, splat: 0.95, note: 'Tepat di jarak menengah, mewarnai area kecil.', unlockAfter: 0 },
  { name: 'Semprotan', short: 'Semprot', every: 0.07, cost: 0.9, dmg: 0.22, splat: 1.0, note: 'Mewarnai lantai dengan cepat, jaraknya pendek.', unlockAfter: 4 },
  { name: 'Pelontar Balon', short: 'Balon', every: 1.15, cost: 13, dmg: 3, splat: 3.1, note: 'Mengenai banyak musuh sekaligus, jeda tembaknya lama.', unlockAfter: 8 },
];

export interface Target { x: number; y: number; z: number; r: number; pig: Pig; vx: number; vz: number; hidden: boolean; ref: Enemy | Boss; part: number }
export interface Shot { kind: 0 | 1 | 2; x: number; y: number; z: number; vx: number; vy: number; vz: number; life: number; pig: Pig; g: number }
export interface Ash { x: number; y: number; z: number; vx: number; vy: number; vz: number; life: number; r: number }
/** A telegraphed circle that hurts when its timer runs out. */
export interface Mark { x: number; y: number; z: number; r: number; t: number; delay: number; fall: boolean; done: boolean }
interface Drip { area: number; x: number; y: number; z: number; end: number; next: number; r: number; pig: Pig }

export type SimEvent =
  | { t: 'shoot'; weapon: number; pig: Pig; x: number; y: number; z: number }
  | { t: 'impact'; x: number; y: number; z: number; nx: number; ny: number; nz: number; pig: Pig; r: number }
  | { t: 'match'; x: number; y: number; z: number; pig: Pig; fill: number }
  | { t: 'wrong'; x: number; y: number; z: number; pig: Pig; want: Pig }
  | { t: 'blocked'; x: number; y: number; z: number }
  | { t: 'melt'; x: number; y: number; z: number; pig: Pig; kind: EnemyKind | 'bos' }
  | { t: 'spawn' | 'spit' | 'leap' | 'land' | 'dash' | 'swing' | 'shift' | 'boom'; x: number; y: number; z: number; r?: number }
  | { t: 'jump' | 'roll' | 'evade' | 'swipe'; x: number; y: number; z: number }
  | { t: 'touchdown'; x: number; y: number; z: number; v: number }
  | { t: 'parry'; x: number; y: number; z: number }
  | { t: 'hurt'; hearts: number }
  | { t: 'dry' } | { t: 'refill' }
  | { t: 'mix'; pig: Pig; mixed: boolean }
  | { t: 'weapon'; weapon: number }
  | { t: 'areaEnter' | 'areaDone'; area: number }
  | { t: 'bossIn' | 'bossPhase' | 'bossDown'; x: number; y: number; z: number; pig: Pig }
  | { t: 'tutor'; step: number }
  | { t: 'win' } | { t: 'lose' };

/** `jump`, `dodge` and `melee` are true only on the step the key goes down; `run` while it is held. */
export interface SimInput { mx: number; mz: number; yaw: number; pitch: number; fire: boolean; run?: boolean; jump?: boolean; dodge?: boolean; melee?: boolean }
export interface Player extends Body {
  yaw: number; inv: number; moving: number; kx: number; kz: number;
  /** Sprinting right now. */
  run: boolean;
  /** Seconds left of the roll and its direction in the world. */
  roll: number; rollWait: number; rx: number; rz: number;
  /** Late (just walked off an edge) and early (not landed yet) jump presses both count. */
  coyote: number; early: number;
  /** Seconds left of the brush swing, and until it lands; negative when it already has. */
  swipe: number; swipeWait: number; swipeHit: number;
  /** Visual height still to catch up after a step, so stairs do not jolt the camera. */
  lift: number;
}
export interface SimOpts { seed: number; weapons: number; assist: boolean; autofire: boolean; slowmix: boolean; touch: boolean; /** Title backdrop: the player acts, but nothing spawns. */ demo?: boolean }
export interface Aim { x: number; y: number; z: number; target: Target | null; match: boolean; dYaw: number; dPitch: number }
export interface Cam { x: number; y: number; z: number; px: number; py: number; pz: number; fx: number; fy: number; fz: number; dist: number }

export class Sim {
  readonly def: LevelDef;
  readonly layout: Layout;
  readonly paint: PaintField;
  readonly rng: Rng;
  opts: SimOpts;
  readonly mixer = new Mixer();
  readonly player: Player;
  time = 0;
  state: 'play' | 'won' | 'lost' = 'play';
  hearts = MAX_HEARTS;
  tanks: [number, number, number] = [TANK, TANK, TANK];
  weapon = 0;
  area = 0;
  areaDone: boolean[];
  enemies: Enemy[] = [];
  boss: Boss | null = null;
  shots: Shot[] = [];
  ash: Ash[] = [];
  marks: Mark[] = [];
  events: SimEvent[] = [];
  tutorial: Tutorial | null = null;
  aim: Aim = { x: 0, y: 0, z: 0, target: null, match: false, dYaw: 0, dPitch: 0 };
  cam: Cam = { x: 0, y: 0, z: 0, px: 0, py: 0, pz: 0, fx: 0, fy: 0, fz: -1, dist: 4 };
  /** Boxes near the current area, gates included. */
  near: Box[] = [];
  flow: FlowField;
  refilling = false;
  stats = { wrong: 0, deaths: 0, shots: 0, melted: 0 };
  private drips: Drip[] = [];
  private nextId = 1;
  private cool = 0;
  private sinceShot = 9;
  private dryCool = 0;
  private aimHold = 0;
  private wave = 0;
  private pending: { kind: EnemyKind; pig: Pig }[] = [];
  private spawnT = 1;
  private endT = -1;

  constructor(def: LevelDef, opts: Partial<SimOpts> = {}) {
    this.def = def;
    this.opts = { seed: 1, weapons: 1, assist: true, autofire: false, slowmix: false, touch: false, ...opts };
    this.rng = makeRng(this.opts.seed * 31 + def.id);
    this.layout = buildLayout(def);
    this.paint = new PaintField(this.layout);
    this.areaDone = def.areas.map(() => false);
    const a0 = this.layout.areas[0]!, e = { ...a0.start, yaw: a0.entrance.yaw };
    this.player = { x: e.x, y: 0, z: e.z, vx: 0, vy: 0, vz: 0, r: 0.42, h: 1.7, grounded: true, yaw: e.yaw, inv: 0, moving: 0, kx: 0, kz: 0, run: false, roll: 0, rollWait: 0, rx: 0, rz: -1, coyote: 0, early: 0, swipe: 0, swipeWait: 0, swipeHit: -1, lift: 0 };
    this.flow = new FlowField(this.layout, this.layout.areas[0]!);
    if (def.id === 0) this.tutorial = new Tutorial(this);
    this.enterArea(0);
  }

  // ---------------------------------------------------------------- input
  press(base: Base): void {
    const before = this.mixer.color;
    const pig = this.mixer.press(base, this.time);
    if (pig !== before || isMix(pig)) this.emit({ t: 'mix', pig, mixed: isMix(pig) });
  }
  release(base: Base): void { this.mixer.release(base); }
  releaseAll(): void { this.mixer.releaseAll(); }
  setWeapon(i: number): void {
    if (i < 0 || i >= this.opts.weapons || i === this.weapon) return;
    this.weapon = i; this.cool = Math.max(this.cool, 0.2);
    this.emit({ t: 'weapon', weapon: i });
  }
  cycleWeapon(d: number): void { const n = this.opts.weapons; this.setWeapon((this.weapon + d + n) % n); }

  emit(e: SimEvent): void { this.events.push(e); }
  info(): AreaInfo { return this.layout.areas[this.area]!; }
  coverage(): number { return this.paint.coverage(this.area); }

  // ---------------------------------------------------------------- main step
  step(dt: number, input: SimInput): void {
    for (const e of this.enemies) { e.px = e.x; e.py = e.y; e.pz = e.z; }
    if (this.boss) { const b = this.boss; b.px = b.x; b.py = b.y; b.pz = b.z; }
    if (this.state !== 'play') { this.stepDrips(dt); return; }
    this.time += dt;
    this.player.yaw = input.yaw;
    this.movePlayer(dt, input);
    this.updateCamera(input);
    this.updateAim(dt);
    this.stepWeapon(dt, input);
    this.stepShots(dt);
    this.stepDrips(dt);
    // fallback from the PRD's risk table: the world slows down while the mixing window is open
    const slow = this.opts.slowmix && this.mixer.openness(this.time) > 0 ? 0.35 : 1;
    const wdt = dt * slow;
    for (const e of this.enemies) stepEnemy(this, e, wdt);
    this.enemies = this.enemies.filter(e => !e.dead);
    this.boss?.step(wdt);
    this.stepAsh(wdt);
    this.stepMarks(wdt);
    if (this.tutorial) this.tutorial.step(dt);
    else if (!this.opts.demo) this.stepArea(dt);
    this.stepEnd(dt);
  }

  private movePlayer(dt: number, inp: SimInput): void {
    const p = this.player;
    const l = Math.hypot(inp.mx, inp.mz), k = l > 1 ? 1 / l : 1;
    const s = Math.sin(inp.yaw), c = Math.cos(inp.yaw);
    const mx = inp.mx * k, mz = inp.mz * k; // mx: right, mz: forward
    const len = Math.min(1, l);
    p.rollWait -= dt; p.coyote -= dt; p.early -= dt;
    if (inp.jump) p.early = 0.12;
    if (inp.dodge && p.rollWait <= 0 && p.roll <= 0 && (p.grounded || p.coyote > 0)) {
      // without a direction the roll goes backwards, away from what the player is looking at
      const ax = l > 0.2 ? mx / len : 0, az = l > 0.2 ? mz / len : -1;
      p.rx = ax * c - az * s; p.rz = -ax * s - az * c;
      p.roll = ROLL_T; p.rollWait = ROLL_WAIT;
      this.emit({ t: 'roll', x: p.x, y: p.y, z: p.z });
    }
    p.run = !!inp.run && !inp.fire && mz > 0.5 * len && len > 0.6 && this.sinceShot > 0.2 && p.swipe <= 0;
    const v = p.run ? RUN_SPEED : PLAYER_SPEED;
    const wx = (mx * c - mz * s) * v, wz = (-mx * s - mz * c) * v;
    if (p.roll > 0) {
      const q = ROLL_V * (0.45 + 0.55 * (p.roll / ROLL_T));
      p.vx = p.rx * q; p.vz = p.rz * q;
      p.roll = Math.max(0, p.roll - dt);
    } else {
      const a = 1 - Math.exp(-(p.grounded ? 14 : 6) * dt);
      p.vx += (wx + p.kx - p.vx) * a; p.vz += (wz + p.kz - p.vz) * a;
    }
    const kd = Math.exp(-6 * dt);
    p.kx *= kd; p.kz *= kd;
    p.moving = Math.hypot(p.vx, p.vz);
    if (p.early > 0 && p.coyote > 0 && p.roll <= 0) {
      p.vy = JUMP_V; p.grounded = false; p.early = p.coyote = 0;
      this.emit({ t: 'jump', x: p.x, y: p.y, z: p.z });
    }
    const air = !p.grounded, y0 = p.y, fall = p.vy;
    moveBody(this.near, p, dt, CLIMB);
    if (p.grounded) {
      p.coyote = 0.1;
      const up = p.y - y0;
      if (air) { if (fall < -2.5) this.emit({ t: 'touchdown', x: p.x, y: p.y, z: p.z, v: -fall }); if (up > 0.05) p.lift -= up; }
      else if (Math.abs(up) > 0.05) p.lift = Math.max(-1, Math.min(1, p.lift - up));
    }
    p.lift *= Math.exp(-13 * dt);
    p.inv = Math.max(0, p.inv - dt);
    const wet = p.grounded && (this.areaDone[this.area]! || this.paint.isPainted(this.area, p.x, p.y, p.z));
    this.sinceShot += dt;
    const was = this.refilling;
    this.refilling = wet && this.sinceShot > 0.35 && this.tanks.some(t => t < TANK);
    if (this.refilling && !was) this.emit({ t: 'refill' });
    for (let i = 0; i < 3; i++) {
      const t = this.tanks[i]!;
      // a trickle below 12 keeps a dry player in a grey area from being stuck
      this.tanks[i] = Math.min(TANK, t + (this.refilling ? 55 : t < 12 ? 4 : 0) * dt);
    }
    // walking through the open gate starts the next area
    const next = this.layout.areas[this.area + 1];
    if (next && this.areaDone[this.area]) {
      const m = 0.7;
      if (p.x > next.cx0 * CELL + m && p.x < (next.cx1 + 1) * CELL - m && p.z > next.cz0 * CELL + m && p.z < (next.cz1 + 1) * CELL - m) this.enterArea(this.area + 1);
    }
  }

  updateCamera(inp: { yaw: number; pitch: number }): void {
    const p = this.player, c = this.cam;
    const cp = Math.cos(inp.pitch);
    c.fx = -Math.sin(inp.yaw) * cp; c.fy = Math.sin(inp.pitch); c.fz = -Math.cos(inp.yaw) * cp;
    const rx = Math.cos(inp.yaw), rz = -Math.sin(inp.yaw), hy = p.y + p.lift + 1.62;
    const sh = raycast(this.near, p.x, hy, p.z, rx, 0, rz, 0.85);
    const off = sh ? Math.max(0, sh.t - 0.25) : 0.6;
    c.px = p.x + rx * off; c.py = hy; c.pz = p.z + rz * off;
    const want = 4.1;
    const back = raycast(this.near, c.px, c.py, c.pz, -c.fx, -c.fy, -c.fz, want + 0.3);
    c.dist = back ? Math.max(0.6, back.t - 0.3) : want;
    c.x = c.px - c.fx * c.dist; c.y = c.py - c.fy * c.dist; c.z = c.pz - c.fz * c.dist;
  }

  /** Everything the player can hit right now. */
  targets(): Target[] {
    const out: Target[] = [];
    for (const e of this.enemies) if (e.born <= 0) out.push({ x: e.x, y: e.y + e.h * 0.5, z: e.z, r: e.hitR, pig: e.pig, vx: e.vx, vz: e.vz, hidden: false, ref: e, part: 0 });
    if (this.boss) out.push(...this.boss.targets());
    return out;
  }

  visible(x: number, y: number, z: number, tx: number, ty: number, tz: number): boolean {
    const dx = tx - x, dy = ty - y, dz = tz - z, d = Math.hypot(dx, dy, dz) || 1;
    return !raycast(this.near, x, y, z, dx / d, dy / d, dz / d, d - 0.05);
  }

  private updateAim(dt: number): void {
    const c = this.cam, a = this.aim;
    const hit = raycast(this.near, c.px, c.py, c.pz, c.fx, c.fy, c.fz, 60);
    const reach = hit ? hit.t : 60;
    a.x = c.px + c.fx * reach; a.y = c.py + c.fy * reach; a.z = c.pz + c.fz * reach;
    const prev = a.target?.ref;
    a.target = null; a.match = false; a.dYaw = 0; a.dPitch = 0;
    const cone = this.opts.assist ? (this.opts.touch ? 0.12 : 0.05) : 0;
    let best = Infinity;
    for (const t of this.targets()) {
      const dx = t.x - c.px, dy = t.y - c.py, dz = t.z - c.pz;
      const along = dx * c.fx + dy * c.fy + dz * c.fz;
      if (along < 0.4 || along > 45) continue;
      const perp = Math.sqrt(Math.max(0, dx * dx + dy * dy + dz * dz - along * along));
      const score = (perp - t.r) / along;
      if (score > cone || score >= best) continue;
      if (perp < t.r ? along - t.r > reach : !this.visible(c.px, c.py, c.pz, t.x, t.y, t.z)) continue;
      best = score;
      a.target = t;
      if (perp < t.r * 0.8 || !this.opts.assist) { a.x = c.px + c.fx * along; a.y = c.py + c.fy * along; a.z = c.pz + c.fz * along; }
      else {
        const lead = along / 42;
        a.x = t.x + t.vx * lead; a.y = t.y; a.z = t.z + t.vz * lead;
      }
      const yaw = Math.atan2(-dx, -dz), pitch = Math.atan2(dy, Math.hypot(dx, dz));
      const cy = Math.atan2(-c.fx, -c.fz);
      a.dYaw = Math.atan2(Math.sin(yaw - cy), Math.cos(yaw - cy));
      a.dPitch = pitch - Math.asin(c.fy);
    }
    if (a.target) a.match = !a.target.hidden && a.target.pig === this.mixer.color && a.target.ref.rage <= 0;
    this.aimHold = a.target && a.target.ref === prev ? this.aimHold + dt : 0;
  }

  // ---------------------------------------------------------------- weapons
  private stepWeapon(dt: number, inp: SimInput): void {
    this.cool -= dt; this.dryCool -= dt;
    this.stepSwipe(dt, !!inp.melee);
    const p = this.player;
    if (p.roll > 0 || p.swipe > SWIPE_T - 0.26) return;
    const w = WEAPONS[this.weapon]!;
    // auto-fire only pulls the trigger on a matching colour: reading an enemy must not anger it
    const inReach = this.weapon !== 1 || Math.hypot(this.aim.x - this.player.x, this.aim.z - this.player.z) < 7;
    const auto = this.opts.autofire && this.aim.match && inReach && this.aimHold > 0.1 && !p.run;
    if (!(inp.fire || auto) || this.cool > 0) return;
    const pig = this.mixer.color, parts = recipe(pig), cost = w.cost / parts.length;
    const idx = parts.map(b => (b === 1 ? 0 : b === 2 ? 1 : 2));
    if (idx.some(i => this.tanks[i]! < cost)) {
      this.sinceShot = 0.36; // an empty gun does not delay the refill
      if (p.swipeWait <= 0 && this.inSwipe().length) { this.stepSwipe(0, true); return; }
      if (this.dryCool <= 0) { this.dryCool = 0.6; this.emit({ t: 'dry' }); }
      return;
    }
    for (const i of idx) this.tanks[i]! -= cost;
    this.cool = w.every; this.sinceShot = 0; this.stats.shots++;
    const s = Math.sin(p.yaw), c = Math.cos(p.yaw);
    const mx = p.x + 0.34 * c - 0.62 * s, my = p.y + 1.18, mz = p.z - 0.34 * s - 0.62 * c;
    let dx = this.aim.x - mx, dy = this.aim.y - my, dz = this.aim.z - mz;
    const d = Math.hypot(dx, dy, dz);
    if (d < 1.2 || dx * this.cam.fx + dy * this.cam.fy + dz * this.cam.fz < 0) { dx = this.cam.fx; dy = this.cam.fy; dz = this.cam.fz; }
    else { dx /= d; dy /= d; dz /= d; }
    if (this.weapon === 0) this.shots.push({ kind: 0, x: mx, y: my, z: mz, vx: dx * 42, vy: dy * 42, vz: dz * 42, life: 0.9, pig, g: 2 });
    else if (this.weapon === 1) {
      for (let i = 0; i < 2; i++) {
        const j = (): number => (this.rng() - 0.5) * 0.34, v = 13 + this.rng() * 5;
        this.shots.push({ kind: 1, x: mx, y: my, z: mz, vx: (dx + j()) * v, vy: (dy + j() * 0.7) * v + 0.6, vz: (dz + j()) * v, life: 0.55, pig, g: 13 });
      }
    } else {
      const range = Math.min(d, 20), g = 18, T = Math.max(0.35, Math.min(1.15, range / 16));
      const k = range / Math.max(d, 0.01);
      const tx = d < 1.2 ? dx * 6 : (this.aim.x - mx) * k, ty = d < 1.2 ? 0 : (this.aim.y - my) * k, tz = d < 1.2 ? dz * 6 : (this.aim.z - mz) * k;
      this.shots.push({ kind: 2, x: mx, y: my, z: mz, vx: tx / T, vy: ty / T + 0.5 * g * T, vz: tz / T, life: 3, pig, g });
    }
    this.emit({ t: 'shoot', weapon: this.weapon, pig, x: mx, y: my, z: mz });
  }

  /** Targets in front of the player and within a brush's length. */
  private inSwipe(): Target[] {
    const p = this.player, fx = -Math.sin(p.yaw), fz = -Math.cos(p.yaw);
    return this.targets().filter(t => {
      const dx = t.x - p.x, dz = t.z - p.z, d = Math.hypot(dx, dz) || 1;
      return !t.hidden && d - t.r < SWIPE_REACH && (dx * fx + dz * fz) / d > 0.3 && t.y - t.r < p.y + 2 && t.y + t.r > p.y;
    });
  }

  /** A short swing with the loaded colour: works on an empty tank, interrupts light enemies, and bats ash balls away. */
  private stepSwipe(dt: number, start: boolean): void {
    const p = this.player;
    p.swipeWait -= dt; p.swipe = Math.max(0, p.swipe - dt);
    if (start && p.swipeWait <= 0 && p.roll <= 0) {
      p.swipe = SWIPE_T; p.swipeWait = SWIPE_WAIT; p.swipeHit = SWIPE_HIT;
      this.emit({ t: 'swipe', x: p.x, y: p.y, z: p.z });
    }
    if (p.swipeHit <= 0) return;
    p.swipeHit -= dt;
    const fx = -Math.sin(p.yaw), fz = -Math.cos(p.yaw);
    const pig = this.mixer.color;
    // ash is batted away during the whole swing, bodies are hit once
    this.ash = this.ash.filter(a => {
      const dx = a.x - p.x, dz = a.z - p.z, d = Math.hypot(dx, dz) || 1;
      if (d > 2.4 || (d > 0.8 && (dx * fx + dz * fz) / d < 0.1)) return true;
      this.emit({ t: 'parry', x: a.x, y: a.y, z: a.z });
      return false;
    });
    if (p.swipeHit > 0) return;
    for (const t of this.inSwipe()) {
      const e = t.ref;
      this.hitTarget(t, pig, 1, t.x - fx * t.r * 0.7, t.y, t.z - fz * t.r * 0.7);
      if (e instanceof Boss || e.dead || e.rage > 0) continue;
      e.vx += fx * 7; e.vz += fz * 7;
      if (e.state === 'wind' && e.kind !== 'tameng') { e.state = 'rest'; e.st = 0.35; }
    }
    const x = p.x + fx * 1.25, z = p.z + fz * 1.25;
    if (this.visible(p.x, p.y + 0.6, p.z, x, p.y + 0.6, z)) this.floorSplat(x, p.y + 0.2, z, 0.75, pig);
  }

  private stepShots(dt: number): void {
    const targets = this.targets();
    const keep: Shot[] = [];
    for (const s of this.shots) {
      const ox = s.x, oy = s.y, oz = s.z;
      s.vy -= s.g * dt;
      const dx = s.vx * dt, dy = s.vy * dt, dz = s.vz * dt, len = Math.hypot(dx, dy, dz) || 1e-6;
      const ux = dx / len, uy = dy / len, uz = dz / len;
      const wall = raycast(this.near, ox, oy, oz, ux, uy, uz, len);
      let stop = wall ? wall.t : len, target: Target | null = null;
      for (const t of targets) {
        const ex = t.x - ox, ey = t.y - oy, ez = t.z - oz, along = Math.max(0, Math.min(stop, ex * ux + ey * uy + ez * uz));
        const px = ex - ux * along, py = ey - uy * along, pz = ez - uz * along;
        const r = t.r + (s.kind === 0 ? 0.12 : 0.25);
        if (px * px + py * py + pz * pz < r * r) { stop = along; target = t; }
      }
      s.x = ox + ux * stop; s.y = oy + uy * stop; s.z = oz + uz * stop;
      s.life -= dt;
      if (s.kind === 2) {
        if (target || wall || s.life <= 0) this.burst(s, wall);
        else keep.push(s);
        continue;
      }
      const w = WEAPONS[s.kind]!;
      if (target) {
        this.hitTarget(target, s.pig, w.dmg, s.x, s.y, s.z);
        if (s.kind === 1) this.floorSplat(s.x, s.y, s.z, 0.7, s.pig);
      } else if (wall) {
        this.splatAt(s.x, s.y, s.z, wall.nx, wall.ny, wall.nz, w.splat, s.pig);
      } else if (s.life <= 0) {
        if (s.kind === 1) this.floorSplat(s.x, s.y, s.z, 0.8, s.pig);
      } else keep.push(s);
    }
    this.shots = keep;
  }

  private splatAt(x: number, y: number, z: number, nx: number, ny: number, nz: number, r: number, pig: Pig): void {
    const a = this.areaAt(x + nx * 0.2, z + nz * 0.2);
    this.paint.splat(a, x, y, z, r, pig);
    const n = r > 2 ? 7 : 3;
    for (let i = 0; i < n; i++) {
      const th = this.rng() * 6.283, d = r * (1 + this.rng() * 0.5), q = 0.12 + this.rng() * 0.16 * Math.min(2, r);
      // satellite droplets stay in the plane of the surface
      const u = Math.cos(th) * d, v = Math.sin(th) * d;
      if (ny > 0.5) this.paint.splat(a, x + u, y, z + v, q, pig);
      else this.paint.splat(a, x + (nx ? 0 : u), Math.max(0.1, y + v), z + (nx ? u : 0), q, pig);
    }
    if (ny < 0.5 && ny > -0.5 && y > 0.6) for (let i = 0; i < 2; i++) {
      const o = (this.rng() - 0.5) * r;
      this.drips.push({ area: a, x: x + (nx ? 0 : o), y: y - r * 0.5, z: z + (nx ? o : 0), end: Math.max(0.05, y - r * 0.8 - 0.4 - this.rng() * 1.2), next: 0, r: 0.1 + this.rng() * 0.06, pig });
    }
    this.emit({ t: 'impact', x, y, z, nx, ny, nz, pig, r });
  }

  private floorSplat(x: number, y: number, z: number, r: number, pig: Pig): void {
    const g = groundAt(this.near, x, z, 0, y);
    if (y - g > 3) return;
    this.paint.splat(this.areaAt(x, z), x, g, z, r, pig);
    this.emit({ t: 'impact', x, y: g, z, nx: 0, ny: 1, nz: 0, pig, r });
  }

  private burst(s: Shot, wall: { nx: number; ny: number; nz: number } | null): void {
    const w = WEAPONS[2]!;
    const g = groundAt(this.near, s.x, s.z, 0, s.y + 0.1);
    if (wall) this.splatAt(s.x, s.y, s.z, wall.nx, wall.ny, wall.nz, w.splat, s.pig);
    if (!wall || wall.ny < 0.5) { if (s.y - g < 3) this.splatAt(s.x, g, s.z, 0, 1, 0, w.splat, s.pig); }
    for (const t of this.targets()) {
      const d = Math.hypot(t.x - s.x, t.y - s.y, t.z - s.z);
      if (d < w.splat + t.r) this.hitTarget(t, s.pig, w.dmg, t.x, t.y, t.z);
    }
    this.emit({ t: 'boom', x: s.x, y: s.y, z: s.z, r: w.splat });
  }

  /** The heart of the game: matching paint fills the target, anything else makes it immune and faster for 3 s. */
  hitTarget(t: Target, pig: Pig, dmg: number, x: number, y: number, z: number): void {
    const ref = t.ref;
    if (ref instanceof Boss) { ref.hit(t.part, pig, dmg, x, y, z); return; }
    if (ref.dead) return;
    if (ref.rage > 0) { ref.guard = 0.3; this.emit({ t: 'blocked', x, y, z }); return; }
    if (pig !== ref.pig) { this.wrong(ref, pig, ref.pig, x, y, z); return; }
    ref.fill += dmg / ENEMY_HP; ref.flash = 0.12;
    this.emit({ t: 'match', x, y, z, pig, fill: ref.fill });
    if (ref.fill >= 0.999) this.melt(ref);
  }

  wrong(ref: { rage: number }, pig: Pig, want: Pig, x: number, y: number, z: number): void {
    ref.rage = RAGE_TIME;
    this.stats.wrong++;
    this.emit({ t: 'wrong', x, y, z, pig, want });
  }

  melt(e: Enemy, puddle = PUDDLE): void {
    e.dead = true;
    this.stats.melted++;
    const g = groundAt(this.near, e.x, e.z, 0, e.y + 0.2);
    this.splatAt(e.x, g, e.z, 0, 1, 0, e.kind === 'papan' ? 2 : puddle, e.pig);
    this.emit({ t: 'melt', x: e.x, y: g, z: e.z, pig: e.pig, kind: e.kind });
  }

  areaAt(x: number, z: number): number {
    const inside = (a: AreaInfo, m: number): boolean => x > a.cx0 * CELL - m && x < (a.cx1 + 1) * CELL + m && z > a.cz0 * CELL - m && z < (a.cz1 + 1) * CELL + m;
    if (inside(this.info(), 0.01)) return this.area;
    const f = this.layout.areas.find(a => inside(a, 0.01));
    return f ? f.index : this.area;
  }

  private stepDrips(dt: number): void {
    for (const d of this.drips) {
      d.y -= 0.9 * dt; d.next -= 0.9 * dt;
      if (d.next <= 0) { d.next = d.r * 0.9; this.paint.splat(d.area, d.x, d.y, d.z, d.r, d.pig); }
    }
    this.drips = this.drips.filter(d => d.y > d.end);
  }

  // ---------------------------------------------------------------- hazards
  hurt(fromX: number, fromZ: number): void {
    const p = this.player;
    if (p.inv > 0 || this.state !== 'play') return;
    if (p.roll > 0.05) { p.inv = p.roll; this.emit({ t: 'evade', x: p.x, y: p.y, z: p.z }); return; }
    if (this.tutorial) { p.inv = 1; return; }
    this.hearts--;
    p.inv = 1.7;
    const dx = p.x - fromX, dz = p.z - fromZ, d = Math.hypot(dx, dz) || 1;
    p.kx = (dx / d) * 9; p.kz = (dz / d) * 9;
    this.emit({ t: 'hurt', hearts: this.hearts });
    if (this.hearts <= 0) { this.state = 'lost'; this.stats.deaths++; this.emit({ t: 'lose' }); }
  }

  private stepAsh(dt: number): void {
    const p = this.player;
    this.ash = this.ash.filter(a => {
      const l = Math.hypot(a.vx, a.vy, a.vz) || 1e-6;
      if (raycast(this.near, a.x, a.y, a.z, a.vx / l, a.vy / l, a.vz / l, l * dt)) { this.emit({ t: 'boom', x: a.x, y: a.y, z: a.z, r: 0.4 }); return false; }
      a.x += a.vx * dt; a.y += a.vy * dt; a.z += a.vz * dt; a.life -= dt;
      const dy = Math.max(p.y - a.y, 0, a.y - (p.y + p.h));
      if (Math.hypot(a.x - p.x, dy, a.z - p.z) < a.r + p.r) { this.hurt(a.x, a.z); return p.roll > 0 && a.life > 0; }
      return a.life > 0;
    });
  }

  private stepMarks(dt: number): void {
    const p = this.player;
    for (const m of this.marks) {
      m.t += dt;
      if (m.t < m.delay) continue;
      m.done = true;
      // a shock wave runs along the floor, so jumping over it is a way out; a falling rock is not
      if (Math.hypot(p.x - m.x, p.z - m.z) < m.r + p.r * 0.5 && p.y - m.y < (m.fall ? 1.5 : 0.45) && m.y - p.y < 1.5) this.hurt(m.x, m.z);
      this.emit({ t: m.fall ? 'boom' : 'land', x: m.x, y: m.y, z: m.z, r: m.r });
    }
    this.marks = this.marks.filter(m => !m.done);
  }

  // ---------------------------------------------------------------- areas and waves
  private enterArea(i: number): void {
    this.area = i;
    const a = this.info();
    if (i > 0) this.layout.gates[i - 1]!.solid = true;
    const m = 6;
    this.near = [...this.layout.boxes, ...this.layout.gates].filter(b =>
      b.x1 > a.cx0 * CELL - m && b.x0 < (a.cx1 + 1) * CELL + m && b.z1 > a.cz0 * CELL - m && b.z0 < (a.cz1 + 1) * CELL + m);
    this.flow = new FlowField(this.layout, a);
    this.wave = 0; this.pending = []; this.spawnT = 1.1;
    this.enemies = []; this.ash = []; this.marks = []; this.shots = [];
    this.boss = null;
    if (a.def.boss) this.boss = new Boss(this, a.def.boss, a);
    this.emit({ t: 'areaEnter', area: i });
    if (this.boss) this.emit({ t: 'bossIn', x: this.boss.x, y: 0, z: this.boss.z, pig: this.boss.core });
  }

  /** Restart the current area after losing. Paint stays: it lasts until the level ends. */
  retry(): void {
    if (this.state !== 'lost') return;
    this.state = 'play';
    this.hearts = MAX_HEARTS;
    this.tanks = [TANK, TANK, TANK];
    const e = { ...this.info().start, yaw: this.info().entrance.yaw }, p = this.player;
    p.x = e.x; p.y = 0; p.z = e.z; p.vx = p.vy = p.vz = p.kx = p.kz = 0; p.inv = 1.5; p.yaw = e.yaw;
    p.roll = p.rollWait = p.swipe = p.swipeWait = p.early = p.coyote = p.lift = 0; p.swipeHit = -1; p.grounded = true; p.run = false;
    this.cool = 0; this.mixer.releaseAll();
    this.enterArea(this.area);
  }

  randomPig(kind: EnemyKind): Pig {
    const pool = ALL_PIGS.filter(p => this.def.colors.includes(p) && (kind !== 'tameng' || isMix(p)));
    const used = this.enemies.map(e => e.pig);
    const fresh = pool.filter(p => !used.includes(p));
    const from = fresh.length ? fresh : pool;
    return from[Math.floor(this.rng() * from.length)]!;
  }

  spawn(kind: EnemyKind, pig: Pig, at?: { x: number; z: number }): Enemy {
    const a = this.info(), p = this.player;
    let s = at;
    if (!s) {
      const free = a.spawns.filter(q => Math.hypot(q.x - p.x, q.z - p.z) > 6 && !this.enemies.some(e => Math.hypot(e.x - q.x, e.z - q.z) < 1.5));
      const from = free.length ? free : a.spawns;
      s = from[Math.floor(this.rng() * from.length)]!;
    }
    const e = makeEnemy(this.nextId++, kind, pig, s.x, s.z, this.rng);
    e.yaw = Math.atan2(-(p.x - e.x), -(p.z - e.z));
    this.enemies.push(e);
    this.emit({ t: 'spawn', x: e.x, y: e.y, z: e.z });
    return e;
  }

  private stepArea(dt: number): void {
    const a = this.info();
    this.flow.target(this.player.x, this.player.z);
    if (this.areaDone[this.area] || this.boss) return;
    if (this.coverage() >= GOAL) { this.finishArea(); return; }
    this.spawnT -= dt;
    if (this.spawnT > 0) return;
    const alive = this.enemies.length;
    if (this.pending.length) {
      if (alive >= MAX_ALIVE) return;
      const n = this.pending.shift()!;
      this.spawn(n.kind, n.pig);
      this.spawnT = 0.8;
    } else if (this.wave < a.def.waves.length) {
      if (alive > 1) return;
      this.pending = this.parseWave(a.def.waves[this.wave++]!);
      this.spawnT = this.wave === 1 ? 0.2 : 1.2;
    } else if (alive < 2) {
      // scripted waves are over but the area is still grey: a trickle keeps the level winnable
      this.spawn('kelabu', this.randomPig('kelabu'));
      this.spawnT = 4.5;
    }
  }

  private parseWave(w: string): { kind: EnemyKind; pig: Pig }[] {
    const K: Record<string, EnemyKind> = { K: 'kelabu', P: 'pelompat', T: 'tameng', B: 'bunglon' };
    return w.trim().split(/\s+/).map(tok => {
      const kind = K[tok[0]!];
      if (!kind) throw new Error(`Gelombang tidak dikenal: ${tok}`);
      return { kind, pig: pigFromLetter(tok[1]!) ?? this.randomPig(kind) };
    });
  }

  finishArea(): void {
    if (this.areaDone[this.area]) return;
    this.areaDone[this.area] = true;
    for (const e of this.enemies) if (!e.dead) this.melt(e);
    this.enemies = [];
    this.ash = []; this.marks = []; this.pending = [];
    this.tanks = [TANK, TANK, TANK];
    this.hearts = MAX_HEARTS;
    this.emit({ t: 'areaDone', area: this.area });
    if (this.area < this.layout.areas.length - 1) this.layout.gates[this.area]!.solid = false;
    else this.endT = 2.6;
  }

  private stepEnd(dt: number): void {
    if (this.endT < 0) return;
    this.endT -= dt;
    if (this.endT < 0) { this.state = 'won'; this.emit({ t: 'win' }); }
  }
}
