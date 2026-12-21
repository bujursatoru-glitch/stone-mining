// Ambience beds: looping noise textures + randomly scheduled one-shot events (birds, drips, bubbles, owls...).
// Each builder returns an instance { out, tick(now, until), stop(t) }. Events are scheduled by the engine's
// lookahead pump (shared with music), so they keep sample-accurate timing and skip when the tab was throttled.
import { gain, filter, osc, noiseSrc, customBuf, tone, burst, bell, partials, grains, perc, rand, pick, mtof } from './synth.js';
import { SFX } from './sfx.js';

// ---- baked textures (generated once per AudioContext) ----
function cricketBuf(ctx) {
  return customBuf(ctx, 'crickets', 6, (d, sr, ch) => {
    const crickets = ch === 0 ? [[4300, 0.62, 3, 0.0], [5150, 0.9, 4, 0.31]] : [[4700, 0.75, 3, 0.12], [3900, 1.4, 5, 0.5]];
    for (const [f, period, pulses, phase] of crickets) {
      const w = 2 * Math.PI * f / sr, amp = 0.16;
      for (let g = phase; g < 6 - 0.2; g += period * (0.9 + Math.random() * 0.2)) {
        for (let p = 0; p < pulses; p++) {
          const s0 = Math.floor((g + p * 0.034) * sr), len = Math.floor(0.018 * sr);
          for (let i = 0; i < len && s0 + i < d.length; i++) { const e = Math.sin(Math.PI * i / len); d[s0 + i] += Math.sin(w * i) * e * e * amp; }
        }
      }
    }
  }, 2);
}
function rainBuf(ctx) {
  return customBuf(ctx, 'rain', 4, (d, sr) => {
    let lp = 0;
    for (let i = 0; i < d.length; i++) { const w = Math.random() * 2 - 1; lp += (w - lp) * 0.35; d[i] = (w - lp * 0.5) * 0.07 + lp * 0.08; }
    const drops = 4 * 420;
    for (let k = 0; k < drops; k++) {
      const s0 = Math.floor(Math.random() * d.length), f = 1800 + Math.random() * 4200, w = 2 * Math.PI * f / sr;
      const len = Math.floor(sr * (0.004 + Math.random() * 0.01)), a = 0.05 + Math.random() * 0.16;
      for (let i = 0; i < len; i++) d[(s0 + i) % d.length] += Math.sin(w * i) * a * Math.exp(-6 * i / len);
    }
  }, 2);
}

// ---- helpers ----
function bed(ctx, out, kind, type, f, Q, vol, lfo) {
  const g = gain(ctx, vol, out), fl = filter(ctx, type, f, Q, g), n = noiseSrc(ctx, kind, fl, true);
  n.start(ctx.currentTime, Math.random() * 1.5);
  const nodes = [n];
  if (lfo) { const l = osc(ctx, 'sine', lfo[0]), lg = gain(ctx, lfo[1], g.gain); l.connect(lg); l.start(); nodes.push(l); }
  return { g, f: fl, nodes };
}
function loopBuf(ctx, out, buf, vol, rate = 1) {
  const g = gain(ctx, vol, out), s = ctx.createBufferSource(); s.buffer = buf; s.loop = true; s.playbackRate.value = rate; s.connect(g);
  s.start(ctx.currentTime, Math.random() * buf.duration * 0.9); return { g, nodes: [s] };
}
// Event scheduler: calls fn(t) at random intervals [a,b] seconds.
function every(a, b, fn, first) { return { a, b, fn, next: first ?? -1 }; }
function runEvents(evs, now, until) {
  for (const e of evs) {
    if (e.next < 0) e.next = now + rand(e.a * 0.3, e.b * 0.6);
    if (e.next < now - 0.5) e.next = now + rand(0.05, e.a);          // throttled: re-seed, no burst
    while (e.next < until) { try { e.fn(e.next); } catch (_) { } e.next += rand(e.a, e.b); }
  }
}
function panned(ctx, out, pan) {
  if (!ctx.createStereoPanner) return out;
  const p = ctx.createStereoPanner(); p.pan.value = pan; p.connect(out); return p;
}
// Gust automation for wind beds: random swells of gain + filter centre.
function gusts(ctx, w, base, f0, f1, depth = 0.6) {
  return every(1.6, 4.5, t => {
    const peak = base * (1 + depth * rand(0.2, 1)), fc = rand(f0, f1), d = rand(1.2, 3);
    w.g.gain.setTargetAtTime(peak, t, d * 0.35); w.g.gain.setTargetAtTime(base * rand(0.6, 1), t + d, d * 0.4);
    w.f.frequency.setTargetAtTime(fc, t, d * 0.4);
  });
}

