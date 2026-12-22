import type { Pig } from './colors.ts';
import type { Sim } from './game.ts';
import { CELL } from './layout.ts';
import type { EnemyKind } from './level.ts';
import { groundAt, moveBody, type Body } from './physics.ts';
import type { Rng } from './rng.ts';

export const SHIFT_EVERY = 5;
/** The chameleon shows its next recipe this long before it changes. */
export const SHIFT_WARN = 1.2;

export interface Enemy extends Body {
  id: number;
  /** Where it stood before the last step, so screens faster than the simulation can draw in between. */
  px: number; py: number; pz: number;
  kind: EnemyKind;
  pig: Pig;
  next: Pig;
  shiftT: number;
  fill: number;
  rage: number;
  yaw: number;
  /** Seconds left of the rise-from-ash intro; cannot act or be hit. */
  born: number;
  state: 'move' | 'wind' | 'act' | 'rest';
  st: number;
  cool: number;
  flash: number;
  /** Seconds left of the pose that shrugs off a hit. */
  guard: number;
  hitR: number;
  dead: boolean;
  jump: { x0: number; y0: number; z0: number; x1: number; y1: number; z1: number; t: number; T: number } | null;
  dx: number;
  dz: number;
  side: number;
}

const STAT: Record<EnemyKind, { speed: number; r: number; h: number; hitR: number }> = {
  kelabu: { speed: 1.9, r: 0.5, h: 1.5, hitR: 0.72 },
  pelompat: { speed: 0, r: 0.45, h: 1.7, hitR: 0.72 },
  tameng: { speed: 1.5, r: 0.7, h: 1.7, hitR: 0.95 },
  bunglon: { speed: 2.1, r: 0.55, h: 1.3, hitR: 0.8 },
  papan: { speed: 0, r: 0.6, h: 2.2, hitR: 0.85 },
};

export function makeEnemy(id: number, kind: EnemyKind, pig: Pig, x: number, z: number, rng: Rng): Enemy {
  const s = STAT[kind];
  return {
    id, kind, pig, next: pig, shiftT: SHIFT_EVERY, fill: 0, rage: 0, yaw: 0, born: kind === 'papan' ? 0 : 0.8, state: 'move', st: 0, cool: 0.6 + rng() * 0.8,
    flash: 0, guard: 0, hitR: s.hitR, dead: false, jump: null, dx: 0, dz: 0, side: rng() < 0.5 ? -1 : 1,
    px: x, py: 0, pz: z, x, y: 0, z, vx: 0, vy: 0, vz: 0, r: s.r, h: s.h, grounded: true,
  };
}

const turn = (a: number, b: number, k: number): number => a + Math.atan2(Math.sin(b - a), Math.cos(b - a)) * k;

