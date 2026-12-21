// NPCs (owner: SYS life): spawns villagers from def.npcs, runs their daily routes
// (src/data/schedules.js: default / rain / rest-day lists) with tile pathing, friendship
// (100 points = 1 heart, max 10), gifts (likes / loves in src/data/npcs.js), the mailbox
// (letters + small gifts) and visiting NPC homes.
//   state.npcs[id] = { pts, talk: dayLastTalked, gift: dayLastGift, met }
//   state.mail = { got: [ids], read: [ids] }
// API (G.systems.npcs): talk(id) hearts(id) points(id) addFriendship(id, pts, reason) gift(id, itemId)
//   tasteOf(id, itemId) entryFor(id) walkGrid(zone) unreadMail()
// Interaction handlers: npc_home, mail.
import { G } from '../G.js';
import { events } from '../core/events.js';
import { log } from '../core/log.js';
import { registerSpawner } from '../world/world.js';
import { onInteract } from './interact.js';
import { Npc } from '../world/entities/npc.js';
import { NPCS, FRIENDSHIP, MAIL } from '../data/npcs.js';
import { SCHEDULES, REST_DAY } from '../data/schedules.js';
import { ITEMS } from '../data/items.js';
import { atlas } from '../render/atlas.js';
import { t, tr } from '../i18n/i18n.js';
import { buildWalkGrid } from './life/path.js';
import { calendar, isWet } from './life/clock.js';
import { S, today, zoneKey, itemName, itemIconURL, el } from './life/util.js';

const grids = new WeakMap();
const entryCache = new Map();         // npc id -> { key, entry }
const ENTRY_IN = { key: 'in', indoor: true };

const rec = id => {
  const s = S(); if (!s.npcs || typeof s.npcs !== 'object') s.npcs = {};
  let r = s.npcs[id]; if (!r || typeof r !== 'object') r = s.npcs[id] = { pts: 0, talk: 0, gift: 0, met: false };
  if (typeof r.pts !== 'number' || !isFinite(r.pts)) r.pts = 0;
  return r;
};
const mail = () => { const s = S(); const m = s.mail && typeof s.mail === 'object' ? s.mail : (s.mail = { got: [], read: [] }); if (!Array.isArray(m.got)) m.got = []; if (!Array.isArray(m.read)) m.read = []; return m; };
export const points = id => (NPCS[id] && G.state ? rec(id).pts : 0);
export const hearts = id => Math.floor(Math.min(FRIENDSHIP.max, points(id)) / FRIENDSHIP.perHeart);
const npcName = id => tr(NPCS[id]?.name) || id;

export function addFriendship(id, pts, reason) {
  if (!NPCS[id] || !G.state || !pts) return 0;
  const r = rec(id); const before = Math.floor(r.pts / FRIENDSHIP.perHeart);
  r.pts = Math.max(0, Math.min(FRIENDSHIP.max, r.pts + pts));
  const after = Math.floor(r.pts / FRIENDSHIP.perHeart);
  if (after > before) {
    G.ui?.toast?.(t('npc.heart_up', { npc: npcName(id), n: after }), { icon: atlas.has('cine:emote:heart:1') ? atlas.dataURL('cine:emote:heart:1', 2) : null, kind: 'good', ms: 3200 });
    const e = findNpc(id); if (e) G.particles?.emit('heart', e.x, e.y - 26, { n: 3 });
    events.emit('npc:heart', { id, hearts: after });
    checkMail();
  }
  events.emit('npc:friendship', { id, points: pts, total: r.pts, reason });
  return r.pts;
}
export function tasteOf(id, item) {
  const g = NPCS[id]?.gifts || {};
  if (g.love?.includes(item)) return 'love';
  if (g.like?.includes(item)) return 'like';
  if (g.dislike?.includes(item)) return 'dislike';
  return 'neutral';
}
// Give an item (story's gift topic calls this after the player confirms). Returns the taste.
export function gift(id, item) {
  if (!NPCS[id] || !ITEMS[item] || ITEMS[item].key) return false;
  if (!G.inventory.remove(item, 1, { reason: 'gift' })) return false;
  const taste = tasteOf(id, item); const r = rec(id);
  addFriendship(id, FRIENDSHIP.gift[taste], 'gift');      // no birthdays: flat, readable values
  r.gift = today(); r.met = true;
  const e = findNpc(id);
  if (e) G.particles?.emit(taste === 'dislike' ? 'smoke' : 'heart', e.x, e.y - 24, { n: taste === 'love' ? 5 : 2 });
  events.emit('npc:gift', { id, item, taste });
  return taste;
}
function findNpc(id) { const z = G.zone; if (!z) return null; for (const e of z.entities) if (e.alive && e.kind === 'npc' && e.npcId === id) return e; return null; }