// ---- birds & critters ----
function bird(ctx, out, t, kind) {
  const o = panned(ctx, out, rand(-0.8, 0.8)), v = rand(0.03, 0.06);
  if (kind === 0) {                       // warbler trill
    const base = rand(3200, 4200), n = 4 + ((Math.random() * 6) | 0);
    for (let i = 0; i < n; i++) tone(ctx, o, t + i * 0.055, { type: 'sine', f: base * rand(0.9, 1.1), f2: base * rand(1.15, 1.35), glide: 0.04, a: 0.004, d: 0.045, vol: v });
  } else if (kind === 1) {                // two-note call
    const f = rand(2400, 3000);
    tone(ctx, o, t, { type: 'sine', f: f * 1.2, f2: f, glide: 0.12, a: 0.01, d: 0.14, vol: v });
    tone(ctx, o, t + 0.22, { type: 'sine', f: f * 0.95, f2: f * 0.8, glide: 0.18, a: 0.01, d: 0.2, vol: v * 0.9 });
  } else {                                // rising chirps
    const f = rand(2800, 3600);
    for (let i = 0; i < 3; i++) tone(ctx, o, t + i * 0.13, { type: 'sine', f: f * 0.8, f2: f * 1.3, glide: 0.07, a: 0.005, d: 0.08, vol: v });
  }
}
function owl(ctx, out, t) {
  const o = panned(ctx, out, rand(-0.7, 0.7));
  const hoot = (tt, f, d) => tone(ctx, o, tt, { type: 'sine', f, f2: f * 0.92, glide: d, a: 0.05, dur: d * 0.6, d: 0.1, sus: 0.9, r: 0.15, vol: 0.05, vib: 4, vibRate: 7 });
  hoot(t, 390, 0.35); hoot(t + 0.55, 370, 0.2); hoot(t + 0.85, 380, 0.5);
}
function frog(ctx, out, t) {
  const o = panned(ctx, out, rand(-0.8, 0.8)), f = rand(160, 240), n = 2 + ((Math.random() * 3) | 0);
  for (let i = 0; i < n; i++) {
    const g = gain(ctx, 0, o), bp = filter(ctx, 'bandpass', f * 4, 4, g), s = osc(ctx, 'sawtooth', f, bp);
    const tt = t + i * 0.16; perc(g.gain, tt, 0.05, 0.01, 0.09); s.frequency.setValueAtTime(f, tt); s.frequency.linearRampToValueAtTime(f * 1.25, tt + 0.08);
    s.start(tt); s.stop(tt + 0.15);
  }
}
function drip(ctx, out, t, wet) {
  const o = panned(ctx, out, rand(-0.9, 0.9)), f = rand(900, 2400), v = rand(0.05, 0.12);
  tone(ctx, o, t, { type: 'sine', f, f2: f * rand(1.6, 2.2), glide: 0.03, a: 0.001, d: 0.07, vol: v });
  if (wet) tone(ctx, o, t + 0.003, { type: 'sine', f: f * 0.5, a: 0.001, d: 0.04, vol: v * 0.4 });
}
function chime(ctx, out, t) {
  const o = panned(ctx, out, rand(-0.5, 0.5)), sc = [79, 81, 84, 86, 88, 91];
  const n = 2 + ((Math.random() * 3) | 0);
  for (let i = 0; i < n; i++) bell(ctx, o, t + i * rand(0.15, 0.35), mtof(pick(sc)), 0.025, 1.8);
}

