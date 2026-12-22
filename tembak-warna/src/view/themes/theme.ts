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
  /** What moves about on its own: pigeons, moths around the lamps, or steam from the roofs. */
  life: 'burung' | 'ngengat' | 'uap';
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
    const c = i % 2 ? light : color, y0 = f.O[1] + v + 0.45;
    b.flex = (_x, y) => (y0 - y) / 0.9; // the hem flutters, the seam at the wall does not
    b.quad(O, f.U, V, N, s, L, c, FX.sway);
    b.quad(O, f.U, V, [-N[0], -N[1], -N[2]], s, L, c, FX.sway);
    b.quad(p(a, v - 0.16, out + 0.05), f.U, [0, 1, 0], f.N, s, 0.16, c, FX.sway);
  }
}

/** Tufts along the foot of a hedge or fence, leaving the walkable middle free. */
export function verge(b: GeoBuilder, faces: Face[], rng: Rng, step: number, h: number, colors: readonly string[], blooms: readonly string[] = []): void {
  for (const f of sidesOf(faces)) for (let u = 0.2; u < f.su - 0.1; u += step * (0.6 + rng() * 0.8)) {
    const o = 0.08 + rng() * 0.22;
    b.tuft(f.O[0] + f.U[0] * u + f.N[0] * o, 0, f.O[2] + f.U[2] * u + f.N[2] * o, h * (0.7 + rng() * 0.6), colors, rng, blooms.length && rng() < 0.3 ? pick(rng, blooms) : null);
  }
}
/** String with pennants sagging between two points; the lowest ones move most. */
export function bunting(b: GeoBuilder, x0: number, z0: number, x1: number, z1: number, y: number, colors: readonly string[], fx: number = FX.sway): void {
  const L = Math.hypot(x1 - x0, z1 - z0), n = Math.max(3, Math.round(L / 0.55)), ux = (x1 - x0) / L, uz = (z1 - z0) / L;
  const sag = (u: number): number => y - Math.sin((u / L) * Math.PI) * Math.min(0.7, L * 0.07);
  for (let i = 0; i < n; i++) {
    const a = (i / n) * L, e = ((i + 1) / n) * L, ya = sag(a), top = ya;
    b.flex = (_x, yy) => 0.35 + (top - yy) * 1.6;
    const h = sag(e) - ya, l = Math.hypot(e - a, h), U: [number, number, number] = [ux * (e - a) / l, h / l, uz * (e - a) / l];
    for (const s of [1, -1]) {
      b.quad([x0 + ux * a, ya, z0 + uz * a], U, [0, 1, 0], [-uz * s, 0, ux * s], l, 0.03, '#efe8db', FX.sway);
      b.quad([x0 + ux * (a + 0.1), ya - 0.32, z0 + uz * (a + 0.1)], [ux, 0, uz], [0, 1, 0], [-uz * s, 0, ux * s], 0.28, 0.32, colors[i % colors.length]!, fx);
    }
  }
}
