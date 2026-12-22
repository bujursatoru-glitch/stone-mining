import * as THREE from 'three';
import { ATLAS, type Face, type V3 } from '../sim/layout.ts';

/** Surface treatment drawn by the world shader. */
export const FX = { plain: 0, glow: 1, paving: 2, brick: 3, plate: 4, plank: 5, sway: 6, swayGlow: 7 } as const;

/** Collects flat-shaded triangles for one area into a single mesh, so an area costs one draw call. */
export class GeoBuilder {
  private pos: number[] = [];
  private nor: number[] = [];
  private col: number[] = [];
  private mask: number[] = [];
  private fx: number[] = [];
  private c = new THREE.Color();
  density = 16;
  /** How far a vertex of an FX.sway surface follows the wind, 0..1; set it before drawing one. */
  flex: (x: number, y: number, z: number) => number = () => 0;

  private uv(f: Face, x: number, y: number, z: number): [number, number] {
    const px = x - f.O[0], py = y - f.O[1], pz = z - f.O[2];
    const u = Math.max(0, Math.min(f.su, px * f.U[0] + py * f.U[1] + pz * f.U[2])), v = Math.max(0, Math.min(f.sv, px * f.V[0] + py * f.V[1] + pz * f.V[2]));
    return [(f.ax + u * this.density) / ATLAS, (f.ay + v * this.density) / ATLAS];
  }

  private vert(x: number, y: number, z: number, n: V3, face: Face | null, fx: number): void {
    this.pos.push(x, y, z); this.nor.push(n[0], n[1], n[2]); this.col.push(this.c.r, this.c.g, this.c.b);
    this.fx.push(fx >= FX.sway ? fx + Math.max(0, Math.min(0.9, this.flex(x, y, z) * 0.9)) : fx);
    if (face) this.mask.push(...this.uv(face, x, y, z)); else this.mask.push(-1, -1);
  }

  /** Rectangle O + U·su × V·sv facing N; `face` gives it a place in the paint mask. */
  quad(O: V3, U: V3, V: V3, N: V3, su: number, sv: number, color: THREE.ColorRepresentation, fx = 0, face: Face | null = null): void {
    this.c.set(color);
    const p = (u: number, v: number): V3 => [O[0] + U[0] * u + V[0] * v, O[1] + U[1] * u + V[1] * v, O[2] + U[2] * u + V[2] * v];
    const a = p(0, 0), b = p(su, 0), c = p(su, sv), d = p(0, sv);
    const cx = U[1] * V[2] - U[2] * V[1], cy = U[2] * V[0] - U[0] * V[2], cz = U[0] * V[1] - U[1] * V[0];
    const order = cx * N[0] + cy * N[1] + cz * N[2] > 0 ? [a, b, c, a, c, d] : [a, c, b, a, d, c];
    for (const q of order) this.vert(q[0], q[1], q[2], N, face, fx);
  }

  face(f: Face, color: THREE.ColorRepresentation, fx = 0): void { this.quad(f.O, f.U, f.V, f.N, f.su, f.sv, color, fx, f); }

  /** Rectangle glued onto a wall face, `out` metres in front of it; catches the wall's paint. */
  onFace(f: Face, u: number, v: number, w: number, h: number, color: THREE.ColorRepresentation, out = 0.03, fx = 0): void {
    const O: V3 = [f.O[0] + f.U[0] * u + f.V[0] * v + f.N[0] * out, f.O[1] + f.U[1] * u + f.V[1] * v + f.N[1] * out, f.O[2] + f.U[2] * u + f.V[2] * v + f.N[2] * out];
    this.quad(O, f.U, f.V, f.N, w, h, color, fx, f);
  }

  /** Axis-aligned block; `sides` masks which faces to emit (top is always drawn). */
  block(x0: number, y0: number, z0: number, x1: number, y1: number, z1: number, color: THREE.ColorRepresentation, fx = 0, bottom = false): void {
    const w = x1 - x0, h = y1 - y0, d = z1 - z0;
    this.quad([x0, y1, z0], [1, 0, 0], [0, 0, 1], [0, 1, 0], w, d, color, fx);
    this.quad([x1, y0, z0], [0, 0, 1], [0, 1, 0], [1, 0, 0], d, h, color, fx);
    this.quad([x0, y0, z0], [0, 0, 1], [0, 1, 0], [-1, 0, 0], d, h, color, fx);
    this.quad([x0, y0, z1], [1, 0, 0], [0, 1, 0], [0, 0, 1], w, h, color, fx);
    this.quad([x0, y0, z0], [1, 0, 0], [0, 1, 0], [0, 0, -1], w, h, color, fx);
    if (bottom) this.quad([x0, y0, z0], [1, 0, 0], [0, 0, 1], [0, -1, 0], w, d, color, fx);
  }

