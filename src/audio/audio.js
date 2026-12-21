// Audio engine: fully synthesized Web Audio (no assets).
//   createAudio() -> { unlock(), sfx(name, {x,y,vol,pitch}), music(track), ambience(name), stinger(name),
//                      setVolumes(), update(dt), stats() }
// Graph: per-voice gain -> [distance low-pass] -> pan -> bus(sfx|ui) ; music tracks -> duck -> music bus ;
//        ambience beds -> muffle filter -> ambience bus ; buses -> master -> limiter -> speakers.
//        Shared convolution reverb fed by music/sfx/ambience sends (wetter in caves and mines).
// Nothing is created before unlock() (first user gesture). Every public method is a safe no-op when Web Audio is
// unavailable (headless tests, old browsers) and never throws.
import { G } from '../G.js';
import { events } from '../core/events.js';
import { gain, filter, impulse, clamp, rand } from './synth.js';
import { SFX, UI_SFX, PRIORITY, LEVEL } from './sfx.js';
import { Track, getCompiled, playStinger } from './music.js';
import { createAmbience } from './ambience.js';
import { STINGERS } from './songs.js';

const LOOKAHEAD = 0.35;          // seconds scheduled ahead of the audio clock
const PUMP_MS = 50;              // background timer period (game update also pumps)
const NIGHT_MUSIC = new Set(['village', 'farm', 'forest']);
const NIGHT_AMB = new Set(['village', 'forest']);
const DUCK_SFX = { discover_rare: 1.2, discover_epic: 2, discover_legendary: 2.8, discover_mythic: 4, level_up: 1.6, quest_done: 1.4 };
const FAST_FADE = new Set(['boss', 'cinematic']);

