import * as THREE from 'three';
import type { Sim } from '../sim/game.ts';
import { CELL } from '../sim/layout.ts';
import { hump, smooth, wrap } from './anim/motion.ts';
import { upload, type Particles } from './fx.ts';
import { Kit } from './kit.ts';
import type { Theme } from './themes/theme.ts';

interface Bird { x: number; y: number; z: number; yaw: number; state: 'duduk' | 'terbang' | 'pergi'; t: number; hop: number; tx: number; tz: number; vx: number; vy: number; vz: number; peck: number; flap: number }
const BIRDS = 6, MOTHS = 12;
const STEAM = new THREE.Color('#e4e2de');
const M = new THREE.Matrix4(), B = new THREE.Matrix4(), Q = new THREE.Quaternion(), E = new THREE.Euler(), P = new THREE.Vector3(), S = new THREE.Vector3(1, 1, 1);

/** Small things that live in the city without being part of the game: they never touch the simulation. */
export class Life {
  private readonly kind: Theme['life'];
  private readonly body: THREE.InstancedMesh | null = null;
  private readonly wings: THREE.InstancedMesh | null = null;
  private readonly birds: Bird[] = [];
  private readonly spots: [number, number, number][] = [];
  private steam = 0;
  private area = -1;

  constructor(kind: Theme['life'], sim: Sim, scene: THREE.Scene, low: boolean) {
    this.kind = kind;
    if (kind === 'uap') {
      for (const b of sim.layout.boxes) if (b.kind === 'gedung' || b.kind === 'ikon') this.spots.push([(b.x0 + b.x1) / 2, b.y1 + (b.kind === 'ikon' ? 1.6 : 1.1), (b.z0 + b.z1) / 2]);
      return;
    }
    const n = kind === 'burung' ? BIRDS : MOTHS;
    const mat = kind === 'burung' ? new THREE.MeshLambertMaterial({ vertexColors: true }) : new THREE.MeshBasicMaterial({ vertexColors: true, toneMapped: false });
    if (kind === 'burung') {
      const g = new Kit().block('#aeb4be', [0, 0.17, 0], [0.16, 0.15, 0.28], 0.02).block('#7d8796', [0, 0.29, -0.13], [0.12, 0.13, 0.13], 0.015).block('#f0a52b', [0, 0.27, -0.22], [0.04, 0.03, 0.07], 0)
        .block('#6b7482', [0, 0.18, 0.2], [0.11, 0.04, 0.16], 0).block('#e0483e', [-0.04, 0.05, 0], [0.02, 0.1, 0.02], 0).block('#e0483e', [0.04, 0.05, 0], [0.02, 0.1, 0.02], 0).block('#11131a', [0, 0.3, -0.15], [0.125, 0.03, 0.03], 0).build();
      this.body = new THREE.InstancedMesh(g, mat, n);
      this.body.castShadow = !low;
    } else for (const b of sim.layout.boxes) if (b.kind === 'lampu' || b.kind === 'pohon' || b.kind === 'kios') this.spots.push([(b.x0 + b.x1) / 2, b.kind === 'kios' ? b.y1 + 0.5 : 3, (b.z0 + b.z1) / 2]);
    const wing = kind === 'burung' ? new Kit().block('#8b93a1', [0.13, 0, 0.02], [0.26, 0.03, 0.2], 0).build() : new Kit().block('#ffe9a8', [0.045, 0, 0], [0.09, 0.012, 0.08], 0).build();
    this.wings = new THREE.InstancedMesh(wing, mat, n * 2);
    for (const m of [this.body, this.wings]) if (m) { m.frustumCulled = false; m.instanceMatrix.setUsage(THREE.DynamicDrawUsage); scene.add(m); }
    if (kind === 'burung') for (let i = 0; i < n; i++) this.birds.push({ x: 0, y: -9, z: 0, yaw: Math.random() * 6, state: 'pergi', t: 0, hop: 0, tx: 0, tz: 0, vx: 0, vy: 0, vz: 0, peck: 0, flap: 0 });
  }
  dispose(): void { for (const m of [this.body, this.wings]) if (m) { m.removeFromParent(); m.geometry.dispose(); (m.material as THREE.Material).dispose(); m.dispose(); } }

  /** A free patch of ground in the current area, away from the player; false when none turned up this time. */
  private spot(sim: Sim, b: Bird, far: number): boolean {
    const a = sim.info(), x = (a.cx0 + 0.5 + Math.random() * (a.cx1 - a.cx0)) * CELL, z = (a.cz0 + 0.5 + Math.random() * (a.cz1 - a.cz0)) * CELL;
    if (Math.hypot(x - sim.player.x, z - sim.player.z) < far) return false;
    for (const k of sim.near) if (k.solid && x > k.x0 - 0.4 && x < k.x1 + 0.4 && z > k.z0 - 0.4 && z < k.z1 + 0.4) return false;
    b.tx = x; b.tz = z;
    return true;
  }
  /** Loud things nearby send the birds up. */
  scare(x: number, z: number, r: number): void { for (const b of this.birds) if (b.state === 'duduk' && Math.hypot(b.x - x, b.z - z) < r) this.launch(b, x, z); }
  private launch(b: Bird, x: number, z: number): void {
    const a = Math.atan2(b.x - x, b.z - z) + (Math.random() - 0.5);
    b.state = 'terbang'; b.t = 0; b.vx = Math.sin(a) * 4.5; b.vz = Math.cos(a) * 4.5; b.vy = 3.4 + Math.random() * 1.4;
  }

