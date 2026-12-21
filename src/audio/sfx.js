// Sound-effect recipes (all synthesized). Each recipe: (ctx, out, t, p, v) -> end time.
//   out: destination node (per-voice gain/pan chain), t: start time, p: pitch multiplier, v: volume multiplier.
// Names follow docs/CONTRACTS.md §8. UI_SFX go to the 'ui' bus, everything else to 'sfx'.
import { tone, burst, partials, bell, grains, gain, filter, osc, noiseSrc, startNoise, perc, sweep, shaper, rand, pick, mtof } from './synth.js';

export const UI_SFX = new Set(['ui_click', 'ui_hover', 'ui_open', 'ui_close', 'ui_error', 'ui_tab', 'ui_confirm', 'save']);
// Rough priority (higher survives voice stealing).
export const PRIORITY = {
  discover_rare: 9, discover_epic: 9, discover_legendary: 10, discover_mythic: 10, level_up: 9, quest_done: 8, upgrade: 8,
  boss_roar: 8, blast: 7, hurt: 7, rock_break: 6, ore_break_rare: 7, coin: 5, sell: 6, buy: 6, save: 6,
  step_grass: 1, step_dirt: 1, step_stone: 1, step_sand: 1, step_snow: 1, step_wood: 1, step_water: 1, ui_hover: 1,
};

// Mix trim per sound (applied by the engine on top of call volume) so frequent sounds sit right.
export const LEVEL = {
  rock_break: 0.75, ore_break_rare: 0.7, blast: 0.8, boss_roar: 0.85, slime: 0.5, lift: 0.6, growl: 0.75,
  step_grass: 2.2, step_sand: 2, step_snow: 2.2, step_water: 1.6, whoosh: 2.5, dodge: 2.4, cluck: 2, meow: 1.5, bat: 1.6,
  pickup: 1.3, ui_hover: 1.2, plant: 1.5,
};

