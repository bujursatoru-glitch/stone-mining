// Quest engine: main chapters, side quests, daily board requests, story flags.
// Pure core (makeQuests) is unit-tested in tests/unit/quests.test.mjs; the default export binds it
// to G (events, inventory, economy, toasts). Data: src/data/quests.js.
//
// Public API (G.systems.quests):
//   flag(name)  setFlag(name, v=true)          story flags (setFlag refreshes zone unlocks + toasts them)
//   active() -> [QuestView]   tracked() -> QuestView|null   track(id)   progress(id) -> {cur, n, frac, objectives}
//   completed() -> [QuestView]  available() -> [QuestView] (side quests not started: prerequisites + giver)
//   start(id) -> bool   isActive(id)   isDone(id)   chapter() -> n   version (increments on any change)
//   boardRequests() -> [Request]  acceptRequest(id) -> bool  deliver(id) -> {ok, reason, missing}
//   talkOptions(npc) -> [{quest, i, type, ready, missing, lines}]  (used by story.npcTalk)
// QuestView: { id, kind:'main'|'side'|'daily', chapter, chapterTitle, title, desc, giver, giverName, tracked,
//   objectives:[{text, cur, n, done, current, where, whereName}], current, done, rewards:{coins, items:[[id,q]], text},
//   destination, prereq:[text] }
import { G } from '../G.js';
import { events } from '../core/events.js';
import { log } from '../core/log.js';
import { QUESTS, QUEST_IDS, MAIN_ORDER, CHAPTERS, BOARD } from '../data/quests.js';
import { ITEMS } from '../data/items.js';
import { ZONES } from '../data/zones.js';
import { NPCS } from '../data/npcs.js';
import { CROPS } from '../data/crops.js';
import { BALANCE } from '../data/balance.js';
import { TOOLS, FACILITIES } from '../data/tools.js';
import { refreshUnlocks } from './unlock.js';
import { t, tr, num } from '../i18n/i18n.js';

const RANK = { common: 0, uncommon: 1, rare: 2, epic: 3, legendary: 4, mythic: 5 };
// Objective types whose value is read from the save state (re-evaluated, never counted).
const STATE_TYPES = new Set(['have', 'upgrade', 'enter', 'floor', 'flag', 'boss', 'visit', 'donate', 'discoverCount', 'earn', 'hearts', 'coins']);
// Event -> counted objective types
const EVENT_TYPES = {
  'item:gained': 'collect', 'node:broken': 'mine', 'ore:discovered': 'discover', 'sell': 'sell',
  'crop:harvested': 'harvest', 'crop:planted': 'plant', 'craft:done': 'craft', 'smelt:done': 'smelt',
  'monster:killed': 'kill',
};
const need = o => o.type === 'upgrade' ? (o.level ?? 1) : o.type === 'floor' ? (o.floor ?? 1) : o.type === 'sell' && o.coins ? o.coins
  : o.type === 'earn' ? o.coins : (o.type === 'deliver' || o.type === 'talk' || o.type === 'flag' || o.type === 'boss' || o.type === 'enter') ? 1 : (o.n ?? 1);
const nameOf = id => tr(ITEMS[id]?.name) || id;
const npcName = id => tr(NPCS[id]?.name) || (id ? id[0].toUpperCase() + id.slice(1) : '');
const zoneName = id => { if (!id) return ''; const z = id.startsWith('mine:') ? id.split(':')[1] : id; return tr(ZONES[z]?.name) || ''; };
// Deterministic 32-bit hash -> [0,1)
function hash01(a, b, c) { let h = (a ^ 0x9e3779b9) >>> 0; h = Math.imul(h ^ (b + 0x7f4a7c15), 2654435761) >>> 0; h = Math.imul(h ^ (c + 0x165667b1), 2246822519) >>> 0; h ^= h >>> 15; h = Math.imul(h, 3266489917) >>> 0; h ^= h >>> 16; return (h >>> 0) / 4294967296; }

