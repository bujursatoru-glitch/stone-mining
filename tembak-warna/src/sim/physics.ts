import { STEP_H, type Box } from './layout.ts';

export interface Hit { t: number; nx: number; ny: number; nz: number; box: Box | null }

/** Ray against the solid boxes and the ground plane; null when nothing is within maxT. */
export function raycast(boxes: Box[], ox: number, oy: number, oz: number, dx: number, dy: number, dz: number, maxT: number): Hit | null {
  let t = maxT, axis = -1, sign = 0, box: Box | null = null;
  if (dy < -1e-6) {
    const g = -oy / dy;
    if (g >= 0 && g < t) { t = g; axis = 1; sign = 1; }
  }
  // slab test written out per axis: this runs for every box on every ray, so it must not allocate
  const px = dx > 1e-9 || dx < -1e-9, py = dy > 1e-9 || dy < -1e-9, pz = dz > 1e-9 || dz < -1e-9;
  const ix = px ? 1 / dx : 0, iy = py ? 1 / dy : 0, iz = pz ? 1 / dz : 0;
  for (const b of boxes) {
    if (!b.solid) continue;
    let t0 = 0, t1 = t, ax = -1, sg = 0;
    if (px) {
      let n = (b.x0 - ox) * ix, f = (b.x1 - ox) * ix, s = -1;
      if (n > f) { const q = n; n = f; f = q; s = 1; }
      if (n > t0) { t0 = n; ax = 0; sg = s; }
      if (f < t1) t1 = f;
      if (t0 > t1) continue;
    } else if (ox < b.x0 || ox > b.x1) continue;
    if (py) {
      let n = (b.y0 - oy) * iy, f = (b.y1 - oy) * iy, s = -1;
      if (n > f) { const q = n; n = f; f = q; s = 1; }
      if (n > t0) { t0 = n; ax = 1; sg = s; }
      if (f < t1) t1 = f;
      if (t0 > t1) continue;
    } else if (oy < b.y0 || oy > b.y1) continue;
    if (pz) {
      let n = (b.z0 - oz) * iz, f = (b.z1 - oz) * iz, s = -1;
      if (n > f) { const q = n; n = f; f = q; s = 1; }
      if (n > t0) { t0 = n; ax = 2; sg = s; }
      if (f < t1) t1 = f;
      if (t0 > t1) continue;
    } else if (oz < b.z0 || oz > b.z1) continue;
    if (ax < 0 || t0 >= t) continue;
    t = t0; axis = ax; sign = sg; box = b;
  }
  return axis < 0 ? null : { t, nx: axis === 0 ? sign : 0, ny: axis === 1 ? sign : 0, nz: axis === 2 ? sign : 0, box };
}

/** Highest surface under a disc that is reachable from height `y` with one step up. Tops above `climb` are never floors. */
export function groundAt(boxes: Box[], x: number, z: number, r: number, y: number, climb = Infinity): number {
  let g = 0;
  for (const b of boxes) {
    if (!b.solid || b.y1 <= g || b.y1 > y + STEP_H || b.y1 > climb) continue;
    if (x > b.x0 - r && x < b.x1 + r && z > b.z0 - r && z < b.z1 + r) g = b.y1;
  }
  return g;
}

export interface Body { x: number; y: number; z: number; vx: number; vy: number; vz: number; r: number; h: number; grounded: boolean }

export const GRAVITY = 22;
/**
 * Slide a cylinder through the boxes, stepping up low ledges and falling with gravity.
 * Boxes taller than `climb` stay walls at any height, so a jumping player cannot leave the area over a fence.
 */
export function moveBody(boxes: Box[], b: Body, dt: number, climb = Infinity): void {
  b.x += b.vx * dt;
  b.z += b.vz * dt;
  for (let pass = 0; pass < 2; pass++) for (const k of boxes) {
    if (!k.solid || k.y0 >= b.y + b.h || (k.y1 <= b.y + STEP_H && k.y1 <= climb)) continue;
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
  const g = groundAt(boxes, b.x, b.z, b.r * 0.6, b.y, climb);
  b.vy -= GRAVITY * dt;
  b.y += b.vy * dt;
  if (b.y <= g || (b.grounded && b.vy <= 0 && b.y - g < STEP_H)) { b.y = g; b.vy = 0; b.grounded = true; } else b.grounded = false;
}