// ---------- shared layers ----------
function thump(ctx, out, t, f, vol, d = 0.12, f2) {
  return tone(ctx, out, t, { type: 'sine', f, f2: f2 || f * 0.45, glide: d * 0.8, a: 0.002, d, vol });
}
function chipTicks(ctx, out, t, n, span, vol, fMin = 2500, fMax = 7000) {
  return grains(ctx, out, t, n, span, { fMin, fMax, Q: 4, vol, dMin: 0.004, dMax: 0.018, curve: 1.3 });
}
function sparkle(ctx, out, t, p, vol = 0.08, n = 5, base = 84) {
  const sc = [0, 4, 7, 11, 12, 16, 19, 23, 24]; let end = t;
  for (let i = 0; i < n; i++) end = Math.max(end, tone(ctx, out, t + i * rand(0.035, 0.06), { type: 'sine', f: mtof(base + pick(sc)) * p, a: 0.002, d: rand(0.15, 0.35), vol: vol * rand(0.5, 1) }));
  return end;
}
function creak(ctx, out, t, f, dur, vol) {
  // friction creak: sawtooth with wobbling pitch through a resonant band
  const g = gain(ctx, 0, out), bp = filter(ctx, 'bandpass', f * 3, 6, g);
  const s = osc(ctx, 'sawtooth', f, bp);
  s.frequency.setValueAtTime(f, t);
  for (let i = 1; i <= 6; i++) s.frequency.linearRampToValueAtTime(f * rand(0.8, 1.25), t + dur * i / 6);
  const lfo = osc(ctx, 'square', rand(28, 40)), lg = gain(ctx, vol * 0.5, g.gain); lfo.connect(lg);
  g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(vol * 0.5, t + dur * 0.2); g.gain.linearRampToValueAtTime(vol * 0.4, t + dur * 0.8); g.gain.linearRampToValueAtTime(0, t + dur);
  s.start(t); s.stop(t + dur + 0.05); lfo.start(t); lfo.stop(t + dur + 0.05);
  return t + dur;
}
function woodKnock(ctx, out, t, f, vol) {
  tone(ctx, out, t, { type: 'sine', f, f2: f * 0.85, glide: 0.06, d: 0.09, vol });
  burst(ctx, out, t, { type: 'bandpass', f: f * 3.2, Q: 7, d: 0.05, vol: vol * 0.8 });
  return t + 0.12;
}
function metalClang(ctx, out, t, f, vol, decay = 0.9) {
  burst(ctx, out, t, { type: 'highpass', f: 2500, Q: 0.7, d: 0.02, vol: vol * 0.9 });
  return partials(ctx, out, t, f, [1, 2.32, 2.76, 4.11, 5.43, 6.8], [1, .7, .55, .4, .3, .2], [decay, decay * .8, decay * .6, decay * .4, decay * .3, decay * .2], vol * 0.5);
}
function coinClink(ctx, out, t, p, vol) {
  const f = rand(2350, 2700) * p;
  partials(ctx, out, t, f, [1, 1.51, 2.27, 2.98], [1, .6, .4, .25], [0.35, 0.25, 0.18, 0.12], vol * 0.5);
  burst(ctx, out, t, { type: 'highpass', f: 6000, d: 0.012, vol: vol * 0.5 });
  return t + 0.5;
}
function rustle(ctx, out, t, dur, vol, f = 3500) {
  return burst(ctx, out, t, { kind: 'pink', type: 'bandpass', f, Q: 0.9, a: dur * 0.3, d: dur * 0.5, dur: dur * 0.4, sus: 0.6, r: dur * 0.4, vol });
}
function whooshCore(ctx, out, t, p, vol, dur = 0.22, f1 = 400, f2 = 2400) {
  const g = gain(ctx, 0, out), f = filter(ctx, 'bandpass', f1 * p, 1.4, g);
  f.frequency.setValueAtTime(f1 * p, t); f.frequency.exponentialRampToValueAtTime(f2 * p, t + dur * 0.55); f.frequency.exponentialRampToValueAtTime(f1 * 1.4 * p, t + dur);
  g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(vol, t + dur * 0.45); g.gain.linearRampToValueAtTime(0, t + dur);
  const n = noiseSrc(ctx, 'pink', f); startNoise(n, t, dur + 0.05);
  return t + dur;
}
function bubble(ctx, out, t, f, vol) {
  return tone(ctx, out, t, { type: 'sine', f, f2: f * rand(1.6, 2.4), glide: 0.05, a: 0.003, d: 0.06, vol });
}
function voiceFormant(ctx, out, t, o) {
  // vocal-ish: saw source through two formant band-passes, pitch contour points [[dt, f]...]
  const g = gain(ctx, 0, out), src = osc(ctx, 'sawtooth', o.pts[0][1]);
  const f1 = filter(ctx, 'bandpass', o.f1[0], o.q || 5, g), f2 = filter(ctx, 'bandpass', o.f2[0], o.q || 5, g);
  const f2g = gain(ctx, 0.6); src.connect(f1); src.connect(f2g); f2g.connect(f2);
  const dur = o.pts[o.pts.length - 1][0];
  src.frequency.setValueAtTime(o.pts[0][1], t);
  for (let i = 1; i < o.pts.length; i++) src.frequency.linearRampToValueAtTime(o.pts[i][1], t + o.pts[i][0]);
  f1.frequency.setValueAtTime(o.f1[0], t); f1.frequency.linearRampToValueAtTime(o.f1[1], t + dur);
  f2.frequency.setValueAtTime(o.f2[0], t); f2.frequency.linearRampToValueAtTime(o.f2[1], t + dur);
  g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(o.vol, t + (o.a || 0.03)); g.gain.setValueAtTime(o.vol, t + dur * 0.7); g.gain.linearRampToValueAtTime(0, t + dur);
  if (o.vib) { const l = osc(ctx, 'sine', o.vibRate || 6), lg = gain(ctx, o.vib, src.frequency); l.connect(lg); l.start(t); l.stop(t + dur + 0.05); }
  src.start(t); src.stop(t + dur + 0.05);
  return t + dur;
}
function chord(ctx, out, t, notes, vol, dec = 1.2, p = 1) { let e = t; for (const m of notes) e = Math.max(e, bell(ctx, out, t, mtof(m) * p, vol, dec)); return e; }
function arpeggio(ctx, out, t, notes, step, vol, dec, p = 1, kind = 'bell') {
  let e = t;
  notes.forEach((m, i) => {
    const tt = t + i * step;
    if (kind === 'bell') e = Math.max(e, bell(ctx, out, tt, mtof(m) * p, vol, dec));
    else e = Math.max(e, tone(ctx, out, tt, { type: kind, f: mtof(m) * p, a: 0.004, d: dec, vol, lp: 4000 }));
  });
  return e;
}
function padSwell(ctx, out, t, notes, dur, vol, lp = 1800, p = 1) {
  const g = gain(ctx, 0, out), f = filter(ctx, 'lowpass', lp, 0.6, g);
  g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(vol, t + dur * 0.35); g.gain.setTargetAtTime(0, t + dur * 0.55, dur * 0.2);
  for (const m of notes) for (const dt of [-7, 7]) { const o = osc(ctx, 'sawtooth', mtof(m) * p, f); o.detune.value = dt; o.start(t); o.stop(t + dur * 1.3); }
  return t + dur * 1.2;
}
function step(ctx, out, t, p, v, o) {
  // generic footstep: heel + toe micro bursts
  const e = burst(ctx, out, t, { kind: o.kind || 'white', type: o.type || 'bandpass', f: o.f * p * rand(0.85, 1.15), Q: o.Q ?? 1.2, a: o.a ?? 0.002, d: o.d, vol: o.vol * v });
  burst(ctx, out, t + rand(0.018, 0.03), { kind: o.kind || 'white', type: o.type || 'bandpass', f: o.f * 1.3 * p * rand(0.85, 1.15), Q: o.Q ?? 1.2, d: o.d * 0.7, vol: o.vol * 0.55 * v });
  if (o.low) thump(ctx, out, t, o.low * p, o.lowVol * v, 0.05);
  return e + 0.04;
}

