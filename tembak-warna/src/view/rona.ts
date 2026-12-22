import * as THREE from 'three';
import { RUN_SPEED, ROLL_T, SWIPE_T, type Player, type SimEvent } from '../sim/game.ts';
import { Gait, type Foot, type Ground } from './anim/gait.ts';
import { Blink, clamp, damp, hump, limb, outBack, outCubic, smooth, Spring, wrap } from './anim/motion.ts';
import { dropRig, rig, type Rig } from './kit.ts';
import { figureMaterial, figureUniforms } from './materials.ts';
import { ANKLE, ARM, CHEST_Y, DEFAULT_LOOK, FORE, HEEL, HIP, HIPS_Y, LEG, ronaPieces, SHOULDER, TOE, type Look } from './rona-shape.ts';

/** What the legs and the whole body do. */
export type Body = 'idle' | 'walk' | 'run' | 'sprint' | 'jump' | 'fall' | 'land' | 'roll' | 'dead' | 'cheer';
/** What the arms do on top of that. */
export type Arms = 'ready' | 'aim' | 'shoot' | 'reload' | 'switch' | 'swipe' | 'free';
export type Mood = 'biasa' | 'senang' | 'fokus' | 'kaget' | 'sakit' | 'kalah';
type Fidget = 'lihat' | 'putar' | 'cek' | 'ketuk' | 'lambai' | 'regang';

export interface RonaFrame {
  p: Player;
  /** Interpolated position for this picture; the simulation itself runs at a fixed 60 Hz. */
  x: number; y: number; z: number; yaw: number; pitch: number;
  state: 'play' | 'won' | 'lost';
  weapon: number; aiming: boolean; refilling: boolean; tanks: readonly number[]; hearts: number;
  ground: Ground;
  /** Title and wardrobe: idle variations start sooner and include a wave. */
  stage: boolean;
}

interface Pose { drop: number; lean: number; bob: number; swing: number; twist: number; sway: number; fold: number; headX: number }
const P = (drop: number, lean: number, bob: number, swing: number, twist: number, sway: number, fold: number, headX: number): Pose => ({ drop, lean, bob, swing, twist, sway, fold, headX });
/** Resting values per state; the current pose is their weighted mix, so every change of state is a blend. */
const POSE: Record<Body, Pose> = {
  //          drop   lean  bob    swing twist sway  fold headX
  idle: P(0.018, 0.01, 0, 0, 0, 0, 0, 0),
  walk: P(0.026, -0.05, 0.012, 0.5, 0.09, 0.03, 0.08, 0.02),
  run: P(0.055, -0.15, 0.034, 0.85, 0.16, 0.035, 0.3, 0.07),
  sprint: P(0.07, -0.36, 0.05, 1.3, 0.3, 0.05, 0.42, 0.2),
  jump: P(-0.03, -0.08, 0, 0, 0, 0, 0.25, -0.05),
  fall: P(0.03, 0.1, 0, 0, 0, 0, 0.1, 0.12),
  land: P(0.12, -0.2, 0, 0, 0, 0, 0.2, 0.05),
  roll: P(0.16, -0.75, 0, 0, 0, 0, 0.6, -0.5),
  dead: P(0.05, 0.1, 0, 0, 0, 0, 0, 0.1),
  cheer: P(0.03, 0.04, 0, 0, 0, 0, 0.2, 0.1),
};
const BODIES = Object.keys(POSE) as Body[];
/** Higher wins; hits, attacks, and defeat are never hidden by movement. */
export const RANK: Record<Body, number> = { idle: 0, walk: 1, run: 1, sprint: 1, land: 2, jump: 3, fall: 3, roll: 4, cheer: 5, dead: 6 };

export const SCALE = 0.92;
export const RONA_GAIT = {
  homes: [[-HIP.x * SCALE * 1.04, 0], [HIP.x * SCALE * 1.04, 0]] as const, offset: [0, 0.5], reach: 0.22, lift: 0.17,
  cadence: (v: number): number => (v < 2.4 ? 1.1 + v * 0.42 : 2.1 + (v - 2.4) * 0.25),
};
const GUN0 = { x: 0.38, y: -0.36, z: -0.26, rx: -0.75, ry: 0, rz: 0 }, LEFT0 = [-0.08, -0.48, -0.04] as const;
const SWITCH_T = 0.24, KEYS = ['L', 'R'] as const;
const H = new THREE.Matrix4(), C = new THREE.Matrix4(), Q = new THREE.Quaternion(), E = new THREE.Euler(), ONE = new THREE.Vector3(1, 1, 1);
const V = new THREE.Vector3(), S = [new THREE.Vector3(), new THREE.Vector3()] as const, T = new THREE.Vector3(), G = new THREE.Vector3(), POLE = new THREE.Vector3(), AX = new THREE.Vector3(), MID = new THREE.Vector3();

/** Ankle targets and foot turns of the current frame; the longest a leg gets, squared. */
const ANK = [new THREE.Vector3(), new THREE.Vector3()] as const, TURN = [new THREE.Vector2(), new THREE.Vector2()] as const, REACH2 = (LEG * 2 * 0.996) ** 2;

