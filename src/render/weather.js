// Weather + zone ambience.
// Contract: createWeather() -> { setZone(zone), update(dt), draw(ctx, cam) }
//
// Reads G.state.world.weather ('sun'|'cloud'|'rain'|'storm'|'snow'|'fog'|'wind'), converted per zone
// (Frostglass turns rain into snow and storms into blizzards, Sunscar gets sand gusts/sandstorms).
// Precipitation lives in camera-relative wrap space (fixed arrays, no allocations); fog is a baked
// tileable texture; clouds cast drifting soft shadows; storms flash lightning (G.fx.flash + lighting boost).
// Each zone also "breathes" ambient particles (petals, fireflies, embers, spores, star motes...) through
// G.particles.ambient(). def.weather === false (interiors, mines, samplers) keeps only the ambient motes.
import { G } from '../G.js';
import { events } from '../core/events.js';
import { fbm } from '../art/noise.js';
import { quality, adaptive, rnd, rr, daylight, season, canvas, isDarkZone, isMine, reduceMotion } from './fx-common.js';
import { zoneFx } from './fx-zones.js';

const RAIN_MAX = 420, SNOW_MAX = 720, SAND_MAX = 420, GUST_MAX = 28, RIP_MAX = 40, CLOUD_MAX = 6, STAR_MAX = 3;
const CH = ['rain', 'snow', 'fog', 'wind', 'cloud', 'storm', 'sand'];
const BASE = {
  sun: { cloud: 0.12 }, cloud: { cloud: 0.75 }, rain: { rain: 0.7, cloud: 0.85, wind: 0.12, fog: 0.12 },
  storm: { rain: 1, cloud: 1, wind: 0.55, storm: 1, fog: 0.18 }, snow: { snow: 0.75, cloud: 0.5, wind: 0.08 },
  fog: { fog: 0.85, cloud: 0.3 }, wind: { wind: 1, cloud: 0.25 },
};

