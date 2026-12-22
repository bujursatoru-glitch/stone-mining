import * as THREE from 'three';

const MAX = 420, N = 14;
// one row per particle: position 0-2, speed 3-5, gravity 6, life 7, full life 8, size 9, growth 10, colour 11-13
/** Droplets, ash puffs and sparks: one instanced mesh, one fixed block of numbers, nothing allocated while playing. */
export class Particles {
  readonly mesh: THREE.InstancedMesh;
  private readonly d = new Float32Array(MAX * N);
  private n = 0;
  budget = 1;

  constructor() {
    this.mesh = new THREE.InstancedMesh(new THREE.BoxGeometry(1.15, 1.15, 1.15), new THREE.MeshLambertMaterial({ emissive: '#ffffff', emissiveIntensity: 0 }), MAX);
    this.mesh.frustumCulled = false;
    this.mesh.count = 0;
    this.mesh.instanceMatrix.setUsage(THREE.DynamicDrawUsage);
    this.mesh.setColorAt(0, new THREE.Color());
  }
  get count(): number { return this.n; }

  private push(x: number, y: number, z: number, vx: number, vy: number, vz: number, g: number, life: number, T: number, s: number, grow: number, c: THREE.Color): void {
    if (this.n >= MAX) return;
    const d = this.d, o = this.n++ * N;
    d[o] = x; d[o + 1] = y; d[o + 2] = z; d[o + 3] = vx; d[o + 4] = vy; d[o + 5] = vz; d[o + 6] = g; d[o + 7] = life; d[o + 8] = T; d[o + 9] = s; d[o + 10] = grow; d[o + 11] = c.r; d[o + 12] = c.g; d[o + 13] = c.b;
  }

  burst(x: number, y: number, z: number, color: THREE.Color, n: number, speed: number, size: number, up = 0.5, nx = 0, nz = 0): void {
    for (let i = 0; i < Math.ceil(n * this.budget); i++) {
      const a = Math.random() * 6.283, e = Math.random(), sp = speed * (0.35 + Math.random() * 0.75);
      this.push(x, y, z, Math.cos(a) * sp * (1 - e * 0.5) + nx * speed * 0.6, sp * (up + e * 0.6), Math.sin(a) * sp * (1 - e * 0.5) + nz * speed * 0.6, 14, 0.35 + Math.random() * 0.4, 0.7, size * (0.5 + Math.random() * 0.8), 0, color);
    }
  }
  puff(x: number, y: number, z: number, color: THREE.Color, n: number, size: number, spread = 0.5): void {
    for (let i = 0; i < Math.ceil(n * this.budget); i++) {
      const a = Math.random() * 6.283, r = Math.random() * spread;
      this.push(x + Math.cos(a) * r, y + Math.random() * 0.4, z + Math.sin(a) * r, Math.cos(a) * 0.9, 0.7 + Math.random(), Math.sin(a) * 0.9, -0.4, 0.5 + Math.random() * 0.4, 0.9, size * (0.6 + Math.random() * 0.6), 1.4, color);
    }
  }
  /** Flat ring of dust running outward along the ground. */
  ring(x: number, y: number, z: number, color: THREE.Color, n: number, speed: number, size: number): void {
    const k = Math.ceil(n * this.budget), a0 = Math.random() * 6.283;
    for (let i = 0; i < k; i++) {
      const a = a0 + (i / k) * 6.283, v = speed * (0.8 + Math.random() * 0.4);
      this.push(x + Math.cos(a) * 0.25, y + 0.06, z + Math.sin(a) * 0.25, Math.cos(a) * v, 0.35 + Math.random() * 0.4, Math.sin(a) * v, 0.6, 0.3 + Math.random() * 0.2, 0.5, size * (0.7 + Math.random() * 0.5), 1.1, color);
    }
  }
  /** Paper that flutters down after a win. */
  confetti(x: number, y: number, z: number, color: THREE.Color): void {
    const a = Math.random() * 6.283, v = 1 + Math.random() * 2.2;
    this.push(x, y, z, Math.cos(a) * v, 3.4 + Math.random() * 2.6, Math.sin(a) * v, 3.6, 2.2 + Math.random(), 1.2, 0.045 + Math.random() * 0.03, 0, color);
  }
  /** Warm steam that climbs and widens. */
  steam(x: number, y: number, z: number, color: THREE.Color, size: number): void {
    this.push(x, y, z, 0.35 + Math.random() * 0.3, 1 + Math.random() * 0.5, Math.random() * 0.3 - 0.15, -0.15, 1.7 + Math.random() * 0.6, 2.2, size, 2.4, color);
  }

  update(dt: number): void {
    const d = this.d, m = this.mesh.instanceMatrix.array as Float32Array, col = this.mesh.instanceColor!.array as Float32Array;
    for (let i = this.n - 1; i >= 0; i--) {
      const o = i * N;
      d[o + 7]! -= dt;
      if (d[o + 7]! <= 0 || d[o + 1]! < -0.05) { const l = --this.n * N; if (l !== o) d.copyWithin(o, l, l + N); }
    }
    for (let i = 0; i < this.n; i++) {
      const o = i * N, q = i * 16, life = d[o + 7]!, T = d[o + 8]!, grow = d[o + 10]!;
      d[o + 4]! -= d[o + 6]! * dt; d[o]! += d[o + 3]! * dt; d[o + 1]! += d[o + 4]! * dt; d[o + 2]! += d[o + 5]! * dt;
      const k = Math.min(1, (life / T) * 1.6), s = d[o + 9]! * (grow ? (1 + (1 - Math.min(1, life / T)) * grow) * k : k);
      m[q] = m[q + 5] = m[q + 10] = s; m[q + 1] = m[q + 2] = m[q + 3] = m[q + 4] = m[q + 6] = m[q + 7] = m[q + 8] = m[q + 9] = m[q + 11] = 0;
      m[q + 12] = d[o]!; m[q + 13] = d[o + 1]!; m[q + 14] = d[o + 2]!; m[q + 15] = 1;
      col[i * 3] = d[o + 11]!; col[i * 3 + 1] = d[o + 12]!; col[i * 3 + 2] = d[o + 13]!;
    }
    this.mesh.count = this.n;
    upload(this.mesh.instanceMatrix, this.n * 16);
    upload(this.mesh.instanceColor!, this.n * 3);
  }
  clear(): void { this.n = 0; }
}

/** Send only the used part of an instance buffer to the graphics card. */
export function upload(a: THREE.InstancedBufferAttribute, len: number): void {
  if (!len) return;
  a.clearUpdateRanges(); a.addUpdateRange(0, len); a.needsUpdate = true;
}
