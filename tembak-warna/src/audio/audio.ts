import type { SimEvent } from '../sim/game.ts';
import type { WorldId } from '../sim/level.ts';

interface Song { bpm: number; root: number; scale: number[]; prog: number[]; seed: number; kick: string; snare: string; hat: string; tone: 'kayu' | 'gong' | 'besi' }
// x = hit, o = soft hit, . = rest; 16 steps per bar
const SONGS: Record<WorldId, Song> = {
  1: { bpm: 106, root: 48, scale: [0, 2, 4, 7, 9], prog: [0, 3, 1, 4], seed: 5, kick: 'x...x...x...x.o.', snare: '....x.......x...', hat: 'o.x.o.x.o.x.o.xo', tone: 'kayu' },
  2: { bpm: 114, root: 45, scale: [0, 1, 3, 7, 8], prog: [0, 0, 3, 2], seed: 11, kick: 'x..x..x.x..x..x.', snare: '..o.x..o..o.x.oo', hat: 'x.xxx.xxx.xxx.xx', tone: 'gong' },
  3: { bpm: 98, root: 41, scale: [0, 3, 5, 7, 10], prog: [0, 3, 0, 4], seed: 23, kick: 'x..o..x...x..o..', snare: '....x..o....x..x', hat: 'x..x..x.x..x..x.', tone: 'besi' },
};
const hz = (m: number): number => 440 * 2 ** ((m - 69) / 12);

/** Everything is synthesised: no audio files to download. Starts on the first click, as browsers require. */
export class GameAudio {
  private ctx: AudioContext | null = null;
  private master!: DynamicsCompressorNode;
  private sfx!: GainNode;
  private music!: GainNode;
  private layers: GainNode[] = [];
  private noise!: AudioBuffer;
  private song: Song | null = null;
  private world: WorldId | 0 = 0;
  private step = 0;
  private nextT = 0;
  private timer = 0;
  private boss = false;
  private tune: number[] = [];
  private lastSplat = 0;
  private lastStep = 0;
  private wind: { gain: GainNode; low: BiquadFilterNode } | null = null;
  private air = 0;
  volMusic = 0.6;
  volSfx = 0.85;

  /** Call from any user gesture; also wakes audio after the phone was locked. */
  unlock(): void {
    if (!this.ctx) {
      try { this.ctx = new AudioContext({ latencyHint: 'interactive' }); } catch { return; }
      const c = this.ctx;
      this.master = c.createDynamicsCompressor(); this.master.threshold.value = -14;
      this.master.connect(c.destination);
      this.sfx = c.createGain(); this.music = c.createGain();
      this.sfx.connect(this.master); this.music.connect(this.master);
      this.layers = Array.from({ length: 5 }, () => { const g = c.createGain(); g.gain.value = 0; g.connect(this.music); return g; });
      this.noise = c.createBuffer(1, c.sampleRate, c.sampleRate);
      const d = this.noise.getChannelData(0);
      for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
      // one loop of wind for the whole session; each world only retunes it
      const src = c.createBufferSource(), low = c.createBiquadFilter(), g = c.createGain();
      src.buffer = this.noise; src.loop = true; low.type = 'lowpass'; low.frequency.value = 380; g.gain.value = 0;
      src.connect(low); low.connect(g); g.connect(this.sfx); src.start();
      this.wind = { gain: g, low };
      this.volumes();
      this.timer = window.setInterval(() => this.schedule(), 60);
      if (this.world) this.startSong(this.world);
    }
    if (this.ctx.state !== 'running') void this.ctx.resume().catch(() => undefined);
  }
  suspend(on: boolean): void { if (!this.ctx) return; if (on) void this.ctx.suspend(); else void this.ctx.resume().catch(() => undefined); }
  volumes(): void { if (!this.ctx) return; const t = this.ctx.currentTime; this.sfx.gain.setTargetAtTime(this.volSfx, t, 0.03); this.music.gain.setTargetAtTime(this.volMusic * 0.55, t, 0.05); }

  // ---------------------------------------------------------------- music
  startSong(w: WorldId): void {
    this.world = w;
    if (!this.ctx) return;
    const now = this.ctx.currentTime;
    this.wind!.gain.gain.setTargetAtTime([0, 0.022, 0.012, 0.03][w]!, now, 1); this.wind!.low.frequency.setTargetAtTime([0, 420, 300, 170][w]!, now, 1);
    const s = this.song = SONGS[w];
    let a = s.seed;
    const r = (): number => { a = (a * 16807) % 2147483647; return a / 2147483647; };
    // one two-bar phrase, repeated with a different ending
    const bar = (): number[] => Array.from({ length: 16 }, (_, i) => (r() < (i % 4 === 0 ? 0.85 : i % 2 === 0 ? 0.5 : 0.18) ? Math.floor(r() * 6) : -1));
    const A = bar(), B = bar(), C = bar();
    this.tune = [...A, ...B, ...A, ...C];
    this.step = 0; this.nextT = this.ctx.currentTime + 0.1;
  }

