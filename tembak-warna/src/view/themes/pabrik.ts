import { Color } from 'three';
import { FX, GEO, place } from '../builder.ts';
import { bunting, outskirts, pick, shell, sidesOf, verge, type Theme } from './theme.ts';

const WALLS = ['#a8573f', '#8f6a4e', '#5f7f86', '#b98a4f', '#74616f'];
const CONT = ['#d8572a', '#2a8c8c', '#e0a526', '#4a6fb3', '#b23a48'];

export const theme: Theme = {
  sky: { top: '#2f7f9e', low: '#ffb46b', greyTop: '#6d6f73', greyLow: '#a3a3a3', stars: false },
  light: { sun: '#ffd9b0', sunPower: 2.1, dir: [-0.7, 0.8, -0.3], hemiSky: '#d5dbe0', hemiGround: '#7d6a5e', hemiPower: 0.95, paintGlow: 0.06, exposure: 1 },
  fog: [30, 105],
  floor: { color: '#a9a39b', fx: FX.plate },
  motes: '#d9d4cc',
  life: 'uap',

  box(b, box, faces, rng) {
    const { x0, y1, z0, x1, z1 } = box, cx = (x0 + x1) / 2, cz = (z0 + z1) / 2, w = x1 - x0, d = z1 - z0;
    switch (box.kind) {
      case 'gedung': {
        const wall = pick(rng, WALLS);
        shell(b, box, faces, wall, '#5b5350', FX.brick);
        // saw-tooth roof
        const n = Math.max(1, Math.round(w / 2));
        for (let i = 0; i < n; i++) {
          const a = x0 + (i / n) * w, s = w / n, L = Math.hypot(s, 1);
          b.quad([a, y1, z0], [0, 0, 1], [0, 1, 0], [-1, 0, 0], d, 1, '#8fc3cc', FX.glow);
          b.quad([a, y1 + 1, z0], [s / L, -1 / L, 0], [0, 0, 1], [1 / L, s / L, 0], L, d, '#6b5f5a');
        }
        if (rng() < 0.4) { b.shape(GEO.cyl, place(cx, y1 + 2.6, cz, 0.55, 5.2, 0.55), '#b5583f', FX.brick); b.shape(GEO.cyl, place(cx, y1 + 5.1, cz, 0.68, 0.5, 0.68), '#efe3d0'); }
        for (const f of sidesOf(faces)) {
          b.onFace(f, 0, 0, f.su, 0.75, '#e0a526', 0.02);
          for (let u = 0; u < f.su - 0.3; u += 0.8) b.onFace(f, u, 0, 0.4, 0.75, '#3d3a3a', 0.03);
          const k = Math.max(1, Math.floor(f.su / 2)), gap = f.su / k;
          for (let i = 0; i < k; i++) {
            const u = (i + 0.5) * gap;
            for (let v = 2.6; v + 1.1 < f.sv; v += 1.8) { b.onFace(f, u - 0.7, v, 1.4, 1.05, '#4b4644', 0.04); for (let q = 0; q < 3; q++) b.onFace(f, u - 0.62 + q * 0.43, v + 0.08, 0.37, 0.88, '#ffbf6e', 0.06, rng() < 0.7 ? FX.glow : 0); }
            if (rng() < 0.35) { b.onFace(f, u - 0.7, 0.75, 1.4, 1.5, '#6d7376', 0.05); for (let v = 0.9; v < 2.1; v += 0.25) b.onFace(f, u - 0.65, v, 1.3, 0.06, '#4c5154', 0.07); }
          }
          // pipe run along the wall
          if (rng() < 0.7 && f.su > 2) { const h = 2.35; b.shape(GEO.cyl6, pipe(f, h), pick(rng, ['#c96f3b', '#7fa3a8', '#d9b14a']), 0); }
        }
        break;
      }
      case 'pagar': shell(b, box, faces, '#7c8a8c', '#5f6b6d', FX.plate); for (const f of sidesOf(faces)) for (let u = 0; u < f.su - 0.2; u += 0.9) b.onFace(f, u, 2.6, 0.45, 0.35, '#e0a526', 0.03); verge(b, faces, rng, 1.3, 0.36, ['#8f9a4a', '#a8a556', '#77883f']); break;
      case 'peti': shell(b, box, faces, '#b98a55', '#cfa06a', FX.plank, FX.plank); break;
      case 'kios': { // shipping container
        const c = pick(rng, CONT);
        shell(b, box, faces, c, c, FX.plain);
        for (const f of sidesOf(faces)) { for (let u = 0.15; u < f.su - 0.1; u += 0.36) b.onFace(f, u, 0.15, 0.14, f.sv - 0.3, new Color(c).multiplyScalar(0.72), 0.025); b.onFace(f, f.su / 2 - 0.7, 1.35, 1.4, 0.55, '#f1ebdf', 0.05); }
        break;
      }
      case 'ikon': { // furnace
        shell(b, box, faces, '#6d5d58', '#4a403d', FX.plate);
        b.shape(GEO.cyl, place(cx, y1 + 0.75, cz, Math.min(w, d) * 0.36, 1.5, Math.min(w, d) * 0.36), '#8a4b38', FX.brick);
        b.shape(GEO.cyl, place(cx, y1 + 1.55, cz, Math.min(w, d) * 0.4, 0.2, Math.min(w, d) * 0.4), '#d9b14a');
        for (const f of sidesOf(faces)) { b.onFace(f, f.su / 2 - 0.55, 0.35, 1.1, 0.75, '#2d2725', 0.04); b.onFace(f, f.su / 2 - 0.42, 0.42, 0.84, 0.55, '#ff7a2f', 0.06, FX.glow); }
        break;
      }
      case 'panggung': shell(b, box, faces, '#5f7f86', '#9fb0ae', FX.plate, FX.plate); break;
      case 'tangga': shell(b, box, faces, '#c9962c', '#d8dcd8', FX.plain); break;
      case 'pohon': case 'lampu':
        b.shape(GEO.cyl6, place(cx, 1.7, cz, 0.09, 3.4, 0.09), '#4c5154');
        b.shape(GEO.cone, place(cx, 3.45, cz, 0.5, 0.35, 0.5), '#e0a526');
        b.shape(GEO.ico, place(cx, 3.2, cz, 0.2), '#ffd48a', FX.glow);
        b.block(cx - 0.18, 0, cz - 0.18, cx + 0.18, 0.5, cz + 0.18, '#e0a526');
        bunting(b, cx - 0.9, cz - 0.6, cx + 0.9, cz + 0.6, 2.75, ['#e0a526', '#3d3a3a']);
        break;
    }
  },

  backdrop(b, layout, a, rng) {
    outskirts(layout, a, rng, 20, 10, 36, (x, z) => {
      if (rng() < 0.45) {
        const h = 16 + rng() * 14, r = 1.3 + rng() * 0.8;
        b.shape(GEO.cyl, place(x, h / 2, z, r, h, r), '#b5583f', FX.brick);
        b.shape(GEO.cyl, place(x, h - 1.2, z, r * 1.12, 1.4, r * 1.12), '#f1ebdf');
        for (let i = 0; i < 4; i++) b.shape(GEO.blob, place(x + i * 1.7, h + 1.5 + i * 1.7, z + i * 0.6, 1.5 + i * 0.7), '#efe6df');
        return;
      }
      const w = 6 + rng() * 6, h = 6 + rng() * 8;
      b.block(x - w / 2, 0, z - w / 2, x + w / 2, h, z + w / 2, pick(rng, WALLS));
      if (rng() < 0.5) b.shape(GEO.blob, place(x, h, z, w * 0.42), '#c9ced0');
    });
  },
};

function pipe(f: Parameters<Theme['box']>[2][number], h: number): ReturnType<typeof place> {
  const mx = f.O[0] + f.U[0] * f.su / 2 + f.N[0] * 0.2, mz = f.O[2] + f.U[2] * f.su / 2 + f.N[2] * 0.2;
  return f.U[0] ? place(mx, h, mz, 0.13, f.su, 0.13, 0, 0, Math.PI / 2) : place(mx, h, mz, 0.13, f.su, 0.13, 0, Math.PI / 2, 0);
}
