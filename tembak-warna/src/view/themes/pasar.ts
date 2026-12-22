import { FX, GEO, place } from '../builder.ts';
import { awning, bunting, outskirts, pick, shell, sidesOf, verge, type Theme } from './theme.ts';

const WALLS = ['#3f5f8a', '#7a3f5e', '#2f6f78', '#8a5a3a', '#54497e'];
const CLOTH = ['#f2495c', '#19b5a5', '#ffb52e', '#e85fa8', '#3f8cff'];
const LAMP = ['#ffd36b', '#ff8a4c', '#ff6b81', '#7ee0c9'];

export const theme: Theme = {
  sky: { top: '#141a4a', low: '#8a4a7d', greyTop: '#3c3f47', greyLow: '#6f737b', stars: true },
  light: { sun: '#cfd8ff', sunPower: 1.55, dir: [-0.4, 1, 0.5], hemiSky: '#a9b4e0', hemiGround: '#5a4a52', hemiPower: 1.45, paintGlow: 0.2, exposure: 1.08 },
  fog: [30, 105],
  floor: { color: '#8b7a86', fx: FX.paving },
  motes: '#ffd98a',
  life: 'ngengat',

  box(b, box, faces, rng) {
    const { x0, y1, z0, x1, z1 } = box, cx = (x0 + x1) / 2, cz = (z0 + z1) / 2;
    switch (box.kind) {
      case 'gedung': {
        const wall = pick(rng, WALLS), cloth = pick(rng, CLOTH);
        shell(b, box, faces, wall, '#3a3346', FX.brick);
        b.block(x0 - 0.08, y1, z0 - 0.08, x1 + 0.08, y1 + 0.35, z1 + 0.08, '#2c2838', 0, true);
        for (const f of sidesOf(faces)) {
          const n = Math.max(1, Math.floor(f.su / 2)), gap = f.su / n;
          for (let i = 0; i < n; i++) {
            const u = (i + 0.5) * gap;
            b.onFace(f, u - 0.75, 0, 1.5, 2.1, '#2b2634', 0.04);
            b.onFace(f, u - 0.65, 0.95, 1.3, 1, '#ffcf73', 0.06, FX.glow);
            b.onFace(f, u - 0.65, 0.85, 1.3, 0.14, '#c98a4a', 0.12);
            awning(b, f, u, 2.25, 1.8, cloth);
            for (let v = 3.6; v + 1 < f.sv; v += 1.6) b.onFace(f, u - 0.4, v, 0.8, 0.95, rng() < 0.6 ? '#ffd98f' : '#39405e', 0.05, rng() < 0.6 ? FX.glow : 0);
            if (rng() < 0.45 && f.sv > 4.6) { // hanging shop sign
              b.onFace(f, u - 0.7, 3.05, 1.4, 0.45, pick(rng, CLOTH), 0.2, FX.glow);
            }
          }
        }
        break;
      }
      case 'pagar': {
        shell(b, box, faces, '#5e4a63', '#403449', FX.plank);
        for (const f of sidesOf(faces)) for (let u = 0.35; u < f.su; u += 0.7) { const top = 2.8; b.flex = (_x, y) => (top - y) * 0.9; b.onFace(f, u, 2.45 - Math.sin((u / f.su) * Math.PI) * 0.35, 0.18, 0.24, pick(rng, LAMP), 0.12, FX.swayGlow); }
        verge(b, faces, rng, 1.1, 0.34, ['#3f7f6a', '#55946a', '#2f6b5e']);
        break;
      }
      case 'peti': shell(b, box, faces, '#a8744a', '#c48e5e', FX.plank, FX.plank); break;
      case 'kios': {
        const cloth = pick(rng, CLOTH);
        shell(b, box, faces, '#7b5a48', cloth, FX.plank);
        for (const f of sidesOf(faces)) {
          b.onFace(f, 0.15, 1.05, f.su - 0.3, 0.75, '#ffdb8a', 0.03, FX.glow);
          b.onFace(f, 0, 0.92, f.su, 0.14, '#d9a066', 0.1);
          for (let u = 0.3; u < f.su - 0.2; u += 0.45) b.onFace(f, u, 1.06, 0.26, 0.2 + rng() * 0.2, pick(rng, CLOTH), 0.08);
          awning(b, f, f.su / 2, 1.95, f.su, cloth);
        }
        b.shape(GEO.ico, place(cx, y1 + 0.35, cz, 0.35, 0.45, 0.35), pick(rng, LAMP), FX.glow);
        break;
      }
      case 'ikon': { // carousel drum
        shell(b, box, faces, '#d8465f', '#f5c84b', FX.plank);
        const r = Math.min(x1 - x0, z1 - z0) * 0.45;
        b.shape(GEO.cyl, place(cx, y1 + 0.9, cz, 0.18, 1.8, 0.18), '#fff0c9');
        b.shape(GEO.cone, place(cx, y1 + 2.3, cz, r * 1.35, 1.1, r * 1.35), '#19b5a5');
        for (let i = 0; i < 8; i++) { const t = (i / 8) * Math.PI * 2; b.shape(GEO.ico, place(cx + Math.cos(t) * r * 1.25, y1 + 1.7, cz + Math.sin(t) * r * 1.25, 0.16), pick(rng, LAMP), FX.glow); }
        break;
      }
      case 'panggung': shell(b, box, faces, '#6a4c7d', '#9c7bb0', FX.plank, FX.plank); break;
      case 'tangga': shell(b, box, faces, '#5a3f6b', '#c3a2d6', FX.plain); break;
      case 'pohon': {
        b.shape(GEO.cyl6, place(cx, 0.9, cz, 0.2, 1.9, 0.2), '#5c4030');
        b.flex = (_x, y) => (y - 1.6) / 2.2;
        b.shape(GEO.blob, place(cx, 2.7, cz, 1.15, 1.1, 1.15, rng() * 3), '#2f8a63', FX.sway, faces);
        for (let i = 0; i < 6; i++) { const t = i * 1.05; b.shape(GEO.ico, place(cx + Math.cos(t) * 1.15, 2.3 + (i % 3) * 0.4, cz + Math.sin(t) * 1.15, 0.12), pick(rng, LAMP), FX.swayGlow); }
        break;
      }
      case 'lampu':
        b.shape(GEO.cyl6, place(cx, 1.7, cz, 0.07, 3.4, 0.07), '#3a3346');
        b.block(cx - 0.6, 3.3, cz - 0.04, cx + 0.6, 3.38, cz + 0.04, '#3a3346', 0, true);
        b.flex = (_x, y) => (3.36 - y) * 1.1; // lanterns hang from the arm and swing
        for (const s of [-0.5, 0.5]) { b.shape(GEO.blob, place(cx + s, 2.95, cz, 0.27, 0.34, 0.27), pick(rng, LAMP), FX.swayGlow); b.block(cx + s - 0.09, 2.52, cz - 0.09, cx + s + 0.09, 2.64, cz + 0.09, '#d64545', FX.sway); }
        bunting(b, cx, cz - 1.1, cx, cz + 1.1, 3.2, CLOTH);
        break;
    }
  },

  backdrop(b, layout, a, rng) {
    let wheel = false;
    outskirts(layout, a, rng, 22, 10, 36, (x, z) => {
      if (!wheel && rng() < 0.3) {
        wheel = true;
        const R = 9, y = R + 2.5, ry = rng() * 3;
        b.shape(GEO.torus, place(x, y, z, R, R, R, ry), '#e85fa8', FX.glow);
        b.shape(GEO.torus, place(x, y, z, R * 0.72, R * 0.72, R * 0.72, ry), '#7ee0c9', FX.glow);
        for (let i = 0; i < 8; i++) {
          const t = (i / 8) * Math.PI * 2, ex = Math.cos(t) * R, ey = Math.sin(t) * R;
          b.shape(GEO.cyl6, place(x + (ex / 2) * Math.cos(ry), y + ey / 2, z - (ex / 2) * Math.sin(ry), 0.12, R, 0.12, ry, 0, t - Math.PI / 2), '#cfc4dd');
          b.shape(GEO.blob, place(x + ex * Math.cos(ry), y + ey - 0.8, z - ex * Math.sin(ry), 0.9), CLOTH[i % CLOTH.length]!, FX.glow);
        }
        b.shape(GEO.cyl6, place(x, y / 2, z, 0.5, y, 0.5), '#54497e');
        return;
      }
      const w = 5 + rng() * 5, h = 6 + rng() * 11;
      b.block(x - w / 2, 0, z - w / 2, x + w / 2, h, z + w / 2, pick(rng, WALLS));
      for (let i = 0; i < 6; i++) { const u = (rng() - 0.5) * w * 0.7, v = 2 + rng() * (h - 3); b.block(x + u - 0.35, v, z - w / 2 - 0.05, x + u + 0.35, v + 0.8, z + w / 2 + 0.05, '#ffd98f', FX.glow); b.block(x - w / 2 - 0.05, v, z + u - 0.35, x + w / 2 + 0.05, v + 0.8, z + u + 0.35, '#ffb96b', FX.glow); }
    });
  },
};
