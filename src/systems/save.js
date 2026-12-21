// Save system glue: autosave hooks + periodic safety autosave.
import { G } from '../G.js';
import { autosave, saveGame, installLifecycleSaves } from '../save/manager.js';
let t = 0;
export default {
  id: 'save',
  init() { installLifecycleSaves(); this.autosave = autosave; this.save = saveGame; },
  update(dt) { G.state.playtime += dt; t += dt; if (t > 90) { t = 0; autosave('interval'); } },
};
