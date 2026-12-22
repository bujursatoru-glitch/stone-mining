// The simulation without a screen: hits, immunity, refill, checkpoints, coverage.
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { loadLevel } from '../src/data/levels.ts';
import { SHIFT_EVERY } from '../src/sim/enemies.ts';
import { RAGE_TIME, Sim, TANK, type SimInput } from '../src/sim/game.ts';
import { DECK_H } from '../src/sim/layout.ts';

const idle = (s: Sim, o: Partial<SimInput> = {}): SimInput => ({ mx: 0, mz: 0, yaw: s.player.yaw, pitch: 0, fire: false, ...o });
const run = (s: Sim, sec: number, o: Partial<SimInput> = {}): void => { for (let i = 0; i < sec * 60; i++) s.step(1 / 60, idle(s, o)); };
/** A level with no scripted spawns, so each test controls its own enemies. */
async function quiet(id: number, opts = {}): Promise<Sim> {
  const def = await loadLevel(id);
  const s = new Sim({ ...def, areas: def.areas.map(a => ({ ...a, waves: [] })) }, { assist: false, ...opts });
  (s as unknown as { spawnT: number }).spawnT = 1e9;
  return s;
}
const hit = (s: Sim, pig: 1 | 2 | 3 | 4 | 5 | 6, dmg = 1): void => { const t = s.targets()[0]!; s.hitTarget(t, pig, dmg, t.x, t.y, t.z); };

test('warna cocok meluluhkan musuh dalam 3 tembakan pistol dan mewarnai lantai', async () => {
  const s = await quiet(2), e = s.spawn('kelabu', 3, { x: 9, z: 9 });
  e.born = 0;
  hit(s, 3); hit(s, 3);
  assert.equal(e.dead, false);
  hit(s, 3);
  assert.equal(e.dead, true);
  assert.ok(s.coverage() > 0.04, `genangan hanya ${s.coverage()}`);
});

test('warna salah: kebal dan lebih cepat selama 3 detik, lalu normal lagi', async () => {
  const s = await quiet(2), e = s.spawn('kelabu', 3, { x: 9, z: 5 });
  e.born = 0;
  run(s, 1); const slow = Math.hypot(e.vx, e.vz);
  hit(s, 1);
  assert.equal(e.rage, RAGE_TIME); assert.equal(s.stats.wrong, 1);
  hit(s, 3);
  assert.equal(e.fill, 0, 'warna cocok pun tidak mempan selama kebal');
  run(s, 0.4);
  assert.ok(Math.hypot(e.vx, e.vz) > slow * 1.5, 'tidak lebih cepat');
  run(s, RAGE_TIME);
  assert.equal(e.rage, 0);
  hit(s, 3);
  assert.ok(e.fill > 0);
});

test('nyawa musuh sama di level pertama dan terakhir', async () => {
  for (const id of [1, 11]) for (const kind of ['kelabu', 'pelompat', 'tameng', 'bunglon'] as const) {
    const s = await quiet(id), e = s.spawn(kind, 3, { x: 9, z: 9 });
    e.born = 0;
    let n = 0;
    while (!e.dead && n < 20) { hit(s, 3); n++; }
    assert.equal(n, 3, `${kind} di level ${id}`);
  }
});

test('Tameng selalu meminta campuran, Bunglon berganti warna tiap 5 detik', async () => {
  const s = await quiet(6);
  for (let i = 0; i < 40; i++) assert.ok([3, 5, 6].includes(s.randomPig('tameng')));
  const b = s.spawn('bunglon', 1, { x: 5, z: 5 });
  b.born = 0; s.player.inv = 1e9;
  run(s, SHIFT_EVERY - 0.2); assert.equal(b.pig, 1); assert.notEqual(b.next, 1, 'warna berikutnya diberi tahu lebih dulu');
  run(s, 0.4); assert.equal(b.pig, b.next); assert.notEqual(b.pig, 1);
});

test('isi ulang hanya di lantai berwarna', async () => {
  const s = await quiet(1);
  s.tanks = [40, 40, 40];
  run(s, 1); assert.equal(s.tanks[0], 40);
  s.paint.splat(0, s.player.x, 0, s.player.z, 2, 1);
  run(s, 1.5); assert.equal(s.tanks[0], TANK);
});

