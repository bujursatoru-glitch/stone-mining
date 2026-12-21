// Map authoring kit (pure: no DOM). Used by the hand-composed hub maps
// (src/world/maps/*.js) and the mine floor generator.
//
//   const m = new MapCanvas(84, 64, '.');        // char grid, one char per tile
//   m.blob(cx, cy, rx, ry, '~', { seed, rough })  // organic ellipse
//   m.path([[x,y],...], width, '=', { seed })      // worn, wobbling path (spline)
//   const P = new Props(m);  P.add('tree_oak', 10, 12);  P.scatter([...], { rect, n, minDist })
//   return finish(m, P, { id, style, key, spawns, ... })
//
// Walkability helpers (walkGrid / bfs) are shared with tests: a tile is blocked when its
// terrain is solid (walls, cliffs, liquids) or a solid prop foot box overlaps it.
import { hash2, mulberry32 } from '../../core/rng.js';
import { PROPS } from '../../data/props.js';

export const T = 16;

// --- noise --------------------------------------------------------------------
const fade = t => t * t * (3 - 2 * t);
export function vnoise(x, y, s = 0) {
  const x0 = Math.floor(x), y0 = Math.floor(y), fx = fade(x - x0), fy = fade(y - y0);
  const a = hash2(x0, y0, s), b = hash2(x0 + 1, y0, s), c = hash2(x0, y0 + 1, s), d = hash2(x0 + 1, y0 + 1, s);
  return a + (b - a) * fx + (c - a) * fy + (a - b - c + d) * fx * fy;
}
export function noise(x, y, s = 0, scale = 6, oct = 2) {
  let amp = 1, sum = 0, norm = 0, f = 1 / scale;
  for (let o = 0; o < oct; o++) { sum += vnoise(x * f, y * f, s + o * 131) * amp; norm += amp; amp *= .5; f *= 2; }
  return sum / norm;
}
// Catmull-Rom spline through points -> dense list of [x, y] samples every `step` tiles
export function spline(pts, step = .35) {
  if (pts.length < 2) return pts.slice();
  const out = [];
  for (let i = 0; i < pts.length - 1; i++) {
    const p0 = pts[Math.max(0, i - 1)], p1 = pts[i], p2 = pts[i + 1], p3 = pts[Math.min(pts.length - 1, i + 2)];
    const len = Math.hypot(p2[0] - p1[0], p2[1] - p1[1]); const n = Math.max(1, Math.ceil(len / step));
    for (let k = 0; k < n; k++) {
      const t = k / n, t2 = t * t, t3 = t2 * t;
      const f = (a, b, c, d) => .5 * ((2 * b) + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t2 + (-a + 3 * b - 3 * c + d) * t3);
      out.push([f(p0[0], p1[0], p2[0], p3[0]), f(p0[1], p1[1], p2[1], p3[1])]);
    }
  }
  out.push(pts[pts.length - 1].slice());
  return out;
}

