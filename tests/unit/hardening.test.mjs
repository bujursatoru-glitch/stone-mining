// Hostile / malformed quantities must never duplicate items or write NaN into the save.
import test from 'node:test';
import assert from 'node:assert/strict';
import { makeInventory, transfer } from '../../src/systems/inventory.js';
import { makeEconomy } from '../../src/systems/economy.js';
import { makeCrafting } from '../../src/systems/crafting.js';
import { newGame, validate } from '../../src/save/schema.js';
import { G } from '../../src/G.js';

const BAD = [NaN, -5, -Infinity, Infinity, '3', undefined, null, 0.5];
const fresh = () => { const s = newGame({ seed: 7 }); const inv = makeInventory(() => s); return { s, inv, E: makeEconomy(() => s, inv), C: makeCrafting(() => s, inv, makeEconomy(() => s, inv)) }; };
const finiteSlots = arr => arr.every(x => x === null || (Number.isInteger(x.q) && x.q > 0));

test('takeFromSlot ignores non-positive / non-finite quantities', () => {
  for (const q of BAD) {
    const { s, inv } = fresh(); inv.add('stone', 10);
    const got = inv.takeFromSlot(0, q);
    assert.ok(Number.isInteger(got) && got >= 0, `q=${q} returned ${got}`);
    assert.equal(inv.count('stone') + got, 10, `q=${q} must conserve items`);
    assert.ok(finiteSlots(s.inv.slots), `q=${q} left a broken slot`);
  }
});

test('add / remove reject non-finite quantities without corrupting slots', () => {
  for (const q of BAD) {
    const { s, inv } = fresh(); inv.add('coal', 5);
    const a = inv.add('coal', q);
    assert.ok(Number.isInteger(a) && a >= 0, `add q=${q} returned ${a}`);
    const before = inv.count('coal');
    const ok = inv.remove('coal', q);
    assert.equal(typeof ok, 'boolean');
    if (!ok) assert.equal(inv.count('coal'), before);
    assert.ok(finiteSlots(s.inv.slots), `q=${q} left a broken slot`);
    assert.ok(Number.isFinite(inv.count('coal')));
  }
});

test('storage transfer conserves items for any quantity', () => {
  for (const q of BAD) {
    const { s, inv } = fresh(); G.state = s; inv.add('stone', 20);
    const moved = transfer('home', 24, 'store', 0, q);
    assert.ok(Number.isInteger(moved) && moved >= 0, `q=${q} moved ${moved}`);
    const inBox = s.storage.home.reduce((n, x) => n + (x ? x.q : 0), 0);
    assert.equal(inv.count('stone') + inBox, 20, `q=${q} must conserve items`);
    assert.ok(finiteSlots(s.inv.slots) && finiteSlots(s.storage.home));
  }
  G.state = null;
});

test('crafting with a malformed quantity never consumes or creates items', () => {
  for (const q of [NaN, -3, Infinity, 'x']) {
    const { s, inv, C } = fresh(); inv.add('stone', 50);
    C.craft('craft_stone_path', q);
    const total = inv.count('stone') + inv.count('stone_path');
    assert.ok(Number.isFinite(total), `q=${q} produced NaN counts`);
    assert.ok(finiteSlots(s.inv.slots), `q=${q} left a broken slot`);
    assert.equal(validate(JSON.parse(JSON.stringify(s))).errors.length, 0, `q=${q} save needs repairs`);
  }
});

test('selling a malformed quantity never credits coins without removing items', () => {
  for (const q of BAD) {
    const { s, inv, E } = fresh(); inv.add('copper_ore', 10); const c0 = s.coins;
    const coins = E.sellSlot(0, q);
    const sold = 10 - inv.count('copper_ore');
    assert.equal(s.coins - c0, coins);
    assert.equal(coins, sold * E.price('copper_ore'), `q=${q}`);
    assert.ok(Number.isInteger(s.coins));
  }
});
