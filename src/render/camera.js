// Smooth pixel camera.
//  - Follow: critically damped spring (no overshoot) toward the target + a held look-ahead in the
//    direction of travel. The look-ahead never retracts when the target slows or stops, so the
//    camera glides to rest in one direction (no wobble / oscillation).
//  - Presentation: the world is rendered into the low-res view at an INTEGER origin (ox, oy) that
//    includes a 1-px margin on every side; display.present() shifts that canvas by the fractional
//    remainder in device pixels (qx, qy). (sx, sy) is the exact world coordinate shown at the
//    visible top-left, so world<->screen helpers stay exact.
//  - Phase lock: while the camera tracks its target freely, the sub-pixel phase of the camera is
//    locked to the target's pixel-snapped draw position, so the followed sprite never shimmers
//    against the screen (and, being drawn on the world grid, never against the background).
//    When the target stands still the background scrolls with full sub-pixel smoothness.
//  - Smooth (noise-based, sub-pixel) trauma shake, zone bounds, scripted pans (cinematics).
// Public fields kept for compatibility: x, y (top-left of the visible area, world px), px, py,
// w, h (render-target size incl. margins — use for culling), ox, oy (integer render-target origin),
// target, trauma, pan, bounds. New: vw, vh (visible size), sx, sy (exact visible origin), qx, qy.
import { damp, clamp, lerp, easeInOut } from '../core/math.js';
import { BALANCE } from '../data/balance.js';
import { G } from '../G.js';

const SMOOTH_TIME = 0.2;          // spring smooth time (s); settle ~0.4 s, ramp lag = v * SMOOTH_TIME
const LOOK_X = 22, LOOK_Y = 14;   // look-ahead at walking speed (px), scaled up to 1.35x when running
const LOOK_RATE = 2.4;            // how fast the look-ahead swings to a new direction (1/s)
const LOOK_DELAY = 0.14;          // sustained movement (s) before the look-ahead changes direction
const LOCK_RATE = 7;              // phase-lock blend rate (1/s)
const SHAKE_PX = 4;               // max shake offset at trauma 1 (game px)

// Unity-style SmoothDamp (exact critically damped spring, stable for any dt, no overshoot).
// Writes the new velocity into o.v and returns the new position.
const SD = { v: 0 };
function smoothDamp(cur, target, vel, smoothTime, dt) {
  const omega = 2 / smoothTime, x = omega * dt;
  const ex = 1 / (1 + x + 0.48 * x * x + 0.235 * x * x * x);
  const change = cur - target;
  const temp = (vel + omega * change) * dt;
  let v = (vel - omega * temp) * ex;
  let out = target + (change + temp) * ex;
  if ((target - cur > 0) === (out > target)) { out = target; v = 0; }   // never overshoot
  SD.v = v;
  return out;
}

