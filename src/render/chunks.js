// Ground renderer: pre-bakes 16x16-tile chunks into canvases, LRU-cached; liquids animate underneath
// (transparent holes). Pixels come from the per-pixel compositor (terrain-compose.js): organic
// world-space terrain boundaries, tall 3/4 cliff/cave faces, textured wall tops, shorelines and
// dithered macro variation. Static decal props are baked on top.
//
// Rebakes: zone.setTerrain marks tiles dirty; only the affected pixel rect of the affected chunks
// is re-composed (the compositor is a pure function of world coordinates, so patches and
// neighbouring chunks always match exactly).
import { makeCanvas } from '../art/pixel.js';
import { atlas } from './atlas.js';
import { TERRAIN_LIST } from '../world/terrain.js';
import { pickVariant } from './terrain-bake.js';
import { compose } from './terrain-compose.js';
import { pack } from '../art/color.js';
import { hash2 } from '../core/rng.js';
import { G } from '../G.js';

const CT = 16, T = 16, CP = CT * T;
const PREFETCH_MS = 2;             // progressive bake: idle budget (ms) per frame
const BAND_MIN = 16, BAND_MAX = 64; // prefetch band height (rows, 16-aligned) adapts to the measured cost/row
const DM = 64;                    // decal reach across chunk borders (px)
const DEF_TINT = { dark: [22, 14, 30], light: [255, 240, 190], scale: 56, amount: 0.10 };
let IMG = null, OUT = null;                          // shared 256x256 scratch (bakes are synchronous)
const scratch = () => { if (!IMG) { IMG = new ImageData(CP, CP); OUT = new Uint32Array(IMG.data.buffer); } return OUT; };
const col = c => Array.isArray(c) ? [c[0], c[1], c[2], 255] : (v => [v & 255, (v >>> 8) & 255, (v >>> 16) & 255, 255])(pack(c));
const isWallIdx = i => i === 0 || !!TERRAIN_LIST[i].wall;

