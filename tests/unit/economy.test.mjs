import test from 'node:test';
import assert from 'node:assert/strict';
import { makeInventory } from '../../src/systems/inventory.js';
import { makeEconomy, demandMult, weekOf } from '../../src/systems/economy.js';
import { newGame } from '../../src/save/schema.js';
import { ITEMS } from '../../src/data/items.js';
import { BALANCE } from '../../src/data/balance.js';
import { SHOPS } from '../../src/data/shops.js';
import { events } from '../../src/core/events.js';
import { G } from '../../src/G.js';

const fresh = (coins = 0) => { const s = newGame({ seed: 1234 }); s.coins = coins; const inv = makeInventory(() => s); return { s, inv, E: makeEconomy(() => s, inv) }; };

test('sell price = base × weekly demand, rounded, never 0', () => {
  const { s, E } = fresh();
  for (const id of ['stone', 'copper_ore', 'ruby', 'eclipse_ore']) {
    const m = demandMult(s.seed, weekOf(s.world.day), id);
    assert.equal(E.price(id), Math.max(1, Math.round(ITEMS[id].price * m)));
  }
  assert.equal(E.price('lift_gear'), 0, 'key items have no sell price');
  assert.equal(E.price('heartstone'), 0, 'protected items have no sell price');
});

test('demand stays within ±demandRange for every item over many weeks, and is deterministic', () => {
  const r = BALANCE.demandRange; let changed = 0;
  for (let week = 0; week < 60; week++) for (const id of Object.keys(ITEMS)) {
    const m = demandMult(99, week, id);
    assert.ok(m >= 1 - r - 1e-9 && m <= 1 + r + 1e-9, `${id} w${week} ${m}`);
    assert.equal(m, demandMult(99, week, id));
    if (m !== demandMult(99, week + 1, id)) changed++;
  }
  assert.ok(changed > 100, 'prices actually rotate between weeks');
});

test('demandInfo gives the next-week preview and the refresh day', () => {
  const { s, E } = fresh();
  s.world.day = 3;
  const d = E.demandInfo('copper_ore');
  assert.equal(d.mult, demandMult(s.seed, 0, 'copper_ore'));
  assert.equal(d.next, demandMult(s.seed, 1, 'copper_ore'));
  assert.ok(['up', 'down', 'flat'].includes(d.trend));
  assert.equal(E.nextRefreshDay(), 8);
  assert.equal(E.daysToRefresh(), 5);
  s.world.day = 8; assert.equal(E.nextRefreshDay(), 15);
});

test('sellSlot credits coins exactly once on a double click with the same token', () => {
  const { s, inv, E } = fresh(10);
  inv.add('copper_ore', 5);
  const unit = E.price('copper_ore');
  const tok = E.token();
  let sells = 0; const off = events.on('sell', () => sells++);
  const a = E.sellSlot(0, 5, { tx: tok });
  const b = E.sellSlot(0, 5, { tx: tok });
  off();
  assert.equal(a, unit * 5);
  assert.equal(b, 0); assert.equal(E.lastError, 'stale');
  assert.equal(s.coins, 10 + unit * 5);
  assert.equal(sells, 1);
  assert.equal(inv.count('copper_ore'), 0);
  assert.equal(s.econ.tx, tok);
});

test('double call without token cannot sell the same items twice', () => {
  const { s, inv, E } = fresh(0);
  inv.add('stone', 3);
  const unit = E.price('stone');
  assert.equal(E.sellSlot(0, 3), unit * 3);
  assert.equal(E.sellSlot(0, 3), 0);
  assert.equal(s.coins, unit * 3);
  assert.equal(E.sellAllUnkept(), 0);
  assert.equal(s.coins, unit * 3);
});

test('sellAllUnkept skips kept stacks, key items and protected items; second call sells nothing', () => {
  const { s, inv, E } = fresh(0);
  inv.add('coal', 10); inv.add('ruby', 1); inv.add('heartstone', 1); inv.add('lift_gear', 1); inv.add('iron_ore', 4);
  const ironSlot = s.inv.slots.findIndex(x => x && x.id === 'iron_ore'); inv.toggleKeep(ironSlot);
  const pv = E.previewSellAll();
  assert.equal(pv.rare, true, 'preview flags rare+ items so the UI can confirm');
  const expect = E.price('coal') * 10 + E.price('ruby');
  assert.equal(pv.coins, expect);
  const tok = E.token();
  assert.equal(E.sellAllUnkept({ tx: tok }), expect);
  assert.equal(E.sellAllUnkept({ tx: tok }), 0);
  assert.equal(E.sellAllUnkept(), 0);
  assert.equal(s.coins, expect);
  assert.equal(inv.count('iron_ore'), 4, 'kept stack untouched');
  assert.equal(inv.count('heartstone'), 1, 'protected item untouched');
  assert.equal(inv.count('lift_gear'), 1, 'key item untouched');
});

test('maxRarity limits sell-all', () => {
  const { inv, E } = fresh(0);
  inv.add('stone', 5); inv.add('ruby', 2);
  E.sellAllUnkept({ maxRarity: 'uncommon' });
  assert.equal(inv.count('stone'), 0); assert.equal(inv.count('ruby'), 2);
});

