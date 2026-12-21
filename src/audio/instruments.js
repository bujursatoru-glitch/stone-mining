// Music instrument voices for the step sequencer. Melodic: (ctx, out, t, freq, dur, vel) -> end time.
// Drums: (ctx, out, t, vel) -> end time. Voices are deliberately light (1-4 oscillators) for low-end phones.
import { gain, filter, osc, noiseSrc, startNoise, perc, adsr, sweep, burst, partials, rand } from './synth.js';

function vibrato(ctx, param, t, end, depth, rate = 5.2, delay = 0.18) {
  const l = osc(ctx, 'sine', rate), lg = gain(ctx, 0);
  l.connect(lg); lg.connect(param);
  lg.gain.setValueAtTime(0, t); lg.gain.linearRampToValueAtTime(depth, t + delay + 0.25);
  l.start(t); l.stop(end + 0.05);
}

export const MELODIC = {
  // Plucked nylon/folk guitar: two oscillators, closing low-pass.
  pluck(ctx, out, t, f, dur, vel) {
    const g = gain(ctx, 0, out), lp = filter(ctx, 'lowpass', 900, 1.2, g);
    sweep(lp.frequency, t, 1800 + 2600 * vel, 500, 0.35);
    const d = Math.min(1.6, 0.5 + dur * 0.6);
    perc(g.gain, t, 0.22 * vel, 0.003, d);
    const a = osc(ctx, 'triangle', f, lp), b = osc(ctx, 'sawtooth', f * 1.002, gain(ctx, 0.35, lp));
    a.start(t); b.start(t); a.stop(t + d * 1.3); b.stop(t + d * 1.3);
    return t + d;
  },
  // Harp: bright pluck with long ring.
  harp(ctx, out, t, f, dur, vel) {
    const g = gain(ctx, 0, out), lp = filter(ctx, 'lowpass', 3000, 0.8, g);
    sweep(lp.frequency, t, 4200, 1200, 0.6);
    const d = 1.6; perc(g.gain, t, 0.17 * vel, 0.002, d);
    const a = osc(ctx, 'triangle', f, lp), b = osc(ctx, 'sine', f * 2, gain(ctx, 0.25, lp));
    a.start(t); b.start(t); a.stop(t + d * 1.3); b.stop(t + d * 1.3);
    return t + d;
  },
  // Kalimba / thumb piano: sine + quick inharmonic overtone + click.
  kalimba(ctx, out, t, f, dur, vel) {
    partials(ctx, out, t, f, [1, 5.4, 2.0], [1, 0.25, 0.12], [1.1, 0.08, 0.3], 0.22 * vel);
    return t + 1.4;
  },
  // Music box / celesta.
  musicbox(ctx, out, t, f, dur, vel) {
    partials(ctx, out, t, f, [1, 3.0, 4.0, 6.1], [1, 0.3, 0.18, 0.08], [1.3, 0.4, 0.25, 0.12], 0.16 * vel);
    return t + 1.6;
  },
  // Bell (glassy, long).
  bell(ctx, out, t, f, dur, vel) {
    partials(ctx, out, t, f, [1, 2, 2.76, 4.07], [1, .4, .3, .12], [2.2, 1.2, 0.8, 0.4], 0.12 * vel);
    return t + 2.6;
  },
  // Marimba: woody mallet.
  marimba(ctx, out, t, f, dur, vel) {
    partials(ctx, out, t, f, [1, 3.93, 9.2], [1, 0.3, 0.08], [0.45, 0.08, 0.03], 0.25 * vel);
    return t + 0.6;
  },
  // Soft piano-ish: triangle + sine octave with felt low-pass.
  piano(ctx, out, t, f, dur, vel) {
    const g = gain(ctx, 0, out), lp = filter(ctx, 'lowpass', 2000, 0.7, g);
    sweep(lp.frequency, t, 1200 + 3000 * vel, 700, 0.8);
    const d = Math.min(2.4, 0.8 + dur);
    perc(g.gain, t, 0.2 * vel, 0.004, d);
    const a = osc(ctx, 'triangle', f, lp), b = osc(ctx, 'sine', f * 2.001, gain(ctx, 0.3, lp)), c = osc(ctx, 'sine', f, gain(ctx, 0.5, lp));
    a.start(t); b.start(t); c.start(t); a.stop(t + d * 1.3); b.stop(t + d * 1.3); c.stop(t + d * 1.3);
    return t + d;
  },
  // Wooden flute: sine+soft harmonics, breath noise, delayed vibrato.
  flute(ctx, out, t, f, dur, vel) {
    const g = gain(ctx, 0, out), lp = filter(ctx, 'lowpass', 3200, 0.7, g);
    const end = adsr(g.gain, t, dur * 0.95, 0.16 * vel, 0.05, 0.15, 0.8, 0.12);
    const o = osc(ctx, 'soft', f, lp); vibrato(ctx, o.frequency, t, end, f * 0.012);
    const nb = gain(ctx, 0, g), bp = filter(ctx, 'bandpass', f * 2, 3, nb), n = noiseSrc(ctx, 'white', bp);
    nb.gain.setValueAtTime(0, t); nb.gain.linearRampToValueAtTime(0.05 * vel, t + 0.03); nb.gain.setTargetAtTime(0.012 * vel, t + 0.06, 0.08);
    startNoise(n, t, end - t); o.start(t); o.stop(end + 0.05);
    return end;
  },
  // Ocarina: rounder flute.
  ocarina(ctx, out, t, f, dur, vel) {
    const g = gain(ctx, 0, out);
    const end = adsr(g.gain, t, dur * 0.92, 0.17 * vel, 0.04, 0.2, 0.75, 0.1);
    const o = osc(ctx, 'sine', f, g), o2 = osc(ctx, 'sine', f * 2, gain(ctx, 0.12, g));
    vibrato(ctx, o.frequency, t, end, f * 0.01, 5.6, 0.25);
    o.start(t); o2.start(t); o.stop(end + 0.05); o2.stop(end + 0.05);
    return end;
  },
  // Reed (desert ney / shawm-like): bright wave through band-pass, vibrato.
  reed(ctx, out, t, f, dur, vel) {
    const g = gain(ctx, 0, out), lp = filter(ctx, 'lowpass', 2200, 1, g);
    const end = adsr(g.gain, t, dur * 0.95, 0.09 * vel, 0.06, 0.2, 0.8, 0.12);
    const o = osc(ctx, 'reed', f, lp); vibrato(ctx, o.frequency, t, end, f * 0.016, 5.8, 0.15);
    o.start(t); o.stop(end + 0.05);
    return end;
  },
  // Synth lead: two detuned saws, filter envelope.
  lead(ctx, out, t, f, dur, vel) {
    const g = gain(ctx, 0, out), lp = filter(ctx, 'lowpass', 1500, 2, g);
    sweep(lp.frequency, t, 3600 * vel + 600, 1400, 0.2);
    const end = adsr(g.gain, t, dur * 0.9, 0.07 * vel, 0.01, 0.12, 0.7, 0.08);
    const a = osc(ctx, 'sawtooth', f, lp), b = osc(ctx, 'sawtooth', f, lp); a.detune.value = -8; b.detune.value = 8;
    vibrato(ctx, a.frequency, t, end, f * 0.008, 5.5, 0.2);
    a.start(t); b.start(t); a.stop(end + 0.05); b.stop(end + 0.05);
    return end;
  },
  // Brass-ish stab/fanfare.
  brass(ctx, out, t, f, dur, vel) {
    const g = gain(ctx, 0, out), lp = filter(ctx, 'lowpass', 600, 2.5, g);
    lp.frequency.setValueAtTime(500, t); lp.frequency.linearRampToValueAtTime(2600 * vel + 600, t + 0.06); lp.frequency.setTargetAtTime(1300, t + 0.08, 0.2);
    const end = adsr(g.gain, t, dur * 0.9, 0.06 * vel, 0.04, 0.2, 0.75, 0.1);
    for (const d of [-7, 6]) { const o = osc(ctx, 'sawtooth', f, lp); o.detune.value = d; o.start(t); o.stop(end + 0.05); }
    return end;
  },
  // String ensemble: slow attack, three detuned saws.
  strings(ctx, out, t, f, dur, vel) {
    const g = gain(ctx, 0, out), lp = filter(ctx, 'lowpass', 1700, 0.5, g);
    const end = adsr(g.gain, t, dur, 0.045 * vel, 0.35, 0.4, 0.85, 0.6);
    for (const d of [-9, 0, 9]) { const o = osc(ctx, 'sawtooth', f, lp); o.detune.value = d + rand(-2, 2); o.start(t); o.stop(end + 0.05); }
    return end;
  },
  // Warm pad: triangles + soft saw, slow, dark.
  pad(ctx, out, t, f, dur, vel) {
    const g = gain(ctx, 0, out), lp = filter(ctx, 'lowpass', 1000, 0.6, g);
    const end = adsr(g.gain, t, dur, 0.06 * vel, 0.6, 0.6, 0.85, 0.9);
    const a = osc(ctx, 'triangle', f, lp), b = osc(ctx, 'sawtooth', f, gain(ctx, 0.35, lp)); a.detune.value = -5; b.detune.value = 6;
    a.start(t); b.start(t); a.stop(end + 0.05); b.stop(end + 0.05);
    return end;
  },
  // Glass pad: hollow wave with slow shimmer.
  glass(ctx, out, t, f, dur, vel) {
    const g = gain(ctx, 0, out), lp = filter(ctx, 'lowpass', 2600, 0.6, g);
    const end = adsr(g.gain, t, dur, 0.05 * vel, 0.8, 0.6, 0.8, 1.2);
    const a = osc(ctx, 'glass', f, lp), b = osc(ctx, 'sine', f * 2, gain(ctx, 0.3, lp)); b.detune.value = 7;
    a.start(t); b.start(t); a.stop(end + 0.05); b.stop(end + 0.05);
    return end;
  },
  // Choir "aah": saw through two formants, slow.
  choir(ctx, out, t, f, dur, vel) {
    const g = gain(ctx, 0, out), f1 = filter(ctx, 'bandpass', 700, 4, g), f2 = filter(ctx, 'bandpass', 1150, 5, g);
    const end = adsr(g.gain, t, dur, 0.16 * vel, 0.5, 0.5, 0.85, 0.8);
    for (const d of [-8, 8]) { const o = osc(ctx, 'sawtooth', f, f1); o.connect(f2); o.detune.value = d; vibrato(ctx, o.frequency, t, end, f * 0.006, 4.8, 0.3); o.start(t); o.stop(end + 0.05); }
    return end;
  },
  // Organ drone (ancient).
  organ(ctx, out, t, f, dur, vel) {
    const g = gain(ctx, 0, out), lp = filter(ctx, 'lowpass', 1400, 0.6, g);
    const end = adsr(g.gain, t, dur, 0.05 * vel, 0.4, 0.4, 0.9, 0.8);
    const o = osc(ctx, 'organ', f, lp); o.start(t); o.stop(end + 0.05);
    return end;
  },
  // Plucked acoustic bass (folk).
  fbass(ctx, out, t, f, dur, vel) {
    const g = gain(ctx, 0, out), lp = filter(ctx, 'lowpass', 700, 1, g);
    sweep(lp.frequency, t, 1100, 300, 0.25);
    const d = Math.min(0.9, 0.25 + dur * 0.7); perc(g.gain, t, 0.35 * vel, 0.004, d);
    const a = osc(ctx, 'triangle', f, lp), b = osc(ctx, 'sine', f, gain(ctx, 0.6, lp));
    a.start(t); b.start(t); a.stop(t + d * 1.3); b.stop(t + d * 1.3);
    return t + d;
  },
  // Sustained synth bass.
  bass(ctx, out, t, f, dur, vel) {
    const g = gain(ctx, 0, out), lp = filter(ctx, 'lowpass', 500, 1.5, g);
    sweep(lp.frequency, t, 900 * vel + 200, 320, 0.15);
    const end = adsr(g.gain, t, dur * 0.92, 0.28 * vel, 0.006, 0.15, 0.7, 0.06);
    const a = osc(ctx, 'sawtooth', f, lp), b = osc(ctx, 'sine', f, gain(ctx, 0.8, g));
    a.start(t); b.start(t); a.stop(end + 0.05); b.stop(end + 0.05);
    return end;
  },
  // Deep sub drone/pulse.
  sub(ctx, out, t, f, dur, vel) {
    const g = gain(ctx, 0, out);
    const end = adsr(g.gain, t, dur, 0.3 * vel, 0.08, 0.2, 0.85, 0.3);
    const o = osc(ctx, 'sine', f, g), o2 = osc(ctx, 'triangle', f * 2, gain(ctx, 0.22, g));   // octave helps small speakers
    o.start(t); o2.start(t); o.stop(end + 0.05); o2.stop(end + 0.05);
    return end;
  },
  // Arp synth (cosmic): square-ish with resonant filter pluck.
  sarp(ctx, out, t, f, dur, vel) {
    const g = gain(ctx, 0, out), lp = filter(ctx, 'lowpass', 800, 6, g);
    sweep(lp.frequency, t, 3800 * vel + 400, 500, 0.25);
    perc(g.gain, t, 0.07 * vel, 0.003, 0.4);
    const o = osc(ctx, 'square', f, lp); o.start(t); o.stop(t + 0.6);
    return t + 0.5;
  },
};

