// Animation on the real bones, without a browser: planted feet, state priorities, smooth blends, and creatures.
import assert from 'node:assert/strict';
import { test } from 'node:test';
import * as THREE from 'three';
import { loadLevel } from '../src/data/levels.ts';
import { OUTFITS } from '../src/data/looks.ts';
import { RUN_SPEED, Sim, type Player, type SimInput } from '../src/sim/game.ts';
import type { EnemyKind } from '../src/sim/level.ts';
import type { Ground } from '../src/view/anim/gait.ts';
import { BossAnim, EnemyAnim, partPose } from '../src/view/creatures.ts';
import { bossRig, enemyRig, partRig } from '../src/view/models.ts';
import { RANK, Rona, type Body, type RonaFrame } from '../src/view/rona.ts';
import { ANKLE, HEEL, TOE } from '../src/view/rona-shape.ts';
import { Bot } from './bot.ts';

type Bones = Record<string, THREE.Bone>;
const PAINT = ['#ff0000', '#ffff00', '#0000ff'], flat: Ground = () => 0;
const bones = (r: object): Bones => (r as { rig: { parts: Bones } }).rig.parts;
const player = (): Player => ({ x: 0, y: 0, z: 0, vx: 0, vy: 0, vz: 0, r: 0.4, h: 1.7, grounded: true, run: false, roll: 0, rollWait: 0, rx: 0, rz: 0, swipe: 0, swipeWait: 0, coyote: 0.1, early: 0, lift: 0, inv: 0, moving: 0, yaw: 0 }) as unknown as Player;

/** Rona on an endless flat floor, driven by hand. */
class Stand {
  readonly r = new Rona(false, PAINT);
  readonly p = player();
  readonly f: RonaFrame = { p: this.p, x: 0, y: 0, z: 0, yaw: 0, pitch: 0, state: 'play', weapon: 0, aiming: false, refilling: false, tanks: [100, 100, 100], hearts: 3, ground: flat, stage: false };
  readonly fps: number;
  constructor(fps = 60) { this.fps = fps; }
  /** `v` metres per second, `ang` measured from straight ahead; `each` runs after every picture. */
  go(sec: number, v = 0, ang = 0, each?: () => void): void {
    const dt = 1 / this.fps, f = this.f;
    for (let i = 0; i < Math.round(sec * this.fps); i++) {
      f.x -= Math.sin(f.yaw + ang) * v * dt; f.z -= Math.cos(f.yaw + ang) * v * dt;
      this.r.root.position.set(f.x, f.y, f.z); this.r.root.rotation.y = f.yaw;
      this.r.update(dt, f); this.r.root.updateMatrixWorld(true); each?.();
    }
  }
}
const at = (b: THREE.Object3D, x = 0, y = 0, z = 0): THREE.Vector3 => new THREE.Vector3(x, y, z).applyMatrix4(b.matrixWorld);

/** Speed over ground of the edge of the shoe that carries the weight, and its distance from the floor. */
class Feet {
  slip: number[] = []; gap = 0;
  private last = [new THREE.Vector3(), new THREE.Vector3()]; private was = [false, false]; private toe = [false, false];
  read(r: Rona, dt: number, ground: (x: number, z: number) => number = () => 0): void {
    const P = bones(r), tilt = (r as unknown as { tilt: number[] }).tilt;
    (['L', 'R'] as const).forEach((k, j) => {
      const ft = r.gait.feet[j]!, toe = tilt[j]! > 0, q = at(P[`foot${k}`]!, 0, -ANKLE, toe ? -TOE : HEEL);
      if (ft.down) {
        if (this.was[j] && this.toe[j] === toe) this.slip.push(Math.hypot(q.x - this.last[j]!.x, q.z - this.last[j]!.z) / dt);
        this.gap = Math.max(this.gap, Math.abs(q.y - ground(q.x, q.z)));
      }
      this.was[j] = ft.down; this.toe[j] = toe; this.last[j]!.copy(q);
    });
  }
}