// Talk: the story system decides the lines; a short fallback line if it is unavailable.
export async function talk(id) {
  if (!NPCS[id] || !G.state) return false;
  const st = G.systems.story;
  if (st?.npcTalk) {
    try { const r = await st.npcTalk(id); if (r) return true; } catch (e) { log.error('npcTalk', e); }
  }
  const e = findNpc(id); const p = G.player;
  if (e && p) e.dir = Math.abs(p.x - e.x) > Math.abs(p.y - e.y) ? (p.x < e.x ? 'left' : 'right') : (p.y < e.y ? 'up' : 'down');
  onTalked(id);
  const h = hearts(id);
  const key = h >= 6 ? 'npc.fallback_close' : h >= 2 ? 'npc.fallback_warm' : 'npc.fallback';
  G.ui?.toast?.(npcName(id) + ': ' + t(key, { name: G.state.name || '' }), { ms: 3200 });
  return true;
}
function onTalked(id) {
  const r = rec(id); r.met = true;
  if (r.talk !== today()) { r.talk = today(); addFriendship(id, FRIENDSHIP.talk, 'talk'); }
}

// --- schedules ---------------------------------------------------------------------------------
function listFor(id) {
  const sc = SCHEDULES[id]; if (!sc) return null;
  const w = S().world; const cal = calendar(w.day);
  if (isWet(w.weather) && sc.rain) return { list: sc.rain, tag: 'r' };
  if (cal.weekday === REST_DAY && sc.rest) return { list: sc.rest, tag: 's' };
  return { list: sc.default, tag: 'd' };
}
// Active schedule entry for an NPC right now: {key, indoor, zone, tx, ty, opts} (cached object per entry).
export function entryFor(id) {
  const L = listFor(id); if (!L) return null;
  const min = S().world.min; let idx = -1;
  for (let i = 0; i < L.list.length; i++) if (L.list[i][0] <= min) idx = i;
  const key = L.tag + idx + ':' + S().world.day;
  let c = entryCache.get(id);
  if (c && c.key === key) return c.entry;
  let entry;
  if (idx < 0) entry = ENTRY_IN;
  else {
    const e = L.list[idx];
    entry = e[1] == null ? { key, indoor: true } : { key, indoor: false, zone: e[1], tx: e[2], ty: e[3], opts: e[4] || {} };
  }
  entryCache.set(id, { key, entry });
  return entry;
}
const homeDoor = (id, z) => { const h = NPCS[id]?.home; return h && h.zone === zoneKey(z) ? h.door : null; };
function think(npc) {
  const id = npc.npcId; const z = npc.zone; if (!z || !SCHEDULES[id]) return;
  const e = entryFor(id);
  if (!e || e.key === npc.entryKey) return;
  if (!e.indoor && e.zone !== zoneKey(z)) { npc.setEntry(null, homeDoor(id, z)); npc.entryKey = e.key; return; }
  npc.setEntry(e, homeDoor(id, z));
}
export function walkGrid(z) {
  let g = grids.get(z);
  if (!g) { g = buildWalkGrid(z); grids.set(z, g); }
  return g;
}

function spawnNpcs(zone) {
  const list = zone.def.npcs; if (!Array.isArray(list) || !G.state) return;
  entryCache.clear();
  for (const [id, tx, ty] of list) {
    if (!NPCS[id]) continue;
    const npc = new Npc(id, tx * 16 + 8, ty * 16 + 13, { speed: FRIENDSHIP.walkSpeed });
    zone.add(npc);
    if (SCHEDULES[id]) {
      const e = entryFor(id);
      if (e && !e.indoor && e.zone !== zoneKey(zone)) npc.placeAt(null, homeDoor(id, zone));
      else npc.placeAt(e, homeDoor(id, zone));
    } else { npc.anchor = [tx, ty]; npc.entry = { key: 'static', indoor: false, tx, ty, opts: { wander: 1 } }; npc.entryKey = 'static'; }
  }
}

