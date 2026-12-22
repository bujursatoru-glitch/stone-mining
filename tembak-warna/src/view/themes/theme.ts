import type { AreaInfo, Box, Face, Layout } from '../../sim/layout.ts';
import { CELL, cellKey } from '../../sim/layout.ts';
import type { Rng } from '../../sim/rng.ts';
import { FX, type GeoBuilder } from '../builder.ts';

export interface Theme {
  sky: { top: string; low: string; greyTop: string; greyLow: string; stars: boolean };
  light: { sun: string; sunPower: number; dir: [number, number, number]; hemiSky: string; hemiGround: string; hemiPower: number; paintGlow: number; exposure: number };
  fog: [number, number];
  floor: { color: string; fx: number };
  /** Ash or fireflies in the air. */
  motes: string;
  box(b: GeoBuilder, box: Box, faces: Face[], rng: Rng): void;
  backdrop(b: GeoBuilder, layout: Layout, a: AreaInfo, rng: Rng): void;
}

export const pick = <T>(rng: Rng, a: readonly T[]): T => a[Math.floor(rng() * a.length)]!;

/** Draw a box's paintable faces, plus plain quads for the outer sides nobody can reach. */
export function shell(b: GeoBuilder, box: Box, faces: Face[], side: string, top: string, fx: number, topFx: number = FX.plain): void {
  const has = (x: number, y: number, z: number): boolean => faces.some(f => f.N[0] === x && f.N[1] === y && f.N[2] === z);
  for (const f of faces) b.face(f, f.N[1] > 0.5 ? top : side, f.N[1] > 0.5 ? topFx : fx);
  const w = box.x1 - box.x0, h = box.y1, d = box.z1 - box.z0;
  if (!has(0, 1, 0)) b.quad([box.x0, h, box.z0], [1, 0, 0], [0, 0, 1], [0, 1, 0], w, d, top, topFx);
  if (h < 3) return;
  if (!has(1, 0, 0)) b.quad([box.x1, 0, box.z0], [0, 0, 1], [0, 1, 0], [1, 0, 0], d, h, side, fx);
  if (!has(-1, 0, 0)) b.quad([box.x0, 0, box.z0], [0, 0, 1], [0, 1, 0], [-1, 0, 0], d, h, side, fx);
  if (!has(0, 0, 1)) b.quad([box.x0, 0, box.z1], [1, 0, 0], [0, 1, 0], [0, 0, 1], w, h, side, fx);
  if (!has(0, 0, -1)) b.quad([box.x0, 0, box.z0], [1, 0, 0], [0, 1, 0], [0, 0, -1], w, h, side, fx);
}

export const sidesOf = (faces: Face[]): Face[] => faces.filter(f => Math.abs(f.N[1]) < 0.5);

/** Random spots outside the playable cells, for skylines. */
export function outskirts(layout: Layout, a: AreaInfo, rng: Rng, n: number, min: number, max: number, put: (x: number, z: number, d: number) => void): void {
  const x0 = a.cx0 * CELL, z0 = a.cz0 * CELL, x1 = (a.cx1 + 1) * CELL, z1 = (a.cz1 + 1) * CELL;
  const cx = (x0 + x1) / 2, cz = (z0 + z1) / 2, half = Math.max(x1 - x0, z1 - z0) / 2;
  for (let i = 0; i < n; i++) {
    const t = ((i + rng() * 0.7) / n) * Math.PI * 2, d = half + min + rng() * (max - min);
    const x = cx + Math.cos(t) * d, z = cz + Math.sin(t) * d;
    let free = true;
    for (let dx = -3; dx <= 3 && free; dx++) for (let dz = -3; dz <= 3; dz++) if (layout.cells.has(cellKey(Math.floor(x / CELL) + dx, Math.floor(z / CELL) + dz))) { free = false; break; }
    if (free) put(x, z, d);
  }
}

/** Striped canvas awning sticking out of a wall. */
export function awning(b: GeoBuilder, f: Face, u: number, v: number, w: number, color: string, light = '#fff6e5'): void {
  const n = Math.max(3, Math.round(w / 0.35)), s = w / n, out = 0.75;
  for (let i = 0; i < n; i++) {
    const a = u - w / 2 + i * s, p = (uu: number, vv: number, o: number): [number, number, number] => [f.O[0] + f.U[0] * uu + f.N[0] * o, f.O[1] + vv, f.O[2] + f.U[2] * uu + f.N[2] * o];
    const O = p(a, v + 0.45, 0.05), L = Math.hypot(out, 0.45);
    const V: [number, number, number] = [f.N[0] * out / L, -0.45 / L, f.N[2] * out / L], N: [number, number, number] = [f.N[0] * 0.45 / L, out / L, f.N[2] * 0.45 / L];
    const c = i % 2 ? light : color;
    b.quad(O, f.U, V, N, s, L, c);
    b.quad(O, f.U, V, [-N[0], -N[1], -N[2]], s, L, c);
    b.quad(p(a, v - 0.16, out + 0.05), f.U, [0, 1, 0], f.N, s, 0.16, c);
  }
}
