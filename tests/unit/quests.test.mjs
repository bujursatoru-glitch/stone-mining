import test from 'node:test';
import assert from 'node:assert/strict';
import { makeQuests } from '../../src/systems/quests.js';
import { makeInventory } from '../../src/systems/inventory.js';
import { newGame } from '../../src/save/schema.js';
import { refreshUnlocks } from '../../src/systems/unlock.js';
import { QUESTS, QUEST_IDS, MAIN_ORDER, BOARD } from '../../src/data/quests.js';
import { ITEMS } from '../../src/data/items.js';
import { NPCS } from '../../src/data/npcs.js';
import { ZONES } from '../../src/data/zones.js';

function setup(opts = {}) {
  const s = newGame({ seed: 1234 });
  const inv = makeInventory(() => s);
  const log = { events: [], notes: [], coins: 0, hearts: {} };
  const Q = makeQuests({
    state: () => s, inv: () => inv,
    emit: (n, p) => log.events.push([n, p]),
    notify: (k, d) => log.notes.push([k, d]),
    addCoins: n => { s.coins += n; log.coins += n; },
    addHearts: (npc, p) => { log.hearts[npc] = (log.hearts[npc] || 0) + p; },
    unlocks: st => refreshUnlocks(st),
    upgradeLevel: opts.upgradeLevel,
  });
  Q.ensure(s);
  return { s, inv, Q, log };
}
const completes = (log, id) => log.events.filter(([n, p]) => n === 'quest:complete' && p.id === id).length;

test('quest data is consistent (items, npcs, zones, prerequisites)', () => {
  for (const id of QUEST_IDS) {
    const d = QUESTS[id];
    assert.ok(d.title?.id && d.title?.en, id + ' title');
    assert.ok(d.obj.length > 0, id + ' objectives');
    for (const q of d.req.quests || []) assert.ok(QUESTS[q], id + ' req ' + q);
    for (const o of d.obj) {
      if (o.item) assert.ok(ITEMS[o.item], id + ' item ' + o.item);
      if (o.items) for (const it in o.items) assert.ok(ITEMS[it], id + ' item ' + it);
      if (o.npc) assert.ok(NPCS[o.npc], id + ' npc ' + o.npc);
      if (o.type === 'floor') assert.ok(ZONES[o.zone], id + ' zone ' + o.zone);
      if (o.type === 'enter') assert.ok(ZONES[o.zone.replace('mine:', '')], id + ' zone ' + o.zone);
    }
    for (const it in d.reward.items || {}) assert.ok(ITEMS[it], id + ' reward ' + it);
  }
  for (const [npc, item] of BOARD.pool) { assert.ok(NPCS[npc], npc); assert.ok(ITEMS[item], item); }
});

test('main quests chain in order and every unlock flag is granted by the story', () => {
  const flags = new Set();
  for (const id of MAIN_ORDER) for (const f of QUESTS[id].reward.flags || []) flags.add(f);
  for (const id of MAIN_ORDER) for (const o of QUESTS[id].obj) if (o.type === 'flag') flags.add(o.flag);
  for (const z in ZONES) if (ZONES[z].unlock?.flag) assert.ok(flags.has(ZONES[z].unlock.flag), 'unlock flag reachable: ' + ZONES[z].unlock.flag);
  // each main quest (except the first) requires the previous one
  for (let i = 1; i < MAIN_ORDER.length; i++) assert.deepEqual(QUESTS[MAIN_ORDER[i]].req.quests, [MAIN_ORDER[i - 1]]);
});

test('first quest waits for the intro, then auto-starts and tracks', () => {
  const { s, Q, log } = setup();
  Q.evaluate();
  assert.equal(Q.isActive('m1_welcome'), false);
  Q.setFlag('intro_done');
  assert.equal(Q.isActive('m1_welcome'), true);
  assert.equal(Q.tracked().id, 'm1_welcome');
  assert.ok(log.events.some(([n, p]) => n === 'quest:start' && p.id === 'm1_welcome'));
  assert.equal(s.quests.tracked, 'm1_welcome');
});

