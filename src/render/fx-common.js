// Shared helpers for the FX layer (particles, lighting, weather, post).
// Pure module: no DOM access at import time. Canvases are created lazily.
import { G } from '../G.js';

// --- graphics quality presets (Brief §6: Low = minimal, Medium = standard, High = enhanced) ---
export const QUALITY = {
  low: {
    id: 'low', particles: 0.45, maxParticles: 220, ambientCap: 14, ambientRate: 0.35,
    lights: 10, glow: false, bloom: false, grade: false, vignette: 0.6, lightScale: 0.5,
    weather: 0.4, fogTexture: false, cloudShadows: false, particleGlow: false, shadows: false, twinkle: false,
  },
  medium: {
    id: 'medium', particles: 0.75, maxParticles: 520, ambientCap: 44, ambientRate: 0.7,
    lights: 28, glow: true, bloom: false, grade: false, vignette: 0.85, lightScale: 1,
    weather: 0.7, fogTexture: true, cloudShadows: true, particleGlow: true, shadows: false, twinkle: true,
  },
  high: {
    id: 'high', particles: 1, maxParticles: 1000, ambientCap: 96, ambientRate: 1,
    lights: 56, glow: true, bloom: true, grade: true, vignette: 1, lightScale: 1,
    weather: 1, fogTexture: true, cloudShadows: true, particleGlow: true, shadows: true, twinkle: true,
  },
};
export function quality() { return QUALITY[G.settings?.graphics] || QUALITY.medium; }
export const reduceMotion = () => !!G.settings?.reduceMotion;

// --- adaptive load: shrinks optional effects when frames get slow, recovers slowly ---
// Called by the particle system once per fixed step; several modules read adaptive().
let adapt = 1, adaptT = 0, slow = 0;
export function adaptive() { return adapt; }
export function updateAdaptive(dt) {
  adaptT += dt; if (adaptT < 0.5) return adapt; adaptT = 0;
  if (G.mode !== 'play' && G.mode !== 'menu' && G.mode !== 'cinematic') return adapt;   // ignore loading stalls
  const ms = G.loop?.fps?.frameMs || 16.7;
  const cap = G.settings?.fpsCap === 30 ? 34.5 : 17.6;          // budget per displayed frame
  if (ms > cap * 1.28) { if (++slow >= 2) adapt = Math.max(0.3, adapt - 0.12); }   // two slow windows in a row
  else { slow = 0; if (ms < cap * 1.08) adapt = Math.min(1, adapt + 0.08); }
  return adapt;
}

// --- colours ---
const rgbCache = new Map();
// '#rgb' | '#rrggbb' | 'rgb(...)' -> [r,g,b] 0..255 (cached; never call per frame with new strings)
export function rgb(c) {
  let v = rgbCache.get(c); if (v) return v;
  let r = 255, g = 255, b = 255;
  if (typeof c === 'string') {
    if (c[0] === '#') {
      let h = c.slice(1); if (h.length === 3 || h.length === 4) h = h[0] + h[0] + h[1] + h[1] + h[2] + h[2];
      r = parseInt(h.slice(0, 2), 16); g = parseInt(h.slice(2, 4), 16); b = parseInt(h.slice(4, 6), 16);
    } else { const m = c.match(/[\d.]+/g); if (m && m.length >= 3) { r = +m[0]; g = +m[1]; b = +m[2]; } }
  }
  if (!(r >= 0)) r = 255; if (!(g >= 0)) g = 255; if (!(b >= 0)) b = 255;
  v = [r, g, b]; rgbCache.set(c, v); return v;
}
const hx = v => { v = v < 0 ? 0 : v > 255 ? 255 : Math.round(v); return (v < 16 ? '0' : '') + v.toString(16); };
export const hex = (r, g, b) => '#' + hx(r) + hx(g) + hx(b);
export function mix(a, b, t) { const A = rgb(a), B = rgb(b); return hex(A[0] + (B[0] - A[0]) * t, A[1] + (B[1] - A[1]) * t, A[2] + (B[2] - A[2]) * t); }
// Hue-shifted shades (art style: shadows drift to violet, highlights to warm) — cached per colour.
const shadeCache = new Map();
export function shades(c) {
  let s = shadeCache.get(c); if (s) return s;
  const [r, g, b] = rgb(c);
  const dark = hex(r * 0.55 + 18 * 0.45, g * 0.5 + 10 * 0.5, b * 0.62 + 40 * 0.38);
  const light = hex(r + (255 - r) * 0.45, g + (250 - g) * 0.42, b + (220 - b) * 0.32);
  const outline = hex(r * 0.28 + 16, g * 0.22 + 10, b * 0.34 + 26);
  s = { dark, base: c, light, outline }; shadeCache.set(c, s); return s;
}

// Cheap smooth pseudo-noise for flicker in [-1, 1].
export function flick(t, ph) {
  return 0.55 * Math.sin(t * 9.1 + ph) + 0.3 * Math.sin(t * 23.7 + ph * 2.1) + 0.15 * Math.sin(t * 41.3 + ph * 0.7);
}
// Fast xorshift RNG for effects (not deterministic gameplay).
let seed = 0x9e3779b9;
export function rnd() { seed ^= seed << 13; seed ^= seed >>> 17; seed ^= seed << 5; return (seed >>> 0) / 4294967296; }
export const rr = (a, b) => a + (b - a) * rnd();

// Canvas creation (lazy; works in browsers and workers).
export function canvas(w, h) {
  if (typeof document !== 'undefined') { const c = document.createElement('canvas'); c.width = w; c.height = h; return c; }
  if (typeof OffscreenCanvas !== 'undefined') return new OffscreenCanvas(w, h);
  return null;
}
export const hasCanvas = () => typeof document !== 'undefined' || typeof OffscreenCanvas !== 'undefined';

// Time of day helpers (read defensively: the time system may not be running yet).
export function clockMinutes() {
  const now = G.systems?.time?.now?.();
  if (now && typeof now.hour === 'number') return now.hour * 60 + (typeof now.min === 'number' && now.min < 60 ? now.min : 0);
  const m = G.state?.world?.min; return typeof m === 'number' ? m : 720;
}
// 0 (night) .. 1 (full day). Uses the time system when present, otherwise derives from the clock.
export function daylight() {
  const fn = G.systems?.time?.daylight;
  if (typeof fn === 'function') { const v = fn.call(G.systems.time); if (typeof v === 'number' && isFinite(v)) return v < 0 ? 0 : v > 1 ? 1 : v; }
  if (!G.state?.world || !G.systems?.time?.now) return 1;   // no clock running: keep the day look
  const h = (clockMinutes() / 60) % 24;
  // dawn 5:30-7:00, dusk 18:00-20:30
  if (h >= 7 && h < 18) return 1;
  if (h >= 5.5 && h < 7) return smooth01((h - 5.5) / 1.5);
  if (h >= 18 && h < 20.5) return 1 - smooth01((h - 18) / 2.5);
  return 0;
}
export const smooth01 = t => { t = t < 0 ? 0 : t > 1 ? 1 : t; return t * t * (3 - 2 * t); };
export const season = () => { const s = G.systems?.time?.now?.()?.season ?? G.state?.world?.season ?? 0; return (s | 0) & 3; };
// Zone helpers
export const zoneStyle = z => (z && (z.style || z.def?.style || z.id)) || '';
export const isMine = z => !!z && typeof z.id === 'string' && z.id.startsWith('mine:');
export const isDarkZone = z => !!z && !!(z.dark || z.def?.dark);
