import * as THREE from 'three';

/** Move toward a target at the same pace on every frame rate. */
export const damp = (a: number, b: number, rate: number, dt: number): number => a + (b - a) * (1 - Math.exp(-rate * dt));
export const clamp = (v: number, lo: number, hi: number): number => (v < lo ? lo : v > hi ? hi : v);
export const wrap = (a: number): number => Math.atan2(Math.sin(a), Math.cos(a));
export const smooth = (k: number): number => { const t = clamp(k, 0, 1); return t * t * (3 - 2 * t); };
export const outCubic = (k: number): number => 1 - (1 - clamp(k, 0, 1)) ** 3;
export const outBack = (k: number): number => { const t = clamp(k, 0, 1) - 1; return 1 + 2.7 * t * t * t + 1.7 * t * t; };
/** 0 → 1 → 0 over the range. */
export const hump = (k: number): number => (k <= 0 || k >= 1 ? 0 : Math.sin(k * Math.PI));

/** Damped spring, solved implicitly so a long frame can never make it explode. `w` = stiffness, `z` < 1 overshoots. */
export class Spring {
  x = 0;
  v = 0;
  private readonly w: number;
  private readonly z: number;
  constructor(w: number, z: number) { this.w = w; this.z = z; }
  step(target: number, dt: number): number {
    const f = 1 + 2 * dt * this.z * this.w, oo = this.w * this.w, hoo = dt * oo, det = 1 / (f + dt * hoo);
    const x = (f * this.x + dt * this.v + dt * hoo * target) * det;
    this.v = (this.v + hoo * (target - this.x)) * det;
    return (this.x = x);
  }
  kick(v: number): void { this.v += v; }
  set(x: number): void { this.x = x; this.v = 0; }
}

/** Eyelids: a quick blink every few seconds, now and then two in a row. Returns 0 = open, 1 = shut. */
export class Blink {
  private wait = 1 + Math.random() * 3;
  private t = 9;
  step(dt: number): number {
    this.t += dt;
    if ((this.wait -= dt) <= 0) { this.t = 0; this.wait = Math.random() < 0.2 ? 0.28 : 2 + Math.random() * 3.6; }
    return this.t < 0.06 ? this.t / 0.06 : this.t < 0.1 ? 1 : this.t < 0.19 ? 1 - (this.t - 0.1) / 0.09 : 0;
  }
}

const D = new THREE.Vector3(), P = new THREE.Vector3(), U = new THREE.Vector3(), X = new THREE.Vector3(), Y = new THREE.Vector3(), Z = new THREE.Vector3(), M = new THREE.Matrix4();
function face(b: THREE.Object3D, dir: THREE.Vector3, pole: THREE.Vector3): void {
  Y.copy(dir).negate();
  Z.copy(pole).addScaledVector(Y, -pole.dot(Y)).normalize().negate();
  X.crossVectors(Y, Z);
  b.quaternion.setFromRotationMatrix(M.makeBasis(X, Y, Z));
}
/**
 * Two-bone limb from joint `s` to `t`, bending toward `pole`. Both bones hang along -y and share one parent space.
 * `t` is pulled back to what the limb can reach, so the caller can place the hand or foot there.
 */
export function limb(up: THREE.Object3D, lo: THREE.Object3D, s: THREE.Vector3, t: THREE.Vector3, l1: number, l2: number, pole: THREE.Vector3): void {
  D.subVectors(t, s);
  const raw = D.length() || 1e-4, l = clamp(raw, Math.abs(l1 - l2) + 0.05, (l1 + l2) * 0.998);
  D.multiplyScalar(1 / raw);
  t.copy(s).addScaledVector(D, l);
  const c = clamp((l1 * l1 + l * l - l2 * l2) / (2 * l1 * l), -1, 1), sn = Math.sqrt(1 - c * c);
  P.copy(pole).addScaledVector(D, -pole.dot(D));
  if (P.lengthSq() < 1e-6) P.set(0, 1, 0).addScaledVector(D, -D.y);
  P.normalize();
  U.copy(D).multiplyScalar(c).addScaledVector(P, sn);
  up.position.copy(s);
  face(up, U, pole);
  lo.position.copy(s).addScaledVector(U, l1);
  U.subVectors(t, lo.position).normalize();
  face(lo, U, pole);
}
