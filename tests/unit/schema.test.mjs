import test from 'node:test';
import assert from 'node:assert/strict';
import { newGame, validate, migrate, exportString, importString, SAVE_VERSION } from '../../src/save/schema.js';

test('new game validates without repairs', () => {
  const r = validate(newGame());
  assert.equal(r.ok, true); assert.deepEqual(r.errors, []);
  assert.equal(r.state.v, SAVE_VERSION);
});
test('validate repairs corrupted fields instead of resetting progress', () => {
  const s = newGame(); s.coins = 1234; s.tools.pickaxe = 99; s.inv.slots[0] = { id: 'nope', q: 3 }; s.inv.slots[1] = { id: 'ruby', q: -5 }; s.world = 'x'; s.player.hp = NaN;
  const r = validate(s);
  assert.equal(r.ok, true); assert.equal(r.state.coins, 1234);
  assert.equal(r.state.tools.pickaxe, 5);
  assert.equal(r.state.inv.slots[0], null); assert.equal(r.state.inv.slots[1], null);
  assert.equal(typeof r.state.world.day, 'number');
  assert.ok(r.state.player.hp > 0);
});
test('rejects non-saves', () => { assert.equal(validate(null).ok, false); assert.equal(validate({ foo: 1 }).ok, false); });
test('export/import round-trip with checksum', () => {
  const s = newGame({ name: 'Ayu' }); s.coins = 777;
  const str = exportString(s);
  const r = importString(str); assert.equal(r.ok, true); assert.equal(r.state.coins, 777); assert.equal(r.state.name, 'Ayu');
  const bad = str.slice(0, -6) + 'AAAAAA';
  assert.equal(importString(bad).ok, false);
});
test('migrate is a no-op for current version', () => { const s = newGame(); assert.equal(migrate(s).v, SAVE_VERSION); });