export function createWeather() {
  let zone = null, fx = zoneFx(null), q = quality();
  let enabled = false, kind = 'sun', forced = null, time = 0;
  const amt = { rain: 0, snow: 0, fog: 0, wind: 0, cloud: 0, storm: 0, sand: 0 };
  const tgt = { rain: 0, snow: 0, fog: 0, wind: 0, cloud: 0, storm: 0, sand: 0 };
  const shade = [1, 1, 1];
  let lightning = 0, boltT = 0, boltSeq = 0, nextBolt = 8;
  // precipitation (wrap-space coordinates)
  const rX = new Float32Array(RAIN_MAX), rY = new Float32Array(RAIN_MAX), rZ = new Float32Array(RAIN_MAX);
  const sX = new Float32Array(SNOW_MAX), sY = new Float32Array(SNOW_MAX), sZ = new Float32Array(SNOW_MAX), sP = new Float32Array(SNOW_MAX);
  const dX = new Float32Array(SAND_MAX), dY = new Float32Array(SAND_MAX), dZ = new Float32Array(SAND_MAX);
  for (let i = 0; i < RAIN_MAX; i++) { rX[i] = rnd() * 800; rY[i] = rnd() * 400; rZ[i] = rnd(); }
  for (let i = 0; i < SNOW_MAX; i++) { sX[i] = rnd() * 800; sY[i] = rnd() * 400; sZ[i] = rnd(); sP[i] = rnd() * 6.28; }
  for (let i = 0; i < SAND_MAX; i++) { dX[i] = rnd() * 800; dY[i] = rnd() * 400; dZ[i] = rnd(); }
  const gusts = []; for (let i = 0; i < GUST_MAX; i++) gusts.push({ on: false, x: 0, y: 0, len: 10, age: 0, life: 1, sp: 200, ph: 0 });
  const rips = []; for (let i = 0; i < RIP_MAX; i++) rips.push({ on: false, x: 0, y: 0, age: 0, life: 0.4, water: false });
  const clouds = []; for (let i = 0; i < CLOUD_MAX; i++) clouds.push({ x: 0, y: 0, v: 0, on: false, a: 1 });
  const stars = []; for (let i = 0; i < STAR_MAX; i++) stars.push({ on: false, x: 0, y: 0, vx: 0, vy: 0, age: 0, life: 0.7 });
  let W = 480, H = 300;          // wrap box (view + margin), updated from the view size
  let ripAcc = 0, gustAcc = 0, starAcc = 0, sandSeed = 0;
  const ambAcc = new Float32Array(12);
  let cloudTex = null, beamTex = null;
  const BEAMS = 4; const beamPh = new Float32Array(BEAMS); for (let i = 0; i < BEAMS; i++) beamPh[i] = rnd() * 6.28;

  events.on('settings:changed', ({ key }) => { if (key === 'graphics') q = quality(); });
  events.on('weather', () => evaluate(false));

  function baseKind() { return forced || G.state?.world?.weather || 'sun'; }
  function evaluate(snapNow) {
    for (const c of CH) tgt[c] = 0;
    const def = zone ? zone.def || {} : {};
    enabled = !!zone && def.weather !== false && !isDarkZone(zone) && !isMine(zone) && zone.id !== 'home' && !def.interior && !def.sampler;
    kind = baseKind();
    if (enabled) {
      const style = zone.style;
      let k = BASE[kind] ? kind : 'sun';
      if (style === 'frostglass') {
        if (k === 'rain') k = 'snow';
        if (k === 'storm') { tgt.snow = 1; tgt.wind = 0.9; tgt.fog = 0.35; tgt.cloud = 0.9; tgt.storm = 0; k = null; }
      } else if (style === 'sunscar') {
        if (k === 'rain' || k === 'snow') { tgt.cloud = 0.55; tgt.wind = 0.35; k = null; }
        else if (k === 'storm') { tgt.sand = 1; tgt.wind = 1; tgt.fog = 0.25; tgt.cloud = 0.35; k = null; }
      } else if (k === 'snow' && season() !== 3 && !fx.snow) k = 'rain';
      if (k) { const b = BASE[k]; for (const c in b) tgt[c] = b[c]; }
      if (fx.snow) tgt.snow = Math.max(tgt.snow, fx.snow);
      if (fx.sand) tgt.sand = Math.max(tgt.sand, fx.sand + tgt.wind * 0.6);
    }
    if (snapNow) for (const c of CH) amt[c] = tgt[c];
  }

  // --- baked textures ---------------------------------------------------------------
  // tileable soft noise; tint 0 = cool fog, 1 = warm sand dust (separate cached canvases)
  const fogTexs = [null, null];
  function fogTexture(tint = 0) {
    if (fogTexs[tint]) return fogTexs[tint];
    const S = 128; const c = canvas(S, S); if (!c) return null;
    const x = c.getContext('2d'); const img = x.createImageData(S, S), d = img.data;
    const col = tint ? [232, 196, 142] : [228, 234, 244];
    for (let j = 0; j < S; j++) for (let i = 0; i < S; i++) {
      const v = fbm(i, j, { seed: tint ? 31 : 7, scale: tint ? 28 : 40, octaves: 4, period: S });
      const a = Math.max(0, Math.min(1, (v - 0.32) / 0.5));
      const o = (j * S + i) * 4; d[o] = col[0]; d[o + 1] = col[1]; d[o + 2] = col[2]; d[o + 3] = Math.round(a * a * 210);
    }
    x.putImageData(img, 0, 0); fogTexs[tint] = c; return c;
  }
  function cloudTexture() {
    if (cloudTex) return cloudTex;
    const CW = 176, CHh = 104; cloudTex = canvas(CW, CHh); if (!cloudTex) return null;
    const x = cloudTex.getContext('2d'); const img = x.createImageData(CW, CHh), d = img.data;
    for (let j = 0; j < CHh; j++) for (let i = 0; i < CW; i++) {
      const dx = (i - CW / 2) / (CW / 2), dy = (j - CHh / 2) / (CHh / 2);
      const n = fbm(i + 0.5, j * 1.3 + 0.5, { seed: 21, scale: 30, octaves: 3 });
      let v = 1 - Math.sqrt(dx * dx + dy * dy) * 1.05 - (n - 0.5) * 0.55; v = Math.max(0, Math.min(1, v * 1.8));
      v = v * v * (3 - 2 * v);
      const o = (j * CW + i) * 4; d[o] = 20; d[o + 1] = 18; d[o + 2] = 52; d[o + 3] = Math.round(v * 60);
    }
    x.putImageData(img, 0, 0); return cloudTex;
  }

  // soft light shaft (vertical), drawn rotated and additive
  function beamTexture() {
    if (beamTex) return beamTex;
    const BW = 36, BH = 220; beamTex = canvas(BW, BH); if (!beamTex) return null;
    const x = beamTex.getContext('2d'); const img = x.createImageData(BW, BH), d = img.data;
    for (let j = 0; j < BH; j++) for (let i = 0; i < BW; i++) {
      const u = Math.abs(i + 0.5 - BW / 2) / (BW / 2), v = j / BH;
      const across = Math.pow(Math.max(0, 1 - u), 1.6), along = Math.sin(Math.min(1, v * 1.15) * Math.PI) * (1 - v * 0.35);
      const o = (j * BW + i) * 4; d[o] = 255; d[o + 1] = 236; d[o + 2] = 190; d[o + 3] = Math.round(across * along * 255);
    }
    x.putImageData(img, 0, 0); return beamTex;
  }

  // --- update ----------------------------------------------------------------------------
  function update(dt) {
    time += dt;
    if (zone && baseKind() !== kind) evaluate(false);
    const k = Math.min(1, dt * 0.22);
    for (const c of CH) amt[c] += (tgt[c] - amt[c]) * k;
    // light shade for the lighting pass (outdoors only)
    shade[0] = 1 - amt.cloud * 0.1 - amt.rain * 0.16 - amt.storm * 0.18 - amt.fog * 0.06 - amt.sand * 0.04;
    shade[1] = 1 - amt.cloud * 0.09 - amt.rain * 0.13 - amt.storm * 0.16 - amt.fog * 0.04 - amt.sand * 0.1;
    shade[2] = 1 - amt.cloud * 0.06 - amt.rain * 0.08 - amt.storm * 0.1 - amt.fog * 0.02 - amt.sand * 0.22 + amt.snow * 0.02;
    if (shade[2] > 1) shade[2] = 1;
    if (!zone) return;
    const paused = G.paused && G.mode === 'play';
    const wind = amt.wind;
    // rain
    if (amt.rain > 0.01) {
      const n = Math.floor(RAIN_MAX * amt.rain * q.weather * adaptive());
      for (let i = 0; i < n; i++) {
        const z = rZ[i], vy = (190 + 110 * z) * dt;
        rY[i] += vy; rX[i] += vy * (0.12 + wind * 0.45);
        if (rY[i] > H) rY[i] -= H;
        if (rX[i] > W) rX[i] -= W;
      }
      ripAcc += dt * amt.rain * 34 * q.weather;
      while (ripAcc >= 1) { ripAcc -= 1; spawnRipple(); }
    }
    // snow
    if (amt.snow > 0.01) {
      const n = Math.floor(SNOW_MAX * amt.snow * q.weather * adaptive());
      for (let i = 0; i < n; i++) {
        const z = sZ[i], vy = (12 + 22 * z + wind * 18) * dt;
        sY[i] += vy; sX[i] += (Math.sin(time * (0.8 + z) + sP[i]) * (6 + 6 * z) + wind * (40 + 50 * z)) * dt;
        if (sY[i] > H) sY[i] -= H;
        if (sX[i] > W) sX[i] -= W; else if (sX[i] < 0) sX[i] += W;
      }
    }
    // sand
    if (amt.sand > 0.02) {
      const n = Math.floor(SAND_MAX * Math.min(1, amt.sand) * q.weather * adaptive());
      for (let i = 0; i < n; i++) {
        const z = dZ[i]; dX[i] += (110 + 150 * z) * (0.5 + wind) * dt; dY[i] += Math.sin(time * 3 + i) * 8 * dt + 6 * dt;
        if (dX[i] > W) dX[i] -= W;
        if (dY[i] > H) dY[i] -= H;
      }
    }
    // wind gusts
    if (wind > 0.05 || amt.sand > 0.3) {
      gustAcc += dt * (wind * 7 + amt.sand * 4 + amt.snow * wind * 6) * q.weather;
      while (gustAcc >= 1) { gustAcc -= 1; for (const g of gusts) if (!g.on) { g.on = true; g.x = rnd() * W; g.y = rnd() * H; g.len = rr(8, 22); g.age = 0; g.life = rr(0.5, 0.9); g.sp = rr(180, 260); g.ph = rnd() * 6.28; break; } }
    }
    for (const g of gusts) if (g.on) { g.age += dt; g.x += g.sp * dt; if (g.age >= g.life) g.on = false; }
    for (const r of rips) if (r.on) { r.age += dt; if (r.age >= r.life) r.on = false; }
    // clouds drift in world space around the camera
    const cam = G.camera;
    if (cam && q.cloudShadows) {
      const want = enabled ? Math.round(amt.cloud * (q.id === 'high' ? 6 : 4)) : 0;
      let on = 0; for (const c of clouds) if (c.on) on++;
      for (const c of clouds) {
        if (!c.on) { if (on < want) { c.on = true; on++; c.x = cam.x - 200 - rnd() * (cam.w * 0.5); c.y = cam.y + rr(-60, cam.h); c.v = rr(8, 14); c.a = 0; } continue; }
        c.x += (c.v + wind * 36) * dt; c.y += c.v * 0.25 * dt;
        c.a = Math.min(1, c.a + dt * 0.5);
        if (c.x > cam.x + cam.w + 120 || c.y > cam.y + cam.h + 140 || c.x < cam.x - 700 || c.y < cam.y - 400) { c.on = false; on--; }
      }
      if (on > want) for (const c of clouds) if (c.on && on > want && (c.x > cam.x + cam.w || c.x < cam.x - 176)) { c.on = false; on--; }
    }
    // lightning (storms)
    if (amt.storm > 0.55 && enabled && !paused) {
      nextBolt -= dt;
      if (nextBolt <= 0) { boltSeq = 2 + (rnd() < 0.4 ? 1 : 0); boltT = 0; nextBolt = rr(6, 14); strike(1); }
    }
    if (boltSeq > 0) { boltT += dt; if (boltT > 0.13) { boltT = 0; boltSeq--; if (boltSeq > 0) strike(0.6); } }
    lightning = Math.max(0, lightning - dt * 3.2);
    // shooting stars (Starfall, Medium/High)
    if (fx.shootingStars && q.twinkle && !reduceMotion()) {
      starAcc += dt * 0.12; if (starAcc >= 1) { starAcc = 0; for (const s of stars) if (!s.on) { s.on = true; s.x = rnd() * W; s.y = rnd() * H * 0.4; s.vx = rr(150, 220) * (rnd() < 0.5 ? -1 : 1); s.vy = rr(60, 100); s.age = 0; s.life = rr(0.5, 0.8); break; } }
    }
    for (const s of stars) if (s.on) { s.age += dt; s.x += s.vx * dt; s.y += s.vy * dt; if (s.age >= s.life) s.on = false; }
    if (!paused) spawnAmbient(dt);
  }

  function strike(power) {
    const rm = reduceMotion();
    lightning = Math.min(1, lightning + power * (rm ? 0.35 : 0.9));
    G.fx?.flash?.('#e8f0ff', rm ? 0.12 : 0.22 * power, rm ? 0.25 : 0.55 * power);
    if (power >= 1) { events.emit('weather:lightning', { power }); if (!rm) G.camera?.shake?.(0.08); }
  }

  function spawnRipple() {
    const cam = G.camera; if (!cam || !zone) return;
    let r = null; for (const x of rips) if (!x.on) { r = x; break; } if (!r) return;
    const wx = cam.ox + rnd() * cam.w, wy = cam.oy + rnd() * cam.h;
    const t = zone.tDef ? zone.tDef(Math.floor(wx / 16), Math.floor(wy / 16)) : null;
    if (!t || (t.solid && !t.liquid) || t.wall) return;
    r.on = true; r.x = Math.round(wx); r.y = Math.round(wy); r.age = 0; r.water = !!t.liquid; r.life = r.water ? 0.55 : 0.32;
  }

  // ambient zone particles
  function spawnAmbient(dt) {
    const P = G.particles, cam = G.camera; if (!P || !P.ambient || !cam || !zone) return;
    const list = isMine(zone) ? fx.mine : fx.ambient; if (!list || !list.length) return;
    const dl = daylight(), sn = season(), dark = isDarkZone(zone);
    const rate = q.ambientRate * adaptive();
    for (let i = 0; i < list.length && i < ambAcc.length; i++) {
      const e = list[i];
      if (!isMine(zone)) {
        if (e.when === 'day' && (dl < 0.45 || dark)) continue;
        if (e.when === 'night' && dl > 0.35 && !dark) continue;
        if (e.seasons && !e.seasons.includes(sn)) continue;
      }
      let r = e.rate * rate;
      if ((e.type === 'leaf' || e.type === 'petal') && amt.wind > 0.2) r *= 1 + amt.wind * 2;
      if ((e.type === 'firefly' || e.type === 'mote' || e.type === 'petal') && amt.rain > 0.3) r *= 0.25;
      ambAcc[i] += dt * r;
      while (ambAcc[i] >= 1) {
        ambAcc[i] -= 1;
        let x = cam.ox + rnd() * cam.w, y = cam.oy + rnd() * cam.h;
        if (e.opts && e.opts.ground) {
          const t = zone.tDef ? zone.tDef(Math.floor(x / 16), Math.floor(y / 16)) : null;
          if (!t || t.solid) continue;
        }
        if (e.type === 'leaf' || e.type === 'petal' || e.type === 'ash' || e.type === 'snow') y -= 20;
        ambO.color = e.opts?.color; ambO.palette = e.opts?.palette; ambO.glow = e.opts?.glow; ambO.ground = e.opts?.ground; ambO.wind = amt.wind;
        P.ambient(e.type, x, y, ambO);
      }
    }
  }
  const ambO = { color: undefined, palette: undefined, glow: false, ground: false, wind: 0 };

  // --- draw -------------------------------------------------------------------------------
  const wrap = (v, m) => ((v % m) + m) % m;
  function draw(ctx, cam) {
    if (!zone || !cam) return;
    W = cam.w + 32; H = cam.h + 32;
    const ox = cam.ox, oy = cam.oy;
    // cloud shadows (world space)
    if (q.cloudShadows && enabled) {
      const tex = cloudTexture();
      if (tex) for (const c of clouds) {
        if (!c.on) continue;
        const x = Math.round(c.x), y = Math.round(c.y);
        if (x > ox + cam.w || y > oy + cam.h || x + tex.width < ox || y + tex.height < oy) continue;
        ctx.globalAlpha = c.a * Math.min(1, 0.4 + amt.cloud);
        ctx.drawImage(tex, x, y);
      }
      ctx.globalAlpha = 1;
    }
    // ground splashes / ripples
    let anyRip = false; for (const r of rips) if (r.on) { anyRip = true; break; }
    if (anyRip) {
      ctx.fillStyle = '#c8e4f4';
      for (const r of rips) {
        if (!r.on) continue;
        const t = r.age / r.life; ctx.globalAlpha = (1 - t) * 0.7;
        if (r.water) {
          const rad = 1 + Math.round(t * 4);
          ctx.fillRect(r.x - rad, r.y, 1, 1); ctx.fillRect(r.x + rad, r.y, 1, 1);
          ctx.fillRect(r.x - rad + 1, r.y - 1, rad * 2 - 1, 1); ctx.fillRect(r.x - rad + 1, r.y + 1, rad * 2 - 1, 1);
        } else {
          const up = t < 0.5 ? Math.round(t * 6) : Math.round((1 - t) * 6);
          ctx.fillRect(r.x - 1 - (t > 0.3 ? 1 : 0), r.y - up, 1, 1); ctx.fillRect(r.x + 1 + (t > 0.3 ? 1 : 0), r.y - up, 1, 1);
          if (t < 0.4) ctx.fillRect(r.x - 1, r.y, 3, 1);
        }
      }
      ctx.globalAlpha = 1;
    }
    // sun shafts (Medium/High, clear daytime in zones that have canopies/sky light)
    if (fx.beams && enabled && q.fogTexture && !reduceMotion()) {
      const dl = daylight();
      const k = fx.beams * Math.max(0, dl - 0.55) / 0.45 * Math.max(0, 1 - amt.cloud * 1.6 - amt.rain * 3 - amt.fog * 1.2 - amt.snow * 2);
      const tex = k > 0.02 ? beamTexture() : null;
      if (tex) {
        ctx.globalCompositeOperation = 'lighter';
        const span = cam.w + 160;
        for (let i = 0; i < BEAMS; i++) {
          const a = k * (q.id === 'high' ? 1 : 0.75) * (0.17 + 0.08 * Math.sin(time * 0.35 + beamPh[i]));
          if (a <= 0.005) continue;
          const bx = ox - 130 + wrap(i * span / BEAMS + beamPh[i] * 40 - ox * 0.35 + time * 2, span);
          ctx.globalAlpha = a;
          drawBeam(ctx, tex, bx, oy - 40, 1.2 + (i & 1) * 0.7);
        }
        ctx.globalAlpha = 1; ctx.globalCompositeOperation = 'source-over';
      }
    }
    // fog / sand haze
    const fogA = amt.fog;
    if (fogA > 0.02) {
      const tex = q.fogTexture ? fogTexture(0) : null;
      if (tex) {
        const S = 128;
        layer(ctx, tex, S, ox - time * (5 + amt.wind * 30), oy - time * 1.5, ox, oy, cam, Math.min(1, fogA * 0.85));
        if (q.id === 'high') layer(ctx, tex, S, ox * 0.85 - time * (9 + amt.wind * 40) + 50, oy * 0.85 + 37, ox, oy, cam, Math.min(1, fogA * 0.5));
      } else { ctx.globalAlpha = fogA * 0.35; ctx.fillStyle = '#dfe6f0'; ctx.fillRect(ox, oy, cam.w, cam.h); ctx.globalAlpha = 1; }
    }
    if (amt.sand > 0.3) {
      const sa = amt.sand - 0.3; const tex = q.fogTexture ? fogTexture(1) : null;
      ctx.globalAlpha = sa * 0.22; ctx.fillStyle = '#e2b47a'; ctx.fillRect(ox, oy, cam.w, cam.h); ctx.globalAlpha = 1;
      if (tex) {
        layer(ctx, tex, 128, ox - time * (50 + amt.wind * 90), oy - time * 4, ox, oy, cam, Math.min(1, sa * 1.1));
        if (q.id === 'high') layer(ctx, tex, 128, ox * 0.8 - time * (90 + amt.wind * 140) + 61, oy * 0.8 + 23, ox, oy, cam, Math.min(1, sa * 0.7));
      }
    }
    // blizzard whiteout
    const wo = amt.snow * amt.wind;
    if (wo > 0.3) { ctx.globalAlpha = (wo - 0.3) * 0.32; ctx.fillStyle = '#eef6ff'; ctx.fillRect(ox, oy, cam.w, cam.h); ctx.globalAlpha = 1; }
    // rain
    if (amt.rain > 0.01) {
      const n = Math.floor(RAIN_MAX * amt.rain * q.weather * adaptive());
      const slant = 0.12 + amt.wind * 0.45;
      for (let pass = 0; pass < 2; pass++) {
        ctx.beginPath();
        for (let i = 0; i < n; i++) {
          const z = rZ[i]; if ((z < 0.5) !== (pass === 0)) continue;
          const par = 0.7 + 0.3 * z, x = Math.round(ox - 16 + wrap(rX[i] - ox * par, W)), y = Math.round(oy - 16 + wrap(rY[i] - oy * par, H));
          const len = 4 + Math.round(z * 6);
          const segs = Math.max(1, Math.round(len * slant) + 1), sh = Math.ceil(len / segs);
          for (let s = 0; s < segs; s++) ctx.rect(x + s, y + s * sh, 1, sh);
        }
        ctx.fillStyle = pass === 0 ? 'rgba(168,190,226,0.4)' : 'rgba(214,228,250,0.66)';
        ctx.fill();
      }
    }
    // snow
    if (amt.snow > 0.01) {
      const n = Math.floor(SNOW_MAX * amt.snow * q.weather * adaptive());
      for (let pass = 0; pass < 2; pass++) {
        ctx.beginPath();
        for (let i = 0; i < n; i++) {
          const z = sZ[i]; if ((z < 0.55) !== (pass === 0)) continue;
          const par = 0.7 + 0.3 * z, x = Math.round(ox - 16 + wrap(sX[i] - ox * par, W)), y = Math.round(oy - 16 + wrap(sY[i] - oy * par, H));
          if (pass === 1 && z > 0.8 && q.id !== 'low') { ctx.rect(x, y, 2, 2); }
          else ctx.rect(x, y, 1, 1);
        }
        ctx.fillStyle = pass === 0 ? 'rgba(232,242,255,0.72)' : 'rgba(255,255,255,0.96)';
        ctx.fill();
      }
    }
    // sand grains
    if (amt.sand > 0.02) {
      const n = Math.floor(SAND_MAX * Math.min(1, amt.sand) * q.weather * adaptive());
      for (let pass = 0; pass < 2; pass++) {
        ctx.beginPath();
        for (let i = 0; i < n; i++) {
          if ((dZ[i] > 0.5) !== (pass === 1)) continue;
          const par = 0.7 + 0.3 * dZ[i], x = Math.round(ox - 16 + wrap(dX[i] - ox * par, W)), y = Math.round(oy - 16 + wrap(dY[i] - oy * par, H));
          ctx.rect(x, y, dZ[i] > 0.75 ? 4 : dZ[i] > 0.4 ? 3 : 2, 1);
        }
        ctx.fillStyle = pass === 0 ? 'rgba(168,118,70,0.6)' : 'rgba(255,240,206,0.78)'; ctx.fill();
      }
    }
    // wind gusts
    let anyG = false; for (const g of gusts) if (g.on) { anyG = true; break; }
    if (anyG) {
      ctx.fillStyle = amt.sand > 0.3 ? '#f0d8a8' : '#ffffff';
      for (const g of gusts) {
        if (!g.on) continue;
        const t = g.age / g.life; ctx.globalAlpha = Math.sin(t * Math.PI) * (0.3 + amt.snow * 0.15);
        const bx = Math.round(ox - 16 + wrap(g.x - ox, W)), by = Math.round(oy - 16 + wrap(g.y - oy, H));
        const seg = Math.max(3, Math.round(g.len / 3));
        for (let s = 0; s < 3; s++) ctx.fillRect(bx + s * seg, by + Math.round(Math.sin(g.ph + s * 1.3 + t * 4) * 1.2), seg, 1);
      }
      ctx.globalAlpha = 1;
    }
    // shooting stars
    for (const s of stars) {
      if (!s.on) continue;
      const t = s.age / s.life, a = Math.sin(t * Math.PI);
      const len = 9, dx = s.vx / Math.hypot(s.vx, s.vy), dy = s.vy / Math.hypot(s.vx, s.vy);
      for (let k = 0; k < len; k++) {
        ctx.globalAlpha = a * (1 - k / len) * 0.9; ctx.fillStyle = k === 0 ? '#ffffff' : '#d8c0ff';
        ctx.fillRect(Math.round(ox - 16 + s.x - dx * k), Math.round(oy - 16 + s.y - dy * k), 1, 1);
      }
      ctx.globalAlpha = 1;
    }
  }
  // Draws a rotated shaft with its top at world (x, y); restores the world transform afterwards.
  const BC = Math.cos(0.42), BS = -Math.sin(0.42);   // shafts fall from the top-left (house light direction)
  function drawBeam(ctx, tex, x, y, wscale) {
    const cam = G.camera; const ox = cam.ox, oy = cam.oy;
    ctx.setTransform(BC * wscale, BS * wscale, -BS, BC, x - ox, y - oy);
    ctx.drawImage(tex, -tex.width / 2, 0);
    ctx.setTransform(1, 0, 0, 1, -ox, -oy);
  }
  function layer(ctx, tex, S, sx, sy, ox, oy, cam, a) {
    ctx.globalAlpha = a;
    const offX = Math.round(wrap(-sx, S)), offY = Math.round(wrap(-sy, S));
    for (let y = oy - S + offY; y < oy + cam.h; y += S) for (let x = ox - S + offX; x < ox + cam.w; x += S) ctx.drawImage(tex, x, y);
    ctx.globalAlpha = 1;
  }

  return {
    setZone(z) {
      zone = z; fx = zoneFx(z); evaluate(true);
      // bake textures now (the travel fade hides the cost) instead of hitching on the first frame
      if (enabled && q.cloudShadows) cloudTexture();
      if (enabled && q.fogTexture) { fogTexture(0); if (fx.sand) fogTexture(1); if (fx.beams) beamTexture(); }
      for (const r of rips) r.on = false; for (const g of gusts) g.on = false; for (const c of clouds) c.on = false; for (const s of stars) s.on = false;
      ambAcc.fill(0); lightning = 0; boltSeq = 0; nextBolt = rr(3, 8);
      // pre-warm a couple of clouds so cloudy days look cloudy on arrival
      const cam = G.camera; if (cam && enabled && q.cloudShadows) { let k = Math.round(amt.cloud * 3); for (const c of clouds) { if (k-- <= 0) break; c.on = true; c.x = cam.x + rr(-150, cam.w); c.y = cam.y + rr(-60, cam.h - 40); c.v = rr(8, 14); c.a = 1; } }
    },
    update, draw,
    // Force a weather kind (cinematics/dev); pass null to follow the save again.
    set(k) { forced = k && BASE[k] ? k : null; evaluate(false); },
    get kind() { return enabled ? kind : 'none'; },
    get enabled() { return enabled; },
    amount(c) { return amt[c] || 0; },
    get wind() { return amt.wind; },
    get shade() { return enabled ? shade : null; },
    get lightning() { return lightning; },
    isRaining() { return enabled && amt.rain > 0.3; },
    // Trigger a lightning strike now (cinematics / dev)
    strike(power = 1) { strike(power); },
  };
}
