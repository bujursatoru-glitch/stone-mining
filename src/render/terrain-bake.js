// Turns terrain definitions into 16x16 sprites: base variants, wall top/face painter tiles and
// animated liquid frames. Chunk composition lives in terrain-compose.js.
import { PixelCanvas } from '../art/pixel.js';
import { hash2 } from '../core/rng.js';
import { TERRAIN_LIST } from '../world/terrain.js';

export const T = 16;
export const N = 1, E = 2, S = 4, W = 8, NE = 16, SE = 32, SW = 64, NW = 128;

export function normMask(m) {
  if (m & (N | E)) m &= ~NE; if (m & (S | E)) m &= ~SE;
  if (m & (S | W)) m &= ~SW; if (m & (N | W)) m &= ~NW;
  return m;
}

// Bake base sprites for a list of terrain defs into atlas group A.
export function bakeTerrains(A, defs) {
  for (const d of defs) {
    d._group = A.group; d._tex = [];
    if (d.liquid) {
      for (let f = 0; f < d.liquid.frames; f++) {
        const p = new PixelCanvas(T, T); d.variants[0].paint(p, { v: 0, frame: f });
        A.add(`tl:${d.id}:${f}`, p); if (f === 0) d._tex[0] = p;
      }
    } else if (d.wall) {
      const n = d.wall.faceVariants || 2; d._faces = []; d._tops = [];
      for (let v = 0; v < n; v++) { const p = new PixelCanvas(T, T); d.wall.face(p, { v }); d._faces.push(p); }
      // wall.topVariants (optional, default 4): more top tiles = less visible 16px repetition on big plateaus
      const nt = d.wall.top ? Math.max(1, Math.min(8, d.wall.topVariants ?? 4)) : 1;
      for (let v = 0; v < nt; v++) { const p = new PixelCanvas(T, T); if (d.wall.top) d.wall.top(p, { v }); else p.rect(0, 0, T, T, d.wall.topColor || '#120f18'); d._tops.push(p); }
    } else {
      d.variants.forEach((vr, i) => { const p = new PixelCanvas(T, T); vr.paint(p, { v: i, frame: 0 }); A.add(`tv:${d.id}:${i}`, p); d._tex[i] = p; });
      d._wsum = d.variants.reduce((s, v) => s + (v.w ?? 1), 0);
    }
  }
}

export function pickVariant(d, x, y) {
  if (!d.variants || d.variants.length < 2) return 0;
  let r = hash2(x, y, d.index * 31 + 7) * d._wsum;
  for (let i = 0; i < d.variants.length; i++) { r -= d.variants[i].w ?? 1; if (r <= 0) return i; }
  return 0;
}

// Edges, wall faces/tops, shorelines and macro variation are composed per pixel at chunk-bake
// time by terrain-compose.js (see its header for the optional terrain params).
export const terrainDef = i => TERRAIN_LIST[i];
