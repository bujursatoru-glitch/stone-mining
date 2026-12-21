// Zone unlock rules (PRD: show unlock conditions clearly, enforce them correctly).
import { ZONES } from '../data/zones.js';
import { TOOLS } from '../data/tools.js';
import { tr } from '../i18n/i18n.js';
export function zoneUnlocked(state, id) {
  const z = ZONES[id]; if (!z) return false; if (!z.unlock) return true;
  if (state.zones.unlocked.includes(id)) return true;
  return requirementsMet(state, z.unlock);
}
export function requirementsMet(state, u) {
  if (u.flag && !state.flags[u.flag]) return false;
  if (u.tool && (state.tools[u.tool[0]] || 0) < u.tool[1]) return false;
  return true;
}
// Human-readable list of unmet requirements: [{text, done}]
export function requirementList(state, id) {
  const z = ZONES[id]; if (!z || !z.unlock) return [];
  const out = []; const u = z.unlock;
  if (u.flag) out.push({ key: 'unlock.' + u.flag, done: !!state.flags[u.flag] });
  if (u.tool) out.push({ key: 'unlock.tool', tool: u.tool[0], level: u.tool[1], name: tr(TOOLS[u.tool[0]].levels[u.tool[1]].name), done: (state.tools[u.tool[0]] || 0) >= u.tool[1] });
  return out;
}
// Call when flags/tools change: records newly unlocked zones and returns them.
export function refreshUnlocks(state) {
  const fresh = [];
  for (const id in ZONES) if (!state.zones.unlocked.includes(id) && zoneUnlocked(state, id)) { state.zones.unlocked.push(id); fresh.push(id); }
  return fresh;
}