export class Rona {
  readonly root = new THREE.Group();
  readonly u = figureUniforms();
  readonly gait = new Gait(RONA_GAIT);
  body: Body = 'idle';
  arms: Arms = 'ready';
  mood: Mood = 'biasa';
  /** Seconds in the current body state. */
  since = 0;
  /** Feet touching down, for dust and sound. */
  onStep: ((f: Foot, speed: number) => void) | null = null;
  private readonly spin = new THREE.Group();
  private readonly mat: THREE.Material;
  private rig!: Rig;
  private readonly paints: readonly string[];
  private readonly w = Object.fromEntries(BODIES.map(b => [b, b === 'idle' ? 1 : 0])) as Record<Body, number>;
  private readonly cur: Pose = { ...POSE.idle };
  private readonly gun = { ...GUN0 };
  /** Where the right hand was, from its shoulder, when it let go of the weapon. */
  private readonly right = new THREE.Vector3(0, -0.4, -0.1);
  private readonly left = new THREE.Vector3(...LEFT0);
  private readonly squash = new Spring(17, 0.5);
  private readonly recoil = new Spring(34, 0.62);
  private readonly flinchX = new Spring(20, 0.42);
  private readonly flinchZ = new Spring(20, 0.42);
  private readonly hatX = new Spring(15, 0.3);
  private readonly hatZ = new Spring(15, 0.3);
  private readonly hatY = new Spring(24, 0.35);
  private readonly hairX = new Spring(13, 0.28);
  private readonly hairZ = new Spring(13, 0.28);
  private readonly hemX = new Spring(16, 0.3);
  private readonly hemZ = new Spring(16, 0.3);
  private readonly packX = new Spring(19, 0.38);
  private readonly blink = new Blink();
  private t = 0;
  private lx = 0; private ly = 0; private lz = 0; private vx = 0; private vy = 0; private vz = 0;
  private yawRate = 0; private lastYaw = 0; private hipYaw = 0; private air = 0; private chestYaw = 0;
  private landT = 9; private shotT = 9; private hurtT = 9; private moodT = 0; private bigShot = 0;
  private aimW = 0; private twoW = 0; private gripW = 0; private spinW = 0; private headY = 0; private headX = 0; private gazeX = 0;
  private shown = 0; private want = 0; private switchT = 9;
  private fidget: Fidget | null = null; private fidT = 0; private fidLen = 1; private still = 0; private lookT = 0; private look = 0;
  private fresh = true;
  private hatFly = 0;
  private readonly tilt = [0, 0];

  constructor(low: boolean, paints: readonly string[], look: Look = DEFAULT_LOOK) {
    this.paints = paints;
    this.mat = figureMaterial(this.u, low);
    this.root.add(this.spin);
    this.dress(look);
    this.gait.onStep = (f, _i, v) => { if (this.air < 0.5 && this.body !== 'dead') this.onStep?.(f, v); };
  }

  /** Change clothes; the pose carries on. */
  dress(look: Look): void {
    if (this.rig) dropRig(this.rig);
    this.rig = rig(`rona-${JSON.stringify(look)}`, () => ronaPieces(this.paints, look), this.mat, 1.9);
    this.rig.root.scale.setScalar(SCALE);
    this.spin.add(this.rig.root);
  }
  dispose(): void { dropRig(this.rig); this.mat.dispose(); this.root.removeFromParent(); }

  /** The world moved the figure (new area, retry): forget speeds, footprints, and the defeat pose. */
  reset(): void {
    this.fresh = true; this.gait.reset(); this.body = 'idle'; this.since = 0; this.hatFly = 0;
    for (const b of BODIES) this.w[b] = b === 'idle' ? 1 : 0;
    Object.assign(this.gun, GUN0); this.left.set(...LEFT0); Object.assign(this.cur, POSE.idle); this.aimW = this.gripW = this.spinW = this.air = 0;
    for (const s of [this.squash, this.recoil, this.flinchX, this.flinchZ, this.hatX, this.hatZ, this.hatY, this.hairX, this.hairZ, this.hemX, this.hemZ, this.packX]) s.set(0);
    this.landT = this.shotT = this.hurtT = this.switchT = 9; this.shown = this.want; this.u.uAsh.value = 0; this.fidget = null; this.still = 0;
  }

  /** One-shot triggers; everything continuous is read from the frame. */
  on(e: SimEvent, from?: { x: number; z: number }): void {
    switch (e.t) {
      case 'shoot':
        this.shotT = 0; this.bigShot = e.weapon === 2 ? 1 : 0;
        this.recoil.kick(e.weapon === 1 ? 0.9 : e.weapon === 2 ? 5.5 : 2.6);
        if (e.weapon === 2) { this.squash.kick(-0.7); this.flinchX.kick(1.6); }
        break;
      case 'jump': this.squash.kick(1.3); break;
      case 'touchdown': this.landT = 0; this.squash.kick(-clamp(e.v * 0.24, 0.6, 2.4)); this.hatY.kick(e.v * 0.12); break;
      case 'hurt': {
        this.hurtT = 0; this.feel('sakit', 0.7);
        const a = from ? Math.atan2(from.x - this.lx, from.z - this.lz) - this.lastYaw : 0; // direction of the blow in the body's own frame
        this.flinchX.kick(Math.cos(a) * -6); this.flinchZ.kick(Math.sin(a) * 6); this.squash.kick(-0.9); this.hatY.kick(1.4);
        break;
      }
      case 'evade': case 'parry': this.feel('senang', 0.9); break;
      case 'wrong': this.feel('kaget', 0.7); break;
      case 'melt': this.feel('senang', 1); break;
      case 'dry': this.feel('kaget', 0.5); break;
      case 'areaDone': case 'bossDown': this.feel('senang', 3); break;
    }
  }
  feel(m: Mood, sec: number): void { this.mood = m; this.moodT = sec; }