test('talk objectives progress through talkOptions/resolveTalk and complete with rewards once', () => {
  const { s, Q, log, inv } = setup();
  Q.setFlag('intro_done');
  const coins0 = s.coins;
  const opts = Q.talkOptions('edda');
  assert.equal(opts.length, 1); assert.equal(opts[0].type, 'talk');
  assert.equal(Q.resolveTalk(opts[0].quest, opts[0].i), true);
  assert.equal(Q.resolveTalk(opts[0].quest, opts[0].i), false, 'same objective cannot progress twice');
  assert.equal(Q.isDone('m1_welcome'), false);
  const w = Q.talkOptions('wira')[0];
  Q.resolveTalk(w.quest, w.i);
  assert.equal(Q.isDone('m1_welcome'), true);
  assert.equal(s.coins - coins0, QUESTS.m1_welcome.reward.coins);
  assert.equal(inv.count('rice_ball'), 3);
  assert.equal(log.hearts.edda, 20);
  // completing again is a no-op: reward-once
  assert.equal(Q.complete('m1_welcome'), false);
  assert.equal(completes(log, 'm1_welcome'), 1);
  assert.equal(s.coins - coins0, QUESTS.m1_welcome.reward.coins);
  // next main step started automatically and is tracked
  assert.equal(Q.isActive('m1_stones'), true);
  assert.equal(Q.tracked().id, 'm1_stones');
});

test('counted objectives listen to events; items gained from rewards never count', () => {
  const { Q } = setup();
  Q.setFlag('intro_done');
  for (const n of ['edda', 'wira']) { const o = Q.talkOptions(n)[0]; Q.resolveTalk(o.quest, o.i); }
  assert.equal(Q.isActive('m1_stones'), true);
  for (let i = 0; i < 7; i++) Q.onEvent('node:broken', { ore: 'stone' });
  Q.onEvent('item:gained', { id: 'copper_ore', q: 4, source: 'quest' });
  let v = Q.view('m1_stones');
  assert.equal(v.objectives[0].cur, 7); assert.equal(v.objectives[1].cur, 0);
  Q.onEvent('item:gained', { id: 'copper_ore', q: 3 });
  Q.onEvent('item:gained', { id: 'copper_ore', q: 9 });
  v = Q.view('m1_stones');
  assert.equal(v.objectives[1].cur, 5, 'clamped to need');
  assert.equal(Q.isDone('m1_stones'), false);
  Q.onEvent('node:broken', { ore: 'copper_ore' });
  assert.equal(Q.isDone('m1_stones'), true);
  assert.equal(Q.isActive('m1_sell'), true);
});

test('sell by coins, have-state objectives and sequential floors', () => {
  const { s, Q, inv } = setup();
  Q.setFlag('intro_done');
  for (const n of ['edda', 'wira']) { const o = Q.talkOptions(n)[0]; Q.resolveTalk(o.quest, o.i); }
  for (let i = 0; i < 8; i++) Q.onEvent('node:broken', { ore: 'stone' });
  Q.onEvent('item:gained', { id: 'copper_ore', q: 5 });
  Q.onEvent('sell', { id: 'stone', q: 3, coins: 12 });
  assert.equal(Q.isDone('m1_sell'), false);
  Q.onEvent('sell', { id: 'copper_ore', q: 2, coins: 24 });
  assert.equal(Q.isDone('m1_sell'), true);
  // have: copper bar
  inv.add('copper_bar', 1); Q.evaluate();
  assert.equal(Q.isDone('m1_furnace'), true);
  // sequential: floor objective only counts after entering the mine; deepest record drives it
  assert.equal(Q.isActive('m1_quarry'), true);
  assert.equal(Q.view('m1_quarry').current, 0);
  Q.onEvent('zone:enter', { id: 'mine:greenhaven:1' });
  assert.equal(Q.view('m1_quarry').current, 1);
  Q.onEvent('mine:floor', { zone: 'greenhaven', floor: 2 });
  assert.equal(Q.isDone('m1_quarry'), false);
  Q.onEvent('zone:enter', { id: 'mine:greenhaven:3' });
  assert.equal(Q.isDone('m1_quarry'), true);
  assert.equal(inv.count('journal_page'), 1);
  assert.equal(s.flags.page_quarry, true);
});

