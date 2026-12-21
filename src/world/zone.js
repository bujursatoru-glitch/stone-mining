// Zone: one connected map (surface area, interior or mine floor).
// Built from a map definition (src/world/maps/*.js or mapgen). See docs/CONTRACTS.md.
import { TERRAINS, TERRAIN_LIST, terrainIndex } from './terrain.js';
import { PROPS } from '../data/props.js';
import { TILE } from '../core/math.js';
import { log } from '../core/log.js';
import { G } from '../G.js';

const CELL = 64;   // static spatial grid cell (px)

export class Zone {
  constructor(def) {
    this.def = def;
    this.id = def.id; this.style = def.style || def.id;
    this.group = 'zone:' + this.style;
    this.w = def.w; this.h = def.h; this.pw = def.w * TILE; this.ph = def.h * TILE;
    this.terrain = new Uint16Array(this.w * this.h);
    this.solidT = new Uint8Array(this.w * this.h);   // extra solid flags (blocking props on tiles)
    this.props = []; this.entities = []; this.lights = []; this.warps = def.warps || []; this._warpCooldown = 1;
    this.dirty = new Set();                         // tiles whose chunks need rebaking
    this.grid = new Map();                          // static colliders/drawables by cell
    this.dark = !!def.dark;                         // caves: lantern lighting
    this.parseTerrain(def);
    for (const p of def.props || []) this.addProp(p[0], p[1], p[2], p[3]);
  }
  resolveTerrain(name) {
    if (name.includes('.')) return name;
    return this.style + '.' + name;
  }
  parseTerrain(def) {
    if (def.terrain instanceof Uint16Array) { this.terrain.set(def.terrain); return; }
    const key = def.key || {}; const rows = def.rows || [];
    const idx = {}; for (const ch in key) { const id = this.resolveTerrain(key[ch]); idx[ch] = TERRAINS.has(id) ? terrainIndex(id) : (log.once('t:' + id, 'zone ' + this.id + ': unknown terrain ' + id), 0); }
    for (let y = 0; y < this.h; y++) { const r = rows[y] || ''; for (let x = 0; x < this.w; x++) this.terrain[y * this.w + x] = idx[r[x]] ?? 0; }
  }
  inb(tx, ty) { return tx >= 0 && ty >= 0 && tx < this.w && ty < this.h; }
  tIndex(tx, ty) { return this.inb(tx, ty) ? this.terrain[ty * this.w + tx] : 0; }
  tDef(tx, ty) { return TERRAIN_LIST[this.tIndex(tx, ty)]; }
  setTerrain(tx, ty, id) {
    if (!this.inb(tx, ty)) return;
    this.terrain[ty * this.w + tx] = terrainIndex(this.resolveTerrain(id));
    this.dirty.add(ty * this.w + tx);
  }
  // Tile-level solidity (terrain walls/liquids, or tile-blocking props)
  solidTile(tx, ty) {
    if (!this.inb(tx, ty)) return true;
    const d = TERRAIN_LIST[this.terrain[ty * this.w + tx]];
    return d.solid || this.solidT[ty * this.w + tx] > 0;
  }
  // --- props -----------------------------------------------------------------
  addProp(type, tx, ty, opts = {}) {
    const def = PROPS[type];
    if (!def) { log.once('prop:' + type, 'zone ' + this.id + ': unknown prop ' + type); return null; }
    const p = {
      kind: 'prop', type, def, opts,
      x: tx * TILE + 8 + (opts.dx || 0), y: ty * TILE + 16 + (opts.dy || 0),
      tx, ty, sprite: opts.sprite || def.sprite, flip: !!opts.flip, alpha: 1, phase: (tx * 7 + ty * 13) % 17,
      variant: opts.v ?? ((tx * 31 + ty * 17) % (def.variants || 1)),
    };
    if (def.variants > 1) p.sprite = p.sprite + ':' + p.variant;
    if (def.foot && def.solid !== false) {
      const [fx, fy, fw, fh] = def.foot; p.box = { x: p.x + fx, y: p.y + fy, w: fw, h: fh };
    }
    if (def.light) this.lights.push({ x: p.x + (def.light.dx || 0), y: p.y + (def.light.dy || -8), ...def.light, owner: p });
    this.props.push(p); this.indexStatic(p);
    return p;
  }
  removeProp(p) {
    const i = this.props.indexOf(p); if (i >= 0) this.props.splice(i, 1);
    this.lights = this.lights.filter(l => l.owner !== p);
    for (const [k, list] of this.grid) { const j = list.indexOf(p); if (j >= 0) list.splice(j, 1); }
  }
  indexStatic(p) {
    const r = p.box || { x: p.x - 8, y: p.y - 16, w: 16, h: 16 };
    const ext = p.def.extent || [-16, -32, 32, 32];     // drawn bounds relative to anchor (culling)
    const x0 = Math.floor(Math.min(r.x, p.x + ext[0]) / CELL), x1 = Math.floor(Math.max(r.x + r.w, p.x + ext[0] + ext[2]) / CELL);
    const y0 = Math.floor(Math.min(r.y, p.y + ext[1]) / CELL), y1 = Math.floor(Math.max(r.y + r.h, p.y + ext[1] + ext[3]) / CELL);
    for (let cy = y0; cy <= y1; cy++) for (let cx = x0; cx <= x1; cx++) {
      const k = cy * 4096 + cx; let l = this.grid.get(k); if (!l) this.grid.set(k, l = []); l.push(p);
    }
  }
  // Static props intersecting rect (deduplicated into out)
  queryStatic(x, y, w, h, out = []) {
    const x0 = Math.floor(x / CELL), x1 = Math.floor((x + w) / CELL), y0 = Math.floor(y / CELL), y1 = Math.floor((y + h) / CELL);
    const stamp = ++this._q || (this._q = 1);
    for (let cy = y0; cy <= y1; cy++) for (let cx = x0; cx <= x1; cx++) {
      const l = this.grid.get(cy * 4096 + cx); if (!l) continue;
      for (const p of l) if (p._q !== this._q) { p._q = this._q; out.push(p); }
    }
    return out;
  }
  // --- entities -------------------------------------------------------------
  add(e) { e.zone = this; this.entities.push(e); e.onAdd && e.onAdd(this); return e; }
  remove(e) { e.alive = false; }
  update(dt) {
    const list = this.entities;
    for (let i = 0; i < list.length; i++) { const e = list[i]; if (e.alive) { e.px = e.x; e.py = e.y; e.update(dt); } }
    // compact dead entities
    let j = 0; for (let i = 0; i < list.length; i++) { const e = list[i]; if (e.alive) list[j++] = e; else e.onRemove && e.onRemove(); }
    list.length = j;
    this.checkWarps();
  }
  // Edge/door warps: {x, y, w, h} in tiles, to: zone/map id, at: spawn name | [tx,ty]. A warp into a locked
  // zone pushes the player back and shows what is needed (handled by world.tryWarp).
  checkWarps() {
    const p = G.player; if (!p || !this.warps.length || G.mode !== 'play' || p.state === 'scripted') return;
    const tx = p.x / TILE, ty = (p.y - 2) / TILE;
    for (const w of this.warps) {
      if (tx >= w.x && tx < w.x + w.w && ty >= w.y && ty < w.y + w.h) {
        if (this._warpCooldown > 0) return;
        this._warpCooldown = 1; G.world?.tryWarp?.(w); return;
      }
    }
    this._warpCooldown = 0;
  }
  entitiesIn(x, y, w, h, filter) {
    const out = [];
    for (const e of this.entities) if (e.alive && e.x >= x && e.x <= x + w && e.y >= y && e.y <= y + h && (!filter || filter(e))) out.push(e);
    return out;
  }
  nearest(x, y, r, filter) {
    let best = null, bd = r * r;
    for (const e of this.entities) { if (!e.alive || (filter && !filter(e))) continue; const d = (e.x - x) ** 2 + (e.y - y) ** 2; if (d < bd) { bd = d; best = e; } }
    return best;
  }
}
