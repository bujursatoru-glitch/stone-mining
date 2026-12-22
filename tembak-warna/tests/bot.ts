// A player stand-in: sees only what a player sees (symbols, walls, paint) and reacts with human-like delays.
import { recipe, type Base } from '../src/sim/colors.ts';
import { Sim, type SimInput, type Target } from '../src/sim/game.ts';
import { FlowField } from '../src/sim/nav.ts';
import { makeRng } from '../src/sim/rng.ts';

export interface BotOpts { react: number; aimErr: number; turn: number }
export const AVERAGE: BotOpts = { react: 0.45, aimErr: 0.045, turn: 5 };

const wrap = (a: number): number => Math.atan2(Math.sin(a), Math.cos(a));

export class Bot {
  readonly sim: Sim;
  readonly o: BotOpts;
  yaw: number;
  pitch = 0;
  private rng = makeRng(77);
  private presses: { at: number; b: Base }[] = [];
  private focus: unknown = null;
  private focusT = 0;
  private wantPig = 0;
  private flow: FlowField;
  private flowArea = 0;
  private ex = 0;
  private ey = 0;
  private strafe = 1;

  constructor(sim: Sim, o: BotOpts = AVERAGE) {
    this.sim = sim; this.o = o; this.yaw = sim.player.yaw;
    this.flow = new FlowField(sim.layout, sim.info());
  }

  private walkTo(x: number, z: number): [number, number] {
    const s = this.sim, p = s.player;
    if (this.flowArea !== s.area) { this.flow = new FlowField(s.layout, s.info()); this.flowArea = s.area; }
    this.flow.target(x, z);
    const d = this.flow.dir(p.x, p.z);
    if (d) return d;
    const dx = x - p.x, dz = z - p.z, l = Math.hypot(dx, dz);
    return l < 0.3 ? [0, 0] : [dx / l, dz / l];
  }

  private wantColor(pig: number): void {
    const s = this.sim;
    if (this.wantPig === pig && (this.presses.length || s.mixer.color === pig)) return;
    this.wantPig = pig;
    if (s.mixer.color === pig) { this.presses = []; return; }
    const parts = recipe(pig as 1);
    // a base right after another press would mix, so press it twice in that case
    if (parts.length === 1 && s.mixer.last !== 0 && s.mixer.last !== parts[0] && s.time + this.o.react - s.mixer.lastAt < 1) parts.push(parts[0]!);
    this.presses = parts.map((b, i) => ({ at: s.time + this.o.react + i * 0.22, b }));
  }

