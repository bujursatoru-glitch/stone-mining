// Sprint, jump, roll, and brush swing: what they do and what they must never allow.
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { loadLevel } from '../src/data/levels.ts';
import { CLIMB, PLAYER_SPEED, ROLL_T, RUN_SPEED, Sim, type SimEvent, type SimInput } from '../src/sim/game.ts';
import { CELL } from '../src/sim/layout.ts';
import { raycast } from '../src/sim/physics.ts';
import { makeRng } from '../src/sim/rng.ts';

const DT = 1 / 60;
const idle = (s: Sim, o: Partial<SimInput> = {}): SimInput => ({ mx: 0, mz: 0, yaw: s.player.yaw, pitch: 0, fire: false, ...o });
/** Hold an input for a while; one-shot keys go down on the first step only. */
function run(s: Sim, sec: number, o: Partial<SimInput> = {}): SimEvent[] {
  const all: SimEvent[] = [];
  for (let i = 0; i < Math.round(sec * 60); i++) {
    s.step(DT, idle(s, i ? { ...o, jump: false, dodge: false, melee: false } : o));
    all.push(...s.events); s.events = [];
  }
  return all;
}
async function quiet(id: number, opts = {}): Promise<Sim> {
  const def = await loadLevel(id);
  const s = new Sim({ ...def, areas: def.areas.map(a => ({ ...a, waves: [] })) }, { assist: false, ...opts });
  (s as unknown as { spawnT: number }).spawnT = 1e9;
  s.events = [];
  return s;
}
const count = (ev: SimEvent[], t: SimEvent['t']): number => ev.filter(e => e.t === t).length;

test('lari cepat hanya ke depan, dan berhenti begitu menembak', async () => {
  const s = await quiet(3);
  run(s, 0.6, { mz: 1, run: true });
  assert.ok(Math.abs(s.player.moving - RUN_SPEED) < 0.3, `${s.player.moving}`);
  run(s, 0.4, { mz: 1, run: true, fire: true });
  assert.ok(Math.abs(s.player.moving - PLAYER_SPEED) < 0.3); assert.ok(s.stats.shots > 0, 'tembakan tidak tertahan oleh lari');
  run(s, 0.8, { mz: -1, run: true });
  assert.ok(s.player.moving < PLAYER_SPEED + 0.3, 'mundur tidak bisa lari cepat');
});

test('lompat: naik lewat 1 m, mendarat lagi, dan tidak bisa dipicu di udara', async () => {
  const s = await quiet(3);
  let top = 0; const ev = run(s, 0.1, { jump: true });
  for (let i = 0; i < 60; i++) { s.step(DT, idle(s, { jump: i === 5 })); ev.push(...s.events); s.events = []; top = Math.max(top, s.player.y); }
  assert.ok(top > 1.05 && top < CLIMB, `puncak ${top}`);
  assert.equal(count(ev, 'jump'), 1); assert.equal(count(ev, 'touchdown'), 1); assert.equal(s.player.y, 0);
});

test('lompat sedikit terlalu awal atau terlambat tetap dihitung', async () => {
  const s = await quiet(3);
  run(s, 0.1, { jump: true });
  while (s.player.vy > -6.2 || s.player.y > 0.5) run(s, DT);
  assert.equal(count(run(s, 0.3, { jump: true }), 'jump'), 1, 'ditekan sesaat sebelum mendarat');
  run(s, 1);
  const crate = s.layout.boxes.find(b => b.kind === 'peti' && b.area === 0)!;
  const p = s.player; p.x = crate.x0 + 0.2; p.z = (crate.z0 + crate.z1) / 2; p.y = crate.y1; p.grounded = true; run(s, 0.1);
  while (p.grounded) run(s, DT, { mx: -1, yaw: 0 });
  run(s, 0.03, { mx: -1, yaw: 0 });
  assert.equal(count(run(s, 0.05, { jump: true, yaw: 0 }), 'jump'), 1, 'ditekan sesaat setelah lewat tepi');
});

