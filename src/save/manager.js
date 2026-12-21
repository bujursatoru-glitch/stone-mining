// Save slots with atomic-style writes, backup recovery, autosave and cloud mirror.
//   key 'slot:N'      current save      key 'slot:N:bak'  previous good save
//   key 'slot:N:tmp'  write-ahead copy  key 'meta'        slot summaries for menus
// Never saves while G.txLock > 0 (in the middle of a transaction).
import { store } from './store.js';
import { validate, migrate, SAVE_VERSION } from './schema.js';
import { G } from '../G.js';
import { events } from '../core/events.js';
import { log } from '../core/log.js';
import { cloud } from './cloud.js';

export const SLOTS = [1, 2, 3];
let lastAuto = 0;

function summary(s) {
  return { slot: s.slot, name: s.name, zone: s.player.zone, day: s.world.day, season: s.world.season, year: s.world.year, coins: s.coins, playtime: Math.round(s.playtime), savedAt: s.savedAt, v: s.v };
}
export async function listSlots() {
  const meta = (await store.get('meta').catch(() => null)) || {};
  return SLOTS.map(n => meta[n] || null);
}
async function writeMeta(s) { const meta = (await store.get('meta').catch(() => null)) || {}; meta[s.slot] = summary(s); await store.set('meta', meta); }

// Every write goes through one queue, so two saves never interleave their tmp/bak/slot steps.
// A save requested while another is writing is queued (never refused), and a live-game save that is
// still waiting in the queue is shared by later requests: it snapshots the newest state when it runs.
let chain = Promise.resolve(), liveJob = null;
function enqueue(fn) { const p = chain.then(fn); chain = p.catch(() => { }); return p; }
const sleep = ms => new Promise(r => setTimeout(r, ms));
// Transactions (G.txLock) are synchronous, so a held lock is only seen by a save requested from inside
// one (e.g. an 'upgrade:done' handler): wait for it to be released instead of snapshotting half of it.
async function txReleased(maxMs = 3000) {
  const t0 = Date.now();
  while ((G.txLock || 0) > 0) { if (Date.now() - t0 > maxMs) return false; await sleep(25); }
  return true;
}
// Write a detached snapshot to its slot: tmp (write-ahead) -> keep previous good copy as bak -> slot.
async function writeSnapshot(data) {
  const k = 'slot:' + data.slot;
  await store.set(k + ':tmp', data);
  const prev = await store.get(k);
  if (prev && validate(migrate(structuredClone(prev))).ok) await store.set(k + ':bak', prev);
  await store.set(k, data);
  await store.del(k + ':tmp');
  await writeMeta(data);
  cloud.push(data.slot, data).catch(() => { });
}

export function saveGame(reason = 'manual') {
  if (!G.state) return Promise.resolve(false);
  if (liveJob) return liveJob;
  const job = liveJob = enqueue(async () => {
    liveJob = null;                     // requests from now on need a newer snapshot than this one
    if (!(await txReleased())) { log.warn('save skipped: transaction still open'); events.emit('save:error', { reason, error: 'txLock' }); return false; }
    const s = G.state; if (!s) return false;
    events.emit('save:start', { reason });
    events.emit('save:prepare', { reason });   // systems flush transient world state (e.g. ground drops)
    try {
      // capture live player position
      if (G.player && G.zone) { s.player.x = Math.round(G.player.x); s.player.y = Math.round(G.player.y); s.player.dir = G.player.dir; s.player.zone = G.zone.saveZone || G.zone.id; }
      s.savedAt = Date.now(); s.v = SAVE_VERSION;
      const data = JSON.parse(JSON.stringify(s));     // deep snapshot, detached from live objects
      await writeSnapshot(data);
      events.emit('save:done', { reason });
      return true;
    } catch (e) {
      log.error('save failed', e); events.emit('save:error', { reason, error: String(e) }); return false;
    }
  });
  return job;
}
// Load with recovery chain: the newer valid copy of current / tmp (a tmp copy only survives a write that
// was interrupted before the slot itself was written, so it can hold the latest progress), then backup.
async function readValid(key) {
  let raw; try { raw = await store.get(key); } catch (_) { return null; }
  if (!raw) return null;
  try { const r = validate(migrate(structuredClone(raw))); return r.ok ? r : null; } catch (_) { return null; }
}
export async function loadSlot(n) {
  const k = 'slot:' + n;
  const cur = await readValid(k), tmp = await readValid(k + ':tmp');
  let pick = cur, key = k;
  if (tmp && (!cur || (tmp.state.savedAt || 0) > (cur.state.savedAt || 0))) { pick = tmp; key = k + ':tmp'; }
  if (!pick) { pick = await readValid(k + ':bak'); key = k + ':bak'; }
  if (!pick) return null;
  pick.state.slot = n;
  if (key !== k) log.warn('save recovered from ' + key);
  return { state: pick.state, recoveredFrom: key !== k ? key : null, repairs: pick.errors };
}
// Deleting goes through the write queue too, so an in-flight save can never resurrect a deleted slot.
export function deleteSlot(n) {
  return enqueue(async () => {
    const k = 'slot:' + n;
    for (const key of [k, k + ':tmp', k + ':bak']) await store.del(key).catch(() => { });
    const meta = (await store.get('meta').catch(() => null)) || {}; delete meta[n]; await store.set('meta', meta);
    cloud.remove(n).catch(() => { });
  });
}
// Write an imported / cloud state into slot n. Never touches G.state or the live player: the state is
// snapshotted as given and written through the same queue as live saves.
export function writeImported(n, state) {
  let data;
  try { data = JSON.parse(JSON.stringify(state)); } catch (e) { log.error('import snapshot', e); return Promise.resolve(false); }
  data.slot = n; data.v = SAVE_VERSION; data.savedAt = Date.now();
  return enqueue(async () => {
    try { await writeSnapshot(data); return true; }
    catch (e) { log.error('import write failed', e); events.emit('save:error', { reason: 'import', error: String(e) }); return false; }
  });
}
// Autosave: called by systems at safe milestones (zone change, sleep, after purchases).
export function autosave(reason) {
  const now = performance.now(); if (reason === 'interval' && now - lastAuto < 60000) return;
  lastAuto = now; saveGame(reason);
}
export function installLifecycleSaves() {
  const flush = () => { if (G.state && G.mode !== 'menu') saveGame('background'); };
  document.addEventListener('visibilitychange', () => { if (document.visibilityState === 'hidden') flush(); });
  window.addEventListener('pagehide', flush);
}
