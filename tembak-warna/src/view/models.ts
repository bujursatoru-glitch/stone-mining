import * as THREE from 'three';
import type { BossKind, EnemyKind } from '../sim/level.ts';

const M = new THREE.Matrix4(), Q = new THREE.Quaternion(), E = new THREE.Euler();
type Vec = [number, number, number];

/** Low-poly model assembled from primitives with one colour per piece. */
export class Kit {
  private pos: number[] = [];
  private nor: number[] = [];
  private col: number[] = [];
  add(g: THREE.BufferGeometry, color: THREE.ColorRepresentation, p: Vec, s: Vec | number = 1, r: Vec = [0, 0, 0]): this {
    const src = (g.index ? g.toNonIndexed() : g).getAttribute('position'), c = new THREE.Color(color);
    const sc = typeof s === 'number' ? new THREE.Vector3(s, s, s) : new THREE.Vector3(...s);
    M.compose(new THREE.Vector3(...p), Q.setFromEuler(E.set(...r)), sc);
    const v = [new THREE.Vector3(), new THREE.Vector3(), new THREE.Vector3()], n = new THREE.Vector3(), e = new THREE.Vector3();
    for (let i = 0; i < src.count; i += 3) {
      v.forEach((q, k) => q.fromBufferAttribute(src, i + k).applyMatrix4(M));
      n.subVectors(v[1]!, v[0]!).cross(e.subVectors(v[2]!, v[0]!));
      if (n.lengthSq() < 1e-14) continue;
      n.normalize();
      for (const q of v) { this.pos.push(q.x, q.y, q.z); this.nor.push(n.x, n.y, n.z); this.col.push(c.r, c.g, c.b); }
    }
    return this;
  }
  build(): THREE.BufferGeometry {
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(this.pos, 3));
    g.setAttribute('normal', new THREE.Float32BufferAttribute(this.nor, 3));
    g.setAttribute('color', new THREE.Float32BufferAttribute(this.col, 3));
    return g;
  }
}

const ball = new THREE.IcosahedronGeometry(1, 1), ball2 = new THREE.IcosahedronGeometry(1, 2), rock = new THREE.IcosahedronGeometry(1, 0);
const cyl = new THREE.CylinderGeometry(1, 1, 1, 10), cone = new THREE.ConeGeometry(1, 1, 8), box = new THREE.BoxGeometry(1, 1, 1);
const coat = new THREE.CylinderGeometry(0.62, 1, 1, 9), hat = new THREE.CylinderGeometry(0.72, 1, 1, 10), ring = new THREE.TorusGeometry(1, 0.2, 5, 12);
const WHITE = '#ffffff', INK = '#050506';

/** Eyes look toward -z, the direction every model faces. */
function eyes(k: Kit, y: number, z: number, gap: number, s: number): Kit {
  for (const x of [-gap, gap]) k.add(ball, WHITE, [x, y, z], [s, s * 1.15, s * 0.6]).add(ball, INK, [x * 0.92, y - s * 0.1, z - s * 0.45], [s * 0.5, s * 0.6, s * 0.35]);
  return k;
}

export interface Rig { root: THREE.Group; parts: Record<string, THREE.Object3D> }
type Mat = THREE.Material;
function rig(m: Mat, pieces: Record<string, [THREE.BufferGeometry, Vec]>): Rig {
  const root = new THREE.Group(), parts: Record<string, THREE.Object3D> = {};
  for (const [name, [g, p]] of Object.entries(pieces)) {
    const mesh = new THREE.Mesh(g, m);
    mesh.position.set(...p); mesh.castShadow = true;
    parts[name] = mesh; root.add(mesh);
  }
  return { root, parts };
}

const cache = new Map<string, THREE.BufferGeometry>();
const geo = (key: string, make: () => Kit): THREE.BufferGeometry => { let g = cache.get(key); if (!g) { g = make().build(); cache.set(key, g); } return g; };

