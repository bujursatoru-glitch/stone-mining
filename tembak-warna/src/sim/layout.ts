import type { AreaDef, LevelDef } from './level.ts';
import { makeRng } from './rng.ts';

export const CELL = 2;
export const DECK_H = 1.05;
export const STEP_H = 0.45;
/** Coverage grid resolution (m): the low-resolution twin of the paint mask. */
export const GRID = 0.5;
export const ATLAS = 1024;
export const PAD = 2;

export type BoxKind = 'gedung' | 'pagar' | 'peti' | 'kios' | 'ikon' | 'panggung' | 'tangga' | 'pohon' | 'lampu' | 'gerbang' | 'tiang';
export interface Box {
  x0: number; y0: number; z0: number; x1: number; y1: number; z1: number;
  kind: BoxKind; area: number; solid: boolean; seed: number;
}

export type V3 = [number, number, number];
/** A flat paintable rectangle with its own place in the area's mask texture. */
export interface Face {
  area: number;
  O: V3; U: V3; V: V3; N: V3;
  su: number; sv: number;
  /** Depth of a non-flat prop (tree crown) that this face stands in for. */
  soft: number;
  /** Texel origin and size inside the atlas (padding excluded). */
  ax: number; ay: number; tw: number; th: number;
  /** Walkable faces count toward coverage. */
  grid: { cw: number; ch: number; painted: Uint8Array; valid: Uint8Array } | null;
  box: Box | null;
}

export interface AreaInfo {
  def: AreaDef;
  index: number;
  /** Interior cell bounds, inclusive. */
  cx0: number; cz0: number; cx1: number; cz1: number;
  entrance: { x: number; z: number; yaw: number };
  /** Where the player (re)starts: a few steps inside, so the camera has room behind them. */
  start: { x: number; z: number };
  exit: { x: number; z: number; dx: number; dz: number } | null;
  spawns: { x: number; y: number; z: number }[];
  density: number;
}

export interface Layout {
  def: LevelDef;
  areas: AreaInfo[];
  boxes: Box[];
  gates: Box[];
  faces: Face[];
  cells: Map<number, Cell>;
}
export interface Cell { ch: string; area: number; h: number; stair?: [number, number] }

export const cellKey = (cx: number, cz: number): number => (cx + 500) * 1000 + (cz + 500);
const DIRS: [number, number][] = [[0, -1], [1, 0], [0, 1], [-1, 0]];

export function parseMap(map: string): string[] {
  const rows = map.split('\n').map(r => r.trim()).filter(Boolean);
  const w = rows[0]?.length ?? 0;
  for (const r of rows) if (r.length !== w) throw new Error(`Baris peta tidak sama lebar: "${r}" (${r.length} ≠ ${w})`);
  return rows;
}

function find(rows: string[], ch: string): [number, number] | null {
  for (let z = 0; z < rows.length; z++) { const x = rows[z]!.indexOf(ch); if (x >= 0) return [x, z]; }
  return null;
}

function edgeDir(rows: string[], [x, z]: [number, number]): [number, number] {
  if (z === 0) return [0, -1];
  if (z === rows.length - 1) return [0, 1];
  if (x === 0) return [-1, 0];
  if (x === rows[0]!.length - 1) return [1, 0];
  throw new Error('G/I harus di tepi peta');
}