test('peti bisa dinaiki dengan melompat, kios tidak', async () => {
  for (const [id, area, kind, ok] of [[3, 0, 'peti', true], [6, 0, 'kios', false]] as const) {
    const s = await quiet(id), b = s.layout.boxes.find(q => q.kind === kind && q.area === area)!;
    const p = s.player, cx = (b.x0 + b.x1) / 2, cz = (b.z0 + b.z1) / 2;
    // approach from whichever side is open
    const side = ([[0, 1], [0, -1], [1, 0], [-1, 0]] as const).find(([x, z]) => { const px = x ? (x > 0 ? b.x1 : b.x0) + x * 1.4 : cx, pz = z ? (z > 0 ? b.z1 : b.z0) + z * 1.4 : cz; return !s.near.some(q => q.solid && px > q.x0 - 0.5 && px < q.x1 + 0.5 && pz > q.z0 - 0.5 && pz < q.z1 + 0.5); })!;
    p.x = side[0] ? (side[0] > 0 ? b.x1 : b.x0) + side[0] * 1.4 : cx; p.z = side[1] ? (side[1] > 0 ? b.z1 : b.z0) + side[1] * 1.4 : cz;
    const yaw = Math.atan2(side[0], side[1]);
    let top = 0;
    for (let i = 0; i < 90; i++) { s.step(DT, idle(s, { mz: 1, yaw, jump: i % 40 === 0 })); if (p.grounded) top = Math.max(top, p.y); }
    assert.equal(top > 0.9, ok, `${kind}: berdiri di ${top}`);
  }
});

test('berguling: kebal sesaat, menjauh lebih dari 2,5 m, lalu ada jeda', async () => {
  const s = await quiet(1), p = s.player, x = p.x, z = p.z;
  s.step(DT, idle(s, { dodge: true, mz: 1 })); s.events = [];
  s.hurt(p.x + 1, p.z); assert.equal(s.hearts, 3); assert.equal(count(s.events, 'evade'), 1);
  run(s, ROLL_T);
  assert.ok(Math.hypot(p.x - x, p.z - z) > 2.5, `hanya ${Math.hypot(p.x - x, p.z - z)}`);
  assert.equal(count(run(s, 0.2, { dodge: true }), 'roll'), 0, 'belum boleh berguling lagi');
  s.hurt(p.x + 1, p.z); assert.equal(s.hearts, 2, 'setelah berguling pemain bisa terluka lagi');
  run(s, 1); assert.equal(count(run(s, 0.1, { dodge: true }), 'roll'), 1);
});

test('gelombang kejut bisa dilompati, batu jatuh tidak', async () => {
  for (const fall of [false, true]) {
    const s = await quiet(3), p = s.player;
    s.marks.push({ x: p.x, y: 0, z: p.z, r: 3, t: 0, delay: 0.25, fall, done: false });
    run(s, 0.5, { jump: true });
    assert.equal(s.hearts, fall ? 2 : 3);
  }
});

test('sapuan: mengikuti aturan warna, jalan dengan tangki kosong, dan menepis abu', async () => {
  const s = await quiet(3), p = s.player;
  const put = (pig: 1 | 4) => { s.enemies = []; const e = s.spawn('kelabu', pig, { x: p.x, z: p.z - 1.5 }); e.born = 0; e.cool = 9; return e; };
  s.tanks = [0, 0, 0];
  const e = put(1);
  run(s, 0.3, { yaw: 0, melee: true }); assert.ok(e.fill > 0.3 && e.fill < 0.4, `${e.fill}`);
  run(s, 0.5);
  const w = put(4);
  run(s, 0.3, { yaw: 0, melee: true }); assert.ok(w.rage > 0 && w.fill === 0, 'warna salah tetap membuat kebal');
  s.enemies = []; run(s, 0.6);
  s.ash.push({ x: p.x, y: 1, z: p.z - 3, vx: 0, vy: 0, vz: 8, life: 3, r: 0.3 });
  run(s, 0.05, { yaw: 0 });
  const ev = run(s, 0.4, { yaw: 0, melee: true });
  assert.equal(count(ev, 'parry'), 1); assert.equal(s.hearts, 3);
});