/** Four enemies with four silhouettes: drop, spring, wall, and long tail. */
export function enemyRig(kind: EnemyKind, m: Mat): Rig {
  switch (kind) {
    case 'kelabu': return rig(m, {
      body: [geo('kel', () => eyes(new Kit().add(ball2, '#8c8f95', [0, 0.62, 0], [0.56, 0.55, 0.52]).add(cone, '#8c8f95', [0.05, 1.28, 0.05], [0.36, 0.7, 0.36], [0.18, 0, -0.12])
        .add(ball, '#7c7f86', [0.16, 1.62, 0.16], 0.12).add(box, '#5c5f66', [0, 0.36, -0.49], [0.26, 0.05, 0.06]), 0.78, -0.46, 0.2, 0.15)), [0, 0.12, 0]],
      legL: [geo('kelL', () => new Kit().add(ball, '#6b6e75', [0, 0.1, -0.05], [0.17, 0.12, 0.23])), [-0.25, 0, 0]],
      legR: [geo('kelL', () => new Kit()), [0.25, 0, 0]],
    });
    case 'pelompat': return rig(m, {
      body: [geo('pel', () => eyes(new Kit().add(ball2, '#94979d', [0, 0.35, 0], [0.4, 0.44, 0.38]).add(cone, '#84878e', [-0.2, 1.02, 0.05], [0.11, 0.85, 0.11], [0.2, 0, 0.22]).add(cone, '#84878e', [0.2, 1.02, 0.05], [0.11, 0.85, 0.11], [0.2, 0, -0.22])
        .add(ball, '#b8babf', [0, 0.22, -0.25], [0.25, 0.22, 0.18]), 0.48, -0.31, 0.17, 0.14)), [0, 0.95, 0]],
      spring: [geo('spr', () => { const k = new Kit(); for (let i = 0; i < 5; i++) k.add(ring, i % 2 ? '#74777e' : '#a4a7ad', [0, 0.14 + i * 0.17, 0], [0.24 - i * 0.012, 0.24 - i * 0.012, 0.3], [Math.PI / 2 + 0.16, 0, 0]); return k.add(cyl, '#5c5f66', [0, 0.04, 0], [0.36, 0.09, 0.36]); }), [0, 0, 0]],
    });
    case 'tameng': return rig(m, {
      body: [geo('tam', () => eyes(new Kit().add(box, '#808389', [0, 0.72, 0.12], [1.05, 0.95, 0.7]).add(cyl, '#6d7077', [0, 1.3, 0.1], [0.42, 0.34, 0.4]).add(box, '#6d7077', [-0.62, 0.85, 0], [0.24, 0.34, 0.6]).add(box, '#6d7077', [0.62, 0.85, 0], [0.24, 0.34, 0.6])
        .add(box, '#4d5057', [0, 1.5, 0.1], [0.7, 0.1, 0.66]), 1.34, -0.28, 0.17, 0.12)), [0, 0, 0]],
      shield: [geo('shd', () => { const k = new Kit().add(new THREE.CylinderGeometry(1, 1, 1, 6), '#a9acb2', [0, 0, 0], [0.92, 0.14, 0.92], [Math.PI / 2, 0, 0]).add(new THREE.CylinderGeometry(1, 1, 1, 6), '#6a6d74', [0, 0, -0.06], [0.72, 0.12, 0.72], [Math.PI / 2, 0, 0]); for (let i = 0; i < 6; i++) { const t = (i / 6) * Math.PI * 2 + Math.PI / 6; k.add(rock, '#d5d7db', [Math.cos(t) * 0.76, Math.sin(t) * 0.76, -0.1], 0.07); } return k; }), [0, 0.8, -0.62]],
      legL: [geo('tamL', () => new Kit().add(box, '#5c5f66', [0, 0.13, 0], [0.32, 0.27, 0.46])), [-0.3, 0, 0.1]],
      legR: [geo('tamL', () => new Kit()), [0.3, 0, 0.1]],
    });
    case 'bunglon': return rig(m, {
      body: [geo('bun', () => {
        const k = new Kit().add(ball2, '#90939a', [0, 0.62, 0.1], [0.36, 0.38, 0.72]).add(ball2, '#9b9ea4', [0, 0.82, -0.62], [0.32, 0.28, 0.36]).add(cone, '#7b7e85', [0, 1.2, -0.42], [0.09, 0.5, 0.34], [-0.55, 0, 0]);
        for (let i = 0; i < 4; i++) k.add(cone, '#74777e', [0, 1.02 - i * 0.05, -0.12 + i * 0.22], [0.06, 0.22, 0.09]);
        for (const x of [-0.29, 0.29]) k.add(cone, '#a9acb2', [x, 0.94, -0.7], [0.17, 0.26, 0.17], [0, 0, x > 0 ? -1.25 : 1.25]).add(ball, WHITE, [x * 1.3, 0.96, -0.72], 0.11).add(ball, INK, [x * 1.52, 0.96, -0.78], 0.06);
        for (const x of [-0.32, 0.32]) for (const z of [-0.3, 0.45]) k.add(box, '#6d7077', [x, 0.2, z], [0.13, 0.42, 0.15], [0, 0, x > 0 ? 0.25 : -0.25]);
        return k;
      }), [0, 0, 0]],
      tail: [geo('tail', () => { const k = new Kit(); for (let i = 0; i < 15; i++) { const t = i * 0.52, r = 0.46 - i * 0.026; k.add(ball, i % 2 ? '#85888f' : '#a0a3a9', [0, 0.35 + Math.sin(t - 1.6) * r + 0.1, 0.42 + Math.cos(t - 1.6) * r], 0.15 - i * 0.007); } return k; }), [0, 0.35, 0.5]],
    });
    case 'papan': return rig(m, {
      body: [geo('pap', () => new Kit().add(box, '#7a6a5a', [0, 0.45, 0.06], [0.12, 0.9, 0.12]).add(box, '#5f5347', [0, 0.05, 0], [0.9, 0.1, 0.5]).add(cyl, '#d2d4d8', [0, 1.35, 0], [0.78, 0.12, 0.78], [Math.PI / 2, 0, 0]).add(cyl, '#8a8d93', [0, 1.35, -0.05], [0.55, 0.1, 0.55], [Math.PI / 2, 0, 0]).add(cyl, '#d2d4d8', [0, 1.35, -0.1], [0.28, 0.1, 0.28], [Math.PI / 2, 0, 0])), [0, 0, 0]],
    });
  }
}

