// Story system (owner: SYS story): NPC conversations, cinematics, Mara's journal pages, story prop
// interactions (lore, sign, bridge, pump, observatory, gate, altar, board) and contextual hints.
// Public API (G.systems.story):
//   npcTalk(npcId) -> Promise<bool>          conversation chosen from quests / requests / flags / hearts / time
//   say(npcId|'narrator'|'journal', lines, {expr, vars}) -> Promise<choiceValue>
//   play(sceneId, {replay, args}) -> Promise<bool>     scenes() -> [{id, title, unlocked}]
//   pages() / journalEntries() -> [{id, title, text, unlocked}]      chapter() -> n
//   npcMark(npcId) -> 'quest' | 'deliver' | 'offer' | 'request' | null  (marker above an NPC's head)
//   hint(id, opts) -> bool      inspect(textKey, vars) -> Promise      seen(sceneId) -> bool
// Sub-state (lazy): state.story = { seen, talk, stage, thanked, offered, gift, giftAsk, hints, choices }
import { G } from '../G.js';
import { events } from '../core/events.js';
import { log } from '../core/log.js';
import { t, tr, onLang } from '../i18n/i18n.js';
import { onInteract } from './interact.js';
import { QUESTS } from '../data/quests.js';
import { NPCS, FRIENDSHIP } from '../data/npcs.js';
import { ITEMS } from '../data/items.js';
import { ZONES } from '../data/zones.js';
import { SCENES, SCENE_IDS, ARRIVALS, BOSS_INTROS } from '../data/cinematics.js';
import { director, findNpc, findProp } from '../cinematic/director.js';
import { drawEmotes, emote } from '../cinematic/actor.js';
import '../cinematic/art.js';
import { makeLines, makeLine } from '../cinematic/lines.js';
import { hints } from '../cinematic/hints.js';
import { QUEST_TALK, TALKERS, ROTATING, STAGE_OF_CHAPTER, EXPR, GIFT_EXPR, GIFT_POINTS, LORE_PAGES, PAGES } from '../cinematic/talk.js';
import { dialogue } from '../ui/screens/dialogue.js';

const RANK = { common: 0, uncommon: 1, rare: 2, epic: 3, legendary: 4, mythic: 5 };
const S = () => {
  const st = G.state; if (!st) return null;
  const s = (st.story ??= {});
  s.seen ??= []; s.talk ??= {}; s.stage ??= {}; s.thanked ??= []; s.offered ??= {}; s.gift ??= {}; s.giftAsk ??= {}; s.hints ??= []; s.choices ??= {};
  return s;
};
const Q = () => G.systems.quests;
const day = () => G.state?.world?.day || 1;
const flag = n => !!Q()?.flag?.(n);
const setFlag = (n, v = true) => Q()?.setFlag?.(n, v);
const inv = () => G.inventory;
const hasKey = id => (inv()?.count?.(id) || 0) > 0;
const itemName = id => tr(ITEMS[id]?.name) || id;
const npcName = id => tr(NPCS[id]?.name) || id;
const hearts = id => { try { return G.systems.npcs?.hearts?.(id) || 0; } catch (_) { return 0; } };
const hour = () => { try { const n = G.systems.time?.now?.(); if (n && typeof n.hour === 'number') return n.hour; } catch (_) { } return Math.floor((G.state?.world?.min ?? 360) / 60) % 24; };
const weather = () => G.state?.world?.weather || 'sun';
// Dev boots (?dev=<zone>, used for art/map screenshots) get no automatic scenes or hints unless &story=1.
const auto = () => { try { const q = new URLSearchParams(location.search); return !q.has('dev') || q.has('story'); } catch (_) { return true; } };
const later = (ms, fn) => setTimeout(() => { if (G.state) { try { fn(); } catch (e) { log.error('story', e); } } }, ms);