test('menembak dengan tangki kosong di dekat musuh berubah menjadi sapuan', async () => {
  const s = await quiet(3), p = s.player, e = s.spawn('kelabu', 1, { x: p.x, z: p.z - 1.4 });
  e.born = 0; e.cool = 9; s.tanks = [0, 0, 0];
  const ev = run(s, 0.3, { yaw: 0, fire: true });
  assert.equal(count(ev, 'swipe'), 1); assert.ok(e.fill > 0.3);
});

test('gerak acak dengan lompat dan guling tidak pernah keluar dari area atau menembus kotak', async () => {
  for (let id = 1; id <= 12; id++) {
    const s = await quiet(id), a = s.info(), r = makeRng(id), p = s.player;
    let mx = 0, mz = 1, yaw = 0;
    for (let i = 0; i < 60 * 45; i++) {
      if (i % 25 === 0) { mx = r() * 2 - 1; mz = r() * 2 - 1; yaw = r() * 6.28; }
      s.player.inv = 1; s.step(DT, { mx, mz, yaw, pitch: 0, fire: false, run: r() < 0.5, jump: r() < 0.08, dodge: r() < 0.03 });
      s.events = [];
      // the closed gate sits up to a metre outside the last row of cells
      const m = Math.abs(p.x - a.exit!.x) < 1.1 && a.exit!.dz || Math.abs(p.z - a.exit!.z) < 1.1 && a.exit!.dx ? 0.8 : 0;
      assert.ok(p.x > a.cx0 * CELL - m && p.x < (a.cx1 + 1) * CELL + m && p.z > a.cz0 * CELL - m && p.z < (a.cz1 + 1) * CELL + m, `level ${id}: keluar di ${p.x.toFixed(1)}, ${p.z.toFixed(1)}, tinggi ${p.y.toFixed(1)}`);
      assert.ok(p.y >= 0 && p.y < 3, `tinggi ${p.y}`);
      if (p.grounded) assert.ok(p.y <= CLIMB);
      const bad = s.near.find(b => b.solid && b.y1 > p.y + 0.46 && b.y0 < p.y + 1 && p.x > b.x0 + 0.02 && p.x < b.x1 - 0.02 && p.z > b.z0 + 0.02 && p.z < b.z1 - 0.02);
      assert.ok(!bad, `level ${id}: di dalam ${bad?.kind}`);
    }
  }
});

test('kamera tidak melonjak saat menaiki tangga', async () => {
  const s = await quiet(4), low = s.layout.boxes.filter(b => b.kind === 'tangga' && b.area === 0).reduce((m, b) => (b.y1 < m.y1 ? b : m)), deck = s.layout.boxes.find(b => b.kind === 'panggung' && b.area === 0)!;
  const dx = Math.sign((deck.x0 + deck.x1) / 2 - (low.x0 + low.x1) / 2);
  s.player.x = (low.x0 + low.x1) / 2 - dx * 1.2; s.player.z = (low.z0 + low.z1) / 2; run(s, 0.05);
  let last = s.cam.py, worst = 0;
  for (let i = 0; i < 60; i++) { s.step(DT, idle(s, { mz: 1, yaw: dx > 0 ? -Math.PI / 2 : Math.PI / 2 })); worst = Math.max(worst, Math.abs(s.cam.py - last)); last = s.cam.py; }
  assert.ok(s.player.y > 1); assert.ok(worst < 0.12, `lonjakan ${worst.toFixed(2)} m per langkah`);
});

test('melepas tombol cat saat jeda tidak membuatnya tersangkut', async () => {
  const s = await quiet(3);
  s.press(1); s.releaseAll(); // the key-up happened while the game was paused
  run(s, 3); s.press(2);
  assert.equal(s.mixer.color, 2);
});

test('sinar: memilih dinding terdekat dengan arah permukaan yang benar', async () => {
  const s = await quiet(3), a = s.info(), h = raycast(s.near, (a.cx0 + 4) * CELL, 1, (a.cz1 - 0.5) * CELL, 0, 0, 1, 60)!;
  assert.ok(h.box && h.nz === -1 && h.nx === 0 && h.ny === 0);
  assert.equal(raycast(s.near, 5, 2, 5, 0, -1, 0, 9)!.ny, 1);
});
