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
let saving = false, pending = false, lastAuto = 0;

function summary(s) {
  return { slot: s.slot, name: s.name, zone: s.player.zone, day: s.world.day, season: s.world.season, year: s.world.year, coins: s.coins, playtime: Math.round(s.playtime), savedAt: s.savedAt, v: s.v };
}
export async function listSlots() {
  const meta = (await store.get('meta').catch(() => null)) || {};
  return SLOTS.map(n => meta[n] || null);
}
async function writeMeta(s) { const meta = (await store.get('meta').catch(() => null)) || {}; meta[s.slot] = summary(s); await store.set('meta', meta); }

export async function saveGame(reason = 'manual') {
  const s = G.state; if (!s) return false;
  if ((G.txLock || 0) > 0) { pending = true; return false; }
  if (saving) { pending = true; return false; }
  saving = true; events.emit('save:start', { reason });
  try {
    // capture live player position
    if (G.player && G.zone) { s.player.x = Math.round(G.player.x); s.player.y = Math.round(G.player.y); s.player.dir = G.player.dir; s.player.zone = G.zone.saveZone || G.zone.id; }
    s.savedAt = Date.now(); s.v = SAVE_VERSION;
    const data = JSON.parse(JSON.stringify(s));     // deep snapshot, detached from live objects
    const k = 'slot:' + s.slot;
    await store.set(k + ':tmp', data);
    const prev = await store.get(k);
    if (prev && validate(migrate(structuredClone(prev))).ok) await store.set(k + ':bak', prev);
    await store.set(k, data);
    await store.del(k + ':tmp');
    await writeMeta(data);
    events.emit('save:done', { reason });
    cloud.push(s.slot, data).catch(() => { });
    return true;
  } catch (e) {
    log.error('save failed', e); events.emit('save:error', { reason, error: String(e) }); return false;
  } finally {
    saving = false;
    if (pending) { pending = false; setTimeout(() => saveGame('retry'), 250); }
  }
}
// Load with recovery chain: current -> tmp (interrupted write) -> backup.
export async function loadSlot(n) {
  const k = 'slot:' + n;
  for (const key of [k, k + ':tmp', k + ':bak']) {
    let raw; try { raw = await store.get(key); } catch (_) { continue; }
    if (!raw) continue;
    const r = validate(migrate(structuredClone(raw)));
    if (r.ok) { r.state.slot = n; if (key !== k) log.warn('save recovered from ' + key); return { state: r.state, recoveredFrom: key !== k ? key : null, repairs: r.errors }; }
  }
  return null;
}
export async function deleteSlot(n) {
  const k = 'slot:' + n;
  for (const key of [k, k + ':tmp', k + ':bak']) await store.del(key).catch(() => { });
  const meta = (await store.get('meta').catch(() => null)) || {}; delete meta[n]; await store.set('meta', meta);
  cloud.remove(n).catch(() => { });
}
export async function writeImported(n, state) { state.slot = n; const prev = G.state; G.state = state; try { return await saveGame('import'); } finally { if (prev && prev.slot !== n) G.state = prev; } }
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