  think(dt: number): SimInput {
    const s = this.sim, p = s.player;
    while (this.presses.length && this.presses[0]!.at <= s.time) { const q = this.presses.shift()!; s.press(q.b); s.release(q.b); }
    const eye = p.y + 1.5;
    const all = s.targets().filter(t => !t.hidden);
    let best: Target | null = null, bd = Infinity;
    for (const t of all) {
      const d = Math.hypot(t.x - p.x, t.z - p.z);
      if (d > 24 || !s.visible(p.x, eye, p.z, t.x, t.y, t.z)) continue;
      const score = d + (t.ref.rage > 0 ? 8 : 0) - (t.ref === this.focus ? 3 : 0);
      if (score < bd) { bd = score; best = t; }
    }
    if ((best?.ref ?? null) !== this.focus) { this.focus = best?.ref ?? null; this.focusT = 0; this.strafe = this.rng() < 0.5 ? -1 : 1; } else this.focusT += dt;
    if (this.rng() < dt * 3) { this.ex = (this.rng() - 0.5) * 2 * this.o.aimErr; this.ey = (this.rng() - 0.5) * this.o.aimErr; }

    let wx = 0, wz = 0, ty = this.yaw, tp = 0, fire = false;
    const low = Math.min(...s.tanks) < 14;
    const marker = s.tutorial?.marker;
    if (marker) {
      [wx, wz] = this.walkTo(marker.x, marker.z);
      ty = Math.atan2(-wx, -wz);
    } else if (best) {
      this.wantColor(best.pig);
      const dx = best.x - s.cam.px, dz = best.z - s.cam.pz, d = Math.hypot(dx, dz);
      ty = Math.atan2(-dx, -dz) + this.ex; tp = Math.atan2(best.y - s.cam.py, d) + this.ey;
      fire = s.mixer.color === best.pig && best.ref.rage <= 0 && !this.presses.length && this.focusT > this.o.react * 0.6 && Math.abs(wrap(ty - this.yaw)) < 0.12;
      const ux = dx / (d || 1), uz = dz / (d || 1);
      const back = d < 5 ? -1 : d > 9 ? 0.7 : 0;
      wx = ux * back - uz * this.strafe * 0.8; wz = uz * back + ux * this.strafe * 0.8;
      if (this.rng() < dt * 0.7) this.strafe = -this.strafe;
    } else if (s.areaDone[s.area]) {
      const n = s.layout.areas[s.area + 1], e = s.info().exit;
      if (n && e) {
        const near = Math.hypot(e.x - p.x, e.z - p.z) < 3.2;
        if (near) { const dx = n.entrance.x - p.x, dz = n.entrance.z - p.z, l = Math.hypot(dx, dz) || 1; const side = Math.abs(e.dx) ? e.z - p.z : e.x - p.x;
          wx = e.dx ? dx / l : Math.sign(side) * Math.min(1, Math.abs(side) * 3); wz = e.dz ? dz / l : Math.sign(side) * Math.min(1, Math.abs(side) * 3);
          if (Math.abs(side) < 0.4) { wx = dx / l; wz = dz / l; } }
        else [wx, wz] = this.walkTo(e.x - e.dx * 2, e.z - e.dz * 2);
        ty = Math.atan2(-wx, -wz);
      }
    } else {
      const teach = s.tutorial?.step_?.id;
      const g = s.paint.nearestGray(s.area, p.x - Math.sin(this.yaw) * 2.5, p.z - Math.cos(this.yaw) * 2.5);
      if (g && (!s.tutorial || teach === 'lantai')) {
        const dx = g.x - s.cam.px, dz = g.z - s.cam.pz, d = Math.hypot(dx, dz);
        ty = Math.atan2(-dx, -dz) + this.ex; tp = Math.atan2(g.y - s.cam.py, Math.max(d, 0.8));
        const see = s.visible(s.cam.px, s.cam.py, s.cam.pz, g.x, g.y + 0.1, g.z);
        fire = see && d < 9 && Math.abs(wrap(ty - this.yaw)) < 0.2 && !low;
        if (!see || d > 4) [wx, wz] = this.walkTo(g.x, g.z);
        
      }
    }
    const lesson = s.tutorial?.step_?.id === 'lantai' && s.stats.shots > 14;
    if (lesson) fire = false;
    if ((low || lesson) && !s.areaDone[s.area]) {
      const w = this.nearestPaint();
      if (w) { [wx, wz] = this.walkTo(w.x, w.z); if (s.refilling || Math.min(...s.tanks) < 6) fire = false; }
    }
    for (const m of s.marks) {
      const dx = p.x - m.x, dz = p.z - m.z, d = Math.hypot(dx, dz);
      if (d < m.r + 0.8) { const k = 1 / Math.max(d, 0.01); wx = d < 0.05 ? 1 : dx * k; wz = d < 0.05 ? 0 : dz * k; }
    }
    for (const a of s.ash) {
      const dx = p.x - a.x, dz = p.z - a.z, d = Math.hypot(dx, dz);
      if (d < 5 && a.vx * dx + a.vz * dz > 0) { const side = Math.sign(a.vx * dz - a.vz * dx) || 1, v = Math.hypot(a.vx, a.vz) || 1; wx = (-a.vz / v) * side; wz = (a.vx / v) * side; }
    }
    const k = 1 - Math.exp(-this.o.turn * dt * 2);
    this.yaw += wrap(ty - this.yaw) * k;
    this.pitch += (Math.max(-1.1, Math.min(0.8, tp)) - this.pitch) * k;
    const c = Math.cos(this.yaw), sn = Math.sin(this.yaw);
    const t = s.tutorial, lively = t?.step_?.id === 'lincah' && p.grounded && p.roll <= 0 && this.rng() < dt * 2;
    return { mx: wx * c - wz * sn, mz: -(wx * sn + wz * c), yaw: this.yaw, pitch: this.pitch, fire, jump: lively && !t!.jumped, dodge: lively && t!.jumped };
  }

  private nearestPaint(): { x: number; z: number } | null {
    const s = this.sim, p = s.player;
    for (let r = 0; r < 9; r += 0.5) for (let i = 0; i < 12; i++) {
      const x = p.x + Math.cos(i * 0.5236) * r, z = p.z + Math.sin(i * 0.5236) * r;
      if (s.paint.isPainted(s.area, x, 0, z)) return { x, z };
      if (r === 0) break;
    }
    return null;
  }
}

export interface BotRun { won: boolean; time: number; deaths: number; wrong: number; shots: number; perArea: number[]; stuckArea: number; cover: number; hurts: number }

/** Play a level to the end (retrying after losses) or give up after `limit` simulated seconds. */
export function playLevel(sim: Sim, limit = 900, o: BotOpts = AVERAGE): BotRun {
  let bot = new Bot(sim, o);
  const dt = 1 / 60, perArea: number[] = [];
  let mark = 0, clock = 0, hurts = 0;
  while (clock < limit) {
    clock += dt;
    sim.step(dt, bot.think(dt));
    for (const e of sim.events) {
      if (e.t === 'areaDone') { perArea.push(Math.round(sim.time - mark)); mark = sim.time; }
      if (e.t === 'hurt') hurts++;
      if (e.t === 'lose') { sim.retry(); bot = new Bot(sim, o); break; }
    }
    sim.events.length = 0; sim.paint.queue.length = 0;
    if (sim.state === 'won') break;
  }
  return { won: sim.state === 'won', time: Math.round(sim.time), deaths: sim.stats.deaths, wrong: sim.stats.wrong, shots: sim.stats.shots, perArea, stuckArea: sim.area, cover: +sim.coverage().toFixed(3), hurts };
}