  /** 0..1 share of the area's goal: each quarter brings in another instrument. */
  setLevel(k: number, boss: boolean): void {
    this.boss = boss;
    if (!this.ctx) return;
    const t = this.ctx.currentTime, on = [0, 0.06, 0.28, 0.52, 0.76];
    this.layers.forEach((g, i) => g.gain.setTargetAtTime(boss ? 1 : k >= on[i]! ? 1 : 0, t, 0.5));
  }

  private schedule(): void {
    const c = this.ctx, s = this.song;
    if (!c || !s || c.state !== 'running') return;
    this.ambient(c.currentTime);
    if (this.nextT < c.currentTime - 0.3) this.nextT = c.currentTime + 0.05;
    const len = 60 / (s.bpm * (this.boss ? 1.16 : 1)) / 4;
    while (this.nextT < c.currentTime + 0.18) { this.play(s, this.step, this.nextT, len); this.nextT += len * (this.step % 2 ? 0.92 : 1.08); this.step = (this.step + 1) % 64; }
  }

  /** Now and then a sound from the city: birds, crickets, or a pipe letting off steam. */
  private ambient(t: number): void {
    if (t < this.air) return;
    const o = this.sfx, r = Math.random;
    this.air = t + 1.6 + r() * 4;
    if (this.world === 1) { const f = 2300 + r() * 1100, n = 2 + Math.floor(r() * 3); for (let i = 0; i < n; i++) this.tone(o, f * (1 + r() * 0.1), t + i * 0.11, 0.07, 'sine', 0.018, 0.012, 0, f * 1.28); }
    else if (this.world === 2) { for (let i = 0; i < 5; i++) this.tone(o, 4100, t + i * 0.055, 0.03, 'sine', 0.012, 0.006); }
    else if (this.world === 3) { if (r() < 0.5) this.hiss(o, t, 0.03, 3400, 0.7, 0.5); else this.tone(o, 190 + r() * 60, t, 0.5, 'triangle', 0.02, 0.004); }
  }
  /** Quieter music for a moment, so a jingle stands alone. */
  duck(sec: number): void { if (!this.ctx) return; const t = this.ctx.currentTime, g = this.music.gain, v = this.volMusic * 0.55; g.setTargetAtTime(v * 0.25, t, 0.05); g.setTargetAtTime(v, t + sec, 0.4); }
  /** One footstep: a dull tap on stone, a wet one in paint. */
  footstep(speed: number, wet: boolean): void {
    if (!this.ctx || this.ctx.state !== 'running') return;
    const t = this.ctx.currentTime, k = Math.min(1, speed / 8), r = 0.9 + Math.random() * 0.2;
    if (t - this.lastStep < 0.07) return;
    this.lastStep = t;
    if (wet) { this.hiss(this.sfx, t, 0.03 + k * 0.035, 720 * r, 0.075, 1.6); this.tone(this.sfx, 210 * r, t, 0.05, 'sine', 0.03 + k * 0.02, 0.003, 0, 330); }
    else { this.hiss(this.sfx, t, 0.025 + k * 0.035, 420 * r, 0.05, 0.8, 'lowpass'); this.tone(this.sfx, 118 * r, t, 0.05, 'sine', 0.05 + k * 0.04, 0.002, 0, 70); }
  }

  private play(s: Song, step: number, t: number, len: number): void {
    const i = step % 16, bar = Math.floor(step / 16), deg = s.prog[bar]!, L = this.layers;
    const note = (d: number, oct: number): number => { const n = s.scale.length, q = d + deg; return s.root + s.scale[((q % n) + n) % n]! + 12 * (Math.floor(q / n) + oct); };
    if (i === 0) for (const d of [0, 2, 4]) this.tone(L[0]!, hz(note(d, 1)), t, len * 16, 'triangle', 0.045, 0.5);
    if (i % 8 === 0) this.tone(L[0]!, hz(note(0, 0)), t, len * 6, 'sine', 0.13, 0.02);
    const k = s.kick[i], n = s.snare[i], h = s.hat[i];
    if (k !== '.') this.drum(L[1]!, t, k === 'x' ? 0.42 : 0.2, 130, 44, 0.16);
    if (n !== '.') { this.hiss(L[1]!, t, n === 'x' ? 0.14 : 0.06, s.tone === 'besi' ? 3200 : 1800, 0.12); if (s.tone === 'gong') this.drum(L[1]!, t, 0.16, 320, 190, 0.09); }
    if (h !== '.') this.hiss(L[2]!, t, h === 'x' ? 0.05 : 0.028, 7500, 0.035);
    if ('x..x..x.x..x.x..'[i] === 'x') this.tone(L[2]!, hz(note(i > 8 ? 2 : 0, 0)), t, len * 2.2, 'sawtooth', 0.075, 0.005, 620);
    const m = this.tune[step]!;
    if (m >= 0) this.mallet(L[3]!, hz(note(m, 2)), t, s.tone, 0.13);
    if (i % 2 === 0) this.mallet(L[4]!, hz(note([0, 2, 4, 5, 4, 2, 3, 1][i / 2]!, 3)), t, s.tone, 0.055);
  }

