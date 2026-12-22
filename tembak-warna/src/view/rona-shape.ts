import type { Piece, Vec } from './kit.ts';
import { Kit } from './kit.ts';

/** Clothes. The hat's crown and the shoes always take the loaded paint, whatever the outfit. */
export interface Look { coat: string; trim: string; skin: string; hair: string; pants: string; badge: string; hat: 'ember' | 'pet' | 'helm' | 'caping' }
export const DEFAULT_LOOK: Look = { coat: '#f7f1e3', trim: '#26324a', skin: '#b97a4b', hair: '#4b2d1b', pants: '#3a4a6b', badge: '#e8b23c', hat: 'ember' };

export const HIP = { x: 0.148, y: 0.56 }, LEG = 0.23, ANKLE = 0.1, TOE = 0.13, HEEL = 0.11;
export const SHOULDER = { x: 0.4, y: 1.08 }, ARM = 0.26;
export const HIPS_Y = 0.6, CHEST_Y = 0.66;
/** Where the left hand holds each weapon, relative to the right hand. */
export const FORE: readonly Vec[] = [[0, 0.3, -0.1], [0, -0.05, -0.34], [0, 0, -0.36]];

const W = '#ffffff', kit = (): Kit => new Kit();

/** Rona: a block figure in a raincoat, bucket hat in the loaded colour, three paint vials on the back. Numbers are metres in the figure's own space. */
export function ronaPieces(paints: readonly string[], look: Look): Record<string, Piece> {
  const { coat, trim, skin, hair, pants, badge } = look, out: Record<string, Piece> = {};
  out.hips = [kit().block(pants, [0, 0.6, 0], [0.5, 0.15, 0.28]), [0, HIPS_Y, 0]];
  out.hem = [kit().block(coat, [0, 0.61, 0], [0.63, 0.16, 0.37]), [0, 0.7, 0], 'hips'];
  const chest = kit().block(coat, [0, 0.86, 0], [0.58, 0.6, 0.32]).block(trim, [0, 1.14, 0], [0.4, 0.08, 0.34], 0.015)
    .pixels(['sss', 's.s', 'sss'], [-0.19, 0.76, -0.165], 0.05).pixels(['sss', 's.s', 'sss'], [0.19, 0.76, -0.165], 0.05)
    .block(trim, [-0.2, 0.9, -0.01], [0.07, 0.56, 0.35], 0.01).block(trim, [0.2, 0.9, -0.01], [0.07, 0.56, 0.35], 0.01);
  for (let i = 0; i < 7; i++) { const y = 0.84 + (3 - i) * 0.075; chest.block(trim, [0.0375, y, -0.165], [0.075, 0.075, 0.024], 0).block(i % 2 ? badge : trim, [-0.0375, y, -0.165], [0.075, 0.075, 0.024], 0); }
  out.chest = [chest, [0, CHEST_Y, 0], 'hips'];

  out.head = [kit().block(skin, [0, 1.42, -0.01], [0.5, 0.46, 0.46]).block(hair, [0, 1.46, 0.09], [0.55, 0.44, 0.34]).block(hair, [0, 1.6, -0.03], [0.55, 0.14, 0.5])
    .pixels(['WW..WW', 'WW..WW'], [0, 1.482, -0.245], 0.068), [0, 1.17, 0], 'chest'];
  out.eyes = [kit().block('#050506', [-0.102, 1.482, -0.25], [0.068, 0.136, 0.024], 0).block('#050506', [0.102, 1.482, -0.25], [0.068, 0.136, 0.024], 0), [0, 1.482, -0.25], 'head'];
  const lids = kit(), dark = shade(skin, 0.86);
  for (const x of [-0.136, 0.136]) lids.block(skin, [x, 1.485, -0.262], [0.148, 0.15, 0.02], 0).block(dark, [x, 1.418, -0.264], [0.148, 0.018, 0.022], 0);
  out.lids = [lids, [0, 1.56, -0.26], 'head'];
  for (const [n, x] of [['browL', -0.136], ['browR', 0.136]] as const) out[n] = [kit().block(hair, [x, 1.545, -0.272], [0.17, 0.045, 0.03], 0), [x, 1.545, -0.272], 'head'];
  const mouth = (rows: string[], y = 1.312): Piece => [kit().pixels(rows, [0, y, -0.245], 0.068), [0, y, -0.245], 'head'];
  out.mouth0 = mouth(['mm']); out.mouth1 = mouth(['m..m', '.mm.'], 1.3); out.mouth2 = mouth(['mm', 'KK'], 1.29); out.mouth3 = mouth(['mWWm', '.mm.'], 1.3); out.mouth4 = mouth(['.mm.', 'm..m'], 1.29);
  out.hair = [kit().block(hair, [0, 1.3, 0.2], [0.5, 0.26, 0.14]), [0, 1.43, 0.16], 'head'];
  out.hat = [hatKit(look), [0, 1.66, 0], 'head'];

  out.pack = [kit().block(trim, [0, 0.89, 0.24], [0.52, 0.54, 0.17]).block(shade(trim, 0.5), [0, 0.9, 0.33], [0.46, 0.42, 0.03], 0).block(trim, [0, 0.65, 0.4], [0.54, 0.07, 0.2]).block(trim, [0, 1.15, 0.4], [0.54, 0.07, 0.2]), [0, 1.12, 0.16], 'chest'];
  paints.forEach((c, i) => { out[`vial${i}`] = [kit().as(2).block(c, [-0.16 + i * 0.16, 0.9, 0.41], [0.12, 0.43, 0.12], 0.015), [-0.16 + i * 0.16, 0.685, 0.41], 'pack']; });

  for (const [s, x] of [['L', -1], ['R', 1]] as const) {
    const a: Vec = [x * SHOULDER.x, SHOULDER.y, 0], h: Vec = [x * HIP.x, HIP.y, 0];
    out[`arm${s}`] = [kit().block(coat, [a[0], a[1] - 0.1, 0], [0.22, 0.36, 0.24]), a];
    out[`fore${s}`] = [kit().block(coat, [a[0], a[1] - 0.07, 0], [0.205, 0.26, 0.225]).block(trim, [a[0], a[1] - 0.185, 0], [0.235, 0.06, 0.255], 0.01).block(skin, [a[0], a[1] - 0.27, 0], [0.19, 0.13, 0.21]), a];
    out[`thigh${s}`] = [kit().block(pants, [h[0], h[1] - 0.09, 0], [0.26, 0.32, 0.28]), h];
    out[`shin${s}`] = [kit().block(pants, [h[0], h[1] - 0.08, 0], [0.245, 0.3, 0.265]), h];
    out[`foot${s}`] = [kit().as(1).block(W, [h[0], ANKLE, -0.03], [0.28, 0.2, 0.36]), [h[0], ANKLE, 0]];
  }

  // weapons, held at the origin and pointing to -z
  const grip = (): Kit => kit().block(trim, [0, 0, -0.08], [0.1, 0.2, 0.12], 0.01), steel = '#e9eef5';
  out.gun = [null, [0, 0, 0]];
  out.gun0 = [grip().block(trim, [0, 0.13, -0.14], [0.17, 0.17, 0.5]).block(steel, [0, 0.13, -0.43], [0.12, 0.12, 0.16], 0.01).block(trim, [0, 0.13, -0.52], [0.19, 0.19, 0.08], 0.02)
    .as(1).block(W, [0, 0.32, -0.1], [0.2, 0.22, 0.28]), [0, 0, 0], 'gun'];
  out.gun1 = [grip().block(trim, [0, 0.12, -0.12], [0.2, 0.2, 0.56]).block(steel, [0, 0.24, -0.08], [0.1, 0.05, 0.36], 0.01).block(steel, [0, 0.12, -0.45], [0.3, 0.1, 0.14], 0.01).block(trim, [0, 0.12, -0.54], [0.42, 0.15, 0.07], 0.02).block(steel, [0, 0.12, 0.2], [0.16, 0.16, 0.1], 0.02)
    .as(1).block(W, [0, -0.07, -0.33], [0.17, 0.24, 0.17], 0.02), [0, 0, 0], 'gun'];
  out.gun2 = [grip().block(steel, [0, 0.19, -0.1], [0.32, 0.32, 0.72], 0.05).block(trim, [0, 0.19, 0.22], [0.36, 0.36, 0.1], 0.04).block(trim, [0, 0.19, -0.44], [0.38, 0.38, 0.09], 0.04).block(trim, [0, 0.02, -0.36], [0.1, 0.1, 0.14], 0.01).block(trim, [0.1, 0.4, -0.14], [0.05, 0.1, 0.12], 0.01), [0, 0, 0], 'gun'];
  out.balloon = [kit().as(1).block(W, [0, 0.19, -0.56], [0.28, 0.28, 0.26], 0.06).block(W, [0, 0.19, -0.7], [0.18, 0.18, 0.06], 0.02), [0, 0.19, -0.44], 'gun2'];
  return out;
}

