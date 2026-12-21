// Optional cloud mirror of save slots using the artifact `db` capability (private
// per-user docs: data/users/<uid>/save_slot<N>; 4 segments = a document). Fully optional: every call
// fails soft and the game never waits on it during play.
import { log } from '../core/log.js';
let dbP = null, uidP = null, status = 'unknown';
async function db() {
  if (!dbP) dbP = (async () => { try { return window.claude?.use ? await window.claude.use('db') : null; } catch (_) { return null; } })();
  return dbP;
}
async function uid() {
  if (!uidP) uidP = (async () => { try { const u = window.claude?.use ? await window.claude.use('user') : null; return u ? await u.id() : null; } catch (_) { return null; } })();
  return uidP;
}
const inflight = new Map();
const withTimeout = (p, ms) => Promise.race([p, new Promise((_, rej) => setTimeout(() => rej(new Error('timeout')), ms))]);
async function ref(slot) { const [d, u] = await Promise.all([db(), uid()]); if (!d || !u) return null; return d.doc(`data/users/${u}/save_slot${slot}`); }
export const cloud = {
  get status() { return status; },
  async available() { try { const r = await withTimeout(ref(1), 15000); status = r ? 'ready' : 'off'; return !!r; } catch (_) { status = 'off'; return false; } },
  // One write at a time per doc: a push while one is in flight replaces the queued data.
  push(slot, data) {
    const q = inflight.get(slot);
    if (q) { q.next = data; return q.done; }
    const entry = { next: null, done: null };
    entry.done = (async () => { let d = data, ok = false; while (d) { ok = await this._push(slot, d); d = entry.next; entry.next = null; } inflight.delete(slot); return ok; })();
    inflight.set(slot, entry); return entry.done;
  },
  async _push(slot, data) {
    try {
      const r = await withTimeout(ref(slot), 15000); if (!r) { status = 'off'; return false; }
      const json = JSON.stringify(data);
      await withTimeout(r.set({ savedAt: data.savedAt, v: data.v, name: data.name, day: data.world.day, size: json.length, data: json }), 20000);
      status = 'synced'; return true;
    } catch (e) { status = 'error'; log.warn('cloud push failed', e); return false; }
  },
  async pull(slot) {
    try {
      const r = await withTimeout(ref(slot), 15000); if (!r) return null;
      const snap = await withTimeout(r.get(), 15000); if (!snap.exists) return null;
      const d = snap.data(); if (snap.metadata?.fromCache) return { ...d, cached: true };
      return d;
    } catch (e) { log.warn('cloud pull failed', e); return null; }
  },
  async remove(slot) { try { const r = await ref(slot); if (r) await r.delete(); } catch (_) { } },
};