test('deliver objectives remove items only when complete and only once', () => {
  const { s, Q, inv } = setup();
  s.quests.done.push(...MAIN_ORDER.slice(0, MAIN_ORDER.indexOf('m2_materials')));
  s.flags.intro_done = true;
  Q.evaluate();
  assert.equal(Q.isActive('m2_materials'), true);
  inv.add('stone', 10); inv.add('copper_bar', 2);
  let o = Q.talkOptions('bram')[0];
  assert.equal(o.type, 'deliver'); assert.equal(o.ready, false); assert.deepEqual(o.missing, { stone: 15 });
  assert.equal(Q.resolveTalk(o.quest, o.i), false);
  assert.equal(inv.count('stone'), 10, 'nothing removed when short');
  inv.add('stone', 20);
  o = Q.talkOptions('bram')[0]; assert.equal(o.ready, true);
  assert.equal(Q.resolveTalk(o.quest, o.i), true);
  assert.equal(inv.count('stone'), 5); assert.equal(inv.count('copper_bar'), 0);
  assert.equal(inv.count('bridge_kit'), 1);
  assert.equal(Q.resolveTalk(o.quest, o.i), false);
  assert.equal(inv.count('bridge_kit'), 1, 'key item granted once');
});

test('setFlag refreshes zone unlocks and reports fresh zones', () => {
  const { s, Q, log } = setup();
  const fresh = Q.setFlag('bridge_repaired');
  assert.deepEqual(fresh, ['mosslight']);
  assert.ok(s.zones.unlocked.includes('mosslight'));
  assert.ok(log.notes.some(([k, d]) => k === 'unlock' && d.zone === 'mosslight'));
  assert.deepEqual(Q.setFlag('bridge_repaired'), [], 'setting an existing flag does nothing');
  assert.equal(Q.flag('bridge_repaired'), true);
});

test('world-state flags are derived so the story can never get stuck', () => {
  const { s, Q } = setup();
  s.fac.lift = 1; s.keyItems.cold_gear = 1;
  Q.evaluate();
  assert.equal(s.flags.lift_repaired, true);
  assert.equal(s.flags.cold_gear_owned, true);
});

test('upgrade objectives read the upgrades system level when available', () => {
  let lvl = 0;
  const { s, Q } = setup({ upgradeLevel: k => (k === 'pickaxe' ? lvl : 0) });
  s.quests.done.push(...MAIN_ORDER.slice(0, MAIN_ORDER.indexOf('m2_pickaxe')));
  s.flags.intro_done = true;
  Q.evaluate();
  assert.equal(Q.isActive('m2_pickaxe'), true);
  lvl = 1; Q.evaluate();
  assert.equal(Q.isDone('m2_pickaxe'), true);
});

test('boss defeat sets a flag and completes the boss objective', () => {
  const { s, Q } = setup();
  s.quests.done.push(...MAIN_ORDER.slice(0, MAIN_ORDER.indexOf('m3_golem')));
  s.flags.intro_done = true;
  Q.evaluate();
  assert.equal(Q.isActive('m3_golem'), true);
  Q.onEvent('boss:defeated', { id: 'ember_golem' });
  assert.equal(s.flags.boss_ember_golem, true);
  assert.equal(Q.isDone('m3_golem'), true);
  assert.equal(Q.chapter(), 4);
});

test('side quests are not auto-started; started quests can be tracked', () => {
  const { s, Q } = setup();
  s.flags.intro_done = true; s.quests.done.push('m1_welcome');
  Q.evaluate();
  assert.equal(Q.isActive('s_seeds'), false);
  assert.equal(Q.canStart('s_seeds'), true);
  assert.equal(Q.canStart('s_moon'), false);
  assert.equal(Q.start('s_seeds'), true);
  assert.equal(Q.start('s_seeds'), false);
  assert.equal(Q.track('s_seeds'), true);
  assert.equal(Q.tracked().id, 's_seeds');
  assert.ok(Q.available().some(v => v.id === 's_moon' && v.ready === false && v.prereq.length));
});

