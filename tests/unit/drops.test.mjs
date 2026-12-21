import test from 'node:test';
import assert from 'node:assert/strict';
import * as D from '../../src/systems/mine-drops.js';
import { ZONES } from '../../src/data/zones.js';
import { ITEMS } from '../../src/data/items.js';
import { ORES } from '../../src/data/ores.js';
import { BALANCE } from '../../src/data/balance.js';
import { PITY, MINING, SPECIAL_NODES } from '../../src/data/mine-tuning.js';
import { rng } from '../../src/core/rng.js';

test('every ore table entry is a known node kind with an item drop', () => {
  for (const z in ZONES) for (const [id] of ZONES[z].ores) {
    assert.ok(ORES[id] || SPECIAL_NODES[id], z + ': ' + id);
    const drops = D.rollDrops(id, rng(1), { floor: 3 });
    assert.ok(drops.length && drops.every(d => ITEMS[d.id] && d.q > 0), id);
  }
});

test('ore tables respect floor ranges and luck only raises rarer weights', () => {
  const t1 = D.oreTable('greenhaven', 1), t5 = D.oreTable('greenhaven', 5);
  assert.ok(!t1.some(([id]) => id === 'tin_ore'), 'tin starts at floor 3');
  assert.ok(t5.some(([id]) => id === 'tin_ore'));
  const lucky = D.oreTable('emberdeep', 15, { luck: 1 }), base = D.oreTable('emberdeep', 15);
  const w = (t, id) => t.find(e => e[0] === id)[1];
  assert.equal(w(lucky, 'stone'), w(base, 'stone'));
  assert.ok(w(lucky, 'ruby') > w(base, 'ruby'));
  const bloom = D.oreTable('emberdeep', 15, { event: { kind: 'crystal_bloom' } });
  assert.ok(w(bloom, 'garnet') > w(base, 'garnet') * 2.5);
});

test('rolls are deterministic per seed and follow the weights', () => {
  const table = D.oreTable('greenhaven', 5);
  const a = [], b = []; const ra = rng(77), rb = rng(77);
  for (let i = 0; i < 200; i++) { a.push(D.rollOre(table, ra)); b.push(D.rollOre(table, rb)); }
  assert.deepEqual(a, b);
  const nodes = Array.from({ length: 20 }, (_, i) => ['stone', i, 3]);
  const ctx = { seed: 9, key: 'mine:greenhaven:3', day: 4, zone: 'greenhaven', floor: 3 };
  assert.deepEqual(D.rollFloorOres(nodes, ctx), D.rollFloorOres(nodes, ctx));
  assert.notDeepEqual(D.rollFloorOres(nodes, ctx), D.rollFloorOres(nodes, { ...ctx, day: 5 }), 'a new day re-rolls the floor');
  // distribution sanity: stone is the most common, share close to its weight
  const r = rng(3); const count = {}; const N = 20000;
  for (let i = 0; i < N; i++) { const id = D.rollOre(table, r); count[id] = (count[id] || 0) + 1; }
  const tot = table.reduce((s, e) => s + e[1], 0);
  const exp = table.find(e => e[0] === 'stone')[1] / tot;
  assert.ok(Math.abs(count.stone / N - exp) < 0.02);
  assert.ok(nodes.length === 20);
});

test('fixed nodes keep the ore chosen by the map', () => {
  const nodes = [['heartstone', 1, 1, { fixed: true }], ['stone', 2, 2]];
  const out = D.rollFloorOres(nodes, { seed: 1, key: 'k', day: 1, zone: 'veinbelow', floor: 10 });
  assert.equal(out[0], 'heartstone');
});

test('mythic protection only raises the odds slightly and never guarantees a Mythic', () => {
  const start = BALANCE.mythicPityRolls;
  assert.equal(D.pityMult(0, start), 1);
  assert.equal(D.pityMult(start, start), 1);
  assert.ok(D.pityMult(start + PITY.ramp / 2, start) > 1);
  assert.equal(D.pityMult(1e12, start), PITY.maxMult);
  for (const [zone, floor] of [['starfall', 10], ['veinbelow', 10], ['veinbelow', 4]]) {
    const table = D.oreTable(zone, floor, { luck: 1 });
    const base = D.mythicChance(table, 0, start), max = D.mythicChance(table, 1e12, start);
    assert.ok(base > 0, zone + ' has mythics');
    assert.ok(max <= base * PITY.maxMult + 1e-12, 'bounded by maxMult');
    assert.ok(max < 0.15, `${zone} F${floor}: even at extreme pity a mythic stays rare (${max})`);
  }
  // no mythic in tables without one
  assert.equal(D.mythicChance(D.oreTable('greenhaven', 5), 1e9, start), 0);
});

test('simulated mining: no fixed timer — gaps between mythics vary and the counter resets', () => {
  const table = D.oreTable('veinbelow', 10);
  const r = rng(2024); let pity = 0, last = 0; const gaps = [];
  for (let i = 1; i <= 60000; i++) {
    const id = D.rollOre(table, r, { pity, pityStart: BALANCE.mythicPityRolls });
    pity = D.nextPity(pity, id, true);
    if (D.isMythic(id)) { assert.equal(pity, 0); gaps.push(i - last); last = i; }
  }
  assert.ok(gaps.length > 100);
  const min = Math.min(...gaps), max = Math.max(...gaps);
  assert.ok(min < 5 && max > 60, `gaps vary (${min}..${max})`);
  const uniq = new Set(gaps).size; assert.ok(uniq > 40, 'not periodic');
  assert.equal(D.nextPity(10, 'stone', false), 10, 'non-eligible floors do not count');
});

test('drop quantities: ranges per rarity, mythic always 1, events add yield, specials use their table', () => {
  for (let s = 0; s < 300; s++) {
    const st = D.rollDrops('stone', rng(s)).find(d => d.id === 'stone');
    assert.ok(st.q >= MINING.qtyOverride.stone[0] && st.q <= MINING.qtyOverride.stone[1]);
    const my = D.rollDrops('eclipse_ore', rng(s), { tier: 5, qtyBonus: 1, luck: 1 });
    assert.equal(my.find(d => d.id === 'eclipse_ore').q, 1);
    const cu = D.rollDrops('copper_ore', rng(s), { qtyBonus: 1 }).find(d => d.id === 'copper_ore');
    assert.ok(cu.q >= 2 && cu.q <= 3);
    const met = D.rollDrops('meteor_fragment', rng(s));
    assert.ok(met.every(d => ITEMS[d.id]));
  }
});

test('specimen quality and mining level curve', () => {
  const r = rng(11); const q = [0, 0, 0]; for (let i = 0; i < 10000; i++) q[D.rollQuality(r)]++;
  assert.ok(q[0] > q[1] && q[1] > q[2] && q[2] > 0);
  let prev = 0; for (let xp = 0; xp < 50000; xp += 97) { const lv = D.levelFromXp(xp); assert.ok(lv >= prev); prev = lv; }
  assert.equal(D.levelFromXp(0), 0); assert.equal(D.levelFromXp(D.xpForLevel(3)), 3);
  assert.ok(prev <= MINING.maxLevel);
});
