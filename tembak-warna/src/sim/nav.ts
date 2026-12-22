import { CELL, cellKey, type AreaInfo, type Cell, type Layout } from './layout.ts';

const N4: [number, number][] = [[1, 0], [-1, 0], [0, 1], [0, -1]];
const walkable = (c: Cell | undefined): boolean => !!c && (c.h === 0 || c.ch === '1' || c.ch === 's') && c.ch !== '%';

/** Can a walker go from cell a to its neighbour b (offset dx, dz)? */
function canStep(a: Cell, b: Cell, dx: number, dz: number): boolean {
  const la = a.ch === '1' ? 2 : a.ch === 's' ? 1 : 0, lb = b.ch === '1' ? 2 : b.ch === 's' ? 1 : 0;
  if (la === lb) return true;
  if (la === 0 && lb === 1) return b.stair![0] === dx && b.stair![1] === dz;
  if (la === 0 && lb === 2) return false;
  if (la === 1 && lb === 2) return true;
  return true; // going down is always possible
}

/** Breadth-first distance field toward one goal cell inside an area; walkers follow it downhill. */
export class FlowField {
  private readonly w: number;
  private readonly h: number;
  readonly dist: Int16Array;
  private goal = -1;
  private readonly layout: Layout;
  private readonly a: AreaInfo;

  constructor(layout: Layout, a: AreaInfo) {
    this.layout = layout; this.a = a;
    this.w = a.cx1 - a.cx0 + 1; this.h = a.cz1 - a.cz0 + 1;
    this.dist = new Int16Array(this.w * this.h).fill(-1);
  }

  private idx(x: number, z: number): number {
    const cx = Math.floor(x / CELL) - this.a.cx0, cz = Math.floor(z / CELL) - this.a.cz0;
    return cx < 0 || cz < 0 || cx >= this.w || cz >= this.h ? -1 : cz * this.w + cx;
  }
  private cell(i: number): Cell { return this.layout.cells.get(cellKey(this.a.cx0 + (i % this.w), this.a.cz0 + Math.floor(i / this.w)))!; }

  distAt(x: number, z: number): number { const i = this.idx(x, z); return i < 0 ? -1 : this.dist[i]!; }

  target(x: number, z: number): void {
    // clamp into the area so a goal standing in a doorway still attracts
    const px = Math.max(this.a.cx0 * CELL + 0.1, Math.min(x, (this.a.cx1 + 1) * CELL - 0.1));
    const pz = Math.max(this.a.cz0 * CELL + 0.1, Math.min(z, (this.a.cz1 + 1) * CELL - 0.1));
    const g = this.idx(px, pz);
    if (g === this.goal || g < 0) return;
    if (!walkable(this.cell(g))) { if (this.goal >= 0) return; }
    this.goal = g;
    this.dist.fill(-1);
    this.dist[g] = 0;
    const q = [g];
    for (let qi = 0; qi < q.length; qi++) {
      const i = q[qi]!, x0 = i % this.w, z0 = Math.floor(i / this.w), to = this.cell(i);
      for (const [dx, dz] of N4) {
        const nx = x0 + dx, nz = z0 + dz;
        if (nx < 0 || nz < 0 || nx >= this.w || nz >= this.h) continue;
        const j = nz * this.w + nx, from = this.cell(j);
        if (this.dist[j] !== -1 || !walkable(from)) continue;
        if (walkable(to) && !canStep(from, to, -dx, -dz)) continue;
        this.dist[j] = this.dist[i]! + 1;
        q.push(j);
      }
    }
  }

  /** Unit direction of the next step from (x, z), or null when there is no route or it is the goal cell. */
  dir(x: number, z: number): [number, number] | null {
    const i = this.idx(x, z);
    if (i < 0) return null;
    const here = this.cell(i), x0 = i % this.w, z0 = Math.floor(i / this.w);
    let best = this.dist[i]! < 0 ? 9999 : this.dist[i]!, bx = 0, bz = 0;
    if (best === 0) return null;
    for (const [dx, dz] of N4) {
      const nx = x0 + dx, nz = z0 + dz;
      if (nx < 0 || nz < 0 || nx >= this.w || nz >= this.h) continue;
      const d = this.dist[nz * this.w + nx]!;
      if (d < 0 || d >= best) continue;
      if (walkable(here) && !canStep(here, this.cell(nz * this.w + nx), dx, dz)) continue;
      best = d; bx = dx; bz = dz;
    }
    if (!bx && !bz) return null;
    const tx = (this.a.cx0 + x0 + bx + 0.5) * CELL - x, tz = (this.a.cz0 + z0 + bz + 0.5) * CELL - z, l = Math.hypot(tx, tz) || 1;
    return [tx / l, tz / l];
  }
}

/** Every walkable cell must be reachable from the entrance; used by the level tests. */
export function unreachableCells(layout: Layout, a: AreaInfo): string[] {
  const out: string[] = [];
  const f = new FlowField(layout, a);
  f.target(a.entrance.x, a.entrance.z);
  for (let cz = a.cz0; cz <= a.cz1; cz++) for (let cx = a.cx0; cx <= a.cx1; cx++) {
    const c = layout.cells.get(cellKey(cx, cz))!;
    if (walkable(c) && f.distAt((cx + 0.5) * CELL, (cz + 0.5) * CELL) < 0) out.push(`${cx - a.cx0},${cz - a.cz0}`);
  }
  return out;
}