export class Camera {
  constructor() {
    this.x = 0; this.y = 0; this.px = 0; this.py = 0;   // smooth position (top-left of visible area), previous tick
    this.vx = 0; this.vy = 0;                             // spring velocity (px/s)
    this.w = 320; this.h = 240;                           // render-target size incl. margins (culling)
    this.vw = 320; this.vh = 240;                         // visible size in game px (may be fractional)
    this.scale = 1; this.margin = 1;
    this.target = null; this.trauma = 0; this.pan = null; this.zoomOff = { x: 0, y: 0 }; this.bounds = null;
    this.ox = 0; this.oy = 0;                             // integer world origin of the render target
    this.sx = 0; this.sy = 0;                             // exact world coordinate at the visible top-left
    this.qx = 0; this.qy = 0;                             // device-pixel shift used by display.present
    this.look = { x: 0, y: 0 }; this.lookT = { x: 0, y: 0 }; this.moveT = 0; this.lastSp = 0; this._gx = 0; this._gy = 0;
    this.lockX = 0; this.lockY = 0;                       // phase-lock weights (0..1)
    this.freeX = false; this.freeY = false;               // camera currently follows freely (not clamped) per axis
    this.time = 0;                                        // shake clock
    this.lockTarget = true;                               // phase-lock the followed target (player never shimmers)
    this.smoothTime = SMOOTH_TIME;
  }
  // setView(renderTargetW, renderTargetH, visibleW?, visibleH?, scale?, margin?)
  setView(w, h, vw = w, vh = h, scale = this.scale, margin = this.margin) {
    const resized = Math.abs(vw - this.vw) > 0.01 || Math.abs(vh - this.vh) > 0.01;
    this.w = w; this.h = h; this.scale = scale; this.margin = margin;
    if (resized) {
      // keep the same world point centred across resizes / orientation changes
      const cx = this.x + this.vw / 2, cy = this.y + this.vh / 2, pcx = this.px + this.vw / 2, pcy = this.py + this.vh / 2;
      this.vw = vw; this.vh = vh;
      this.x = cx - vw / 2; this.y = cy - vh / 2; this.px = pcx - vw / 2; this.py = pcy - vh / 2;
      if (this.pan) { this.pan.tx += (this.pan.vw0 - vw) / 2; this.pan.ty += (this.pan.vh0 - vh) / 2; this.pan.fx = this.x; this.pan.fy = this.y; this.pan.vw0 = vw; this.pan.vh0 = vh; }
      this.clampToBounds();
    }
  }
  // Desired top-left for the current target (look-ahead included, bounds-clamped).
  goal(t) {
    let tx = t.x + this.look.x - this.vw / 2, ty = t.y - 12 + this.look.y - this.vh / 2;
    if (this.bounds) {
      const { w, h } = this.bounds;
      tx = w <= this.vw ? (w - this.vw) / 2 : clamp(tx, 0, w - this.vw);
      ty = h <= this.vh ? (h - this.vh) / 2 : clamp(ty, 0, h - this.vh);
    }
    this._gx = tx; this._gy = ty;
  }
  follow(e, snap = true) {
    this.target = e;
    if (snap && e) {
      this.look.x = this.look.y = this.lookT.x = this.lookT.y = 0; this.moveT = 0;
      this.goal(e);
      this.x = this.px = this._gx; this.y = this.py = this._gy; this.vx = this.vy = 0;
      this.clampToBounds(); this.px = this.x; this.py = this.y;
      this.lockX = this.freeX ? 1 : 0; this.lockY = this.freeY ? 1 : 0;
    }
  }
  setBounds(w, h) { this.bounds = { w, h }; }
  shake(amount) { if (G.settings && G.settings.screenShake === false) return; this.trauma = Math.min(1, this.trauma + amount); }
  // Scripted pan (cinematics): world point centred over dur seconds; returns a promise.
  panTo(x, y, dur = 1) {
    if (this.pan && this.pan.res) this.pan.res();
    return new Promise(res => { this.pan = { fx: this.x, fy: this.y, tx: x - this.vw / 2, ty: y - this.vh / 2, t: 0, dur, res, vw0: this.vw, vh0: this.vh }; this.vx = this.vy = 0; });
  }
  release() { if (this.pan) { this.pan.res && this.pan.res(); } this.pan = null; }
  // Clamp the smooth position to the zone; returns a bitmask of clamped axes (1 = x, 2 = y).
  clampToBounds() {
    if (!this.bounds) { this.freeX = this.freeY = true; return 0; }
    const { w, h } = this.bounds; let c = 0;
    if (w <= this.vw) { this.x = (w - this.vw) / 2; c |= 1; }
    else if (this.x <= 0) { this.x = 0; c |= 1; }
    else if (this.x >= w - this.vw) { this.x = w - this.vw; c |= 1; }
    if (h <= this.vh) { this.y = (h - this.vh) / 2; c |= 2; }
    else if (this.y <= 0) { this.y = 0; c |= 2; }
    else if (this.y >= h - this.vh) { this.y = h - this.vh; c |= 2; }
    if (c & 1) this.vx = 0; if (c & 2) this.vy = 0;
    this.freeX = !(c & 1); this.freeY = !(c & 2);
    return c;
  }
  update(dt) {
    this.px = this.x; this.py = this.y; this.time += dt;
    let following = false;
    if (this.pan) {
      const p = this.pan; p.t += dt; const k = easeInOut(Math.min(1, p.t / p.dur));
      this.x = lerp(p.fx, p.tx, k); this.y = lerp(p.fy, p.ty, k); this.vx = this.vy = 0;
      if (p.t >= p.dur && p.res) { p.res(); p.res = null; }
    } else if (this.target) {
      const t = this.target; following = true;
      // look-ahead: lead in the direction of sustained travel; held (not retracted) when slowing/stopped
      const tvx = t.vx || 0, tvy = t.vy || 0, sp = Math.hypot(tvx, tvy), walk = BALANCE.walkSpeed || 72;
      const steering = t.state === undefined || t.state === 'move' || t.state === 'scripted';
      const slowing = sp < this.lastSp - 0.5; this.lastSp = sp;   // decelerating: keep the lead (never retract)
      if (sp > walk * 0.55 && steering) {
        this.moveT += dt;
        if (this.moveT >= LOOK_DELAY && !slowing) { const k = Math.min(1.35, sp / walk) / sp; this.lookT.x = tvx * k * LOOK_X; this.lookT.y = tvy * k * LOOK_Y; }
      } else this.moveT = 0;
      const lk = damp(LOOK_RATE, dt);
      this.look.x += (this.lookT.x - this.look.x) * lk; this.look.y += (this.lookT.y - this.look.y) * lk;
      this.goal(t);
      this.x = smoothDamp(this.x, this._gx, this.vx, this.smoothTime, dt); this.vx = SD.v;
      this.y = smoothDamp(this.y, this._gy, this.vy, this.smoothTime, dt); this.vy = SD.v;
    }
    this.clampToBounds();
    // phase-lock only while freely tracking a target on that axis; blend so the switch is invisible
    const lk = damp(LOCK_RATE, dt);
    this.lockX += ((following && this.freeX ? 1 : 0) - this.lockX) * lk;
    this.lockY += ((following && this.freeY ? 1 : 0) - this.lockY) * lk;
    this.trauma = Math.max(0, this.trauma - dt * 1.6);
  }
  // Interpolated, phase-locked, shaken view for rendering. Sets ox/oy (integer render-target origin incl.
  // margin), qx/qy (device-pixel present shift) and sx/sy (exact visible origin). Returns this.
  view(alpha) {
    let x = this.px + (this.x - this.px) * alpha, y = this.py + (this.y - this.py) * alpha;
    const t = this.target;
    if (t && !this.pan && this.lockTarget && (this.lockX > 0.001 || this.lockY > 0.001)) {
      // same interpolation + rounding the renderer uses for entities (Math.round of the interpolated feet)
      const ix = t.px === undefined ? t.x : t.px + (t.x - t.px) * alpha;
      const iy = t.py === undefined ? t.y : t.py + (t.y - t.py) * alpha;
      x += (Math.round(ix) - ix) * this.lockX; y += (Math.round(iy) - iy) * this.lockY;
      if (this.bounds) {
        const { w, h } = this.bounds;
        if (w > this.vw) x = clamp(x, 0, w - this.vw);
        if (h > this.vh) y = clamp(y, 0, h - this.vh);
      }
    }
    if (this.trauma > 0) {
      // smooth band-limited noise (sum of incommensurate sines), sub-pixel
      const s = this.trauma * this.trauma * SHAKE_PX, tt = this.time + alpha / 60;
      x += s * (Math.sin(tt * 57.1 + 1.3) * 0.55 + Math.sin(tt * 91.7 + 0.2) * 0.3 + Math.sin(tt * 143.3 + 2.1) * 0.15);
      y += s * (Math.sin(tt * 61.3 + 4.1) * 0.55 + Math.sin(tt * 87.9 + 2.7) * 0.3 + Math.sin(tt * 151.1 + 0.6) * 0.15);
    }
    this.setOrigin(x, y);
    return this;
  }
  // Exact visible origin (world px, float) -> integer render-target origin + device-pixel shift.
  setOrigin(x, y) {
    const s = this.scale || 1, M = this.margin;
    const ox = Math.floor(x) - M, oy = Math.floor(y) - M;
    const qx = Math.round((x - ox) * s), qy = Math.round((y - oy) * s);   // in [M*s, (M+1)*s]
    this.ox = ox; this.oy = oy; this.qx = qx; this.qy = qy;
    this.sx = ox + qx / s; this.sy = oy + qy / s;
  }
}
