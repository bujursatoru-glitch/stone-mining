import * as THREE from 'three';
import type { Boss } from '../sim/boss.ts';
import type { Enemy } from '../sim/enemies.ts';
import type { EnemyKind } from '../sim/level.ts';
import { Gait, type Foot, type GaitSpec, type Ground } from './anim/gait.ts';
import { Blink, clamp, damp, hump, outBack, outCubic, smooth, Spring, wrap } from './anim/motion.ts';
import type { Rig } from './kit.ts';

type Bones = Record<string, THREE.Bone>;
const TAU = Math.PI * 2;

/** What every creature needs: speed as it really moved, springs for loose parts, eyelids, and a squash that settles late. */
class Mover {
  readonly rig: Rig;
  readonly P: Bones;
  readonly blink = new Blink();
  readonly squash = new Spring(16, 0.42);
  readonly loose = new Spring(12, 0.25);
  readonly looseZ = new Spring(12, 0.25);
  readonly flinch = new Spring(20, 0.4);
  t = Math.random() * 9;
  vx = 0; vz = 0; speed = 0; turn = 0;
  fwd = 0; side = 0;
  private lx = 0; private lz = 0; private yaw = 0; private fresh = true;
  constructor(r: Rig) { this.rig = r; this.P = r.parts; }
  move(dt: number, x: number, z: number, yaw: number): void {
    this.t += dt;
    if (this.fresh) { this.lx = x; this.lz = z; this.yaw = yaw; this.fresh = false; }
    const ox = this.vx, oz = this.vz;
    this.vx = damp(this.vx, (x - this.lx) / dt, 18, dt); this.vz = damp(this.vz, (z - this.lz) / dt, 18, dt);
    this.turn = damp(this.turn, wrap(yaw - this.yaw) / dt, 12, dt);
    this.lx = x; this.lz = z; this.yaw = yaw; this.speed = Math.hypot(this.vx, this.vz);
    const c = Math.cos(yaw), s = Math.sin(yaw);
    this.side = this.vx * c - this.vz * s; this.fwd = -(this.vx * s + this.vz * c);
    const az = clamp(((this.vx - ox) * s + (this.vz - oz) * c) / dt, -50, 50);
    this.loose.step(clamp(-this.fwd * 0.05 + az * 0.012, -0.7, 0.7), dt);
    this.looseZ.step(clamp(-this.side * 0.05 - this.turn * 0.05, -0.5, 0.5), dt);
    this.squash.step(0, dt); this.flinch.step(0, dt);
  }
  lids(dt: number, narrow = 0, ...names: string[]): void {
    const k = Math.max(this.blink.step(dt), narrow);
    for (const n of names) this.P[n]!.scale.y = Math.max(0.001, k);
  }
  /** Put a bone that hangs from the figure itself where its foot is planted in the world. */
  foot(name: string, f: Foot, x: number, y: number, z: number, yaw: number, lift: number): void {
    const b = this.P[name]!, dx = f.x - x, dz = f.z - z, c = Math.cos(yaw), s = Math.sin(yaw);
    b.position.set(dx * c - dz * s, f.y - y + lift, dx * s + dz * c);
    b.rotation.set(f.down ? 0 : (f.p < 0.4 ? -0.5 : 0.3) * hump(f.p), wrap(f.yaw - yaw), 0, 'YXZ');
  }
}

const GAIT: Partial<Record<EnemyKind, GaitSpec>> = {
  kelabu: { homes: [[-0.25, 0], [0.25, 0]], offset: [0, 0.5], reach: 0.2, lift: 0.17, cadence: v => 1.6 + v * 0.45 },
  tameng: { homes: [[-0.27, 0.1], [0.27, 0.1]], offset: [0, 0.5], reach: 0.24, lift: 0.14, cadence: v => 1.1 + v * 0.42 },
  bunglon: { homes: [[-0.3, -0.32], [0.3, -0.32], [-0.3, 0.5], [0.3, 0.5]], offset: [0, 0.5, 0.5, 0], reach: 0.17, lift: 0.13, cadence: v => 1.3 + v * 0.6 },
};

