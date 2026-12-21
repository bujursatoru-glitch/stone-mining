// Character colour ramps (skin, hair, eyes, cloth). Every ramp has 6 tones:
//   o = coloured outline, d = deep shadow, s = shadow, b = base, l = light, h = highlight
// Shadows drift toward violet/blue, highlights toward warm yellow (hue shift).
import { shade, mix, rgbToHsl, hslToHex, hexToRgb } from '../color.js';
import { P } from '../palette.js';

// Generic hue-shifted ramp from a base colour.
// Hue-shifted ramp in HSL: shadows darken multiplicatively and drift toward
// blue-violet, lights brighten toward warm yellow. Never collapses to black.
function hueToward(h, target, deg) { const d = ((target - h + 540) % 360) - 180; return h + Math.sign(d) * Math.min(Math.abs(d), deg); }
function tone(hsl, lk, hueDeg, satK) {
  const [h, s0, l0] = hsl; const l = lk < 1 ? l0 * lk : l0 + (1 - l0) * (lk - 1);
  const hh = lk < 1 ? hueToward(h, 255, hueDeg) : hueToward(h, 52, hueDeg);
  return hslToHex(hh, Math.min(1, s0 * satK), Math.max(0.05, Math.min(0.97, l)));
}
export function mkRamp(base, k = 1) {
  const hsl = rgbToHsl(...hexToRgb(base));
  const o = tone(hsl, 1 - 0.66 * k, 22, 1.05), d = tone(hsl, 1 - 0.42 * k, 14, 1.06), s = tone(hsl, 1 - 0.2 * k, 7, 1.04);
  return { o, so: mix(o, d, 0.45), d, s, b: base, l: tone(hsl, 1 + 0.2 * k, 6, 0.96), h: tone(hsl, 1 + 0.42 * k, 12, 0.86) };
}
const R = (o, d, s, b, l, h) => ({ o, so: mix(o, d, 0.4), d, s, b, l, h });

// Skin tones (porcelain -> deep). Hand-tuned: warm lights, rosy-violet shadows.
export const SKINS = [
  R('#6e3a44', '#b36f72', '#e2a59a', '#fbd9c4', '#fff0e0', '#fff8ee'),   // 0 porcelain
  R('#6a3532', '#ad6a58', '#dc9c7c', '#f4c8a2', '#fde0c0', '#fff1dc'),   // 1 fair
  R('#5a2c2c', '#99574a', '#c98466', '#e8b089', '#f6cca4', '#fde4c4'),   // 2 warm tan (default)
  R('#4c2626', '#80493a', '#ae7150', '#d29a6c', '#e6b886', '#f4d2a4'),   // 3 olive
  R('#3a1c20', '#5e3430', '#87533a', '#a8704c', '#c48c62', '#dcab80'),   // 4 brown
  R('#28131a', '#432426', '#5f3628', '#7a4a34', '#99624a', '#b88062'),   // 5 deep
];
export const BLUSH = ['#f4a3a3', '#eb9a8f', '#e08a7c', '#d07866', '#b8605a', '#a05050'];

// Hair colours offered to the player (the base tone; ramps generated + tuned).
export const HAIR_COLORS = [
  { key: 'chestnut', base: '#6e3b26', name: { id: 'Cokelat Kastanye', en: 'Chestnut' } },
  { key: 'raven',    base: '#2e2840', name: { id: 'Hitam Gagak', en: 'Raven' } },
  { key: 'auburn',   base: '#a3432a', name: { id: 'Merah Tembaga', en: 'Auburn' } },
  { key: 'honey',    base: '#d6a040', name: { id: 'Pirang Madu', en: 'Honey Blonde' } },
  { key: 'silver',   base: '#b4b2c8', name: { id: 'Perak', en: 'Silver' } },
  { key: 'sakura',   base: '#df7c9c', name: { id: 'Merah Muda Sakura', en: 'Sakura Pink' } },
  { key: 'teal',     base: '#2e8a86', name: { id: 'Hijau Laut', en: 'Sea Teal' } },
  { key: 'lavender', base: '#8466c4', name: { id: 'Lavender', en: 'Lavender' } },
];
const hairCache = new Map();
export function hairRamp(base) {
  let r = hairCache.get(base); if (r) return r;
  // hair reads best with a strong dark/light split and a warm sheen
  const hsl = rgbToHsl(...hexToRgb(base));
  r = { o: tone(hsl, 0.36, 24, 1.05), d: tone(hsl, 0.58, 16, 1.08), s: tone(hsl, 0.8, 8, 1.04), b: base, l: tone(hsl, 1.24, 8, 0.95), h: tone(hsl, 1.5, 14, 0.85) };
  if (hsl[2] < 0.25) { r.l = tone(hsl, 1.3, 20, 0.9); r.h = tone(hsl, 1.55, 30, 0.7); r.o = tone(hsl, 0.5, 20, 1); r.d = tone(hsl, 0.7, 14, 1); r.s = tone(hsl, 0.86, 8, 1); }
  if (hsl[2] > 0.6) { r.o = tone(hsl, 0.42, 26, 1.3); r.d = tone(hsl, 0.68, 18, 1.2); r.h = mix(base, '#fff8ee', 0.75); }
  r.so = mix(r.o, r.d, 0.4);
  hairCache.set(base, r); return r;
}
const rampCache = new Map();
export function ramp(base, k = 1) {
  const key = base + '|' + k; let r = rampCache.get(key); if (r) return r;
  r = mkRamp(base, k); rampCache.set(key, r); return r;
}
export const EYE_COLORS = ['#5a3420', '#2c4c98', '#2a7a4a', '#7a3a8a', '#8a5a1a', '#3a6a7a'];
export function eyeRamp(base) { return { dark: shade(base, -0.45), base, light: shade(base, 0.3) }; }