export function bossRig(kind: BossKind, m: Mat): Rig {
  switch (kind) {
    case 'merpati': return rig(m, { // a stone pigeon still attached to a chunk of its plinth
      body: [geo('mer', () => eyes(new Kit().add(ball2, '#8f9298', [0, 1.75, 0.15], [1.25, 1.2, 1.5]).add(ball2, '#a3a6ac', [0, 1.85, -0.75], [0.95, 0.95, 0.75]).add(cyl, '#7b7e85', [0, 2.75, -0.75], [0.52, 0.9, 0.52], [0.25, 0, 0]).add(ball2, '#969aa0', [0, 3.35, -0.95], [0.66, 0.62, 0.68])
        .add(cone, '#5c5f66', [0, 3.2, -1.7], [0.2, 0.6, 0.2], [-Math.PI / 2 - 0.2, 0, 0]).add(ball, '#c2c5ca', [0, 3.38, -1.5], [0.22, 0.13, 0.15]).add(box, '#7b7e85', [0, 1.75, 1.75], [0.95, 0.2, 1.3], [0.35, 0, 0]).add(rock, '#6d7077', [0.5, 2.9, 0.4], 0.24).add(rock, '#6d7077', [-0.7, 2.6, 0.6], 0.2), 3.5, -1.35, 0.4, 0.2)), [0, 0, 0]],
      wingL: [geo('wgL', () => new Kit().add(ball2, '#7b7e85', [-0.15, -0.35, 0.3], [0.25, 0.75, 1.25], [0.25, 0, 0]).add(box, '#676a71', [-0.2, -0.65, 1.05], [0.16, 0.35, 1.1], [0.35, 0, 0])), [-1.15, 2.2, 0]],
      wingR: [geo('wgR', () => new Kit().add(ball2, '#7b7e85', [0.15, -0.35, 0.3], [0.25, 0.75, 1.25], [0.25, 0, 0]).add(box, '#676a71', [0.2, -0.65, 1.05], [0.16, 0.35, 1.1], [0.35, 0, 0])), [1.15, 2.2, 0]],
      base: [geo('plt', () => new Kit().add(cyl, '#a9a49a', [0, 0.28, 0], [1.25, 0.56, 1.25]).add(cyl, '#8f8a80', [0, 0.6, 0], [0.95, 0.16, 0.95])), [0, 0, 0]],
    });
    case 'lampion': return rig(m, {
      body: [geo('lam', () => {
        const k = new Kit();
        for (let i = 0; i < 6; i++) { const t = (i + 0.5) / 6, r = 0.62 + Math.sin(t * Math.PI) * 0.85; k.add(cyl, i % 2 ? '#8b8e94' : '#a7aab0', [0, 1.5 + i * 0.36, 0], [r, 0.38, r]); }
        k.add(cyl, '#5c5f66', [0, 1.34, 0], [0.62, 0.16, 0.62]).add(cyl, '#5c5f66', [0, 3.62, 0], [0.62, 0.16, 0.62]).add(cone, '#74777e', [0, 4.05, 0], [1.15, 0.75, 1.15]).add(ball, '#c2c5ca', [0, 4.5, 0], 0.16);
        for (const x of [-0.95, 0.95]) k.add(ball, '#c2c5ca', [x * 0.62, 2.3, -1.28], [0.2, 0.12, 0.1]);
        k.add(box, '#4d5057', [0, 2.12, -1.44], [0.42, 0.09, 0.1]);
        return eyes(k, 2.75, -1.32, 0.42, 0.24);
      }), [0, 0, 0]],
      skirt: [geo('skr', () => { const k = new Kit(); for (let i = 0; i < 10; i++) { const t = (i / 10) * Math.PI * 2; k.add(box, i % 2 ? '#94979d' : '#74777e', [Math.cos(t) * 0.45, -0.45, Math.sin(t) * 0.45], [0.16, 0.95, 0.06], [0, -t + Math.PI / 2, 0]); } return k; }), [0, 1.3, 0]],
    });
    case 'mandor': return rig(m, {
      body: [geo('man', () => {
        const k = new Kit().add(box, '#7f8289', [0, 1.95, 0], [2.7, 2.1, 2]).add(box, '#5c5f66', [0, 0.95, 0], [2.9, 0.25, 2.2]).add(box, '#94979d', [0, 3.05, 0], [2.9, 0.25, 2.2]);
        k.add(box, '#2c2e33', [0, 1.45, -1.02], [1.5, 0.6, 0.1]);
        for (let i = 0; i < 5; i++) k.add(box, '#a7aab0', [-0.6 + i * 0.3, 1.45, -1.1], [0.09, 0.6, 0.06]);
        for (const x of [-1.2, 1.2]) for (const y of [1.15, 2.8]) k.add(rock, '#c2c5ca', [x, y, -1.03], 0.1);
        k.add(box, '#5c5f66', [-0.5, 2.78, -1.08], [0.62, 0.14, 0.1], [0, 0, -0.25]).add(box, '#5c5f66', [0.5, 2.78, -1.08], [0.62, 0.14, 0.1], [0, 0, 0.25]);
        k.add(hat, '#c2c5ca', [0, 3.42, -0.55], [0.75, 0.5, 0.7]).add(cyl, '#c2c5ca', [0, 3.2, -0.62], [1, 0.08, 0.95]);
        return eyes(k, 2.4, -1.02, 0.5, 0.26);
      }), [0, 0, 0]],
      armL: [geo('arL', () => new Kit().add(cyl, '#6d7077', [0, -0.55, 0], [0.22, 1.3, 0.22]).add(ball, '#94979d', [0, -1.25, -0.05], 0.42)), [-1.62, 2.5, 0]],
      armR: [geo('arL', () => new Kit()), [1.62, 2.5, 0]],
      legL: [geo('lgM', () => new Kit().add(box, '#4d5057', [0, 0.42, 0], [0.75, 0.85, 1.1]).add(box, '#6d7077', [0, 0.12, -0.12], [0.9, 0.25, 1.4])), [-0.8, 0, 0]],
      legR: [geo('lgM', () => new Kit()), [0.8, 0, 0]],
    });
  }
}

