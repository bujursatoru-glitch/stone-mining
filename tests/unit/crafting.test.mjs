import test from 'node:test';
import assert from 'node:assert/strict';
import { makeInventory } from '../../src/systems/inventory.js';
import { makeEconomy } from '../../src/systems/economy.js';
import { makeUpgrades } from '../../src/systems/upgrades.js';
import { makeCrafting } from '../../src/systems/crafting.js';
import { newGame } from '../../src/save/schema.js';
import { RECIPES } from '../../src/data/recipes.js';
import { ITEMS } from '../../src/data/items.js';
import { FACILITIES } from '../../src/data/tools.js';
import { GEODE } from '../../src/data/mine-tuning.js';
import { rng } from '../../src/core/rng.js';
import { G } from '../../src/G.js';

const fresh = (coins = 0) => {
  const s = newGame({ seed: 5 }); s.coins = coins;
  const inv = makeInventory(() => s); const E = makeEconomy(() => s, inv);
  return { s, inv, E, U: makeUpgrades(() => s, inv, E), C: makeCrafting(() => s, inv, E) };
};

test('every recipe references real items and a known station', () => {
  for (const id in RECIPES) {
    const r = RECIPES[id];
    assert.ok(['furnace', 'workshop', 'kitchen'].includes(r.station), id);
    assert.ok(ITEMS[r.out[0]], id + ' output');
    for (const i in r.in) assert.ok(ITEMS[i], id + ' input ' + i);
  }
});

test('workshop craft consumes inputs exactly and adds the output', () => {
  const { s, inv, C } = fresh();
  inv.add('copper_bar', 3); inv.add('tin_bar', 2);
  assert.equal(C.canCraft('craft_sprinkler', 2).ok, true);
  assert.equal(C.craft('craft_sprinkler', 2), 2);
  assert.equal(inv.count('sprinkler'), 2); assert.equal(inv.count('copper_bar'), 1); assert.equal(inv.count('tin_bar'), 0);
  assert.equal(s.stats.crafted, 2);
  assert.equal(C.craft('craft_sprinkler', 1), 0); assert.equal(C.lastError, 'missing');
  assert.equal(inv.count('copper_bar'), 1, 'nothing consumed on failure');
  assert.equal(G.txLock || 0, 0);
});

test('canCraft reports missing amounts and facility locks', () => {
  const { s, inv, C } = fresh();
  inv.add('iron_bar', 1);
  const r = C.canCraft('craft_iron_sprinkler');
  assert.equal(r.ok, false); assert.equal(r.reason, 'locked');
  s.fac.workshop = 1;
  const r2 = C.canCraft('craft_iron_sprinkler');
  assert.equal(r2.reason, 'missing');
  assert.deepEqual(r2.missing.find(m => m.id === 'iron_bar'), { id: 'iron_bar', q: 1 });
});

test('once recipes (quest parts) disappear once owned or no longer needed; craft can set a flag', () => {
  const { s, inv, C } = fresh();
  inv.add('copper_bar', 6); inv.add('coal', 10);
  assert.ok(C.recipes('workshop').some(r => r.id === 'craft_lift_gear'));
  assert.equal(C.craft('craft_lift_gear', 3), 1, 'once recipes make one');
  assert.equal(inv.count('lift_gear'), 1);
  assert.ok(!C.recipes('workshop').some(r => r.id === 'craft_lift_gear'));
  s.fac.workshop = 1; inv.add('rope', 4); inv.add('bat_wing', 8); inv.add('iron_bar', 2);
  assert.equal(C.craft('craft_cold_gear'), 1);
  assert.equal(s.flags.cold_gear_owned, true);
});