// Material ramps used for accessories/tools.
export const M = {
  leather: R('#24140f', '#3d2217', '#5c3420', '#7d4a2b', '#a0663a', '#c4894f'),
  darkLeather: R('#160c10', '#2a1818', '#3d2217', '#54301f', '#70452a', '#8f5d38'),
  wood: R('#2a160f', '#4a2a18', '#6e4228', '#946038', '#b8834c', '#d9a868'),
  paleWood: R('#3d2a18', '#6a4a2a', '#94703e', '#b89458', '#d4b47a', '#ecd6a0'),
  stone: R('#1c1b22', '#3a3742', '#57525e', '#7a7480', '#a29ca3', '#cdc6c4'),
  iron: R('#1e2028', '#3c4250', '#5d6676', '#8792a2', '#b6c0cc', '#eef4f8'),
  copper: R('#2e140c', '#5a2a16', '#8f4524', '#c0673a', '#e8955e', '#ffd0a0'),
  gold: R('#3a2508', '#6b4510', '#a8701a', '#d9a12a', '#f2cd4c', '#fff6b8'),
  mythril: R('#10243a', '#1f4a6a', '#3484a0', '#52b8c8', '#8ce4e0', '#e0fff8'),
  eclipse: R('#0c0818', '#1d1430', '#33204e', '#4c2e72', '#7a4ab0', '#c8a0ff'),
  rust: R('#2a1410', '#4e281c', '#74402a', '#8c5a3e', '#a8785a', '#c8a080'),
  tin: R('#1e2a2c', '#3a4c4e', '#5a6e6c', '#7e948e', '#a8bcb2', '#dcece2'),
  glass: R('#1f3a55', '#2c5a7a', '#47a6b5', '#7ccbc8', '#c4ece0', '#ffffff'),
  straw: R('#4a3418', '#7a5a2a', '#a88440', '#d0aa5c', '#e8cc80', '#fbecb0'),
  paper: R('#5c4630', '#8a6c48', '#b8966a', '#e2cc9c', '#f2e4c0', '#fffaea'),
  brass: R('#3a2410', '#6a4818', '#9a7024', '#c89a38', '#e8c45c', '#fff0a0'),
  white: R('#5a5468', '#9a94a8', '#c8c2cc', '#ece6e4', '#fbf6ee', '#ffffff'),
  water: R('#123a5a', '#1f5a7a', '#2c7f99', '#5ab4d0', '#9adcec', '#e8fcff'),
  food: R('#4a2414', '#7a4020', '#b8742e', '#e0a64a', '#f4cc78', '#fff0b8'),
  rice: R('#5a5468', '#a8a2ae', '#d8d2d0', '#f4eee6', '#fffaf2', '#ffffff'),
  nori: R('#0e1a14', '#18281e', '#22382a', '#2e4a36', '#3e6046', '#58805e'),
  ink: R('#0e0a14', '#1a1420', '#2a2030', '#3a2e44', '#4e4060', '#6a5a80'),
  red: R(P.red[0], P.red[1], P.red[2], P.red[3], P.red[4], P.red[5]),
  green: R(P.green[0], P.green[1], P.green[2], P.green[3], P.green[4], P.green[5]),
  blossom: R(P.blossom[0], P.blossom[1], P.blossom[2], P.blossom[3], P.blossom[4], P.blossom[5]),
  leaf: R(P.leaf[0], P.leaf[1], P.leaf[2], P.leaf[3], P.leaf[4], P.leaf[5]),
  helmet: R('#2a2014', '#4e3a1c', '#7a5a24', '#a88030', '#d0aa48', '#f0d888'),
  coin: R('#3a2508', '#6b4510', '#a8701a', '#e0b030', '#f8dc60', '#fffbd0'),
  gem: R('#1b1640', '#2e2a78', '#4a4fb5', '#5f86e0', '#9fd4f8', '#ffffff'),
  lamp: R('#5a3a08', '#a8701a', '#f2b630', '#ffe070', '#fff6c0', '#ffffff'),
};
export const INK = '#1a1420';
export const WHITE = '#fff8ee';