/** Animates one normal enemy from its simulation state. Allocation-free after construction. */
export class EnemyAnim {
  readonly gait: Gait | null;
  private readonly m: Mover;
  private readonly kind: EnemyKind;
  private state = 'move';
  private since = 0;
  private wasFill = 0;
  private guard = 0;
  private wind = 0; private act = 0; private rest = 0;
  private air = false; private landT = 9; private look = 0; private lookT = 0; private eyeA = 0; private eyeB = 0;
  private tail = new Spring(9, 0.3);

  constructor(kind: EnemyKind, r: Rig) {
    this.kind = kind; this.m = new Mover(r);
    this.gait = GAIT[kind] ? new Gait(GAIT[kind]!) : null;
  }

  /** `x, y, z` is the drawn position, between two simulation steps. */
  update(dt: number, e: Enemy, ground: Ground, x = e.x, y = e.y, z = e.z): void {
    const m = this.m, P = m.P, R = m.rig.root, rest = m.rig.rest;
    if (dt <= 0) return;
    m.move(dt, x, z, e.yaw);
    if (e.state !== this.state) { this.state = e.state; this.since = 0; } else this.since += dt;
    if (e.fill > this.wasFill + 1e-3) { m.flinch.kick(3.4); m.squash.kick(-1.9); }
    this.wasFill = e.fill;
    const w = e.state === 'wind' ? 1 : 0, a = e.state === 'act' ? 1 : 0;
    this.wind = damp(this.wind, w, 13, dt); this.act = damp(this.act, a, 26, dt); this.rest = damp(this.rest, e.state === 'rest' ? 1 : 0, 10, dt);
    this.guard = damp(this.guard, e.guard > 0 || e.rage > 0 ? 1 : 0, e.guard > 0 ? 26 : 6, dt);
    const mad = e.rage > 0 ? 1 : 0, shiver = this.wind * Math.sin(m.t * 46) * 0.02 + mad * Math.sin(m.t * 38) * 0.012;
    // out of the ash: stretched tall, then too wide, then settled
    const rise = e.born > 0 ? 1 - e.born / 0.8 : 1, pop = outBack(rise);
    const sq = clamp(m.squash.x, -0.3, 0.25);
    let sy = Math.max(0.05, pop) * (1 + sq), wide = (0.55 + 0.45 * smooth(rise * 1.6)) * (1 - sq * 0.6), lean = 0;
    R.rotation.set(0, e.yaw, 0, 'YXZ');
    if (this.gait) this.gait.step(dt, x, y, z, e.yaw, m.vx, m.vz, ground);
    const cyc = (this.gait?.phase ?? 0) * TAU, moving = this.gait?.moving ? clamp(m.speed / 1.4, 0, 1) : 0, breath = Math.sin(m.t * 2.6);

    switch (this.kind) {
      case 'kelabu': {
        // wobbles like jelly on two stubby feet, folds back before the lunge
        const bob = Math.cos(cyc * 2) * 0.05 * moving, roll = Math.sin(cyc) * 0.13 * moving;
        lean = clamp(-m.fwd * 0.045, -0.2, 0.2) + this.wind * 0.42 - this.act * 0.55 + this.rest * -0.16 + m.flinch.x * 0.35;
        P.body!.position.y = rest.body!.y + bob - this.wind * 0.08 - this.rest * 0.06;
        P.body!.rotation.set(lean, shiver * 2 - Math.sin(cyc) * 0.09 * moving, roll + m.flinch.x * 0.2);
        P.body!.scale.set(1 - breath * 0.012 + this.wind * 0.08 - this.act * 0.08, 1 + breath * 0.018 - this.wind * 0.14 + this.act * 0.1, 1 - breath * 0.012 + this.wind * 0.08 + this.act * 0.12);
        P.antena!.rotation.set(m.loose.x + this.wind * 0.5 - m.flinch.x * 0.4 + breath * 0.03, 0, m.looseZ.x - roll * 1.6);
        const arm = Math.sin(cyc) * 0.7 * moving;
        P.armL!.rotation.set(-arm - this.wind * 0.9 + this.act * 1.9 + this.rest * -0.25, 0, -0.08 - this.guard * 0.35 - Math.abs(roll) * 0.6);
        P.armR!.rotation.set(arm - this.wind * 0.9 + this.act * 1.9 + this.rest * -0.25, 0, 0.08 + this.guard * 0.35 + Math.abs(roll) * 0.6);
        const open = 1 + this.wind * 1.1 + this.act * 1.8 + this.rest * 0.5 * (1 + Math.sin(m.t * 9)) * 0.5;
        P.mouth!.scale.set(1 + this.act * 0.15, open, 1);
        m.lids(dt, this.rest * 0.55 + this.guard * 0.4 + this.wind * 0.25, 'lidL', 'lidR');
        break;
      }
      case 'pelompat': {
        // spring: coils before the leap, stretches in flight, absorbs the landing
        const air = !!e.jump, k = air ? clamp(e.jump!.t / e.jump!.T, 0, 1) : 0;
        if (this.air && !air) { this.landT = 0; m.squash.kick(-3.2); m.loose.kick(5); }
        this.air = air; this.landT += dt;
        const coil = air ? (k < 0.18 ? 1.5 - k : 1.22 - k * 0.35) : e.born <= 0 && e.cool < 0.32 ? 0.5 + Math.max(0, e.cool) * 0.6 : 0.94 + Math.sin(m.t * 5.4) * 0.05;
        P.spring!.scale.y = damp(P.spring!.scale.y, coil, air ? 34 : 17, dt);
        const s = P.spring!.scale.y;
        P.spring!.scale.x = P.spring!.scale.z = 1.12 - s * 0.12;
        P.body!.position.y = rest.body!.y * s;
        const tuck = air ? Math.cos(k * Math.PI) : 0;
        P.body!.rotation.set(air ? -0.34 * tuck : m.flinch.x * 0.4 + (e.cool < 0.32 ? 0.16 : 0), 0, Math.sin(m.t * 2.7) * 0.05 * (air ? 0 : 1));
        // ears trail the jump: down on the way up, up on the way down
        const ear = air ? 0.75 * tuck : 0.06 * Math.sin(m.t * 5.4 - 1) + m.loose.x * 0.5;
        P.earL!.rotation.set(damp(P.earL!.rotation.x, ear, 14, dt), 0, 0.1 + this.guard * 0.5 + (Math.sin(m.t * 0.9) > 0.94 ? 0.25 : 0));
        P.earR!.rotation.set(damp(P.earR!.rotation.x, ear, 11, dt), 0, -0.1 - this.guard * 0.5);
        m.lids(dt, this.guard * 0.45 + (air ? 0 : e.cool < 0.32 ? 0.3 : 0), 'lidL', 'lidR');
        break;
      }
      case 'tameng': {
        // heavy: slow weight shifts, shoulder drops behind the shield, long recovery
        const bob = Math.cos(cyc * 2) * 0.035 * moving, roll = Math.sin(cyc) * 0.09 * moving, gasp = this.rest * Math.sin(m.t * 8);
        lean = this.wind * 0.3 - this.act * 0.38 + this.rest * -0.22 + m.flinch.x * 0.2;
        P.body!.position.y = rest.body!.y + bob - this.wind * 0.06 - this.act * 0.05;
        P.body!.rotation.set(lean, Math.sin(cyc) * 0.07 * moving + shiver, roll);
        P.body!.scale.set(1 + gasp * 0.03, 1 + breath * 0.012 + gasp * 0.03, 1 + gasp * 0.04);
        this.lookT -= dt; if (this.lookT < 0) { this.lookT = 1 + Math.random() * 2; this.look = (Math.random() - 0.5) * 0.5; }
        P.head!.rotation.set(-lean * 0.8 + this.rest * -0.2 + gasp * 0.05, damp(P.head!.rotation.y, a || w ? 0 : this.look, 6, dt), -roll * 0.8);
        P.head!.position.y = rest.head!.y - this.guard * 0.1 - this.wind * 0.07;
        const s = P.shield!;
        s.position.set(rest.shield!.x + Math.sin(m.t * 60) * 0.015 * (e.guard > 0 ? 1 : 0), rest.shield!.y + bob * 1.4 + this.guard * 0.16 - this.rest * 0.2 - this.act * 0.08, rest.shield!.z + this.wind * 0.3 - this.act * 0.26 - m.flinch.x * 0.1);
        s.rotation.set(this.rest * -0.38 + this.wind * 0.12 + Math.cos(cyc * 2 - 0.6) * 0.03 * moving, 0, -roll * 0.5 + m.looseZ.x * 0.15);
        const pull = this.wind * 0.6 - this.act * 0.35;
        P.armL!.rotation.set(1.05 - pull + this.rest * -0.35, 0, 0.12); P.armR!.rotation.set(1.05 - pull + this.rest * -0.35, 0, -0.12);
        P.lid!.scale.y = Math.max(0.001, Math.max(m.blink.step(dt), this.rest * 0.5));
        break;
      }
      case 'bunglon': {
        // four planted feet, a rocking hesitant body, eyes that look in two directions, a springy tail
        const rock = Math.sin(m.t * 6.5) * 0.05 * (1 - moving * 0.6);
        P.body!.position.set(0, rest.body!.y + Math.cos(cyc * 2) * 0.03 * moving + breath * 0.008, rest.body!.z + rock + this.wind * 0.1);
        P.body!.rotation.set(m.flinch.x * 0.25 + this.wind * 0.12, Math.sin(cyc) * 0.1 * moving, Math.sin(cyc) * 0.05 * moving);
        P.head!.rotation.set(-this.wind * 0.5 + (this.since < 0.24 && e.cool > 2.3 ? -0.25 : 0) + rock * 0.8 + m.flinch.x * 0.4, -Math.sin(cyc) * 0.08 * moving + m.looseZ.x * 0.3, 0);
        const spat = e.cool > 2.3 ? hump((2.6 - e.cool) / 0.3) : 0;
        P.tongue!.scale.set(spat > 0.02 ? 1 : 0.001, spat > 0.02 ? 1 : 0.001, Math.max(0.001, spat));
        this.lookT -= dt;
        if (this.lookT < 0) { this.lookT = 0.5 + Math.random() * 1.3; if (Math.random() < 0.5) this.eyeA = (Math.random() - 0.5) * 1.2; else this.eyeB = (Math.random() - 0.5) * 1.2; }
        const aim = this.wind > 0.3 ? 0 : 1;
        P.eyeL!.rotation.set(damp(P.eyeL!.rotation.x, this.eyeA * aim, 18, dt), damp(P.eyeL!.rotation.y, this.eyeB * 0.6 * aim, 18, dt), 0);
        P.eyeR!.rotation.set(damp(P.eyeR!.rotation.x, this.eyeB * aim, 18, dt), damp(P.eyeR!.rotation.y, this.eyeA * 0.6 * aim, 18, dt), 0);
        const wag = this.tail.step(-this.m.turn * 0.12 + Math.sin(m.t * 1.7) * 0.12, dt);
        P.tail!.rotation.set(this.wind * 0.3 + Math.sin(m.t * 2.2) * 0.07 + m.flinch.x * 0.3, wag, 0);
        P.curl!.rotation.set(this.wind * 0.5 + Math.sin(m.t * 2.2 - 0.9) * 0.12, wag * 0.8, 0);
        m.lids(dt, this.guard * 0.5, 'lidL', 'lidR');
        break;
      }
      case 'papan': {
        // practice target: rocks on its post when hit
        const f = m.flinch.x;
        P.body!.rotation.set(f * 1.4 + Math.sin(m.t * 1.3) * 0.012, 0, f * 0.25);
        sy = 1; wide = 1;
        break;
      }
    }
    if (this.gait) {
      if (this.kind === 'bunglon') { const F = this.gait.feet; m.foot('legFL', F[0]!, x, y, z, e.yaw, 0); m.foot('legFR', F[1]!, x, y, z, e.yaw, 0); m.foot('legBL', F[2]!, x, y, z, e.yaw, 0); m.foot('legBR', F[3]!, x, y, z, e.yaw, 0); }
      else { m.foot('legL', this.gait.feet[0]!, x, y, z, e.yaw, 0); m.foot('legR', this.gait.feet[1]!, x, y, z, e.yaw, 0); }
      // the feet are placed in the world, so the figure as a whole keeps its size once it has risen
      if (rise >= 1) { P.body!.scale.x *= wide; P.body!.scale.z *= wide; P.body!.scale.y *= sy; sy = wide = 1; }
    }
    R.scale.set(wide, sy, wide);
  }
}

