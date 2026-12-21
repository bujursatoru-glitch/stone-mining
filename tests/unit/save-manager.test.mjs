// Save manager: serialized writes, import isolation, crash recovery. Runs on the in-memory store
// backend (no IndexedDB/localStorage in Node).
import test from 'node:test';
import assert from 'node:assert/strict';
import { G } from '../../src/G.js';
import { initStore, store } from '../../src/save/store.js';
import { saveGame, loadSlot, writeImported, deleteSlot, listSlots } from '../../src/save/manager.js';
import { newGame } from '../../src/save/schema.js';

await initStore();
const reset = () => { G.state = null; G.player = null; G.zone = null; G.txLock = 0; };

test('a save requested while another is writing succeeds and stores the newest state', async () => {
  reset();
  G.state = newGame({ slot: 1, name: 'A' }); G.state.coins = 10;
  const p1 = saveGame('interval');
  G.state.coins = 99;                       // changes made while the first write is in flight
  const p2 = saveGame('manual');
  assert.equal(await p1, true);
  assert.equal(await p2, true, 'manual save must not fail just because an autosave was running');
  const r = await loadSlot(1);
  assert.equal(r.state.coins, 99);
});

test('a save requested inside a transaction waits for it instead of failing', async () => {
  reset();
  G.state = newGame({ slot: 1 }); G.state.coins = 5;
  G.txLock = 1;
  const p = saveGame('manual');
  setTimeout(() => { G.state.coins = 7; G.txLock = 0; }, 60);
  assert.equal(await p, true);
  assert.equal((await loadSlot(1)).state.coins, 7, 'the snapshot is taken after the transaction finished');
});

test('importing into a slot never touches the live game state or leaks the live player position', async () => {
  reset();
  const live = newGame({ slot: 1, name: 'Live' }); live.coins = 1;
  G.state = live;
  G.player = { x: 999, y: 888, dir: 'left' }; G.zone = { id: 'emberdeep' };
  const imported = newGame({ slot: 2, name: 'Imported' }); imported.coins = 4242;
  imported.player.zone = 'mosslight'; imported.player.x = 100; imported.player.y = 120;
  const busy = saveGame('interval');        // an autosave of the live game is in flight
  const ok = await writeImported(3, imported);
  await busy;
  assert.equal(ok, true);
  assert.equal(G.state, live, 'live state object is unchanged');
  assert.equal(G.state.slot, 1);
  const r = await loadSlot(3);
  assert.equal(r.state.coins, 4242);
  assert.equal(r.state.slot, 3);
  assert.equal(r.state.player.zone, 'mosslight');
  assert.equal(r.state.player.x, 100, 'live player x must not leak into the imported save');
});

test('an interrupted write (newer tmp copy) is recovered instead of silently loading older progress', async () => {
  reset();
  const old = newGame({ slot: 2 }); old.coins = 1; old.savedAt = 1000;
  const newer = newGame({ slot: 2 }); newer.coins = 2; newer.savedAt = 2000;
  await store.set('slot:2', old);
  await store.set('slot:2:tmp', newer);    // crash after the write-ahead copy, before the slot write
  const r = await loadSlot(2);
  assert.equal(r.state.coins, 2);
  assert.equal(r.recoveredFrom, 'slot:2:tmp');
});

test('a stale tmp copy older than the slot is ignored', async () => {
  reset();
  const cur = newGame({ slot: 2 }); cur.coins = 5; cur.savedAt = 5000;
  const stale = newGame({ slot: 2 }); stale.coins = 4; stale.savedAt = 4000;
  await store.set('slot:2', cur); await store.set('slot:2:tmp', stale);
  const r = await loadSlot(2);
  assert.equal(r.state.coins, 5); assert.equal(r.recoveredFrom, null);
});

test('a corrupt slot falls back to the backup', async () => {
  reset();
  const bak = newGame({ slot: 3 }); bak.coins = 77; bak.savedAt = 10;
  await store.set('slot:3', 'garbage'); await store.del('slot:3:tmp'); await store.set('slot:3:bak', bak);
  const r = await loadSlot(3);
  assert.equal(r.state.coins, 77); assert.equal(r.recoveredFrom, 'slot:3:bak');
});

test('second save keeps the previous good save as backup; delete removes every copy', async () => {
  reset();
  G.state = newGame({ slot: 1 }); G.state.coins = 1; await saveGame('a');
  G.state.coins = 2; await saveGame('b');
  assert.equal((await store.get('slot:1:bak')).coins, 1);
  assert.equal(await store.get('slot:1:tmp'), undefined, 'write-ahead copy is removed after a good write');
  assert.equal((await listSlots())[0].coins, 2);
  await deleteSlot(1);
  assert.equal(await loadSlot(1), null);
  assert.equal((await listSlots())[0], null);
});
