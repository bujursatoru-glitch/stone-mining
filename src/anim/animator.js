// Animation state player with frame events (e.g. 'impact' on the pickaxe contact frame).
// def = { frames, fps | durs:[ms...], loop, events: {frameIndex: 'name' | ['a','b']}, next }
export class Animator {
  constructor(defs) { this.defs = defs; this.name = null; this.def = null; this.t = 0; this.frame = 0; this.done = false; this.speed = 1; this.fired = []; }
  play(name, { restart = false, speed = 1 } = {}) {
    if (!restart && this.name === name && !this.done) { this.speed = speed; return; }
    const def = this.defs[name]; if (!def) return;
    this.name = name; this.def = def; this.t = 0; this.frame = 0; this.done = false; this.speed = speed;
    this._emitFrame = true;
  }
  frameDur(i) { const d = this.def; return d.durs ? d.durs[i] / 1000 : 1 / d.fps; }
  get total() { const d = this.def; if (!d) return 0; if (d.durs) return d.durs.reduce((a, b) => a + b, 0) / 1000; return d.frames / d.fps; }
  // Advance; returns array of event names crossed this step (reused array).
  update(dt) {
    const out = this.fired; out.length = 0; const d = this.def; if (!d) return out;
    if (this._emitFrame) { this._emitFrame = false; pushEv(out, d.events, 0); }
    if (this.done) return out;
    this.t += dt * this.speed;
    while (this.t >= this.frameDur(this.frame)) {
      this.t -= this.frameDur(this.frame); this.frame++;
      if (this.frame >= d.frames) {
        if (d.loop) this.frame = 0; else { this.frame = d.frames - 1; this.done = true; out.push('end'); break; }
      }
      pushEv(out, d.events, this.frame);
    }
    return out;
  }
}
function pushEv(out, events, f) { if (!events) return; const e = events[f]; if (!e) return; if (Array.isArray(e)) out.push(...e); else out.push(e); }