  // ---------------------------------------------------------------- state machine
  private choose(f: RonaFrame, speed: number, fwd: number): Body {
    if (f.state === 'lost') return 'dead';
    if (f.state === 'won') return 'cheer';
    const p = f.p, b = this.body;
    if (p.roll > 0) return 'roll';
    if (!p.grounded && (p.coyote <= 0 || p.vy > 1)) return p.vy > 0.5 ? 'jump' : 'fall';
    if (this.landT < 0.13 && speed < 4) return 'land';
    if (speed > (b === 'sprint' ? RUN_SPEED * 0.8 : RUN_SPEED * 0.86) && fwd > 0.6) return 'sprint';
    if (speed > (b === 'run' || b === 'sprint' ? 2.2 : 2.7)) return 'run';
    return speed > (b === 'idle' ? 0.55 : 0.3) ? 'walk' : 'idle';
  }
  private chooseArms(f: RonaFrame): Arms {
    if (this.body === 'dead' || this.body === 'cheer' || this.body === 'roll') return 'free';
    if (f.p.swipe > 0.04) return 'swipe';
    if (this.switchT < SWITCH_T) return 'switch';
    if (this.shotT < 0.14) return 'shoot';
    if (this.shotT < 0.9 || f.aiming) return f.refilling && this.shotT > 0.4 && !f.aiming ? 'reload' : 'aim';
    return f.refilling ? 'reload' : 'ready';
  }

