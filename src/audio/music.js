// Step sequencer: compiles SONGS (songs.js) into per-step event tables once, then schedules them ahead of
// the audio clock with a lookahead pump (setInterval + game update). Robust to tab throttling: if the pump
// falls behind, missed steps are skipped instead of bursting. Tracks crossfade via per-track gains.
import { MELODIC, DRUMS } from './instruments.js';
import { SONGS, STINGERS } from './songs.js';
import { mtof, gain, filter, rand } from './synth.js';

export const MODES = {
  major: [0, 2, 4, 5, 7, 9, 11], minor: [0, 2, 3, 5, 7, 8, 10], dorian: [0, 2, 3, 5, 7, 9, 10], mixo: [0, 2, 4, 5, 7, 9, 10],
  lydian: [0, 2, 4, 6, 7, 9, 11], phrygian: [0, 1, 3, 5, 7, 8, 10], harm: [0, 2, 3, 5, 7, 8, 11], phrydom: [0, 1, 4, 5, 7, 8, 10],
};
const ROMAN = ['I', 'II', 'III', 'IV', 'V', 'VI', 'VII'];
const CHORD_RE = /^([b#]?)(VII|VI|V|IV|III|II|I|vii|vi|v|iv|iii|ii|i)(o|\+)?(M7|7|9|6|sus2|sus4)?$/;

// Parse one roman numeral into { root (semitones from tonic), tones (intervals from root) } or null for rests.
export function parseChord(tok, mode) {
  if (tok === '.' || tok === '-') return null;
  const m = CHORD_RE.exec(tok); if (!m) throw new Error('bad chord ' + tok);
  const deg = ROMAN.indexOf(m[2].toUpperCase()), upper = m[2] === m[2].toUpperCase();
  const root = mode[deg] + (m[1] === 'b' ? -1 : m[1] === '#' ? 1 : 0);
  let tones = m[3] === 'o' ? [0, 3, 6] : m[3] === '+' ? [0, 4, 8] : upper ? [0, 4, 7] : [0, 3, 7];
  const ext = m[4];
  if (ext === 'sus2') tones = [0, 2, 7]; else if (ext === 'sus4') tones = [0, 5, 7];
  else if (ext === '7') tones = tones.concat(m[3] === 'o' ? 9 : 10);
  else if (ext === 'M7') tones = tones.concat(11);
  else if (ext === '9') tones = tones.concat(10, 14);
  else if (ext === '6') tones = tones.concat(9);
  return { root, tones };
}

// Parse a melody string into [{ pos, len, deg, oct, acc }] in token units; returns { notes, length }.
export function parseMelody(str) {
  const notes = []; let pos = 0, cur = null;
  for (let i = 0; i < str.length; i++) {
    const ch = str[i];
    if (ch === ' ' || ch === '|') continue;
    if (ch >= '1' && ch <= '7') {
      cur = { pos, len: 1, deg: +ch - 1, oct: 0, acc: 0 }; notes.push(cur); pos++;
      while (i + 1 < str.length && "',#b".includes(str[i + 1])) {
        const c = str[++i]; if (c === "'") cur.oct++; else if (c === ',') cur.oct--; else if (c === '#') cur.acc++; else cur.acc--;
      }
    } else if (ch === '-') { if (cur) cur.len++; pos++; }
    else if (ch === '.') { cur = null; pos++; }
    else throw new Error('bad melody char ' + ch);
  }
  return { notes, length: pos };
}
const degMidi = (mode, deg, oct, acc) => 12 * (oct + Math.floor(deg / 7)) + mode[((deg % 7) + 7) % 7] + acc;

// Compile a song into { steps: Array<Event[]|null>, n, sd (step seconds), bar, ... }.
// Event: [fn, hz, durSteps, vel, isDrum]
export function compileSong(song) {
  const bar = song.bar || 16, mres = song.mres || 2, mode = MODES[song.mode || 'major'], key = song.key;
  const mix = Object.assign({ mel: 1, arp: 0.7, pad: 0.7, bass: 0.8, dr: 0.8 }, song.mix);
  const inst = song.inst || {};
  const fn = name => { const f = MELODIC[name]; if (!f) throw new Error('unknown instrument ' + name); return f; };
  const secs = song.form.map(id => { const s = song.sec[id]; if (!s) throw new Error('unknown section ' + id); return s; });
  let total = 0; const offs = [];
  for (const s of secs) { offs.push(total); total += s.ch.trim().split(/\s+/).length * bar; }
  const steps = new Array(total).fill(null);
  const add = (i, e) => { (steps[i] || (steps[i] = [])).push(e); };
  const warnings = [];
  secs.forEach((s, si) => {
    const off = offs[si], bars = s.ch.trim().split(/\s+/);
    // chord timeline (per 16th step within the section)
    const segs = [];
    bars.forEach((b, bi) => {
      const parts = b.split(','), len = bar / parts.length;
      parts.forEach((p, pi) => {
        const c = p === '-' && segs.length ? segs[segs.length - 1].c : parseChord(p, mode);
        segs.push({ start: bi * bar + pi * len, len, c });
      });
    });
    const chordAt = st => { let c = null; for (const g of segs) if (g.start <= st) c = g.c; return c; };
    // pad: one sustained voicing per chord segment (merge identical consecutive chords)
    if (s.pad !== null && inst.pad) {
      const pf = fn(inst.pad), base = key - 12 + (song.padOct || 0);
      for (let i = 0; i < segs.length; i++) {
        const g = segs[i]; if (!g.c) continue;
        let len = g.len; while (i + 1 < segs.length && segs[i + 1].c === g.c) { len += segs[++i].len; }
        const r = g.c.root > 6 ? g.c.root - 12 : g.c.root;
        for (const iv of g.c.tones) add(off + g.start, [pf, mtof(base + r + iv), len, mix.pad * 0.8, false]);
      }
    }
    const arpP = s.arp === undefined ? song.arp : s.arp, bassP = s.bass === undefined ? song.bass : s.bass;
    const drP = s.dr === undefined ? song.dr : s.dr;
    for (let st = 0; st < bars.length * bar; st++) {
      const c = chordAt(st); const pb = st % bar;
      if (c) {
        const r = c.root > 6 ? c.root - 12 : c.root, n = c.tones.length;
        if (arpP && inst.arp) {
          const ch = arpP[pb % arpP.length];
          if (ch >= '0' && ch <= '9') {
            let len = 1; while (arpP[(pb + len) % arpP.length] === '-' && len < bar) len++;
            const idx = +ch, midi = key - 12 + (song.arpOct || 0) + r + c.tones[idx % n] + 12 * Math.floor(idx / n);
            add(off + st, [fn(inst.arp), mtof(midi), len, mix.arp * (pb === 0 ? 0.9 : 0.72), false]);
          }
        }
        if (bassP && inst.bass) {
          const ch = bassP[pb % bassP.length];
          if ('R5837r'.includes(ch)) {
            let len = 1; while (bassP[(pb + len) % bassP.length] === '-' && pb + len < bar) len++;
            const br = c.root > 7 ? c.root - 12 : c.root;
            const iv = ch === '5' ? 7 : ch === '8' ? 12 : ch === '3' ? c.tones[1] : ch === '7' ? (c.tones[3] ?? 10) : 0;
            add(off + st, [fn(inst.bass), mtof(key - 24 + (song.bassOct || 0) + br + iv), len, mix.bass * (ch === 'r' ? 0.6 : pb === 0 ? 1 : 0.85), false]);
          }
        }
      }
      if (drP) for (const k in drP) {
        const p = drP[k], ch = p[pb % p.length], d = DRUMS[k];
        if (d && ch !== '.') add(off + st, [d, 0, 0, mix.dr * (ch === 'X' ? 1 : ch === 'x' ? 0.8 : 0.45), true]);
      }
    }
    if (s.crash) add(off, [DRUMS.x, 0, 0, mix.dr * 0.9, true]);
    // melody (+ optional diatonic harmony voice)
    if (s.mel && !s.nomel && inst.mel) {
      const { notes, length } = parseMelody(s.mel);
      if (length * mres !== bars.length * bar) warnings.push(`section ${song.form[si]}: melody ${length * mres} steps vs ${bars.length * bar}`);
      const mf = fn(inst.mel), mf2 = inst.mel2 ? fn(inst.mel2) : null;
      for (const nt of notes) {
        const st = nt.pos * mres; if (st >= bars.length * bar) continue;
        const accent = st % (bar / 2) === 0 ? 1 : 0.86;
        add(off + st, [mf, mtof(key + (song.melOct || 0) + degMidi(mode, nt.deg, nt.oct, nt.acc)), nt.len * mres, mix.mel * accent, false]);
        if (s.harm && mf2) add(off + st, [mf2, mtof(key + (song.melOct || 0) + degMidi(mode, nt.deg + s.harm, nt.oct, 0)), nt.len * mres, mix.mel * 0.55 * accent, false]);
      }
    }
  });
  const sd = 60 / song.bpm / 4;
  return { steps, n: total, sd, bar, swing: (song.swing || 0) * sd, vol: song.vol ?? 0.85, rev: song.rev ?? 0.3, dly: song.dly || 0, warnings };
}

const compiled = new Map();
export function getCompiled(name) {
  let c = compiled.get(name); if (c) return c;
  const s = SONGS[name]; if (!s) return null;
  c = compileSong(s); compiled.set(name, c); return c;
}

// A playing track: owns its output gain + sends, schedules its own steps.
export class Track {
  constructor(ctx, name, comp, dest, revIn, lite = false) {
    this.ctx = ctx; this.name = name; this.c = comp;
    this.out = gain(ctx, 0, dest);
    this.bus = gain(ctx, comp.vol, this.out);        // instruments connect here
    this.rev = gain(ctx, comp.rev, revIn); this.bus.connect(this.rev);
    if (comp.dly > 0 && !lite) {                     // tempo-synced echo (skipped on low graphics)
      const d = this.delay = ctx.createDelay(1.5); d.delayTime.value = Math.min(1.4, comp.sd * 3);
      const fb = this.fb = gain(ctx, 0.32), lp = this.lp = filter(ctx, 'lowpass', 2400, 0.5), send = this.send = gain(ctx, comp.dly);
      this.bus.connect(send); send.connect(d); d.connect(lp); lp.connect(fb); fb.connect(d); lp.connect(this.out);
    }
    this.i = 0; this.t = 0; this.alive = true; this.stopAt = Infinity;
  }
  start(t, fade = 1.5) {
    this.t = t; this.i = 0;
    const g = this.out.gain; g.cancelScheduledValues(t); g.setValueAtTime(0, t); g.linearRampToValueAtTime(1, t + fade);
  }
  fadeOut(t, fade = 1.5) {
    const g = this.out.gain; g.cancelScheduledValues(t); g.setValueAtTime(g.value, t); g.linearRampToValueAtTime(0, t + fade);
    this.stopAt = t + fade;
  }
  // Schedule every step whose time is before `until`. Returns false once the track is finished.
  pump(now, until) {
    if (!this.alive) return false;
    const c = this.c, sd = c.sd;
    if (now >= this.stopAt + 0.1) { this.dispose(); return false; }
    if (this.t < now - 0.25) {                          // fell behind (throttled tab): skip ahead silently
      const skip = Math.ceil((now - this.t) / sd); this.i = (this.i + skip) % c.n; this.t += skip * sd;
    }
    const end = Math.min(until, this.stopAt);
    while (this.t < end) {
      const ev = c.steps[this.i];
      if (ev) {
        const st = this.t + ((this.i & 1) ? c.swing : 0);
        for (let k = 0; k < ev.length; k++) {
          const e = ev[k], tj = st + (e[4] ? 0 : rand(0, 0.008)), vel = e[3] * rand(0.9, 1.05);
          try { if (e[4]) e[0](this.ctx, this.bus, tj, vel); else e[0](this.ctx, this.bus, tj, e[1], e[2] * sd, vel); } catch (_) { }
        }
      }
      this.t += sd; this.i = (this.i + 1) % c.n;
    }
    return true;
  }
  dispose() {
    if (!this.alive) return; this.alive = false;
    const nodes = [this.out, this.bus, this.rev, this.delay, this.fb, this.lp, this.send];
    setTimeout(() => { for (const n of nodes) try { n && n.disconnect(); } catch (_) { } }, 4000);
  }
}

// Play a stinger phrase once into `dest`. Returns its duration (s).
export function playStinger(ctx, dest, name, t) {
  const s = STINGERS[name]; if (!s) return 0;
  const beat = 60 / s.bpm; let end = t;
  for (const [inst, m, b, d, v] of s.notes) { const f = MELODIC[inst]; if (f) end = Math.max(end, f(ctx, dest, t + b * beat, mtof(m), d * beat, v)); }
  if (s.drums) for (const [k, b, v] of s.drums) { const f = DRUMS[k]; if (f) end = Math.max(end, f(ctx, dest, t + b * beat, v)); }
  return end - t;
}