export function createAudio() {
  let ctx = null, failed = false, running = false;
  let master, limiter, revIn, revOut, duck, ambMuffle, sfxWet, ambWet, stingBus;
  const bus = {};
  const tracks = [];            // playing + fading music tracks
  let cur = null;               // current music Track
  let wantMusic = null, wantAmb = null;
  let amb = null, wx = null, wxKey = '';
  const voices = [];            // { end, g, prio }
  const last = new Map();       // sfx name -> last scheduled start time
  const warned = new Set();
  let timer = 0, lastPump = 0, envT = 0, muffled = false, wetKey = '';

  const S = () => G.settings || {};
  const vol = k => { const v = S()[k]; return Math.pow(clamp(typeof v === 'number' ? v : 1, 0, 1), 1.6); };
  const masterVol = () => (S().muted ? 0 : vol('master'));        // mute keeps every slider value
  const warnOnce = (k, msg) => { if (warned.has(k)) return; warned.add(k); try { console.info('[audio] ' + msg); } catch (_) { } };
  const ready = () => !!ctx && running;

  function build() {
    const AC = typeof window !== 'undefined' && (window.AudioContext || window.webkitAudioContext);
    if (!AC) { failed = true; return false; }
    ctx = new AC({ latencyHint: 'interactive' });
    // The OS can suspend or interrupt the context at any time (Android audio focus, calls, iOS interruptions).
    ctx.onstatechange = () => { try { if (ctx.state === 'running') { onRunning(); pump(); } else if (running) wake(); } catch (_) { } };
    limiter = ctx.createDynamicsCompressor();
    limiter.threshold.value = -9; limiter.knee.value = 6; limiter.ratio.value = 6; limiter.attack.value = 0.003; limiter.release.value = 0.18;
    limiter.connect(ctx.destination);
    master = gain(ctx, masterVol(), limiter);
    const rv = ctx.createConvolver(); rv.buffer = impulse(ctx, S().graphics === 'low' ? 1.4 : 2.2, 3);
    revIn = gain(ctx, 1, rv); revOut = gain(ctx, 0.55, master); rv.connect(revOut);
    duck = gain(ctx, 1, master);
    bus.music = gain(ctx, vol('music') * 0.85, duck);
    bus.sfx = gain(ctx, vol('sfx'), master); sfxWet = gain(ctx, 0.1, revIn); bus.sfx.connect(sfxWet);
    bus.ui = gain(ctx, vol('ui') * 0.9, master);
    ambMuffle = filter(ctx, 'lowpass', 20000, 0.5, master);
    bus.ambience = gain(ctx, vol('ambience') * 0.9, ambMuffle); ambWet = gain(ctx, 0.08, revIn); bus.ambience.connect(ambWet);
    stingBus = gain(ctx, stingVol(), master); stingBus.connect(gain(ctx, 0.25, revIn));
    return true;
  }
  const stingVol = () => Math.max(vol('music'), vol('sfx') * 0.7) * 0.9;

  // Resume a context the browser or OS suspended. Safe to call often: it only acts while the page is visible
  // and the context is not running. Without a user gesture the browser may refuse; the next gesture retries.
  function wake() {
    if (!ctx || ctx.state === 'running' || ctx.state === 'closed') return;
    if (typeof document !== 'undefined' && document.hidden) return;
    try { const p = ctx.resume(); if (p && p.then) p.then(() => { onRunning(); pump(); }, () => { }); } catch (_) { }
  }
  function onRunning() {
    if (!ctx || ctx.state !== 'running' || running) return;
    running = true;
    if (!timer && typeof setInterval === 'function') timer = setInterval(pump, PUMP_MS);
    refreshEnv(true);
  }

  // ---------- scheduling ----------
  function pump() {
    if (!ready()) return;
    const now = ctx.currentTime, until = now + LOOKAHEAD; lastPump = now;
    for (let i = tracks.length - 1; i >= 0; i--) if (!tracks[i].pump(now, until)) tracks.splice(i, 1);
    if (amb) amb.tick(now, until);
    if (wx) wx.tick(now, until);
  }

  // ---------- environment: night swap, weather layer, reverb wetness ----------
  function zoneInfo() {
    const z = G.zone, def = (z && z.def) || {}, id = String((z && z.id) || '');
    const mine = id.startsWith('mine:'), interior = !!def.interior || id === 'home';
    const outdoor = !!z && def.weather !== false && !interior && !def.dark && !def.sampler && !mine;
    return { outdoor, interior, cave: mine || !!def.dark };
  }
  function isNight() { try { return G.mode !== 'menu' && !!G.state && !!G.systems.time?.isNight?.(); } catch (_) { return false; } }
  function effMusic() {
    const w = wantMusic; if (!w) return null;
    if (NIGHT_MUSIC.has(w) && G.mode === 'play' && isNight() && SONG_OK('night')) return 'night';
    return w;
  }
  function effAmb() {
    const w = wantAmb; if (!w) return null;
    const zi = zoneInfo();
    if (NIGHT_AMB.has(w) && isNight() && (zi.outdoor || zi.interior)) return 'night';
    return w;
  }
  function weatherLayer() {
    if (G.mode === 'menu' || !G.zone) return null;
    const k = G.state?.world?.weather; const zi = zoneInfo();
    if (k !== 'rain' && k !== 'storm' && k !== 'wind') return null;
    if (zi.outdoor) return { name: k === 'storm' ? 'storm' : k === 'rain' ? 'rain' : (wantAmb === 'wind' || wantAmb === 'blizzard' ? null : 'wind'), muffled: false };
    if (zi.interior && k !== 'wind') return { name: k === 'storm' ? 'storm' : 'rain', muffled: true };
    return null;
  }
  function refreshEnv(force) {
    if (!ready()) return;
    applyMusic(); applyAmb();
    const w = weatherLayer(), key = w && w.name ? w.name + (w.muffled ? ':m' : '') : '';
    if (key !== wxKey) {
      if (wx) { wx.stop(2.5); wx = null; }
      wxKey = key;
      if (key) wx = createAmbience(ctx, bus.ambience, w.name, 3, w.muffled, w.name === 'wind' ? 0.5 : 1);
    }
    const zi = zoneInfo(), wk = zi.cave ? 'cave' : zi.interior ? 'in' : 'out';
    if (wk !== wetKey) {
      wetKey = wk; const t = ctx.currentTime;
      sfxWet.gain.setTargetAtTime(wk === 'cave' ? 0.32 : wk === 'in' ? 0.08 : 0.1, t, 0.3);
      ambWet.gain.setTargetAtTime(wk === 'cave' ? 0.25 : 0.06, t, 0.3);
    }
  }
  function SONG_OK(n) { return !!getCompiledSafe(n); }
  function getCompiledSafe(n) { try { return getCompiled(n); } catch (e) { warnOnce('song:' + n, 'song ' + n + ' failed: ' + e.message); return null; } }

  function applyMusic() {
    const name = effMusic();
    if (cur && cur.name === name) return;
    const t = ctx.currentTime, fast = FAST_FADE.has(name) || (cur && FAST_FADE.has(cur.name));
    if (cur) { cur.fadeOut(t, fast ? 0.7 : 2.2); cur = null; }
    if (!name) return;
    const comp = getCompiledSafe(name);
    if (!comp) { warnOnce('m:' + name, 'unknown music ' + name); return; }
    cur = new Track(ctx, name, comp, bus.music, revIn, S().graphics === 'low');
    cur.start(t + (fast ? 0.05 : 0.6), fast ? 0.4 : 2.5);
    tracks.push(cur);
    pump();
  }
  // Zone ambience; inside buildings the outdoor bed is heard muffled through the walls.
  function applyAmb() {
    const name = effAmb(), muff = !!name && zoneInfo().interior, key = name ? name + (muff ? ':m' : '') : null;
    if ((amb ? amb.key : null) === key) return;
    if (amb) { amb.stop(2); amb = null; }
    if (!name) return;
    amb = createAmbience(ctx, bus.ambience, name, 2.5, muff);
    if (amb) amb.key = key; else warnOnce('a:' + name, 'unknown ambience ' + name);
  }

  function duckMusic(seconds, depth = 0.3) {
    if (!ready()) return;
    const t = ctx.currentTime, g = duck.gain;
    g.cancelScheduledValues(t); g.setValueAtTime(g.value, t);
    g.linearRampToValueAtTime(depth, t + 0.12); g.setValueAtTime(depth, t + seconds); g.linearRampToValueAtTime(1, t + seconds + 1.6);
  }

  // ---------- voices ----------
  function stealVoice(prio, now) {
    const max = Math.max(4, Math.min(64, S().audioVoices | 0 || 24));
    for (let i = voices.length - 1; i >= 0; i--) if (voices[i].end < now) voices.splice(i, 1);
    if (voices.length < max) return true;
    let vi = -1;
    for (let i = 0; i < voices.length; i++) if (voices[i].prio <= prio && (vi < 0 || voices[i].prio < voices[vi].prio)) vi = i;
    if (vi < 0) return false;
    const v = voices[vi]; voices.splice(vi, 1);
    try { v.g.gain.cancelScheduledValues(now); v.g.gain.setValueAtTime(v.g.gain.value, now); v.g.gain.linearRampToValueAtTime(0, now + 0.03); setTimeout(() => { try { v.g.disconnect(); } catch (_) { } }, 80); } catch (_) { }
    return true;
  }
  function spatial(o, out) {
    out.v = 1; out.pan = 0; out.lp = 0;
    if (o == null || o.x == null || !G.camera) return out;
    const c = G.camera, vw = c.vw || 320, vh = c.vh || 200;
    const dx = o.x - ((c.sx || c.x || 0) + vw / 2), dy = (o.y ?? 0) - ((c.sy || c.y || 0) + vh / 2);
    const d = Math.sqrt(dx * dx + dy * dy * 1.4), r0 = vw * 0.42, r1 = vw * 1.25;
    const a = d <= r0 ? 1 : Math.max(0, 1 - (d - r0) / (r1 - r0));
    out.v = a * a * (3 - 2 * a);
    out.pan = clamp(dx / (vw * 0.55), -1, 1) * 0.7;
    if (out.v < 0.65) out.lp = 1500 + 9000 * out.v;
    return out;
  }
  const sp = { v: 1, pan: 0, lp: 0 };

  function playSfx(name, o) {
    const fn = SFX[name]; if (!fn) { warnOnce('s:' + name, 'unknown sfx ' + name); return; }
    const now = ctx.currentTime;
    spatial(o, sp); if (sp.v < 0.03) return;
    let t = now + 0.005;
    const lt = last.get(name);
    if (lt != null && t - lt < 0.03) { t = lt + 0.045; if (t - now > 0.2) return; }      // stagger bursts of the same sound
    const prio = PRIORITY[name] ?? 4;
    if (!stealVoice(prio, now)) return;
    last.set(name, t);
    const ui = UI_SFX.has(name);
    const v = (o && typeof o.vol === 'number' ? o.vol : 1) * (LEVEL[name] ?? 1) * sp.v * rand(0.9, 1.04);
    const p = (o && typeof o.pitch === 'number' ? o.pitch : 1) * rand(0.97, 1.03);
    const vg = gain(ctx, Math.max(0, v));
    let tail = vg;
    if (sp.lp) { const f = filter(ctx, 'lowpass', sp.lp, 0.6); tail.connect(f); tail = f; }
    if (sp.pan && ctx.createStereoPanner) { const pn = ctx.createStereoPanner(); pn.pan.value = sp.pan; tail.connect(pn); tail = pn; }
    tail.connect(ui ? bus.ui : bus.sfx);
    const end = fn(ctx, vg, t, p, 1);
    voices.push({ end: end || t + 0.5, g: vg, prio });
    const dk = DUCK_SFX[name]; if (dk) duckMusic(dk, 0.35);
  }

  // ---------- public API ----------
  const api = {
    unlock() {
      try {
        if (failed) return;
        if (!ctx && !build()) return;
        if (ctx.state === 'running') onRunning();
        else wake();
      } catch (e) { failed = true; warnOnce('unlock', 'Web Audio unavailable: ' + (e && e.message)); }
    },
    sfx(name, o) { try { if (ready()) playSfx(name, o); } catch (e) { warnOnce('sx:' + name, 'sfx ' + name + ' failed: ' + (e && e.message)); } },
    music(track) { try { wantMusic = track || null; if (ready()) applyMusic(); } catch (e) { warnOnce('mu', 'music failed: ' + (e && e.message)); } },
    ambience(name) { try { wantAmb = name || null; if (ready()) refreshEnv(false); } catch (e) { warnOnce('am', 'ambience failed: ' + (e && e.message)); } },
    stinger(name) {
      try {
        if (!ready()) return;
        if (!STINGERS[name]) { if (SFX[name]) playSfx(name); else warnOnce('st:' + name, 'unknown stinger ' + name); return; }
        const dur = playStinger(ctx, stingBus, name, ctx.currentTime + 0.03);
        duckMusic(Math.max(0.8, dur - 0.6), 0.25);
      } catch (e) { warnOnce('stg', 'stinger failed: ' + (e && e.message)); }
    },
    setVolumes() {
      try {
        if (!ctx) return; const t = ctx.currentTime, k = 0.05;
        master.gain.setTargetAtTime(masterVol(), t, k);
        bus.music.gain.setTargetAtTime(vol('music') * 0.85, t, k);
        bus.sfx.gain.setTargetAtTime(vol('sfx'), t, k);
        bus.ui.gain.setTargetAtTime(vol('ui') * 0.9, t, k);
        bus.ambience.gain.setTargetAtTime(vol('ambience') * 0.9, t, k);
        stingBus.gain.setTargetAtTime(stingVol(), t, k);
      } catch (_) { }
    },
    update(dt) {
      if (!ready()) return;
      try {
        const now = ctx.currentTime;
        if (now - lastPump > 0.03) pump();
        envT -= dt || 0;
        if (envT <= 0) { envT = 1.5; refreshEnv(false); }
        const m = !!(G.paused && G.mode === 'play');
        if (m !== muffled) { muffled = m; ambMuffle.frequency.setTargetAtTime(m ? 900 : 20000, now, 0.15); bus.ambience.gain.setTargetAtTime(vol('ambience') * (m ? 0.6 : 0.9), now, 0.15); }
      } catch (_) { }
    },
    get muted() { return !!S().muted; },
    stats() {
      return {
        muted: !!S().muted, state: ctx ? ctx.state : (failed ? 'unavailable' : 'locked'), music: cur ? cur.name : null, wantMusic, ambience: amb ? amb.key : null,
        weather: wxKey || null, voices: voices.length, tracks: tracks.length, time: ctx ? +ctx.currentTime.toFixed(2) : 0,
      };
    },
    get context() { return ctx; },
  };

  // React to settings, environment and story beats.
  try {
    events.on('settings:changed', ({ key } = {}) => { if (['master', 'music', 'sfx', 'ambience', 'ui', 'muted'].includes(key)) api.setVolumes(); });
    for (const ev of ['weather', 'time:hour', 'zone:enter', 'day:start', 'game:start']) events.on(ev, () => { try { refreshEnv(false); } catch (_) { } });
    events.on('boss:defeated', () => api.stinger('victory'));
    events.on('player:defeated', () => api.stinger('defeat'));
  } catch (_) { }

  // Unlock on the first user gesture anywhere (menus also call unlock() explicitly).
  if (typeof window !== 'undefined' && window.addEventListener) {
    const gest = ['pointerdown', 'pointerup', 'keydown', 'touchend', 'click'];
    // The listeners stay for the whole session: after the OS suspends audio (Android audio focus, a call), the next
    // tap must be able to resume it. Each call is cheap once the context is running.
    const onGesture = () => { if (failed) return; if (!ctx || ctx.state !== 'running') api.unlock(); };
    for (const g of gest) window.addEventListener(g, onGesture, { capture: true, passive: true });
    // Background tab / app: suspend to save battery; resume when visible again.
    if (typeof document !== 'undefined') document.addEventListener('visibilitychange', () => {
      try {
        if (!ctx) return;
        if (document.hidden) { if (ctx.state === 'running') ctx.suspend(); }
        else if (running) wake();
      } catch (_) { }
    });
  }
  return api;
}