test('kaki tidak meluncur: maju, mundur, menyamping, di 30 sampai 144 gambar per detik', () => {
  for (const fps of [30, 60, 144]) for (const ang of [0, Math.PI, Math.PI / 2, -Math.PI / 4]) for (const v of [1, 3, 4.6, 6, RUN_SPEED]) {
    const s = new Stand(fps), feet = new Feet();
    s.go(1, v, ang); s.go(2, v, ang, () => feet.read(s.r, 1 / fps));
    assert.ok(feet.slip.length > 5, 'kaki pernah menapak');
    assert.ok(Math.max(...feet.slip) < 0.02 && feet.gap < 0.01, `${fps} fps ${v} m/s sudut ${ang.toFixed(1)}: geser ${Math.max(...feet.slip).toFixed(3)}, celah ${feet.gap.toFixed(3)}`);
  }
});

test('irama langkah mengikuti kecepatan, bukan jumlah gambar per detik', () => {
  const steps = (fps: number, v: number): number => { const s = new Stand(fps); let n = 0; s.r.onStep = () => { n++; }; s.go(1, v); n = 0; s.go(5, v); return n; };
  for (const v of [1.5, 4.6, 8]) { const a = steps(60, v); for (const fps of [30, 144]) assert.ok(Math.abs(steps(fps, v) - a) <= 1, `${v} m/s di ${fps} fps`); }
  assert.ok(steps(60, 8) > steps(60, 4.6) && steps(60, 4.6) > steps(60, 1.5));
});

test('berhenti dan berputar di tempat: kaki melangkah menyusul badan, lalu diam', () => {
  const s = new Stand(); s.go(1, 4.6); s.go(1);
  assert.equal(s.r.body, 'idle');
  let n = 0; s.r.onStep = () => { n++; };
  s.go(1); assert.equal(n, 0, 'diam berarti tidak melangkah');
  for (let i = 0; i < 60; i++) { s.f.yaw += 0.05; s.go(1 / 60); }
  assert.ok(n >= 2, 'badan yang berputar menggerakkan kaki');
  s.go(1); const m = n; s.go(1); assert.equal(n, m);
});

test('urutan status: diam, jalan, lari, lari cepat, lompat, jatuh, mendarat', () => {
  const s = new Stand(), seen: Body[] = [], note = (): void => { if (seen.at(-1) !== s.r.body) seen.push(s.r.body); };
  s.go(0.5, 0, 0, note); s.go(0.6, 1.5, 0, note); s.go(0.6, 4.6, 0, note); s.go(0.6, 8, 0, note); s.go(0.8, 0, 0, note);
  assert.deepEqual(seen, ['idle', 'walk', 'run', 'sprint', 'run', 'walk', 'idle']);
  seen.length = 0;
  const p = s.p; p.grounded = false; p.coyote = 0; p.vy = 7.2; s.r.on({ t: 'jump' } as never);
  while (p.vy > -7.2) { p.vy -= 22 / 60; s.f.y = Math.max(0, s.f.y + p.vy / 60); s.go(1 / 60, 0, 0, note); }
  p.grounded = true; p.coyote = 0.1; s.f.y = 0; p.vy = 0; s.r.on({ t: 'touchdown', v: 7 } as never); s.go(0.5, 0, 0, note);
  assert.deepEqual(seen, ['jump', 'fall', 'land', 'idle']);
});