// ---------------------------------------------------------------------------------------------
// Conversation lock: NPC talk and inspections pause the player (G.mode 'cinematic') without
// pausing the world, and always hand control back.
const talk = { active: false, ent: null };
async function withTalk(fn) {
  if (director.playing) { try { return await fn(); } catch (e) { log.error('story talk', e); return undefined; } }
  if (talk.active || !G.state || director.busy) return undefined;
  talk.active = true;
  const p = G.player;
  const wasPlay = G.mode === 'play';
  if (wasPlay) G.mode = 'cinematic';
  if (p) { p.vx = p.vy = 0; if (p.state === 'action') { p.state = 'move'; p.act = null; } p.anim?.play?.('idle'); }
  let r;
  try {
    const ok = await dialogue.ensure({ cine: false });
    dialogue.keepOpen = true;      // no flicker between the parts of one conversation
    if (ok) r = await fn();
  } catch (e) { log.error('story talk', e); }
  finally {
    dialogue.flush(); dialogue.close();
    if (talk.ent) { talk.ent.talking = false; talk.ent = null; }
    if (G.mode === 'cinematic' && !director.playing) G.mode = G.state ? 'play' : G.mode;
    talk.active = false;
  }
  return r;
}
const play = list => dialogue.play(makeLines(list));
// Play a conversation script with branching choices (see src/cinematic/talk.js). rec = key under which
// the decision is remembered in state.story.choices. Returns the last choice value.
async function playScript(list, rec) {
  let buf = [], last;
  for (const spec of list) {
    if (spec && !Array.isArray(spec) && spec.choices) {
      if (buf.length) { await play(buf); buf = []; }
      if (!G.state || !dialogue.isOpen()) return last;
      const v = await play([spec]);
      const ch = spec.choices.find(c => c.value === v) || spec.choices.find(c => c.cancel) || spec.choices[0];
      last = ch.value;
      const s = S(); if (rec && s) s.choices[rec] = ch.value;
      if (ch.hearts) Q()?.grant?.({ hearts: ch.hearts }, 'talk');
      events.emit('story:choice', { id: rec, value: ch.value });
      if (ch.reply) await playScript(ch.reply, null);
    } else buf.push(spec);
  }
  if (buf.length) await play(buf);
  return last;
}

// ---------------------------------------------------------------------------------------------
// NPC talk
function itemsText(req) { return Object.keys(req).map(id => req[id] + '× ' + itemName(id)).join(', '); }
const exprOf = (key, def = 'neutral') => EXPR[key] || def;

