// Value noise helpers. `period` makes noise wrap (seamless tiles).
import { hash2 } from '../core/rng.js';
const fade = t => t * t * (3 - 2 * t);
export function vnoise(x, y, seed = 0, period = 0) {
  const x0 = Math.floor(x), y0 = Math.floor(y), fx = fade(x - x0), fy = fade(y - y0);
  const w = v => period ? ((v % period) + period) % period : v;
  const a = hash2(w(x0), w(y0), seed), b = hash2(w(x0 + 1), w(y0), seed);
  const c = hash2(w(x0), w(y0 + 1), seed), d = hash2(w(x0 + 1), w(y0 + 1), seed);
  return a + (b - a) * fx + (c - a) * fy + (a - b - c + d) * fx * fy;
}
// Fractal noise in [0,1). scale = feature size in pixels. period (px) for tileable output.
export function fbm(x, y, { seed = 0, scale = 8, octaves = 3, period = 0 } = {}) {
  let amp = 1, sum = 0, norm = 0, f = 1 / scale;
  for (let o = 0; o < octaves; o++) {
    const p = period ? Math.max(1, Math.round(period * f)) : 0;
    sum += vnoise(x * f, y * f, seed + o * 101, p) * amp; norm += amp; amp *= 0.5; f *= 2;
  }
  return sum / norm;
}
// 4x4 Bayer ordered-dither threshold in [0,1)
const BAYER = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
export const bayer = (x, y) => (BAYER[(y & 3) * 4 + (x & 3)] + 0.5) / 16;