export function buildLayout(def: LevelDef): Layout {
  const rng = makeRng(def.id * 97 + 13);
  const cells = new Map<number, Cell>();
  const boxes: Box[] = [];
  const gates: Box[] = [];
  const areas: AreaInfo[] = [];
  const box = (x0: number, y0: number, z0: number, x1: number, y1: number, z1: number, kind: BoxKind, area: number): Box => {
    const b: Box = { x0, y0, z0, x1, y1, z1, kind, area, solid: true, seed: Math.floor(rng() * 1e6) };
    return b;
  };

  // 1. Place areas so that each entrance sits one cell past the previous exit.
  let ox = 0, oz = 0;
  let link: { cx: number; cz: number; d: [number, number] } | null = null;
  const parsed = def.areas.map(a => parseMap(a.map));
  def.areas.forEach((a, i) => {
    const rows = parsed[i]!;
    const I = find(rows, 'I');
    const G = find(rows, 'G');
    if (!I) throw new Error(`Level ${def.id} area ${i + 1}: tidak ada pintu masuk (I)`);
    if (link) {
      const inDir = edgeDir(rows, I);
      if (inDir[0] !== -link.d[0] || inDir[1] !== -link.d[1]) throw new Error(`Level ${def.id} area ${i + 1}: I tidak berhadapan dengan G sebelumnya`);
      ox = link.cx + link.d[0] * 2 - I[0];
      oz = link.cz + link.d[1] * 2 - I[1];
    }
    const w = rows[0]!.length, h = rows.length;
    for (let z = 0; z < h; z++) for (let x = 0; x < w; x++) {
      const k = cellKey(ox + x, oz + z);
      if (cells.has(k)) throw new Error(`Level ${def.id}: area ${i + 1} menimpa area lain`);
      cells.set(k, { ch: rows[z]![x]!, area: i, h: 0 });
    }
    const yaw = link ? Math.atan2(-link.d[0], -link.d[1]) : 0;
    const inward = edgeDir(rows, I).map(v => -v) as [number, number];
    let deep = 0;
    while (deep < 2 && rows[I[1] + inward[1] * (deep + 1)]?.[I[0] + inward[0] * (deep + 1)] === '.') deep++;
    const info: AreaInfo = {
      def: a, index: i, cx0: ox, cz0: oz, cx1: ox + w - 1, cz1: oz + h - 1,
      entrance: { x: (ox + I[0] + 0.5) * CELL, z: (oz + I[1] + 0.5) * CELL, yaw }, start: { x: 0, z: 0 },
      exit: null, spawns: [], density: 16,
    };
    info.start = { x: info.entrance.x + inward[0] * deep * CELL, z: info.entrance.z + inward[1] * deep * CELL };
    if (i < def.areas.length - 1) {
      if (!G) throw new Error(`Level ${def.id} area ${i + 1}: tidak ada pintu keluar (G)`);
      const d = edgeDir(rows, G);
      const gx = ox + G[0] + d[0], gz = oz + G[1] + d[1];
      cells.set(cellKey(gx, gz), { ch: '=', area: i, h: 0 });
      info.exit = { x: (gx + 0.5) * CELL, z: (gz + 0.5) * CELL, dx: d[0], dz: d[1] };
      const cx = info.exit.x, cz = info.exit.z;
      const g = d[0] !== 0 ? box(cx - 0.25, 0, cz - 1, cx + 0.25, 3.6, cz + 1, 'gerbang', i) : box(cx - 1, 0, cz - 0.25, cx + 1, 3.6, cz + 0.25, 'gerbang', i);
      gates.push(g);
      link = { cx: ox + G[0], cz: oz + G[1], d };
    } else link = null;
    areas.push(info);
  });

  // 2. Interior blocks.
  const at = (cx: number, cz: number): Cell | undefined => cells.get(cellKey(cx, cz));
  const HEIGHT: Record<string, [BoxKind, number]> = { '#': ['gedung', 4.6], b: ['peti', 1.1], B: ['kios', 2.4], O: ['ikon', 1.6], '1': ['panggung', DECK_H] };
  for (const a of areas) {
    const used = new Set<number>();
    for (let cz = a.cz0; cz <= a.cz1; cz++) for (let cx = a.cx0; cx <= a.cx1; cx++) {
      const c = at(cx, cz)!;
      const x = cx * CELL, z = cz * CELL;
      if (c.ch === 'x') { a.spawns.push({ x: x + 1, y: 0, z: z + 1 }); continue; }
      if (c.ch === 't') { boxes.push(box(x + 0.7, 0, z + 0.7, x + 1.3, 1.7, z + 1.3, 'pohon', a.index)); c.h = 9; continue; }
      if (c.ch === 'l') { boxes.push(box(x + 0.85, 0, z + 0.85, x + 1.15, 3.4, z + 1.15, 'lampu', a.index)); c.h = 9; continue; }
      const spec = HEIGHT[c.ch];
      if (!spec || used.has(cellKey(cx, cz))) continue;
      let w = 1, d = 1;
      const same = (px: number, pz: number): boolean => at(px, pz)?.ch === c.ch && at(px, pz)?.area === a.index && !used.has(cellKey(px, pz));
      while (cx + w <= a.cx1 && same(cx + w, cz)) w++;
      grow: while (cz + d <= a.cz1) { for (let k = 0; k < w; k++) if (!same(cx + k, cz + d)) break grow; d++; }
      const h = spec[0] === 'gedung' ? 4.4 + Math.floor(rng() * 3) * 0.7 : spec[1];
      for (let i = 0; i < w; i++) for (let j = 0; j < d; j++) { used.add(cellKey(cx + i, cz + j)); at(cx + i, cz + j)!.h = h; }
      boxes.push(box(x, 0, z, x + w * CELL, h, z + d * CELL, spec[0], a.index));
      if (spec[0] === 'ikon') { // the column on top stops shots and the camera
        const mx = x + w * CELL / 2, mz = z + d * CELL / 2;
        boxes.push(box(mx - 0.6, h, mz - 0.6, mx + 0.6, h + 1.9, mz + 0.6, 'tiang', a.index));
      }
    }
  }
  // 3. Stairs: three steps rising toward the neighbouring deck.
  for (const [, c] of cells) if (c.ch === 's') c.h = DECK_H / 2;
  for (const a of areas) for (let cz = a.cz0; cz <= a.cz1; cz++) for (let cx = a.cx0; cx <= a.cx1; cx++) {
    const c = at(cx, cz)!;
    if (c.ch !== 's') continue;
    const d = DIRS.find(([dx, dz]) => at(cx + dx, cz + dz)?.ch === '1');
    if (!d) throw new Error(`Level ${def.id} area ${a.index + 1}: tangga tanpa panggung`);
    c.stair = d;
    const x = cx * CELL, z = cz * CELL, t = CELL / 3;
    for (let i = 0; i < 3; i++) {
      const h = (DECK_H / 3) * (i + 1);
      // each step fills only its own strip, so tops never overlap
      const lo = i * t, hi = (i + 1) * t;
      const sx0 = d[0] > 0 ? x + lo : d[0] < 0 ? x + CELL - hi : x, sx1 = d[0] > 0 ? x + hi : d[0] < 0 ? x + CELL - lo : x + CELL;
      const sz0 = d[1] > 0 ? z + lo : d[1] < 0 ? z + CELL - hi : z, sz1 = d[1] > 0 ? z + hi : d[1] < 0 ? z + CELL - lo : z + CELL;
      boxes.push(box(sx0, 0, sz0, sx1, h, sz1, 'tangga', a.index));
    }
  }
  // 4. Perimeter ring, one cell thick; neighbours share the cells between them.
  for (const a of areas) {
    const run = (cx: number, cz: number, dx: number, dz: number, n: number): void => {
      let i = 0;
      while (i < n) {
        if (at(cx + dx * i, cz + dz * i)) { i++; continue; }
        let len = 1;
        const want = 2 + Math.floor(rng() * 3);
        while (len < want && i + len < n && !at(cx + dx * (i + len), cz + dz * (i + len))) len++;
        const fence = rng() < 0.22;
        const h = fence ? 3.2 : 5 + Math.floor(rng() * 5) * 0.8;
        for (let k = 0; k < len; k++) cells.set(cellKey(cx + dx * (i + k), cz + dz * (i + k)), { ch: '%', area: a.index, h });
        const x = (cx + dx * i) * CELL, z = (cz + dz * i) * CELL;
        boxes.push(box(x, 0, z, x + (dx ? len : 1) * CELL, h, z + (dz ? len : 1) * CELL, fence ? 'pagar' : 'gedung', a.index));
        i += len;
      }
    };
    const w = a.cx1 - a.cx0 + 1, h = a.cz1 - a.cz0 + 1;
    run(a.cx0 - 1, a.cz0 - 1, 1, 0, w + 2);
    run(a.cx0 - 1, a.cz1 + 1, 1, 0, w + 2);
    run(a.cx0 - 1, a.cz0, 0, 1, h);
    run(a.cx1 + 1, a.cz0, 0, 1, h);
  }

  // 5. Paintable faces.
  const faces: Face[] = [];
  const face = (area: number, O: V3, U: V3, V: V3, N: V3, su: number, sv: number, b: Box | null, counted = false, soft = 0): void => {
    let grid: Face['grid'] = null;
    if (counted) {
      const cw = Math.max(1, Math.round(su / GRID)), ch = Math.max(1, Math.round(sv / GRID));
      grid = { cw, ch, painted: new Uint8Array(cw * ch), valid: new Uint8Array(cw * ch).fill(1) };
    }
    faces.push({ area, O, U, V, N, su, sv, soft, ax: 0, ay: 0, tw: 0, th: 0, grid, box: b });
  };
  for (const a of areas) {
    const x0 = a.cx0 * CELL, z0 = a.cz0 * CELL, w = (a.cx1 - a.cx0 + 1) * CELL, d = (a.cz1 - a.cz0 + 1) * CELL;
    face(a.index, [x0, 0, z0], [1, 0, 0], [0, 0, 1], [0, 1, 0], w, d, null, true);
    const g = faces[faces.length - 1]!.grid!;
    for (let j = 0; j < g.ch; j++) for (let i = 0; i < g.cw; i++) {
      const px = x0 + (i + 0.5) * GRID, pz = z0 + (j + 0.5) * GRID;
      if (boxes.some(b => px > b.x0 - 0.05 && px < b.x1 + 0.05 && pz > b.z0 - 0.05 && pz < b.z1 + 0.05)) g.valid[j * g.cw + i] = 0;
    }
    if (a.exit) face(a.index, [a.exit.x - 1, 0, a.exit.z - 1], [1, 0, 0], [0, 0, 1], [0, 1, 0], 2, 2, null);
  }
  for (const b of boxes) {
    const w = b.x1 - b.x0, h = b.y1 - b.y0, d = b.z1 - b.z0;
    if (b.kind === 'lampu' || b.kind === 'tiang') continue;
    if (b.kind === 'pohon') {
      // crown stand-in: four sides and a top around the foliage
      const r = 1.25, cx = (b.x0 + b.x1) / 2, cz = (b.z0 + b.z1) / 2, y0 = 1.4, y1 = 4.2;
      box6(cx - r, y0, cz - r, cx + r, y1, cz + r, b, r);
      continue;
    }
    const walk = b.kind === 'panggung' || b.kind === 'tangga';
    if (h < 4) face(b.area, [b.x0, b.y1, b.z0], [1, 0, 0], [0, 0, 1], [0, 1, 0], w, d, b, walk);
    const side = (dx: number, dz: number): void => {
      const n = dx ? d : w;
      const steps = Math.max(1, Math.round(n / CELL));
      let area = -1, hidden = true;
      for (let i = 0; i < steps; i++) {
        const t = (i + 0.5) / steps;
        const px = dx ? (dx > 0 ? b.x1 + 0.1 : b.x0 - 0.1) : b.x0 + w * t;
        const pz = dz ? (dz > 0 ? b.z1 + 0.1 : b.z0 - 0.1) : b.z0 + d * t;
        const c = at(Math.floor(px / CELL), Math.floor(pz / CELL));
        if (!c) continue;
        const own = b.kind === 'tangga' && c.ch === 's';
        if (!own && c.h >= b.y1 - 0.01 && c.h < 9) continue;
        hidden = false;
        if (c.ch !== '%' && area < 0) area = c.area;
      }
      if (hidden || area < 0) return;
      if (dx > 0) face(area, [b.x1, b.y0, b.z0], [0, 0, 1], [0, 1, 0], [1, 0, 0], d, h, b);
      else if (dx < 0) face(area, [b.x0, b.y0, b.z0], [0, 0, 1], [0, 1, 0], [-1, 0, 0], d, h, b);
      else if (dz > 0) face(area, [b.x0, b.y0, b.z1], [1, 0, 0], [0, 1, 0], [0, 0, 1], w, h, b);
      else face(area, [b.x0, b.y0, b.z0], [1, 0, 0], [0, 1, 0], [0, 0, -1], w, h, b);
    };
    side(1, 0); side(-1, 0); side(0, 1); side(0, -1);
  }
  function box6(x0: number, y0: number, z0: number, x1: number, y1: number, z1: number, b: Box, soft: number): void {
    const w = x1 - x0, h = y1 - y0, d = z1 - z0;
    face(b.area, [x0, y1, z0], [1, 0, 0], [0, 0, 1], [0, 1, 0], w, d, b, false, soft);
    face(b.area, [x1, y0, z0], [0, 0, 1], [0, 1, 0], [1, 0, 0], d, h, b, false, soft);
    face(b.area, [x0, y0, z0], [0, 0, 1], [0, 1, 0], [-1, 0, 0], d, h, b, false, soft);
    face(b.area, [x0, y0, z1], [1, 0, 0], [0, 1, 0], [0, 0, 1], w, h, b, false, soft);
    face(b.area, [x0, y0, z0], [1, 0, 0], [0, 1, 0], [0, 0, -1], w, h, b, false, soft);
  }

  for (const a of areas) a.density = packAtlas(faces.filter(f => f.area === a.index));
  return { def, areas, boxes, gates, faces, cells };
}

/** Shelf-pack the faces of one area into a square atlas; returns the texel density that fits. */
export function packAtlas(faces: Face[]): number {
  const order = [...faces].sort((a, b) => b.sv - a.sv || b.su - a.su);
  for (let density = 16; density > 2; density -= 0.5) {
    let x = 0, y = 0, shelf = 0, ok = true;
    for (const f of order) {
      const w = Math.ceil(f.su * density), h = Math.ceil(f.sv * density);
      if (x + w + PAD * 2 > ATLAS) { x = 0; y += shelf; shelf = 0; }
      if (w + PAD * 2 > ATLAS || y + h + PAD * 2 > ATLAS) { ok = false; break; }
      f.ax = x + PAD; f.ay = y + PAD; f.tw = w; f.th = h;
      x += w + PAD * 2;
      shelf = Math.max(shelf, h + PAD * 2);
    }
    if (ok) return density;
  }
  throw new Error('Permukaan area terlalu besar untuk atlas cat');
}