const BOSS_GAIT: GaitSpec = { homes: [[-0.8, 0], [0.8, 0]], offset: [0, 0.5], reach: 0.5, lift: 0.4, cadence: v => 0.75 + v * 0.36 };

/** The three bosses: big, slow, readable wind-ups, heavy follow-through. */
export class BossAnim {
  readonly gait: Gait | null;
  private readonly m: Mover;
  private readonly kind: Boss['kind'];
  private wind = 0; private act = 0; private stag = 0; private air = 0;
  private wasFill = 0; private wasY = 0; private atk = 0; private state = ''; private since = 0; private peck = 0;
  private readonly tassel = [0, 1, 2, 3].map(() => new Spring(7, 0.18));
  constructor(kind: Boss['kind'], r: Rig) { this.kind = kind; this.m = new Mover(r); this.gait = kind === 'mandor' ? new Gait(BOSS_GAIT) : null; }

  /** `melt` runs from 0 to 1 while the beaten boss sinks into its own paint. */
  update(dt: number, b: Boss, ground: Ground, x = b.x, y = b.y, z = b.z): void {
    if (dt <= 0) return;
    const m = this.m, P = m.P, R = m.rig.root, rest = m.rig.rest, t = m.t;
    m.move(dt, x, z, b.yaw);
    if (b.state !== this.state) { this.state = b.state; this.since = 0; if (b.state === 'act') this.atk = 1; } else this.since += dt;
    if (b.fill > this.wasFill + 1e-3) { m.flinch.kick(1.5); m.squash.kick(-0.7); }
    this.wasFill = b.fill;
    if (this.wasY > 0.3 && y <= 0.01) m.squash.kick(-3);
    this.wasY = y;
    this.wind = damp(this.wind, b.state === 'wind' ? 1 : 0, 9, dt); this.act = damp(this.act, b.state === 'act' ? 1 : 0, 20, dt);
    this.stag = damp(this.stag, b.state === 'stagger' ? 1 : 0, 7, dt); this.air = damp(this.air, y > 0.15 ? 1 : 0, 16, dt); this.atk = damp(this.atk, 0, 3.2, dt);
    const melt = b.state === 'melt' ? clamp(1 - b.st / 1.6, 0, 1) : 0, charge = b.attack === 'charge' ? this.act : 0, leap = b.attack === 'leap', cast = b.attack === 'charge' || leap ? 0 : this.act;
    const intro = b.state === 'intro' ? Math.max(0, b.st / 1.8) : 0, sq = clamp(m.squash.x, -0.22, 0.16), breath = Math.sin(t * 1.7), dizzy = this.stag * Math.sin(t * 11), moving = clamp(m.speed / 1.4, 0, 1);
    const sink = smooth(melt) * 0.96, shake = this.wind * Math.sin(t * 40) * 0.015 + intro * Math.sin(t * 50) * 0.03;
    R.position.set(x + shake, y - outCubic(intro) * 5, z + shake);
    R.rotation.set(0, b.yaw, dizzy * 0.05, 'YXZ');
    R.scale.set((1 - sq * 0.5) * (1 + sink * 0.9), (1 + sq) * (1 - sink), (1 - sq * 0.5) * (1 + sink * 0.9));
    const shut = melt > 0 ? 1 : this.stag > 0.4 ? 0.6 : b.rage > 0 ? 0.42 : this.wind * 0.3;

    if (this.kind === 'merpati') {
      // walks like a pigeon: the head stays behind in the air, then snaps forward
      const c = (t * (1.3 + m.speed * 0.5)) % 1, jerk = (c < 0.7 ? 0.5 - c / 0.7 : -0.5 + (c - 0.7) / 0.3) * moving, hop = Math.abs(Math.sin(t * 6)) * 0.14 * moving;
      R.position.y += hop * (1 - this.air);
      this.peck -= dt; if (this.peck < -3.5) this.peck = 0.9;
      const pk = this.peck > 0 && !moving && !this.wind && !this.act ? hump(this.peck / 0.9) : 0;
      P.body!.rotation.set(this.wind * (leap ? 0.2 : 0.14) - charge * 0.34 - this.air * 0.24 + breath * 0.015 + m.flinch.x * 0.15, 0, Math.sin(t * 6) * 0.05 * moving);
      P.body!.scale.setScalar(1 + breath * 0.008); P.body!.position.y = rest.body!.y - (this.wind * (leap ? 0.22 : 0.06)) * (1 - this.air);
      P.head!.position.set(0, rest.head!.y, rest.head!.z + jerk * 0.42 + this.wind * 0.2 - charge * 0.25);
      P.head!.rotation.set(-this.wind * 0.35 + cast * -0.25 * Math.sin(Math.min(1, this.since * 4) * Math.PI) + charge * 0.2 - pk * 0.35 + dizzy * 0.2, Math.sin(t * 0.8) * 0.18 * (1 - moving) * (1 - this.wind), Math.sin(t * 1.3) * 0.06 + dizzy * 0.25);
      P.beak!.rotation.x = -(cast * 0.6 + this.wind * 0.12 + this.stag * 0.35 + (b.rage > 0 ? 0.2 + Math.sin(t * 20) * 0.12 : 0));
      const flap = this.air > 0.05 ? Math.sin(t * 24) * 0.95 * this.air + 0.5 * this.air : this.wind * (0.75 + Math.sin(t * 30) * 0.08) + charge * 1.1 + cast * 0.5 + Math.sin(t * 2) * 0.04;
      P.wingL!.rotation.z = -flap; P.wingR!.rotation.z = flap; P.wingL!.rotation.x = P.wingR!.rotation.x = charge * 0.5;
      P.tail!.rotation.x = Math.sin(t * 3) * 0.05 - this.wind * 0.25 + this.air * 0.3 + m.loose.x * 0.3;
    } else if (this.kind === 'lampion') {
      // floats; everything below the roof swings behind the movement
      R.position.y += Math.sin(t * 2) * 0.22 * (1 - melt);
      const spin = cast * (1 - Math.min(1, this.since * 2.6)) * 0;
      P.body!.rotation.set(m.loose.x * 0.35 + this.wind * 0.12 + m.flinch.x * 0.15, spin + Math.sin(t * 0.7) * 0.1, m.looseZ.x * 0.35 + Math.sin(t * 1.6) * 0.05 + dizzy * 0.15);
      const puff = 1 + breath * 0.012 + this.wind * 0.1 - cast * 0.07 * hump(Math.min(1, this.since * 3));
      P.body!.scale.set(puff, 1 + breath * 0.01 - this.wind * 0.07, puff);
      P.roof!.rotation.set(0, Math.sin(t * 0.9) * 0.07, Math.sin(t * 1.6 - 0.5) * 0.05); P.roof!.position.y = rest.roof!.y + this.wind * 0.12 + Math.max(0, cast * 0.28 * hump(Math.min(1, this.since * 2.5))) + Math.abs(m.flinch.x) * 0.2;
      P.mouth!.scale.y = 1 + this.wind * 0.9 + this.atk * 1.9 + this.stag * 0.8;
      for (let i = 0; i < 4; i++) {
        const s = this.tassel[i]!, v = s.step(clamp(-m.fwd * 0.09, -0.5, 0.5) + Math.sin(t * 2.1 + i * 1.6) * 0.1, dt);
        P[`tassel${i}`]!.rotation.set(v, 0, clamp(m.side * 0.07, -0.4, 0.4) + Math.sin(t * 1.8 + i) * 0.08);
      }
      let i = 0;
      for (const x of [-1, 1]) for (const z of [-1, 1]) P[`hook${x}${z}`]!.rotation.set(Math.sin(t * 3 + i++) * 0.35 + m.loose.x, 0, Math.cos(t * 2.6 + i) * 0.3);
    } else {
      // a boiler on legs: real steps, a rattling lid of a hat, hammer fists that swing through
      this.gait!.step(dt, x, y, z, b.yaw, y > 0.1 ? 0 : m.vx, y > 0.1 ? 0 : m.vz, ground);
      const F = this.gait!.feet, cyc = this.gait!.phase * TAU, go = this.gait!.moving ? moving : 0;
      if (y > 0.1) { P.legL!.position.set(-0.7, 0.1, 0.15); P.legR!.position.set(0.7, 0.35, -0.15); P.legL!.rotation.set(0.3, 0, 0); P.legR!.rotation.set(-0.2, 0, 0); this.gait!.reset(); }
      else { m.foot('legL', F[0]!, x, y, z, b.yaw, 0); m.foot('legR', F[1]!, x, y, z, b.yaw, 0); }
      const bob = Math.cos(cyc * 2) * 0.09 * go, hum = Math.sin(t * 27) * 0.008;
      P.body!.position.y = rest.body!.y + bob + hum - this.wind * 0.16;
      P.body!.rotation.set(this.wind * 0.18 - charge * 0.34 - this.act * 0.1 + m.flinch.x * 0.12, Math.sin(cyc) * 0.12 * go, Math.sin(cyc) * 0.07 * go + dizzy * 0.1);
      P.hat!.rotation.set(-m.loose.x * 0.2 + this.wind * 0.12, 0, Math.sin(t * 31) * 0.015 + dizzy * 0.12); P.hat!.position.y = rest.hat!.y + Math.max(0, m.squash.x) * 0.6 + (b.rage > 0 ? Math.abs(Math.sin(t * 24)) * 0.06 : 0);
      const slam = this.atk, raise = this.wind * 2.5, sw = Math.sin(cyc) * 0.75 * go;
      for (const [n, f, s] of [['armL', 'fistL', 1], ['armR', 'fistR', -1]] as const) {
        const x = charge > 0.1 ? 1.25 : raise * (1 - slam) + slam * 0.85 - sw * s + breath * 0.04 + this.stag * 0.5;
        P[n]!.rotation.set(damp(P[n]!.rotation.x, x, b.state === 'act' ? 22 : 10, dt), 0, -s * (0.07 + this.wind * 0.16 + this.stag * 0.4));
        P[f]!.rotation.x = damp(P[f]!.rotation.x, 0.25 + this.wind * 0.75 + go * 0.25, 9, dt);
      }
    }
    m.lids(dt, shut, 'lidL', 'lidR');
  }
}
/** Lanterns turn and swing, chimneys cough their caps up. */
export function partPose(r: Rig, kind: Boss['kind'], t: number, i: number, flinch: number): void {
  if (kind === 'lampion') { r.root.rotation.set(Math.sin(t * 2.3 + i) * 0.12 + flinch, t, Math.cos(t * 1.9 + i) * 0.12); r.parts.tassel!.rotation.set(Math.sin(t * 2.3 + i - 0.8) * 0.3, 0, Math.cos(t * 1.9 + i - 0.8) * 0.3); }
  else { const k = (t * 1.4 + i * 0.37) % 1; r.parts.tassel!.position.y = r.rest.tassel!.y + (k < 0.25 ? hump(k / 0.25) * 0.16 : 0); r.parts.body!.scale.set(1 + (k < 0.25 ? hump(k / 0.25) * 0.05 : 0), 1 - (k < 0.25 ? hump(k / 0.25) * 0.04 : 0), 1); }
}
