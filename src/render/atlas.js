// Sprite atlas: art modules register *bakers* per group; a group is baked on demand
// (zone-based loading) into shelf-packed 1024px pages and can be freed again.
//
//   registerBaker('zone:greenhaven', A => { A.add('t:greenhaven:grass:0', pixelCanvas, {ox, oy}) })
//   await atlas.ensure('zone:greenhaven')       // bakes once
//   atlas.draw(ctx, 'p:tree_oak', x, y, {flip, alpha})
//
// Sprite origin (ox, oy) = the anchor inside the sprite that is placed at (x, y).
// Convention: props/characters anchor at the feet (bottom-centre); tiles at top-left (0,0).
import { makeCanvas } from '../art/pixel.js';
import { log } from '../core/log.js';

const PAGE = 1024;
const bakers = new Map();      // group -> [fn]
const groups = new Map();      // group -> { pages: [], names: [] }
const sprites = new Map();     // name -> sprite record

export function registerBaker(group, fn) {
  let l = bakers.get(group); if (!l) bakers.set(group, l = []); l.push(fn);
}

class Packer {
  constructor(group) { this.group = group; this.pages = []; this.newPage(); }
  newPage() { const c = makeCanvas(PAGE, PAGE); const ctx = c.getContext('2d'); ctx.imageSmoothingEnabled = false; this.page = { c, ctx, x: 0, y: 0, rowH: 0 }; this.pages.push(this.page); }
  alloc(w, h) {
    if (w > PAGE || h > PAGE) throw new Error('sprite too large ' + w + 'x' + h);
    let p = this.page;
    if (p.x + w + 1 > PAGE) { p.x = 0; p.y += p.rowH + 1; p.rowH = 0; }
    if (p.y + h + 1 > PAGE) { this.newPage(); p = this.page; }
    const r = { page: p, x: p.x, y: p.y }; p.x += w + 1; p.rowH = Math.max(p.rowH, h); return r;
  }
}

function makeApi(group, packer, names) {
  return {
    group,
    // src: PixelCanvas | HTMLCanvasElement. opts: {ox, oy} anchor
    add(name, src, { ox = 0, oy = 0 } = {}) {
      const canvas = src.toCanvas ? src.toCanvas() : src;
      const w = canvas.width, h = canvas.height;
      const r = packer.alloc(w, h);
      r.page.ctx.drawImage(canvas, r.x, r.y);
      if (sprites.has(name)) log.once('dup:' + name, 'atlas: duplicate sprite ' + name);
      sprites.set(name, { img: r.page.c, sx: r.x, sy: r.y, w, h, ox, oy, group });
      names.push(name);
      return name;
    },
    has: name => sprites.has(name),
  };
}

export const atlas = {
  // Bake a group if needed. Yields to the browser between bakers so loading screens animate.
  async ensure(group, onProgress) {
    if (groups.has(group)) return;
    const fns = bakers.get(group) || [];
    const packer = new Packer(group); const names = [];
    const api = makeApi(group, packer, names);
    for (let i = 0; i < fns.length; i++) {
      try { fns[i](api); } catch (e) { log.error('baker failed in ' + group, e); }
      onProgress && onProgress((i + 1) / fns.length);
      if (typeof requestAnimationFrame !== 'undefined' && i % 3 === 2) await new Promise(r => setTimeout(r, 0));
    }
    groups.set(group, { pages: packer.pages, names, packer, api });
  },
  ensureSync(group) {
    if (groups.has(group)) return;
    const fns = bakers.get(group) || []; const packer = new Packer(group); const names = [];
    const api = makeApi(group, packer, names);
    for (const fn of fns) { try { fn(api); } catch (e) { log.error('baker failed in ' + group, e); } }
    groups.set(group, { pages: packer.pages, names, packer, api });
  },
  // Add a sprite lazily to an already-loaded group (terrain overlays, generated variants).
  addTo(group, name, src, opts) {
    if (!groups.has(group)) this.ensureSync(group);
    return groups.get(group).api.add(name, src, opts);
  },
  free(group) {
    const g = groups.get(group); if (!g) return;
    for (const n of g.names) sprites.delete(n);
    for (const p of g.pages) { p.c.width = 1; p.c.height = 1; }   // release GPU/backing memory
    groups.delete(group);
  },
  loaded: group => groups.has(group),
  groups: () => [...groups.keys()],
  get: name => sprites.get(name),
  has: name => sprites.has(name),
  names: (prefix = '') => [...sprites.keys()].filter(n => n.startsWith(prefix)),
  // Draw sprite with its anchor at (x, y). Integer-rounds for pixel-perfect output.
  draw(ctx, name, x, y, opts) {
    const s = sprites.get(name);
    if (!s) { missing(ctx, name, x, y); return false; }
    const flip = opts && opts.flip, alpha = opts && opts.alpha;
    const dx = Math.round(x) - (flip ? s.w - s.ox : s.ox), dy = Math.round(y) - s.oy;
    if (alpha != null && alpha < 1) { ctx.globalAlpha = alpha; }
    if (flip) {
      ctx.save(); ctx.translate(dx + s.w, dy); ctx.scale(-1, 1);
      ctx.drawImage(s.img, s.sx, s.sy, s.w, s.h, 0, 0, s.w, s.h); ctx.restore();
    } else ctx.drawImage(s.img, s.sx, s.sy, s.w, s.h, dx, dy, s.w, s.h);
    if (alpha != null && alpha < 1) ctx.globalAlpha = 1;
    return true;
  },
  // Draw a sprite into a DOM canvas (icons in UI). Returns a data URL cache per name.
  dataURL(name, scale = 1) {
    const key = name + '@' + scale; let u = urlCache.get(key); if (u) return u;
    const s = sprites.get(name); if (!s) return '';
    const c = makeCanvas(s.w * scale, s.h * scale); const x = c.getContext('2d'); x.imageSmoothingEnabled = false;
    x.drawImage(s.img, s.sx, s.sy, s.w, s.h, 0, 0, s.w * scale, s.h * scale);
    u = c.toDataURL(); urlCache.set(key, u); return u;
  },
};
const urlCache = new Map();
function missing(ctx, name, x, y) {
  log.once('miss:' + name, 'atlas: missing sprite ' + name);
  ctx.fillStyle = '#ff00ff'; ctx.fillRect(Math.round(x) - 4, Math.round(y) - 8, 8, 8);
}