/** A boss's detachable weak point: a small lantern or a chimney. */
export function partGeometry(kind: BossKind): THREE.BufferGeometry {
  if (kind === 'lampion') return geo('p-lam', () => { const k = new Kit(); for (let i = 0; i < 4; i++) { const r = [0.36, 0.56, 0.56, 0.36][i]!; k.add(cyl, i % 2 ? '#a7aab0' : '#8b8e94', [0, -0.42 + i * 0.28, 0], [r, 0.29, r]); } return k.add(cyl, '#5c5f66', [0, 0.62, 0], [0.3, 0.12, 0.3]).add(cyl, '#5c5f66', [0, -0.62, 0], [0.3, 0.12, 0.3]).add(box, '#94979d', [0, -0.9, 0], [0.08, 0.5, 0.08]); });
  return geo('p-man', () => new Kit().add(cyl, '#8b8e94', [0, -0.35, 0], [0.4, 1.6, 0.4]).add(cyl, '#c2c5ca', [0, 0.35, 0], [0.52, 0.3, 0.52]).add(cyl, '#1b1c1f', [0, 0.51, 0], [0.36, 0.04, 0.36]).add(cyl, '#6d7077', [0, -0.2, 0], [0.45, 0.14, 0.45]));
}

export interface Look { coat: string; trim: string; skin: string; pants: string }
export const DEFAULT_LOOK: Look = { coat: '#f7f1e3', trim: '#26324a', skin: '#b97a4b', pants: '#3a4a6b' };

