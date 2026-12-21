export const clamp = (v, a, b) => v < a ? a : v > b ? b : v;
export const lerp = (a, b, t) => a + (b - a) * t;
export const invLerp = (a, b, v) => (v - a) / (b - a);
export const smooth = t => t * t * (3 - 2 * t);
export const easeOut = t => 1 - (1 - t) * (1 - t);
export const easeInOut = t => t < .5 ? 2 * t * t : 1 - ((-2 * t + 2) ** 2) / 2;
export const easeOutBack = t => { const c = 1.70158; return 1 + (c + 1) * ((t - 1) ** 3) + c * ((t - 1) ** 2); };
export const dist = (ax, ay, bx, by) => Math.hypot(bx - ax, by - ay);
export const sign = v => v < 0 ? -1 : v > 0 ? 1 : 0;
export const approach = (v, target, step) => v < target ? Math.min(v + step, target) : Math.max(v - step, target);
// Frame-rate independent exponential smoothing factor.
export const damp = (rate, dt) => 1 - Math.exp(-rate * dt);
export const TILE = 16;
export const DIRS = ['down', 'up', 'left', 'right'];
export const DIR_VEC = { down: [0, 1], up: [0, -1], left: [-1, 0], right: [1, 0] };
export function dirFromVec(x, y, fallback = 'down') {
  if (!x && !y) return fallback;
  return Math.abs(x) > Math.abs(y) ? (x < 0 ? 'left' : 'right') : (y < 0 ? 'up' : 'down');
}
export const rectsOverlap = (a, b) => a.x < b.x + b.w && a.x + a.w > b.x && a.y < b.y + b.h && a.y + a.h > b.y;
