import { STEP_H, type Box } from './layout.ts';

export interface Hit { t: number; nx: number; ny: number; nz: number; box: Box | null }

/** Ray against the solid boxes and the ground plane; null when nothing is within maxT. */
export function raycast(boxes: Box[], ox: number, oy: number, oz: number, dx: number, dy: number, dz: number, maxT: number): Hit | null {
  let t = maxT, best: Hit | null = null;
  if (dy < -1e-6) {
    const g = -oy / dy;
    if (g >= 0 && g < t) { t = g; best = { t: g, nx: 0, ny: 1, nz: 0, box: null }; }
  }
  for (const b of boxes) {
    if (!b.solid) continue;
    let t0 = 0, t1 = t, ax = -1, sg = 0;
    const o = [ox, oy, oz], d = [dx, dy, dz], lo = [b.x0, b.y0, b.z0], hi = [b.x1, b.y1, b.z1];
    let miss = false;
    for (let i = 0; i < 3; i++) {
      const di = d[i]!, oi = o[i]!;
      if (Math.abs(di) < 1e-9) { if (oi < lo[i]! || oi > hi[i]!) { miss = true; break; } continue; }
      let a = (lo[i]! - oi) / di, c = (hi[i]! - oi) / di, s = -1;
      if (a > c) { const q = a; a = c; c = q; s = 1; }
      if (a > t0) { t0 = a; ax = i; sg = s; }
      if (c < t1) t1 = c;
      if (t0 > t1) { miss = true; break; }
    }
    if (miss || ax < 0 || t0 >= t) continue;
    t = t0;
    best = { t: t0, nx: ax === 0 ? sg : 0, ny: ax === 1 ? sg : 0, nz: ax === 2 ? sg : 0, box: b };
  }
  return best;
}

/** Highest surface under a disc that is reachable from height `y` with one step up. */
export function groundAt(boxes: Box[], x: number, z: number, r: number, y: number): number {
  let g = 0;
  for (const b of boxes) {
    if (!b.solid || b.y1 <= g || b.y1 > y + STEP_H) continue;
    if (x > b.x0 - r && x < b.x1 + r && z > b.z0 - r && z < b.z1 + r) g = b.y1;
  }
  return g;
}

export interface Body { x: number; y: number; z: number; vx: number; vy: number; vz: number; r: number; h: number; grounded: boolean }

/** Slide a cylinder through the boxes, stepping up low ledges and falling with gravity. */
export function moveBody(boxes: Box[], b: Body, dt: number, gravity = 22): void {
  b.x += b.vx * dt;
  b.z += b.vz * dt;
  for (let pass = 0; pass < 2; pass++) for (const k of boxes) {
    if (!k.solid || k.y1 <= b.y + STEP_H || k.y0 >= b.y + b.h) continue;
    const cx = Math.max(k.x0, Math.min(b.x, k.x1)), cz = Math.max(k.z0, Math.min(b.z, k.z1));
    const dx = b.x - cx, dz = b.z - cz, d2 = dx * dx + dz * dz;
    if (d2 >= b.r * b.r) continue;
    if (d2 > 1e-8) {
      const d = Math.sqrt(d2), push = (b.r - d) / d;
      b.x += dx * push; b.z += dz * push;
    } else {
      // centre is inside: leave through the nearest side
      const l = b.x - k.x0, r = k.x1 - b.x, n = b.z - k.z0, s = k.z1 - b.z, m = Math.min(l, r, n, s);
      if (m === l) b.x = k.x0 - b.r; else if (m === r) b.x = k.x1 + b.r; else if (m === n) b.z = k.z0 - b.r; else b.z = k.z1 + b.r;
    }
  }
  const g = groundAt(boxes, b.x, b.z, b.r * 0.6, b.y);
  b.vy -= gravity * dt;
  b.y += b.vy * dt;
  if (b.y <= g || (b.grounded && b.vy <= 0 && b.y - g < STEP_H)) { b.y = g; b.vy = 0; b.grounded = true; } else b.grounded = false;
}