/** Rona: raincoat, bucket hat in the loaded colour, three paint vials on the back. */
export class PlayerModel {
  readonly root = new THREE.Group();
  readonly tint: THREE.MeshStandardMaterial | THREE.MeshLambertMaterial;
  private readonly body = new THREE.Group();
  private readonly legs: THREE.Object3D[] = [];
  private readonly arms = new THREE.Group();
  private readonly vials: THREE.Mesh[] = [];
  private readonly mats: THREE.Material[] = [];
  private kick = 0;
  private phase = 0;

  constructor(low: boolean, paints: [string, string, string], look: Look = DEFAULT_LOOK) {
    const mk = (o: THREE.MeshLambertMaterialParameters): THREE.MeshStandardMaterial | THREE.MeshLambertMaterial => { const m = low ? new THREE.MeshLambertMaterial(o) : new THREE.MeshStandardMaterial({ ...o, roughness: 0.6 }); this.mats.push(m); return m; };
    const base = mk({ vertexColors: true });
    this.tint = mk({ color: '#ffffff' });
    const add = (g: THREE.BufferGeometry, m: THREE.Material, parent: THREE.Object3D, p: Vec): THREE.Mesh => { const q = new THREE.Mesh(g, m); q.position.set(...p); q.castShadow = true; parent.add(q); return q; };
    this.root.add(this.body);
    add(new Kit().add(coat, look.coat, [0, 0.78, 0], [0.38, 0.62, 0.32]).add(box, look.trim, [0, 0.8, -0.27], [0.05, 0.5, 0.05]).add(cyl, look.trim, [0, 0.5, 0], [0.375, 0.05, 0.315])
      .add(ball2, look.skin, [0, 1.28, 0], [0.24, 0.25, 0.23]).add(ball, '#2a1c14', [0, 1.33, 0.07], [0.255, 0.22, 0.2]).add(coat, look.coat, [0, 1.09, 0.03], [0.27, 0.14, 0.25])
      .add(box, look.trim, [0, 0.95, 0.27], [0.44, 0.42, 0.12]).add(box, look.trim, [0, 1.2, 0.33], [0.46, 0.05, 0.18]).add(box, look.trim, [0, 0.76, 0.35], [0.46, 0.05, 0.2]).build(), base, this.body, [0, 0, 0]);
    add(new Kit().add(hat, WHITE, [0, 1.53, 0], [0.27, 0.22, 0.27]).add(coat, WHITE, [0, 1.42, 0], [0.42, 0.1, 0.42]).build(), this.tint, this.body, [0, 0, 0]);
    paints.forEach((c, i) => {
      const x = -0.15 + i * 0.15;
      const m = mk({ color: c, emissive: c, emissiveIntensity: 0.25 });
      const v = add(new THREE.CylinderGeometry(0.058, 0.058, 0.38, 8).translate(0, 0.19, 0), m, this.body, [x, 0.79, 0.4]);
      this.vials.push(v);
    });
    for (const x of [-0.15, 0.15]) this.legs.push(add(new Kit().add(cyl, look.pants, [0, -0.14, 0], [0.11, 0.3, 0.11]).build(), base, this.body, [x, 0.48, 0]));
    this.legs.forEach(l => add(new Kit().add(box, WHITE, [0, -0.36, -0.04], [0.2, 0.2, 0.31]).build(), this.tint, l, [0, 0, 0]));
    this.body.add(this.arms);
    this.arms.position.set(0, 1.0, 0);
    add(new Kit().add(cyl, look.coat, [0.31, -0.02, -0.18], [0.085, 0.42, 0.085], [1.25, 0, 0.12]).add(cyl, look.coat, [-0.12, -0.05, -0.27], [0.08, 0.5, 0.08], [1.35, 0, -0.95]).add(ball, look.skin, [0.33, 0.03, -0.4], 0.085).add(ball, look.skin, [0.14, 0.03, -0.42], 0.08)
      .add(box, look.trim, [0.32, 0.1, -0.5], [0.13, 0.16, 0.42]).add(cyl, '#e9eef5', [0.32, 0.12, -0.78], [0.075, 0.22, 0.075], [Math.PI / 2, 0, 0]).add(cyl, look.trim, [0.32, 0.12, -0.9], [0.105, 0.07, 0.105], [Math.PI / 2, 0, 0]).build(), base, this.arms, [0, 0, 0]);
    add(new Kit().add(ball2, WHITE, [0.32, 0.29, -0.46], [0.12, 0.14, 0.12]).build(), this.tint, this.arms, [0, 0, 0]);
  }