// --- char grid ----------------------------------------------------------------
export class MapCanvas {
  constructor(w, h, fill = '.') { this.w = w; this.h = h; this.g = new Array(w * h).fill(fill); }
  inb(x, y) { return x >= 0 && y >= 0 && x < this.w && y < this.h; }
  get(x, y) { return this.inb(x, y) ? this.g[y * this.w + x] : null; }
  // only: string of chars that may be overwritten (null = any); not: chars that must not be overwritten
  set(x, y, c, o) {
    x = Math.round(x); y = Math.round(y); if (!this.inb(x, y)) return;
    const cur = this.g[y * this.w + x];
    if (o) { if (o.only && !o.only.includes(cur)) return; if (o.not && o.not.includes(cur)) return; }
    this.g[y * this.w + x] = c;
  }
  rect(x, y, w, h, c, o) { for (let j = y; j < y + h; j++) for (let i = x; i < x + w; i++) this.set(i, j, c, o); return this; }
  // Organic ellipse: edge displaced by noise (rough 0..1)
  blob(cx, cy, rx, ry, c, o = {}) {
    const rough = o.rough ?? .3, s = o.seed ?? 1, sc = o.scale ?? 3;
    for (let y = Math.floor(cy - ry * (1 + rough) - 1); y <= cy + ry * (1 + rough) + 1; y++)
      for (let x = Math.floor(cx - rx * (1 + rough) - 1); x <= cx + rx * (1 + rough) + 1; x++) {
        const d = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2;
        if (d < 1 + rough * (noise(x, y, s, sc) - .5) * 2.2) this.set(x, y, c, o);
      }
    return this;
  }
  // filled circle, radius in tiles (tile (x,y) is covered when its centre is within r)
  disc(cx, cy, r, c, o) { for (let y = Math.floor(cy - r - 1); y <= Math.ceil(cy + r + 1); y++) for (let x = Math.floor(cx - r - 1); x <= Math.ceil(cx + r + 1); x++) if ((x - cx) ** 2 + (y - cy) ** 2 <= r * r) this.set(x, y, c, o); return this; }
  // Thick polyline through control points (smoothed by a spline). width in tiles; rough varies the width,
  // wobble displaces the centreline sideways (worn paths are never ruler-straight).
  path(pts, width, c, o = {}) {
    const s = o.seed ?? 3, rough = o.rough ?? .25, wob = o.wobble ?? 0;
    const pts2 = o.straight ? densify(pts) : spline(pts);
    for (let i = 0; i < pts2.length; i++) {
      let [x, y] = pts2[i];
      if (wob) {
        const a = pts2[Math.max(0, i - 1)], b = pts2[Math.min(pts2.length - 1, i + 1)];
        const dx = b[0] - a[0], dy = b[1] - a[1], l = Math.hypot(dx, dy) || 1;
        const off = (noise(i * .35, 0, s + 7, 4) - .5) * 2 * wob; x += -dy / l * off; y += dx / l * off;
      }
      const r = Math.max(.5, width / 2 * (1 + rough * (noise(x, y, s, 3) - .5) * 2));
      this.disc(x, y, r, c, o);
    }
    return this;
  }
  poly(points, c, o) {
    let x0 = Infinity, x1 = -Infinity, y0 = Infinity, y1 = -Infinity;
    for (const [x, y] of points) { x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y); }
    for (let y = Math.floor(y0); y <= y1; y++) for (let x = Math.floor(x0); x <= x1; x++) if (inPoly(x + .5, y + .5, points)) this.set(x, y, c, o);
    return this;
  }
  // Fill tiles where fn(x, y, cur) returns a char (or null to keep)
  each(fn) { for (let y = 0; y < this.h; y++) for (let x = 0; x < this.w; x++) { const c = fn(x, y, this.g[y * this.w + x]); if (c != null) this.g[y * this.w + x] = c; } return this; }
  // Organic frame: thickness varies by noise between min and max (in tiles) on each listed side ('nesw')
  frame(c, min, max, o = {}) {
    const s = o.seed ?? 5, sides = o.sides ?? 'nesw', sc = o.scale ?? 5;
    const th = (i, k) => min + Math.floor(noise(i, k * 50, s, sc) * (max - min + 1));
    for (let x = 0; x < this.w; x++) {
      if (sides.includes('n')) for (let y = 0; y < th(x, 1); y++) this.set(x, y, c, o);
      if (sides.includes('s')) for (let y = 0; y < th(x, 2); y++) this.set(x, this.h - 1 - y, c, o);
    }
    for (let y = 0; y < this.h; y++) {
      if (sides.includes('w')) for (let x = 0; x < th(y, 3); x++) this.set(x, y, c, o);
      if (sides.includes('e')) for (let x = 0; x < th(y, 4); x++) this.set(this.w - 1 - x, y, c, o);
    }
    return this;
  }
  // Remove 1-tile wall slivers (single wall tile with open N and S, or open E and W): they render badly.
  tidy(wallChars, floorChar, passes = 2) {
    for (let p = 0; p < passes; p++) for (let y = 1; y < this.h - 1; y++) for (let x = 1; x < this.w - 1; x++) {
      const c = this.get(x, y); if (!wallChars.includes(c)) continue;
      const n = wallChars.includes(this.get(x, y - 1)), s = wallChars.includes(this.get(x, y + 1));
      const w = wallChars.includes(this.get(x - 1, y)), e = wallChars.includes(this.get(x + 1, y));
      if ((!n && !s) || (!w && !e && !(n && s))) this.set(x, y, typeof floorChar === 'function' ? floorChar(x, y) : floorChar);
    }
    return this;
  }
  // Flood from (sx, sy) over tiles whose char is NOT in `walls`; every other non-wall tile becomes fillChar
  // (removes sealed pockets that the player could see but never reach).
  fillPockets(walls, sx, sy, fillChar) {
    const w = this.w, h = this.h, seen = new Uint8Array(w * h), q = [sy * w + sx]; seen[sy * w + sx] = 1;
    while (q.length) {
      const i = q.pop(), x = i % w, y = (i - x) / w;
      for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
        const X = x + dx, Y = y + dy; if (X < 0 || Y < 0 || X >= w || Y >= h) continue;
        const j = Y * w + X; if (seen[j] || walls.includes(this.g[j])) continue; seen[j] = 1; q.push(j);
      }
    }
    let n = 0; for (let i = 0; i < w * h; i++) if (!seen[i] && !walls.includes(this.g[i])) { this.g[i] = fillChar; n++; }
    return n;
  }
  count(c) { let n = 0; for (const v of this.g) if (v === c) n++; return n; }
  rows() { const out = []; for (let y = 0; y < this.h; y++) out.push(this.g.slice(y * this.w, (y + 1) * this.w).join('')); return out; }
}
function densify(pts) { const out = []; for (let i = 0; i < pts.length - 1; i++) { const [a, b] = [pts[i], pts[i + 1]]; const n = Math.max(1, Math.ceil(Math.hypot(b[0] - a[0], b[1] - a[1]) / .35)); for (let k = 0; k < n; k++) out.push([a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n]); } out.push(pts[pts.length - 1]); return out; }
function inPoly(x, y, pts) {
  let ins = false;
  for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) {
    const [xi, yi] = pts[i], [xj, yj] = pts[j];
    if (((yi > y) !== (yj > y)) && (x < (xj - xi) * (y - yi) / (yj - yi) + xi)) ins = !ins;
  }
  return ins;
}

