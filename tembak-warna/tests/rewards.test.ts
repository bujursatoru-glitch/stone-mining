// Drops, outfits, old saves, the title scene, and the small rules added with them.
import assert from 'node:assert/strict';
import { test } from 'node:test';
import * as THREE from 'three';
import { loadLevel, LEVEL_COUNT } from '../src/data/levels.ts';
import { outfit, OUTFITS } from '../src/data/looks.ts';
import { Demo } from '../src/demo.ts';
import { cleanProgress, decodeProgress, DROP, dropCount, dropsOf, earned, encodeProgress, freshProgress } from '../src/platform/store.ts';
import { Sim } from '../src/sim/game.ts';
import { Particles } from '../src/view/fx.ts';
import { Life } from '../src/view/life.ts';
import { Bot } from './bot.ts';

test('tetes: tamat, tanpa mengulang, paling banyak 3 warna salah', () => {
  assert.equal(earned(0, 0), DROP.done | DROP.clean | DROP.exact);
  assert.equal(earned(1, 3), DROP.done | DROP.exact);
  assert.equal(earned(0, 4), DROP.done | DROP.clean);
  assert.equal(earned(5, 50), DROP.done);
});

test('simpanan lama tanpa tetes tetap utuh, dan setiap level tamat dihitung satu tetes', () => {
  const old = { v: 1, tutorial: true, best: { 1: 93.2, 2: 120, 3: 88 }, weaponsSeen: 1 }, p = cleanProgress(old)!;
  assert.deepEqual([p.best, p.tutorial, p.weaponsSeen], [old.best, true, 1]);
  assert.deepEqual([p.look, p.drops, dropCount(p), dropsOf(p, 1), dropsOf(p, 4)], ['hujan', {}, 3, DROP.done, 0]);
  const code = encodeProgress(old as never); // a code written before drops existed
  assert.deepEqual(decodeProgress(code)?.best, old.best);
});

test('tetes dan pakaian yang tidak sah dibuang', () => {
  const p = cleanProgress({ v: 1, best: { 1: 50, 2: 60 }, drops: { 1: 7, 2: 99, 3: 7, x: 1, 4: 'a' }, look: 'emas' })!;
  assert.deepEqual([p.drops, dropCount(p), p.look], [{ 1: 7 }, 4, 'hujan']);
  assert.equal(cleanProgress({ v: 1, best: { 1: 50, 2: 60 }, drops: { 1: 7, 2: 1 }, look: 'kebun' })!.look, 'kebun');
  assert.equal(cleanProgress({ v: 1, look: '__proto__' })!.look, 'hujan');
});

test('semua pakaian bisa didapat, urut, dan yang terakhir butuh semua tetes', () => {
  const need = OUTFITS.map(o => o.need);
  assert.deepEqual(need, [...need].sort((a, b) => a - b)); assert.equal(need[0], 0); assert.equal(need.at(-1), LEVEL_COUNT * 3);
  const p = freshProgress(); for (let i = 1; i <= LEVEL_COUNT; i++) { p.best[i] = 1; p.drops[i] = 7; }
  assert.equal(dropCount(p), LEVEL_COUNT * 3); assert.equal(outfit('tidak-ada').id, OUTFITS[0]!.id);
});

test('langkah tutorial "lompat, lalu berguling" butuh keduanya', async () => {
  const s = new Sim(await loadLevel(0), { assist: false }), bot = new Bot(s), T = s.tutorial!;
  for (let i = 0; i < 60 * 90 && T.step_?.id !== 'lincah'; i++) { s.step(1 / 60, bot.think(1 / 60)); s.events = []; }
  assert.equal(T.step_?.id, 'lincah');
  const go = (n: number, o = {}): void => { for (let i = 0; i < n; i++) { s.step(1 / 60, { mx: 0, mz: 0, yaw: s.player.yaw, pitch: 0, fire: false, ...(i ? {} : o) }); s.events = []; } };
  go(90, { jump: true }); assert.equal(T.step_?.id, 'lincah', 'lompat saja belum cukup');
  go(120, { dodge: true }); assert.notEqual(T.step_?.id, 'lincah');
});

test('warna lantai di bawah kaki terbaca, yang paling atas menang', async () => {
  const s = new Sim(await loadLevel(1), { assist: false }), { x, z } = s.player;
  assert.equal(s.paint.pigAt(0, x, 0, z), 0);
  s.paint.splat(0, x, 0, z, 1.2, 1); assert.equal(s.paint.pigAt(0, x, 0, z), 1);
  s.paint.splat(0, x, 0, z, 1.2, 4); assert.equal(s.paint.pigAt(0, x, 0, z), 4);
});

test('adegan judul benar-benar mengecat, tanpa musuh, dan tidak pernah selesai atau menumpuk', async () => {
  for (const id of [1, 5, 9]) {
    const s = new Sim(await loadLevel(id), { assist: false }), d = new Demo(s), start = [s.player.x, s.player.z];
    let hit = 0;
    for (let i = 0; i < 60 * 180; i++) { d.step(1 / 60); s.events = []; hit = Math.max(hit, s.paint.log.length); }
    assert.equal(s.state, 'play'); assert.equal(s.area, 0); assert.equal(s.enemies.length, 0);
    assert.ok(hit > 40 && hit < 1000, `${hit} percikan`); assert.ok(Math.hypot(s.player.x - start[0]!, s.player.z - start[1]!) < 0.05);
    for (const [w, h] of [[1366, 768], [844, 390], [390, 844]] as const) {
      const o = d.view(w, h).orbit!; assert.ok([o.x, o.y, o.z, o.tx, o.ty, o.tz].every(Number.isFinite));
      assert.ok(!s.near.some(b => b.solid && o.x > b.x0 && o.x < b.x1 && o.z > b.z0 && o.z < b.z1 && o.y > b.y0 && o.y < b.y1), `kamera level ${id} di dalam tembok pada ${w}×${h}`);
    }
  }
});

test('burung terbang saat didekati, lalu kembali; ngengat dan uap jalan tanpa galat', async () => {
  for (const [id, kind] of [[1, 'burung'], [5, 'ngengat'], [9, 'uap']] as const) {
    const s = new Sim(await loadLevel(id), { assist: false, demo: true }), scene = new THREE.Scene(), fx = new Particles(), life = new Life(kind, s, scene, false), birds = (life as unknown as { birds: { x: number; z: number; y: number; state: string }[] }).birds;
    let t = 0; const run = (sec: number): void => { for (let i = 0; i < sec * 60; i++) { t += 1 / 60; life.update(1 / 60, s, fx, t); fx.update(1 / 60); } };
    run(20);
    if (kind === 'burung') {
      const b = birds.find(q => q.state === 'duduk'); assert.ok(b, 'ada burung yang hinggap');
      life.scare(b.x, b.z, 3); run(0.7); assert.ok(b.state === 'terbang' && b.y > 0.5, `${b.state} ${b.y}`);
      run(25); assert.ok(birds.some(q => q.state === 'duduk'), 'kembali');
    }
    for (const m of scene.children) for (const v of (m as THREE.InstancedMesh).instanceMatrix?.array ?? []) assert.ok(Number.isFinite(v));
    life.dispose(); assert.equal(scene.children.length, 0, 'tidak meninggalkan benda');
  }
});
