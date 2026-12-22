import { FX, GEO, place } from '../builder.ts';
import { awning, bunting, outskirts, pick, shell, sidesOf, verge, type Theme } from './theme.ts';

const WALLS = ['#f2b8a0', '#f6dfa4', '#a9d8c6', '#f4ecdc', '#b9cdea', '#eaa7b4'];
const ROOFS = ['#c8553d', '#a8452f', '#7a4b3a', '#4f7d74'];
const AWN = ['#e0483e', '#2f8f83', '#f0a52b', '#3d6fb8'];
const GRASS = ['#5fae4b', '#7cc355', '#4a9650'], BLOOM = ['#ffd166', '#ef6f6c', '#ffffff', '#b79cf0'];
const LEAF = ['#4fa648', '#6bbb4d', '#3d8f52', '#8cc152'];

export const theme: Theme = {
  sky: { top: '#3fa9f5', low: '#d8f1ff', greyTop: '#8d9299', greyLow: '#c3c6ca', stars: false },
  light: { sun: '#fff2d8', sunPower: 2.15, dir: [0.55, 1, 0.35], hemiSky: '#dfeaf5', hemiGround: '#8f8a80', hemiPower: 0.95, paintGlow: 0.05, exposure: 1 },
  fog: [38, 120],
  floor: { color: '#d9c7a3', fx: FX.paving },
  motes: '#ffffff',
  life: 'burung',

  box(b, box, faces, rng) {
    const { x0, y1, z0, x1, z1 } = box, cx = (x0 + x1) / 2, cz = (z0 + z1) / 2, w = x1 - x0, d = z1 - z0;
    switch (box.kind) {
      case 'gedung': {
        const wall = pick(rng, WALLS), roof = pick(rng, ROOFS), awn = pick(rng, AWN);
        shell(b, box, faces, wall, roof, FX.plain);
        b.block(x0 - 0.12, y1, z0 - 0.12, x1 + 0.12, y1 + 0.28, z1 + 0.12, '#fbf6ea', 0, true);
        // hipped roof
        b.shape(GEO.cone, place(cx, y1 + 0.95, cz, w * 0.62, 1.35, d * 0.62, Math.PI / 7), roof);
        for (const f of sidesOf(faces)) {
          b.onFace(f, 0, 0, f.su, 0.5, '#8a8178', 0.02);
          const n = Math.max(1, Math.floor(f.su / 1.9)), gap = f.su / n;
          for (let i = 0; i < n; i++) {
            const u = (i + 0.5) * gap;
            for (let v = 2.75; v + 1.2 < f.sv; v += 1.75) {
              b.onFace(f, u - 0.52, v - 0.1, 1.04, 1.3, '#fffaf0', 0.04);
              b.onFace(f, u - 0.4, v, 0.8, 1.1, '#5f8fb0', 0.06);
              b.onFace(f, u - 0.03, v, 0.06, 1.1, '#fffaf0', 0.07);
              if (rng() < 0.4) b.onFace(f, u - 0.6, v - 0.3, 1.2, 0.22, pick(rng, ['#e2574c', '#f2c14e', '#7fb069']), 0.14);
            }
            if (rng() < 0.62) {
              b.onFace(f, u - 0.6, 0, 1.2, 2.05, '#6b4a3a', 0.05);
              b.onFace(f, u - 0.46, 0.9, 0.92, 0.95, '#a9c9d6', 0.07);
              awning(b, f, u, 2.2, 1.7, awn);
            } else b.onFace(f, u - 0.55, 0.75, 1.1, 1.15, '#5f8fb0', 0.05);
          }
        }
        break;
      }
      case 'pagar': {
        shell(b, box, faces, '#6fa85a', '#7dba62', FX.plain);
        for (const f of sidesOf(faces)) { b.onFace(f, 0, 0, f.su, 0.6, '#c9b79a', 0.05, FX.brick); for (let u = 0.3; u < f.su; u += 0.9) b.onFace(f, u, 0.6 + rng() * 1.6, 0.3, 0.3, pick(rng, ['#ffd166', '#ef6f6c', '#ffffff']), 0.06); }
        verge(b, faces, rng, 0.55, 0.42, GRASS, BLOOM);
        break;
      }
      case 'peti': shell(b, box, faces, '#c79a62', '#dcb27a', FX.plank, FX.plank); break;
      case 'kios':
        shell(b, box, faces, '#e8d3b0', '#d9503f', FX.plank);
        for (const f of sidesOf(faces)) awning(b, f, f.su / 2, 1.75, f.su * 0.94, pick(rng, AWN));
        break;
      case 'ikon': { // fountain
        shell(b, box, faces, '#cfc6b8', '#4db6e2', FX.brick);
        b.block(x0 - 0.1, y1 - 0.05, z0 - 0.1, x1 + 0.1, y1 + 0.1, z0 + 0.35, '#efe8db'); b.block(x0 - 0.1, y1 - 0.05, z1 - 0.35, x1 + 0.1, y1 + 0.1, z1 + 0.1, '#efe8db');
        b.block(x0 - 0.1, y1 - 0.05, z0 + 0.35, x0 + 0.35, y1 + 0.1, z1 - 0.35, '#efe8db'); b.block(x1 - 0.35, y1 - 0.05, z0 + 0.35, x1 + 0.1, y1 + 0.1, z1 - 0.35, '#efe8db');
        b.shape(GEO.cyl, place(cx, y1 + 0.7, cz, 0.35, 1.4, 0.35), '#e3dacb');
        b.shape(GEO.cyl, place(cx, y1 + 1.45, cz, 1, 0.22, 1), '#efe8db');
        b.shape(GEO.ico, place(cx, y1 + 1.95, cz, 0.45), '#8fd8f5');
        break;
      }
      case 'panggung': shell(b, box, faces, '#b98d5a', '#e3c08c', FX.brick, FX.plank); break;
      case 'tangga': shell(b, box, faces, '#a87f50', '#f0d3a2', FX.plain); break;
      case 'pohon': {
        const leaf = pick(rng, LEAF), r = 1.05 + rng() * 0.2;
        b.shape(GEO.cyl6, place(cx, 0.9, cz, 0.22, 1.9, 0.22), '#7a5438');
        b.flex = (_x, y) => (y - 1.5) / 2.4;
        b.shape(GEO.blob, place(cx, 2.55, cz, r, 0.95, r, rng() * 3), leaf, FX.sway, faces);
        b.shape(GEO.blob, place(cx + 0.2, 3.45, cz - 0.1, r * 0.7, 0.75, r * 0.7, rng() * 3), leaf, FX.sway, faces);
        for (let i = 0; i < 5; i++) { const t = i * 1.257 + rng(); b.tuft(cx + Math.cos(t) * 0.68, 0.1, cz + Math.sin(t) * 0.68, 0.4, GRASS, rng, rng() < 0.4 ? pick(rng, BLOOM) : null); }
        b.shape(GEO.cyl, place(cx, 0.08, cz, 0.75, 0.16, 0.75), '#a58a68');
        break;
      }
      case 'lampu':
        b.shape(GEO.cyl6, place(cx, 1.7, cz, 0.07, 3.4, 0.07), '#2f6b5e');
        b.shape(GEO.cyl6, place(cx, 0.2, cz, 0.18, 0.4, 0.18), '#2f6b5e');
        b.shape(GEO.ico, place(cx, 3.55, cz, 0.3), '#ffe9a8', FX.glow);
        b.shape(GEO.cone, place(cx, 3.95, cz, 0.36, 0.25, 0.36), '#2f6b5e');
        bunting(b, cx - 1.1, cz, cx + 1.1, cz, 3.1, AWN);
        break;
    }
  },

  backdrop(b, layout, a, rng) {
    outskirts(layout, a, rng, 22, 9, 34, (x, z, d) => {
      const w = 5 + rng() * 5, h = 7 + rng() * 9 + d * 0.12;
      if (rng() < 0.35) { b.flex = (_x, y) => y / 9; b.shape(GEO.blob, place(x, 3, z, 4 + rng() * 2, 4 + rng() * 2, 4, rng() * 3), pick(rng, LEAF), FX.sway); return; }
      b.block(x - w / 2, 0, z - w / 2, x + w / 2, h, z + w / 2, pick(rng, WALLS));
      b.shape(GEO.cone, place(x, h + 1.2, z, w * 0.75, 2.4, w * 0.75, Math.PI / 4), pick(rng, ROOFS));
    });
  },
};