export function stepEnemy(sim: Sim, e: Enemy, dt: number): void {
  e.rage = Math.max(0, e.rage - dt);
  e.flash = Math.max(0, e.flash - dt);
  e.guard = Math.max(0, e.guard - dt);
  if (e.born > 0) { e.born -= dt; return; }
  if (e.kind === 'papan') return;
  const p = sim.player, st = STAT[e.kind];
  const dx = p.x - e.x, dz = p.z - e.z, dist = Math.hypot(dx, dz) || 1e-3;
  const fast = e.rage > 0 ? 1.9 : 1;
  e.cool -= dt * fast;
  e.st -= dt * fast;
  let wx = 0, wz = 0;

  /** Walk toward the player: straight when the way is clear, otherwise along the flow field. */
  const chase = (speed: number): void => {
    const direct = dist < 2.5 || (Math.abs(p.y - e.y) < 0.4 && sim.visible(e.x, e.y + 0.7, e.z, p.x, p.y + 0.7, p.z));
    const d = direct ? [dx / dist, dz / dist] as const : sim.flow.dir(e.x, e.z) ?? [dx / dist, dz / dist] as const;
    wx = d[0] * speed; wz = d[1] * speed;
  };
  const touch = (range: number): void => { if (dist < range && Math.abs(p.y - e.y) < 1.2) sim.hurt(e.x, e.z); };

  switch (e.kind) {
    case 'kelabu':
      if (e.state === 'move') {
        chase(st.speed * fast);
        if (dist < 1.55 && e.cool <= 0 && Math.abs(p.y - e.y) < 1.2) { e.state = 'wind'; e.st = 0.5; sim.emit({ t: 'swing', x: e.x, y: e.y, z: e.z }); }
      } else if (e.state === 'wind') {
        if (e.st <= 0) { e.state = 'act'; e.st = 0.18; e.dx = dx / dist; e.dz = dz / dist; }
      } else if (e.state === 'act') {
        wx = e.dx * 7; wz = e.dz * 7;
        touch(1.15);
        if (e.st <= 0) { e.state = 'rest'; e.st = 0.7; }
      } else if (e.st <= 0) { e.state = 'move'; e.cool = 0.5; }
      break;
    case 'pelompat':
      stepHopper(sim, e, dt, fast, dist, dx, dz);
      break;
    case 'tameng':
      if (e.state === 'move') {
        chase(st.speed * fast);
        if (dist < 7 && dist > 1.5 && e.cool <= 0 && Math.abs(p.y - e.y) < 0.5 && sim.visible(e.x, e.y + 0.6, e.z, p.x, p.y + 0.6, p.z)) { e.state = 'wind'; e.st = 0.75; sim.emit({ t: 'swing', x: e.x, y: e.y, z: e.z }); }
        else touch(1.2);
      } else if (e.state === 'wind') {
        if (e.st <= 0) { e.state = 'act'; e.st = 0.6; e.dx = dx / dist; e.dz = dz / dist; sim.emit({ t: 'dash', x: e.x, y: e.y, z: e.z }); }
      } else if (e.state === 'act') {
        wx = e.dx * 9.5; wz = e.dz * 9.5;
        touch(1.3);
        if (e.st <= 0) { e.state = 'rest'; e.st = 1.4; }
      } else if (e.st <= 0) { e.state = 'move'; e.cool = 1.8; }
      break;
    case 'bunglon': {
      e.shiftT -= dt;
      if (e.shiftT <= SHIFT_WARN && e.next === e.pig) {
        const pool = sim.def.colors.filter(c => c !== e.pig);
        e.next = pool[Math.floor(sim.rng() * pool.length)]!;
      }
      if (e.shiftT <= 0) { e.pig = e.next; e.shiftT = SHIFT_EVERY; sim.emit({ t: 'shift', x: e.x, y: e.y, z: e.z }); }
      const los = sim.visible(e.x, e.y + 0.9, e.z, p.x, p.y + 1, p.z);
      if (e.state === 'move') {
        if (!los || dist > 11) chase(st.speed * fast);
        else {
          const away = dist < 6 ? -1 : 0, s = st.speed * fast * 0.8;
          wx = (dx / dist) * away * s - (dz / dist) * e.side * s; wz = (dz / dist) * away * s + (dx / dist) * e.side * s;
          if (sim.rng() < dt * 0.4) e.side = -e.side;
        }
        if (los && dist < 14 && e.cool <= 0) { e.state = 'wind'; e.st = 0.55; }
      } else if (e.state === 'wind') {
        if (e.st <= 0) {
          const v = 8.5, y = e.y + 0.9, dy = p.y + 0.9 - y, l = Math.hypot(dx, dy, dz) || 1;
          sim.ash.push({ x: e.x + (dx / dist) * 0.7, y, z: e.z + (dz / dist) * 0.7, vx: (dx / l) * v, vy: (dy / l) * v, vz: (dz / l) * v, life: 3, r: 0.28 });
          sim.emit({ t: 'spit', x: e.x, y, z: e.z });
          e.state = 'move'; e.cool = 2.6;
        }
      }
      break;
    }
  }
  if (e.kind === 'pelompat') return;
  // keep enemies from stacking into one blob
  for (const o of sim.enemies) {
    if (o === e || o.born > 0) continue;
    const ox = e.x - o.x, oz = e.z - o.z, od = Math.hypot(ox, oz), min = e.r + o.r + 0.25;
    if (od < min && od > 1e-3) { wx += (ox / od) * (min - od) * 6; wz += (oz / od) * (min - od) * 6; }
  }
  const k = 1 - Math.exp(-10 * dt);
  e.vx += (wx - e.vx) * k; e.vz += (wz - e.vz) * k;
  moveBody(sim.near, e, dt);
  e.yaw = turn(e.yaw, Math.atan2(-dx, -dz), 1 - Math.exp(-7 * dt));
}