export class Ground {
  constructor(zone) {
    this.zone = zone; this.cache = new Map(); this.cw = Math.ceil(zone.w / CT); this.ch = Math.ceil(zone.h / CT);
    this.voidColor = zone.def.voidColor || '#0d0a12';
    this.max = 40;
    this.snap = zone.terrain.slice();                // last baked terrain (to size dirty rects)
    const t = zone.def.tint === false ? null : { ...DEF_TINT, ...(zone.def.tint || {}) };
    if (t) { t.darkC = col(t.dark); t.lightC = col(t.light); }
    this.env = { zone, voidColor: pack(this.voidColor), defGround: this.dominantGround(), tint: t, pickVariant };
    this.liqSeen = new Uint8Array(CT * CT);
    this.pending = null;                             // chunk being baked progressively (prefetch)
    this.msRow = 0.03;                               // EMA of compose cost per 256-px row (ms), sizes prefetch bands
  }
  dominantGround() {
    const z = this.zone, n = new Map();
    for (let i = 0; i < z.terrain.length; i += 3) { const ti = z.terrain[i], d = TERRAIN_LIST[ti]; if (ti && !d.wall && !d.liquid) n.set(ti, (n.get(ti) || 0) + 1); }
    let best = 0, bc = -1; for (const [k, v] of n) if (v > bc) { bc = v; best = k; }
    return best;
  }
  key(cx, cy) { return cy * 1000 + cx; }
  /** Mark the pixel rect influenced by tile (tx,ty) dirty. Wall changes reach further (faces/top shading). */
  invalidateTile(tx, ty, wallish) {
    // a wall edit changes the face height (up to 3 tiles) of the columns whose foot is up to 3 tiles below it
    const rx = wallish ? 5 : 1, ryU = wallish ? 5 : 1, ryD = wallish ? 4 : 1;
    const X0 = (tx - rx) * T, X1 = (tx + rx + 1) * T, Y0 = (ty - ryU) * T, Y1 = (ty + ryD + 1) * T;
    for (let cy = Math.max(0, Math.floor(Y0 / CP)); cy <= Math.min(this.ch - 1, Math.floor((Y1 - 1) / CP)); cy++)
      for (let cx = Math.max(0, Math.floor(X0 / CP)); cx <= Math.min(this.cw - 1, Math.floor((X1 - 1) / CP)); cx++) {
        const c = this.cache.get(this.key(cx, cy)); if (!c || c.dirty) continue;
        const ox = cx * CP, oy = cy * CP;
        const a = Math.max(0, X0 - ox), b = Math.max(0, Y0 - oy), e = Math.min(c.canvas.width, X1 - ox), f = Math.min(c.canvas.height, Y1 - oy);
        if (e <= a || f <= b) continue;
        const p = c.patch; if (!p) c.patch = [a, b, e, f]; else { p[0] = Math.min(p[0], a); p[1] = Math.min(p[1], b); p[2] = Math.max(p[2], e); p[3] = Math.max(p[3], f); }
      }
  }
  flushDirty() {
    const z = this.zone; if (!z.dirty.size) return;
    this.pending = null;                               // a half-baked prefetch may be stale now
    for (const i of z.dirty) {
      const tx = i % z.w, ty = Math.floor(i / z.w), old = this.snap[i], now = z.terrain[i];
      this.snap[i] = now; this.invalidateTile(tx, ty, isWallIdx(old) || isWallIdx(now));
    }
    z.dirty.clear();
  }
  /** Compose world rect into the chunk canvas (local rect lx,ly,w,h); collects liquid tiles. */
  composeRect(cx, cy, c, lx, ly, w, h) {
    const out = scratch(), ox = cx * CP, oy = cy * CP, seen = this.liqSeen, L = c.liquids;
    seen.fill(0);
    for (let i = 0; i < L.length; i += 3) seen[(L[i + 1] - cy * CT) * CT + (L[i] - cx * CT)] = 1;
    compose(this.env, ox + lx, oy + ly, w, h, out, ly * CP + lx, CP, (tx, ty, li) => {
      const s = (ty - cy * CT) * CT + (tx - cx * CT); if (s < 0 || s >= seen.length || seen[s]) return;
      seen[s] = 1; L.push(tx, ty, li);
    });
    const ctx = c.ctx || (c.ctx = c.canvas.getContext('2d')); ctx.imageSmoothingEnabled = false;
    ctx.putImageData(IMG, 0, 0, lx, ly, w, h);
  }
  /** Static decal props baked into the chunk (clipped to the local rect when given). */
  decals(cx, cy, c, clip) {
    const z = this.zone, ox = cx * CP, oy = cy * CP, cw = c.canvas.width, ch = c.canvas.height;
    const ctx = c.ctx || (c.ctx = c.canvas.getContext('2d'));
    if (clip) { ctx.save(); ctx.beginPath(); ctx.rect(clip[0], clip[1], clip[2], clip[3]); ctx.clip(); }
    // decals anchored up to DM px outside the chunk are drawn too (clipped by the canvas), so a
    // decal straddling a chunk border appears whole; y-then-x order keeps overlaps identical
    const list = z.queryStatic(ox - DM, oy - DM, cw + 2 * DM, ch + 2 * DM).filter(p => p.def.decal && p.x >= ox - DM && p.x < ox + cw + DM && p.y - 1 >= oy - DM && p.y - 1 < oy + ch + DM);
    list.sort((a, b) => a.y - b.y || a.x - b.x);
    for (const p of list) atlas.draw(ctx, p.sprite, p.x - ox, p.y - oy, { flip: p.flip });
    if (clip) ctx.restore();
  }
  paint(cx, cy, c, lx, ly, w, h) { this.composeRect(cx, cy, c, lx, ly, w, h); this.decals(cx, cy, c, [lx, ly, w, h]); }
  newChunk(cx, cy, reuse) {
    const z = this.zone; const w = Math.min(CT, z.w - cx * CT) * T, h = Math.min(CT, z.h - cy * CT) * T;
    const canvas = reuse && reuse.canvas.width === w && reuse.canvas.height === h ? reuse.canvas : makeCanvas(w, h);
    return { canvas, liquids: [], dirty: false, patch: null, used: 0, row: 0, cx, cy };
  }
  /** Bake bands of the chunk until done (or the deadline passes); true when complete. */
  bakeSome(c, deadline) {
    const H = c.canvas.height, W = c.canvas.width;
    while (c.row < H) {
      // synchronous bakes compose the rest in one pass (cheapest); idle prefetch sizes each band to the
      // time left in the frame budget so a slow device never stalls on one big band
      let bh = H - c.row;
      if (deadline) bh = Math.min(bh, Math.max(BAND_MIN, Math.min(BAND_MAX, (((deadline - performance.now()) / (this.msRow * W / 256)) >> 4) << 4)));
      const t0 = performance.now();
      this.composeRect(c.cx, c.cy, c, 0, c.row, W, bh); c.row += bh;
      const t1 = performance.now();
      this.msRow = this.msRow * 0.75 + ((t1 - t0) / bh) * (256 / W) * 0.25;
      if (deadline && t1 > deadline) break;
    }
    if (c.row < H) return false;
    this.decals(c.cx, c.cy, c, null); return true;
  }
  bake(cx, cy, reuse) { const c = this.newChunk(cx, cy, reuse); this.bakeSome(c, 0); return c; }
  /** Idle-time progressive baking of the chunks around the view (no bake spikes while scrolling). */
  prefetch(cam, budgetMs) {
    const t0 = performance.now(), deadline = t0 + budgetMs;
    let p = this.pending;
    if (p && this.cache.has(this.key(p.cx, p.cy))) p = this.pending = null;
    if (!p) {
      const mx = (cam.ox + cam.w / 2) / CP, my = (cam.oy + cam.h / 2) / CP;
      const x0 = Math.max(0, Math.floor(cam.ox / CP) - 1), y0 = Math.max(0, Math.floor(cam.oy / CP) - 1);
      const x1 = Math.min(this.cw - 1, Math.floor((cam.ox + cam.w) / CP) + 1), y1 = Math.min(this.ch - 1, Math.floor((cam.oy + cam.h) / CP) + 1);
      let best = null, bd = 1e9;
      for (let cy = y0; cy <= y1; cy++) for (let cx = x0; cx <= x1; cx++) {
        if (this.cache.has(this.key(cx, cy))) continue;
        const d = (cx + 0.5 - mx) ** 2 + (cy + 0.5 - my) ** 2; if (d < bd) { bd = d; best = [cx, cy]; }
      }
      if (!best) return;
      p = this.pending = this.newChunk(best[0], best[1], null);
    }
    if (this.bakeSome(p, deadline)) { p.used = G.frame; this.cache.set(this.key(p.cx, p.cy), p); this.pending = null; }
  }
  draw(ctx, cam, time) {
    this.flushDirty();
    const x0 = Math.max(0, Math.floor(cam.ox / CP)), y0 = Math.max(0, Math.floor(cam.oy / CP));
    const x1 = Math.min(this.cw - 1, Math.floor((cam.ox + cam.w) / CP)), y1 = Math.min(this.ch - 1, Math.floor((cam.oy + cam.h) / CP));
    let baked = 0;
    for (let cy = y0; cy <= y1; cy++) for (let cx = x0; cx <= x1; cx++) {
      const k = this.key(cx, cy); let c = this.cache.get(k);
      if (!c || c.dirty) {
        if (!(baked > 3 && c)) {
          const p = this.pending;
          if (!c && p && p.cx === cx && p.cy === cy) { this.bakeSome(p, 0); c = p; this.pending = null; }
          else c = this.bake(cx, cy, c);
          this.cache.set(k, c); baked++;
        }
      }
      else if (c.patch) { const p = c.patch; c.patch = null; this.paint(cx, cy, c, p[0], p[1], p[2] - p[0], p[3] - p[1]); }
      c.used = G.frame;
      const X = cx * CP, Y = cy * CP;
      // animated liquids beneath the chunk (only tiles within the view)
      const L = c.liquids;
      for (let i = 0; i < L.length; i += 3) {
        const lx = L[i] * T, ly = L[i + 1] * T;
        if (lx + T < cam.ox || ly + T < cam.oy || lx > cam.ox + cam.w || ly > cam.oy + cam.h) continue;
        const d = TERRAIN_LIST[L[i + 2]];
        const f = Math.floor(time * d.liquid.fps + (d.liquid.phase ? hash2(L[i], L[i + 1], 5) * d.liquid.frames : 0)) % d.liquid.frames;
        atlas.draw(ctx, `tl:${d.id}:${f}`, lx, ly);
      }
      ctx.drawImage(c.canvas, X, Y);
    }
    if (!baked) this.prefetch(cam, PREFETCH_MS);
    // LRU eviction
    if (this.cache.size > this.max) {
      const entries = [...this.cache.entries()].sort((a, b) => a[1].used - b[1].used);
      // (never evict what was drawn this frame)
      for (let i = 0; i < entries.length - this.max; i++) { const c = entries[i][1].canvas; c.width = c.height = 1; this.cache.delete(entries[i][0]); }
    }
  }
  dispose() { for (const c of this.cache.values()) { c.canvas.width = c.canvas.height = 1; } this.cache.clear(); this.pending = null; }
}
