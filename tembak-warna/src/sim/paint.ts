import type { Pig } from './colors.ts';
import { GRID, type Face, type Layout } from './layout.ts';

export interface Splat { area: number; x: number; y: number; z: number; r: number; pig: Pig; seed: number }

/**
 * Signed distance to a blobby splat edge; negative = painted.
 * The GPU mask shader (view/paint-gpu.ts) evaluates the same formula, which is what keeps the percentage
 * on the HUD equal to what the player sees.
 */
export function splatDist(dx: number, dy: number, dz: number, r: number, seed: number): number {
  const len = Math.sqrt(dx * dx + dy * dy + dz * dz);
  const k = 1 / Math.max(len, 1e-4);
  const nx = dx * k, ny = dy * k, nz = dz * k;
  const w = 0.11 * Math.sin(5 * nx + seed) * Math.sin(5 * nz + 1.7 * seed)
    + 0.06 * Math.sin(11 * nx - 9 * nz + 2.3 * seed) + 0.05 * Math.sin(9 * ny + seed);
  return len - r * (0.9 + w);
}

/** Splat centre as seen by one face: soft props ignore part of the depth. Returns false when out of reach. */
export function faceCenter(f: Face, s: Splat, out: { x: number; y: number; z: number; u: number; v: number; n: number }): boolean {
  const px = s.x - f.O[0], py = s.y - f.O[1], pz = s.z - f.O[2];
  let n = px * f.N[0] + py * f.N[1] + pz * f.N[2];
  let sink = 0;
  if (f.soft > 0) {
    if (n < -f.soft * 1.6) return false;
    if (n < 0) { sink = -n; n = 0; }
  } else if (n < -0.3) return false;
  if (n > s.r) return false;
  const u = px * f.U[0] + py * f.U[1] + pz * f.U[2];
  const v = px * f.V[0] + py * f.V[1] + pz * f.V[2];
  const r = s.r;
  if (u < -r || v < -r || u > f.su + r || v > f.sv + r) return false;
  out.x = s.x + f.N[0] * sink; out.y = s.y + f.N[1] * sink; out.z = s.z + f.N[2] * sink;
  out.u = u; out.v = v; out.n = n;
  return true;
}

export class PaintField {
  readonly byArea: Face[][];
  readonly counted: Face[][];
  readonly valid: number[];
  readonly painted: number[];
  /** Splats waiting for the GPU. */
  queue: Splat[] = [];
  /** Every splat of the level: rebuilds the mask after a lost graphics context. */
  log: Splat[] = [];
  private c = { x: 0, y: 0, z: 0, u: 0, v: 0, n: 0 };
  private n = 0;

  constructor(layout: Layout) {
    this.byArea = layout.areas.map(a => layout.faces.filter(f => f.area === a.index));
    this.counted = this.byArea.map(fs => fs.filter(f => f.grid));
    this.valid = this.counted.map(fs => fs.reduce((n, f) => n + f.grid!.valid.reduce((a, b) => a + b, 0), 0));
    this.painted = this.valid.map(() => 0);
  }

  splat(area: number, x: number, y: number, z: number, r: number, pig: Pig): void {
    if (area < 0 || area >= this.byArea.length) return;
    const s: Splat = { area, x, y, z, r, pig, seed: (this.n++ * 2.399) % 6.283 };
    this.queue.push(s);
    this.log.push(s);
    const c = this.c;
    for (const f of this.counted[area]!) {
      if (!faceCenter(f, s, c)) continue;
      const g = f.grid!;
      const i0 = Math.max(0, Math.floor((c.u - r) / GRID)), i1 = Math.min(g.cw - 1, Math.floor((c.u + r) / GRID));
      const j0 = Math.max(0, Math.floor((c.v - r) / GRID)), j1 = Math.min(g.ch - 1, Math.floor((c.v + r) / GRID));
      for (let j = j0; j <= j1; j++) for (let i = i0; i <= i1; i++) {
        const k = j * g.cw + i;
        if (!g.valid[k]) continue;
        // counted faces are horizontal: U = +x, V = +z
        if (splatDist((i + 0.5) * GRID - c.u, -c.n, (j + 0.5) * GRID - c.v, r, s.seed) < 0) { if (!g.painted[k]) this.painted[area]!++; g.painted[k] = pig; }
      }
    }
  }

  coverage(area: number): number { return this.valid[area] ? this.painted[area]! / this.valid[area]! : 0; }

  /** Colour of the walkable surface at (x, y, z); 0 where it is still grey. */
  pigAt(area: number, x: number, y: number, z: number): Pig | 0 {
    for (const f of this.counted[area] ?? []) {
      if (Math.abs(f.O[1] - y) > 0.3) continue;
      const i = Math.floor((x - f.O[0]) / GRID), j = Math.floor((z - f.O[2]) / GRID);
      const g = f.grid!;
      if (i < 0 || j < 0 || i >= g.cw || j >= g.ch || !g.valid[j * g.cw + i]) continue;
      return g.painted[j * g.cw + i] as Pig | 0;
    }
    return 0;
  }
  isPainted(area: number, x: number, y: number, z: number): boolean { return this.pigAt(area, x, y, z) > 0; }

  /** Nearest unpainted walkable cell, for hints and for the test bot. */
  nearestGray(area: number, x: number, z: number): { x: number; y: number; z: number } | null {
    let best: { x: number; y: number; z: number } | null = null, bd = Infinity;
    for (const f of this.counted[area]!) {
      const g = f.grid!;
      for (let j = 0; j < g.ch; j++) for (let i = 0; i < g.cw; i++) {
        const k = j * g.cw + i;
        if (g.painted[k] || !g.valid[k]) continue;
        const px = f.O[0] + (i + 0.5) * GRID, pz = f.O[2] + (j + 0.5) * GRID;
        const d = (px - x) ** 2 + (pz - z) ** 2;
        if (d < bd) { bd = d; best = { x: px, y: f.O[1], z: pz }; }
      }
    }
    return best;
  }
}