// ---------- recipes ----------
export const SFX = {
  // ----- mining -----
  pick_stone(ctx, o, t, p, v) {
    burst(ctx, o, t, { type: 'highpass', f: 3000, d: 0.012, vol: 0.5 * v });
    burst(ctx, o, t, { type: 'bandpass', f: rand(1300, 1900) * p, Q: 1.6, d: 0.09, vol: 0.55 * v });
    thump(ctx, o, t, 150 * p, 0.45 * v, 0.07);
    partials(ctx, o, t, rand(820, 980) * p, [1, 1.7, 2.9], [1, .6, .3], [0.06, 0.05, 0.03], 0.18 * v);
    return chipTicks(ctx, o, t + 0.01, 5, 0.11, 0.12 * v);
  },
  pick_metal(ctx, o, t, p, v) {
    burst(ctx, o, t, { type: 'highpass', f: 3500, d: 0.01, vol: 0.5 * v });
    burst(ctx, o, t, { type: 'bandpass', f: 1600 * p, Q: 1.4, d: 0.07, vol: 0.4 * v });
    thump(ctx, o, t, 170 * p, 0.35 * v, 0.06);
    const f = rand(1500, 1750) * p;
    partials(ctx, o, t, f, [1, 2.76, 5.4, 8.93], [1, .55, .3, .15], [0.42, 0.28, 0.16, 0.09], 0.22 * v);
    partials(ctx, o, t, f * 1.013, [1, 2.76], [.6, .3], [0.38, 0.2], 0.12 * v);   // slow beating ring
    return chipTicks(ctx, o, t + 0.01, 3, 0.09, 0.1 * v);
  },
  pick_gem(ctx, o, t, p, v) {
    burst(ctx, o, t, { type: 'highpass', f: 4000, d: 0.01, vol: 0.4 * v });
    burst(ctx, o, t, { type: 'bandpass', f: 2200 * p, Q: 1.5, d: 0.06, vol: 0.3 * v });
    thump(ctx, o, t, 190 * p, 0.25 * v, 0.05);
    const base = pick([88, 91, 93, 95, 96]);
    partials(ctx, o, t, mtof(base) * p, [1, 2.0, 3.01, 4.17], [1, .35, .2, .1], [0.7, 0.4, 0.25, 0.15], 0.13 * v, 'sine');
    tone(ctx, o, t + 0.05, { type: 'sine', f: mtof(base + 7) * p, a: 0.002, d: 0.45, vol: 0.06 * v });
    return chipTicks(ctx, o, t + 0.01, 4, 0.12, 0.08 * v, 5000, 9000);
  },
  rock_break(ctx, o, t, p, v) {
    // crack transient, crunchy body with falling filter, sub thump, debris and gravel tail
    burst(ctx, o, t, { type: 'highpass', f: 2500, d: 0.02, vol: 0.6 * v });
    burst(ctx, o, t, { type: 'lowpass', f: 3500 * p, f2: 260 * p, glide: 0.35, Q: 1.5, a: 0.002, d: 0.38, vol: 0.75 * v });
    thump(ctx, o, t, 95 * p, 0.8 * v, 0.22, 38 * p);
    burst(ctx, o, t + 0.04, { kind: 'brown', type: 'lowpass', f: 700 * p, Q: 0.7, a: 0.02, d: 0.55, vol: 0.55 * v });
    grains(ctx, o, t + 0.02, 12, 0.45, { fMin: 900, fMax: 4500, Q: 5, vol: 0.22 * v, dMin: 0.008, dMax: 0.04, curve: 1.8 });
    return t + 0.75;
  },
  ore_break_rare(ctx, o, t, p, v) {
    SFX.rock_break(ctx, o, t, p, v * 0.9);
    const root = pick([79, 81, 84]);
    arpeggio(ctx, o, t + 0.08, [root, root + 4, root + 7, root + 12, root + 16], 0.055, 0.09 * v, 1.0, p);
    burst(ctx, o, t + 0.1, { type: 'highpass', f: 7000, a: 0.05, d: 0.6, vol: 0.06 * v });
    return t + 1.3;
  },
  blast(ctx, o, t, p, v) {
    const sat = shaper(ctx, 3), g = gain(ctx, 0.9 * v, o); sat.connect(g);
    tone(ctx, sat, t, { type: 'sine', f: 75 * p, f2: 28 * p, glide: 0.6, a: 0.003, d: 0.9, vol: 0.9 });
    burst(ctx, sat, t, { type: 'lowpass', f: 4000 * p, f2: 180, glide: 0.8, Q: 0.8, a: 0.003, d: 1.1, vol: 0.8 });
    burst(ctx, o, t, { kind: 'brown', type: 'lowpass', f: 400, a: 0.01, d: 1.6, vol: 0.6 * v });
    grains(ctx, o, t + 0.05, 18, 0.9, { fMin: 700, fMax: 5000, Q: 4, vol: 0.2 * v, dMin: 0.01, dMax: 0.05, curve: 1.5 });
    return t + 1.8;
  },
  // ----- items / economy -----
  pickup(ctx, o, t, p, v) {
    tone(ctx, o, t, { type: 'triangle', f: 880 * p, f2: 1320 * p, glide: 0.05, a: 0.002, d: 0.09, vol: 0.18 * v });
    tone(ctx, o, t + 0.045, { type: 'sine', f: 1760 * p, a: 0.002, d: 0.14, vol: 0.12 * v });
    burst(ctx, o, t, { type: 'bandpass', f: 4000, Q: 2, d: 0.02, vol: 0.08 * v });
    return t + 0.25;
  },
  pickup_rare(ctx, o, t, p, v) {
    SFX.pickup(ctx, o, t, p, v * 0.8);
    sparkle(ctx, o, t + 0.04, p, 0.08 * v, 4, 86);
    return t + 0.5;
  },
  coin(ctx, o, t, p, v) {
    tone(ctx, o, t, { type: 'square', f: 1975 * p, a: 0.001, d: 0.06, vol: 0.05 * v, lp: 5000 });
    tone(ctx, o, t + 0.06, { type: 'square', f: 2637 * p, a: 0.001, d: 0.25, vol: 0.05 * v, lp: 6000 });
    coinClink(ctx, o, t, p, 0.4 * v);
    return t + 0.5;
  },
  sell(ctx, o, t, p, v) {
    for (let i = 0; i < 5; i++) coinClink(ctx, o, t + i * rand(0.04, 0.07), p * rand(0.92, 1.1), (0.32 - i * 0.04) * v);
    woodKnock(ctx, o, t + 0.3, 210 * p, 0.25 * v);
    tone(ctx, o, t + 0.32, { type: 'sine', f: 2093 * p, a: 0.002, d: 0.5, vol: 0.08 * v });
    tone(ctx, o, t + 0.40, { type: 'sine', f: 2637 * p, a: 0.002, d: 0.6, vol: 0.08 * v });
    return t + 1;
  },
  buy(ctx, o, t, p, v) {
    rustle(ctx, o, t, 0.16, 0.18 * v, 2500);
    coinClink(ctx, o, t + 0.1, p, 0.35 * v);
    tone(ctx, o, t + 0.15, { type: 'triangle', f: 1046 * p, f2: 1568 * p, glide: 0.05, d: 0.18, vol: 0.1 * v });
    return t + 0.6;
  },
  upgrade(ctx, o, t, p, v) {
    whooshCore(ctx, o, t, p, 0.18 * v, 0.5, 600, 6000);
    arpeggio(ctx, o, t + 0.05, [72, 76, 79, 84, 88], 0.06, 0.1 * v, 1.0, p);
    chord(ctx, o, t + 0.38, [84, 88, 91, 96], 0.07 * v, 1.6, p);
    burst(ctx, o, t + 0.35, { type: 'highpass', f: 8000, a: 0.02, d: 0.9, vol: 0.05 * v });
    return t + 2;
  },
  anvil(ctx, o, t, p, v) {
    thump(ctx, o, t, 120 * p, 0.4 * v, 0.1);
    metalClang(ctx, o, t, rand(560, 640) * p, 0.55 * v, 1.1);
    return t + 1.5;
  },
  craft(ctx, o, t, p, v) {
    woodKnock(ctx, o, t, 260 * p, 0.3 * v);
    metalClang(ctx, o, t + 0.13, 1300 * p, 0.18 * v, 0.25);
    woodKnock(ctx, o, t + 0.26, 300 * p, 0.25 * v);
    sparkle(ctx, o, t + 0.36, p, 0.06 * v, 3, 84);
    return t + 0.8;
  },
  furnace(ctx, o, t, p, v) {
    burst(ctx, o, t, { kind: 'pink', type: 'lowpass', f: 200, f2: 2200, glide: 0.35, a: 0.2, d: 0.6, dur: 0.4, sus: 0.7, r: 0.6, vol: 0.4 * v });
    burst(ctx, o, t, { kind: 'brown', type: 'lowpass', f: 180, a: 0.15, d: 0.8, dur: 0.6, sus: 0.8, r: 0.5, vol: 0.5 * v });
    grains(ctx, o, t + 0.15, 14, 1.0, { fMin: 1500, fMax: 6000, Q: 2, vol: 0.12 * v, dMin: 0.003, dMax: 0.012, curve: 1 });
    return t + 1.4;
  },
  chest_open(ctx, o, t, p, v) {
    woodKnock(ctx, o, t, 900 * p, 0.2 * v);                    // latch
    creak(ctx, o, t + 0.05, 140 * p, 0.32, 0.18 * v);
    woodKnock(ctx, o, t + 0.38, 170 * p, 0.3 * v);
    sparkle(ctx, o, t + 0.36, p, 0.07 * v, 5, 84);
    return t + 0.9;
  },
  // ----- UI (soft, pleasant, short) -----
  ui_click(ctx, o, t, p, v) {
    tone(ctx, o, t, { type: 'sine', f: 1180 * p, f2: 980 * p, glide: 0.03, a: 0.001, d: 0.045, vol: 0.2 * v });
    tone(ctx, o, t, { type: 'triangle', f: 2360 * p, a: 0.001, d: 0.02, vol: 0.05 * v });
    burst(ctx, o, t, { type: 'bandpass', f: 3000 * p, Q: 3, d: 0.008, vol: 0.06 * v });
    return t + 0.08;
  },
  ui_hover(ctx, o, t, p, v) {
    tone(ctx, o, t, { type: 'sine', f: 2100 * p, a: 0.001, d: 0.03, vol: 0.06 * v });
    return t + 0.05;
  },
  ui_tab(ctx, o, t, p, v) {
    burst(ctx, o, t, { type: 'bandpass', f: 3200 * p, Q: 1.5, a: 0.004, d: 0.04, vol: 0.12 * v });
    tone(ctx, o, t + 0.01, { type: 'sine', f: 1500 * p, a: 0.002, d: 0.05, vol: 0.09 * v });
    return t + 0.08;
  },
  ui_open(ctx, o, t, p, v) {
    whooshCore(ctx, o, t, p, 0.07 * v, 0.16, 900, 3800);
    tone(ctx, o, t, { type: 'sine', f: 660 * p, a: 0.003, d: 0.08, vol: 0.12 * v });
    tone(ctx, o, t + 0.06, { type: 'sine', f: 990 * p, a: 0.003, d: 0.14, vol: 0.12 * v });
    return t + 0.25;
  },
  ui_close(ctx, o, t, p, v) {
    whooshCore(ctx, o, t, p, 0.06 * v, 0.14, 3000, 900);
    tone(ctx, o, t, { type: 'sine', f: 880 * p, a: 0.003, d: 0.07, vol: 0.11 * v });
    tone(ctx, o, t + 0.055, { type: 'sine', f: 587 * p, a: 0.003, d: 0.12, vol: 0.11 * v });
    return t + 0.22;
  },
  ui_error(ctx, o, t, p, v) {
    tone(ctx, o, t, { type: 'triangle', f: 247 * p, a: 0.004, d: 0.09, vol: 0.2 * v, lp: 1400 });
    tone(ctx, o, t + 0.1, { type: 'triangle', f: 208 * p, a: 0.004, d: 0.14, vol: 0.2 * v, lp: 1200 });
    return t + 0.3;
  },
  ui_confirm(ctx, o, t, p, v) {
    tone(ctx, o, t, { type: 'triangle', f: mtof(76) * p, a: 0.003, d: 0.12, vol: 0.12 * v });
    tone(ctx, o, t + 0.07, { type: 'triangle', f: mtof(83) * p, a: 0.003, d: 0.25, vol: 0.12 * v });
    bell(ctx, o, t + 0.07, mtof(95) * p, 0.03 * v, 0.6);
    return whooshCore(ctx, o, t + 0.05, p, 0.05 * v, 0.3, 1200, 5000);
  },
  save(ctx, o, t, p, v) {
    bell(ctx, o, t, mtof(84) * p, 0.07 * v, 0.9);
    bell(ctx, o, t + 0.12, mtof(91) * p, 0.07 * v, 1.2);
    padSwell(ctx, o, t, [60, 67, 72], 0.8, 0.03 * v, 1400, p);
    return t + 1.3;
  },
  // ----- progression / stingers-as-sfx -----
  quest_done(ctx, o, t, p, v) {
    arpeggio(ctx, o, t, [72, 76, 79], 0.09, 0.11 * v, 0.5, p, 'triangle');
    chord(ctx, o, t + 0.27, [84, 88, 91], 0.07 * v, 1.4, p);
    tone(ctx, o, t + 0.27, { type: 'triangle', f: mtof(60) * p, a: 0.01, d: 0.8, vol: 0.12 * v });
    sparkle(ctx, o, t + 0.3, p, 0.05 * v, 5, 88);
    return t + 1.7;
  },
  level_up(ctx, o, t, p, v) {
    arpeggio(ctx, o, t, [67, 71, 74, 79, 83, 86], 0.055, 0.1 * v, 0.4, p, 'triangle');
    chord(ctx, o, t + 0.34, [79, 83, 86, 91], 0.08 * v, 1.6, p);
    padSwell(ctx, o, t + 0.3, [55, 62, 67, 71], 1.4, 0.05 * v, 2200, p);
    burst(ctx, o, t + 0.32, { type: 'highpass', f: 7000, a: 0.03, d: 0.8, vol: 0.05 * v });
    return t + 2;
  },
  discover_rare(ctx, o, t, p, v) {           // bright, short: blue sparkle
    arpeggio(ctx, o, t, [79, 83, 86, 91], 0.07, 0.12 * v, 1.0, p);
    sparkle(ctx, o, t + 0.25, p, 0.05 * v, 6, 91);
    return t + 1.5;
  },
  discover_epic(ctx, o, t, p, v) {           // lydian lift, pad swell
    arpeggio(ctx, o, t, [72, 76, 78, 83, 88], 0.08, 0.12 * v, 1.2, p);
    padSwell(ctx, o, t + 0.1, [60, 66, 71, 76], 1.8, 0.06 * v, 2400, p);
    sparkle(ctx, o, t + 0.4, p, 0.05 * v, 8, 90);
    thump(ctx, o, t, 70, 0.3 * v, 0.4, 40);
    return t + 2.4;
  },
  discover_legendary(ctx, o, t, p, v) {      // golden fanfare with timpani
    thump(ctx, o, t, 82, 0.6 * v, 0.7, 55); burst(ctx, o, t, { kind: 'brown', type: 'lowpass', f: 300, d: 0.6, vol: 0.4 * v });
    const brass = (tt, notes, dur) => {
      for (const m of notes) for (const dt of [-6, 5]) {
        const g = gain(ctx, 0, o), f = filter(ctx, 'lowpass', 400, 2, g); const s = osc(ctx, 'sawtooth', mtof(m) * p, f); s.detune.value = dt;
        sweep(f.frequency, tt, 500, 3200, 0.12); f.frequency.setTargetAtTime(1500, tt + 0.15, 0.3);
        g.gain.setValueAtTime(0, tt); g.gain.linearRampToValueAtTime(0.045 * v, tt + 0.05); g.gain.setTargetAtTime(0.03 * v, tt + 0.1, 0.2); g.gain.setTargetAtTime(0, tt + dur, 0.15);
        s.start(tt); s.stop(tt + dur + 0.8);
      }
    };
    brass(t, [60, 67, 72], 0.22); brass(t + 0.26, [62, 69, 74], 0.14); brass(t + 0.42, [64, 67, 72, 76], 1.3);
    arpeggio(ctx, o, t + 0.45, [84, 88, 91, 96, 100], 0.06, 0.08 * v, 1.4, p);
    thump(ctx, o, t + 0.42, 98, 0.5 * v, 0.6, 60);
    sparkle(ctx, o, t + 0.7, p, 0.05 * v, 10, 93);
    return t + 3;
  },
  discover_mythic(ctx, o, t, p, v) {         // grand: boom, choir swell, two-octave bell glissando, shimmering chord
    const sat = shaper(ctx, 2), sg = gain(ctx, 0.8 * v, o); sat.connect(sg);
    tone(ctx, sat, t, { type: 'sine', f: 55, f2: 30, glide: 1.2, a: 0.004, d: 1.6, vol: 0.8 });
    burst(ctx, o, t, { kind: 'brown', type: 'lowpass', f: 500, a: 0.01, d: 1.5, vol: 0.5 * v });
    const notes = [57, 64, 69, 72, 76];
    for (const m of notes) voiceFormant(ctx, o, t + 0.1, { pts: [[0, mtof(m)], [3.2, mtof(m)]], f1: [600, 800], f2: [1000, 1250], q: 4, vol: 0.05 * v, a: 1.0, vib: 3, vibRate: 5 });
    const gl = [69, 71, 72, 74, 76, 79, 81, 83, 84, 86, 88, 91, 93];
    arpeggio(ctx, o, t + 0.35, gl, 0.045, 0.06 * v, 1.0, p);
    chord(ctx, o, t + 0.95, [81, 84, 88, 93, 96], 0.06 * v, 3, p);
    burst(ctx, o, t + 0.9, { type: 'highpass', f: 7500, a: 0.3, d: 2.4, vol: 0.06 * v });
    sparkle(ctx, o, t + 1.1, p, 0.04 * v, 12, 95);
    return t + 4.2;
  },
  // ----- movement / footsteps -----
  step_grass(ctx, o, t, p, v) { return step(ctx, o, t, p, v, { kind: 'pink', type: 'highpass', f: 2600, Q: 0.8, d: 0.06, vol: 0.32, a: 0.008 }); },
  step_dirt(ctx, o, t, p, v) { return step(ctx, o, t, p, v, { kind: 'pink', type: 'lowpass', f: 900, Q: 0.8, d: 0.06, vol: 0.5, low: 110, lowVol: 0.25 }); },
  step_stone(ctx, o, t, p, v) { return step(ctx, o, t, p, v, { type: 'bandpass', f: 1700, Q: 2.2, d: 0.035, vol: 0.45, low: 160, lowVol: 0.22 }); },
  step_sand(ctx, o, t, p, v) { return step(ctx, o, t, p, v, { kind: 'pink', type: 'bandpass', f: 2000, Q: 0.6, a: 0.02, d: 0.1, vol: 0.32 }); },
  step_snow(ctx, o, t, p, v) {
    step(ctx, o, t, p, v, { kind: 'pink', type: 'bandpass', f: 1400, Q: 1, a: 0.01, d: 0.09, vol: 0.32 });
    return grains(ctx, o, t, 5, 0.08, { fMin: 1800, fMax: 4200, Q: 3, vol: 0.12 * v, dMin: 0.004, dMax: 0.01, curve: 1 });
  },
  step_wood(ctx, o, t, p, v) {
    woodKnock(ctx, o, t, rand(170, 210) * p, 0.28 * v);
    return burst(ctx, o, t + 0.02, { type: 'bandpass', f: 900 * p, Q: 4, d: 0.04, vol: 0.12 * v });
  },
  step_water(ctx, o, t, p, v) {
    burst(ctx, o, t, { kind: 'pink', type: 'bandpass', f: 1300 * p, Q: 1.2, a: 0.006, d: 0.12, vol: 0.4 * v });
    bubble(ctx, o, t + rand(0.02, 0.05), rand(500, 900) * p, 0.08 * v);
    return t + 0.2;
  },
  dodge(ctx, o, t, p, v) {
    whooshCore(ctx, o, t, p, 0.3 * v, 0.24, 500, 2200);
    rustle(ctx, o, t, 0.12, 0.1 * v, 3000);
    return burst(ctx, o, t + 0.2, { kind: 'pink', type: 'lowpass', f: 900, d: 0.06, vol: 0.18 * v });
  },
  whoosh(ctx, o, t, p, v) { return whooshCore(ctx, o, t, p * rand(0.9, 1.1), 0.32 * v, 0.2, 380, 2600); },
  door(ctx, o, t, p, v) {
    creak(ctx, o, t, 120 * p, 0.38, 0.14 * v);
    woodKnock(ctx, o, t + 0.36, 110 * p, 0.35 * v);
    return burst(ctx, o, t + 0.36, { kind: 'brown', type: 'lowpass', f: 300, d: 0.15, vol: 0.3 * v });
  },
  ladder(ctx, o, t, p, v) {
    for (let i = 0; i < 4; i++) woodKnock(ctx, o, t + i * 0.13, rand(220, 280) * p, (0.25 - i * 0.03) * v);
    return t + 0.65;
  },
  lift(ctx, o, t, p, v) {
    const g = gain(ctx, 0, o), f = filter(ctx, 'lowpass', 300, 2, g), s = osc(ctx, 'sawtooth', 48 * p, f);
    s.frequency.setValueAtTime(48 * p, t); s.frequency.linearRampToValueAtTime(64 * p, t + 0.6); s.frequency.linearRampToValueAtTime(52 * p, t + 1.2);
    g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(0.35 * v, t + 0.2); g.gain.setValueAtTime(0.35 * v, t + 1.0); g.gain.linearRampToValueAtTime(0, t + 1.25);
    s.start(t); s.stop(t + 1.3);
    for (let i = 0; i < 14; i++) metalClang(ctx, o, t + 0.1 + i * 0.075 + rand(0, 0.02), rand(1800, 2600) * p, 0.06 * v, 0.06);
    metalClang(ctx, o, t + 1.22, 420 * p, 0.3 * v, 0.5);
    return thump(ctx, o, t + 1.22, 90, 0.4 * v, 0.15) + 0.4;
  },
  // ----- farming / life -----
  splash(ctx, o, t, p, v) {
    burst(ctx, o, t, { kind: 'white', type: 'bandpass', f: 1100 * p, f2: 2600 * p, glide: 0.1, Q: 0.8, a: 0.004, d: 0.25, vol: 0.4 * v });
    burst(ctx, o, t, { kind: 'pink', type: 'lowpass', f: 600, d: 0.12, vol: 0.3 * v });
    for (let i = 0; i < 5; i++) bubble(ctx, o, t + 0.04 + rand(0, 0.25), rand(450, 1300) * p, 0.07 * v);
    return t + 0.45;
  },
  water_can(ctx, o, t, p, v) {
    const g = gain(ctx, 0, o), f = filter(ctx, 'bandpass', 2600 * p, 1.2, g), lfo = osc(ctx, 'sine', 11), lg = gain(ctx, 0.08 * v, g.gain);
    lfo.connect(lg); g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(0.22 * v, t + 0.08); g.gain.setValueAtTime(0.2 * v, t + 0.5); g.gain.linearRampToValueAtTime(0, t + 0.7);
    const n = noiseSrc(ctx, 'white', f); startNoise(n, t, 0.75); lfo.start(t); lfo.stop(t + 0.75);
    for (let i = 0; i < 6; i++) bubble(ctx, o, t + 0.1 + rand(0, 0.55), rand(900, 2000) * p, 0.04 * v);
    return t + 0.8;
  },
  till(ctx, o, t, p, v) {
    thump(ctx, o, t, 120 * p, 0.45 * v, 0.1);
    burst(ctx, o, t, { kind: 'pink', type: 'lowpass', f: 1200 * p, f2: 400, glide: 0.15, d: 0.18, vol: 0.5 * v });
    return grains(ctx, o, t + 0.02, 7, 0.2, { fMin: 1000, fMax: 3000, Q: 2, vol: 0.12 * v, dMin: 0.006, dMax: 0.02 });
  },
  plant(ctx, o, t, p, v) {
    burst(ctx, o, t, { kind: 'pink', type: 'lowpass', f: 800, d: 0.08, vol: 0.3 * v });
    rustle(ctx, o, t + 0.05, 0.12, 0.08 * v, 4000);
    tone(ctx, o, t + 0.1, { type: 'triangle', f: mtof(84) * p, a: 0.003, d: 0.25, vol: 0.08 * v });
    return tone(ctx, o, t + 0.17, { type: 'sine', f: mtof(91) * p, a: 0.003, d: 0.35, vol: 0.06 * v });
  },
  harvest(ctx, o, t, p, v) {
    rustle(ctx, o, t, 0.16, 0.18 * v, 3200);
    tone(ctx, o, t + 0.08, { type: 'sine', f: 300 * p, f2: 900 * p, glide: 0.05, a: 0.002, d: 0.08, vol: 0.25 * v });   // pop
    tone(ctx, o, t + 0.14, { type: 'triangle', f: mtof(79) * p, a: 0.003, d: 0.2, vol: 0.09 * v });
    return tone(ctx, o, t + 0.2, { type: 'triangle', f: mtof(86) * p, a: 0.003, d: 0.3, vol: 0.08 * v });
  },
  eat(ctx, o, t, p, v) {
    for (let i = 0; i < 3; i++) {
      const tt = t + i * 0.17;
      burst(ctx, o, tt, { type: 'bandpass', f: rand(1800, 3000) * p, Q: 1.2, d: 0.05, vol: 0.3 * v });
      grains(ctx, o, tt, 4, 0.05, { fMin: 2000, fMax: 5000, Q: 3, vol: 0.12 * v, dMax: 0.012 });
    }
    return tone(ctx, o, t + 0.6, { type: 'sine', f: 420 * p, f2: 180 * p, glide: 0.1, a: 0.01, d: 0.12, vol: 0.22 * v });
  },
  sleep(ctx, o, t, p, v) {
    [84, 79, 76, 72, 67].forEach((m, i) => bell(ctx, o, t + i * 0.28, mtof(m) * p, 0.06 * v, 1.4));
    padSwell(ctx, o, t, [55, 64, 67, 72], 2.2, 0.04 * v, 1100, p);
    return t + 3;
  },
  // ----- combat -----
  hit(ctx, o, t, p, v) {
    thump(ctx, o, t, 140 * p, 0.55 * v, 0.09);
    burst(ctx, o, t, { type: 'bandpass', f: 2200 * p, Q: 1, d: 0.05, vol: 0.45 * v });
    return burst(ctx, o, t, { type: 'highpass', f: 5000, d: 0.015, vol: 0.3 * v });
  },
  monster_hit(ctx, o, t, p, v) {
    thump(ctx, o, t, 110 * p, 0.5 * v, 0.1);
    burst(ctx, o, t, { kind: 'pink', type: 'bandpass', f: 900 * p, f2: 400 * p, glide: 0.1, Q: 2, d: 0.12, vol: 0.45 * v });
    return grains(ctx, o, t, 4, 0.06, { fMin: 1500, fMax: 3500, Q: 3, vol: 0.15 * v });
  },
  hurt(ctx, o, t, p, v) {
    thump(ctx, o, t, 120 * p, 0.6 * v, 0.14, 50);
    burst(ctx, o, t, { kind: 'pink', type: 'lowpass', f: 1500, d: 0.1, vol: 0.35 * v });
    return voiceFormant(ctx, o, t + 0.02, { pts: [[0, 420 * p], [0.08, 360 * p], [0.18, 300 * p]], f1: [700, 600], f2: [1300, 1100], q: 6, vol: 0.12 * v, a: 0.01 });
  },
  monster_die(ctx, o, t, p, v) {
    burst(ctx, o, t, { kind: 'pink', type: 'lowpass', f: 3000 * p, f2: 300, glide: 0.4, a: 0.005, d: 0.45, vol: 0.5 * v });
    tone(ctx, o, t, { type: 'triangle', f: 500 * p, f2: 120 * p, glide: 0.35, a: 0.005, d: 0.4, vol: 0.2 * v, lp: 2000 });
    tone(ctx, o, t + 0.25, { type: 'sine', f: 1200 * p, f2: 2400 * p, glide: 0.08, d: 0.15, vol: 0.08 * v });
    return sparkle(ctx, o, t + 0.3, p, 0.05 * v, 4, 84);
  },
  slime(ctx, o, t, p, v) {
    const s = osc(ctx, 'sine', 180 * p), g = gain(ctx, 0, o), lp = filter(ctx, 'lowpass', 900, 4, g);
    s.connect(lp); s.frequency.setValueAtTime(180 * p, t); s.frequency.linearRampToValueAtTime(380 * p, t + 0.08); s.frequency.linearRampToValueAtTime(150 * p, t + 0.2); s.frequency.linearRampToValueAtTime(260 * p, t + 0.28);
    g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(0.4 * v, t + 0.02); g.gain.setTargetAtTime(0, t + 0.2, 0.05);
    s.start(t); s.stop(t + 0.4);
    burst(ctx, o, t, { kind: 'pink', type: 'lowpass', f: 700, Q: 3, d: 0.18, vol: 0.25 * v });
    return bubble(ctx, o, t + 0.12, 300 * p, 0.15 * v) + 0.1;
  },
  bat(ctx, o, t, p, v) {
    for (let i = 0; i < 3; i++) tone(ctx, o, t + i * 0.07, { type: 'sine', f: rand(3800, 4600) * p, f2: rand(2400, 3000) * p, glide: 0.04, a: 0.002, d: 0.05, vol: 0.12 * v });
    const g = gain(ctx, 0, o), f = filter(ctx, 'bandpass', 900, 1, g), am = osc(ctx, 'square', 22), ag = gain(ctx, 0.1 * v, g.gain);
    am.connect(ag); g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(0.1 * v, t + 0.05); g.gain.linearRampToValueAtTime(0, t + 0.3);
    const n = noiseSrc(ctx, 'pink', f); startNoise(n, t, 0.32); am.start(t); am.stop(t + 0.32);
    return t + 0.35;
  },
  growl(ctx, o, t, p, v) {
    const sat = shaper(ctx, 2.5), g = gain(ctx, 0.9 * v, o); sat.connect(g);
    voiceFormant(ctx, sat, t, { pts: [[0, 70 * p], [0.25, 88 * p], [0.7, 62 * p]], f1: [380, 520], f2: [900, 700], q: 3, vol: 0.5, a: 0.06, vib: 8, vibRate: 31 });
    burst(ctx, o, t, { kind: 'brown', type: 'lowpass', f: 500, a: 0.08, d: 0.6, vol: 0.3 * v });
    return t + 0.8;
  },
  boss_roar(ctx, o, t, p, v) {
    const sat = shaper(ctx, 3.5), g = gain(ctx, 0.7 * v, o); sat.connect(g);
    voiceFormant(ctx, sat, t, { pts: [[0, 55 * p], [0.3, 82 * p], [1.0, 70 * p], [1.6, 44 * p]], f1: [400, 650], f2: [900, 1150], q: 2.5, vol: 0.6, a: 0.12, vib: 10, vibRate: 27 });
    voiceFormant(ctx, sat, t + 0.02, { pts: [[0, 83 * p], [0.3, 123 * p], [1.0, 105 * p], [1.6, 66 * p]], f1: [500, 750], f2: [1300, 1600], q: 3, vol: 0.35, a: 0.15 });
    burst(ctx, o, t, { kind: 'pink', type: 'bandpass', f: 500, f2: 1500, glide: 0.4, Q: 1, a: 0.12, d: 1.0, dur: 0.8, sus: 0.6, r: 0.6, vol: 0.4 * v });
    tone(ctx, o, t, { type: 'sine', f: 42, f2: 30, glide: 1.5, a: 0.1, d: 1.6, vol: 0.5 * v });
    return t + 2;
  },
  // ----- animals -----
  cluck(ctx, o, t, p, v) {
    const n = 2 + ((Math.random() * 2) | 0);
    for (let i = 0; i < n; i++) voiceFormant(ctx, o, t + i * 0.12, { pts: [[0, 520 * p], [0.05, 420 * p], [0.07, 380 * p]], f1: [900, 800], f2: [1800, 1600], q: 5, vol: 0.18 * v, a: 0.005 });
    return voiceFormant(ctx, o, t + n * 0.12 + 0.04, { pts: [[0, 500 * p], [0.12, 780 * p], [0.25, 620 * p]], f1: [900, 1100], f2: [1700, 2100], q: 5, vol: 0.2 * v, a: 0.01 });
  },
  moo(ctx, o, t, p, v) {
    return voiceFormant(ctx, o, t, { pts: [[0, 105 * p], [0.25, 118 * p], [0.9, 112 * p], [1.3, 92 * p]], f1: [300, 750], f2: [650, 1150], q: 4, vol: 0.4 * v, a: 0.12, vib: 2, vibRate: 5 });
  },
  meow(ctx, o, t, p, v) {
    return voiceFormant(ctx, o, t, { pts: [[0, 520 * p], [0.18, 760 * p], [0.45, 600 * p], [0.6, 470 * p]], f1: [500, 900], f2: [2300, 1300], q: 6, vol: 0.18 * v, a: 0.04, vib: 10, vibRate: 7 });
  },
  bark(ctx, o, t, p, v) {
    for (let i = 0; i < 2; i++) {
      const tt = t + i * 0.2;
      voiceFormant(ctx, o, tt, { pts: [[0, 330 * p], [0.04, 420 * p], [0.12, 260 * p]], f1: [800, 600], f2: [1500, 1200], q: 3, vol: 0.3 * v, a: 0.005 });
      burst(ctx, o, tt, { kind: 'pink', type: 'bandpass', f: 1200, Q: 1, d: 0.08, vol: 0.15 * v });
    }
    return t + 0.4;
  },
  // ----- ambience one-shots (used by ambience.js too) -----
  thunder(ctx, o, t, p, v) {
    burst(ctx, o, t, { type: 'highpass', f: 1500, d: 0.08, vol: 0.2 * v });
    burst(ctx, o, t + 0.05, { kind: 'brown', type: 'lowpass', f: 380 * p, a: 0.08, d: 3.2, vol: 0.9 * v });
    for (let i = 0; i < 4; i++) burst(ctx, o, t + 0.2 + rand(0, 1.6), { kind: 'brown', type: 'lowpass', f: rand(150, 300), a: 0.05, d: rand(0.5, 1.2), vol: rand(0.3, 0.6) * v });
    return t + 3.6;
  },
};

// Aliases (other spellings used by gameplay code or data).
SFX.discover = SFX.discover_rare;
SFX.step_ice = SFX.step_snow;