async function questTopic(npc) {
  const opts = Q()?.talkOptions?.(npc) || [];
  if (!opts.length) return false;
  const o = opts.find(x => x.type === 'talk') || opts.find(x => x.type === 'deliver' && x.ready) || opts[0];
  const tk = QUEST_TALK[o.lines] || null;
  if (o.type === 'talk') {
    if (tk?.lines) await playScript(tk.lines, o.lines);
    Q().resolveTalk(o.quest, o.i);
    return true;
  }
  // deliver
  if (!o.ready) {
    await play([[npc, 'neutral', tk?.need || 'dlg.need', { items: itemsText(o.missing) }]]);
    return true;
  }
  const yes = await play([{ who: npc, expr: 'happy', key: tk?.ask || 'dlg.need', vars: { items: itemsText(o.items) }, choices: [{ key: 'dlg.deliver_yes', value: true }, { key: 'dlg.deliver_no', value: false, cancel: true }] }]);
  if (yes && Q().resolveTalk(o.quest, o.i)) { G.audio?.sfx('coin'); if (tk?.done) await play(tk.done); }
  else if (yes) await play([[npc, 'worried', 'dlg.need', { items: itemsText(inv()?.missing?.(o.items) || o.items) }]]);
  return true;
}
async function requestTopic(npc) {
  const reqs = (Q()?.boardRequests?.() || []).filter(r => r.npc === npc && r.canDeliver);
  if (!reqs.length) return false;
  const r = reqs[0];
  const yes = await play([{ who: npc, expr: 'happy', key: 'dlg.board_ready', vars: { n: r.n, item: r.itemName }, choices: [{ key: 'dlg.deliver_yes', value: true }, { key: 'dlg.deliver_no', value: false, cancel: true }] }]);
  if (!yes) return true;
  const res = Q().deliver(r.id);
  if (res?.ok) await play([[npc, 'happy', 'dlg.board_done', { n: res.coins ?? r.coins, item: r.itemName }]]);
  return true;
}
async function thanksTopic(npc, s) {
  const done = G.state.quests?.done || [];
  const id = done.find(q => QUESTS[q]?.kind === 'side' && QUESTS[q].giver === npc && !s.thanked.includes(q));
  if (!id) return false;
  s.thanked.push(id);
  await play([[npc, 'happy', `dlg.${npc}.thanks`, { title: tr(QUESTS[id].title) }]]);
  return true;
}
function offerFor(npc, s) {
  const list = Q()?.available?.() || [];
  return list.find(v => v.giver === npc && v.ready && s.offered[v.id] !== day()) || null;
}
async function offerTopic(npc, s) {
  const v = offerFor(npc, s); if (!v) return false;
  const yes = await play([{ who: npc, expr: 'neutral', key: 'so.' + v.id, choices: [{ key: 'dlg.offer_yes', value: true }, { key: 'dlg.offer_no', value: false, cancel: true }] }]);
  if (yes) { Q().startQuest(v.id); Q().track?.(v.id); await play([[npc, 'happy', `dlg.${npc}.offer_yes`]]); }
  else { s.offered[v.id] = day(); await play([[npc, 'neutral', `dlg.${npc}.offer_no`]]); }
  return true;
}
async function smallTalk(npc, s) {
  const rec = (s.talk[npc] ??= { day: 0, n: 0, r: 0 });
  const first = rec.day !== day();
  if (first) { rec.day = day(); rec.n = 0; }
  rec.n++;
  const lines = [];
  if (first) {
    const h = hour(); const w = weather();
    const g = (w === 'rain' || w === 'storm') ? 'rain' : h >= 20 || h < 5 ? 'night' : h >= 17 ? 'evening' : h < 11 ? 'morning' : null;
    if (g) { const k = `dlg.${npc}.${g}`; lines.push([npc, exprOf(k, 'happy'), k]); }
  }
  const stage = STAGE_OF_CHAPTER[Q()?.chapter?.() || 1] || 1;
  if ((s.stage[npc] || 0) < stage) {
    s.stage[npc] = stage;
    const k = `dlg.${npc}.s${stage}`; lines.push([npc, exprOf(k), k]);
    if (npc === 'sera' && stage === 7 && flag('ending_exploit')) lines.push([npc, exprOf('dlg.sera.s7x'), 'dlg.sera.s7x']);
  } else if (first || lines.length === 0) {
    const k = `dlg.${npc}.r${(rec.r++ % ROTATING) + 1}`; lines.push([npc, exprOf(k), k]);
  }
  const hz = hearts(npc);
  if (first && hz >= 4 && (day() % 3 === 0 || hz >= 8)) { const k = `dlg.${npc}.close${hz >= 7 ? 2 : 1}`; lines.push([npc, exprOf(k, 'happy'), k]); }
  if (lines.length) await play(lines);
}
function giftable(sl) {
  const d = sl && ITEMS[sl.id];
  return !!d && !d.key && d.cat !== 'quest' && !d.noGift;
}
async function giftTopic(npc, s) {
  const sl = inv()?.selected?.(); if (!giftable(sl)) return false;
  if (s.gift[npc] === day() || s.giftAsk[npc] === day()) return false;
  const id = sl.id;
  const yes = await play([{ who: 'player', expr: 'neutral', key: 'dlg.gift_ask', vars: { item: itemName(id), npc: npcName(npc) }, choices: [{ key: 'dlg.gift_yes', value: true }, { key: 'dlg.gift_no', value: false, cancel: true }] }]);
  s.giftAsk[npc] = day();
  if (!yes) return true;
  let taste = null;
  const N = G.systems.npcs;
  if (typeof N?.gift === 'function') {
    let r; try { r = N.gift(npc, id); } catch (e) { log.error('gift', e); r = false; }
    if (r === false || r == null) return true;
    taste = typeof r === 'string' ? r : (r.taste || r.reaction || r.tier || null);
  } else {
    if (!inv().remove(id, 1, { reason: 'gift' })) return true;
    taste = tasteOf(npc, id);
    Q()?.grant?.({ hearts: { [npc]: GIFT_POINTS[taste] ?? GIFT_POINTS.neutral } }, 'gift');
    events.emit('npc:gift', { id: npc, item: id, taste });
  }
  if (!GIFT_EXPR[taste]) taste = tasteOf(npc, id);
  s.gift[npc] = day();
  const ent = talk.ent || findNpc(npc);
  if (ent) emote(ent, taste === 'love' ? 'heart' : taste === 'dislike' ? 'anger' : taste === 'like' ? 'note' : 'dots', 1.6);
  G.audio?.sfx(taste === 'dislike' ? 'ui_error' : 'pickup', { pitch: taste === 'love' ? 1.3 : 1 });
  await play([[npc, GIFT_EXPR[taste], `dlg.${npc}.gift_${taste}`, { item: itemName(id) }]]);
  return true;
}
function tasteOf(npc, id) {
  const g = NPCS[npc]?.gifts || {};
  if (g.love?.includes(id)) return 'love';
  if (g.like?.includes(id)) return 'like';
  if (g.dislike?.includes(id)) return 'dislike';
  return 'neutral';
}
// Daily chat friendship (the life system defers the whole conversation to us, so we grant it here,
// in its own record shape: state.npcs[id] = { pts, talk, gift, met }).
function dailyTalk(npc) {
  const st = G.state; if (!st) return;
  if (!st.npcs || typeof st.npcs !== 'object') st.npcs = {};
  let r = st.npcs[npc]; if (!r || typeof r !== 'object') r = st.npcs[npc] = { pts: 0, talk: 0, gift: 0, met: false };
  r.met = true;
  if (r.talk !== day()) { r.talk = day(); Q()?.grant?.({ hearts: { [npc]: FRIENDSHIP.talk || 10 } }, 'talk'); }
}
async function conversation(npc) {
  const s = S(); if (!s) return false;
  events.emit('npc:talk', { id: npc });
  dailyTalk(npc);
  if (await questTopic(npc)) return true;
  let did = await requestTopic(npc);
  did = (await thanksTopic(npc, s)) || did;
  if (!did) did = await offerTopic(npc, s);
  if (!did) await smallTalk(npc, s);
  await giftTopic(npc, s);
  s.talks = (s.talks || 0) + 1;
  if (s.talks === 3) hints.hint('gift');
  return true;
}
async function npcTalk(npc) {
  if (!NPCS[npc] || !G.state) return false;
  if (!TALKERS.includes(npc)) return false;
  const ent = findNpc(npc); const p = G.player;
  if (ent && p && Math.hypot(p.x - ent.x, p.y - ent.y) < 72) {
    const dx = p.x - ent.x, dy = p.y - ent.y;
    ent.dir = Math.abs(dx) > Math.abs(dy) ? (dx < 0 ? 'left' : 'right') : (dy < 0 ? 'up' : 'down');
    p.dir = Math.abs(dx) > Math.abs(dy) ? (dx < 0 ? 'right' : 'left') : (dy < 0 ? 'down' : 'up');
  }
  const r = await withTalk(async () => { talk.ent = ent; if (ent) ent.talking = true; return conversation(npc); });
  marks.v = -1;
  return !!r;
}

