import test from 'node:test';
import assert from 'node:assert/strict';
import { makeInventory } from '../../src/systems/inventory.js';
import { makeEconomy } from '../../src/systems/economy.js';
import { makeUpgrades } from '../../src/systems/upgrades.js';
import { newGame } from '../../src/save/schema.js';
import { TOOLS, FACILITIES } from '../../src/data/tools.js';
import { events } from '../../src/core/events.js';
import { G } from '../../src/G.js';

const fresh = (coins = 0) => {
  const s = newGame({ seed: 7 }); s.coins = coins;
  const inv = makeInventory(() => s); const E = makeEconomy(() => s, inv); const U = makeUpgrades(() => s, inv, E);
  return { s, inv, E, U };
};

test('canUpgrade lists exactly what is missing', () => {
  const { inv, U } = fresh(100);
  const c = TOOLS.pickaxe.levels[1].cost;
  inv.add('copper_bar', 1);
  const r = U.canUpgrade('pickaxe');
  assert.equal(r.ok, false);
  assert.equal(r.coins, c.coins);
  assert.equal(r.coinsMissing, c.coins - 100);
  assert.deepEqual(r.missing, [{ id: 'copper_bar', q: c.items.copper_bar - 1 }]);
  assert.deepEqual(r.items, [{ id: 'copper_bar', q: c.items.copper_bar, have: 1 }]);
});

test('upgrade spends exactly the cost and really changes pickaxe stats', () => {
  const { s, inv, U } = fresh(1000);
  const c = TOOLS.pickaxe.levels[1].cost;
  inv.add('copper_bar', 5);
  assert.equal(U.stat('pickaxe', 'power'), 1);
  let ev = null; const off = events.on('upgrade:done', e => { ev = e; });
  assert.equal(U.upgrade('pickaxe'), true); off();
  assert.deepEqual(ev, { key: 'pickaxe', level: 1 });
  assert.equal(s.tools.pickaxe, 1);
  assert.equal(s.coins, 1000 - c.coins);
  assert.equal(inv.count('copper_bar'), 5 - c.items.copper_bar);
  assert.equal(U.stat('pickaxe', 'power'), TOOLS.pickaxe.levels[1].power);
  assert.equal(U.stat('pickaxe', 'speed'), TOOLS.pickaxe.levels[1].speed);
  assert.equal(U.stat('pickaxe', 'tier'), 1);
  assert.equal(U.bonus('power'), 2);
  assert.equal(s.metrics.upgrades, 1);
  assert.equal(G.txLock || 0, 0);
});

test('a refused upgrade spends nothing', () => {
  const { s, inv, U } = fresh(10);
  inv.add('copper_bar', 3);
  assert.equal(U.upgrade('pickaxe'), false); assert.equal(U.lastError, 'coins');
  assert.equal(s.coins, 10); assert.equal(inv.count('copper_bar'), 3); assert.equal(s.tools.pickaxe, 0);
  s.coins = 5000; inv.remove('copper_bar', 3);
  assert.equal(U.upgrade('pickaxe'), false); assert.equal(U.lastError, 'items');
  assert.equal(s.coins, 5000);
});

test('backpack upgrade resizes the bag', () => {
  const { s, inv, U } = fresh(10000);
  inv.add('rope', 10);
  assert.equal(s.inv.slots.length, 12);
  assert.equal(U.upgrade('backpack'), true);
  assert.equal(s.inv.slots.length, TOOLS.backpack.levels[1].slots);
  assert.equal(s.coins, 10000 - TOOLS.backpack.levels[1].cost.coins);
  assert.equal(inv.count('rope'), 10 - TOOLS.backpack.levels[1].cost.items.rope);
});

test('lantern radius / detection, boots speed and luck bonuses follow the level', () => {
  const { s, inv, U } = fresh(100000);
  assert.equal(U.stat('lantern', 'radius'), TOOLS.lantern.levels[0].radius);
  assert.equal(U.bonus('luck'), 0);
  inv.add('copper_bar', 2); inv.add('coal', 10);
  assert.equal(U.upgrade('lantern'), true);
  assert.equal(U.stat('lantern', 'radius'), TOOLS.lantern.levels[1].radius);
  assert.ok(U.bonus('luck') > 0); assert.equal(U.bonus('detect'), 1);
  assert.equal(U.bonus('moveSpeed'), 0);
  inv.add('bat_wing', 4); assert.equal(U.upgrade('boots'), true);
  assert.equal(U.bonus('moveSpeed'), TOOLS.boots.levels[1].speed);
  assert.equal(s.tools.boots, 1);
});

test('the same token cannot run an upgrade twice', () => {
  const { s, inv, E, U } = fresh(100000);
  inv.add('copper_bar', 10); inv.add('iron_bar', 10);
  const tok = E.token();
  assert.equal(U.upgrade('pickaxe', { tx: tok }), true);
  assert.equal(U.upgrade('pickaxe', { tx: tok }), false); assert.equal(U.lastError, 'stale');
  assert.equal(s.tools.pickaxe, 1);
  assert.equal(s.coins, 100000 - TOOLS.pickaxe.levels[1].cost.coins);
});

test('max level is refused and facilities upgrade too (lift repair sets lift_repaired)', () => {
  const { s, inv, U } = fresh(10 ** 6);
  s.tools.boots = TOOLS.boots.levels.length - 1;
  assert.equal(U.canUpgrade('boots').maxed, true); assert.equal(U.upgrade('boots'), false); assert.equal(U.lastError, 'maxed');
  inv.add('lift_gear', 1); inv.add('stone', 20);
  assert.equal(U.level('lift'), 0);
  assert.equal(U.upgrade('lift'), true);
  assert.equal(s.fac.lift, 1); assert.equal(s.flags.lift_repaired, true);
  assert.equal(inv.count('lift_gear'), 0, 'key item consumed');
  inv.add('copper_bar', 3); inv.add('stone', 30);
  assert.equal(U.upgrade('furnace'), true);
  assert.equal(U.stat('furnace', 'slots'), FACILITIES.furnace.levels[1].slots);
});

test('compare() lists stat rows that change', () => {
  const { U } = fresh(0);
  const rows = U.compare('pickaxe');
  assert.deepEqual(rows.map(r => r.stat).sort(), ['power', 'speed', 'tier']);
  assert.equal(rows.find(r => r.stat === 'power').to, TOOLS.pickaxe.levels[1].power);
});

test('food buffs feed bonus() until they expire', () => {
  const { s, U } = fresh(0);
  const now = s.world.day * 1440 + s.world.min;
  s.buffs.push({ id: 'speed', mult: 0.08, add: 0, until: now + 60 });
  s.buffs.push({ id: 'mining', mult: 0.1, add: 0, until: now + 60 });
  assert.equal(U.bonus('moveSpeed'), 0.08); assert.equal(U.bonus('miningSpeed'), 0.1);
  s.world.min += 61;
  assert.equal(U.bonus('moveSpeed'), 0); assert.equal(U.bonus('miningSpeed'), 0);
});