export const DRUMS = {
  k(ctx, out, t, vel) {   // kick
    const g = gain(ctx, 0, out), o = osc(ctx, 'sine', 140, g);
    sweep(o.frequency, t, 150, 46, 0.12); perc(g.gain, t, 0.55 * vel, 0.002, 0.28);
    o.start(t); o.stop(t + 0.4);
    burst(ctx, out, t, { type: 'lowpass', f: 1800, d: 0.012, vol: 0.12 * vel });
    return t + 0.35;
  },
  s(ctx, out, t, vel) {   // snare
    burst(ctx, out, t, { type: 'highpass', f: 1200, Q: 0.7, d: 0.16, vol: 0.26 * vel });
    const g = gain(ctx, 0, out), o = osc(ctx, 'triangle', 200, g); sweep(o.frequency, t, 220, 160, 0.05);
    perc(g.gain, t, 0.22 * vel, 0.001, 0.07); o.start(t); o.stop(t + 0.15);
    return t + 0.2;
  },
  h(ctx, out, t, vel) { return burst(ctx, out, t, { type: 'highpass', f: 7500, Q: 0.7, d: 0.035, vol: 0.09 * vel }); },
  o(ctx, out, t, vel) { return burst(ctx, out, t, { type: 'highpass', f: 7000, Q: 0.7, d: 0.22, vol: 0.07 * vel }); },
  p(ctx, out, t, vel) { return burst(ctx, out, t, { type: 'bandpass', f: 6200, Q: 1.2, a: 0.012, d: 0.05, vol: 0.12 * vel }); },  // shaker
  r(ctx, out, t, vel) { return burst(ctx, out, t, { type: 'bandpass', f: 1800, Q: 5, d: 0.03, vol: 0.25 * vel }); },             // rim/woodblock
  t(ctx, out, t, vel) {   // low tom / frame drum
    const g = gain(ctx, 0, out), o = osc(ctx, 'sine', 120, g);
    sweep(o.frequency, t, 130, 78, 0.2); perc(g.gain, t, 0.4 * vel, 0.002, 0.35); o.start(t); o.stop(t + 0.45);
    burst(ctx, out, t, { kind: 'pink', type: 'lowpass', f: 600, d: 0.05, vol: 0.1 * vel });
    return t + 0.4;
  },
  d(ctx, out, t, vel) {   // doumbek "dum"
    const g = gain(ctx, 0, out), o = osc(ctx, 'sine', 95, g);
    sweep(o.frequency, t, 110, 80, 0.15); perc(g.gain, t, 0.42 * vel, 0.002, 0.3); o.start(t); o.stop(t + 0.4);
    return t + 0.35;
  },
  e(ctx, out, t, vel) {   // doumbek "tek"
    burst(ctx, out, t, { type: 'bandpass', f: 2600, Q: 2.5, d: 0.04, vol: 0.2 * vel });
    return partials(ctx, out, t, 700, [1, 1.6], [1, .5], [0.05, 0.03], 0.12 * vel);
  },
  c(ctx, out, t, vel) {   // pick clink (mine tracks)
    return partials(ctx, out, t, rand(1650, 1750), [1, 2.76, 5.4], [1, .4, .2], [0.18, 0.1, 0.05], 0.07 * vel);
  },
  b(ctx, out, t, vel) {   // timpani boom
    const g = gain(ctx, 0, out), o = osc(ctx, 'sine', 70, g);
    sweep(o.frequency, t, 80, 62, 0.4); perc(g.gain, t, 0.5 * vel, 0.004, 1.1); o.start(t); o.stop(t + 1.3);
    burst(ctx, out, t, { kind: 'brown', type: 'lowpass', f: 400, d: 0.4, vol: 0.2 * vel });
    return t + 1.2;
  },
  x(ctx, out, t, vel) {   // crash/swell cymbal
    return burst(ctx, out, t, { type: 'highpass', f: 5000, Q: 0.5, a: 0.003, d: 1.2, vol: 0.09 * vel });
  },
  w(ctx, out, t, vel) {   // reverse wind swell
    return burst(ctx, out, t, { kind: 'pink', type: 'bandpass', f: 800, f2: 4000, glide: 0.5, Q: 1, a: 0.45, d: 0.15, dur: 0.45, sus: 1, r: 0.1, vol: 0.08 * vel });
  },
  j(ctx, out, t, vel) {   // sleigh-ish jingle
    for (let i = 0; i < 3; i++) partials(ctx, out, t + i * 0.012, rand(5200, 6200), [1, 1.43], [1, .6], [0.12, 0.08], 0.04 * vel);
    return t + 0.2;
  },
};