// Markers above NPC heads (cached per quest version and day).
const marks = { v: -1, day: 0, map: Object.create(null) };
function npcMark(npc) {
  const q = Q(); if (!q || !G.state || !TALKERS.includes(npc)) return null;
  const s = S();
  if (marks.v !== q.version || marks.day !== day()) {
    marks.v = q.version; marks.day = day(); for (const k in marks.map) delete marks.map[k];
    const reqs = q.boardRequests?.() || []; const avail = q.available?.() || [];
    for (const n of TALKERS) {
      const opts = q.talkOptions?.(n) || [];
      let m = null;
      if (opts.some(o => o.type === 'talk' || o.ready)) m = 'quest';
      else if (reqs.some(r => r.npc === n && r.canDeliver)) m = 'request';
      else if (avail.some(v => v.giver === n && v.ready && s.offered[v.id] !== day())) m = 'offer';
      else if (opts.length) m = 'deliver';
      marks.map[n] = m;
    }
  }
  return marks.map[npc] ?? null;
}

// ---------------------------------------------------------------------------------------------
// Scenes
function seenList() { return S()?.seen || []; }
function playScene(id, { replay = false, args } = {}) {
  const scene = SCENES[id]; if (!scene || !G.state) return Promise.resolve(false);
  const s = S();
  if (!replay && !s.seen.includes(id)) s.seen.push(id);
  if (replay) { G.ui?.closeAll?.(); G.audio?.sfx('ui_click'); }
  return director.play(id, { run: c => scene.run(c, args || {}) }, { replay });
}
function playOnce(id, opts) { if (seenList().includes(id) || director.playing === id) return Promise.resolve(false); return playScene(id, opts); }

