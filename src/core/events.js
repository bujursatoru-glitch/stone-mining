// Tiny synchronous event bus. Handlers never break the emitter: errors are logged.
import { log } from './log.js';
const map = new Map();
export const events = {
  on(name, fn) {
    let l = map.get(name); if (!l) map.set(name, l = []);
    l.push(fn); return () => events.off(name, fn);
  },
  once(name, fn) { const off = events.on(name, p => { off(); fn(p); }); return off; },
  off(name, fn) { const l = map.get(name); if (l) { const i = l.indexOf(fn); if (i >= 0) l.splice(i, 1); } },
  emit(name, payload) {
    const l = map.get(name); if (!l || !l.length) return;
    for (const fn of l.slice()) { try { fn(payload); } catch (e) { log.error('event ' + name, e); } }
  },
  clear() { map.clear(); },
};
