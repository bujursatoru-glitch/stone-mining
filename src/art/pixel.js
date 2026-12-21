// PixelCanvas: a tiny software pixel-art painter on a Uint32Array.
// Every sprite in STONE MINING is painted with this, then baked into atlas pages.
// Coordinates are integers; colors are '#hex' strings or packed uint32 (see color.js).
import { pack } from './color.js';
import { bayer } from './noise.js';

export class PixelCanvas {
  constructor(w, h) {
    this.w = w | 0; this.h = h | 0;
    this.data = new Uint32Array(this.w * this.h);
  }
  static from(rows, pal, opts) { const p = new PixelCanvas(rows[0].length, rows.length); p.stamp(rows, pal, 0, 0, opts); return p; }
  clone() { const p = new PixelCanvas(this.w, this.h); p.data.set(this.data); return p; }
  inb(x, y) { return x >= 0 && y >= 0 && x < this.w && y < this.h; }
  get(x, y) { return this.inb(x, y) ? this.data[y * this.w + x] : 0; }
  alpha(x, y) { return this.get(x, y) >>> 24; }
  opaque(x, y) { return (this.get(x, y) >>> 24) > 0; }
  set(x, y, c) { x |= 0; y |= 0; if (x >= 0 && y >= 0 && x < this.w && y < this.h) this.data[y * this.w + x] = pack(c); return this; }
  // Set only where already opaque (paint inside a silhouette)
  setIn(x, y, c) { if (this.opaque(x, y)) this.set(x, y, c); return this; }
  // Alpha-blend c over the existing pixel with opacity a (0..1)
  blend(x, y, c, a = 1) {
    x |= 0; y |= 0; if (!this.inb(x, y)) return this;
    const s = pack(c), i = y * this.w + x, d = this.data[i];
    const sa = ((s >>> 24) / 255) * a; if (sa <= 0) return this;
    const da = (d >>> 24) / 255, oa = sa + da * (1 - sa);
    const ch = sh => { const sc = (s >>> sh) & 255, dc = (d >>> sh) & 255; return Math.round((sc * sa + dc * da * (1 - sa)) / (oa || 1)); };
    this.data[i] = ((Math.round(oa * 255) << 24) | (ch(16) << 16) | (ch(8) << 8) | ch(0)) >>> 0;
    return this;
  }
  clear(x = 0, y = 0, w = this.w, h = this.h) { for (let j = y; j < y + h; j++) for (let i = x; i < x + w; i++) if (this.inb(i, j)) this.data[j * this.w + i] = 0; return this; }
  rect(x, y, w, h, c) { const v = pack(c); for (let j = y; j < y + h; j++) for (let i = x; i < x + w; i++) if (this.inb(i, j)) this.data[j * this.w + i] = v; return this; }
  frame(x, y, w, h, c) { this.hline(x, x + w - 1, y, c); this.hline(x, x + w - 1, y + h - 1, c); this.vline(x, y, y + h - 1, c); this.vline(x + w - 1, y, y + h - 1, c); return this; }
  hline(x0, x1, y, c) { for (let x = Math.min(x0, x1); x <= Math.max(x0, x1); x++) this.set(x, y, c); return this; }
  vline(x, y0, y1, c) { for (let y = Math.min(y0, y1); y <= Math.max(y0, y1); y++) this.set(x, y, c); return this; }
  // Bresenham line; returns the visited points.
  line(x0, y0, x1, y1, c) {
    x0 |= 0; y0 |= 0; x1 |= 0; y1 |= 0; const pts = [];
    const dx = Math.abs(x1 - x0), dy = -Math.abs(y1 - y0), sx = x0 < x1 ? 1 : -1, sy = y0 < y1 ? 1 : -1; let err = dx + dy;
    for (;;) { if (c != null) this.set(x0, y0, c); pts.push([x0, y0]); if (x0 === x1 && y0 === y1) break; const e2 = 2 * err; if (e2 >= dy) { err += dy; x0 += sx; } if (e2 <= dx) { err += dx; y0 += sy; } }
    return pts;
  }
  // Filled ellipse centred at (cx,cy) (may be .5 for even sizes)
  ellipse(cx, cy, rx, ry, c) {
    for (let y = Math.floor(cy - ry); y <= Math.ceil(cy + ry); y++) for (let x = Math.floor(cx - rx); x <= Math.ceil(cx + rx); x++) {
      const dx = (x + .5 - cx - .5) / (rx + .5), dy = (y + .5 - cy - .5) / (ry + .5);
      if (dx * dx + dy * dy <= 1) this.set(x, y, c);
    }
    return this;
  }
  circle(cx, cy, r, c) { return this.ellipse(cx, cy, r, r, c); }
  ring(cx, cy, r, c) {
    for (let y = Math.floor(cy - r - 1); y <= Math.ceil(cy + r + 1); y++) for (let x = Math.floor(cx - r - 1); x <= Math.ceil(cx + r + 1); x++) {
      const d = Math.hypot(x - cx, y - cy); if (d <= r + .5 && d > r - .5) this.set(x, y, c);
    }
    return this;
  }
  // Filled polygon (even-odd scanline). pts: [[x,y],...]
  poly(pts, c) {
    let minY = Infinity, maxY = -Infinity; for (const p of pts) { minY = Math.min(minY, p[1]); maxY = Math.max(maxY, p[1]); }
    for (let y = Math.floor(minY); y <= Math.ceil(maxY); y++) {
      const xs = []; const yy = y + .5;
      for (let i = 0; i < pts.length; i++) { const a = pts[i], b = pts[(i + 1) % pts.length]; if ((a[1] <= yy) !== (b[1] <= yy)) xs.push(a[0] + (yy - a[1]) / (b[1] - a[1]) * (b[0] - a[0])); }
      xs.sort((a, b) => a - b);
      for (let k = 0; k + 1 < xs.length; k += 2) for (let x = Math.round(xs[k]); x < Math.round(xs[k + 1]); x++) this.set(x, y, c);
    }
    return this;
  }
  // Per-pixel painter: fn(x,y,current) -> color | null (null keeps pixel)
  paint(fn, x0 = 0, y0 = 0, w = this.w, h = this.h) {
    for (let y = y0; y < y0 + h; y++) for (let x = x0; x < x0 + w; x++) { if (!this.inb(x, y)) continue; const c = fn(x, y, this.data[y * this.w + x]); if (c != null) this.data[y * this.w + x] = pack(c); }
    return this;
  }
  // Ordered dither of color c over a rect at density 0..1 (only on opaque pixels if onlyOpaque)
  dither(x, y, w, h, c, density = .5, onlyOpaque = false) {
    for (let j = y; j < y + h; j++) for (let i = x; i < x + w; i++) if (bayer(i, j) < density && (!onlyOpaque || this.opaque(i, j))) this.set(i, j, c);
    return this;
  }
  // Paint from string rows: pal maps chars to colors; '.' and ' ' are transparent.
  stamp(rows, pal, dx = 0, dy = 0, { flipX = false } = {}) {
    for (let y = 0; y < rows.length; y++) { const r = rows[y]; for (let x = 0; x < r.length; x++) { const ch = r[x]; if (ch === '.' || ch === ' ') continue; const c = pal[ch]; if (c == null) continue; this.set(dx + (flipX ? r.length - 1 - x : x), dy + y, c); } }
    return this;
  }
  // Composite another PixelCanvas on top (alpha over)
  draw(src, dx = 0, dy = 0, { flipX = false, alpha = 1 } = {}) {
    for (let y = 0; y < src.h; y++) for (let x = 0; x < src.w; x++) {
      const v = src.data[y * src.w + (flipX ? src.w - 1 - x : x)]; const a = v >>> 24; if (!a) continue;
      if (a === 255 && alpha === 1) this.set(dx + x, dy + y, v); else this.blend(dx + x, dy + y, v, alpha);
    }
    return this;
  }
  // 1px outline around opaque pixels. color may be fn(x,y,neighbourColor)->color for selective outlines.
  outline(color, { diagonal = false, sides = 'all' } = {}) {
    const src = this.data.slice(); const W = this.w, H = this.h;
    const op = (x, y) => x >= 0 && y >= 0 && x < W && y < H && (src[y * W + x] >>> 24) > 0;
    const nb = diagonal ? [[1, 0], [-1, 0], [0, 1], [0, -1], [1, 1], [-1, 1], [1, -1], [-1, -1]] : [[1, 0], [-1, 0], [0, 1], [0, -1]];
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
      if (op(x, y)) continue;
      for (const [ox, oy] of nb) {
        if (sides === 'bottom' && oy !== -1) continue;
        if (op(x + ox, y + oy)) { const c = typeof color === 'function' ? color(x, y, src[(y + oy) * W + x + ox]) : color; if (c != null) this.data[y * W + x] = pack(c); break; }
      }
    }
    return this;
  }
  // Recolor exact matches {from: to}
  recolor(map) { const m = new Map(Object.entries(map).map(([a, b]) => [pack(a), pack(b)])); for (let i = 0; i < this.data.length; i++) { const r = m.get(this.data[i]); if (r !== undefined) this.data[i] = r; } return this; }
  flipX() { const p = new PixelCanvas(this.w, this.h); for (let y = 0; y < this.h; y++) for (let x = 0; x < this.w; x++) p.data[y * this.w + x] = this.data[y * this.w + this.w - 1 - x]; return p; }
  // Bounding box of opaque pixels
  bounds() { let x0 = this.w, y0 = this.h, x1 = -1, y1 = -1; for (let y = 0; y < this.h; y++) for (let x = 0; x < this.w; x++) if (this.data[y * this.w + x] >>> 24) { if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y; } return x1 < 0 ? null : { x: x0, y: y0, w: x1 - x0 + 1, h: y1 - y0 + 1 }; }
  toCanvas() {
    const c = makeCanvas(this.w, this.h); const ctx = c.getContext('2d');
    const img = ctx.createImageData(this.w, this.h); new Uint32Array(img.data.buffer).set(this.data); ctx.putImageData(img, 0, 0);
    return c;
  }
}
export function makeCanvas(w, h) {
  if (typeof document !== 'undefined') { const c = document.createElement('canvas'); c.width = w; c.height = h; return c; }
  return new OffscreenCanvas(w, h);
}
// Wrapped set: scatter details across tile edges so tiles stay seamless.
PixelCanvas.prototype.wset = function (x, y, c) { return this.set(((x % this.w) + this.w) % this.w, ((y % this.h) + this.h) % this.h, c); };
