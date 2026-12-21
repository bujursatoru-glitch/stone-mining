// Rig canvas: paints character parts as *material regions* into a part buffer,
// then resolves them to colours with consistent cel shading:
//   - per-part ramp (o,d,s,b,l,h), bottom-right shadow band, optional lit rim
//   - cast shadows (hair on face, head on torso, shirt on legs)
//   - separation lines where a part sits behind another shape
//   - coloured outer outline (darkest tone of the touching material)
// Coordinates are relative to the anchor (feet, bottom-centre).
import { PixelCanvas } from '../pixel.js';
import { pack } from '../color.js';

const TONE = { '#': 0, o: 1, d: 2, s: 3, b: 4, l: 5, h: 6, k: 7 };
const TK = [null, 'o', 'd', 's', 'b', 'l', 'h'];

export class Rig {
  constructor(w = 56, h = 60, ax = 28, ay = 50) {
    this.w = w; this.h = h; this.ax = ax; this.ay = ay;
    this.part = new Uint8Array(w * h); this.tone = new Uint8Array(w * h);
    this.defs = [null]; this.shapes = new Map(); this.pc = new PixelCanvas(w, h); this.selout = true;
  }
  reset() { this.part.fill(0); this.tone.fill(0); this.defs.length = 1; this.pc.data.fill(0); return this; }
  shapeId(name) { let s = this.shapes.get(name); if (s == null) { s = this.shapes.size + 1; this.shapes.set(name, s); } return s; }
  // Define a part (z order = definition order). opts:
  //  shape: shading group name; sh:[dx,dy] shadow offset (null = no auto shadow);
  //  rim: lit top-left edge; edge: tone used where this part touches a shape in front;
  //  recv: {shapeName: depth} cast-shadow receivers; outline: false to skip outer outline;
  //  deep: corner deep-shadow
  def(ramp, o = {}) {
    const d = {
      ramp, rp: [0, pack(ramp.o), pack(ramp.d), pack(ramp.s), pack(ramp.b), pack(ramp.l), pack(ramp.h)],
      shape: this.shapeId(o.shape || ('p' + this.defs.length)), sh: o.sh === undefined ? [1, 1] : o.sh, sh2: o.sh2 || null,
      rim: !!o.rim, edge: o.edge === undefined ? 2 : (o.edge ? TONE[o.edge] : 0), recv: null, outline: o.outline !== false, deep: !!o.deep,
      oTone: o.oTone ? TONE[o.oTone] : 1, so: pack(ramp.so || ramp.o),
    };
    if (o.recv) { d.recv = []; for (const k in o.recv) d.recv.push([this.shapeId(k), o.recv[k]]); }
    this.defs.push(d); return this.defs.length - 1;
  }
  idx(x, y) { x += this.ax; y += this.ay; return (x < 0 || y < 0 || x >= this.w || y >= this.h) ? -1 : y * this.w + x; }
  set(id, x, y, t = 0) { const i = this.idx(x | 0, y | 0); if (i >= 0) { this.part[i] = id; this.tone[i] = t; } return this; }
  erase(x, y) { const i = this.idx(x | 0, y | 0); if (i >= 0) { this.part[i] = 0; this.tone[i] = 0; } return this; }
  // force a tone on pixels already belonging to part id (or any part if id=0)
  mark(x, y, t, id = 0) { const i = this.idx(x | 0, y | 0); if (i >= 0 && this.part[i] && (!id || this.part[i] === id)) this.tone[i] = TONE[t] ?? t; return this; }
  markShape(x, y, t, shape) { const i = this.idx(x | 0, y | 0); if (i >= 0 && this.part[i] && this.defs[this.part[i]].shape === this.shapeId(shape)) this.tone[i] = TONE[t]; return this; }
  at(x, y) { const i = this.idx(x | 0, y | 0); return i < 0 ? 0 : this.part[i]; }
  shapeAt(x, y) { const p = this.at(x, y); return p ? this.defs[p].shape : 0; }
  rect(id, x, y, w, h, t = 0) { for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) this.set(id, x + i, y + j, t); return this; }
  ellipse(id, cx, cy, rx, ry, t = 0) {
    for (let y = Math.floor(cy - ry - 1); y <= Math.ceil(cy + ry + 1); y++) for (let x = Math.floor(cx - rx - 1); x <= Math.ceil(cx + rx + 1); x++) {
      const dx = (x - cx) / (rx + 0.5), dy = (y - cy) / (ry + 0.5); if (dx * dx + dy * dy <= 1) this.set(id, x, y, t);
    }
    return this;
  }
  poly(id, pts, t = 0) {
    let minY = Infinity, maxY = -Infinity; for (const p of pts) { if (p[1] < minY) minY = p[1]; if (p[1] > maxY) maxY = p[1]; }
    for (let y = Math.floor(minY); y <= Math.ceil(maxY); y++) {
      const xs = []; const yy = y + 0.5;
      for (let i = 0; i < pts.length; i++) { const a = pts[i], b = pts[(i + 1) % pts.length]; if ((a[1] <= yy) !== (b[1] <= yy)) xs.push(a[0] + (yy - a[1]) / (b[1] - a[1]) * (b[0] - a[0])); }
      xs.sort((a, b) => a - b);
      for (let k = 0; k + 1 < xs.length; k += 2) for (let x = Math.round(xs[k]); x < Math.round(xs[k + 1]); x++) this.set(id, x, y, t);
    }
    return this;
  }
  // Bresenham line with square brush of size w (brush anchored top-left)
  line(id, x0, y0, x1, y1, w = 1, t = 0) {
    x0 = Math.round(x0); y0 = Math.round(y0); x1 = Math.round(x1); y1 = Math.round(y1);
    const dx = Math.abs(x1 - x0), dy = -Math.abs(y1 - y0), sx = x0 < x1 ? 1 : -1, sy = y0 < y1 ? 1 : -1; let err = dx + dy;
    for (;;) {
      if (w === 1) this.set(id, x0, y0, t); else this.rect(id, x0, y0, w, w, t);
      if (x0 === x1 && y0 === y1) break; const e2 = 2 * err; if (e2 >= dy) { err += dy; x0 += sx; } if (e2 <= dx) { err += dx; y0 += sy; }
    }
    return this;
  }
  // String stamp. '#' auto tone, o/d/s/b/l/h forced tone, 'x' erases, '.'/' ' skip.
  // Multiple parts: map maps characters to [partId, tone] (e.g. {A:[hairId,0]}).
  stamp(id, rows, x, y, flip = false, map = null) {
    for (let r = 0; r < rows.length; r++) {
      const row = rows[r]; const n = row.length;
      for (let c = 0; c < n; c++) {
        const ch = row[c]; if (ch === '.' || ch === ' ') continue;
        const px = x + (flip ? n - 1 - c : c), py = y + r;
        if (ch === 'x') { this.erase(px, py); continue; }
        if (map && map[ch]) { const m = map[ch]; this.set(m[0], px, py, m[1] || 0); continue; }
        const t = TONE[ch]; if (t === undefined) continue;
        this.set(id, px, py, t);
      }
    }
    return this;
  }
  // Resolve parts to colours into this.pc (a PixelCanvas of w x h).
  resolve() {
    const { w, h, part, tone, defs } = this; const out = this.pc.data; out.fill(0);
    const sh = (x, y) => (x < 0 || y < 0 || x >= w || y >= h) ? 0 : (part[y * w + x] ? defs[part[y * w + x]].shape : 0);
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const i = y * w + x; const p = part[i]; if (!p) continue;
      const D = defs[p]; let t = tone[i];
      if (t === 0) {
        t = 4; const s = D.shape;
        if (D.sh && sh(x + D.sh[0], y + D.sh[1]) !== s) t = 3;
        if (D.sh2 && sh(x + D.sh2[0], y + D.sh2[1]) !== s) t = 3;
        if (D.deep && sh(x + 1, y) !== s && sh(x, y + 1) !== s) t = 2;
        if (t === 4 && D.rim && (sh(x - 1, y) !== s || sh(x, y - 1) !== s) && sh(x - 1, y - 1) !== s) t = 5;
        if (D.recv) for (const [rs, depth] of D.recv) { for (let k = 1; k <= depth; k++) if (sh(x, y - k) === rs) { t = t === 3 ? 2 : 3; break; } }
        if (D.edge) {
          const n1 = part[i - 1], n2 = part[i + 1], n3 = y > 0 ? part[i - w] : 0, n4 = y < h - 1 ? part[i + w] : 0;
          if ((n1 > p && defs[n1].shape !== s && x > 0) || (n2 > p && defs[n2].shape !== s && x < w - 1) || (n3 > p && defs[n3].shape !== s) || (n4 > p && defs[n4].shape !== s)) t = D.edge;
        }
      } else if (t === 7) t = 4;
      out[i] = D.rp[t];
    }
    // outer outline
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const i = y * w + x; if (part[i]) continue;
      let q = 0, lit = false;
      if (y < h - 1 && part[i + w]) { q = part[i + w]; lit = true; }
      else if (x > 0 && part[i - 1]) q = part[i - 1];
      else if (x < w - 1 && part[i + 1]) { q = part[i + 1]; lit = true; }
      else if (y > 0 && part[i - w]) q = part[i - w];
      if (q && defs[q].outline) out[i] = lit && this.selout ? defs[q].so : defs[q].rp[defs[q].oTone];
    }
    return this.pc;
  }
  // Post-resolve pixel (relative coords). onlyShape: name of the shape that must be under it.
  dot(x, y, color, onlyShape) {
    const i = this.idx(x | 0, y | 0); if (i < 0) return this;
    if (onlyShape && (!this.part[i] || this.defs[this.part[i]].shape !== this.shapeId(onlyShape))) return this;
    this.pc.data[i] = pack(color); return this;
  }
  // Post-resolve: is the pixel covered by the given shape?
  isShape(x, y, shape) { const p = this.at(x, y); return !!p && this.defs[p].shape === this.shapeId(shape); }
  // Crop the resolved canvas to a fixed box (bw x bh with anchor at bx,by inside it) or to bounds.
  crop(box) {
    const pc = this.pc;
    if (box) {
      const out = new PixelCanvas(box.w, box.h); const ox = this.ax - box.ox, oy = this.ay - box.oy;
      for (let y = 0; y < box.h; y++) for (let x = 0; x < box.w; x++) { const sx = x + ox, sy = y + oy; if (sx >= 0 && sy >= 0 && sx < pc.w && sy < pc.h) out.data[y * box.w + x] = pc.data[sy * pc.w + sx]; }
      return { pc: out, ox: box.ox, oy: box.oy };
    }
    const b = pc.bounds(); if (!b) return { pc: new PixelCanvas(1, 1), ox: 0, oy: 0 };
    // keep anchor x symmetric-friendly: include at least the anchor column
    const out = new PixelCanvas(b.w, b.h);
    for (let y = 0; y < b.h; y++) for (let x = 0; x < b.w; x++) out.data[y * b.w + x] = pc.data[(y + b.y) * pc.w + x + b.x];
    return { pc: out, ox: this.ax - b.x, oy: this.ay - b.y };
  }
}
export { TK };