  // ---------------------------------------------------------------- frame
  update(dt: number, f: RonaFrame): void {
    if (dt <= 0) return;
    const P0 = this.rig.parts;
    if (this.fresh) { this.lx = f.x; this.ly = f.y; this.lz = f.z; this.lastYaw = f.yaw; this.vx = this.vy = this.vz = 0; this.gait.plant(f.x, f.z, f.yaw, f.y, f.ground); this.fresh = false; }
    this.t += dt; this.landT += dt; this.shotT += dt; this.hurtT += dt; this.switchT += dt;
    // speed as it really was: running into a wall must not run the legs
    const ax0 = this.vx, ay0 = this.vy, az0 = this.vz;
    this.vx = damp(this.vx, (f.x - this.lx) / dt, 22, dt); this.vz = damp(this.vz, (f.z - this.lz) / dt, 22, dt); this.vy = damp(this.vy, (f.y - this.ly) / dt, 22, dt);
    this.lx = f.x; this.ly = f.y; this.lz = f.z;
    this.yawRate = damp(this.yawRate, wrap(f.yaw - this.lastYaw) / dt, 14, dt); this.lastYaw = f.yaw;
    const cy = Math.cos(f.yaw), sy = Math.sin(f.yaw), speed = Math.hypot(this.vx, this.vz);
    const lvx = this.vx * cy - this.vz * sy, lvz = this.vx * sy + this.vz * cy, fwd = speed > 0.2 ? -lvz / speed : 0, side = speed > 0.2 ? lvx / speed : 0;
    const acx = clamp(((this.vx - ax0) * cy - (this.vz - az0) * sy) / dt, -60, 60), acz = clamp(((this.vx - ax0) * sy + (this.vz - az0) * cy) / dt, -60, 60), acy = clamp((this.vy - ay0) / dt, -90, 90);

    const next = this.choose(f, speed, fwd);
    if (next !== this.body) { this.body = next; this.since = 0; if (next === 'cheer') this.feel('senang', 1e9); if (next === 'dead') this.feel('kalah', 1e9); } else this.since += dt;
    if (f.weapon !== this.want) { this.want = f.weapon; this.switchT = 0; }
    if (this.switchT > SWITCH_T * 0.42) this.shown = this.want;
    this.arms = this.chooseArms(f);
    const body = this.body, arms = this.arms, cur = this.cur;

    // cross-fade: every weight moves at the same rate, so they always add up to one
    const rate = body === 'roll' || body === 'dead' ? 30 : body === 'land' || body === 'jump' ? 24 : 13, k = 1 - Math.exp(-rate * dt);
    for (const c in cur) cur[c as keyof Pose] = 0;
    for (const b of BODIES) { const w = this.w[b] += ((b === body ? 1 : 0) - this.w[b]) * k, q = POSE[b]; for (const c in cur) cur[c as keyof Pose] += q[c as keyof Pose] * w; }
    const airborne = body === 'jump' || body === 'fall' || body === 'roll';
    this.air = damp(this.air, airborne || body === 'dead' ? 1 : 0, airborne ? 26 : 34, dt);
    this.fidgets(dt, f, speed);

    // hips turn toward the way the legs travel; walking backwards turns them the other way round
    const ang = speed > 0.4 ? Math.atan2(-lvx, -lvz) : 0, back = Math.abs(ang) > 1.75;
    this.hipYaw = damp(this.hipYaw, body === 'dead' || body === 'roll' ? 0 : clamp(back ? wrap(ang - Math.PI) : ang, -0.95, 0.95), 11, dt);
    const cyc = this.gait.phase * Math.PI * 2, moving = speed > 0.4 && !airborne;

    // ---- springs: everything loose lags behind and settles late
    this.squash.step(0, dt); this.recoil.step(0, dt); this.flinchX.step(0, dt); this.flinchZ.step(0, dt);
    const sq = clamp(this.squash.x, -0.2, 0.09);
    this.hatX.step(clamp(acz * 0.006 + lvz * 0.01, -0.16, 0.16), dt); this.hatZ.step(clamp(-acx * 0.006, -0.16, 0.16), dt); this.hatY.step(clamp(-this.vy * 0.006, 0, 0.07), dt);
    this.hairX.step(clamp(lvz * 0.05 - this.vy * 0.05 + acz * 0.004, -0.75, 0.4), dt); this.hairZ.step(clamp(-lvx * 0.03 - this.yawRate * 0.05, -0.4, 0.4), dt);
    this.hemX.step(clamp(lvz * 0.022 + acz * 0.003, -0.22, 0.22), dt); this.hemZ.step(clamp(-lvx * 0.022 - this.yawRate * 0.02, -0.2, 0.2), dt);
    this.packX.step(clamp(acy * 0.0016 + acz * 0.002, -0.14, 0.14), dt);

    // ---- where the feet are comes first: the hips settle to a height from which both can be reached
    if (!airborne && body !== 'dead' && this.air > 0.6) this.gait.plant(f.x, f.z, f.yaw + this.hipYaw, f.y, f.ground, this.vx * 0.05, this.vz * 0.05);
    if (body === 'cheer' && this.cheerHop(this.since) > 0) this.gait.reset();
    this.gait.step(dt, f.x, f.y, f.z, f.yaw + this.hipYaw, airborne ? 0 : this.vx, airborne ? 0 : this.vz, f.ground);
    for (let i = 0; i < 2; i++) this.foot(i, dt, f, cy, sy, body === 'dead' ? this.since : 0);

    // ---- hips and chest
    const breath = Math.sin(this.t * (1.9 + speed * 0.35)), calm = this.w.idle + this.w.walk * 0.5;
    const d = this.gait.duty, step2 = cyc * 2 - d * Math.PI * 2; // two bounces per cycle, lowest while a foot carries the weight
    const bounce = moving ? Math.cos(step2) * (speed > 2.4 ? -1 : 0.8) : 0, sway = Math.sin(cyc - d * Math.PI + Math.PI / 2);
    const ct = this.since, hop = body === 'cheer' ? this.cheerHop(ct) : 0, dead = body === 'dead' ? this.since : 0;
    const swipeU = f.p.swipe > 0 ? 1 - f.p.swipe / SWIPE_T : -1;
    const leanDir = speed > 0.5 ? 1 : 0;
    const lean = cur.lean * (leanDir ? (fwd >= 0 ? 0.35 + 0.65 * fwd : 0.6 * fwd) : 1) - clamp(acz, -40, 40) * -0.0022 + this.flinchX.x * 0.3;
    const roll = -side * cur.lean * -0.45 - this.yawRate * Math.min(1, speed / 6) * -0.018 + this.flinchZ.x * 0.3;
    const hipDrop = cur.drop - sq - bounce * cur.bob - breath * 0.004 * calm + (this.fidget === 'regang' ? -0.02 * hump(this.fidT / this.fidLen) : 0);
    MID.set(sway * cur.sway * 0.55, HIPS_Y - hipDrop, 0);
    const twist = Math.sin(cyc + Math.PI * (1 - d)) * cur.twist;
    Q.setFromEuler(E.set(lean * 0.35, this.hipYaw + twist * 0.5, roll * 0.4 + sway * cur.sway, 'YXZ'));
    let low = 0;
    for (let i = 0; i < 2 && body !== 'dead' && body !== 'roll'; i++) {
      S[i]!.set((i ? 1 : -1) * HIP.x, HIP.y - HIPS_Y, 0).applyQuaternion(Q).add(MID);
      const t = ANK[i]!, h2 = (S[i]!.x - t.x) ** 2 + (S[i]!.z - t.z) ** 2;
      low = Math.max(low, S[i]!.y - t.y - Math.sqrt(Math.max(0.03, REACH2 - h2)));
    }
    MID.y -= Math.min(low, 0.15);
    H.compose(MID, Q, ONE);
    P0.hips!.position.copy(MID); P0.hips!.quaternion.copy(Q);
    const two = this.shown > 0 ? 1 : 0;
    this.aimW = damp(this.aimW, arms === 'aim' || arms === 'shoot' ? 1 : 0, arms === 'shoot' ? 60 : 13, dt);
    this.twoW = damp(this.twoW, two && arms !== 'free' && arms !== 'swipe' ? 1 : 0, 14, dt);
    this.gripW = damp(this.gripW, arms === 'reload' ? 1 : 0, 14, dt);
    let cYaw = -0.78 * this.twoW * (0.55 + 0.45 * this.aimW) - 0.42 * this.gripW * (1 - two) - 0.1 * this.aimW * (1 - two) - twist * (1 - this.aimW * 0.7);
    if (swipeU >= 0) cYaw = swipeU < 0.14 ? -0.75 * smooth(swipeU / 0.14) : swipeU < 0.45 ? -0.75 + 1.6 * outCubic((swipeU - 0.14) / 0.31) : 0.85 * (1 - smooth((swipeU - 0.45) / 0.55));
    this.chestYaw = damp(this.chestYaw, cYaw, swipeU >= 0 ? 45 : 16, dt);
    const chestX = lean * 0.75 + this.recoil.x * (this.bigShot ? 0.5 : 0.12) - breath * 0.012 * calm + (body === 'cheer' ? Math.sin(ct * 9) * 0.05 : 0);
    const chest = P0.chest!;
    chest.position.set(0, CHEST_Y - HIPS_Y, 0);
    chest.quaternion.setFromEuler(E.set(chestX, this.chestYaw - this.hipYaw - twist * 0.5, roll * 0.6 - sway * cur.sway * 1.4, 'YXZ'));
    const puff = 1 + breath * 0.014 * calm + clamp(-sq, 0, 0.2) * 0.35;
    chest.scale.set(puff, 1 - (puff - 1) * 0.6, puff);
    C.multiplyMatrices(H, V2M(chest));

    // ---- head: steadies the view, looks where it aims, wanders when nothing happens
    const lookUp = f.state === 'play' ? f.pitch * 0.5 : 0;
    this.lookT -= dt;
    if (this.lookT <= 0) { this.lookT = 1.2 + Math.random() * 2.6; this.look = calm > 0.6 && !f.aiming ? (Math.random() - 0.5) * 0.9 : 0; }
    let hy = this.look * calm * (1 - this.aimW) - clamp(this.yawRate * 0.035, -0.25, 0.25), hx = lookUp - lean * 0.8 + cur.headX * 0.4 + (arms === 'reload' ? -0.3 : 0) + (body === 'roll' ? -0.7 : 0);
    let hz = 0;
    const fk = this.fidget ? hump(this.fidT / this.fidLen) : 0, fu = this.fidT / this.fidLen;
    if (this.fidget === 'lihat') hy += Math.sin(smooth(fu) * Math.PI * 2) * 0.95;
    if (this.fidget === 'cek') { hy += 1.05 * fk; hx -= 0.2 * fk; }
    if (this.fidget === 'lambai') hz += 0.14 * fk * Math.sin(fu * 14);
    if (this.fidget === 'regang') hx += 0.3 * fk;
    if (this.fidget === 'putar') hx -= 0.25 * fk;
    if (body === 'cheer') { hx = 0.16 + Math.sin(ct * 9) * 0.07; hz = Math.sin(ct * 4.5) * 0.16; hy = 0; }
    if (body === 'dead') { hx = 0.25 * smooth(dead * 3); hz = 0.35 * smooth((dead - 0.45) * 4); hy = 0; }
    this.headY = damp(this.headY, hy, 10, dt); this.headX = damp(this.headX, hx, 14, dt);
    P0.head!.quaternion.setFromEuler(E.set(this.headX + this.flinchX.x * 0.25, this.headY - this.chestYaw, hz - roll * 0.5 + this.flinchZ.x * 0.2, 'YXZ'));
    P0.hair!.rotation.set(this.hairX.x, 0, this.hairZ.x);
    P0.hem!.rotation.set(this.hemX.x, 0, this.hemZ.x - sway * cur.sway * 0.8); P0.hem!.scale.set(1 + clamp(-this.vy * 0.018, 0, 0.12) - sq * 0.4, 1, 1 + clamp(-this.vy * 0.018, 0, 0.12) - sq * 0.4);
    P0.pack!.rotation.set(this.packX.x, 0, sway * cur.sway * 0.6);
    this.hat(dt, dead);
    this.face(dt, f);

    // ---- whole-body turns: the roll, the fall, and the victory spin
    this.turns(f, dt, dead, ct, hop);

    // ---- legs
    KEYS.forEach((key, i) => this.leg(key, i));

    // ---- arms and weapon
    this.weapon(dt, f, swipeU, cyc, fu, fk, moving);
    for (let i = 0; i < 3; i++) P0[`vial${i}`]!.scale.y = damp(P0[`vial${i}`]!.scale.y, Math.max(0.03, f.tanks[i]! / 100), 18, dt);
    this.u.uAsh.value = damp(this.u.uAsh.value, body === 'dead' ? 0.85 : 0, body === 'dead' ? 2.6 : 8, dt);
  }

