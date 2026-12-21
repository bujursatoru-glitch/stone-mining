// Key-value persistence: IndexedDB -> localStorage -> memory (graceful degradation).
const DB = 'stonemining', STORE = 'kv';
let backend = null; const mem = new Map();

function idb() {
  return new Promise((res, rej) => {
    const req = indexedDB.open(DB, 1);
    req.onupgradeneeded = () => req.result.createObjectStore(STORE);
    req.onsuccess = () => res(req.result); req.onerror = () => rej(req.error);
    setTimeout(() => rej(new Error('idb timeout')), 4000);
  });
}
const tx = (db, mode, fn) => new Promise((res, rej) => {
  const t = db.transaction(STORE, mode); const s = t.objectStore(STORE); let out;
  const r = fn(s); if (r) r.onsuccess = () => { out = r.result; };
  t.oncomplete = () => res(out); t.onerror = () => rej(t.error); t.onabort = () => rej(t.error);
});

export async function initStore() {
  try {
    if (typeof indexedDB === 'undefined') throw new Error('no idb');
    const db = await idb();
    backend = {
      kind: 'indexeddb',
      get: k => tx(db, 'readonly', s => s.get(k)),
      set: (k, v) => tx(db, 'readwrite', s => s.put(v, k)),
      del: k => tx(db, 'readwrite', s => s.delete(k)),
      keys: () => tx(db, 'readonly', s => s.getAllKeys()),
    };
    await backend.set('__probe', 1);
  } catch (_) {
    try {
      localStorage.setItem('sm:__probe', '1'); localStorage.removeItem('sm:__probe');
      backend = {
        kind: 'localstorage',
        get: async k => { const v = localStorage.getItem('sm:' + k); return v == null ? undefined : JSON.parse(v); },
        set: async (k, v) => localStorage.setItem('sm:' + k, JSON.stringify(v)),
        del: async k => localStorage.removeItem('sm:' + k),
        keys: async () => Object.keys(localStorage).filter(k => k.startsWith('sm:')).map(k => k.slice(3)),
      };
    } catch (_) {
      backend = { kind: 'memory', get: async k => mem.get(k), set: async (k, v) => { mem.set(k, v); }, del: async k => { mem.delete(k); }, keys: async () => [...mem.keys()] };
    }
  }
  return backend.kind;
}
export const store = {
  get kind() { return backend?.kind; },
  get: k => backend.get(k), set: (k, v) => backend.set(k, v), del: k => backend.del(k), keys: () => backend.keys(),
};