  private tone(out: AudioNode, f: number, t: number, dur: number, type: OscillatorType, vol: number, att = 0.005, lp = 0, to = 0): void {
    const c = this.ctx!, o = c.createOscillator(), g = c.createGain();
    o.type = type; o.frequency.setValueAtTime(f, t);
    if (to) o.frequency.exponentialRampToValueAtTime(to, t + dur);
    g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(vol, t + Math.min(att, dur * 0.4)); g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    if (lp) { const q = c.createBiquadFilter(); q.type = 'lowpass'; q.frequency.value = lp; o.connect(q); q.connect(g); } else o.connect(g);
    g.connect(out); o.start(t); o.stop(t + dur + 0.02);
  }
  private mallet(out: AudioNode, f: number, t: number, kind: Song['tone'], vol: number): void {
    const [r, d] = kind === 'kayu' ? [3.93, 0.32] : kind === 'gong' ? [2.76, 0.9] : [5.4, 0.55];
    this.tone(out, f, t, d, 'sine', vol, 0.002); this.tone(out, f * r, t, d * 0.35, 'sine', vol * 0.4, 0.001);
  }
  private drum(out: AudioNode, t: number, vol: number, from: number, to: number, dur: number): void { this.tone(out, from, t, dur, 'sine', vol, 0.002, 0, to); }
  private hiss(out: AudioNode, t: number, vol: number, f: number, dur: number, q = 0.8, type: BiquadFilterType = 'bandpass'): void {
    const c = this.ctx!, s = c.createBufferSource(), b = c.createBiquadFilter(), g = c.createGain();
    s.buffer = this.noise; b.type = type; b.frequency.value = f; b.Q.value = q;
    g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    s.connect(b); b.connect(g); g.connect(out); s.start(t, Math.random() * 0.8, dur + 0.02);
  }

  // ---------------------------------------------------------------- effects
  ui(kind: 'tap' | 'back' | 'ok'): void {
    if (!this.ctx) return;
    const t = this.ctx.currentTime;
    if (kind === 'tap') this.tone(this.sfx, 520, t, 0.08, 'triangle', 0.16, 0.002, 0, 760);
    else if (kind === 'back') this.tone(this.sfx, 520, t, 0.1, 'triangle', 0.14, 0.002, 0, 330);
    else [523, 659, 784].forEach((f, i) => this.tone(this.sfx, f, t + i * 0.06, 0.18, 'triangle', 0.14));
  }

