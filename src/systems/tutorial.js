// Guided tutorial for new players (owner: SYS story). Every step is completed by the real game event it
// teaches, never by reading a page:
//   bag      open the bag                         ui:open inventory
//   move     walk a few tiles                     player distance (polled)
//   mine_go  find the old mine                    zone:enter mine:*
//   mine     break a rock                         node:broken
//   ore      collect an ore                       item:gained (ore category)
//   rarity   look at ore rarity in the Journal    ui:open journal
//   sell     sell ore                             sell
//   money    earn 50 coins from sales             sell (sum of coins)
//   upgrade  buy an upgrade                       upgrade:done
//   deeper   reach mine floor 2 (a new area)      mine:floor >= 2
// Steps may be finished in any order; the tracker shows the first one still open.
// Save sub-state (lazy, validated on every access): state.tut = { on, done: [ids], skipped, sold, welcomed }.
// New games ask once (welcome screen after the opening scene); older saves are never interrupted and can
// start the tutorial from Help. The Help screen (ui/screens/help.js) starts, skips and restarts it.
import { G } from '../G.js';
import { events } from '../core/events.js';
import { ITEMS } from '../data/items.js';

export const STEPS = ['bag', 'move', 'mine_go', 'mine', 'ore', 'rarity', 'sell', 'money', 'upgrade', 'deeper'];
export const MONEY_GOAL = 50;
const MOVE_GOAL = 48;                 // pixels, three tiles

function T() {
  const s = G.state; if (!s) return null;
  let t = s.tut;
  if (!t || typeof t !== 'object' || Array.isArray(t)) t = s.tut = {};
  if (!Array.isArray(t.done)) t.done = [];
  t.done = t.done.filter((id, i, a) => STEPS.includes(id) && a.indexOf(id) === i);
  t.on = !!t.on; t.skipped = !!t.skipped; t.welcomed = !!t.welcomed;
  t.sold = Number.isFinite(t.sold) && t.sold > 0 ? Math.floor(t.sold) : 0;
  return t;
}

let pendingWelcome = false, calmT = 0, moveFrom = null, moved = 0;

function complete(id) {
  const t = T(); if (!t || !t.on || t.done.includes(id)) return false;
  t.done.push(id);
  const finished = STEPS.every(s => t.done.includes(s));
  events.emit('tutorial:step', { id, done: t.done.length, total: STEPS.length, finished });
  G.audio?.sfx?.(finished ? 'quest_done' : 'ui_tab');
  if (finished) { t.on = false; t.finished = true; events.emit('tutorial:finished', {}); }
  return true;
}

const tutorial = {
  id: 'tutorial',
  STEPS,
  init() {
    events.on('ui:open', ({ id } = {}) => { if (id === 'inventory') complete('bag'); else if (id === 'journal') complete('rarity'); });
    events.on('zone:enter', ({ id } = {}) => { if (String(id || '').startsWith('mine:')) complete('mine_go'); });
    events.on('node:broken', () => complete('mine'));
    events.on('item:gained', ({ id } = {}) => { if (ITEMS[id]?.cat === 'ore') complete('ore'); });
    events.on('sell', ({ coins } = {}) => {
      const t = T(); if (!t || !t.on) return;
      complete('sell');
      t.sold += Math.max(0, Math.floor(Number(coins) || 0));
      if (t.sold >= MONEY_GOAL) complete('money');
    });
    events.on('upgrade:done', () => complete('upgrade'));
    events.on('mine:floor', ({ floor } = {}) => { if ((floor | 0) >= 2) complete('deeper'); });
  },
  start(state, { isNew } = {}) {
    moveFrom = null; moved = 0; calmT = 0;
    const t = T();
    pendingWelcome = !!(isNew && t && !t.welcomed);
  },
  update(dt) {
    const t = G.state && T(); if (!t) return;
    // welcome screen: once, after the opening scene, when nothing else has been on screen for a moment
    // (follow-up scenes start with short delays). Marked as shown only once the screen really opened:
    // the router refuses an open right after another screen closed.
    if (pendingWelcome) {
      const calm = G.mode === 'play' && !G.paused && !(G.ui?.stack?.length) && G.state.flags?.intro_done;
      calmT = calm ? calmT + dt : 0;
      if (calmT >= 1.2 && G.ui?.open?.('help', { tab: 'intro', welcome: true })) { pendingWelcome = false; t.welcomed = true; }
    }
    if (t.on && !t.done.includes('move') && G.player && G.mode === 'play') {
      const p = G.player;
      if (!moveFrom) moveFrom = { x: p.x, y: p.y };
      moved += Math.hypot(p.x - moveFrom.x, p.y - moveFrom.y); moveFrom.x = p.x; moveFrom.y = p.y;
      if (moved >= MOVE_GOAL) complete('move');
    }
  },
  // --- API for the Help screen and HUD ---
  progress() {
    const t = T(); if (!t) return null;
    const current = STEPS.find(s => !t.done.includes(s)) || null;
    return { on: t.on, done: t.done.slice(), total: STEPS.length, count: t.done.length, current, skipped: t.skipped, finished: !current, sold: t.sold };
  },
  begin() { const t = T(); if (!t) return false; t.on = true; t.skipped = false; t.welcomed = true; moveFrom = null; moved = 0; events.emit('tutorial:changed', {}); return true; },
  skip() { const t = T(); if (!t) return false; t.on = false; t.skipped = true; t.welcomed = true; events.emit('tutorial:changed', {}); return true; },
  restart() { const t = T(); if (!t) return false; t.done = []; t.sold = 0; t.finished = false; return tutorial.begin(); },
  complete,
};
export default tutorial;
