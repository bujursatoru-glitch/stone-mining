import test from 'node:test';
import assert from 'node:assert/strict';
import {
  tileKey, parseKey, stagesOf, newTile, isRipe, isWetToday, inSeason, plantBlocker, plantCrop,
  waterTile, growNight, qualityRoll, harvestCrop, clearCrop, patternTiles, sprinklerTiles,
} from '../../src/systems/life/farmcore.js';
import { CROPS, FARMING } from '../../src/data/crops.js';

// Run `nights` nights from day `day`, watering every day unless skip(day) is true.
function grow(rec, day, nights, { season = 'spring', skip = () => false, greenhouse = false } = {}) {
  const results = [];
  for (let i = 0; i < nights; i++) {
    if (!skip(day)) waterTile(rec, day);
    results.push(growNight(rec, { prevDay: day, newSeason: season, greenhouse }));
    day++;
  }
  return { day, results };
}
const fixed = (...xs) => { let i = 0; return () => xs[Math.min(i++, xs.length - 1)]; };

test('tile keys round-trip, including zone ids with colons', () => {
  assert.equal(tileKey('greenhaven', 5, 49), 'greenhaven:5,49');
  assert.deepEqual(parseKey('greenhaven:5,49'), { zone: 'greenhaven', tx: 5, ty: 49 });
  assert.deepEqual(parseKey('mine:3:12,7'), { zone: 'mine:3', tx: 12, ty: 7 });
});

test('every crop has data the farm logic needs', () => {
  for (const id in CROPS) {
    const c = CROPS[id];
    assert.ok(Array.isArray(c.days) && c.days.length >= 2, id);
    assert.ok(c.days.every(d => d >= 1), id + ' days');
    assert.ok(c.seasons.length >= 1, id + ' seasons');
    assert.ok(c.yield[0] >= 1 && c.yield[1] >= c.yield[0], id + ' yield');
  }
});

test('planting rules: untilled, occupied, out of season, greenhouse', () => {
  const rec = newTile('grass', 1);
  assert.equal(plantBlocker(null, 'turnip', 'spring'), 'untilled');
  assert.equal(plantBlocker(rec, 'nope', 'spring'), 'unknown');
  assert.equal(plantBlocker(rec, 'tomato', 'spring'), 'season');
  assert.equal(plantBlocker(rec, 'tomato', 'spring', true), null, 'greenhouse ignores seasons');
  assert.equal(plantBlocker(rec, 'turnip', 'spring'), null);
  plantCrop(rec, 'turnip', 1);
  assert.equal(plantBlocker(rec, 'potato', 'spring'), 'occupied');
  assert.ok(inSeason('corn', 'autumn') && !inSeason('corn', 'winter'));
});

test('watering is once per day', () => {
  const rec = newTile(null, 1);
  assert.equal(waterTile(rec, 4), true);
  assert.equal(waterTile(rec, 4), false);
  assert.ok(isWetToday(rec, 4)); assert.ok(!isWetToday(rec, 5));
});

test('a crop grows one step per watered night and ripens after sum(days)', () => {
  const rec = plantCrop(newTile(null, 1), 'turnip', 1);
  const total = CROPS.turnip.days.reduce((a, b) => a + b, 0);
  const { results } = grow(rec, 1, total);
  assert.equal(results[results.length - 1], 'ripe');
  assert.ok(results.slice(0, -1).every(r => r === 'grew'));
  assert.ok(isRipe(rec)); assert.equal(rec.s, stagesOf('turnip'));
  assert.equal(growNight(rec, { prevDay: 99, newSeason: 'spring' }), 'dry');
  assert.ok(isRipe(rec), 'stays ripe while waiting');
});

test('dry nights do not advance growth but count against care', () => {
  const rec = plantCrop(newTile(null, 1), 'potato', 1);
  const total = CROPS.potato.days.reduce((a, b) => a + b, 0);
  const { results } = grow(rec, 1, total + 2, { skip: d => d === 2 || d === 4 });
  assert.equal(results[1], 'dry'); assert.equal(results[3], 'dry');
  assert.ok(isRipe(rec));
  assert.equal(rec.gd, total + 2); assert.equal(rec.n, total);
});

test('rain waters outdoor crops but not greenhouse ones', () => {
  const a = plantCrop(newTile(null, 1), 'turnip', 1);
  assert.equal(growNight(a, { prevDay: 1, newSeason: 'spring', rained: true }), 'grew');
  const b = plantCrop(newTile(null, 1), 'turnip', 1);
  assert.equal(growNight(b, { prevDay: 1, newSeason: 'spring', rained: true, greenhouse: true }), 'dry');
});