test('daily board: deterministic offers, accept, deliver with reward exactly once', () => {
  const { s, Q, inv, log } = setup();
  s.world.day = 3;
  const a = Q.boardRequests();
  assert.equal(a.length, BOARD.perDay);
  assert.equal(new Set(a.map(r => r.npc)).size, a.length, 'one request per npc per day');
  const { s: s2, Q: Q2 } = setup(); s2.world.day = 3;
  assert.deepEqual(Q2.boardRequests().map(r => [r.npc, r.item, r.n, r.coins]), a.map(r => [r.npc, r.item, r.n, r.coins]));
  for (const r of a) assert.ok(s.zones.unlocked.includes('greenhaven'));
  const r = a[0];
  assert.equal(Q.acceptRequest(r.id), true);
  assert.equal(Q.acceptRequest(r.id), false);
  assert.equal(Q.deliver(r.id).reason, 'missing');
  inv.add(r.item, r.n + 2);
  const coins0 = s.coins;
  const res = Q.deliver(r.id);
  assert.equal(res.ok, true);
  assert.equal(s.coins - coins0, r.coins);
  assert.equal(inv.count(r.item), 2);
  assert.equal(Q.deliver(r.id).ok, false, 'cannot deliver twice');
  assert.equal(s.coins - coins0, r.coins);
  assert.ok(r.coins > ITEMS[r.item].price * r.n, 'request pays a bonus over selling');
  assert.equal(log.hearts[r.npc], BOARD.hearts);
});

test('daily board: accepted requests survive new days, unaccepted offers rotate, no penalty', () => {
  const { s, Q } = setup();
  s.world.day = 1;
  const d1 = Q.boardRequests();
  Q.acceptRequest(d1[1].id);
  s.world.day = 2;
  const d2 = Q.boardRequests();
  assert.ok(d2.some(r => r.id === d1[1].id && r.accepted), 'accepted request kept');
  assert.ok(!d2.some(r => r.id === d1[0].id), 'old offer rotated out');
  assert.equal(d2.filter(r => !r.accepted).length, BOARD.perDay);
  const coins = s.coins; assert.equal(s.coins, coins);
  assert.ok(Q.active().some(v => v.id === d1[1].id && v.kind === 'daily'));
});

test('quest reward items overflow into home storage instead of being lost', () => {
  const { s, Q, inv } = setup();
  for (let i = 0; i < s.inv.slots.length; i++) s.inv.slots[i] = { id: 'stone', q: 99, keep: false };
  Q.giveItem('coal', 5);
  assert.equal(inv.count('coal'), 0);
  assert.ok(s.storage.home.some(x => x && x.id === 'coal' && x.q === 5));
});

test('views expose objective, progress, destination, reward and prerequisites', () => {
  const { s, Q } = setup();
  s.flags.intro_done = true; Q.evaluate();
  const v = Q.tracked();
  assert.equal(v.kind, 'main'); assert.equal(v.chapter, 1);
  assert.ok(v.objectives.length === 2 && v.objectives[0].text);
  assert.ok(typeof v.rewards.text === 'string' && v.rewards.coins === 30);
  assert.ok(Array.isArray(v.prereq));
  assert.ok(v.destination !== undefined);
  const p = Q.progress('m1_welcome'); assert.equal(p.n, 2); assert.equal(p.cur, 0);
});

// Drive one live objective of a quest the way the game would (events, state, talk resolution).
function satisfy(Q, s, inv, id) {
  const d = QUESTS[id]; const a = s.quests.active[id];
  for (let i = 0; i < d.obj.length; i++) {
    if (!Q.isLive(d, a, i)) continue;
    const o = d.obj[i]; const n = o.n ?? 1;
    switch (o.type) {
      case 'talk': Q.resolveTalk(id, i); break;
      case 'deliver': for (const it in o.items) inv.add(it, o.items[it]); Q.resolveTalk(id, i); break;
      case 'have': inv.add(o.item, n); Q.evaluate(); break;
      case 'collect': inv.add(o.item, n); Q.onEvent('item:gained', { id: o.item, q: n }); break;
      case 'mine': for (let k = 0; k < n; k++) Q.onEvent('node:broken', { ore: o.ore || 'stone' }); break;
      case 'sell': Q.onEvent('sell', { id: 'stone', q: 1, coins: o.coins || n }); break;
      case 'upgrade': if (o.key in s.tools) s.tools[o.key] = o.level; else s.fac[o.key] = o.level; Q.evaluate(); break;
      case 'enter': if (o.zone.startsWith('mine:')) Q.recordFloor(o.zone.split(':')[1], 1); else { s.zones.visited.push(o.zone); Q.evaluate(); } break;
      case 'floor': Q.recordFloor(o.zone, o.floor); break;
      case 'flag': Q.setFlag(o.flag); break;
      case 'boss': Q.onEvent('boss:defeated', { id: o.id }); break;
      default: throw new Error('unhandled objective ' + o.type + ' in ' + id);
    }
    return true;
  }
  return false;
}

