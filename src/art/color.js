// Color helpers for pixel art. Colors are '#rrggbb' / '#rrggbbaa' strings or
// packed uint32 (ABGR little-endian, the layout of ImageData as Uint32Array).
const cache = new Map();
export function pack(c) {
  if (typeof c === 'number') return c >>> 0;
  if (c == null) return 0;
  let v = cache.get(c);
  if (v !== undefined) return v;
  const h = c.replace('#', '');
  const r = parseInt(h.slice(0, 2), 16), g = parseInt(h.slice(2, 4), 16), b = parseInt(h.slice(4, 6), 16);
  const a = h.length >= 8 ? parseInt(h.slice(6, 8), 16) : 255;
  v = ((a << 24) | (b << 16) | (g << 8) | r) >>> 0;
  cache.set(c, v); return v;
}
export const unpack = v => [v & 255, (v >>> 8) & 255, (v >>> 16) & 255, (v >>> 24) & 255];
export const toHex = (r, g, b) => '#' + [r, g, b].map(x => Math.max(0, Math.min(255, Math.round(x))).toString(16).padStart(2, '0')).join('');
export function hexToRgb(hex) { const v = pack(hex); return [v & 255, (v >>> 8) & 255, (v >>> 16) & 255]; }
export function rgbToHsl(r, g, b) {
  r /= 255; g /= 255; b /= 255;
  const mx = Math.max(r, g, b), mn = Math.min(r, g, b); let h = 0, s = 0; const l = (mx + mn) / 2;
  if (mx !== mn) {
    const d = mx - mn; s = l > .5 ? d / (2 - mx - mn) : d / (mx + mn);
    h = mx === r ? (g - b) / d + (g < b ? 6 : 0) : mx === g ? (b - r) / d + 2 : (r - g) / d + 4; h /= 6;
  }
  return [h * 360, s, l];
}
export function hslToHex(h, s, l) {
  h = ((h % 360) + 360) % 360 / 360; s = Math.max(0, Math.min(1, s)); l = Math.max(0, Math.min(1, l));
  if (!s) return toHex(l * 255, l * 255, l * 255);
  const q = l < .5 ? l * (1 + s) : l + s - l * s, p = 2 * l - q;
  const f = t => { t = (t + 1) % 1; return t < 1 / 6 ? p + (q - p) * 6 * t : t < .5 ? q : t < 2 / 3 ? p + (q - p) * (2 / 3 - t) * 6 : p; };
  return toHex(f(h + 1 / 3) * 255, f(h) * 255, f(h - 1 / 3) * 255);
}
// Hue-shifted shade: amount<0 darkens toward cool/purple, >0 lightens toward warm/yellow.
export function shade(hex, amount) {
  const [r, g, b] = hexToRgb(hex); let [h, s, l] = rgbToHsl(r, g, b);
  const target = amount < 0 ? 250 : 55;            // shadows drift to blue-violet, lights to yellow
  let dh = ((target - h + 540) % 360) - 180;
  h += dh * Math.min(1, Math.abs(amount)) * 0.22;
  l += amount * 0.5; s = amount < 0 ? s * (1 - amount * 0.1) : s * (1 - amount * 0.25);
  return hslToHex(h, s, l);
}
export function mix(a, b, t) {
  const A = hexToRgb(a), B = hexToRgb(b);
  return toHex(A[0] + (B[0] - A[0]) * t, A[1] + (B[1] - A[1]) * t, A[2] + (B[2] - A[2]) * t);
}
// Generate a hue-shifted ramp of n colors centred on base (dark -> light).
export function ramp(base, n = 5, spread = 0.7) {
  const out = []; const mid = (n - 1) / 2;
  for (let i = 0; i < n; i++) out.push(shade(base, ((i - mid) / mid) * spread * 0.5));
  return out;
}
export function withAlpha(hex, a) { return hex.slice(0, 7) + Math.round(a * 255).toString(16).padStart(2, '0'); }