// --- prop footprints ------------------------------------------------------------
// Tile range covered by a prop's solid foot box (null when walkable).
export function footTiles(type, tx, ty, opts) {
  opts = opts || {};
  const d = PROPS[type]; if (!d || !d.foot || d.solid === false) return null;
  const [fx, fy, fw, fh] = d.foot;
  const x = tx * T + 8 + (opts.dx || 0) + fx, y = ty * T + 16 + (opts.dy || 0) + fy;
  return { x0: Math.floor(x / T), y0: Math.floor(y / T), x1: Math.floor((x + fw - .01) / T), y1: Math.floor((y + fh - .01) / T) };
}

// --- props list with occupancy ------------------------------------------------
export class Props {
  constructor(m, seed = 1) {
    this.m = m; this.list = []; this.occ = new Uint8Array(m.w * m.h); this.r = mulberry32(seed);
  }
  // mark tiles so scatter() skips them (buildings, paths, clearings)
  reserve(x, y, w = 1, h = 1) { for (let j = y; j < y + h; j++) for (let i = x; i < x + w; i++) if (this.m.inb(i, j)) this.occ[j * this.m.w + i] = 1; return this; }
  free(x, y) { return this.m.inb(x, y) && !this.occ[y * this.m.w + x]; }
  add(type, tx, ty, opts, { pad = 0, reserve = true } = {}) {
    const e = opts && Object.keys(opts).length ? [type, tx, ty, opts] : [type, tx, ty];
    this.list.push(e);
    if (reserve) {
      const f = footTiles(type, tx, ty, opts);
      if (f) this.reserve(f.x0 - pad, f.y0 - pad, f.x1 - f.x0 + 1 + pad * 2, f.y1 - f.y0 + 1 + pad * 2);
      else this.reserve(tx - pad, ty - pad, 1 + pad * 2, 1 + pad * 2);
    }
    return e;
  }
  // Random placement. types: [[type, weight, opts?]] | type string. area: {x,y,w,h} | fn(x,y)->bool
  // on: chars allowed under the prop; minDist: spacing between placed items of this call (tiles)
  // clear: tiles around the candidate that must be free & on allowed chars
  scatter(types, { area, n = 10, on = '.', minDist = 2, clear = 0, pad = 0, tries = 30, opts = null, near = null, ignoreOcc = false } = {}) {
    const R = this.r, list = typeof types === 'string' ? [[types, 1]] : types;
    const tot = list.reduce((s, t) => s + (t[1] ?? 1), 0);
    const rect = typeof area === 'object' && area ? area : { x: 1, y: 1, w: this.m.w - 2, h: this.m.h - 2 };
    const fn = typeof area === 'function' ? area : null;
    const placed = [];
    for (let k = 0; k < n * tries && placed.length < n; k++) {
      let x, y;
      if (near) { const a = R() * 6.283, d = Math.sqrt(R()) * near.r; x = Math.round(near.x + Math.cos(a) * d); y = Math.round(near.y + Math.sin(a) * d * (near.ry ?? 1)); }
      else { x = rect.x + Math.floor(R() * rect.w); y = rect.y + Math.floor(R() * rect.h); }
      if (fn && !fn(x, y)) continue;
      let ok = true;
      for (let j = -clear; j <= clear && ok; j++) for (let i = -clear; i <= clear && ok; i++) { if ((!ignoreOcc && !this.free(x + i, y + j)) || !on.includes(this.m.get(x + i, y + j))) ok = false; }
      if (!ok) continue;
      if (placed.some(p => (p[0] - x) ** 2 + (p[1] - y) ** 2 < minDist * minDist)) continue;
      let pick = R() * tot, t = list[0]; for (const e of list) { pick -= (e[1] ?? 1); if (pick <= 0) { t = e; break; } }
      const o = { ...(opts || {}), ...(t[2] || {}) };
      if (o.flip === 'rand') o.flip = R() < .5;
      // foot must stay on allowed tiles too
      const f = footTiles(t[0], x, y, o);
      if (f) { let fok = true; for (let j = f.y0; j <= f.y1 && fok; j++) for (let i = f.x0; i <= f.x1 && fok; i++) if (!this.free(i, j) || !on.includes(this.m.get(i, j))) fok = false; if (!fok) continue; }
      if (o.flip === false) delete o.flip;
      this.add(t[0], x, y, o, { pad, reserve: !ignoreOcc });
      placed.push([x, y]);
    }
    return placed;
  }
  // A line of props (fences, rails): from (x0,y0) to (x1,y1) inclusive along one axis
  line(type, x0, y0, x1, y1, opts, skip = null) {
    const dx = Math.sign(x1 - x0), dy = Math.sign(y1 - y0); let x = x0, y = y0;
    for (let i = 0; i < 400; i++) { if (!skip || !skip(x, y)) this.add(type, x, y, opts); if (x === x1 && y === y1) break; x += dx; y += dy; }
  }
}