test('crops wither when the season changes (outdoors only)', () => {
  const rec = plantCrop(newTile(null, 28), 'turnip', 28);
  waterTile(rec, 28);
  assert.equal(growNight(rec, { prevDay: 28, newSeason: 'summer' }), 'withered');
  assert.equal(rec.d, 1); assert.ok(!isRipe(rec));
  assert.equal(growNight(rec, { prevDay: 29, newSeason: 'summer' }), null, 'dead stays dead');
  assert.equal(harvestCrop(rec), null, 'cannot harvest withered');
  clearCrop(rec);
  assert.equal(rec.c, null); assert.equal(rec.d, 0);
  const gh = plantCrop(newTile(null, 28), 'turnip', 28);
  waterTile(gh, 28);
  assert.equal(growNight(gh, { prevDay: 28, newSeason: 'summer', greenhouse: true }), 'grew');
  const multi = plantCrop(newTile(null, 56), 'corn', 56);
  waterTile(multi, 56);
  assert.equal(growNight(multi, { prevDay: 56, newSeason: 'autumn' }), 'grew', 'corn spans summer+autumn');
});

test('empty tilled soil reverts after FARMING.revertDays dry nights (only if it was not soil)', () => {
  const rec = newTile('grass', 1);
  let r;
  for (let d = 1; d <= FARMING.revertDays; d++) r = growNight(rec, { prevDay: d, newSeason: 'spring' });
  assert.equal(r, 'revert');
  const native = newTile(null, 1);
  for (let d = 1; d <= 10; d++) r = growNight(native, { prevDay: d, newSeason: 'spring' });
  assert.equal(r, null, 'map soil never reverts');
  const wet = newTile('grass', 1);
  growNight(wet, { prevDay: 1, newSeason: 'spring' });
  waterTile(wet, 2); growNight(wet, { prevDay: 2, newSeason: 'spring' });
  assert.equal(wet.dry, 0, 'watering resets the dry counter');
});

test('harvest: single crops clear the tile, regrowing crops come back', () => {
  const t = plantCrop(newTile(null, 1), 'turnip', 1);
  grow(t, 1, 4);
  const h = harvestCrop(t, fixed(0.99, 0));
  assert.equal(h.id, 'turnip'); assert.equal(h.quality, 0); assert.equal(h.q, 1);
  assert.equal(t.c, null); assert.ok(!isRipe(t));

  const s = plantCrop(newTile(null, 1), 'strawberry', 1);
  const total = CROPS.strawberry.days.reduce((a, b) => a + b, 0);
  let day = grow(s, 1, total).day;
  assert.ok(isRipe(s));
  const h1 = harvestCrop(s, fixed(0.99, 0.99));
  assert.equal(h1.q, CROPS.strawberry.yield[1]);
  assert.equal(s.c, 'strawberry'); assert.equal(s.r, CROPS.strawberry.regrow); assert.ok(!isRipe(s));
  const { results } = grow(s, day, CROPS.strawberry.regrow);
  assert.equal(results[results.length - 1], 'ripe');
  assert.ok(isRipe(s));
});

test('harvest quality: perfect care + fertiliser beats neglect', () => {
  const cared = plantCrop(newTile(null, 1), 'potato', 1); cared.f = 1;
  grow(cared, 1, 6);
  const neglected = plantCrop(newTile(null, 1), 'potato', 1);
  grow(neglected, 1, 12, { skip: d => d % 2 === 0 });
  assert.ok(isRipe(cared) && isRipe(neglected));
  const Q = FARMING.quality;
  const p2cared = Q.base2 + Q.fert2 + Q.care2;
  assert.equal(qualityRoll(cared, p2cared - 0.001), 2);
  assert.equal(qualityRoll(neglected, p2cared - 0.001), 0, 'neglected crop has no gold chance there');
  assert.equal(qualityRoll(neglected, Q.base2 - 0.001), 2, 'base gold chance always exists');
  let gold = 0, gold2 = 0;
  for (let i = 0; i < 1000; i++) { const r = i / 1000; if (qualityRoll(cared, r) === 2) gold++; if (qualityRoll(neglected, r) === 2) gold2++; }
  assert.ok(gold > gold2 * 5, `cared ${gold} vs neglected ${gold2}`);
  const h = harvestCrop(cared, fixed(0, 0));
  assert.equal(h.quality, 2);
  assert.equal(h.q, CROPS.potato.yield[0] + FARMING.qualityYield[2], 'gold quality adds yield');
  assert.equal(cared.f, 0, 'fertiliser used up by a single harvest');
});

test('tool patterns and sprinklers', () => {
  assert.deepEqual(patternTiles(0, 'down', 5, 5), [[5, 5]]);
  const row = patternTiles(1, 'right', 5, 5).map(String).sort();
  assert.deepEqual(row, ['5,4', '5,5', '5,6']);
  const big = patternTiles(2, 'up', 5, 5);
  assert.equal(big.length, 6);
  assert.ok(big.some(([x, y]) => x === 5 && y === 4), 'second row is further forward');
  assert.equal(sprinklerTiles('sprinkler', 0, 0).length, 4);
  assert.equal(sprinklerTiles('iron_sprinkler', 0, 0).length, 8);
  assert.equal(sprinklerTiles('unknown', 0, 0).length, 0);
});