test('prioritas: gerak lengan tidak mengganggu kaki; berguling, kalah, dan menang menang atas semuanya', () => {
  const s = new Stand(); s.go(0.5, 4.6);
  s.r.on({ t: 'shoot', weapon: 0 } as never); s.go(0.05, 4.6);
  assert.deepEqual([s.r.body, s.r.arms], ['run', 'shoot']);
  s.go(0.3, 4.6); assert.equal(s.r.arms, 'aim');
  s.go(1, 4.6); assert.equal(s.r.arms, 'ready');
  s.f.refilling = true; s.go(0.1, 4.6); assert.deepEqual([s.r.body, s.r.arms], ['run', 'reload']); s.f.refilling = false;
  s.f.weapon = 1; s.go(0.05, 4.6); assert.equal(s.r.arms, 'switch'); s.go(0.5, 4.6); assert.equal(s.r.arms, 'ready');
  s.p.swipe = 0.3; s.r.on({ t: 'shoot', weapon: 0 } as never); s.go(0.05, 4.6); assert.deepEqual([s.r.body, s.r.arms], ['run', 'swipe'], 'sapuan menang atas tembakan');
  s.p.roll = 0.3; s.go(0.05, 8); assert.deepEqual([s.r.body, s.r.arms], ['roll', 'free']);
  s.f.state = 'lost'; s.go(0.05); assert.equal(s.r.body, 'dead', 'kalah memotong guling');
  s.r.on({ t: 'shoot', weapon: 0 } as never); s.p.grounded = false; s.p.vy = 5; s.go(0.1); assert.deepEqual([s.r.body, s.r.arms], ['dead', 'free']);
  assert.ok(RANK.dead > RANK.cheer && RANK.cheer > RANK.roll && RANK.roll > RANK.jump && RANK.jump > RANK.run);
  s.r.reset(); s.p.roll = s.p.swipe = 0; s.p.grounded = true; s.p.vy = 0; s.f.state = 'play'; s.go(0.3); assert.equal(s.r.body, 'idle', 'mengulang area mengembalikan pose');
});

test('semua peralihan menyatu: tidak ada tulang yang meloncat antar gambar', () => {
  const s = new Stand(), P = (): Bones => bones(s.r), watch = ['head', 'chest', 'hips', 'foreL', 'foreR', 'footL', 'footR'], last = new Map<string, THREE.Vector3>();
  let worst = 0, who = '';
  const look = (limit: number, what: string): void => {
    const inv = new THREE.Matrix4().copy(s.r.root.matrixWorld).invert();
    for (const b of watch) {
      const q = at(P()[b]!).applyMatrix4(inv), l = last.get(b);
      assert.ok(Number.isFinite(q.x + q.y + q.z) && q.length() < 3.2, `${what}: ${b} ${q.toArray()}`);
      if (l) { const d = l.distanceTo(q); if (d > worst) { worst = d; who = `${what}: ${b}`; } assert.ok(d < (b.startsWith('foot') ? 0.32 : limit), `${what}: ${b} meloncat ${d.toFixed(3)} m`); }
      last.set(b, q);
    }
  };
  const go = (what: string, sec: number, v = 0, ang = 0, limit = 0.16): void => s.go(sec, v, ang, () => look(limit, what));
  go('diam', 0.6); go('jalan', 0.5, 1.4); go('lari', 0.5, 4.6); go('balik arah', 0.5, 4.6, Math.PI); go('menyamping', 0.5, 4.6, Math.PI / 2); go('lari cepat', 0.5, 8); go('berhenti', 0.5);
  s.f.aiming = true; go('bidik', 0.3); s.r.on({ t: 'shoot', weapon: 2 } as never); go('tembak', 0.4); s.f.aiming = false;
  s.r.on({ t: 'hurt', x: 1, z: 0 } as never, { x: 1, z: 0 }); go('kena', 0.4);
  for (const w of [1, 2, 0]) { s.f.weapon = w; go(`senjata ${w}`, 0.6); }
  s.f.refilling = true; go('isi ulang', 0.8); s.f.refilling = false;
  for (const x of ['lihat', 'putar', 'cek', 'ketuk', 'lambai', 'regang'] as const) { s.r.play(x); go(x, 2.6); }
  s.f.state = 'won'; go('menang', 4); s.r.reset(); last.clear(); s.f.state = 'play'; go('ulang', 0.4); s.f.state = 'lost'; go('kalah', 2);
  if (process.env.UKUR) console.log('gerak terbesar per gambar', worst.toFixed(3), who);
  assert.ok(worst > 0.01, `gerak terbesar ${worst.toFixed(3)} (${who})`);
});