// ---- builders ----
const B = {
  village(ctx, out) {
    const a = bed(ctx, out, 'pink', 'lowpass', 520, 0.5, 0.1, [0.07, 0.05]);
    const b = bed(ctx, out, 'pink', 'bandpass', 3400, 0.8, 0.018, [0.13, 0.012]);
    return { nodes: [...a.nodes, ...b.nodes], evs: [every(2.5, 7, t => bird(ctx, out, t, (Math.random() * 3) | 0)), every(18, 40, t => chime(ctx, out, t))] };
  },
  forest(ctx, out) {
    const a = bed(ctx, out, 'pink', 'lowpass', 650, 0.5, 0.12);
    const b = bed(ctx, out, 'pink', 'bandpass', 3000, 0.9, 0.03);
    const creek = bed(ctx, out, 'white', 'bandpass', 1400, 0.6, 0.012, [0.3, 0.004]);
    const ev = [gusts(ctx, b, 0.03, 2500, 4200, 0.9), every(1.2, 4, t => bird(ctx, out, t, (Math.random() * 3) | 0)),
      every(20, 45, t => { const o = panned(ctx, out, rand(-0.8, 0.8)), n = 6 + ((Math.random() * 6) | 0); for (let i = 0; i < n; i++) burst(ctx, o, t + i * 0.055, { type: 'bandpass', f: 1300, Q: 6, d: 0.03, vol: 0.06 * (1 - i / n * 0.5) }); })];
    return { nodes: [...a.nodes, ...b.nodes, ...creek.nodes], evs: ev };
  },
  night(ctx, out) {
    const cr = loopBuf(ctx, out, cricketBuf(ctx), 0.22);
    const a = bed(ctx, out, 'pink', 'lowpass', 420, 0.5, 0.07, [0.05, 0.03]);
    return { nodes: [...cr.nodes, ...a.nodes], evs: [every(14, 32, t => owl(ctx, out, t)), every(5, 14, t => frog(ctx, out, t))] };
  },
  lava(ctx, out) {
    const r = bed(ctx, out, 'brown', 'lowpass', 140, 0.8, 0.22, [0.11, 0.07]);
    const roar = bed(ctx, out, 'pink', 'bandpass', 380, 0.6, 0.04, [0.07, 0.02]);
    const ev = [
      every(0.25, 1.1, t => { const o = panned(ctx, out, rand(-0.8, 0.8)), f = rand(70, 180); tone(ctx, o, t, { type: 'sine', f, f2: f * rand(1.8, 2.6), glide: 0.06, a: 0.004, d: 0.1, vol: rand(0.08, 0.2) }); }),
      every(3, 9, t => burst(ctx, panned(ctx, out, rand(-0.6, 0.6)), t, { kind: 'white', type: 'highpass', f: 3000, a: 0.15, d: 0.8, dur: 0.4, sus: 0.6, r: 0.6, vol: 0.035 })),
      every(0.6, 2, t => grains(ctx, panned(ctx, out, rand(-0.8, 0.8)), t, 5, 0.5, { fMin: 1500, fMax: 5000, Q: 2, vol: 0.05, dMin: 0.002, dMax: 0.008, curve: 1 })),
    ];
    return { nodes: [...r.nodes, ...roar.nodes], evs: ev };
  },
  wind(ctx, out) {
    const w = bed(ctx, out, 'pink', 'bandpass', 520, 1.6, 0.22);
    const hiss = bed(ctx, out, 'white', 'highpass', 4500, 0.5, 0.012, [0.17, 0.006]);
    return { nodes: [...w.nodes, ...hiss.nodes], evs: [gusts(ctx, w, 0.2, 320, 950, 0.9)] };
  },
  blizzard(ctx, out) {
    const w = bed(ctx, out, 'pink', 'bandpass', 700, 1.4, 0.3);
    const wh = bed(ctx, out, 'white', 'bandpass', 1400, 9, 0.05);
    const hiss = bed(ctx, out, 'white', 'highpass', 5000, 0.5, 0.03);
    return { nodes: [...w.nodes, ...wh.nodes, ...hiss.nodes], evs: [gusts(ctx, w, 0.28, 450, 1300, 1.0), gusts(ctx, wh, 0.04, 900, 2200, 1.2)] };
  },
  drips(ctx, out) {
    const room = bed(ctx, out, 'brown', 'lowpass', 200, 0.6, 0.14, [0.05, 0.05]);
    const ev = [every(0.35, 2.2, t => drip(ctx, out, t, true)),
      every(22, 45, t => burst(ctx, out, t, { kind: 'brown', type: 'lowpass', f: 160, a: 0.6, d: 1.6, dur: 1.0, sus: 0.8, r: 1.2, vol: 0.25 }))];
    return { nodes: room.nodes, evs: ev };
  },
  hum(ctx, out) {
    const g = gain(ctx, 0.03, out), lp = filter(ctx, 'lowpass', 600, 0.7, g), nodes = [];
    for (const [f, dt] of [[55, 0], [82.6, 4], [110.4, -3], [165.2, 6]]) { const o = osc(ctx, 'triangle', f, lp); o.detune.value = dt; o.start(); nodes.push(o); }
    const l = osc(ctx, 'sine', 0.09), lg = gain(ctx, 0.012, g.gain); l.connect(lg); l.start(); nodes.push(l);
    const sh = bed(ctx, out, 'white', 'bandpass', 6500, 5, 0.012, [0.2, 0.008]);
    const sc = [72, 74, 76, 78, 79, 83, 84, 86];
    return { nodes: [...nodes, ...sh.nodes], evs: [every(4, 10, t => bell(ctx, panned(ctx, out, rand(-0.8, 0.8)), t, mtof(pick(sc) + 12), 0.03, 3))] };
  },
  pulse(ctx, out) {
    const g = gain(ctx, 0.07, out), lp = filter(ctx, 'lowpass', 110, 1, g), o = osc(ctx, 'sawtooth', 41, lp); o.start();
    const air = bed(ctx, out, 'pink', 'bandpass', 300, 0.8, 0.05, [0.06, 0.03]);
    const beat = t => {
      tone(ctx, out, t, { type: 'sine', f: 58, f2: 36, glide: 0.12, a: 0.004, d: 0.2, vol: 0.2 });
      tone(ctx, out, t + 0.27, { type: 'sine', f: 50, f2: 33, glide: 0.12, a: 0.004, d: 0.18, vol: 0.14 });
    };
    const whisper = t => {
      const p = panned(ctx, out, rand(-0.9, 0.9)), gg = gain(ctx, 0, p), f1 = filter(ctx, 'bandpass', 900, 6, gg), n = noiseSrc(ctx, 'white', f1);
      f1.frequency.setValueAtTime(rand(600, 1000), t); f1.frequency.linearRampToValueAtTime(rand(1400, 2400), t + 0.6); f1.frequency.linearRampToValueAtTime(rand(500, 900), t + 1.4);
      gg.gain.setValueAtTime(0, t); gg.gain.linearRampToValueAtTime(0.05, t + 0.4); gg.gain.linearRampToValueAtTime(0, t + 1.5);
      n.start(t, rand(0, 0.4)); n.stop(t + 1.6);
    };
    return { nodes: [o, ...air.nodes], evs: [every(1.55, 1.75, beat), every(9, 18, whisper)] };
  },
  rain(ctx, out, opts = {}) {
    const r = loopBuf(ctx, out, rainBuf(ctx), opts.storm ? 0.55 : 0.4);
    const low = bed(ctx, out, 'pink', 'lowpass', 700, 0.5, opts.storm ? 0.16 : 0.1);
    const nodes = [...r.nodes, ...low.nodes], evs = [every(0.4, 1.4, t => drip(ctx, out, t, false))];
    if (opts.storm) {
      const w = bed(ctx, out, 'pink', 'bandpass', 600, 1.2, 0.1); nodes.push(...w.nodes);
      evs.push(gusts(ctx, w, 0.1, 400, 1000, 0.8), every(12, 28, t => SFX.thunder(ctx, panned(ctx, out, rand(-0.6, 0.6)), t, rand(0.8, 1.1), rand(0.6, 1))));
    }
    return { nodes, evs };
  },
};
B.storm = (ctx, out) => B.rain(ctx, out, { storm: true });
export const AMBIENCES = Object.keys(B);