// --- mail -----------------------------------------------------------------------------------------
function mailDue(m) {
  const w = m.when || {}; const day = today(); const cal = calendar(day);
  if (w.day != null && day < w.day) return false;
  if (w.season != null && (cal.season !== w.season || cal.dayOfSeason < (w.dos || 1) || cal.year < (w.minYear || 1))) return false;
  if (w.hearts && hearts(w.hearts[0]) < w.hearts[1]) return false;
  if (w.flag && !(G.systems.quests?.flag?.(w.flag) || S().flags?.[w.flag])) return false;
  return true;
}
function checkMail() {
  if (!G.state) return 0;
  const M = mail(); let n = 0;
  for (const m of MAIL) if (!M.got.includes(m.id) && mailDue(m)) { M.got.push(m.id); n++; }
  return n;
}
export const unreadMail = () => { if (!G.state) return 0; const M = mail(); let n = 0; for (const id of M.got) if (!M.read.includes(id)) n++; return n; };
async function readMail(player, prop) {
  checkMail();
  const M = mail(); const id = M.got.find(x => !M.read.includes(x));
  G.audio?.sfx?.('ui_open', { vol: 0.6 });
  if (!id) { G.ui.toast(t('mail.empty'), { ms: 2200 }); return; }
  const m = MAIL.find(x => x.id === id);
  if (!m) { M.read.push(id); return; }
  const body = el('div', { class: 'life-letter', style: { textAlign: 'left' } },
    el('p', { text: t('mail.' + id + '.body', { name: G.state.name || '' }), style: { whiteSpace: 'pre-line' } }),
    el('p', { text: '— ' + npcName(m.from), style: { textAlign: 'right', fontStyle: 'italic', marginTop: '-6px' } }));
  if (m.gift) {
    const row = el('div', { style: { display: 'flex', gap: '10px', flexWrap: 'wrap', alignItems: 'center', justifyContent: 'center', margin: '4px 0 12px' } });
    for (const it in m.gift) {
      const u = itemIconURL(it, 2);
      row.append(el('span', { style: { display: 'inline-flex', alignItems: 'center', gap: '4px' } }, u ? el('img', { src: u, alt: '', style: { imageRendering: 'pixelated', width: '32px', height: '32px' } }) : null, el('b', { text: '×' + m.gift[it] + ' ' + itemName(it) })));
    }
    body.append(el('p', { text: t('mail.attached'), style: { margin: '0 0 4px', textAlign: 'center' } }), row);
  }
  const left = unreadMail() - 1;
  await G.ui.dialog({ title: t('mail.' + id + '.title'), body, actions: [{ label: m.gift ? t('mail.take') : (left > 0 ? t('mail.next') : t('btn.ok')), value: true, primary: true }], dismiss: true });
  M.read.push(id);
  if (m.gift) {
    G.txLock = (G.txLock || 0) + 1;
    try {
      for (const it in m.gift) {
        const added = G.inventory.add(it, m.gift[it], { source: 'mail' }) || 0;
        if (added < m.gift[it]) { const s = G.state.storage; (s.home || (s.home = [])).push({ id: it, q: m.gift[it] - added }); G.ui.toast(t('mail.to_storage', { item: itemName(it) }), { kind: 'warn' }); }
      }
    } finally { G.txLock--; }
    G.audio?.sfx?.('pickup'); G.particles?.emit('sparkle', prop.x, prop.y - 14, { color: '#ffe8a8', n: 6 });
  }
  events.emit('mail:read', { id });
}
function drawMailFlag(ctx) {
  const z = G.zone; if (!z || zoneKey(z) !== 'greenhaven' || !G.state || !unreadMail()) return;
  const mb = mailboxProp(z); if (!mb) return;
  const bob = Math.round(Math.sin((G.renderer?.time || 0) * 3.4) * 1.5);
  atlas.draw(ctx, 'cine:emote:exclaim:1', mb.x + 1, mb.y - 18 + bob);
}
let mbCache = null;
function mailboxProp(z) { if (mbCache && mbCache.z === z) return mbCache.p; const p = z.props.find(q => q.def.interact === 'mail') || null; mbCache = { z, p }; return p; }

// --- visiting homes ----------------------------------------------------------------------------------
function visitHome(player, prop) {
  const id = prop.opts?.npc; if (!NPCS[id]) return;
  G.audio?.sfx?.('door', { x: prop.x, y: prop.y, vol: 0.5, pitch: 1.2 });
  const e = SCHEDULES[id] ? entryFor(id) : null; const min = S().world.min;
  const outside = findNpc(id);
  if (outside && !outside.inside) {
    G.ui.toast(t('npc.home_out', { npc: npcName(id) }), { ms: 2800 });
    return;
  }
  if (e && e.indoor) {
    if (min >= 22 * 60 || min < 7 * 60) { G.ui.toast(t('npc.home_asleep', { npc: npcName(id) }), { ms: 2800 }); return; }
    talk(id);
    return;
  }
  G.ui.toast(t('npc.home_nobody', { npc: npcName(id) }), { ms: 2800 });
}

const system = {
  id: 'npcs',
  init() {
    registerSpawner((zone) => { try { spawnNpcs(zone); } catch (e) { log.error('npc spawn', e); } }, 30);
    onInteract('npc_home', visitHome);
    onInteract('mail', readMail);
    events.on('npc:talk', p => { if (p && NPCS[p.id] && G.state) onTalked(p.id); });
    events.on('day:start', () => { entryCache.clear(); checkMail(); });
    events.on('flag', () => { if (G.state) checkMail(); });
    G.renderer?.on?.('afterEntities', ctx => drawMailFlag(ctx));
  },
  start(state) {
    entryCache.clear(); mbCache = null;
    for (const id in NPCS) rec(id);
    checkMail();
  },
  night() { entryCache.clear(); },
  think, walkGrid, entryFor,
  talk, hearts, points, addFriendship, addHearts: addFriendship, gift, tasteOf, unreadMail,
  heartsMax: () => FRIENDSHIP.max / FRIENDSHIP.perHeart,
};
export default system;