// ---------------------------------------------------------------------------------------------
// Prop interactions
async function inspect(key, vars, who = 'narrator', name = null) {
  return withTalk(async () => {
    const l = makeLine({ who, key, vars });
    if (name) l.name = name;
    return dialogue.play([l]);
  });
}
const zoneHub = () => { const z = G.zone; if (!z) return 'greenhaven'; const id = z.id.startsWith('mine:') ? z.id.split(':')[1] : z.id; return ZONES[id] ? id : (z.def?.parent || 'greenhaven'); };
// Rebuild the current map from state (maps are functions of story flags) without moving the player.
async function refreshZone() {
  const z = G.zone, p = G.player; if (!z || !p || !G.world?.travel) return;
  await G.world.travel(z.id, { x: p.x, y: p.y }, { fade: false, reason: 'refresh' });
}

function registerInteractions() {
  onInteract('lore', (pl, prop) => {
    const key = prop.opts?.text && t(prop.opts.text) !== prop.opts.text ? prop.opts.text : (t('lore.' + prop.type) !== 'lore.' + prop.type ? 'lore.' + prop.type : 'lore.default');
    const page = LORE_PAGES[prop.type];
    withTalk(async () => {
      await play([{ who: 'narrator', key }]);
      if (page && !flag('page_' + page)) {
        setFlag('page_' + page);
        G.audio?.sfx('pickup_rare'); G.particles?.emit?.('sparkle', prop.x, prop.y - 16, { color: '#f2cd4c' });
        const l = makeLine({ who: 'journal', key: 'page.' + page + '.b' });
        l.name = t('lore.page_found') + ' · ' + t('page.' + page + '.t');
        await dialogue.play([l]);
        events.emit('story:page', { id: page });
      }
    });
  });
  onInteract('sign', (pl, prop) => {
    const k = prop.opts?.text;
    const key = k && t(k) !== k ? k : (t('sign.' + zoneHub()) !== 'sign.' + zoneHub() ? 'sign.' + zoneHub() : 'sign.default');
    inspect(key, null, 'narrator', t('story.sign_name'));
  });
  onInteract('bridge', (pl, prop) => {
    if (flag('bridge_repaired')) { inspect('act.bridge.fixed'); return; }
    if (hasKey('bridge_kit')) {
      playScene('bridge', { args: { prop, apply: async () => { inv().remove('bridge_kit', 1, { reason: 'used' }); setFlag('bridge_repaired'); await refreshZone(); } } });
      return;
    }
    const knows = Q()?.isActive?.('m2_materials') || Q()?.isDone?.('m2_niko');
    inspect(knows ? 'act.bridge.need' : 'act.bridge.broken');
  });
  onInteract('pump', (pl, prop) => {
    if (flag('pump_restored')) { inspect('act.pump.done'); return; }
    if (hasKey('pump_valve')) {
      playScene('pump_restored', { args: { prop, apply: async () => { inv().remove('pump_valve', 1, { reason: 'used' }); setFlag('pump_restored'); await refreshZone(); } } });
      return;
    }
    inspect('act.pump.idle');
  });
  onInteract('observatory', (pl, prop) => {
    if (flag('observatory_decoded')) { inspect(flag('ending_done') ? 'act.obs.post' : 'act.obs.done'); return; }
    if (hasKey('star_chart')) { playScene('observatory', { args: { prop, apply: () => setFlag('observatory_decoded') } }); return; }
    inspect('act.obs.locked');
  });
  onInteract('gate', (pl, prop) => {
    const open = flag('chapter7_done') || flag('vein_gate_open');
    if (open) {
      if (prop.opts?.to) G.world?.travel?.(prop.opts.to, prop.opts.at || 'default');
      else inspect('act.gate.open');
      return;
    }
    if (hasKey('deep_key')) {
      playScene('gate', { args: { prop, apply: async () => { setFlag('gate_opened'); setFlag('vein_gate_open'); await refreshZone(); } } });
      return;
    }
    inspect('act.gate.locked');
  });
  onInteract('altar', () => {
    inspect(!flag('ending_done') ? 'act.altar.before' : flag('ending_exploit') ? 'act.altar.after_t' : 'act.altar.after_r');
  });
  onInteract('board', () => {
    hints.dismiss(); S().hints.includes('board') || S().hints.push('board');
    const el = G.ui?.open?.('board');
    if (el || G.ui?.isOpen?.('board')) return;
    boardFallback();
  });
}
// Request board through the dialogue box (used when no board screen is available).
function boardFallback() {
  withTalk(async () => {
    for (let guard = 0; guard < 8; guard++) {
      const reqs = (Q()?.boardRequests?.() || []).filter(r => !r.done);
      if (!reqs.length) { await play([{ who: 'narrator', key: 'board.empty' }]); return; }
      const choices = reqs.map(r => ({
        label: (r.canDeliver ? '✔ ' : r.accepted ? '• ' : '+ ') + r.title + ` (${Math.min(r.have, r.n)}/${r.n}) · ` + t('qr.coins', { n: r.coins }),
        value: r.id,
      }));
      choices.push({ label: t('btn.close'), value: null, cancel: true });
      const l = makeLine({ who: 'narrator', key: 'board.note', choices: [] }); l.name = t('board.title'); l.choices = choices;
      const id = await dialogue.play([l]);
      if (!id) return;
      const r = reqs.find(x => x.id === id); if (!r) return;
      if (!r.accepted) { Q().acceptRequest(id); continue; }
      if (r.canDeliver) { Q().deliver(id); continue; }
      const l2 = makeLine({ who: 'narrator', key: 'board.missing', vars: { n: r.n - r.have, item: r.itemName } }); l2.name = t('board.title');
      await dialogue.play([l2]);
    }
  });
}