test('furnace smelting runs on in-game minutes and collects exactly', () => {
  const { s, inv, C } = fresh();
  inv.add('copper_ore', 15); inv.add('coal', 3);
  assert.equal(C.startSmelt('smelt_copper', 3), true);
  assert.equal(inv.count('copper_ore'), 0); assert.equal(inv.count('coal'), 0);
  assert.equal(C.furnaceJobs().length, 1);
  const unit = RECIPES.smelt_copper.time / FACILITIES.furnace.levels[0].speed;
  assert.deepEqual(C.collect(), [], 'nothing ready yet');
  s.world.min += unit; // one bar done
  assert.equal(C.furnaceJobs()[0].ready, 1);
  assert.deepEqual(C.collect(), [{ id: 'copper_bar', q: 1 }]);
  assert.equal(inv.count('copper_bar'), 1);
  s.world.min += unit * 5;
  assert.deepEqual(C.collect(), [{ id: 'copper_bar', q: 2 }]);
  assert.equal(inv.count('copper_bar'), 3);
  assert.equal(C.furnaceJobs().length, 0, 'finished jobs are removed');
  assert.deepEqual(C.collect(), []);
});

test('smelting survives sleeping into the next day', () => {
  const { s, inv, C } = fresh();
  inv.add('iron_ore', 10); inv.add('coal', 2);
  s.world.min = 1500; // 01:00
  assert.equal(C.startSmelt('smelt_iron', 2), true);
  s.world.day += 1; s.world.min = 360;
  assert.deepEqual(C.collect(), [{ id: 'iron_bar', q: 2 }]);
});

test('furnace slots limit parallel jobs; level up adds slots and speed', () => {
  const { s, inv, C } = fresh();
  inv.add('copper_ore', 20); inv.add('coal', 4);
  assert.equal(C.startSmelt('smelt_copper', 1), true);
  assert.equal(C.startSmelt('smelt_copper', 1), false); assert.equal(C.lastError, 'slots');
  s.fac.furnace = 1;
  assert.equal(C.furnaceSlots(), FACILITIES.furnace.levels[1].slots);
  assert.equal(C.startSmelt('smelt_copper', 1), true);
  const jobs = C.furnaceJobs();
  assert.ok(jobs[1].remain < jobs[0].remain, 'the faster furnace finishes the new job sooner');
  assert.equal(C.startSmelt('smelt_silver', 1), false);
});

test('cancel returns the inputs of unfinished bars', () => {
  const { s, inv, C } = fresh();
  inv.add('copper_ore', 10); inv.add('coal', 2);
  C.startSmelt('smelt_copper', 2);
  s.world.min += RECIPES.smelt_copper.time;
  assert.equal(C.cancel(0), true);
  assert.equal(inv.count('copper_bar'), 1); assert.equal(inv.count('copper_ore'), 5); assert.equal(inv.count('coal'), 1);
  assert.equal(C.furnaceJobs().length, 0);
});

test('kitchen recipes and eating: stamina/health restored, buff applied to bonus()', () => {
  const { s, inv, U, C } = fresh();
  inv.add('rice', 1); inv.add('egg', 1); inv.add('chili', 1);
  assert.equal(C.craft('cook_fried_rice'), 1);
  s.player.st = 10; s.player.hp = 10;
  assert.equal(C.eat('fried_rice'), true);
  assert.equal(s.player.st, Math.min(s.player.stMax, 10 + ITEMS.fried_rice.food.st));
  assert.equal(s.player.hp, Math.min(s.player.hpMax, 10 + ITEMS.fried_rice.food.hp));
  assert.equal(U.bonus('miningSpeed'), ITEMS.fried_rice.food.buff.mult);
  assert.equal(C.eat('stone'), false); assert.equal(C.lastError, 'not_food');
  assert.equal(C.eat('fried_rice'), false); assert.equal(C.lastError, 'missing');
});

test('geode cracking charges the fee, consumes one geode and yields a listed item', () => {
  const { s, inv, C } = fresh(100);
  inv.add('geode', 2);
  const res = C.crackGeode('geode', rng(42));
  assert.ok(res && GEODE.loot.geode.some(e => e[0] === res.id));
  assert.equal(inv.count('geode'), 1); assert.equal(s.coins, 100 - GEODE.fee.geode);
  assert.ok(inv.count(res.id) >= res.q);
  s.coins = 0; assert.equal(C.crackGeode('geode'), null); assert.equal(C.lastError, 'coins'); assert.equal(inv.count('geode'), 1);
});