  private fidgets(dt: number, f: RonaFrame, speed: number): void {
    const quiet = this.body === 'idle' && speed < 0.2 && this.arms === 'ready' && this.hurtT > 2;
    this.still = quiet ? this.still + dt : 0;
    if (!quiet) this.fidget = null;
    else if (this.fidget) { if ((this.fidT += dt) >= this.fidLen) { this.fidget = null; this.still = f.stage ? 0.6 : 0; } }
    else if (this.still > (f.stage ? 1.8 : 3.5)) {
      const pool: Fidget[] = f.stage ? ['lambai', 'lihat', 'putar', 'cek', 'regang', 'ketuk'] : ['lihat', 'putar', 'cek', 'ketuk', 'regang'];
      this.play(pool[Math.floor(Math.random() * pool.length)]!);
    }
  }
  /** Start one idle variation now (title, wardrobe, tests). */
  play(x: Fidget): void {
    if (x === 'putar' && this.shown > 0) x = 'cek';
    this.fidget = x; this.fidT = 0; this.fidLen = { lihat: 2.4, putar: 1.1, cek: 1.7, ketuk: 1.8, lambai: 1.9, regang: 1.9 }[x];
    if (x === 'lambai' || x === 'putar') this.feel('senang', this.fidLen);
  }
  get idling(): Fidget | null { return this.fidget; }

  /** Height of the victory jumps: one big, then a small one every other beat. */
  private cheerHop(t: number): number {
    if (t < 0.18) return 0;
    if (t < 0.78) return Math.sin(((t - 0.18) / 0.6) * Math.PI) * 0.62;
    const q = (t - 0.95) % 1.4;
    return q > 0 && q < 0.36 && t > 0.95 ? Math.sin((q / 0.36) * Math.PI) * 0.2 : 0;
  }

  private turns(f: RonaFrame, dt: number, dead: number, ct: number, hop: number): void {
    const spin = this.spin, r = this.rig.root;
    let h = 0, y = 0;
    spin.quaternion.identity();
    if (this.body === 'roll') {
      const u = 1 - f.p.roll / ROLL_T, c = Math.cos(f.yaw), s = Math.sin(f.yaw), a = (0.15 * u + 0.85 * smooth(u)) * Math.PI * 2;
      const dx = f.p.rx * c - f.p.rz * s, dz = f.p.rx * s + f.p.rz * c; // direction in the body's own frame
      AX.set(dz, 0, -dx).normalize();
      spin.quaternion.setFromAxisAngle(AX, a);
      h = 0.62; y = -0.16 * hump(u);
      this.spinW = 1;
    } else if (this.body === 'dead') {
      // knocked off the feet, a short flight, and flat on the back
      const u = clamp(dead / 0.62, 0, 1), lie = smooth(u), bump = hump((dead - 0.6) / 0.22) * 0.05;
      spin.quaternion.setFromAxisAngle(AX.set(1, 0, 0), 1.32 * lie - bump * 2);
      h = 0.1; y = Math.sin(u * Math.PI) * 0.34 + 0.13 * lie + bump;
      r.position.z = 0;
    } else if (this.body === 'cheer') {
      const u = clamp((ct - 0.18) / 0.6, 0, 1);
      spin.quaternion.setFromAxisAngle(AX.set(0, 1, 0), smooth(u) * Math.PI * 2);
      y = hop;
    }
    spin.position.set(0, h + y, this.body === 'dead' ? 0.45 * smooth(dead / 0.6) : 0);
    r.position.y = -h;
    if (this.body !== 'roll') this.spinW = damp(this.spinW, 0, 20, dt);
  }

