// Post effects over the finished low-res frame (screen space).
// Contract: createPostFx() -> { post(ctx, cam), flash(color, seconds, strength?), update(dt) }
// Extras: hit(amount) red edge pulse, pulse(color, seconds) coloured edge glow (rare finds),
// fade(to 0..1, seconds, color) -> Promise (canvas-level fade for cinematics), vignette + per-zone grade (High).
// Screen shake lives in camera.js. Respects G.settings.reduceMotion (softer, shorter flashes).
import { G } from '../G.js';
import { events } from '../core/events.js';
import { quality, canvas, reduceMotion, isDarkZone } from './fx-common.js';
import { zoneFx } from './fx-zones.js';
import { RARITY } from '../art/palette.js';

export function createPostFx() {
  let q = quality(), zone = null, fx = zoneFx(null);
  let vig = null, vigKey = '', hitVig = null, hitKey = '', edge = null, edgeKey = '';
  const fl = { color: '#ffffff', peak: 0, t: 0, dur: 0 };
  let hitA = 0, pulseA = 0, pulseDur = 1, pulseT = 0, pulseColor = '#ffffff', time = 0;
  const fd = { a: 0, from: 0, to: 0, t: 0, dur: 0, color: '#000000', res: null };

  events.on('settings:changed', ({ key }) => { if (key === 'graphics') q = quality(); });
  events.on('zone:enter', ({ zone: z }) => { zone = z || G.zone; fx = zoneFx(zone); });
  events.on('player:hurt', p => {
    const max = G.state?.player?.hpMax || 10; const d = p && typeof p.dmg === 'number' ? p.dmg : 1;
    api.hit(Math.min(1, 0.45 + d / max * 2));
  });
  events.on('ore:discovered', p => {
    if (!p || !p.first) return;
    const r = RARITY[p.rarity]; if (!r || !r.glow) return;
    if (p.rarity === 'legendary' || p.rarity === 'mythic' || p.rarity === 'epic') api.pulse(r.glow, p.rarity === 'mythic' ? 1.6 : 1.1);
  });

  function radial(w, h, color, inner, outer, maxA) {
    const c = canvas(w, h); if (!c) return null;
    const x = c.getContext('2d');
    const s = Math.max(w, h);
    x.setTransform(w / s, 0, 0, h / s, 0, 0);       // elliptical: stretch a circle to the view aspect
    const g = x.createRadialGradient(s / 2, s / 2, s * inner * 0.5, s / 2, s / 2, s * outer * 0.5);
    g.addColorStop(0, hexA(color, 0)); g.addColorStop(0.55, hexA(color, maxA * 0.35)); g.addColorStop(1, hexA(color, maxA));
    x.fillStyle = g; x.fillRect(0, 0, s, s);
    return c;
  }
  function vignette(w, h) {
    const key = w + 'x' + h + fx.vignette;
    if (vigKey !== key) { vigKey = key; vig = radial(w, h, fx.vignette || '#120a1a', 0.62, 1.42, 0.78); }
    return vig;
  }
  function hitVignette(w, h) {
    const key = w + 'x' + h;
    if (hitKey !== key) { hitKey = key; hitVig = radial(w, h, '#c42838', 0.5, 1.3, 0.9); }
    return hitVig;
  }
  function edgeGlow(w, h, color) {
    const key = w + 'x' + h + color;
    if (edgeKey !== key) { edgeKey = key; edge = radial(w, h, color, 0.5, 1.3, 0.9); }
    return edge;
  }

  function update(dt) {
    time += dt;
    if (fl.dur > 0) { fl.t += dt; if (fl.t >= fl.dur) fl.dur = 0; }
    hitA = Math.max(0, hitA - dt * 2.4);
    if (pulseA > 0) { pulseT += dt; if (pulseT >= pulseDur) pulseA = 0; }
    if (fd.dur > 0) {
      fd.t += dt; const k = Math.min(1, fd.t / fd.dur); fd.a = fd.from + (fd.to - fd.from) * k;
      if (k >= 1) { fd.dur = 0; const r = fd.res; fd.res = null; r && r(); }
    }
  }

  function post(ctx, cam) {
    if (!G.zone) return;
    if (zone !== G.zone) { zone = G.zone; fx = zoneFx(zone); }
    const w = ctx.canvas.width, h = ctx.canvas.height;
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    // per-zone colour grade (High only)
    if (q.grade && fx.grade) {
      ctx.globalCompositeOperation = 'soft-light'; ctx.globalAlpha = fx.grade.a * 2.2;
      ctx.fillStyle = fx.grade.color; ctx.fillRect(0, 0, w, h);
      ctx.globalCompositeOperation = 'source-over'; ctx.globalAlpha = 1;
    }
    // vignette: stronger in caves so the lantern pool reads as the focus
    const vs = q.vignette * (isDarkZone(zone) ? 0.95 : 0.5);
    if (vs > 0.01) { const v = vignette(w, h); if (v) { ctx.globalAlpha = vs; ctx.drawImage(v, 0, 0); ctx.globalAlpha = 1; } }
    // danger: hit flash + low health pulse
    let danger = hitA;
    const pl = G.state?.player;
    if (pl && G.mode === 'play' && pl.hpMax > 0) {
      const ratio = pl.hp / pl.hpMax;
      if (ratio < 0.3 && ratio > 0) danger = Math.max(danger, (0.3 - ratio) / 0.3 * (0.28 + 0.16 * Math.sin(time * (reduceMotion() ? 2 : 5))));
    }
    if (danger > 0.01) { const v = hitVignette(w, h); if (v) { ctx.globalAlpha = Math.min(1, danger); ctx.drawImage(v, 0, 0); ctx.globalAlpha = 1; } }
    // coloured edge pulse (rare discovery)
    if (pulseA > 0) {
      const t = pulseT / pulseDur; const a = Math.sin(Math.min(1, t) * Math.PI) * pulseA;
      const v = edgeGlow(w, h, pulseColor);
      if (v && a > 0.01) { ctx.globalCompositeOperation = 'lighter'; ctx.globalAlpha = a * 0.75; ctx.drawImage(v, 0, 0); ctx.globalCompositeOperation = 'source-over'; ctx.globalAlpha = 1; }
    }
    // full-screen flash
    if (fl.dur > 0) {
      const t = fl.t / fl.dur; const a = fl.peak * (t < 0.12 ? t / 0.12 : (1 - (t - 0.12) / 0.88) ** 2);
      if (a > 0.005) { ctx.globalAlpha = a; ctx.fillStyle = fl.color; ctx.fillRect(0, 0, w, h); ctx.globalAlpha = 1; }
    }
    if (fd.a > 0.001) { ctx.globalAlpha = Math.min(1, fd.a); ctx.fillStyle = fd.color; ctx.fillRect(0, 0, w, h); ctx.globalAlpha = 1; }
  }
  const api = {
    post, update,
    // Full-screen flash: color, seconds, strength (peak alpha, default 0.6)
    flash(color = '#ffffff', seconds = 0.25, strength = 0.6) {
      const rm = reduceMotion(); const peak = strength * (rm ? 0.45 : 1);
      if (fl.dur > 0 && fl.peak * (1 - fl.t / fl.dur) > peak) return;   // keep a stronger running flash
      fl.color = color; fl.peak = Math.min(1, peak); fl.t = 0; fl.dur = Math.max(0.05, seconds);
    },
    // Red edge flash when the player is hit (0..1)
    hit(amount = 0.7) { hitA = Math.max(hitA, Math.min(1, amount) * (reduceMotion() ? 0.6 : 1)); },
    // Soft coloured edge glow, e.g. legendary/mythic discoveries
    pulse(color = '#ffd866', seconds = 1.2, strength = 1) { pulseColor = color; pulseDur = seconds; pulseT = 0; pulseA = Math.min(1, strength) * (reduceMotion() ? 0.5 : 1); },
    // Canvas fade (world only; DOM UI stays visible): fade(1, 0.5) to black, fade(0, 0.5) back
    fade(to, seconds = 0.4, color = '#000000') {
      if (fd.res) { const r = fd.res; fd.res = null; r(); }
      fd.color = color; fd.from = fd.a; fd.to = Math.max(0, Math.min(1, to)); fd.t = 0; fd.dur = Math.max(0.001, seconds);
      return new Promise(res => { fd.res = res; });
    },
    get fadeLevel() { return fd.a; },
  };
  return api;
}
const hexCache = new Map();
function hexA(c, a) {
  const k = c + a; let v = hexCache.get(k); if (v) return v;
  const h = c.replace('#', ''); const r = parseInt(h.slice(0, 2), 16), g = parseInt(h.slice(2, 4), 16), b = parseInt(h.slice(4, 6), 16);
  v = `rgba(${r},${g},${b},${Math.max(0, Math.min(1, a)).toFixed(3)})`; hexCache.set(k, v); return v;
}
