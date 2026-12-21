// Lighting: ambient darkness/tint per zone + time of day + weather, coloured light sources and glow.
// Contract: createLighting() -> { setZone(zone), render(ctx, cam), add(light) -> handle, remove(handle), update(dt) }
//
// One offscreen light map at view resolution (half on Low) is reused every frame:
//   1. fill with the ambient colour (white = fully lit, dark blue-violet = cave)
//   2. add light sprites with 'lighter' (cached tinted radial gradients)
//   3. multiply it over the scene
//   4. Medium/High: additive coloured glow around sources; High: extra soft bloom on bright sources
// Light sources: zone.lights (props with `light`), emissive terrain (lava, starwater...), entities with
// e.light = {r, color, intensity, flicker, dy}, dynamic lights from add(), the player's lantern
// (radius from G.state.tools.lantern via TOOLS.lantern.levels[n].radius) and glowing particles.
import { G } from '../G.js';
import { events } from '../core/events.js';
import { TOOLS } from '../data/tools.js';
import { quality, rgb, mix, flick, daylight, clockMinutes, canvas, isDarkZone, smooth01 } from './fx-common.js';
import { gradSprite, GRAD_SIZE } from './fx-sprites.js';
import { zoneFx, TERRAIN_LIGHT_FALLBACK, LANTERN_COLORS } from './fx-zones.js';

const MAX_VIS = 128, DYN = 32, TILE = 16;
const NIGHT = '#3c4682', INDOOR_NIGHT = '#b89c8c';