test('tangki kosong di area abu-abu tidak membuat pemain buntu', async () => {
  const s = await quiet(1);
  s.tanks = [0, 0, 0];
  run(s, 2.5); assert.ok(s.tanks[0] >= 9 && s.tanks[0] <= 12.1);
});

test('campuran memakai setengah dari dua tangki', async () => {
  const s = await quiet(2);
  s.press(1); s.release(1); s.press(2); s.release(2);
  run(s, 0.05, { fire: true });
  const [m, k, b] = s.tanks;
  assert.ok(m! < TANK && Math.abs(m! - k!) < 1e-9 && b === TANK);
});

test('tiga hati habis: ulang dari area terakhir, cat tetap ada', async () => {
  const s = await quiet(1);
  s.paint.splat(0, 9, 0, 9, 3, 1);
  const cov = s.coverage();
  for (let i = 0; i < 3; i++) { s.player.inv = 0; s.hurt(0, 0); }
  assert.equal(s.state, 'lost');
  s.retry();
  assert.deepEqual([s.state, s.hearts, s.area, s.enemies.length], ['play', 3, 0, 0]);
  assert.equal(s.coverage(), cov);
});

test('area selesai di 80%: gerbang terbuka, area berikutnya dimulai saat dimasuki', async () => {
  const s = await quiet(1);
  (s as unknown as { spawnT: number }).spawnT = 0;
  for (let x = 1; x < 18; x += 2) for (let z = 1; z < 22; z += 2) if (s.coverage() < 0.8) s.paint.splat(0, x, 0, z, 1.6, 2);
  run(s, 0.1);
  assert.ok(s.areaDone[0]); assert.equal(s.layout.gates[0]!.solid, false);
  const n = s.layout.areas[1]!;
  s.player.x = n.start.x; s.player.z = n.start.z;
  run(s, 0.1);
  assert.equal(s.area, 1); assert.equal(s.layout.gates[0]!.solid, true, 'gerbang menutup lagi di belakang pemain');
});

test('pemain bisa naik panggung lewat tangga dan tidak bisa menembus gedung', async () => {
  const s = await quiet(4), a = s.info();
  const deck = s.layout.boxes.find(b => b.kind === 'panggung' && b.area === 0)!, stairs = s.layout.boxes.filter(b => b.kind === 'tangga' && b.area === 0);
  const low = stairs.reduce((m, b) => (b.y1 < m.y1 ? b : m)), dx = Math.sign((deck.x0 + deck.x1) / 2 - (low.x0 + low.x1) / 2);
  s.player.x = (low.x0 + low.x1) / 2 - dx * 1.2; s.player.z = (low.z0 + low.z1) / 2;
  run(s, 0.8, { mz: 1, yaw: dx > 0 ? -Math.PI / 2 : Math.PI / 2 });
  assert.ok(Math.abs(s.player.y - DECK_H) < 0.02, `tinggi ${s.player.y}`);
  for (let k = 0; k < 8; k++) run(s, 1.5, { mz: 1, yaw: (k * Math.PI) / 4 });
  assert.ok(s.player.x > a.cx0 * 2 - 0.1 && s.player.x < (a.cx1 + 1) * 2 + 0.1 && s.player.z > a.cz0 * 2 - 0.1 && s.player.z < (a.cz1 + 1) * 2 + 0.1);
});

test('tembak otomatis hanya menarik pelatuk saat warnanya cocok', async () => {
  for (const [pig, fires] of [[1, true], [4, false]] as const) {
    const s = await quiet(1, { autofire: true, touch: true, assist: true });
    const e = s.spawn('papan', pig, { x: s.player.x, z: s.player.z - 6 });
    run(s, 1.5, { yaw: 0, pitch: -0.05 });
    assert.equal(s.stats.shots > 0, fires, `papan ${e.pig}`);
    assert.equal(s.stats.wrong, 0);
  }
});

test('racik santai memperlambat musuh, bukan pemain', async () => {
  const dist = async (slowmix: boolean): Promise<number> => {
    const s = await quiet(1, { slowmix }), e = s.spawn('kelabu', 1, { x: 9, z: 5 });
    e.born = 0; s.press(1);
    const z = e.z; run(s, 0.8);
    return Math.abs(e.z - z);
  };
  assert.ok((await dist(true)) < (await dist(false)) * 0.6);
});
