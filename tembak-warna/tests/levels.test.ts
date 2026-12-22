// Every level is well formed and can be finished with the starting pistol by a bot that only reads symbols.
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { LEVEL_COUNT, loadLevel, WORLDS } from '../src/data/levels.ts';
import { Sim } from '../src/sim/game.ts';
import { buildLayout } from '../src/sim/layout.ts';
import { unreachableCells } from '../src/sim/nav.ts';
import { playLevel } from './bot.ts';

const ids = Array.from({ length: LEVEL_COUNT }, (_, i) => i + 1);

test('12 level di 3 dunia, bos di level 4, 8, dan 12, warna bertambah per dunia', async () => {
  const listed = WORLDS.flatMap(w => w.levels);
  assert.deepEqual(listed.map(l => l.id), ids);
  const kinds = new Set<string>();
  for (const id of ids) {
    const d = await loadLevel(id), w = Math.ceil(id / 4);
    assert.equal(d.name, listed[id - 1]!.name);
    assert.equal(d.areas.some(a => a.boss), id % 4 === 0); assert.equal(listed[id - 1]!.boss, id % 4 === 0);
    assert.ok(d.colors.every(c => (w === 1 ? [1, 2, 4, 3] : w === 2 ? [1, 2, 4, 3, 6] : [1, 2, 3, 4, 5, 6]).includes(c)), `warna level ${id}`);
    d.areas.forEach(a => a.waves.forEach(q => q.split(/\s+/).forEach(t => kinds.add(t[0]!))));
  }
  assert.deepEqual([...kinds].sort(), ['B', 'K', 'P', 'T']);
});

test('setiap petak lantai bisa dicapai dan setiap atlas cat muat', async () => {
  for (const id of [0, ...ids]) {
    const l = buildLayout(await loadLevel(id));
    for (const a of l.areas) {
      assert.deepEqual(unreachableCells(l, a), [], `level ${id} area ${a.index + 1}`);
      assert.ok(a.density >= 12, `kerapatan masker ${a.density}`);
      if (id > 0) assert.ok(a.spawns.length >= 1);
    }
  }
});

test('tutorial selesai jauh di bawah 3 menit, papan pertama kena dalam 10 detik', async () => {
  const s = new Sim(await loadLevel(0));
  let first = 0;
  const emit = s.emit.bind(s);
  s.emit = e => { if (e.t === 'match' && !first) first = s.time; emit(e); };
  const r = playLevel(s, 180);
  assert.ok(r.won); assert.ok(first > 0 && first < 10, `kena di detik ${first}`);
});

for (const id of ids) test(`level ${id} tamat dalam 2,5 sampai 6 menit`, async () => {
  const r = playLevel(new Sim(await loadLevel(id), { seed: 3, weapons: 1 }), 900);
  assert.ok(r.won, `mentok di area ${r.stuckArea + 1}, ${Math.round(r.cover * 100)}%`);
  assert.ok(r.time >= 150 && r.time <= 360, `${r.time} detik`);
});