  private hat(dt: number, dead: number): void {
    const b = this.rig.parts.hat!, r = this.rig.rest.hat!;
    if (this.body === 'dead') {
      // the hat takes off on its own and comes to rest behind the head
      this.hatFly = Math.min(1, dead / 0.7);
      const q = this.hatFly;
      b.position.set(r.x + 0.28 * q, r.y + 0.42 * outCubic(q) , r.z + 0.1 * q + Math.sin(q * Math.PI) * -0.75);
      b.rotation.set(-q * 5.2, 0, q * 0.9);
      return;
    }
    this.hatFly = damp(this.hatFly, 0, 12, dt);
    b.position.set(r.x, r.y + clamp(this.hatY.x, -0.02, 0.2), r.z);
    b.rotation.set(this.hatX.x, 0, this.hatZ.x);
  }

  private face(dt: number, f: RonaFrame): void {
    const p = this.rig.parts;
    if ((this.moodT -= dt) <= 0) this.mood = f.hearts === 1 && f.state === 'play' ? 'kaget' : this.arms === 'shoot' || this.body === 'sprint' ? 'fokus' : f.stage || this.fidget ? 'senang' : 'biasa';
    const m = this.mood, happy = m === 'senang';
    const shut = m === 'sakit' ? 1 : m === 'kalah' ? 1 : this.body === 'cheer' ? (Math.sin(this.since * 2.2) > 0.2 ? 0.92 : 0) : Math.max(this.blink.step(dt), m === 'fokus' ? 0.22 : 0);
    p.lids!.scale.y = damp(p.lids!.scale.y, Math.max(0.001, shut), 60, dt);
    p.lids!.visible = true;
    this.gazeX = damp(this.gazeX, clamp((this.headY + this.look * 0.6) * 0.06, -0.034, 0.034), 14, dt);
    p.eyes!.position.x = this.rig.rest.eyes!.x - this.gazeX;
    p.eyes!.position.y = this.rig.rest.eyes!.y + (m === 'kaget' ? 0.012 : 0);
    p.eyes!.scale.y = m === 'kaget' ? 0.6 : 1;
    const brow = m === 'fokus' || m === 'sakit' ? 0.32 : m === 'kaget' || m === 'kalah' ? -0.34 : 0, show = brow ? 1 : 0.001, up = m === 'kaget' ? 0.02 : 0;
    for (const [b, s] of [[p.browL!, 1], [p.browR!, -1]] as const) { b.scale.setScalar(damp(b.scale.x, show, 26, dt)); b.rotation.z = damp(b.rotation.z, -brow * s, 26, dt); b.position.y = (s > 0 ? this.rig.rest.browL! : this.rig.rest.browR!).y + up; }
    const mouth = m === 'sakit' ? 2 : m === 'kaget' ? 2 : happy ? (this.body === 'cheer' || this.moodT > 0.6 ? 3 : 1) : m === 'fokus' ? 0 : m === 'kalah' ? 4 : 0;
    for (let i = 0; i < 5; i++) p[`mouth${i}`]!.scale.setScalar(i === mouth ? 1 : 0.001);
  }

  /** Where the ankle of one foot goes this frame, and how the foot is tilted. */
  private foot(i: number, dt: number, f: RonaFrame, cy: number, sy: number, dead: number): void {
    const foot = this.gait.feet[i]!, sgn = i ? 1 : -1, v = Math.hypot(this.vx, this.vz), brisk = clamp(v / 3, 0, 1);
    // planted or swinging foot, from the world into the figure's own space
    const dx = foot.x - f.x, dz = foot.z - f.z;
    let x = (dx * cy - dz * sy) / SCALE, z = (dx * sy + dz * cy) / SCALE, y = (foot.y - f.y) / SCALE, yaw = wrap(foot.yaw - f.yaw), want: number;
    if (foot.down) {
      // the heel comes up around the toes once the body has passed over the foot
      const beh = v > 0.3 ? -(dx * this.vx + dz * this.vz) / v : 0;
      want = clamp((beh - 0.06) * 4.2, 0, 0.75) * brisk;
      if (this.fidget === 'ketuk' && i) want = -Math.max(0, Math.sin(this.fidT * 16)) * 0.35 * Math.min(1, this.fidT * 4);
    } else want = (foot.p < 0.45 ? 0.95 * (1 - foot.p / 0.45) : -0.38 * hump((foot.p - 0.45) / 0.55)) * Math.max(0.2, brisk);
    let tilt = this.tilt[i] = damp(this.tilt[i]!, want, 34, dt);
    // turn around the toes when the heel is up, around the heel when the toes are: the touching edge stays put
    const c = Math.cos(tilt), q = Math.sin(tilt), a = tilt > 0 ? TOE * (c - 1) - ANKLE * q : HEEL * (1 - c) - ANKLE * q;
    y += ANKLE * c + (tilt > 0 ? TOE : -HEEL) * q; x += Math.sin(yaw) * a; z += Math.cos(yaw) * a;
    // off the ground the legs belong to the body: tucked, trailing, or flung out
    if (this.air > 0.001) {
      let ax = sgn * 0.15, ay = 0.16, az = 0.05, at = 0.3;
      if (this.body === 'jump') { ay = i ? 0.3 : 0.12; az = i ? -0.2 : 0.16; at = i ? -0.1 : 0.7; }
      else if (this.body === 'fall') { ay = i ? 0.13 : 0.2; az = i ? -0.1 : 0.12; at = i ? -0.25 : 0.35; ax = sgn * 0.19; }
      else if (this.body === 'roll') { ay = 0.36; az = -0.24; at = 0.2; }
      else if (this.body === 'dead') { const q = smooth(dead * 2.4), up = hump(dead / 0.75); ax = sgn * 0.2; ay = ANKLE + 0.06 * q + up * 0.2 * (i ? 1 : 0.4); az = -0.12 * q - up * 0.22; at = -0.5 * q; }
      x += (ax - x) * this.air; y += (ay - y) * this.air; z += (az - z) * this.air; tilt += (at - tilt) * this.air; yaw *= 1 - this.air;
    }
    if (this.body === 'cheer' && this.cheerHop(this.since) > 0.02) { x = sgn * 0.17; y = 0.2; z = i ? -0.06 : 0.1; tilt = 0.5; yaw = 0; }
    ANK[i]!.set(x, y, z);
    TURN[i]!.set(-tilt, yaw);
  }

