// Generic object pool: avoids per-frame allocations for particles, pickups, popups.
export class Pool {
  constructor(factory, size = 64) {
    this.factory = factory; this.free = []; this.live = [];
    for (let i = 0; i < size; i++) this.free.push(factory());
  }
  get() { const o = this.free.pop() || this.factory(); this.live.push(o); return o; }
  // Release by swap-remove; call during reverse iteration over .live
  releaseAt(i) { const o = this.live[i]; const last = this.live.pop(); if (i < this.live.length) this.live[i] = last; this.free.push(o); }
  clear() { while (this.live.length) this.free.push(this.live.pop()); }
}