// ctx: { state(), inv(), emit(name, payload), notify(kind, data), addCoins(n, reason), addHearts(npc, pts), unlocks(state)->[zoneIds],
//        upgradeLevel(key)->n|undefined, hearts(npc)->n }
export function makeQuests(ctx) {
  let version = 1; const bump = () => { version++; cache.v = -1; };
  const cache = { v: -1, lang: '', tracked: null };
  const S = () => ctx.state();
  const Q = {
    get version() { return version; },
    // ---- state -------------------------------------------------------------------------------
    ensure(st = S()) {
      if (!st) return null;
      st.flags ??= {};
      const q = st.quests ??= {};
      q.active ??= {}; q.done ??= []; q.daily ??= { day: 0, list: [] }; q.daily.list ??= [];
      q.tracked ??= null; q.offered ??= [];
      st.story ??= {}; st.story.deep ??= {};
      return q;
    },
    flag(name) { const st = S(); return !!(st && st.flags && st.flags[name]); },
    setFlag(name, v = true) {
      const st = S(); if (!st) return [];
      Q.ensure(st);
      const old = st.flags[name];
      if (v) st.flags[name] = v === true ? true : v; else delete st.flags[name];
      if (!!old === !!v && old === st.flags[name]) return [];
      ctx.emit('flag', { name, value: v });
      const fresh = ctx.unlocks ? ctx.unlocks(st) : [];
      for (const z of fresh) { ctx.notify('unlock', { zone: z }); ctx.emit('zone:unlocked', { id: z }); }
      bump(); Q.evaluate();
      return fresh;
    },
    // Zones whose requirements became true through another system (tool upgrades, crafted key items,
    // flags written directly): record them and announce them once. silent = no toast (session start).
    syncUnlocks(silent = false) {
      const st = S(); if (!st || !ctx.unlocks) return [];
      Q.ensure(st);
      const fresh = ctx.unlocks(st);
      for (const z of fresh) { if (!silent) ctx.notify('unlock', { zone: z }); ctx.emit('zone:unlocked', { id: z }); }
      if (fresh.length) bump();
      return fresh;
    },
    isActive: id => !!Q.ensure()?.active[id],
    isDone: id => !!Q.ensure()?.done.includes(id),
    chapter() {
      const q = Q.ensure(); if (!q) return 1;
      let ch = 1;
      for (const id of MAIN_ORDER) { const d = QUESTS[id]; if (q.active[id] || q.done.includes(id)) ch = Math.max(ch, d.chapter); }
      for (const id of q.done) { const d = QUESTS[id]; if (d && d.chapterEnd) ch = Math.max(ch, d.chapterEnd + 1); }
      return Math.min(ch, 9);
    },
    reqMet(def, st = S()) {
      const r = def.req || {}; const q = Q.ensure(st);
      if (r.quests && !r.quests.every(x => q.done.includes(x))) return false;
      if (r.flags && !r.flags.every(f => st.flags[f])) return false;
      if (r.zones && !r.zones.every(z => st.zones?.unlocked?.includes(z))) return false;
      if (r.chapter && Q.chapter() < r.chapter) return false;
      return true;
    },
    canStart(id) { const d = QUESTS[id]; const q = Q.ensure(); return !!(d && q && !q.active[id] && !q.done.includes(id) && Q.reqMet(d)); },
    start(id, { silent = false } = {}) {
      if (!Q.canStart(id)) return false;
      const d = QUESTS[id]; const q = Q.ensure();
      q.active[id] = { p: d.obj.map(() => 0), s: 0, day: S().world?.day || 1 };
      const cur = q.tracked;
      const curLive = cur && (q.active[cur] || q.daily.list.some(r => r.id === cur && r.accepted && !r.done));
      if (!curLive || (d.kind === 'main' && QUESTS[cur]?.kind === 'main')) q.tracked = id;
      bump();
      ctx.emit('quest:start', { id });
      if (!silent) ctx.notify('start', { id, def: d });
      Q.check(id);
      return true;
    },
    // ---- objective evaluation --------------------------------------------------------------
    stateValue(o, st = S()) {
      switch (o.type) {
        case 'have': return ctx.inv()?.count(o.item) || 0;
        case 'upgrade': { const l = ctx.upgradeLevel?.(o.key); if (l != null) return l; return st.tools?.[o.key] ?? st.fac?.[o.key] ?? 0; }
        case 'enter': {
          const z = o.zone;
          if (z.startsWith('mine:')) { const zz = z.split(':')[1]; return (st.story?.deep?.[zz] || 0) > 0 ? 1 : 0; }
          return st.zones?.visited?.includes(z) ? 1 : 0;
        }
        case 'floor': return Q.deepest(o.zone, st);
        case 'flag': return st.flags?.[o.flag] ? 1 : 0;
        case 'boss': return st.flags?.['boss_' + o.id] ? 1 : 0;
        case 'visit': return st.zones?.visited?.filter(z => ZONES[z]).length || 0;
        case 'donate': return Array.isArray(st.museum) ? st.museum.length : Object.keys(st.museum || {}).length;
        case 'discoverCount': return Object.keys(st.collection || {}).length;
        case 'earn': return st.stats?.earned || 0;
        case 'hearts': return ctx.hearts?.(o.npc) || 0;
        case 'coins': return st.coins || 0;
      }
      return 0;
    },
    deepest(zone, st = S()) {
      let d = st.story?.deep?.[zone] || 0;
      const m = st.zones?.mines?.[zone];
      if (typeof m === 'number') d = Math.max(d, m);
      else if (m && typeof m === 'object') d = Math.max(d, +m.deepest || 0, +m.max || 0, +m.best || 0, +m.floor || 0);
      return d;
    },
    recordFloor(zone, floor) {
      const st = S(); if (!st || !zone || !(floor > 0)) return;
      Q.ensure(st); const deep = st.story.deep;
      if (!(deep[zone] >= floor)) { deep[zone] = floor; Q.evaluate(); }
    },
    objDone(def, a, i) { return a.p[i] >= need(def.obj[i]); },
    // Indices of objectives currently listening (sequential quests expose one at a time).
    isLive(def, a, i) { return !Q.objDone(def, a, i) && (!def.seq || i === a.s); },
    // Re-read state objectives of one quest and complete it if finished.
    check(id) {
      const q = Q.ensure(); const a = q.active[id]; const d = QUESTS[id]; if (!a || !d) return false;
      let changed = false;
      for (let i = 0; i < d.obj.length; i++) {
        const o = d.obj[i];
        if (def_seqBlocked(d, a, i)) break;
        if (STATE_TYPES.has(o.type) && !(d.seq && i < a.s)) {
          const v = Math.min(Q.stateValue(o), need(o));
          if (o.type === 'have' ? v !== a.p[i] : v > a.p[i]) {
            const was = a.p[i] >= need(o); a.p[i] = v; changed = true;
            if (!was && v >= need(o)) ctx.notify('objective', { id, i, def: d });
          }
        }
        if (d.seq) { if (a.p[i] >= need(o)) { if (a.s === i) { a.s = i + 1; changed = true; } } else break; }
      }
      if (changed) { bump(); ctx.emit('quest:progress', { id }); }
      if (d.obj.every((o, i) => a.p[i] >= need(o))) { Q.complete(id); return true; }
      return changed;
    },
    // Auto-start main quests, refresh state objectives, derive world flags.
    evaluate() {
      const st = S(); const q = Q.ensure(st); if (!q) return;
      if (Q._eval) { Q._again = true; return; }
      Q._eval = true;
      try {
        let guard = 0;
        do {
          Q._again = false;
          // world-state flags (never leave the story stuck if the player progressed another way)
          if ((st.fac?.lift || 0) >= 1 && !st.flags.lift_repaired) Q.setFlag('lift_repaired');
          if (st.keyItems?.cold_gear && !st.flags.cold_gear_owned) Q.setFlag('cold_gear_owned');
          for (const id of MAIN_ORDER) { const d = QUESTS[id]; if (d.auto && !q.active[id] && !q.done.includes(id) && Q.reqMet(d, st)) Q.start(id); }
          for (const id of Object.keys(q.active)) Q.check(id);
        } while (Q._again && ++guard < 8);
      } finally { Q._eval = false; }
    },
    // Counted events
    onEvent(name, p = {}) {
      const st = S(); const q = Q.ensure(st); if (!q) return;
      if (name === 'zone:enter') {
        const id = p.id || p.zone?.id || '';
        if (id.startsWith('mine:')) { const [, z, f] = id.split(':'); Q.recordFloor(z, +f || 0); }
        Q.evaluate(); Q.dailyTick(); return;
      }
      if (name === 'mine:floor') { Q.recordFloor(p.zone, +p.floor || 0); return; }
      if (name === 'boss:defeated') { if (p.id && !st.flags['boss_' + p.id]) Q.setFlag('boss_' + p.id); return; }
      const type = EVENT_TYPES[name]; if (!type) { Q.evaluate(); return; }
      let any = false;
      for (const id of Object.keys(q.active)) {
        const d = QUESTS[id]; const a = q.active[id]; if (!d) continue;
        for (let i = 0; i < d.obj.length; i++) {
          const o = d.obj[i]; if (o.type !== type || !Q.isLive(d, a, i)) continue;
          const inc = Q.match(o, name, p); if (!inc) continue;
          const before = a.p[i]; a.p[i] = Math.min(need(o), a.p[i] + inc); any = true;
          if (a.p[i] !== before) {
            ctx.emit('quest:progress', { id });
            if (a.p[i] >= need(o)) ctx.notify('objective', { id, i, def: d }); else ctx.notify('progress', { id, i, def: d, cur: a.p[i], n: need(o) });
          }
        }
      }
      if (any) { bump(); for (const id of Object.keys(q.active)) Q.check(id); }
      if (name === 'item:gained' || name === 'sell') Q.evaluate();
    },
    // How much an event advances an objective (0 = no match)
    match(o, name, p) {
      const q = Math.max(1, Math.floor(p.q || 1));
      switch (o.type) {
        case 'collect': return p.id === o.item && p.source !== 'quest' ? q : 0;
        case 'mine': { const ore = typeof p.ore === 'string' ? p.ore : (p.ore?.id || p.node?.ore || p.node?.oreId); return !o.ore || o.ore === ore ? 1 : 0; }
        case 'discover': {
          if (o.item && p.id !== o.item) return 0;
          if (o.rarity && (RANK[p.rarity || ITEMS[p.id]?.rarity] ?? -1) < RANK[o.rarity]) return 0;
          return 1;
        }
        case 'sell': if (o.item && p.id !== o.item) return 0; return o.coins ? Math.max(0, Math.floor(p.coins || 0)) : q;
        case 'harvest': case 'plant': return !o.crop || o.crop === p.id ? 1 : 0;
        case 'craft': return !o.recipe || o.recipe === p.recipe || o.recipe === p.id ? q : 0;
        case 'smelt': return !o.item || o.item === p.id ? q : 0;
        case 'kill': return !o.monster || o.monster === p.id ? 1 : 0;
      }
      return 0;
    },
    // Talking to an NPC: what quest business is pending with them.
    talkOptions(npc) {
      const q = Q.ensure(); if (!q) return [];
      const out = [];
      for (const id of Object.keys(q.active)) {
        const d = QUESTS[id]; const a = q.active[id]; if (!d) continue;
        for (let i = 0; i < d.obj.length; i++) {
          const o = d.obj[i]; if (o.npc !== npc || !Q.isLive(d, a, i)) continue;
          if (o.type === 'talk') out.push({ quest: id, i, type: 'talk', ready: true, lines: o.lines });
          else if (o.type === 'deliver') { const missing = ctx.inv().missing(o.items); out.push({ quest: id, i, type: 'deliver', ready: !Object.keys(missing).length, missing, items: o.items, lines: o.lines }); }
        }
      }
      return out;
    },
    // Resolve a talk/deliver objective (after the story system showed the lines). Returns true on progress.
    resolveTalk(id, i) {
      const q = Q.ensure(); const a = q.active[id]; const d = QUESTS[id]; if (!a || !d) return false;
      const o = d.obj[i]; if (!o || !Q.isLive(d, a, i)) return false;
      if (o.type === 'deliver') {
        const inv = ctx.inv(); if (!inv.has(o.items)) return false;
        if (!inv.removeMany(o.items, { reason: 'quest' })) return false;
      } else if (o.type !== 'talk') return false;
      a.p[i] = 1; bump();
      ctx.emit('quest:progress', { id }); ctx.notify('objective', { id, i, def: d });
      Q.check(id); Q.evaluate();
      return true;
    },
    // ---- completion & rewards (exactly once) ------------------------------------------------
    complete(id) {
      const q = Q.ensure(); const d = QUESTS[id]; if (!d || q.done.includes(id)) { delete q.active[id]; return false; }
      q.done.push(id); delete q.active[id];            // guard first: rewards can never be granted twice
      if (q.tracked === id) q.tracked = null;
      bump();
      Q.grant(d.reward, id);
      ctx.emit('quest:complete', { id });
      ctx.notify('complete', { id, def: d });
      if (d.chapterEnd) ctx.emit('story:chapter', { n: d.chapterEnd + 1, ended: d.chapterEnd });
      Q.evaluate();
      return true;
    },
    grant(r = {}, src = 'quest') {
      if (!r) return;
      if (r.coins) ctx.addCoins(r.coins, 'quest');
      if (r.items) for (const id in r.items) Q.giveItem(id, r.items[id]);
      if (r.hearts) for (const n in r.hearts) ctx.addHearts?.(n, r.hearts[n], src);
      if (r.flags) for (const f of r.flags) Q.setFlag(f);
    },
    // Items never get lost: overflow goes to home storage.
    giveItem(id, n) {
      const inv = ctx.inv(); if (!ITEMS[id] || !(n > 0)) return 0;
      const added = inv.add(id, n, { source: 'quest' });
      const left = n - added;
      if (left > 0) {
        const st = S(); const home = Array.isArray(st.storage?.home) ? st.storage.home : ((st.storage ??= {}).home = []);
        let rem = left; const stack = ITEMS[id].stack || 99;
        for (const s of home) { if (!rem) break; if (s && s.id === id && s.q < stack) { const m = Math.min(rem, stack - s.q); s.q += m; rem -= m; } }
        for (let k = 0; k < home.length && rem; k++) if (!home[k]) { const m = Math.min(rem, stack); home[k] = { id, q: m, keep: false }; rem -= m; }
        while (rem > 0) { const m = Math.min(rem, stack); home.push({ id, q: m, keep: false }); rem -= m; }
        ctx.notify('overflow', { id, q: left });
      }
      return n;
    },
    // ---- tracking & views -------------------------------------------------------------------
    touch() { bump(); },
    track(id) { const q = Q.ensure(); if (!q) return false; if (id && !q.active[id] && !q.daily.list.some(r => r.id === id && r.accepted && !r.done)) return false; q.tracked = id || null; bump(); ctx.emit('quest:tracked', { id }); return true; },
    view(id) {
      const q = Q.ensure(); const d = QUESTS[id];
      if (!d) { const r = q.daily.list.find(x => x.id === id); return r ? Q.requestView(r) : null; }
      const a = q.active[id]; const isDone = q.done.includes(id);
      const objectives = d.obj.map((o, i) => {
        const n = need(o); const cur = isDone ? n : a ? a.p[i] : 0;
        const inv = ctx.inv();
        const items = o.items ? Object.keys(o.items).map(id => ({ id, n: o.items[id], have: Math.min(o.items[id], inv?.count(id) || 0), name: nameOf(id) })) : null;
        const where = o.where || (o.type === 'floor' || o.type === 'enter' || o.type === 'boss' ? o.zone || o.where : null) || (o.npc ? NPCS[o.npc]?.zone : null);
        return { text: objText(o, a, Q, ctx), cur, n, done: isDone || (a ? a.p[i] >= n : false), current: !!a && Q.isLive(d, a, i), where, whereName: zoneName(where), items, type: o.type };
      });
      const cur = objectives.findIndex(o => o.current);
      return {
        id, kind: d.kind, chapter: d.chapter || null, chapterTitle: d.chapter ? tr(CHAPTERS[d.chapter]) : '', title: tr(d.title), desc: tr(d.desc),
        giver: d.giver || null, giverName: d.giver ? npcName(d.giver) : '', tracked: q.tracked === id, done: isDone, active: !!a,
        objectives, current: cur, destination: cur >= 0 ? objectives[cur].whereName : '', rewards: rewardView(d.reward), prereq: prereqText(d, Q),
      };
    },
    active() {
      const q = Q.ensure(); if (!q) return [];
      const ids = Object.keys(q.active).filter(id => QUESTS[id]);
      ids.sort((a, b) => (QUESTS[a].kind === 'main' ? 0 : 1) - (QUESTS[b].kind === 'main' ? 0 : 1) || QUEST_IDS.indexOf(a) - QUEST_IDS.indexOf(b));
      const out = ids.map(id => Q.view(id));
      for (const r of q.daily.list) if (r.accepted && !r.done) out.push(Q.requestView(r));
      return out;
    },
    completed() { const q = Q.ensure(); return q ? q.done.filter(id => QUESTS[id]).map(id => Q.view(id)) : []; },
    available() {
      const q = Q.ensure(); if (!q) return [];
      return QUEST_IDS.filter(id => QUESTS[id].kind === 'side' && !q.active[id] && !q.done.includes(id)).map(id => ({ ...Q.view(id), ready: Q.reqMet(QUESTS[id]) }));
    },
    tracked() {
      const q = Q.ensure(); if (!q) return null;
      const lang = tr({ id: 'id', en: 'en' });
      if (cache.v === version && cache.lang === lang) return cache.tracked;
      let id = q.tracked;
      const req = id && q.daily.list.find(r => r.id === id && r.accepted && !r.done);
      if (!id || (!q.active[id] && !req)) {
        id = Object.keys(q.active).find(x => QUESTS[x]?.kind === 'main') || Object.keys(q.active)[0] || q.daily.list.find(r => r.accepted && !r.done)?.id || null;
      }
      cache.v = version; cache.lang = lang; cache.tracked = id ? Q.view(id) : null;
      return cache.tracked;
    },
    progress(id) {
      const v = Q.view(id); if (!v) return null;
      let cur = 0, n = 0; for (const o of v.objectives) { cur += Math.min(o.cur, o.n) / o.n; n += 1; }
      return { cur: v.objectives.filter(o => o.done).length, n: v.objectives.length, frac: n ? cur / n : 0, objectives: v.objectives };
    },
    // ---- daily board ------------------------------------------------------------------------
    dailyTick() {
      const st = S(); const q = Q.ensure(st); if (!q) return;
      const day = st.world?.day || 1;
      if (q.daily.day === day && q.daily.list.length) return;
      const keep = q.daily.list.filter(r => r.accepted && !r.done);
      const fresh = [];
      const season = BALANCE.seasons[st.world?.season || 0];
      const pool = BOARD.pool.filter(([npc, item, , , av]) => ITEMS[item] && (!av || (av === 'season' ? (CROPS[item]?.seasons || []).includes(season) : st.zones?.unlocked?.includes(av))));
      const used = new Set(keep.map(r => r.npc + ':' + r.item));
      const seed = (st.seed >>> 0) || 1;
      for (let k = 0, tries = 0; fresh.length < BOARD.perDay && tries < 40 && pool.length; tries++, k++) {
        const e = pool[Math.floor(hash01(seed, day, k) * pool.length)];
        const key = e[0] + ':' + e[1]; if (used.has(key) || fresh.some(r => r.npc === e[0])) continue;
        used.add(key);
        const n = e[2] + Math.floor(hash01(seed, day, k + 100) * (e[3] - e[2] + 1));
        const bonus = BOARD.bonus[0] + hash01(seed, day, k + 200) * (BOARD.bonus[1] - BOARD.bonus[0]);
        const coins = Math.max(10, Math.round((ITEMS[e[1]].price || 5) * n * bonus / 5) * 5);
        fresh.push({ id: 'd' + day + '_' + fresh.length, npc: e[0], item: e[1], n, coins, hearts: BOARD.hearts, day, accepted: false, done: false });
      }
      q.daily = { day, list: keep.concat(fresh) };
      bump(); ctx.emit('board:refresh', { day });
    },
    requestView(r) {
      const have = ctx.inv()?.count(r.item) || 0;
      return {
        id: r.id, kind: 'daily', npc: r.npc, npcName: npcName(r.npc), giver: r.npc, giverName: npcName(r.npc), item: r.item, itemName: nameOf(r.item), n: r.n, have,
        coins: r.coins, hearts: r.hearts, accepted: r.accepted, done: r.done, canDeliver: r.accepted && !r.done && have >= r.n,
        tracked: Q.ensure().tracked === r.id, active: r.accepted && !r.done,
        title: t('board.req_title', { npc: npcName(r.npc), item: nameOf(r.item) }),
        desc: t('board.req_desc.' + r.npc, { n: r.n, item: nameOf(r.item) }),
        objectives: [{ text: t('qo.deliver_one', { n: r.n, item: nameOf(r.item), npc: npcName(r.npc) }), cur: Math.min(have, r.n), n: r.n, done: r.done, current: !r.done, where: 'greenhaven', whereName: zoneName('greenhaven') }],
        current: 0, destination: zoneName('greenhaven'), rewards: rewardView({ coins: r.coins }), prereq: [], chapter: null, chapterTitle: '',
      };
    },
    boardRequests() { Q.dailyTick(); const q = Q.ensure(); return q ? q.daily.list.filter(r => !r.done || r.day === q.daily.day).map(r => Q.requestView(r)) : []; },
    acceptRequest(id) {
      Q.dailyTick(); const q = Q.ensure(); const r = q.daily.list.find(x => x.id === id);
      if (!r || r.accepted || r.done) return false;
      if (q.daily.list.filter(x => x.accepted && !x.done).length >= BOARD.maxAccepted) { ctx.notify('board_full', {}); return false; }
      r.accepted = true;
      if (!q.tracked || (!q.active[q.tracked] && !q.daily.list.some(x => x.id === q.tracked && x.accepted && !x.done))) q.tracked = r.id;
      bump(); ctx.emit('request:accepted', { id }); ctx.notify('request_accept', { r });
      return true;
    },
    deliver(id) {
      const q = Q.ensure(); const r = q.daily.list.find(x => x.id === id);
      if (!r) return { ok: false, reason: 'unknown' };
      if (r.done) return { ok: false, reason: 'done' };
      if (!r.accepted) { if (!Q.acceptRequest(id)) return { ok: false, reason: 'full' }; }
      const inv = ctx.inv(); const have = inv.count(r.item);
      if (have < r.n) return { ok: false, reason: 'missing', missing: { [r.item]: r.n - have } };
      if (!inv.remove(r.item, r.n, { reason: 'request' })) return { ok: false, reason: 'missing' };
      r.done = true;                                     // reward-once guard
      if (q.tracked === id) q.tracked = null;
      ctx.addCoins(r.coins, 'request');
      ctx.addHearts?.(r.npc, r.hearts, 'request');
      bump(); ctx.emit('request:done', { id, npc: r.npc, item: r.item, n: r.n, coins: r.coins }); ctx.notify('request_done', { r });
      return { ok: true, coins: r.coins };
    },
  };
  return Q;
}
function def_seqBlocked(d, a, i) { return d.seq && i > a.s; }

