import { Sim, type SimInput } from './sim/game.ts';
import { CELL } from './sim/layout.ts';
import { raycast } from './sim/physics.ts';
import type { Pig } from './sim/colors.ts';
import type { View } from './view/stage.ts';

const clamp = (v: number, a: number, b: number): number => Math.max(a, Math.min(b, v));
const turn = (a: number, b: number): number => Math.atan2(Math.sin(b - a), Math.cos(b - a));

/** Title screen: Rona stands in the player's current world and really paints it, with the same simulation as the game. */
export class Demo {
  readonly sim: Sim;
  /** `judul`: at work beside the logo. `lemari`: close up, turned by hand. */
  mode: 'judul' | 'lemari' = 'judul';
  spin = 0;
  private yaw = 0;
  private pitch = 0;
  private face = 0;
  private t = 0;
  private act = 0;
  private goal = { yaw: 0, pitch: 0, fire: false, until: 1.5 };
  private zoom = 0;

  constructor(sim: Sim) {
    this.sim = sim;
    sim.opts.demo = true;
    const a = sim.info(), p = sim.player, mx = (a.cx0 + a.cx1 + 1) * CELL / 2, mz = (a.cz0 + a.cz1 + 1) * CELL / 2;
    // stand near the middle where the camera has room in front and the city fills the back
    let best = -Infinity;
    for (let x = a.cx0; x <= a.cx1; x++) for (let z = a.cz0; z <= a.cz1; z++) {
      const px = (x + 0.5) * CELL, pz = (z + 0.5) * CELL;
      if (sim.near.some(b => b.solid && px > b.x0 - 0.9 && px < b.x1 + 0.9 && pz > b.z0 - 0.9 && pz < b.z1 + 0.9)) continue;
      for (let i = 0; i < 12; i++) {
        const w = (i / 12) * Math.PI * 2, far = (d: number, h: number): number => raycast(sim.near, px, h, pz, -Math.sin(w + d), 0, -Math.cos(w + d), 24)?.t ?? 24;
        const room = Math.min(far(0, 1.1), far(0.35, 1.1), far(-0.35, 1.1)), back = far(Math.PI, 1.6), side = Math.min(far(Math.PI + 0.6, 1.6), far(Math.PI - 0.6, 1.6));
        const s = Math.min(room, 6) * 2 - Math.abs(back - 8) * 0.5 - Math.abs(side - 9) * 0.25 - Math.hypot(px - mx, pz - mz) * 0.12;
        if (s > best) { best = s; p.x = px; p.z = pz; this.face = w; }
      }
    }
    this.yaw = this.face + 0.35; p.yaw = this.yaw;
  }

  /** What to do next: paint the wall behind, show a new colour, look at the camera. */
  private plan(): void {
    const n = this.act++ % 4, r = Math.random;
    this.goal = n === 0 ? { yaw: this.face + 0.3, pitch: 0, fire: false, until: this.t + 3.6 }
      : { yaw: this.face + (n === 2 ? -1.35 : 2.2 + n * 0.45) + (r() - 0.5) * 0.7, pitch: n === 3 ? 0.12 : -0.18 - r() * 0.25, fire: true, until: this.t + 2 };
    if (this.goal.fire) { const c = this.sim.def.colors, pig = c[Math.floor(r() * c.length)] as Pig; this.sim.mixer.set(pig); this.sim.tanks = [100, 100, 100]; }
  }

  step(dt: number): void {
    this.t += dt;
    const show = this.mode === 'lemari';
    if (!show && this.t > this.goal.until) this.plan();
    const g = this.goal, want = show ? this.face + this.spin : g.yaw, k = 1 - Math.exp(-(show ? 9 : 5) * dt), off = turn(this.yaw, want);
    this.yaw += off * k; this.pitch += ((show ? 0 : g.pitch) - this.pitch) * k;
    // sweep a little while firing, so the paint spreads instead of piling up
    const fire = !show && g.fire && Math.abs(off) < 0.25 && this.t < g.until - 0.5 && this.sim.paint.log.length < 900;
    const inp: SimInput = { mx: 0, mz: 0, yaw: this.yaw + (fire ? Math.sin(this.t * 3.1) * 0.22 : 0), pitch: this.pitch, fire };
    this.sim.step(dt, inp);
    this.sim.stats.shots = 0;
    this.zoom += ((show ? 1 : 0) - this.zoom) * (1 - Math.exp(-5 * dt));
  }

  /** Camera in front of Rona; the figure sits in the free half of the screen beside the text. */
  view(width: number, height: number): View {
    const p = this.sim.player, z = this.zoom, tall = width < height, d = (tall ? 5.4 : 4.5) - z * (tall ? 1 : 1.1), a = this.face + Math.sin(this.t * 0.11) * 0.16 * (1 - z);
    const fx = -Math.sin(a), fz = -Math.cos(a), rx = -Math.cos(a), rz = Math.sin(a); // r: right-hand side of the picture
    const hit = raycast(this.sim.near, p.x, 1.2, p.z, fx, 0, fz, d + 0.3), D = Math.max(1.6, Math.min(d, hit ? hit.t - 0.3 : d));
    const off = tall ? 0 : -clamp(width / height - 0.7, 0.4, 1.3) * 1.05 * (D / 4.5), h = 1.28 + (1 - z) * 0.12, low = tall ? 1.05 + (1 - z) * 0.55 : 0.98;
    return { pitch: this.pitch, aiming: this.goal.fire && this.mode === 'judul', orbit: { x: p.x + fx * D + rx * off, y: h, z: p.z + fz * D + rz * off, tx: p.x + rx * off, ty: low, tz: p.z + rz * off } };
  }
}