  private leg(key: 'L' | 'R', i: number): void {
    const p = this.rig.parts, sgn = i ? 1 : -1, t = ANK[i]!, turn = TURN[i]!, a = this.hipYaw + turn.y * 0.4;
    limb(p[`thigh${key}`]!, p[`shin${key}`]!, S[i]!.set(sgn * HIP.x, HIP.y - HIPS_Y, 0).applyMatrix4(H), t, LEG, LEG, POLE.set(-Math.sin(a) + sgn * 0.06, 0.1, -Math.cos(a)));
    const b = p[`foot${key}`]!;
    b.position.copy(t); b.rotation.set(turn.x, turn.y, 0, 'YXZ');
  }

  private weapon(dt: number, f: RonaFrame, swipeU: number, cyc: number, fu: number, fk: number, moving: boolean): void {
    const p = this.rig.parts, g = this.gun, arms = this.arms, body = this.body, gun = this.shown, d = this.gait.duty;
    for (let i = 0; i < 2; i++) S[i]!.set((i ? 1 : -1) * SHOULDER.x, SHOULDER.y - CHEST_Y, 0).applyMatrix4(C);
    MID.addVectors(S[0], S[1]).multiplyScalar(0.5);
    const swing = Math.sin(cyc - d * Math.PI + Math.PI) * this.cur.swing * (moving ? 1 : 0), pitch = f.pitch;
    // targets are offsets from the middle of the shoulders, so the weapon rides along with the chest
    let x: number, y: number, z: number, rx: number, ry = 0, rz = 0, rate = 15;
    const reach = this.body === 'sprint' ? 0.36 : 0.42;
    if (gun === 0) {
      const a = 0.52 - swing * 0.75; // the armed side swings against the leg on the same side
      x = 0.4; y = -Math.cos(a) * reach; z = -Math.sin(a) * reach - 0.05; rx = a - 1.25 + this.w.sprint * 0.7;
    } else { x = 0.13; y = -0.4 + Math.abs(swing) * 0.02; z = -0.14 + swing * 0.05; rx = -0.42; ry = 0.55; rz = 0.1 + swing * 0.08; }
    const ap = clamp(pitch, -1.2, 0.85), cp = Math.cos(ap * 0.85), sp = Math.sin(ap * 0.85);
    if (gun === 0) { const yy = -0.06, zz = -0.49; x += (0.36 - x) * this.aimW; y += (yy * cp - zz * sp - y) * this.aimW; z += (yy * sp + zz * cp - z) * this.aimW; }
    else { x += (0.12 - x) * this.aimW; y += (-0.19 + sp * 0.12 - y) * this.aimW; z += (-0.13 - z) * this.aimW; }
    rx += (ap - rx) * this.aimW; ry *= 1 - this.aimW; rz *= 1 - this.aimW;
    if (this.gripW > 0.01) { const q = this.gripW, pump = Math.sin(this.t * 17); x += (0.12 - x) * q; y += (-0.36 + pump * 0.012 - y) * q; z += (-0.25 - z) * q; rx += (0.3 + pump * 0.05 - rx) * q; ry += (0.25 - ry) * q; rz += (0.2 - rz) * q; }
    if (arms === 'switch') { const q = hump(clamp(this.switchT / SWITCH_T, 0, 1)); y -= 0.3 * q; z += 0.2 * q; rx -= 1.1 * q; rate = 40; }
    if (arms === 'shoot') rate = 60;
    let lx = 0, ly = 0, lz = 0, lw = 0;
    if (swipeU >= 0) {
      // wind up on the right, whip across, and let the arm follow through
      const a = swipeU < 0.14 ? -1.25 * smooth(swipeU / 0.14) : swipeU < 0.45 ? -1.25 + 2.7 * outCubic((swipeU - 0.14) / 0.31) : 1.45 * (1 - smooth((swipeU - 0.6) / 0.4));
      x = 0.12 - Math.sin(a) * 0.5; z = -Math.cos(a) * 0.46 - 0.04; y = -0.2 + Math.cos(a) * 0.05; rx = -0.12; ry = a; rz = -1.2; rate = 60;
    }
    if (this.fidget === 'putar' && gun === 0) { x = 0.36; y = -0.14 + 0.06 * fk; z = -0.4; rx = -0.6 * fk + smooth(clamp((fu - 0.15) / 0.65, 0, 1)) * Math.PI * -4; rate = 40; }
    if (this.fidget === 'cek') { x += (0.16 - x) * fk; y += (-0.16 - y) * fk; z += (-0.34 - z) * fk; rx += (0.45 - rx) * fk; ry += (0.7 - ry) * fk; }
    if (body === 'roll') { x = 0.18; y = -0.26; z = -0.24; rx = 0.4; rate = 40; }
    if (body === 'cheer') { const b = Math.sin(this.since * 9) * 0.06; x = 0.42; y = 0.44 + b; z = -0.1; rx = 1.35 + b; rz = 0.15; rate = Math.min(18, 4 + this.since * 50); }
    if (body === 'dead') {
      // the weapon leaves the hand and lands beside the body
      const q = Math.min(1, this.since / 0.6);
      x = 0.75 * outBack(q); y = -0.5 + Math.sin(q * Math.PI) * 0.45; z = 0.12; rx = -q * 7.4; ry = 0.6 * q; rz = 1.4 * q; rate = 30;
    }
    if (body === 'jump' || body === 'fall') { y += 0.06; }
    // a full turn of the spinning weapon must not be unwound afterwards
    if (Math.abs(g.rx - rx) > Math.PI && this.fidget !== 'putar' && body !== 'dead') g.rx = wrap(g.rx - rx) + rx;
    const k = 1 - Math.exp(-rate * dt);
    g.x += (x - g.x) * k; g.y += (y - g.y) * k; g.z += (z - g.z) * k; g.rx += (rx - g.rx) * k; g.ry += (ry - g.ry) * k; g.rz += (rz - g.rz) * k;
    const rc = clamp(this.recoil.x, -0.06, 0.25);
    G.set(MID.x + g.x, MID.y + g.y + rc * 0.12, MID.z + g.z + rc * 0.9);
    const bone = p.gun!;
    bone.rotation.set(g.rx + rc * 1.7, g.ry, g.rz, 'YXZ');
    for (let i = 0; i < 3; i++) p[`gun${i}`]!.scale.setScalar(i === gun ? 1 : 0.001);
    const load = gun === 2 ? clamp((this.shotT - 0.12) / 0.95, 0, 1) : 1;
    p.balloon!.scale.setScalar(Math.max(0.001, f.tanks.some(q => q > 6) ? outBack(load) : 0.001));

    // right hand on the grip, unless the weapon has been dropped
    T.copy(G);
    if (body === 'dead') { const q = smooth(this.since * 2.4), h = this.right; T.set(S[1].x + h.x + (0.3 - h.x) * q, S[1].y + h.y + (-0.05 - h.y) * q, S[1].z + h.z + (0.05 - h.z) * q); }
    limb(p.armR!, p.foreR!, S[1], T, ARM, ARM, POLE.set(0.55, -0.7, 0.5));
    if (body !== 'dead') { G.copy(T); this.right.subVectors(T, S[1]); }
    bone.position.copy(G);

    // left hand: swings freely, holds the long weapons, works the pump, waves
    // the free arm swings from the shoulder with the forearm bent forward, more so the faster Rona runs
    const flex = 0.25 + this.cur.fold * 3 + swing * 0.2, a = swing * 0.6 + flex * 0.5, r = ARM * 1.96 * Math.cos(flex * 0.5);
    lx = -0.07 - this.cur.fold * 0.02; ly = -Math.cos(a) * r; lz = -Math.sin(a) * r;
    if (body === 'jump') { lx = -0.26; ly = 0.02; lz = -0.24; } else if (body === 'fall') { lx = -0.36 + Math.sin(this.t * 19) * 0.03; ly = 0.24; lz = 0.02; }
    else if (body === 'roll') { lx = 0.14; ly = -0.24; lz = -0.28; }
    else if (body === 'cheer') { const b = Math.sin(this.since * 9 + 1.4) * 0.07; lx = -0.12 + b; ly = 0.44 - Math.abs(b); lz = -0.08; }
    else if (body === 'dead') { const q = smooth(this.since * 3); lx = -0.42 * q; ly = -0.3 + 0.4 * q; lz = 0.04; }
    else if (this.hurtT < 0.35) { lx = -0.1; ly = -0.05; lz = -0.34; }
    else if (swipeU >= 0) { lx = -0.3; ly = -0.2; lz = 0.2 * Math.sin(swipeU * 5); }
    else if (this.fidget === 'lambai') { lx += (-0.24 + Math.sin(fu * 24) * 0.12 - lx) * smooth(fk * 2.5); ly += (0.42 - ly) * smooth(fk * 2.5); lz += (-0.1 - lz) * smooth(fk * 2.5); }
    else if (this.fidget === 'regang') { const q = smooth(fk * 2); lx += (0.12 - lx) * q; ly += (0.44 - ly) * q; lz += (0.02 - lz) * q; }
    else if (gun === 0 && this.w.idle > 0.6 && f.stage) { lx = -0.1; ly = -0.34; lz = 0.02; }
    this.left.x = damp(this.left.x, lx, 17, dt); this.left.y = damp(this.left.y, ly, 17, dt); this.left.z = damp(this.left.z, lz, 17, dt);
    // a hand on its way up goes around the shoulder, not through it, or the elbow would flip over
    const L = this.left, gap = Math.sqrt(Math.max(0, 0.1 - L.y * L.y)) - Math.hypot(L.x, L.z), out = Math.max(0, gap);
    T.set(S[0].x + L.x - out * 0.5, S[0].y + L.y, S[0].z + L.z - out * 0.87);
    lw = Math.max(this.twoW * (arms === 'switch' ? 0.4 : 1), this.gripW) * (this.fidget === 'lambai' ? 1 - smooth(fk * 2.5) : 1);
    if (lw > 0.01) {
      const o = FORE[arms === 'reload' ? 0 : gun]!, pump = arms === 'reload' ? Math.abs(Math.sin(this.t * 8.5)) * 0.1 : 0;
      V.set(o[0], o[1] + pump + (arms === 'reload' && gun === 2 ? 0.1 : 0), o[2]).applyEuler(bone.rotation).add(G);
      T.lerp(V, lw);
    }
    limb(p.armL!, p.foreL!, S[0], T, ARM, ARM, POLE.set(-0.5, -0.55, 0.7));
  }
}

const LOCAL = new THREE.Matrix4();
function V2M(o: THREE.Object3D): THREE.Matrix4 { return LOCAL.compose(o.position, o.quaternion, ONE); }