test('API refuses protected, key and kept items', () => {
  const { s, inv, E } = fresh(0);
  inv.add('heartstone', 1); assert.equal(E.sellSlot(0, 1), 0); assert.equal(E.lastError, 'protected');
  assert.equal(E.sellItem('heartstone', 1), 0);
  assert.equal(E.sellItem('lift_gear', 1), 0); assert.equal(E.lastError, 'key');
  inv.add('gold_ore', 2); const gi = s.inv.slots.findIndex(x => x && x.id === 'gold_ore'); inv.toggleKeep(gi);
  assert.equal(E.sellSlot(gi, 1), 0); assert.equal(E.lastError, 'kept');
  assert.equal(E.sellItem('gold_ore', 2), 0, 'sellItem never touches kept stacks');
  assert.ok(E.sellSlot(gi, 1, { allowKept: true }) > 0, 'explicit override after a UI confirm');
  assert.equal(s.coins, E.price('gold_ore'));
});

test('a sale started from inside a sell handler is refused (no re-entrancy) and txLock is balanced', () => {
  const { s, inv, E } = fresh(0);
  inv.add('coal', 2); inv.add('stone', 2);
  let inner = null, innerErr = null; const off = events.on('coins:changed', () => { if (inner === null) { inner = E.sellItem('stone', 2); innerErr = E.lastError; } });
  E.sellItem('coal', 2); off();
  assert.equal(inner, 0); assert.equal(innerErr, 'busy');
  assert.equal(E.lastError, null, 'the outer sale succeeded');
  assert.equal(inv.count('stone'), 2);
  assert.equal(G.txLock || 0, 0);
  assert.equal(s.coins, E.price('coal') * 2);
});

test('sellItem sells across stacks and partial quantities exactly', () => {
  const { s, inv, E } = fresh(0);
  inv.add('stone', 150);
  const c = E.sellItem('stone', 120);
  assert.equal(c, E.price('stone') * 120);
  assert.equal(inv.count('stone'), 30); assert.equal(s.stats.sold, 120);
});

test('shops list today\'s entries with prices and stock; buy debits exactly and respects stock', () => {
  const { s, inv, E } = fresh(10000);
  const list = E.shop('general');
  assert.ok(list.length > 3);
  const seed = list.find(e => e.id.endsWith('_seed'));
  assert.ok(seed, 'season seeds listed');
  const rope = list.find(e => e.id === 'rope'); assert.equal(rope.stock, 10);
  const before = s.coins;
  assert.equal(E.buy('general', 'rope', 4), true);
  assert.equal(s.coins, before - rope.price * 4);
  assert.equal(inv.count('rope'), 4);
  assert.equal(E.shop('general').find(e => e.id === 'rope').stock, 6);
  assert.equal(E.buy('general', 'rope', 7), false); assert.equal(E.lastError, 'stock');
  assert.equal(inv.count('rope'), 4); assert.equal(s.coins, before - rope.price * 4);
  s.world.day += 1;
  assert.equal(E.shop('general').find(e => e.id === 'rope').stock, 10, 'stock refreshes daily');
});

test('buy refuses without coins / space and never loses coins; token prevents a double purchase', () => {
  const { s, inv, E } = fresh(5);
  assert.equal(E.buy('general', 'rope', 1), false); assert.equal(E.lastError, 'coins'); assert.equal(s.coins, 5);
  s.coins = 100000;
  for (let i = 0; i < s.inv.slots.length; i++) s.inv.slots[i] = { id: 'stone', q: 99, keep: false };
  assert.equal(E.buy('general', 'plank', 1), false); assert.equal(E.lastError, 'space'); assert.equal(s.coins, 100000);
  s.inv.slots[0] = null;
  const tok = E.token();
  assert.equal(E.buy('general', 'plank', 1, { tx: tok }), true);
  assert.equal(E.buy('general', 'plank', 1, { tx: tok }), false);
  assert.equal(inv.count('plank'), 1);
});

test('requirements gate shop entries; sell-only bin has no stock', () => {
  const { s, E } = fresh(0);
  assert.equal(E.shop('forge').some(e => e.id === 'iron_bar'), false);
  s.zones.visited.push('emberdeep');
  assert.equal(E.shop('forge').some(e => e.id === 'iron_bar'), true);
  assert.deepEqual(E.shop('bin'), []);
  for (const id in SHOPS) for (const e of SHOPS[id].items) assert.ok(ITEMS[e.id], 'shop item exists: ' + e.id);
});

test('addCoins / spendCoins are exact and emit coins:changed', () => {
  const { s, E } = fresh(50);
  const seen = []; const off = events.on('coins:changed', e => seen.push(e));
  assert.equal(E.spendCoins(60), false); assert.equal(s.coins, 50);
  assert.equal(E.spendCoins(20), true); assert.equal(E.addCoins(5, 'quest'), true);
  assert.equal(E.addCoins(-5), false); assert.equal(E.addCoins(0), false);
  off();
  assert.equal(s.coins, 35);
  assert.deepEqual(seen.map(e => e.delta), [-20, 5]);
});