export function createLighting() {
  let zone = null, fx = zoneFx(null), q = quality();
  let lc = null, lctx = null, lw = 0, lh = 0, lscale = 1;
  let time = 0, snap = true, floorN = 1;
  const amb = [255, 255, 255], tgt = [255, 255, 255];
  let darkness = 0, ambStr = '#ffffff', ambKey = -1;
  let override = null, overrideT = 0;       // cinematic ambient override {r,g,b}
  const terrainLights = [];
  // visible light slots (preallocated)
  const vis = []; for (let i = 0; i < MAX_VIS; i++) vis.push({ x: 0, y: 0, r: 0, i: 0, c: '#fff', m: '#fff', glow: 1, score: 0, kind: 0 });
  const order = []; let nv = 0;
  const dyn = []; for (let i = 0; i < DYN; i++) dyn.push({ on: false, x: 0, y: 0, r: 40, color: '#ffffff', intensity: 1, flicker: 0, life: 0, age: 0, follow: null, dy: 0, ph: 0 });
  const maskCache = new Map();
  const maskColor = c => { let m = maskCache.get(c); if (!m) { m = mix(c, '#ffffff', 0.35); maskCache.set(c, m); } return m; };

  events.on('settings:changed', ({ key }) => { if (key === 'graphics') { q = quality(); lw = 0; } });

  function buildTerrainLights() {
    terrainLights.length = 0;
    if (!zone || !zone.tDef) return;
    const B = 3;
    for (let by = 0; by < zone.h; by += B) for (let bx = 0; bx < zone.w; bx += B) {
      let cnt = 0, sx = 0, sy = 0, def = null;
      for (let ty = by; ty < by + B && ty < zone.h; ty++) for (let tx = bx; tx < bx + B && tx < zone.w; tx++) {
        const t = zone.tDef(tx, ty); if (!t || !t.id) continue;
        let L = t.light;
        if (!L && t.liquid) { const local = t.id.slice(t.id.indexOf('.') + 1); L = TERRAIN_LIGHT_FALLBACK[local]; }
        else if (!L) { const local = t.id.slice(t.id.indexOf('.') + 1); if (local === 'vein' || local === 'crystal_floor') L = TERRAIN_LIGHT_FALLBACK[local]; }
        if (!L) continue;
        cnt++; sx += tx * TILE + 8; sy += ty * TILE + 8; def = L;
      }
      if (!cnt) continue;
      const k = cnt / (B * B);
      terrainLights.push({ x: sx / cnt, y: sy / cnt, r: (def.r || 40) * (0.75 + 0.45 * Math.sqrt(k)), color: def.color || '#ff8040',
        intensity: (def.intensity ?? 0.7) * (0.55 + 0.45 * k), flicker: def.flicker || 0, ph: (bx * 7.3 + by * 3.1) % 6.28 });
    }
  }

  // Bake the gradient sprites this zone needs while the travel fade hides the hitch.
  function prebake() {
    if (!zone) return;
    const seen = new Set();
    const bake = c => { if (!c || seen.has(c)) return; seen.add(c); gradSprite(maskColor(c), 'light'); if (q.glow) gradSprite(c, 'glow'); if (q.bloom) gradSprite(c, 'soft'); };
    for (const l of zone.lights) bake(l.color);
    for (const l of terrainLights) bake(l.color);
    for (const c of LANTERN_COLORS) bake(c);
  }

  // --- ambient target (numeric only: runs every step, must not allocate) ----------
  const A = [255, 255, 255];
  // multiply A by mix(white, colour, t)
  function mulMix(c, t) { const v = rgb(c); A[0] *= 1 + (v[0] / 255 - 1) * t; A[1] *= 1 + (v[1] / 255 - 1) * t; A[2] *= 1 + (v[2] / 255 - 1) * t; }
  function computeTarget() {
    A[0] = A[1] = A[2] = 255;
    const def = zone ? zone.def || {} : {};
    if (zone && isDarkZone(zone)) {
      const a = def.ambient;
      let base = fx.dark, lift = 0;
      if (typeof a === 'string') base = a;
      else if (typeof a === 'number') lift = Math.max(0, Math.min(1, a));
      else if (a && typeof a === 'object' && a.color) { base = a.color; if (typeof a.level === 'number') lift = Math.max(0, Math.min(1, a.level)); }
      const v = rgb(base);
      A[0] = v[0] + (255 - v[0]) * lift; A[1] = v[1] + (255 - v[1]) * lift; A[2] = v[2] + (255 - v[2]) * lift;
      // deeper mine floors get darker (the lantern matters more), capped for readability
      if (typeof a !== 'string' && floorN > 1) { const k = 1 - Math.min(0.38, (floorN - 1) * 0.022); A[0] *= k; A[1] *= k; A[2] *= k; }
    } else if (zone) {
      const indoor = !!def.interior || zone.id === 'home';
      const dl = daylight();
      if (dl < 1) mulMix(indoor ? INDOOR_NIGHT : (def.night || NIGHT), 1 - dl);
      if (!indoor && G.systems?.time?.now) {
        const h = (clockMinutes() / 60) % 24;
        const dusk = h > 16 && h < 20.5 ? smooth01(1 - Math.abs(h - 18.4) / 2.2) : 0;
        const dawn = h > 4.8 && h < 8 ? smooth01(1 - Math.abs(h - 6.2) / 1.5) : 0;
        if (dusk > 0) mulMix('#ffa874', dusk * 0.5);
        if (dawn > 0) mulMix('#ffc2c6', dawn * 0.35);
      }
      if (typeof def.ambient === 'string') mulMix(def.ambient, 1);
      else if (typeof def.ambient === 'number') { const k = Math.max(0, Math.min(1, def.ambient)); A[0] *= k; A[1] *= k; A[2] *= k; }
      const w = G.weather; const sh = !indoor && w ? w.shade : null;
      if (sh) { A[0] *= sh[0]; A[1] *= sh[1]; A[2] *= sh[2]; }
    }
    if (typeof def.tint === 'string') mulMix(def.tint, 1);     // (object tints are ground colour variation, see chunks.js)
    if (override) { A[0] = override[0]; A[1] = override[1]; A[2] = override[2]; }
    tgt[0] = A[0]; tgt[1] = A[1]; tgt[2] = A[2];
  }

  function update(dt) {
    time += dt;
    computeTarget();
    if (snap) { amb[0] = tgt[0]; amb[1] = tgt[1]; amb[2] = tgt[2]; snap = false; }
    else { const k = 1 - Math.exp(-2.5 * dt); for (let i = 0; i < 3; i++) amb[i] += (tgt[i] - amb[i]) * k; }
    if (overrideT > 0) { overrideT -= dt; if (overrideT <= 0) override = null; }
    for (const d of dyn) {
      if (!d.on) continue;
      d.age += dt;
      if (d.life > 0 && d.age >= d.life) { d.on = false; d.follow = null; continue; }
      if (d.follow) { if (d.follow.alive === false) { d.on = false; d.follow = null; continue; } d.x = d.follow.x; d.y = d.follow.y; }
    }
  }

  // --- collect visible lights ----------------------------------------------------
  let cw = 0, ch = 0, cox = 0, coy = 0;
  function push(x, y, r, intensity, color, glow, kind) {
    if (nv >= MAX_VIS || r <= 0 || intensity <= 0.01) return;
    const sx = x - cox, sy = y - coy;
    if (sx + r < 0 || sy + r < 0 || sx - r > cw || sy - r > ch) return;
    const s = vis[nv++]; s.x = sx; s.y = sy; s.r = r; s.i = intensity; s.c = color; s.m = maskColor(color); s.glow = glow; s.kind = kind;
    const dx = sx - cw / 2, dy = sy - ch / 2;
    s.score = (kind === 0 ? 1000 : 0) + intensity * r / (1 + (dx * dx + dy * dy) / (cw * cw * 0.25)) * (kind === 2 ? 0.6 : 1);
  }
  function lightOf(L, x, y, ph, kind) {
    const fl = L.flicker || 0;
    let inten = L.intensity ?? 0.8, r = L.r || 40;
    if (fl) { const f = flick(time, ph); inten *= 1 + fl * f * 0.9; r *= 1 + fl * f * 0.18; }
    push(x, y, r, inten, L.color || '#ffd8a0', 1, kind);
  }
  const emissiveCb = (x, y, halo, color, a) => { push(x, y, halo * 2.2, a * 0.55, color, 0, 3); };
  const byScore = (a, b) => b.score - a.score;
  const tmpL = { r: 0, intensity: 0, color: '#fff', flicker: 0 };

  function collect(cam, w, h) {
    nv = 0; cw = w; ch = h; cox = cam.ox; coy = cam.oy;
    const dark = isDarkZone(zone);
    const pl = G.player;
    // player lantern (kind 0: always kept)
    if (pl && pl.zone === zone && (dark || darkness > 0.18) && !pl.hidden) {
      const lvl = Math.max(0, Math.min(3, (G.state?.tools?.lantern | 0)));
      const L = TOOLS.lantern?.levels?.[lvl]; const base = (L && L.radius) || 58;
      const night = dark ? 1 : Math.min(1, (darkness - 0.18) / 0.35);
      const px = pl.ix ?? pl.x, py = (pl.iy ?? pl.y) - 10;
      const f = flick(time * 0.6, 1.7) * 0.04;
      const r = base * (dark ? 1 : 0.8) * (1 + f) * (0.85 + 0.15 * night);
      push(px, py, r, (dark ? 1 : 0.85) * night, LANTERN_COLORS[lvl] || LANTERN_COLORS[0], 0.35, 0);
      if (dark) push(px, py, r * 1.75, 0.22, '#9a8cc0', 0, 0);   // faint far bubble keeps edges readable
    }
    if (zone) {
      const L = zone.lights;
      for (let i = 0; i < L.length; i++) { const l = L[i]; if (l.owner && l.owner.hidden) continue; lightOf(l, l.x, l.y, (l.x * 0.13 + l.y * 0.07) % 6.28, 1); }
      for (let i = 0; i < terrainLights.length; i++) { const l = terrainLights[i]; lightOf(l, l.x, l.y, l.ph, 2); }
      const E = zone.entities;
      for (let i = 0; i < E.length; i++) {
        const e = E[i]; const l = e.light; if (!l || !e.alive || e.hidden) continue;
        lightOf(l, (e.ix ?? e.x) + (l.dx || 0), (e.iy ?? e.y) + (l.dy ?? -8), (e.id || 0) * 1.37, 1);
      }
    }
    for (const d of dyn) {
      if (!d.on) continue;
      let k = 1; if (d.life > 0) { const t = d.age / d.life; k = t < 0.15 ? t / 0.15 : 1 - (t - 0.15) / 0.85; }
      tmpL.r = d.r; tmpL.intensity = d.intensity * k; tmpL.color = d.color; tmpL.flicker = d.flicker;
      lightOf(tmpL, d.x, d.y + d.dy, d.ph, 1);
    }
    const pm = q.id === 'high' ? 28 : q.id === 'medium' ? 12 : 0;
    if (pm && darkness > 0.2 && G.particles && G.particles.forEachEmissive) G.particles.forEachEmissive(emissiveCb, pm);
    if (nv > q.lights) {
      order.length = 0; for (let i = 0; i < nv; i++) order.push(vis[i]);
      order.sort(byScore); nv = q.lights;
      for (let i = 0; i < nv; i++) vis[i] = order[i];
      // keep the dropped slots reachable for reuse
      for (let i = nv; i < order.length; i++) vis[i] = order[i];
    }
  }

  function ensureCanvas(w, h) {
    const s = q.lightScale || 1;
    const W = Math.max(1, Math.ceil(w * s)), H = Math.max(1, Math.ceil(h * s));
    if (lc && lw === W && lh === H) return true;
    if (!lc) { lc = canvas(W, H); if (!lc) return false; lctx = lc.getContext('2d'); }
    lc.width = W; lc.height = H; lw = W; lh = H; lscale = s; ambKey = -1;
    return true;
  }

  function render(ctx, cam) {
    if (!zone || !cam) return;
    const w = ctx.canvas.width, h = ctx.canvas.height;
    // effective ambient incl. lightning
    let r = amb[0], g = amb[1], b = amb[2];
    const lt = G.weather && G.weather.lightning || 0;
    if (lt > 0) { r += (255 - r) * lt * 0.75; g += (255 - g) * lt * 0.78; b += (255 - b) * lt * 0.85; }
    darkness = 1 - (r + g + b) / 765;
    collect(cam, w, h);
    const needMask = darkness > 0.012;
    if (needMask) {
      if (!ensureCanvas(w, h)) return;
      const key = ((r | 0) << 16) | ((g | 0) << 8) | (b | 0);
      if (key !== ambKey) { ambKey = key; ambStr = 'rgb(' + (r | 0) + ',' + (g | 0) + ',' + (b | 0) + ')'; }
      const x = lctx, s = lscale;
      x.globalCompositeOperation = 'source-over'; x.globalAlpha = 1;
      x.fillStyle = ambStr; x.fillRect(0, 0, lw, lh);
      x.globalCompositeOperation = 'lighter';
      const dk = Math.min(1, darkness * 1.6 + 0.15);
      for (let i = 0; i < nv; i++) {
        const L = vis[i]; const img = gradSprite(L.m, 'light'); if (!img) continue;
        x.globalAlpha = Math.min(1, L.i * dk);
        const rr = L.r * s; x.drawImage(img, 0, 0, GRAD_SIZE, GRAD_SIZE, L.x * s - rr, L.y * s - rr, rr * 2, rr * 2);
      }
      x.globalAlpha = 1; x.globalCompositeOperation = 'source-over';
      ctx.save();
      ctx.globalCompositeOperation = 'multiply';
      if (s !== 1) ctx.imageSmoothingEnabled = true;
      ctx.drawImage(lc, 0, 0, lw, lh, 0, 0, w, h);
      ctx.restore();
      ctx.imageSmoothingEnabled = false;
    }
    if (q.glow && nv) {
      const gk = Math.min(1, 0.22 + darkness * 1.25);
      ctx.globalCompositeOperation = 'lighter';
      for (let i = 0; i < nv; i++) {
        const L = vis[i]; if (!L.glow) continue;
        const img = gradSprite(L.c, 'glow'); if (!img) continue;
        const gr = L.r * 0.42;
        ctx.globalAlpha = Math.min(1, L.i * 0.34 * gk * L.glow);
        ctx.drawImage(img, 0, 0, GRAD_SIZE, GRAD_SIZE, L.x - gr, L.y - gr, gr * 2, gr * 2);
        if (q.bloom && L.i >= 0.7 && L.glow >= 1) {
          const br = L.r * 1.05, soft = gradSprite(L.c, 'soft');
          if (soft) { ctx.globalAlpha = Math.min(1, L.i * 0.1 * gk); ctx.drawImage(soft, 0, 0, GRAD_SIZE, GRAD_SIZE, L.x - br, L.y - br, br * 2, br * 2); }
        }
      }
      ctx.globalAlpha = 1; ctx.globalCompositeOperation = 'source-over';
    }
  }

  return {
    setZone(z) { zone = z; fx = zoneFx(z); floorN = z && typeof z.id === 'string' && z.id.startsWith('mine:') ? (+z.id.split(':')[2] || 1) : 1; buildTerrainLights(); prebake(); snap = true; for (const d of dyn) { d.on = false; d.follow = null; } computeTarget(); amb[0] = tgt[0]; amb[1] = tgt[1]; amb[2] = tgt[2]; },
    update, render,
    // Dynamic light: {x, y, r, color, intensity, flicker, life (s, fades out), follow (entity), dy}. Returns a handle.
    add(light) {
      let d = null; for (const s of dyn) if (!s.on) { d = s; break; }
      if (!d) { d = dyn[0]; for (const s of dyn) if (s.life > 0 && s.age / s.life > d.age / (d.life || 1e9)) d = s; }
      d.on = true; d.x = light.x || 0; d.y = light.y || 0; d.r = light.r || 40; d.color = light.color || '#ffffff'; d.intensity = light.intensity ?? 1;
      d.flicker = light.flicker || 0; d.life = light.life || 0; d.age = 0; d.follow = light.follow || null; d.dy = light.dy || 0; d.ph = Math.random() * 6.28;
      if (d.follow) { d.x = d.follow.x; d.y = d.follow.y; d.dy = light.dy ?? -8; }
      return d;
    },
    push(light) { return this.add(light); },
    remove(h) { if (h && dyn.includes(h)) { h.on = false; h.follow = null; } },
    // Short burst of light, e.g. rare ore break, explosion: flashAt(x, y, 70, '#ffd866', 0.6)
    flashAt(x, y, r = 60, color = '#ffffff', life = 0.5, intensity = 1) { return this.add({ x, y, r, color, life, intensity }); },
    // Cinematics: force an ambient colour for `seconds` (0 = until cleared with null).
    setAmbientOverride(color, seconds = 0) { override = color ? rgb(color).slice() : null; overrideT = color && seconds > 0 ? seconds : 0; },
    get darkness() { return darkness; },
    get ambient() { return amb; },
    isDark() { return darkness > 0.35; },
    get visibleCount() { return nv; },
  };
}