  recoil(k: number): void { this.kick = Math.min(1, this.kick + k); }

  update(dt: number, s: { yaw: number; pitch: number; speed: number; tanks: readonly number[]; blink: boolean }): void {
    this.root.rotation.y = s.yaw;
    this.phase += dt * s.speed * 2.1;
    const run = Math.min(1, s.speed / 4), sw = Math.sin(this.phase) * 0.75 * run;
    this.legs[0]!.rotation.x = sw; this.legs[1]!.rotation.x = -sw;
    this.body.position.y = Math.abs(Math.cos(this.phase)) * 0.07 * run + Math.sin(this.phase * 0.2 + performance.now() * 0.002) * 0.008;
    this.body.rotation.z = Math.sin(this.phase) * 0.035 * run;
    this.kick *= Math.exp(-14 * dt);
    this.arms.rotation.x = s.pitch * 0.9 + this.kick * 0.16;
    this.arms.position.z = this.kick * 0.1;
    this.vials.forEach((v, i) => { v.scale.y = Math.max(0.03, s.tanks[i]! / 100); });
    this.root.visible = !s.blink;
  }
  dispose(): void { this.mats.forEach(m => m.dispose()); this.root.traverse(o => { if (o instanceof THREE.Mesh) o.geometry.dispose(); }); }
}