  update(dt: number, sim: Sim, fx: Particles, time: number): void {
    const p = sim.player;
    if (this.kind === 'uap') {
      if ((this.steam -= dt) > 0 || !this.spots.length) return;
      this.steam = 0.16;
      const s = this.spots[Math.floor(Math.random() * this.spots.length)]!;
      if (Math.hypot(s[0] - p.x, s[2] - p.z) < 26) fx.steam(s[0], s[1], s[2], STEAM, 0.2);
      return;
    }
    if (this.kind === 'burung') this.flock(dt, sim, time); else this.moths(time);
  }

  private flock(dt: number, sim: Sim, time: number): void {
    const p = sim.player, quiet = !sim.boss;
    if (this.area !== sim.area) { this.area = sim.area; for (const b of this.birds) { b.state = 'pergi'; b.t = 0; b.y = -9; } }
    this.birds.forEach((b, i) => {
      b.t += dt;
      if (b.state === 'duduk') {
        const d = Math.hypot(p.x - b.x, p.z - b.z);
        if (d < 2.6 + (p.moving > 6 ? 1.4 : 0)) this.launch(b, p.x, p.z);
        // a few steps, a peck, a look around
        b.hop -= dt;
        if (b.hop <= 0) { b.hop = 0.5 + Math.random() * 1.8; if (Math.random() < 0.5) b.peck = 0.7; else { b.yaw += (Math.random() - 0.5) * 2; b.vx = -Math.sin(b.yaw) * 0.7; b.vz = -Math.cos(b.yaw) * 0.7; b.flap = 0.24; } }
        b.flap = Math.max(0, b.flap - dt); b.peck = Math.max(0, b.peck - dt);
        if (b.flap > 0) { b.x += b.vx * dt; b.z += b.vz * dt; }
        b.y = hump(b.flap / 0.24) * 0.06;
      } else if (b.state === 'terbang') {
        b.vy += (1.6 - b.vy) * dt; b.x += b.vx * dt; b.y += b.vy * dt; b.z += b.vz * dt;
        b.yaw += wrap(Math.atan2(-b.vx, -b.vz) - b.yaw) * Math.min(1, dt * 8);
        if (b.t > 3.6) { b.state = 'pergi'; b.t = -4 - Math.random() * 6; b.y = -9; }
      } else if (b.t > 0 && quiet) {
        // glide back in from above and settle
        if (b.y < -5) { if (!this.spot(sim, b, 6)) return; b.yaw = Math.random() * 6; b.x = b.tx + Math.sin(b.yaw) * 9; b.z = b.tz + Math.cos(b.yaw) * 9; b.y = 7; b.t = 0.001; b.vx = b.x; b.vz = b.z; }
        const k = Math.min(1, b.t / 2.2), e = smooth(k);
        b.x = b.vx + (b.tx - b.vx) * e; b.z = b.vz + (b.tz - b.vz) * e; b.y = 7 * (1 - e);
        if (k >= 1) { b.state = 'duduk'; b.t = 0; b.hop = 0.8; b.vx = b.vz = 0; b.y = 0; }
      }
      const fly = b.state !== 'duduk', beat = fly ? Math.sin(time * 26 + i) * 0.9 + 0.2 : -1.45, peck = b.peck > 0 ? Math.max(0, Math.sin((0.7 - b.peck) * 18)) * 0.75 : 0;
      B.compose(P.set(b.x, b.y, b.z), Q.setFromEuler(E.set(-peck + (fly ? 0.15 : 0), b.yaw, 0, 'YXZ')), S);
      this.body!.setMatrixAt(i, B);
      for (const s of [0, 1]) { M.compose(P.set(s ? -0.08 : 0.08, 0.22, 0), Q.setFromEuler(E.set(0, s ? Math.PI : 0, beat, 'YXZ')), S); this.wings!.setMatrixAt(i * 2 + s, M.premultiply(B)); }
    });
    upload(this.body!.instanceMatrix, BIRDS * 16); upload(this.wings!.instanceMatrix, BIRDS * 32);
  }

  private moths(time: number): void {
    if (!this.spots.length) { this.wings!.count = 0; return; }
    for (let i = 0; i < MOTHS; i++) {
      const s = this.spots[(i * 7) % this.spots.length]!, t = time * (1.1 + (i % 5) * 0.17) + i * 2.1, r = 0.55 + 0.25 * Math.sin(t * 0.7);
      B.compose(P.set(s[0] + Math.cos(t * 1.3) * r, s[1] + 0.2 + Math.sin(t * 2.1) * 0.35, s[2] + Math.sin(t * 1.7) * r), Q.setFromEuler(E.set(0, -t * 1.5, 0)), S);
      const beat = Math.sin(time * 34 + i) * 1.1;
      for (const w of [0, 1]) { M.compose(P.set(0, 0, 0), Q.setFromEuler(E.set(0, w ? Math.PI : 0, beat, 'YXZ')), S); this.wings!.setMatrixAt(i * 2 + w, M.premultiply(B)); }
    }
    upload(this.wings!.instanceMatrix, MOTHS * 32);
  }
}