  handle(events: SimEvent[]): void {
    if (!this.ctx || this.ctx.state !== 'running') return;
    const o = this.sfx, t = this.ctx.currentTime, R = (): number => 0.94 + Math.random() * 0.12;
    for (const e of events) switch (e.t) {
      case 'shoot':
        if (e.weapon === 0) { this.tone(o, 420 * R(), t, 0.09, 'square', 0.055, 0.002, 1800, 150); this.hiss(o, t, 0.07, 1500, 0.05); }
        else if (e.weapon === 1) this.hiss(o, t, 0.055, 2600 * R(), 0.08);
        else { this.tone(o, 190, t, 0.2, 'sine', 0.34, 0.004, 0, 70); this.hiss(o, t, 0.1, 700, 0.1); }
        break;
      case 'impact':
        if (t - this.lastSplat < 0.045) break;
        this.lastSplat = t;
        this.hiss(o, t, Math.min(0.22, 0.07 + e.r * 0.05), 900 * R(), 0.08 + e.r * 0.03, 1.2, 'lowpass'); this.tone(o, 260 * R(), t, 0.07, 'sine', 0.07, 0.002, 0, 110);
        break;
      case 'mix': { const b = e.mixed ? [523, 784] : [e.pig === 1 ? 523 : e.pig === 2 ? 587 : 659]; b.forEach((f, i) => this.tone(o, f, t + i * 0.05, 0.13, 'sine', 0.17, 0.002, 0, f * 1.25)); break; }
      case 'match': this.mallet(o, 520 + Math.min(1, e.fill) * 520, t, 'kayu', 0.22); break;
      case 'wrong': this.tone(o, 170, t, 0.32, 'sawtooth', 0.17, 0.004, 700, 90); this.tone(o, 121, t, 0.32, 'square', 0.09, 0.004, 500, 70); break;
      case 'blocked': this.tone(o, 900, t, 0.05, 'square', 0.04, 0.001, 2400); this.tone(o, 1370, t, 0.07, 'sine', 0.05); break;
      case 'melt': [0, 4, 7, 12].forEach((n, i) => this.tone(o, hz(72 + n), t + i * 0.045, 0.2, 'triangle', 0.12)); this.hiss(o, t, 0.24, 600, 0.35, 0.7, 'lowpass'); break;
      case 'spawn': this.hiss(o, t, 0.06, 400, 0.3, 1, 'lowpass'); break;
      case 'swing': this.tone(o, 200, t, 0.35, 'triangle', 0.1, 0.1, 0, 320); break;
      case 'leap': this.tone(o, 240, t, 0.22, 'sine', 0.13, 0.004, 0, 620); break;
      case 'land': this.drum(o, t, (e.r ?? 1) > 2 ? 0.6 : 0.2, 110, 38, (e.r ?? 1) > 2 ? 0.4 : 0.16); break;
      case 'boom': this.drum(o, t, 0.28, 150, 50, 0.2); this.hiss(o, t, 0.1, 500, 0.2, 1, 'lowpass'); break;
      case 'dash': this.hiss(o, t, 0.16, 1100, 0.4, 0.6); break;
      case 'spit': this.tone(o, 320, t, 0.16, 'sawtooth', 0.07, 0.003, 1200, 120); break;
      case 'shift': this.tone(o, 880, t, 0.16, 'sine', 0.09, 0.004, 0, 1320); break;
      case 'hurt': this.tone(o, 300, t, 0.4, 'sawtooth', 0.2, 0.003, 900, 80); this.drum(o, t, 0.4, 160, 50, 0.25); break;
      case 'jump': this.tone(o, 230 * R(), t, 0.16, 'sine', 0.1, 0.004, 0, 470); this.hiss(o, t, 0.03, 900, 0.09); break;
      case 'touchdown': this.drum(o, t, Math.min(0.32, 0.07 + e.v * 0.02), 135, 48, 0.12); this.hiss(o, t, 0.05, 500, 0.08, 1, 'lowpass'); break;
      case 'roll': this.hiss(o, t, 0.12, 800, 0.26, 0.7); this.tone(o, 330, t, 0.22, 'sine', 0.05, 0.02, 0, 170); break;
      case 'evade': [880, 1320].forEach((f, i) => this.tone(o, f, t + i * 0.05, 0.14, 'triangle', 0.1)); break;
      case 'swipe': this.hiss(o, t + 0.05, 0.15, 1300 * R(), 0.16, 0.9); break;
      case 'parry': this.mallet(o, 740, t, 'besi', 0.2); this.hiss(o, t, 0.08, 2600, 0.1); break;
      case 'dry': this.tone(o, 150, t, 0.06, 'square', 0.07, 0.002, 900); break;
      case 'refill': [392, 494, 587].forEach((f, i) => this.tone(o, f, t + i * 0.05, 0.12, 'sine', 0.09)); break;
      case 'weapon': this.tone(o, 340, t, 0.06, 'square', 0.07, 0.002, 1500); this.tone(o, 510, t + 0.06, 0.07, 'square', 0.07, 0.002, 1500); break;
      case 'areaDone': [0, 4, 7, 12, 16, 19, 24].forEach((n, i) => { this.mallet(o, hz(60 + n), t + i * 0.08, 'gong', 0.2); }); this.hiss(o, t, 0.16, 3000, 1.6, 0.3); break;
      case 'tutor': if (e.step > 0) [0, 7, 12].forEach((n, i) => this.mallet(o, hz(67 + n), t + i * 0.07, 'kayu', 0.2)); break;
      case 'bossIn': this.tone(o, 55, t, 1.6, 'sawtooth', 0.22, 0.3, 300, 41); break;
      case 'bossPhase': case 'bossDown': [0, 5, 9, 12, 17].forEach((n, i) => this.mallet(o, hz(55 + n), t + i * 0.07, 'gong', 0.22)); this.drum(o, t, 0.6, 140, 36, 0.5); break;
      case 'lose': this.duck(1.4); [0, -3, -7, -12].forEach((n, i) => this.tone(o, hz(60 + n), t + i * 0.17, 0.35, 'triangle', 0.16)); break;
      case 'win': this.duck(2.2); [0, 4, 7, 12, 7, 12, 16].forEach((n, i) => this.mallet(o, hz(64 + n), t + i * 0.11, 'kayu', 0.24)); break;
    }
  }
  /** For tests: is audio running and how many layers are open? */
  status(): { state: string; layers: number } { return { state: this.ctx?.state ?? 'mati', layers: this.layers.filter(g => g.gain.value > 0.5).length }; }
  stop(): void { clearInterval(this.timer); this.wind = null; void this.ctx?.close(); this.ctx = null; }
}