function stepHopper(sim: Sim, e: Enemy, dt: number, fast: number, dist: number, dx: number, dz: number): void {
  const p = sim.player;
  if (e.jump) {
    const j = e.jump;
    j.t += dt * Math.min(fast, 1.35);
    const k = Math.min(1, j.t / j.T), x = j.x0 + (j.x1 - j.x0) * k, z = j.z0 + (j.z1 - j.z0) * k;
    e.vx = (x - e.x) / Math.max(dt, 1e-4); e.vz = (z - e.z) / Math.max(dt, 1e-4);
    e.x = x; e.z = z;
    e.y = j.y0 + (j.y1 - j.y0) * k + Math.sin(k * Math.PI) * 2.1;
    if (k >= 1) {
      e.jump = null; e.y = j.y1; e.vx = e.vz = 0; e.cool = 0.95;
      sim.emit({ t: 'land', x: e.x, y: e.y, z: e.z, r: 1.3 });
      if (Math.hypot(p.x - e.x, p.z - e.z) < 1.45 && Math.abs(p.y - e.y) < 1) sim.hurt(e.x, e.z);
    }
    return;
  }
  e.yaw = turn(e.yaw, Math.atan2(-dx, -dz), 1 - Math.exp(-9 * dt));
  if (e.cool > 0) return;
  // perches (crates, decks) near the way to the player are preferred landing spots
  const step = Math.min(dist, 5.5), ax = e.x + (dx / dist) * step, az = e.z + (dz / dist) * step;
  let best = -Infinity, tx = e.x, ty = e.y, tz = e.z;
  const a = sim.info();
  for (let i = 0; i < 14; i++) {
    const x = i === 0 ? ax : ax + (sim.rng() - 0.5) * 7, z = i === 0 ? az : az + (sim.rng() - 0.5) * 7;
    if (x < a.cx0 * CELL + 0.8 || z < a.cz0 * CELL + 0.8 || x > (a.cx1 + 1) * CELL - 0.8 || z > (a.cz1 + 1) * CELL - 0.8) continue;
    const d = Math.hypot(x - e.x, z - e.z);
    if (d < 1.2 || d > 7) continue;
    const g = groundAt(sim.near, x, z, 0.4, 1.4);
    if (sim.near.some(b => b.solid && b.y1 > g + 0.1 && x > b.x0 - 0.5 && x < b.x1 + 0.5 && z > b.z0 - 0.5 && z < b.z1 + 0.5)) continue;
    const toP = Math.hypot(p.x - x, p.z - z);
    const score = (g > 0.8 ? 2.2 : 0) - Math.abs(toP - 1) * 0.8 + sim.rng();
    if (score > best) { best = score; tx = x; ty = g; tz = z; }
  }
  if (best === -Infinity) { e.cool = 0.3; return; }
  e.jump = { x0: e.x, y0: e.y, z0: e.z, x1: tx, y1: ty, z1: tz, t: 0, T: 0.8 };
  sim.emit({ t: 'leap', x: e.x, y: e.y, z: e.z });
}