test('diam tetap hidup: bernapas, berkedip, dan bervariasi', () => {
  const s = new Stand(), P = bones(s.r), acts = new Set<string>(); let lo = 9, hi = -9, blinks = 0, shut = false;
  s.go(60, 0, 0, () => {
    const y = at(P.chest!).y; lo = Math.min(lo, y); hi = Math.max(hi, y);
    const now = P.lids!.scale.y > 0.7; if (now && !shut) blinks++; shut = now;
    if (s.r.idling) acts.add(s.r.idling);
  });
  assert.ok(hi - lo > 0.004 && hi - lo < 0.2, `dada bergerak ${(hi - lo).toFixed(3)} m`);
  assert.ok(blinks > 8 && blinks < 60, `${blinks} kedipan per menit`);
  assert.ok(acts.size >= 2, [...acts].join());
});

test('ganti pakaian saat bergerak tidak memutus pose', () => {
  const s = new Stand(); s.go(0.7, 4.6);
  for (const o of OUTFITS) { const a = at(bones(s.r).head!); s.r.dress(o.look); s.go(1 / 60, 4.6); assert.ok(at(bones(s.r).head!).distanceTo(a) < 0.25, o.id); }
});

test('permainan sungguhan: kaki Rona menapak selama bot menamatkan level', async () => {
  const sim = new Sim(await loadLevel(2), { assist: false }), bot = new Bot(sim), r = new Rona(false, PAINT), feet = new Feet(), seen = new Set<string>();
  const f = { p: sim.player, x: 0, y: 0, z: 0, yaw: 0, pitch: 0, state: sim.state, weapon: 0, aiming: false, refilling: false, tanks: sim.tanks, hearts: 3, ground: (() => 0) as Ground, stage: false } as RonaFrame;
  for (let i = 0; i < 60 * 60 && sim.state === 'play'; i++) {
    const inp = bot.think(1 / 60); sim.step(1 / 60, inp);
    for (const e of sim.events) r.on(e); sim.events = [];
    const p = sim.player; f.x = p.x; f.y = p.y + p.lift; f.z = p.z; f.yaw = p.yaw; f.aiming = inp.fire; f.refilling = sim.refilling; f.state = sim.state;
    r.root.position.set(f.x, f.y, f.z); r.root.rotation.y = f.yaw; r.update(1 / 60, f); r.root.updateMatrixWorld(true);
    seen.add(r.body); if (p.y === 0 && ['idle', 'walk', 'run', 'sprint'].includes(r.body)) feet.read(r, 1 / 60);
  }
  const s = feet.slip.sort((a, b) => a - b), q = s[Math.floor(s.length * 0.99)]!;
  if (process.env.UKUR) console.log('geser p50/p99/maks', s[s.length >> 1]!.toFixed(3), q.toFixed(3), s.at(-1)!.toFixed(3), s.length, [...seen].join());
  assert.ok(s.length > 500); assert.ok(q < 0.05, `99% tapakan bergeser di bawah ${q.toFixed(3)} m/s`);
});

const hold = (s: Sim): SimInput => ({ mx: 0, mz: 0, yaw: s.player.yaw, pitch: 0, fire: false });
const sane = (root: THREE.Object3D, parts: Bones, what: string): void => {
  root.updateMatrixWorld(true);
  for (const [k, b] of Object.entries(parts)) for (const v of b.matrixWorld.elements) assert.ok(Number.isFinite(v) && Math.abs(v) < 500, `${what}: ${k}`);
};

