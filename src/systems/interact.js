// Prop interaction handlers keyed by prop def.interact (doors, bins, beds, signs...).
//   onInteract('bed', (player, prop) => {...})
import { G } from '../G.js';
import { log } from '../core/log.js';
const handlers = new Map();
export function onInteract(key, fn) { handlers.set(key, fn); }
export default {
  id: 'interact',
  init() {},
  prop(player, p) {
    const h = handlers.get(p.def.interact);
    if (!h) { log.once('nointer:' + p.def.interact, 'no interaction handler for ' + p.def.interact); return; }
    h(player, p);
  },
};