// ---------------------------------------------------------------------------------------------
// Event wiring
function bossFloor(id) {
  if (!id.startsWith('mine:')) return null;
  const [, z, f] = id.split(':'); const b = ZONES[z]?.mine?.boss;
  return b && b.floor === +f ? b.id : null;
}
function onZoneEnter(p) {
  const id = p.id || p.zone?.id || ''; if (!id || id === p.from || !auto()) return;   // map refreshes re-enter the same zone
  if (id.startsWith('mine:')) {
    later(700, () => { if (!seenList().includes('first_mine')) playOnce('first_mine'); });
    const inMine = () => (G.zone?.id || '').startsWith('mine:');
    later(900, () => hints.hint('mine', { until: () => (G.state.stats?.mined || 0) > 0, when: inMine }));
    const b = bossFloor(id);
    if (b && BOSS_INTROS[b] && !flag('boss_' + b)) later(500, () => playOnce(BOSS_INTROS[b]));
    else if (+id.split(':')[2] === 1) later(1800, () => hints.hint('ladder', { when: inMine }));
  }
  const arr = ARRIVALS[id];
  if (arr && !seenList().includes(arr)) later(450, () => playOnce(arr));
}
function wire() {
  events.on('game:start', ({ isNew } = {}) => {
    hints.reset(); marks.v = -1;
    if (!auto()) return;
    if (!flag('intro_done')) {
      if (isNew) G.ui?.fade?.(1, 0);
      later(450, () => playScene('opening'));
    }
  });
  events.on('zone:enter', p => { if (G.state) onZoneEnter(p || {}); });
  events.on('ore:discovered', p => {
    if (!G.state || !p) return;
    if (p.first && (RANK[p.rarity] ?? 0) >= RANK.rare && !seenList().includes('first_rare')) later(250, () => playOnce('first_rare'));
  });
  events.on('boss:start', p => { const sc = p && BOSS_INTROS[p.id]; if (sc && G.state) playOnce(sc); });
  events.on('boss:defeated', p => {
    if (!G.state || !p) return;
    if (p.id === 'deep_warden' && !flag('ending_done')) later(2200, () => playOnce('ending'));
  });
  events.on('quest:start', p => {
    if (!G.state || !p) return;
    const h = { m1_welcome: 'talk', m1_stones: 'mine', m1_sell: 'sell', m1_furnace: 'smelt', m2_pickaxe: 'upgrade' }[p.id];
    // town hints (talk, sell, smelt, upgrade) wait until the player is out of the mines
    const town = h !== 'mine' ? { when: () => !(G.zone?.id || '').startsWith('mine:'), defer: true } : {};
    if (h) later(1200, () => hints.hint(h, { until: () => (h === 'mine' ? (G.state.stats?.mined || 0) > 4 : !!G.state.quests?.done?.includes(p.id)), ...town }));
  });
  events.on('quest:complete', p => {
    if (!G.state || !p) return;
    const d = QUESTS[p.id];
    if (d?.scene && SCENES[d.scene]) playOnce(d.scene);
    later(2600, () => hints.hint('journal'));
  });
  events.on('cinematic:end', p => {
    if (p?.id === 'opening' && G.state) {
      if (!flag('intro_done')) setFlag('intro_done');
      later(600, () => { const p0 = G.player; const x = p0?.x, y = p0?.y; hints.hint('move', { until: () => !G.player || Math.hypot(G.player.x - x, G.player.y - y) > 40 }); });
    }
  });
  events.on('inventory:full', () => { if (G.state) hints.hint('bag_full'); });
  events.on('player:hurt', () => { if (G.state) hints.hint('dodge'); });
  events.on('item:gained', p => { if (G.state && p && ITEMS[p.id]?.cat === 'seed') later(400, () => hints.hint('farm')); });
  events.on('day:start', p => { if (G.state && (p?.day || day()) >= 2) later(1500, () => hints.hint('board')); });
  events.on('settings:changed', () => hints.refresh());
  onLang(() => hints.refresh());
  G.renderer?.on?.('afterEntities', ctx => drawEmotes(ctx));
}