test('musuh: setiap serangan punya gerak, angkanya wajar, dan kaki tidak meluncur', async () => {
  for (const kind of ['kelabu', 'pelompat', 'tameng', 'bunglon', 'papan'] as EnemyKind[]) {
    const s = new Sim(await loadLevel(1), { assist: false, demo: true }), rig = enemyRig(kind, new THREE.MeshBasicMaterial()), e = s.spawn(kind, 1, { x: s.player.x, z: s.player.z - 6 }), a = new EnemyAnim(kind, rig);
    const seen = new Set<string>(), body = new Set<string>(), slip: number[] = [], last: THREE.Vector3[] = [], was: boolean[] = [];
    const legs = kind === 'bunglon' ? ['legFL', 'legFR', 'legBL', 'legBR'] : ['legL', 'legR'];
    for (let i = 0; i < 60 * 24; i++) {
      s.hearts = 3; s.player.inv = 9; s.step(1 / 60, hold(s)); s.events = [];
      rig.root.position.set(e.x, e.y, e.z); a.update(1 / 60, e, flat); sane(rig.root, rig.parts, `${kind} ${e.state}`);
      seen.add(e.jump ? 'lompat' : e.state); if (i % 10 === 0) body.add((rig.parts.body ?? rig.parts.head ?? rig.root).matrixWorld.elements.slice(0, 11).map(v => v.toFixed(2)).join());
      a.gait?.feet.forEach((f, j) => { const q = at(rig.parts[legs[j]!]!); if (f.down && was[j] && e.born <= 0) slip.push(Math.hypot(q.x - last[j]!.x, q.z - last[j]!.z) * 60); last[j] = q; was[j] = f.down; });
    }
    if (kind === 'papan') continue;
    assert.ok(seen.size >= 2, `${kind}: ${[...seen]}`); assert.ok(body.size > 20, `${kind} bergerak`);
    if (a.gait) { slip.sort((x, y) => x - y); assert.ok(slip[Math.floor(slip.length * 0.98)]! < 0.1, `${kind} meluncur ${slip[Math.floor(slip.length * 0.98)]!.toFixed(3)} m/s`); }
  }
});

test('bos: semua babak bergerak, dan yang luluh tidak pernah tumbuh lagi', async () => {
  for (const id of [4, 8, 12]) {
    const s = new Sim(await loadLevel(id), { assist: false }), n = s.layout.areas.length - 1, door = s.layout.areas[n]!.entrance;
    s.player.x = door.x; s.player.z = door.z; (s as unknown as { enterArea(i: number): void }).enterArea(n);
    const b = s.boss!, rig = bossRig(b.kind, new THREE.MeshBasicMaterial()), arm = partRig(b.kind, new THREE.MeshBasicMaterial()), a = new BossAnim(b.kind, rig), seen = new Set<string>();
    let tall = 9, melted = 0;
    for (let i = 0; i < 60 * 90 && s.boss; i++) {
      s.hearts = 3; s.player.inv = 9; s.enemies = []; s.step(1 / 60, hold(s)); s.events = [];
      if (i > 60 * 14 && i % 20 === 0) { b.rage = 0; const t = b.targets().find(q => !(q as { hidden?: boolean }).hidden); if (t) b.hit((t as unknown as { part: number }).part, t.pig, 1, t.x, t.y, t.z); }
      a.update(1 / 60, b, flat); partPose(arm, b.kind, i / 60, 0, 0); sane(rig.root, rig.parts, `${b.kind} ${b.state}`); sane(arm.root, arm.parts, `${b.kind} bagian`);
      seen.add(b.state);
      if (b.state === 'melt') { melted++; assert.ok(rig.root.scale.y <= tall + 0.02, `${b.kind} tumbuh dari ${tall.toFixed(2)} ke ${rig.root.scale.y.toFixed(2)}`); tall = Math.min(tall, rig.root.scale.y); }
    }
    for (const q of ['intro', 'wind', 'act', 'melt']) assert.ok(seen.has(q), `${b.kind}: ${q}`);
    assert.ok(melted > 30 && tall < 0.1, `${b.kind} luluh sampai ${tall.toFixed(2)}`);
  }
});