function hatKit(l: Look): Kit {
  const k = kit();
  if (l.hat === 'pet') return k.as(1).block(W, [0, 1.75, 0.01], [0.56, 0.2, 0.54], 0.04).block(W, [0, 1.68, -0.36], [0.42, 0.05, 0.24], 0.02).as(0).block(l.badge, [0, 1.76, -0.265], [0.14, 0.1, 0.03], 0).block(l.trim, [0, 1.86, 0.01], [0.1, 0.04, 0.1], 0.01);
  if (l.hat === 'helm') return k.as(1).block(W, [0, 1.75, 0], [0.62, 0.2, 0.62], 0.05).block(W, [0, 1.87, 0], [0.44, 0.08, 0.5], 0.03).as(0).block(l.trim, [0, 1.92, 0], [0.12, 0.06, 0.52], 0.02).block(l.trim, [0, 1.66, -0.03], [0.68, 0.05, 0.72], 0.02).block('#ffffff', [0, 1.77, -0.32], [0.16, 0.12, 0.06], 0.02);
  if (l.hat === 'caping') return k.as(1).block(W, [0, 1.68, 0], [0.96, 0.05, 0.96], 0.02).block(W, [0, 1.74, 0], [0.72, 0.08, 0.72], 0.02).block(W, [0, 1.82, 0], [0.46, 0.08, 0.46], 0.02).block(W, [0, 1.9, 0], [0.2, 0.08, 0.2], 0.02).as(0).block(l.trim, [0, 1.655, 0], [0.56, 0.03, 0.54], 0);
  return k.as(1).block(W, [0, 1.69, 0], [0.76, 0.07, 0.74], 0.02).block(W, [0, 1.81, 0], [0.52, 0.2, 0.5], 0.035).as(0).block(l.trim, [0, 1.75, 0], [0.54, 0.05, 0.52], 0);
}

function shade(hex: string, k: number): string {
  const n = parseInt(hex.slice(1), 16);
  return `#${[n >> 16, (n >> 8) & 255, n & 255].map(v => Math.round(v * k).toString(16).padStart(2, '0')).join('')}`;
}