// Create an ambience instance into `dest`; fades in over `fade` seconds.
export function createAmbience(ctx, dest, name, fade = 2, muffled = false, level = 1) {
  const build = B[name]; if (!build) return null;
  const out = gain(ctx, 0, dest);
  let input = out, lp = null;
  if (muffled) { lp = filter(ctx, 'lowpass', 650, 0.6, out); input = lp; }
  const inner = build(ctx, input);
  const t = ctx.currentTime;
  out.gain.setValueAtTime(0, t); out.gain.linearRampToValueAtTime(level * (muffled ? 0.55 : 1), t + fade);
  let stopAt = Infinity;
  return {
    name, out,
    tick(now, until) { if (now < stopAt) runEvents(inner.evs, now, Math.min(until, stopAt)); },
    stop(fadeOut = 1.5) {
      const t0 = ctx.currentTime; stopAt = t0 + fadeOut;
      out.gain.cancelScheduledValues(t0); out.gain.setValueAtTime(out.gain.value, t0); out.gain.linearRampToValueAtTime(0, t0 + fadeOut);
      for (const n of inner.nodes) try { n.stop(t0 + fadeOut + 0.1); } catch (_) { }
      setTimeout(() => { try { out.disconnect(); lp && lp.disconnect(); } catch (_) { } }, (fadeOut + 4) * 1000);
    },
  };
}