function objText(o, a, Q, ctx) {
  if (o.text) return tr(o.text);
  const n = need(o); const v = { n, item: o.item ? nameOf(o.item) : '', npc: o.npc ? npcName(o.npc) : '', zone: zoneName(o.zone || o.where), floor: o.floor };
  switch (o.type) {
    case 'talk': return t('qo.talk', v);
    case 'deliver': return t('qo.deliver', { ...v, items: Object.keys(o.items).map(id => o.items[id] + '× ' + nameOf(id)).join(', ') });
    case 'have': return t('qo.have', v);
    case 'collect': return t('qo.collect', v);
    case 'mine': return o.ore ? t('qo.mine_ore', { ...v, item: nameOf(o.ore) }) : t('qo.mine', v);
    case 'discover': return o.item ? t('qo.discover_item', v) : o.rarity ? t('qo.discover_rarity', { ...v, rarity: t('rarity.' + o.rarity) }) : t('qo.discover', v);
    case 'sell': return o.coins ? t('qo.sell_coins', { ...v, n: num(o.coins) }) : t('qo.sell', v);
    case 'earn': return t('qo.earn', { n: num(o.coins) });
    case 'upgrade': { const L = (TOOLS[o.key] || FACILITIES[o.key])?.levels?.[o.level]; return t('qo.upgrade', { ...v, tool: L ? tr(L.name) : o.key }); }
    case 'enter': return o.zone.startsWith('mine:') ? t('qo.enter_mine', v) : t('qo.enter', v);
    case 'floor': return t('qo.floor', v);
    case 'harvest': return o.crop ? t('qo.harvest_crop', { ...v, item: nameOf(o.crop) }) : t('qo.harvest', v);
    case 'plant': return t('qo.plant', v);
    case 'craft': return t('qo.craft', v);
    case 'smelt': return o.item ? t('qo.smelt_item', v) : t('qo.smelt', v);
    case 'kill': return o.monster ? t('qo.kill_monster', { ...v, monster: t('qm.' + o.monster) }) : t('qo.kill', v);
    case 'boss': return t('qo.boss', { ...v, boss: t('qb.' + o.id) });
    case 'flag': return t('qo.flag.' + o.flag);
    case 'visit': return t('qo.visit', v);
    case 'donate': return t('qo.donate', v);
    case 'discoverCount': return t('qo.discover_count', v);
  }
  return o.type;
}
function rewardView(r = {}) {
  const items = r.items ? Object.keys(r.items).map(id => [id, r.items[id]]) : [];
  const parts = [];
  if (r.coins) parts.push(t('qr.coins', { n: num(r.coins) }));
  for (const [id, q] of items) parts.push((q > 1 ? q + '× ' : '') + nameOf(id));
  if (r.hearts) for (const n in r.hearts) parts.push(t('qr.hearts', { npc: npcName(n) }));
  return { coins: r.coins || 0, items, hearts: r.hearts || null, text: parts.join(' · ') };
}
function prereqText(d, Q) {
  const out = []; const r = d.req || {};
  for (const id of r.quests || []) if (!Q.isDone(id)) out.push(t('qp.quest', { title: tr(QUESTS[id]?.title) }));
  for (const f of r.flags || []) if (!Q.flag(f)) out.push(t('qo.flag.' + f));
  if (d.giver && d.kind === 'side') out.push(t('qp.giver', { npc: npcName(d.giver) }));
  return out;
}

