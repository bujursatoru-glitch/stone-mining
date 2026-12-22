import { clamp, smooth, wrap } from './motion.ts';

export interface Foot {
  /** World position of the sole and the direction it points; a planted foot keeps these until it lifts. */
  x: number; y: number; z: number; yaw: number;
  down: boolean;
  /** Swing progress 0..1 and duration. */
  p: number; T: number;
  fx: number; fy: number; fz: number; fyaw: number;
  gy: number;
  cycle: number;
}
export interface GaitSpec {
  /** Resting place of each foot: right, back. */
  homes: readonly (readonly [number, number])[];
  /** Where in the cycle each foot starts its stance. */
  offset: readonly number[];
  /** How far a foot may get from its resting place, along the way it travels. */
  reach: number;
  lift: number;
  /** Full cycles per second at a given speed. */
  cadence(v: number): number;
}
export type Ground = (x: number, z: number, y: number) => number;

/**
 * Feet that stay where they are put. A planted foot is stored in world space, so it cannot slide whatever the body does.
 * The share of the cycle a foot spends on the ground follows from the speed: `duty × speed / cadence` never exceeds the leg's reach.
 */
export class Gait {
  readonly feet: Foot[];
  readonly spec: GaitSpec;
  phase = 0;
  duty = 0.6;
  cadence = 1;
  moving = false;
  onStep: ((f: Foot, i: number, speed: number) => void) | null = null;
  private fresh = true;

  constructor(spec: GaitSpec) {
    this.spec = spec;
    this.feet = spec.homes.map(() => ({ x: 0, y: 0, z: 0, yaw: 0, down: true, p: 1, T: 0.2, fx: 0, fy: 0, fz: 0, fyaw: 0, gy: 0, cycle: -1 }));
  }

  private home(i: number, x: number, z: number, yaw: number): [number, number] {
    const [a, b] = this.spec.homes[i]!, c = Math.cos(yaw), s = Math.sin(yaw);
    HOME[0] = x + a * c + b * s; HOME[1] = z - a * s + b * c;
    return HOME;
  }
  /** Put every foot at rest under the body (spawn, teleport, landing); `ahead` shifts them along the movement. */
  plant(x: number, z: number, yaw: number, y: number, ground: Ground, ax = 0, az = 0): void {
    this.feet.forEach((f, i) => { const h = this.home(i, x, z, yaw); f.x = h[0] + ax; f.z = h[1] + az; f.y = f.gy = ground(f.x, f.z, y); f.yaw = yaw; f.down = true; f.p = 1; });
    this.fresh = false; this.moving = false;
  }
  reset(): void { this.fresh = true; }

  private raise(f: Foot, T: number): void { f.down = false; f.p = 0; f.T = Math.max(0.05, T); f.fx = f.x; f.fy = f.y; f.fz = f.z; f.fyaw = f.yaw; }

  step(dt: number, x: number, y: number, z: number, yaw: number, vx: number, vz: number, ground: Ground): void {
    const sp = this.spec, v = Math.hypot(vx, vz), n = this.feet.length;
    if (this.fresh || Math.hypot(this.feet[0]!.x - x, this.feet[0]!.z - z) > sp.reach * 4 + 1.5) this.plant(x, z, yaw, y, ground);
    const was = this.moving;
    this.moving = v > (was ? 0.3 : 0.55);
    this.cadence = sp.cadence(v);
    this.duty = Math.min(0.62, (2 * sp.reach * this.cadence) / Math.max(v, 0.1));
    if (this.moving) {
      if (!was) {
        // the foot that is furthest behind goes first, the others wait for their turn
        let first = 0, low = Infinity;
        this.feet.forEach((f, i) => { const d = (f.x - x) * vx + (f.z - z) * vz; if (d < low) { low = d; first = i; } });
        this.phase = this.duty - sp.offset[first]! + 1;
        this.feet.forEach((f, i) => { f.cycle = i === first || sp.offset[i] === sp.offset[first] ? -1 : Math.floor(this.phase + sp.offset[i]!); });
      } else this.phase += dt * this.cadence;
    }
    const stance = this.duty / this.cadence;
    let up = 0;
    for (const f of this.feet) if (!f.down) up++;
    for (let i = 0; i < n; i++) {
      const f = this.feet[i]!, h = this.home(i, x, z, yaw), hx = h[0], hz = h[1];
      if (f.down) {
        const off = Math.hypot(f.x - hx, f.z - hz);
        if (this.moving) {
          const q = this.phase + sp.offset[i]!, cyc = Math.floor(q), k = q - cyc;
          if (k >= this.duty && cyc !== f.cycle) { f.cycle = cyc; this.raise(f, (1 - k) / this.cadence); }
          else if (off > sp.reach * 1.5) this.raise(f, 0.12);
        } else if (up < Math.max(1, n / 2) && (off > sp.reach * 0.7 || Math.abs(wrap(f.yaw - yaw)) > 0.6)) { this.raise(f, 0.2); up++; }
        if (f.down) continue;
      }
      f.p = Math.min(1, f.p + dt / f.T);
      const lead = this.moving ? (1 - f.p) * f.T + stance / 2 : 0, tx = hx + vx * lead, tz = hz + vz * lead;
      if (f.p < 0.5 || f.p >= 1) f.gy = ground(tx, tz, y);
      const e = smooth(f.p);
      f.x = f.fx + (tx - f.fx) * e; f.z = f.fz + (tz - f.fz) * e;
      f.y = f.fy + (f.gy - f.fy) * e + Math.sin(f.p * Math.PI) * sp.lift * clamp(0.45 + v * 0.18, 0.45, 1);
      f.yaw = f.fyaw + wrap(yaw - f.fyaw) * e;
      if (f.p >= 1) { f.down = true; f.y = f.gy; this.onStep?.(f, i, v); }
    }
  }
}
const HOME: [number, number] = [0, 0];