  /** Any geometry, flattened. `faces` (from a soft prop) give each triangle the mask of the side it looks toward. */
  shape(g: THREE.BufferGeometry, m: THREE.Matrix4, color: THREE.ColorRepresentation, fx = 0, faces: Face[] | null = null): void {
    const src = g.index ? g.toNonIndexed() : g;
    const p = src.getAttribute('position');
    this.c.set(color);
    const a = new THREE.Vector3(), b = new THREE.Vector3(), c = new THREE.Vector3(), n = new THREE.Vector3(), e = new THREE.Vector3();
    for (let i = 0; i < p.count; i += 3) {
      a.fromBufferAttribute(p, i).applyMatrix4(m); b.fromBufferAttribute(p, i + 1).applyMatrix4(m); c.fromBufferAttribute(p, i + 2).applyMatrix4(m);
      n.subVectors(b, a).cross(e.subVectors(c, a));
      if (n.lengthSq() < 1e-12) continue;
      n.normalize();
      let f: Face | null = null, best = 0.35;
      if (faces) for (const q of faces) { const d = q.N[0] * n.x + q.N[1] * n.y + q.N[2] * n.z; if (d > best) { best = d; f = q; } }
      for (const v of [a, b, c]) this.vert(v.x, v.y, v.z, [n.x, n.y, n.z], f, fx);
    }
  }

  /** A tuft of pixel grass: blades are single quads, drawn from both sides. */
  tuft(x: number, y: number, z: number, h: number, colors: readonly string[], rng: () => number, bloom: string | null = null): void {
    this.flex = (_x, yy) => (yy - y) / h;
    for (let i = 0; i < 5; i++) {
      const a = rng() * 3.14, w = 0.026 + rng() * 0.016, k = h * (0.55 + rng() * 0.45), ox = x + (rng() - 0.5) * 0.24, oz = z + (rng() - 0.5) * 0.24, c = Math.cos(a), s = Math.sin(a), col = colors[Math.floor(rng() * colors.length)]!;
      for (const n of [1, -1]) this.quad([ox - c * w, y, oz - s * w], [c, 0, s], [0, 1, 0], [-s * n, 0, c * n], w * 2, k, col, FX.sway);
      if (bloom && i === 0) this.block(ox - 0.07, y + k, oz - 0.07, ox + 0.07, y + k + 0.1, oz + 0.07, bloom, FX.sway);
    }
  }

  build(): THREE.BufferGeometry {
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(this.pos, 3));
    g.setAttribute('normal', new THREE.Float32BufferAttribute(this.nor, 3));
    g.setAttribute('color', new THREE.Float32BufferAttribute(this.col, 3));
    g.setAttribute('aMask', new THREE.Float32BufferAttribute(this.mask, 2));
    g.setAttribute('aFx', new THREE.Float32BufferAttribute(this.fx, 1));
    g.computeBoundingSphere();
    return g;
  }
}

const M = new THREE.Matrix4(), Q = new THREE.Quaternion(), E = new THREE.Euler();
/** Placement matrix; valid until the next call. */
export function place(x: number, y: number, z: number, sx = 1, sy = sx, sz = sx, ry = 0, rx = 0, rz = 0): THREE.Matrix4 {
  return M.compose(new THREE.Vector3(x, y, z), Q.setFromEuler(E.set(rx, ry, rz)), new THREE.Vector3(sx, sy, sz));
}
export const GEO = {
  ico: new THREE.IcosahedronGeometry(1, 0),
  blob: new THREE.IcosahedronGeometry(1, 1),
  cyl: new THREE.CylinderGeometry(1, 1, 1, 8),
  cyl6: new THREE.CylinderGeometry(1, 1, 1, 6),
  cone: new THREE.ConeGeometry(1, 1, 7),
  torus: new THREE.TorusGeometry(1, 0.06, 5, 24),
};
