// Achievements & titles (owner: SYS story). Local only, no tracking.
// Unlocked ids live in state.ach (schema); own counters and the chosen title in state.achData (lazy).
// API (G.systems.achievements):
//   list() -> [{id, icon, name, desc, unlocked, cur, goal, title}]   unlocked() -> [id]
//   titles() -> [{id, name, unlocked, active}]   setTitle(id|null) -> bool   title() -> string (active title name)
//   check() forces an evaluation (normally throttled, event-driven).
import { G } from '../G.js';
import { events } from '../core/events.js';
import { log } from '../core/log.js';
import { t, tr } from '../i18n/i18n.js';
import { ITEMS } from '../data/items.js';
import { ZONES } from '../data/zones.js';
import { ACHIEVEMENTS, ACH, RARITY_ORDER } from '../data/achievements.js';
import { NPC_IDS } from '../data/npcs.js';

const RANK = Object.fromEntries(RARITY_ORDER.map((r, i) => [r, i]));
let dirty = true, acc = 0, ready = false;

function data() {
  const s = G.state; if (!s) return null;
  if (!Array.isArray(s.ach)) s.ach = [];
  const d = (s.achData ??= {});
  d.c ??= {}; d.at ??= {}; if (d.title === undefined) d.title = null;
  return d;
}
// Measurement context for the data checks (built per evaluation; evaluations are throttled).
function context() {
  const s = G.state; const d = data();
  const book = s.collection && typeof s.collection === 'object' ? s.collection : {};
  let best = -1, bookN = 0;
  for (const id in book) { bookN++; const r = RANK[ITEMS[id]?.rarity]; if (r > best) best = r; }
  const Q = G.systems.quests;
  let deepest = 0;
  for (const z in ZONES) { let f = 0; try { f = Q?.deepest?.(z) || 0; } catch (_) { } if (f > deepest) deepest = f; }
  let hearts = 0;
  for (const n of NPC_IDS) { let h = 0; try { h = G.systems.npcs?.hearts?.(n) || 0; } catch (_) { } if (h > hearts) hearts = h; }
  const done = s.quests?.done || [];
  let side = 0, pages = 0;
  for (const id of done) if (id.startsWith('s_')) side++;
  for (const f in s.flags || {}) if (f.startsWith('page_') && s.flags[f]) pages++;
  return {
    stats: s.stats || {}, c: d.c,
    flag: n => !!(s.flags && s.flags[n]),
    found: r => (best >= RANK[r] ? 1 : 0),
    book: bookN, museum: Array.isArray(s.museum) ? s.museum.length : 0,
    tool: k => (s.tools?.[k] | 0), fac: k => (s.fac?.[k] | 0),
    deepest, visited: (s.zones?.visited || []).filter(z => ZONES[z]).length,
    done: id => done.includes(id), sideDone: side, hearts, pets: Array.isArray(s.pets) ? s.pets.length : 0, pages,
  };
}
const icon = name => (G.atlas?.has?.(name) ? G.atlas.dataURL(name, 2) : (G.atlas?.has?.('ui:star') ? G.atlas.dataURL('ui:star', 2) : null));

function evaluate(silent = false) {
  const s = G.state; if (!s || !data()) return [];
  const x = context(); const fresh = [];
  for (const a of ACHIEVEMENTS) {
    if (s.ach.includes(a.id)) continue;
    let v = 0; try { v = +a.value(x) || 0; } catch (_) { v = 0; }
    if (v >= a.goal) { s.ach.push(a.id); data().at[a.id] = Math.round(s.playtime || 0); fresh.push(a); }
  }
  if (!fresh.length) return fresh;
  for (const a of fresh) {
    events.emit('achievement', { id: a.id, title: !!a.title });
    if (silent) continue;
    G.ui?.toast?.(t('ach.unlocked', { title: tr(a.name) }), { icon: icon(a.icon), kind: 'quest done', rarity: a.title ? 'legendary' : 'epic', ms: 4200 });
    if (a.title) setTimeout(() => G.ui?.toast?.(t('ach.title_unlocked', { title: tr(a.title) }), { icon: icon('ui:star'), kind: 'quest', ms: 3600 }), 900);
  }
  if (!silent) G.audio?.sfx('level_up');
  // a first title becomes the active one automatically
  const d = data(); if (!d.title) { const tt = fresh.find(a => a.title); if (tt) d.title = tt.id; }
  return fresh;
}

const system = {
  id: 'achievements',
  init() {
    const mark = () => { dirty = true; };
    for (const n of ['node:broken', 'ore:discovered', 'sell', 'coins:changed', 'upgrade:done', 'craft:done', 'smelt:done', 'crop:harvested', 'monster:killed',
      'boss:defeated', 'zone:enter', 'mine:floor', 'quest:complete', 'flag', 'pet:adopted', 'museum:donate', 'collection:donate', 'npc:friendship', 'npc:gift']) events.on(n, mark);
    events.on('request:done', () => { const d = data(); if (d) { d.c.requests = (d.c.requests || 0) + 1; dirty = true; } });
  },
  start() {
    data(); ready = false; dirty = true; acc = 0;
  },
  update(dt) {
    if (!G.state) return;
    acc += dt;
    // first evaluation of a session is silent (older saves catching up don't spam toasts)
    if (!ready) { if (acc > 1.5) { ready = true; acc = 0; try { evaluate(true); } catch (e) { log.error('ach', e); } dirty = false; } return; }
    if (G.mode !== 'play' || G.paused) return;               // never pop toasts over scenes or menus
    if ((dirty && acc > 0.5) || acc > 5) { acc = 0; dirty = false; try { evaluate(false); } catch (e) { log.error('ach', e); } }
  },
  check() { return evaluate(false).map(a => a.id); },
  unlocked: () => (G.state?.ach || []).slice(),
  list() {
    const s = G.state; if (!s) return [];
    const x = context();
    return ACHIEVEMENTS.map(a => {
      let v = 0; try { v = +a.value(x) || 0; } catch (_) { v = 0; }
      const un = s.ach.includes(a.id);
      return { id: a.id, icon: a.icon, name: tr(a.name), desc: tr(a.desc), unlocked: un, cur: un ? a.goal : Math.min(v, a.goal), goal: a.goal, title: a.title ? tr(a.title) : null, at: data().at[a.id] ?? null };
    });
  },
  titles() {
    const s = G.state; const d = data(); if (!s || !d) return [];
    return ACHIEVEMENTS.filter(a => a.title).map(a => ({ id: a.id, name: tr(a.title), unlocked: s.ach.includes(a.id), active: d.title === a.id, from: tr(a.name) }));
  },
  setTitle(id) {
    const s = G.state; const d = data(); if (!s || !d) return false;
    if (id == null) { d.title = null; events.emit('title:changed', { id: null }); return true; }
    if (!ACH[id]?.title || !s.ach.includes(id)) return false;
    d.title = id; events.emit('title:changed', { id }); G.audio?.sfx('ui_click');
    return true;
  },
  title() { const d = data(); return d?.title && ACH[d.title]?.title ? tr(ACH[d.title].title) : ''; },
};
export default system;
