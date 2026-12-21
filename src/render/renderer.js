// Frame composition: ground -> shadows -> y-sorted props/entities -> particles ->
// weather -> lighting -> post fx -> upscale to screen. All in the low-res view.
// The view is rendered at the camera's integer origin (cam.ox/oy, 1-px margin included) and
// presented with the sub-pixel shift (display.present(cam)) for smooth, crisp scrolling.
import { atlas } from './atlas.js';
import { Ground } from './chunks.js';
import { G } from '../G.js';
import { makeCanvas } from '../art/pixel.js';
import { bayer } from '../art/noise.js';
import { approach, easeInOut } from '../core/math.js';

const draws = [], statics = [];
const DRAW_OPTS = { flip: false, alpha: 1 };   // reused atlas.draw options (no per-frame allocation)
// blob shadow radii [rx, ry] per size key
const SHADOW = { xs: [4, 2], sm: [7, 2], md: [9, 3], lg: [12, 4], xl: [18, 5] };
const SHADOW_RGB = [0x1e, 0x12, 0x18];     // #1e1218
const SHADOW_A = 0.42;                     // core alpha (mid tone = 55% of it); reads under bright lantern light
const OCC_TIME = 0.28;                     // occlusion fade duration (s)
const OCC_ALPHA = 0.45;                    // alpha of a fully faded occluder (alpha mode)
let SID = 0;                               // stable tie-break ids for the y-sort

// --- dithered soft blob shadows (baked once per size) ------------------------------------
const shadowCache = new Map();
function shadowSprite(rx, ry) {
  const key = rx * 64 + ry; let c = shadowCache.get(key); if (c) return c;
  const w = rx * 2, h = ry * 2 + 1;        // even width centred on the feet column boundary, centre row = feet - 1
  c = makeCanvas(w, h); const x = c.getContext('2d');
  const img = x.createImageData(w, h), D = img.data;
  const aCore = Math.round(255 * SHADOW_A), aMid = Math.round(255 * SHADOW_A * 0.55);
  for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
    const dx = (i + 0.5 - rx) / rx, dy = (j - ry) / (ry + 0.5), d = Math.sqrt(dx * dx + dy * dy);
    // radial falloff 1 (core) -> 0 (rim), quantised to 3 tones (0, mid, core) with a 4x4 ordered dither
    const v = d <= 0.42 ? 1 : d >= 1.06 ? 0 : 1 - (d - 0.42) / 0.64;
    const lv = v * 2, base = Math.floor(lv), tone = Math.min(2, base + (lv - base > bayer(i, j) ? 1 : 0));
    if (!tone) continue;
    const k = (j * w + i) * 4;
    D[k] = SHADOW_RGB[0]; D[k + 1] = SHADOW_RGB[1]; D[k + 2] = SHADOW_RGB[2]; D[k + 3] = tone === 2 ? aCore : aMid;
  }
  x.putImageData(img, 0, 0);
  c.rx = rx; c.ry = ry;
  shadowCache.set(key, c);
  return c;
}
function shadowDims(s) {
  if (typeof s === 'string') return SHADOW[s] || SHADOW.sm;
  if (Array.isArray(s)) return s;
  if (typeof s === 'number') return [s, Math.max(1, Math.round(s / 3))];
  return SHADOW.sm;
}

// --- dither-faded occluder sprites (graphics 'high'), baked lazily per sprite & level ---------
const ditherCache = new Map();
const DITHER_LEVELS = 4;                   // level n removes n*2/16 of the pixels (max 50% checker)
function ditherSprite(name, level) {
  const key = name + '|' + level; let c = ditherCache.get(key); if (c !== undefined) return c;
  const s = atlas.get(name);
  if (!s) { ditherCache.set(key, null); return null; }
  c = makeCanvas(s.w, s.h); const x = c.getContext('2d');
  x.drawImage(s.img, s.sx, s.sy, s.w, s.h, 0, 0, s.w, s.h);
  const img = x.getImageData(0, 0, s.w, s.h), D = img.data, thr = level * 2 / 16;
  for (let j = 0; j < s.h; j++) for (let i = 0; i < s.w; i++) if (bayer(i, j) < thr) D[(j * s.w + i) * 4 + 3] = 0;
  x.putImageData(img, 0, 0);
  if (ditherCache.size > 96) ditherCache.clear();
  ditherCache.set(key, c);
  return c;
}
function drawDithered(ctx, name, c, x, y, flip, alpha) {
  const s = atlas.get(name); if (!s || !c) return false;
  const dx = Math.round(x) - (flip ? s.w - s.ox : s.ox), dy = Math.round(y) - s.oy;
  if (alpha < 1) ctx.globalAlpha = alpha;
  if (flip) { ctx.save(); ctx.translate(dx + s.w, dy); ctx.scale(-1, 1); ctx.drawImage(c, 0, 0); ctx.restore(); }
  else ctx.drawImage(c, dx, dy);
  if (alpha < 1) ctx.globalAlpha = 1;
  return true;
}

