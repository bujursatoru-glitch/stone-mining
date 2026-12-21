import test from 'node:test';
import assert from 'node:assert/strict';
import { makeInventory } from '../../src/systems/inventory.js';
import { newGame } from '../../src/save/schema.js';

const fresh = () => { const s = newGame(); return { s, inv: makeInventory(() => s) }; };

test('add stacks up to stack size and fills empty slots', () => {
  const { s, inv } = fresh();
  assert.equal(inv.add('stone', 150), 150);
  assert.equal(inv.count('stone'), 150);
  assert.equal(s.inv.slots.filter(Boolean).length, 2);
  assert.deepEqual(s.inv.slots.filter(Boolean).map(x => x.q), [99, 51]);
});
test('add returns partial amount when full and never exceeds capacity', () => {
  const { s, inv } = fresh();
  const cap = s.inv.slots.length * 99;
  assert.equal(inv.add('coal', cap + 10), cap);
  assert.equal(inv.count('coal'), cap);
  assert.equal(inv.add('copper_ore', 1), 0);
});
test('remove is all-or-nothing', () => {
  const { inv } = fresh();
  inv.add('copper_ore', 5);
  assert.equal(inv.remove('copper_ore', 6), false);
  assert.equal(inv.count('copper_ore'), 5);
  assert.equal(inv.remove('copper_ore', 5), true);
  assert.equal(inv.count('copper_ore'), 0);
});
test('removeMany is atomic', () => {
  const { inv } = fresh();
  inv.add('copper_bar', 3); inv.add('coal', 1);
  assert.equal(inv.removeMany({ copper_bar: 3, coal: 2 }), false);
  assert.equal(inv.count('copper_bar'), 3);
  assert.equal(inv.removeMany({ copper_bar: 3, coal: 1 }), true);
  assert.equal(inv.count('copper_bar') + inv.count('coal'), 0);
});
test('key items bypass slots and are never blocked by a full bag', () => {
  const { s, inv } = fresh();
  inv.add('stone', s.inv.slots.length * 99);
  assert.equal(inv.add('lift_gear', 1), 1);
  assert.equal(inv.count('lift_gear'), 1);
});
test('sort merges stacks without changing totals', () => {
  const { s, inv } = fresh();
  s.inv.slots[0] = { id: 'stone', q: 10, keep: false }; s.inv.slots[5] = { id: 'stone', q: 20, keep: true }; s.inv.slots[3] = { id: 'ruby', q: 1, keep: false };
  inv.sort();
  assert.equal(inv.count('stone'), 30); assert.equal(inv.count('ruby'), 1);
  assert.equal(s.inv.slots[0].id, 'ruby');
  assert.equal(s.inv.slots.filter(Boolean).length, 2);
});
test('resize never deletes items', () => {
  const { s, inv } = fresh();
  for (let i = 0; i < 12; i++) s.inv.slots[i] = { id: 'stone', q: 1, keep: false };
  inv.resize(10);
  assert.equal(inv.count('stone'), 10); assert.equal(s.storage.home.length, 2);
});
