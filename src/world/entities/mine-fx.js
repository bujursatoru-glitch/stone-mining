// Short-lived mining effect entities (drawn in the y-sorted pass, pixel-snapped):
//   BeamFx      legendary/mythic break: a column of light rising from the node
//   RingFx      expanding pixel ellipse shockwave
//   ShowcaseFx  mythic discovery: rotating light rays + orbiting glyph sparks (~1.5 s)
//   MeteorFx    meteor streak crossing the sky during a Meteor Shower (surface, night)
import { Entity } from './entity.js';
import { G } from '../../G.js';

const TAU = Math.PI * 2;

export class BeamFx extends Entity {
  constructor(x, y, color, dur = 0.9, width = 7) { super(x, y); this.kind = 'fx'; this.shadow = null; this.color = color; this.dur = dur; this.t = 0; this.w = width; this.sortBias = 600; this.light = { r: 46, color, intensity: 0.9, flicker: 0, dy: -20 }; }
  update(dt) { this.t += dt; if (this.light) this.light.intensity = 0.9 * (1 - this.t / this.dur); if (this.t >= this.dur) this.destroy(); }
  draw(ctx, x, y) {
    const k = this.t / this.dur, cam = G.camera; const top = (cam ? cam.oy : y - 200) - 4;
    const w = Math.max(1, Math.round(this.w * (1 - k * k))); const h = Math.round(y - 6 - top);
    const grow = Math.min(1, this.t / 0.12); const hh = Math.round(h * grow);
    ctx.globalCompositeOperation = 'lighter';
    ctx.globalAlpha = 0.35 * (1 - k); ctx.fillStyle = this.color; ctx.fillRect(Math.round(x - w), y - 6 - hh, w * 2 + 1, hh);
    ctx.globalAlpha = 0.85 * (1 - k); ctx.fillRect(Math.round(x - Math.ceil(w / 3)), y - 6 - hh, Math.ceil(w / 3) * 2 + 1, hh);
    ctx.fillStyle = '#ffffff'; ctx.globalAlpha = 0.9 * (1 - k); ctx.fillRect(x, y - 6 - hh, 1, hh);
    // base flare
    const fw = Math.round(10 + 14 * (1 - k)); ctx.fillStyle = this.color; ctx.globalAlpha = 0.7 * (1 - k); ctx.fillRect(x - fw, y - 7, fw * 2 + 1, 1);
    ctx.globalAlpha = 1; ctx.globalCompositeOperation = 'source-over';
  }
}

export class RingFx extends Entity {
  constructor(x, y, color, dur = 0.5, maxR = 22) { super(x, y); this.kind = 'fx'; this.shadow = null; this.color = color; this.dur = dur; this.t = 0; this.maxR = maxR; this.sortBias = -6; }
  update(dt) { this.t += dt; if (this.t >= this.dur) this.destroy(); }
  draw(ctx, x, y) {
    const k = this.t / this.dur, R = 2 + (1 - (1 - k) * (1 - k)) * this.maxR; const steps = Math.ceil(R * 2.4);
    ctx.globalAlpha = 1 - k; ctx.fillStyle = this.color;
    for (let i = 0; i < steps; i++) { const a = i / steps * TAU; ctx.fillRect(Math.round(x + Math.cos(a) * R), Math.round(y - 3 + Math.sin(a) * R * 0.4), 1, 1); }
    ctx.globalAlpha = 1;
  }
}

export class ShowcaseFx extends Entity {
  constructor(x, y, colors, glow, dur = 1.6) { super(x, y); this.kind = 'fx'; this.shadow = null; this.colors = colors; this.glow = glow; this.dur = dur; this.t = 0; this.sortBias = 700; this.light = { r: 80, color: glow, intensity: 1, flicker: 0.1, dy: -10 }; }
  update(dt) {
    this.t += dt; if (this.light) this.light.r = 80 + Math.sin(this.t * 6) * 10;
    if ((G.settings?.graphics || 'medium') !== 'low' && Math.floor(this.t * 20) !== Math.floor((this.t - dt) * 20)) {
      const a = this.t * 5, r = 10 + (this.t * 13 % 12);
      G.particles?.emit('magic', this.x + Math.cos(a) * r, this.y - 10 + Math.sin(a) * r * 0.5, { color: this.glow });
    }
    if (this.t >= this.dur) this.destroy();
  }
  draw(ctx, x, y) {
    const k = this.t / this.dur, fade = k < 0.15 ? k / 0.15 : 1 - Math.max(0, (k - 0.7) / 0.3);
    const cx = x, cy = y - 10, rot = this.t * 0.9;
    ctx.globalCompositeOperation = 'lighter';
    // 8 light rays, alternating length, drawn as pixel steps
    for (let i = 0; i < 8; i++) {
      const a = rot + i * TAU / 8, len = (i % 2 ? 26 : 40) * (0.6 + 0.4 * fade);
      ctx.fillStyle = i % 2 ? this.glow : this.colors[3];
      for (let s = 3; s < len; s++) {
        ctx.globalAlpha = fade * 0.55 * (1 - s / len);
        ctx.fillRect(Math.round(cx + Math.cos(a) * s), Math.round(cy + Math.sin(a) * s * 0.75), 1, 1);
      }
    }
    // central star
    ctx.globalAlpha = fade; ctx.fillStyle = '#ffffff';
    const sz = 2 + Math.round(2 * Math.sin(this.t * 9) ** 2);
    ctx.fillRect(cx - sz, cy, sz * 2 + 1, 1); ctx.fillRect(cx, cy - sz, 1, sz * 2 + 1);
    ctx.globalAlpha = 1; ctx.globalCompositeOperation = 'source-over';
  }
}