export class Renderer {
  constructor(display) { this.d = display; this.ground = null; this.time = 0; this.last = 0; this.dt = 1 / 60; this.hooks = { beforeEntities: [], afterEntities: [], overlay: [] }; }
  setZone(zone) { if (this.ground) this.ground.dispose(); this.ground = zone ? new Ground(zone) : null; ditherCache.clear(); }
  // Register extra draw passes: hook(ctx, cam, alpha)
  on(pass, fn) { this.hooks[pass].push(fn); return () => { const l = this.hooks[pass]; l.splice(l.indexOf(fn), 1); }; }
  render(alpha, dt) {
    const d = this.d, ctx = d.vctx, cam = G.camera, zone = G.zone;
    // real frame time (the loop passes a fixed 1/60; with the 30 fps cap animations would run at half speed)
    const now = performance.now();
    const rdt = this.last ? Math.min(0.1, Math.max(0, (now - this.last) / 1000)) : (dt || 1 / 60);
    this.last = now; this.dt = rdt; this.time += rdt;
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.fillStyle = zone?.def.voidColor || '#0d0a12'; ctx.fillRect(0, 0, d.w, d.h);
    if (!zone || !this.ground) { d.present(); return; }
    cam.setView(d.w, d.h, d.vw ?? d.w, d.vh ?? d.h, d.scale, d.margin ?? 0);
    cam.view(alpha);
    ctx.setTransform(1, 0, 0, 1, -cam.ox, -cam.oy);
    this.ground.draw(ctx, cam, this.time);

    // collect visible drawables (with stable integer sort keys)
    draws.length = 0;
    const vx = cam.ox - 48, vy = cam.oy - 32, vw = cam.w + 96, vh = cam.h + 96;
    statics.length = 0; zone.queryStatic(vx, vy, vw, vh, statics);
    for (let i = 0; i < statics.length; i++) {
      const p = statics[i];
      if (p.def.decal || p.hidden) continue;
      if (p._sid === undefined) p._sid = ++SID;
      p._sy = Math.round(p.y) + (p.def.sortBias || 0); p._sx = Math.round(p.x);
      draws.push(p);
    }
    statics.length = 0;
    for (const e of zone.entities) {
      if (!e.alive || e.hidden) continue;
      e.ix = e.px + (e.x - e.px) * alpha; e.iy = e.py + (e.y - e.py) * alpha;
      if (e.ix < vx || e.ix > vx + vw || e.iy < vy || e.iy > vy + vh + 32) continue;
      if (e._sid === undefined) e._sid = ++SID;
      e._sy = Math.round(e.iy) + (e.sortBias || 0); e._sx = Math.round(e.ix);
      draws.push(e);
    }
    for (const h of this.hooks.beforeEntities) h(ctx, cam, alpha);
    // dithered soft blob shadows first so they never cover other sprites
    for (let i = 0; i < draws.length; i++) {
      const o = draws[i], s = o.kind === 'prop' ? o.def.shadow : o.shadow; if (!s) continue;
      const sz = shadowDims(s), c = shadowSprite(sz[0], sz[1]);
      ctx.drawImage(c, o._sx - c.rx, (o.kind === 'prop' ? Math.round(o.y) : Math.round(o.iy)) - 1 - c.ry);
    }
    draws.sort(bySortY);
    const pl = G.player, gfx = (G.settings && G.settings.graphics) || 'medium';
    const anim = gfx !== 'low', dither = gfx === 'high';
    const plx = pl ? (pl.ix ?? pl.x) : 0, ply = pl ? (pl.iy ?? pl.y) : 0;
    for (let i = 0; i < draws.length; i++) {
      const o = draws[i];
      if (o.kind === 'prop') {
        let name = o.sprite;
        const a = o.def.anim;
        if (a) name += '.f' + (anim ? Math.floor(this.time * a.fps + o.phase) % a.frames : 0);
        // occlusion fade when the player stands behind tall props (canopies, roofs): eased, frame-rate independent
        const oc = o.def.occlude;
        if (oc) {
          const behind = !!pl && pl.zone === zone && !pl.hidden && ply < o.y && plx > o.x + oc[0] && plx < o.x + oc[0] + oc[2] && ply - 10 > o.y + oc[1] && ply - 10 < o.y + oc[1] + oc[3];
          o.occT = approach(o.occT || 0, behind ? 1 : 0, rdt / OCC_TIME);
          const e = easeInOut(o.occT);
          if (e > 0.001 && dither) {
            // screen-door dissolve (crisp pixels, no colour mixing) + a light alpha
            const lvl = Math.min(DITHER_LEVELS, Math.round(e * DITHER_LEVELS));
            o.alpha = 1 - 0.12 * e;
            if (lvl > 0 && drawDithered(ctx, name, ditherSprite(name, lvl), o.x, o.y, o.flip, o.alpha)) continue;
          } else o.alpha = 1 - (1 - OCC_ALPHA) * e;
        }
        if (o.alpha < 0.999 || o.flip) { DRAW_OPTS.flip = !!o.flip; DRAW_OPTS.alpha = o.alpha; atlas.draw(ctx, name, o.x, o.y, DRAW_OPTS); }
        else atlas.draw(ctx, name, o.x, o.y);
      } else o.draw(ctx, Math.round(o.ix), Math.round(o.iy));
    }
    for (const h of this.hooks.afterEntities) h(ctx, cam, alpha);
    G.particles && G.particles.draw(ctx, cam);
    G.weather && G.weather.draw(ctx, cam);
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    G.lighting && G.lighting.render(ctx, cam);
    for (const h of this.hooks.overlay) h(ctx, cam, alpha);
    G.fx && G.fx.post(ctx, cam);
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    d.present(cam);
  }
}
// Stable y-sort: integer draw row (+ bias), then column, then a per-object id assigned once,
// so objects sharing a row never swap order from frame to frame (no flicker).
const bySortY = (a, b) => (a._sy - b._sy) || (a._sx - b._sx) || (a._sid - b._sid);