// --- walkability ----------------------------------------------------------------
// Local terrain names that block movement (walls, cliffs, liquids) or that maps must never route through.
export const SOLID_LOCAL = new Set(['water', 'cliff', 'wall', 'housewall', 'lava', 'oasis_water', 'starwater', 'abyss']);
export const AVOID_LOCAL = new Set(['quicksand', 'vein']);
const localName = n => n.includes('.') ? n.slice(n.indexOf('.') + 1) : n;

// Blocked-tile grid for a map def. opts.nodes: treat ore nodes as blocking; opts.strict: also avoid hazards.
export function walkGrid(def, { nodes = false, strict = true } = {}) {
  const w = def.w, h = def.h, g = new Uint8Array(w * h);
  const solidCh = {};
  for (const ch in def.key) { const n = localName(def.key[ch]); solidCh[ch] = SOLID_LOCAL.has(n) || (strict && AVOID_LOCAL.has(n)); }
  for (let y = 0; y < h; y++) { const r = def.rows[y] || ''; for (let x = 0; x < w; x++) { const c = r[x]; g[y * w + x] = (c === undefined || !(c in def.key) || solidCh[c]) ? 1 : 0; } }
  const mark = f => { if (!f) return; for (let y = Math.max(0, f.y0); y <= Math.min(h - 1, f.y1); y++) for (let x = Math.max(0, f.x0); x <= Math.min(w - 1, f.x1); x++) g[y * w + x] = 1; };
  for (const p of def.props || []) mark(footTiles(p[0], p[1], p[2], p[3] || {}));
  if (nodes) for (const n of def.nodes || []) if (n[1] >= 0 && n[2] >= 0 && n[1] < w && n[2] < h) g[n[2] * w + n[1]] = 1;
  return g;
}
// BFS distances from (sx, sy) over a blocked grid (4-neighbour). -1 = unreachable.
export function bfs(g, w, h, sx, sy) {
  const dist = new Int32Array(w * h).fill(-1);
  if (sx < 0 || sy < 0 || sx >= w || sy >= h) return dist;
  const q = new Int32Array(w * h); let qh = 0, qt = 0;
  dist[sy * w + sx] = 0; q[qt++] = sy * w + sx;
  while (qh < qt) {
    const i = q[qh++], x = i % w, y = (i - x) / w, d = dist[i] + 1;
    if (x > 0 && !g[i - 1] && dist[i - 1] < 0) { dist[i - 1] = d; q[qt++] = i - 1; }
    if (x < w - 1 && !g[i + 1] && dist[i + 1] < 0) { dist[i + 1] = d; q[qt++] = i + 1; }
    if (y > 0 && !g[i - w] && dist[i - w] < 0) { dist[i - w] = d; q[qt++] = i - w; }
    if (y < h - 1 && !g[i + w] && dist[i + w] < 0) { dist[i + w] = d; q[qt++] = i + w; }
  }
  return dist;
}
// Is a target tile reachable, or (for solid targets like doors/props) any of its 4 neighbours?
export function reachable(dist, w, h, x, y, around = 1) {
  for (let j = -around; j <= around; j++) for (let i = -around; i <= around; i++) {
    const X = x + i, Y = y + j; if (X < 0 || Y < 0 || X >= w || Y >= h) continue;
    if (dist[Y * w + X] >= 0) return true;
  }
  return false;
}

// Assemble the final map def from a canvas + props.
export function finish(m, P, def) {
  return { w: m.w, h: m.h, rows: m.rows(), props: P ? P.list : [], ...def };
}
