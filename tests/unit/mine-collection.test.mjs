import test from 'node:test';
import assert from 'node:assert/strict';
import { makeInventory } from '../../src/systems/inventory.js';
import { makeEconomy } from '../../src/systems/economy.js';
import { makeCollection, BOOK_IDS, MUSEUM_IDS, locations, uses } from '../../src/systems/collection.js';
import { eventFor } from '../../src/systems/mine-events.js';
import { newGame } from '../../src/save/schema.js';
import { MUSEUM_MILESTONES, MINE_EVENTS } from '../../src/data/mine-tuning.js';
import { ZONES } from '../../src/data/zones.js';
import { events } from '../../src/core/events.js';

const fresh = () => { const s = newGame({ seed: 3 }); s.coins = 0; const inv = makeInventory(() => s); const E = makeEconomy(() => s, inv); return { s, inv, E, C: makeCollection(() => s, inv, E) }; };

test('discover records first find date/zone/floor, count and best quality', () => {
  const { s, C } = fresh();
  s.world.day = 4;
  const seen = []; const off = events.on('ore:discovered', e => seen.push(e));
  const a = C.discover('ruby', { zone: 'mine:emberdeep:14', floor: 14, quality: 1, q: 1 });
  s.world.day = 9;
  const b = C.discover('ruby', { zone: 'mine:emberdeep:16', floor: 16, quality: 0, q: 2 });
  off();
  assert.equal(a.first, true); assert.equal(b.first, false);
  const e = C.entry('ruby');
  assert.equal(e.d, 4); assert.equal(e.z, 'mine:emberdeep:14'); assert.equal(e.f, 14); assert.equal(e.deep, 16);
  assert.equal(e.n, 3); assert.equal(e.q, 1);
  assert.deepEqual(seen.map(x => [x.id, x.rarity, x.first]), [['ruby', 'epic', true], ['ruby', 'epic', false]]);
  assert.equal(C.discover('rope', {}), null, 'non-collectibles are ignored');
});

test('museum: one donation per specimen, milestone rewards granted exactly once', () => {
  const { s, inv, C } = fresh();
  const ids = MUSEUM_IDS.slice(0, MUSEUM_MILESTONES[0].n + 1);
  for (const id of ids) inv.add(id, 2);
  for (let i = 0; i < ids.length; i++) {
    const r = C.donate(ids[i]);
    assert.equal(r.ok, true);
    if (i + 1 === MUSEUM_MILESTONES[0].n) assert.equal(r.rewards.length, 1); else assert.equal(r.rewards.length, 0);
  }
  assert.equal(C.donate(ids[0]).reason, 'donated');
  assert.equal(inv.count(ids[0]), 1, 'only one specimen taken');
  assert.equal(s.coins, MUSEUM_MILESTONES[0].coins);
  for (const iid in MUSEUM_MILESTONES[0].items) assert.equal(inv.count(iid), MUSEUM_MILESTONES[0].items[iid]);
  const p = C.progress();
  assert.equal(p.donated, ids.length); assert.equal(p.museumTotal, MUSEUM_IDS.length);
  assert.equal(p.milestones[0].claimed, true); assert.equal(p.next.n, MUSEUM_MILESTONES[1].n);
  assert.equal(C.donate('rope').reason, 'not_eligible');
  assert.ok(MUSEUM_MILESTONES[MUSEUM_MILESTONES.length - 1].n <= MUSEUM_IDS.length, 'last milestone is reachable');
});

test('book listing has locations and uses for every entry', () => {
  const { C } = fresh();
  const list = C.list();
  assert.equal(list.length, BOOK_IDS.length);
  assert.ok(locations('copper_ore').some(l => l.zone === 'greenhaven'));
  assert.ok(locations('ruby').some(l => l.zone === 'emberdeep'));
  assert.ok(uses('copper_ore').some(u => u.kind === 'recipe'));
  assert.ok(uses('copper_bar').some(u => u.kind === 'tool' && u.id === 'pickaxe'));
});

test('mine events are deterministic per seed + day, start after the grace days and stay optional', () => {
  const zones = Object.keys(ZONES);
  for (let d = 1; d <= MINE_EVENTS.graceDays; d++) assert.equal(eventFor(1, d, zones), null);
  let n = 0; const kinds = new Set();
  for (let d = 3; d < 2003; d++) {
    const e = eventFor(42, d, zones, () => 6);
    assert.deepEqual(e, eventFor(42, d, zones, () => 6));
    if (!e) continue; n++; kinds.add(e.kind);
    if (e.kind === 'meteor_shower') assert.equal(e.zone, null); else assert.ok(ZONES[e.zone].mine);
    if (e.kind === 'forgotten_cache') assert.ok(e.floor >= 1 && e.floor <= Math.min(ZONES[e.zone].mine.floors, 8));
  }
  assert.ok(Math.abs(n / 2000 - MINE_EVENTS.chance) < 0.04, 'about ' + MINE_EVENTS.chance + ' of days');
  assert.equal(kinds.size, 4);
  assert.equal(eventFor(42, 50, []), null, 'no mine zones, no event');
});
