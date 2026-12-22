import * as THREE from 'three';

const MAX = 420;
interface P { x: number; y: number; z: number; vx: number; vy: number; vz: number; g: number; life: number; T: number; s: number; c: THREE.Color; grow: number }

/** Droplets, ash puffs and sparks: one instanced mesh for all of them. */
export class Particles {
  readonly mesh: THREE.InstancedMesh;
  private readonly list: P[] = [];
  private readonly m = new THREE.Matrix4();
  private readonly q = new THREE.Quaternion();
  private readonly v = new THREE.Vector3();
  private readonly s = new THREE.Vector3();
  budget = 1;

  constructor() {
    this.mesh = new THREE.InstancedMesh(new THREE.IcosahedronGeometry(1, 0), new THREE.MeshLambertMaterial({ emissive: '#ffffff', emissiveIntensity: 0 }), MAX);
    this.mesh.frustumCulled = false;
    this.mesh.count = 0;
    this.mesh.instanceMatrix.setUsage(THREE.DynamicDrawUsage);
    this.mesh.setColorAt(0, new THREE.Color());
  }

  private push(p: P): void { if (this.list.length < MAX) this.list.push(p); }

  burst(x: number, y: number, z: number, color: THREE.Color, n: number, speed: number, size: number, up = 0.5, nx = 0, nz = 0): void {
    for (let i = 0; i < Math.ceil(n * this.budget); i++) {
      const a = Math.random() * 6.283, e = Math.random(), sp = speed * (0.35 + Math.random() * 0.75);
      this.push({ x, y, z, vx: Math.cos(a) * sp * (1 - e * 0.5) + nx * speed * 0.6, vy: sp * (up + e * 0.6), vz: Math.sin(a) * sp * (1 - e * 0.5) + nz * speed * 0.6, g: 14, life: 0.35 + Math.random() * 0.4, T: 0.7, s: size * (0.5 + Math.random() * 0.8), c: color, grow: 0 });
    }
  }
  puff(x: number, y: number, z: number, color: THREE.Color, n: number, size: number, spread = 0.5): void {
    for (let i = 0; i < Math.ceil(n * this.budget); i++) {
      const a = Math.random() * 6.283, r = Math.random() * spread;
      this.push({ x: x + Math.cos(a) * r, y: y + Math.random() * 0.4, z: z + Math.sin(a) * r, vx: Math.cos(a) * 0.9, vy: 0.7 + Math.random(), vz: Math.sin(a) * 0.9, g: -0.4, life: 0.5 + Math.random() * 0.4, T: 0.9, s: size * (0.6 + Math.random() * 0.6), c: color, grow: 1.4 });
    }
  }

  update(dt: number): void {
    let n = 0;
    for (let i = this.list.length - 1; i >= 0; i--) {
      const p = this.list[i]!;
      p.life -= dt;
      if (p.life <= 0 || p.y < -0.05) { this.list[i] = this.list[this.list.length - 1]!; this.list.pop(); }
    }
    for (const p of this.list) {
      p.vy -= p.g * dt; p.x += p.vx * dt; p.y += p.vy * dt; p.z += p.vz * dt;
      const k = Math.min(1, p.life / p.T * 1.6), s = p.s * (p.grow ? (1 + (1 - p.life / p.T) * p.grow) * k : k);
      this.v.set(p.x, p.y, p.z);
      this.s.set(s, s, s);
      this.mesh.setMatrixAt(n, this.m.compose(this.v, this.q, this.s));
      this.mesh.setColorAt(n, p.c);
      n++;
    }
    this.mesh.count = n;
    this.mesh.instanceMatrix.needsUpdate = true;
    if (this.mesh.instanceColor) this.mesh.instanceColor.needsUpdate = true;
  }
  clear(): void { this.list.length = 0; }
}