export class MeteorFx extends Entity {
  // travels from (x, y) by (dx, dy) world px over dur
  constructor(x, y, dx, dy, dur = 0.7) { super(x, y); this.kind = 'fx'; this.shadow = null; this.sx = x; this.sy = y; this.dx = dx; this.dy = dy; this.dur = dur; this.t = 0; this.sortBias = 2000; }
  update(dt) { this.t += dt; const k = Math.min(1, this.t / this.dur); this.x = this.sx + this.dx * k; this.y = this.sy + this.dy * k; if (this.t >= this.dur) this.destroy(); }
  draw(ctx, x, y) {
    const k = this.t / this.dur, len = 14; const nx = this.dx / Math.hypot(this.dx, this.dy), ny = this.dy / Math.hypot(this.dx, this.dy);
    ctx.globalCompositeOperation = 'lighter';
    for (let i = 0; i < len; i++) {
      ctx.globalAlpha = (1 - i / len) * (1 - k * 0.5); ctx.fillStyle = i < 2 ? '#ffffff' : i < 6 ? '#ffd0a0' : '#ff9050';
      ctx.fillRect(Math.round(x - nx * i), Math.round(y - ny * i), 1, 1);
    }
    ctx.globalAlpha = 1; ctx.globalCompositeOperation = 'source-over';
  }
}

// Soft pulsing glow + sparkles marking a Forgotten Cache chest until it is opened.
export class CacheMarker extends Entity {
  constructor(x, y, color = '#ffd860') { super(x, y); this.kind = 'fx'; this.shadow = null; this.color = color; this.t = 0; this.sortBias = -2; this.light = { r: 40, color, intensity: 0.75, flicker: 0.1, dy: -8 }; }
  update(dt) {
    this.t += dt;
    if (Math.floor(this.t * 1.6) !== Math.floor((this.t - dt) * 1.6) && (G.settings?.graphics || 'medium') !== 'low')
      G.particles?.emit('sparkle', this.x + ((this.t * 37) % 1) * 14 - 7, this.y - 6 - ((this.t * 53) % 1) * 12, { color: this.color });
  }
  draw(ctx, x, y) {
    const k = 0.5 + 0.5 * Math.sin(this.t * 3); ctx.globalAlpha = 0.25 + 0.25 * k; ctx.fillStyle = this.color;
    const R = 9 + Math.round(k * 2), steps = 28;
    for (let i = 0; i < steps; i++) { const a = i / steps * TAU; ctx.fillRect(Math.round(x + Math.cos(a) * R), Math.round(y - 3 + Math.sin(a) * R * 0.4), 1, 1); }
    ctx.globalAlpha = 1;
  }
}

// Blast charge: fuse sparks for `fuse` seconds, then calls onBoom(x, y) and plays the burst.
export class BlastFx extends Entity {
  constructor(x, y, fuse, onBoom) { super(x, y); this.kind = 'fx'; this.shadow = 'xs'; this.fuse = fuse; this.t = 0; this.onBoom = onBoom; this.boomed = false; this.sortBias = 0; this.light = { r: 18, color: '#ffb040', intensity: 0.6, flicker: 0.4, dy: -8 }; }
  update(dt) {
    this.t += dt;
    if (!this.boomed) {
      if (Math.floor(this.t * 14) !== Math.floor((this.t - dt) * 14)) G.particles?.emit('spark', this.x + 2, this.y - 11, { n: 1 });
      if (this.t >= this.fuse) { this.boomed = true; this.t = 0; this.light = { r: 90, color: '#ffb060', intensity: 1, flicker: 0.2, dy: -8 }; this.onBoom && this.onBoom(this.x, this.y); }
    } else { if (this.light) this.light.intensity = Math.max(0, 1 - this.t / 0.35); if (this.t > 0.35) this.destroy(); }
  }
  draw(ctx, x, y) {
    if (this.boomed) {
      const k = this.t / 0.35, R = 6 + k * 26; ctx.globalCompositeOperation = 'lighter';
      ctx.globalAlpha = (1 - k) * 0.8; ctx.fillStyle = '#ffd890'; ctx.fillRect(Math.round(x - R * 0.5), Math.round(y - 8 - R * 0.3), Math.round(R), Math.round(R * 0.6));
      ctx.globalAlpha = 1; ctx.globalCompositeOperation = 'source-over'; return;
    }
    // bundle of charges: red sticks with a band + fuse
    const blink = Math.floor(this.t * (this.t > this.fuse - 0.5 ? 16 : 6)) % 2;
    ctx.fillStyle = '#5a1626'; ctx.fillRect(x - 4, y - 8, 8, 7);
    ctx.fillStyle = '#c8243a'; ctx.fillRect(x - 3, y - 8, 2, 6); ctx.fillRect(x + 1, y - 8, 2, 6);
    ctx.fillStyle = '#ff7a6a'; ctx.fillRect(x - 3, y - 8, 1, 5); ctx.fillRect(x + 1, y - 8, 1, 5);
    ctx.fillStyle = '#e6cf3a'; ctx.fillRect(x - 4, y - 5, 8, 1);
    ctx.fillStyle = '#3a2c20'; ctx.fillRect(x + 1, y - 10, 1, 2); ctx.fillRect(x + 2, y - 11, 1, 1);
    ctx.fillStyle = blink ? '#ffffff' : '#ffb040'; ctx.fillRect(x + 2, y - 12, 1, 1);
  }
}