// ---------------------------------------------------------------------------------------------
// G-bound system
let engine = null;
const toastQ = { last: '', t: 0 };
function notify(kind, d) {
  const ui = G.ui; if (!ui) return;
  try {
    if (kind === 'start') {
      ui.toast(t('quest.new', { title: tr(d.def.title) }), { kind: 'quest', icon: icon('ui:quest'), ms: 3200 });
      G.audio?.sfx('ui_open', { pitch: 1.2 });
    } else if (kind === 'objective') {
      const a = engine.ensure().active[d.id];
      const remaining = a && d.def.obj.some((o, i) => a.p[i] < need(o));
      if (!remaining) return;                                   // the completion toast follows
      const o = engine.view(d.id)?.objectives[d.i];
      if (o) ui.toast('✔ ' + o.text, { kind: 'quest', icon: icon('ui:check'), ms: 2400 });
      G.audio?.sfx('ui_tab', { pitch: 1.3 });
    } else if (kind === 'progress') {
      const now = performance.now(); const v = engine.view(d.id); const o = v?.objectives[d.i]; if (!o) return;
      const key = d.id + ':' + d.i;
      if (toastQ.last === key && now - toastQ.t < 1500) return;      // throttle progress spam
      toastQ.last = key; toastQ.t = now;
      if (d.n > 1 && (d.n <= 12 || d.cur % Math.ceil(d.n / 8) === 0)) ui.toast(o.text + ' ' + num(d.cur) + '/' + num(d.n), { kind: 'quest', ms: 1600 });
    } else if (kind === 'complete') {
      const r = rewardView(d.def.reward);
      ui.toast(t('quest.done', { title: tr(d.def.title) }) + (r.text ? ' — ' + r.text : ''), { kind: 'quest done', icon: icon('ui:star'), ms: 4200, rarity: d.def.kind === 'main' ? 'legendary' : 'rare' });
      G.audio?.sfx('quest_done');
    } else if (kind === 'unlock') {
      ui.toast(t('quest.zone_unlocked', { zone: zoneName(d.zone) }), { kind: 'quest', icon: icon('ui:map'), ms: 4500, rarity: 'epic' });
      G.audio?.stinger?.('unlock');
    } else if (kind === 'overflow') {
      ui.toast(t('quest.overflow', { item: nameOf(d.id), n: d.q }), { kind: 'warn', ms: 3500 });
    } else if (kind === 'request_accept') {
      ui.toast(t('board.accepted', { npc: npcName(d.r.npc) }), { kind: 'quest', icon: icon('i:' + d.r.item) });
    } else if (kind === 'request_done') {
      ui.toast(t('board.done', { npc: npcName(d.r.npc), n: num(d.r.coins) }), { kind: 'quest done', icon: icon('ui:coin'), ms: 3200 });
      G.audio?.sfx('coin'); G.audio?.sfx('quest_done', { vol: 0.6 });
    } else if (kind === 'board_full') {
      ui.toast(t('board.full', { n: BOARD.maxAccepted }), { kind: 'warn' }); G.audio?.sfx('ui_error');
    }
  } catch (e) { log.error('quest notify', e); }
}
const icon = name => (G.atlas?.has?.(name) ? G.atlas.dataURL(name, 2) : null);
function addCoins(n, reason) {
  const eco = G.systems.economy;
  if (eco && typeof eco.addCoins === 'function') { eco.addCoins(n, reason); return; }
  const st = G.state; st.coins = (st.coins || 0) + n; events.emit('coins:changed', { delta: n, total: st.coins, reason });
}
function addHearts(npc, pts, reason) {
  const N = G.systems.npcs;
  const f = N && (N.addFriendship || N.addHearts || N.friendship);
  if (typeof f === 'function') { try { f.call(N, npc, pts, reason); return; } catch (e) { log.error('hearts', e); } }
  events.emit('npc:friendship', { id: npc, points: pts, reason });
}