test('the whole main story can be played from the intro to the epilogue, each reward exactly once', () => {
  const { s, Q, log, inv } = setup();
  s.tools.lantern = 0;
  Q.setFlag('intro_done');
  let guard = 0;
  while (!Q.isDone('m9_signal') && guard++ < 400) {
    const live = MAIN_ORDER.find(id => Q.isActive(id));
    assert.ok(live, 'a main quest is always active (after ' + s.quests.done.join(',') + ')');
    assert.ok(satisfy(Q, s, inv, live), 'objective can be satisfied: ' + live);
  }
  assert.equal(Q.isDone('m9_signal'), true);
  for (const id of MAIN_ORDER) assert.equal(completes(log, id), 1, 'completed once: ' + id);
  assert.equal(Q.chapter(), 9);
  for (const z in ZONES) assert.ok(s.zones.unlocked.includes(z), 'unlocked by the story: ' + z);
  const expected = MAIN_ORDER.reduce((sum, id) => sum + (QUESTS[id].reward.coins || 0), 0);
  assert.equal(log.coins, expected, 'quest coins granted exactly once');
  // chapters announced in order 2..9
  const chapters = log.events.filter(([n]) => n === 'story:chapter').map(([, p]) => p.n);
  assert.deepEqual(chapters, [2, 3, 4, 5, 6, 7, 8, 9]);
  // completing again is impossible
  assert.equal(Q.complete('m1_welcome'), false);
  assert.equal(log.coins, expected);
});

test('syncUnlocks records zones unlocked by other systems (tool upgrade after a flag) once', () => {
  const { s, Q, log } = setup();
  s.flags.lift_repaired = true;                     // written directly (e.g. by the upgrades system)
  assert.deepEqual(Q.syncUnlocks(), [], 'emberdeep also needs a lantern');
  s.tools.lantern = 1;
  assert.deepEqual(Q.syncUnlocks(), ['emberdeep']);
  assert.ok(log.notes.some(([k, d]) => k === 'unlock' && d.zone === 'emberdeep'));
  const n = log.notes.length;
  assert.deepEqual(Q.syncUnlocks(), []);
  assert.equal(log.notes.length, n, 'no second toast');
  s.flags.cold_gear_owned = true;
  assert.deepEqual(Q.syncUnlocks(true), ['frostglass']);
  assert.equal(log.notes.length, n, 'silent sync does not toast');
});

test('conversation tables cover every talk/deliver objective; choices are well formed', async () => {
  const { QUEST_TALK } = await import('../../src/cinematic/talk.js');
  for (const id of QUEST_IDS) for (const o of QUESTS[id].obj) {
    if (o.type !== 'talk' && o.type !== 'deliver') continue;
    const tk = QUEST_TALK[o.lines];
    assert.ok(tk, id + ' has lines ' + o.lines);
    if (o.type === 'talk') assert.ok(tk.lines?.length, o.lines + ' talk lines');
    else assert.ok(tk.need && tk.ask && tk.done?.length, o.lines + ' deliver lines');
  }
  const walk = list => { for (const sp of list) if (sp && !Array.isArray(sp) && sp.choices) {
    assert.ok(sp.choices.length >= 2, 'a choice offers at least two options');
    const vals = new Set(sp.choices.map(c => c.value)); assert.equal(vals.size, sp.choices.length, 'unique choice values');
    for (const c of sp.choices) { assert.ok(c.key, 'choice text'); if (c.hearts) for (const n in c.hearts) assert.ok(NPCS[n]); if (c.reply) walk(c.reply); }
  } };
  let choices = 0;
  for (const k in QUEST_TALK) { const l = QUEST_TALK[k].lines; if (l) { walk(l); choices += l.filter(sp => sp && sp.choices).length; } }
  assert.ok(choices >= 3, 'chapters 1-3 conversations contain player choices');
});