let stamAcc = 0, autoOn = true;
const story = {
  id: 'story',
  init() {
    registerInteractions();
    wire();
  },
  start(state) {
    S(); autoOn = auto();
    talk.active = false; talk.ent = null; marks.v = -1;
    // older saves that never saw the opening still get the first quest
    if (state?.quests?.done?.length && !state.flags?.intro_done) { state.flags ??= {}; state.flags.intro_done = true; }
  },
  update(dt) {
    director.update(dt);
    if (autoOn) hints.update(dt);
    if (!G.state) return;
    stamAcc += dt;
    if (stamAcc > 1) {
      stamAcc = 0;
      const pl = G.state.player;
      if (G.mode === 'play' && pl && pl.stMax > 0 && pl.st / pl.stMax < 0.25) hints.hint('stamina');
    }
  },
  // --- API ---
  npcTalk, npcMark,
  say(who, lines, o = {}) {
    const list = (Array.isArray(lines) ? lines : [lines]).map(x => (typeof x === 'string' ? { who, key: x, expr: o.expr, vars: o.vars } : x));
    if (director.playing) return dialogue.play(makeLines(list, who));
    return withTalk(() => dialogue.play(makeLines(list, who)));
  },
  inspect: (key, vars) => inspect(key, vars),
  play: (id, o) => playScene(id, o),
  scenes: () => SCENE_IDS.map(id => ({ id, title: t('scene.' + id), unlocked: seenList().includes(id) })),
  pages() {
    return PAGES.map(id => ({ id, title: t('page.' + id + '.t'), text: t('page.' + id + '.b'), unlocked: flag('page_' + id) }));
  },
  journalEntries() { return story.pages(); },
  chapter: () => Q()?.chapter?.() || 1,
  chapterTitle: n => Q()?.chapterTitle?.(n ?? story.chapter()) || '',
  hint: (id, o) => hints.hint(id, o),
  seen: id => seenList().includes(id),
  get playing() { return director.playing; },
  get busy() { return director.busy || talk.active; },
  get talking() { return talk.active; },
  skip: () => director.skip(),
};
export default story;