const system = {
  id: 'quests',
  init() {
    engine = makeQuests({
      state: () => G.state, inv: () => G.inventory, emit: (n, p) => events.emit(n, p), notify, addCoins, addHearts,
      unlocks: st => refreshUnlocks(st),
      upgradeLevel: key => { const u = G.systems.upgrades; try { return typeof u?.level === 'function' ? u.level(key) : undefined; } catch (_) { return undefined; } },
      hearts: npc => { try { return G.systems.npcs?.hearts?.(npc) || 0; } catch (_) { return 0; } },
    });
    system.engine = engine;
    for (const name of ['item:gained', 'node:broken', 'ore:discovered', 'sell', 'crop:harvested', 'crop:planted', 'craft:done', 'smelt:done', 'monster:killed', 'boss:defeated', 'zone:enter', 'mine:floor'])
      events.on(name, p => { if (G.state) engine.onEvent(name, p || {}); });
    for (const name of ['upgrade:done', 'item:lost', 'item:gained', 'inventory:changed', 'flag', 'coins:changed', 'museum:donate', 'collection:donate', 'pet:adopted', 'settings:changed'])
      events.on(name, () => { if (G.state) { dirty = true; engine.touch(); } });
    for (const name of ['flag', 'upgrade:done', 'craft:done', 'item:gained']) events.on(name, () => { unlockDirty = true; });
    events.on('day:start', () => { if (G.state) engine.dailyTick(); });
  },
  start(state) { engine.ensure(state); dirty = true; acc = 0; unlockDirty = false; engine.dailyTick(); try { engine.syncUnlocks(true); } catch (e) { log.error('unlocks', e); } },
  update(dt) {
    if (!G.state) return;
    acc += dt;
    if (unlockDirty) { unlockDirty = false; try { engine.syncUnlocks(); } catch (e) { log.error('unlocks', e); } }
    if (dirty || acc > 1) { dirty = false; acc = 0; engine.evaluate(); }
  },
  // API passthrough
  flag: n => engine.flag(n), setFlag: (n, v) => engine.setFlag(n, v),
  startQuest: id => engine.start(id), canStart: id => engine.canStart(id), isActive: id => engine.isActive(id), isDone: id => engine.isDone(id),
  active: () => engine.active(), tracked: () => engine.tracked(), track: id => engine.track(id), progress: id => engine.progress(id),
  view: id => engine.view(id), completed: () => engine.completed(), available: () => engine.available(), chapter: () => engine.chapter(),
  chapterTitle: n => tr(CHAPTERS[n]), talkOptions: npc => engine.talkOptions(npc), resolveTalk: (id, i) => engine.resolveTalk(id, i),
  boardRequests: () => engine.boardRequests(), acceptRequest: id => engine.acceptRequest(id), deliver: id => engine.deliver(id),
  grant: (r, src) => engine.grant(r, src), giveItem: (id, n) => engine.giveItem(id, n), deepest: z => engine.deepest(z),
  get version() { return engine ? engine.version : 0; },
};
let dirty = false, acc = 0, unlockDirty = false;
export default system;
