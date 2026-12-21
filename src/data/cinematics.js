// Cinematic scenes (owner: SYS story). Each scene is an async timeline run by src/cinematic/director.js
// with a context `c` (camera, actors, dialogue, fades, cards, audio, flags). Scenes stage themselves
// around the player and the props of the current zone, so they also work when replayed from the journal
// (c.replay = true: flags/items/travel are ignored to keep the save intact).
// Order here = order in the journal replay list. `args` come from story.play(id, {args}).
import { ZONES } from './zones.js';
import { tr } from '../i18n/i18n.js';
import { G } from '../G.js';

const near = (c, dx, dy) => ({ x: c.player.x + dx, y: c.player.y + dy });
const camHome = c => c.cam(c.player.x, c.player.y - 14, 0.8);

// --- reusable shapes -----------------------------------------------------------------------------
function chapter(n, lines, stage) {
  return {
    chapter: n,
    async run(c) {
      await c.bars(true);
      c.music('cinematic');
      if (stage) await stage(c);
      else await c.cam(c.player.x, c.player.y - 40, 1.6);
      await c.card({ kicker: c.t('cine.chapter', { n }), title: G.systems.quests?.chapterTitle?.(n) || '' }, 2.8);
      await c.lines(lines);
      await camHome(c);
      await c.bars(false);
    },
  };
}
function arrive(zone, extra) {
  return {
    zone,
    async run(c) {
      const p = c.player;
      await c.bars(true);
      await c.cam(p.x + 40, p.y - 70, 0);
      const z = ZONES[zone];
      await Promise.all([
        c.cam(p.x, p.y - 20, 3.4),
        c.card({ kicker: c.t('cine.new_area'), title: tr(z.name), sub: tr(z.blurb) }, 2.6),
      ]);
      c.emote('player', 'spark', 1.2);
      await c.say('journal', 'cine.arrive.' + zone);
      if (extra) await extra(c);
      await camHome(c);
      await c.bars(false);
    },
  };
}
function bossIntro(id, lines) {
  return {
    boss: id,
    async run(c) {
      const p = c.player;
      const boss = c.entity(e => e.kind === 'boss' || e.bossId === id || e.boss === id || e.def?.id === id);
      await c.bars(true);
      c.stinger('boss');
      if (boss) await c.camOn(boss, 1.4, -26); else await c.cam(p.x, p.y - 56, 1.2);
      c.sfx('boss_roar'); c.shake(0.7); c.flash('#ff9a60', 0.18);
      await c.card({ kicker: c.t('cine.boss'), title: c.t('qb.' + id), sub: c.t('cine.boss.' + id + '.sub') }, 2.2);
      await c.lines(lines);
      c.emote('player', 'anger', 1);
      await c.cam(p.x, p.y - 14, 0.6);
      await c.bars(false);
    },
  };
}

export const SCENES = {
  // ---------------------------------------------------------------------------------------------
  opening: {
    async run(c) {
      const p = c.player;
      await c.black(1, 0);
      G.ui?.fade?.(0, 0);
      c.music('cinematic');
      await c.bars(true);
      await c.lines([{ who: 'journal', key: 'cine.open.letter1' }, { who: 'journal', key: 'cine.open.letter2' }, { who: 'journal', key: 'cine.open.letter3' }]);
      await c.card({ kicker: c.t('cine.open.kicker'), title: 'Greenhaven', sub: c.t('cine.open.sub') }, 2.8);
      // establishing shot: the sealed lift in the old quarry and its flickering shard
      const lift = c.near('lift', 'mine_entrance');
      const f = lift ? { x: lift.x, y: lift.y - 18 } : { x: p.x, y: p.y - 120 };
      await c.cam(f.x, f.y, 0);
      c.ambience('village');
      await c.black(0, 1.6);
      c.fx('glint', f.x, f.y - 4, { color: '#ff5a4a' }); c.sfx('pickup_rare', { pitch: 0.55, vol: 0.35 });
      await c.say('narrator', 'cine.open.n1');
      c.fx('glint', f.x + 3, f.y - 8, { color: '#ff7a6a' }); c.fx('sparkle', f.x, f.y - 6, { color: '#ff5a4a' }); c.sfx('pickup_rare', { pitch: 0.5, vol: 0.3 });
      await c.say('narrator', 'cine.open.n2');
      await c.cam(p.x, p.y - 14, 2.6);
      // the heir looks around; Bram arrives
      c.face('player', 'left'); await c.wait(0.55); c.face('player', 'right'); await c.wait(0.55); c.face('player', 'down');
      c.emote('player', 'question', 1.4); await c.wait(0.8);
      const bram = c.npc('bram', near(c, 96, 6), 'left');
      await c.walk(bram, p.x + 22, p.y + 2);
      c.face(bram, 'left'); c.face('player', 'right');
      c.emote(bram, 'exclaim', 1.2);
      const who = await c.choice('bram', 'cine.open.b1', [{ key: 'cine.open.c_yes', value: 'yes' }, { key: 'cine.open.c_letter', value: 'letter' }], { expr: 'surprised', replayValue: c.choiceOf('opening') });
      c.remember('opening', who);
      await c.lines([
        who === 'letter' ? ['bram', 'neutral', 'cine.open.b2_letter'] : ['bram', 'happy', 'cine.open.b2_yes'],
        ['bram', 'neutral', 'cine.open.b3'], ['bram', 'worried', 'cine.open.b4'],
      ]);
      c.give('mara_journal'); c.flag('page_intro');
      c.anim('player', 'interact'); c.sfx('pickup_rare'); c.popup(c.t('cine.open.got'), p.x, p.y - 34, '#f2cd4c');
      c.emote('player', 'exclaim', 1.1);
      await c.wait(0.9);
      await c.lines([['bram', 'happy', 'cine.open.b5'], ['bram', 'sad', 'cine.open.b6']]);
      c.walk(bram, p.x + 110, p.y + 8);
      await c.wait(0.9);
      c.fade(bram, 0);
      await c.bars(false);
      c.flag('intro_done');
    },
  },
  first_mine: {
    async run(c) {
      const p = c.player;
      await c.bars(true);
      c.ambience('drips');
      await c.cam(p.x, p.y - 44, 1.4);
      await c.say('narrator', 'cine.mine.n1');
      c.fx('sparkle', p.x + 18, p.y - 34, { color: '#ffd890' });
      await c.say('journal', 'cine.mine.j1');
      await camHome(c);
      c.emote('player', 'idea', 1.2);
      await c.bars(false);
    },
  },
  first_rare: {
    async run(c) {
      const p = c.player;
      await c.bars(true);
      c.stinger('discover'); c.sfx('discover_rare');
      c.fx('glint', p.x, p.y - 14, { color: '#6cb0ff' }); c.fx('sparkle', p.x, p.y - 12, { color: '#9ad8ff' });
      c.emote('player', 'exclaim', 1.2);
      await c.wait(0.6);
      await c.say('journal', 'cine.rare.j1');
      await c.bars(false);
    },
  },
  chapter_2: chapter(2, [{ who: 'narrator', key: 'cine.ch2.n1' }, { who: 'journal', key: 'cine.ch2.j1' }], async c => {
    const br = c.near('bridge_broken', 'bridge');
    if (br) await c.cam(br.x, br.y - 12, 2.2); else await c.cam(c.player.x + 60, c.player.y - 30, 1.8);
  }),
  bridge: {
    async run(c, args = {}) {
      const p = c.player; const br = args.prop || c.near('bridge_broken', 'bridge');
      await c.bars(true);
      if (br) await c.cam(br.x, br.y - 10, 0.9);
      c.anim('player', 'interact'); c.sfx('anvil'); c.fx('chips', p.x, p.y - 8, { color: '#a0663a', n: 6 });
      await c.wait(0.45); c.sfx('anvil', { pitch: 1.12 }); c.shake(0.12);
      await c.wait(0.45); c.sfx('craft');
      await c.say('narrator', 'cine.bridge.n1');
      await c.black(1, 0.5);
      if (!c.replay && args.apply) await args.apply();
      await c.wait(0.3);
      await c.black(0, 0.7);
      c.stinger('unlock'); c.fx('sparkle', br ? br.x : p.x, br ? br.y - 8 : p.y - 8, { color: '#f2cd4c' });
      const niko = c.npc('niko', near(c, -70, 6), 'right');
      await c.walk(niko, p.x - 20, p.y + 2, 90);
      c.face(niko, 'right'); c.face('player', 'left');
      c.emote(niko, 'heart', 1.4);
      await c.lines([['niko', 'happy', 'cine.bridge.niko1'], ['niko', 'surprised', 'cine.bridge.niko2']]);
      await camHome(c);
      await c.bars(false);
    },
  },
  arrive_mosslight: arrive('mosslight'),
  chapter_3: chapter(3, [{ who: 'narrator', key: 'cine.ch3.n1' }, { who: 'journal', key: 'cine.ch3.j1' }], async c => {
    const lift = c.near('lift');
    if (lift) await c.cam(lift.x, lift.y - 16, 2); else await c.cam(c.player.x, c.player.y + 40, 1.8);
  }),
  lift_repaired: {
    async run(c) {
      const p = c.player; const lift = c.near('lift');
      await c.bars(true);
      const f = lift ? { x: lift.x, y: lift.y - 14 } : { x: p.x, y: p.y - 30 };
      await c.cam(f.x, f.y, 1.2);
      c.sfx('lift'); c.shake(0.3);
      for (let i = 0; i < 3; i++) c.fx('spark', f.x - 8 + i * 8, f.y, { n: 4 });
      await c.say('narrator', 'cine.lift.n1');
      c.sfx('lift', { pitch: 0.9 }); c.fx('dust', f.x, f.y + 10, { n: 8 });
      const bram = c.npc('bram', near(c, 70, 6), 'left');
      await c.walk(bram, p.x + 22, p.y + 2);
      c.face(bram, 'left'); c.face('player', 'right'); c.emote(bram, 'note', 1.4);
      const v = await c.choice('bram', 'cine.lift.b1', [{ key: 'cine.lift.c_ready', value: 'ready' }, { key: 'cine.lift.c_ask', value: 'ask' }], { expr: 'happy', replayValue: c.choiceOf('lift_talk') });
      c.remember('lift_talk', v);
      if (v === 'ask') {
        await c.lines([['bram', 'worried', 'cine.lift.ask1'], ['bram', 'neutral', 'cine.lift.ask2']]);
      } else {
        c.emote(bram, 'exclaim', 1); await c.say('bram', 'cine.lift.ready1', { expr: 'surprised' });
      }
      await c.say('bram', 'cine.lift.b2', { expr: 'worried' });
      await camHome(c);
      await c.bars(false);
    },
  },
  arrive_emberdeep: arrive('emberdeep'),
  boss_ember_golem: bossIntro('ember_golem', [{ who: 'narrator', key: 'cine.boss.ember_golem.n1' }]),
  // Chapter 3 ends with the Ember Golem: the player decides how to treat the fallen guardian.
  chapter_4: chapter(4, [{ who: 'journal', key: 'cine.ch4.j1' }], async c => {
    const boss = c.entity(e => e.kind === 'boss');
    const f = boss ? { x: boss.x, y: boss.y - 20 } : { x: c.player.x, y: c.player.y - 30 };
    await c.cam(f.x, f.y, 1.2);
    c.fx('ember', f.x, f.y, { n: 6 }); c.fx('smoke', f.x, f.y - 6, {});
    await c.say('narrator', 'cine.ch4.n1');
    const v = await c.choice('narrator', 'cine.ch4.ask', [{ key: 'cine.ch4.c_touch', value: 'touch' }, { key: 'cine.ch4.c_rest', value: 'rest' }], { replayValue: c.choiceOf('golem') });
    c.remember('golem', v);
    if (v === 'touch') {
      c.anim('player', 'interact'); c.sfx('pickup_rare', { pitch: 0.7 }); c.fx('glint', f.x, f.y, { color: '#ffb060' });
      await c.say('narrator', 'cine.ch4.touch');
      c.flag('golem_mark');
    } else {
      c.emote('player', 'dots', 1.4); c.fx('sparkle', f.x, f.y, { color: '#ffd890' });
      await c.say('narrator', 'cine.ch4.rest');
    }
    await c.cam(c.player.x, c.player.y - 30, 1);
  }),
  arrive_sunscar: arrive('sunscar'),
  chapter_5: chapter(5, [{ who: 'narrator', key: 'cine.ch5.n1' }, { who: 'journal', key: 'cine.ch5.j1' }]),
  arrive_frostglass: arrive('frostglass'),
  chapter_6: chapter(6, [{ who: 'narrator', key: 'cine.ch6.n1' }, { who: 'journal', key: 'cine.ch6.j1' }]),
  pump_restored: {
    async run(c, args = {}) {
      const p = c.player; const pump = args.prop || c.near('ancient_pump');
      const f = pump ? { x: pump.x, y: pump.y - 18 } : { x: p.x, y: p.y - 24 };
      await c.bars(true);
      await c.cam(f.x, f.y, 1);
      c.anim('player', 'interact'); c.sfx('anvil', { pitch: 0.8 });
      await c.wait(0.5);
      c.sfx('craft'); c.shake(0.25);
      await c.say('narrator', 'cine.pump.n1');
      if (!c.replay && args.apply) await args.apply();
      for (let i = 0; i < 4; i++) c.fx('splash', f.x - 12 + i * 8, f.y + 14, {});
      c.sfx('splash'); c.fx('magic', f.x, f.y + 8, { color: '#40ff90' });
      await c.say('narrator', 'cine.pump.n2');
      c.stinger('unlock');
      await c.say('journal', 'cine.pump.j1');
      await camHome(c);
      await c.bars(false);
    },
  },
  arrive_verdant: arrive('verdant'),
  chapter_7: chapter(7, [{ who: 'narrator', key: 'cine.ch7.n1' }, { who: 'journal', key: 'cine.ch7.j1' }]),
  observatory: {
    async run(c, args = {}) {
      const p = c.player; const obs = args.prop || c.near('observatory');
      await c.bars(true);
      if (obs) await c.cam(obs.x, obs.y - 40, 1.2);
      const ilse = c.npc('ilse', near(c, -40, 6), 'right');
      const niko = c.npc('niko', near(c, 40, 6), 'left');
      await Promise.all([c.walk(ilse, p.x - 20, p.y + 2), c.walk(niko, p.x + 20, p.y + 2, 80)]);
      c.face(ilse, 'right'); c.face(niko, 'left');
      await c.say('ilse', 'cine.obs.i1');
      c.anim('player', 'interact'); c.sfx('ui_tab', { pitch: 0.7 });
      await c.wait(0.5);
      c.flash('#c9a6f2', 0.35); c.stinger('discover'); c.fx('magic', p.x, p.y - 40, { color: '#d8b0ff' });
      if (obs) { c.fx('sparkle', obs.x, obs.y - 60, { color: '#d8b0ff' }); c.fx('sparkle', obs.x - 10, obs.y - 50, { color: '#9ad8ff' }); }
      await c.say('narrator', 'cine.obs.n1');
      if (!c.replay && args.apply) await args.apply();
      c.emote(niko, 'exclaim', 1.2);
      await c.lines([['niko', 'surprised', 'cine.obs.k1'], ['ilse', 'worried', 'cine.obs.i2']]);
      await camHome(c);
      await c.bars(false);
    },
  },
  arrive_starfall: arrive('starfall'),
  gate: {
    async run(c, args = {}) {
      const p = c.player; const gate = args.prop || c.near('ancient_gate');
      const f = gate ? { x: gate.x, y: gate.y - 30 } : { x: p.x, y: p.y - 40 };
      await c.bars(true);
      await c.cam(f.x, f.y, 1.2);
      c.anim('player', 'interact'); c.sfx('door', { pitch: 0.6 });
      await c.wait(0.4);
      for (let i = 0; i < 5; i++) c.fx('sparkle', f.x - 20 + i * 10, f.y - 6 + (i % 2) * 6, { color: '#d8b0ff' });
      c.shake(0.35); c.sfx('blast', { vol: 0.5 });
      await c.say('narrator', 'cine.gate.n1');
      c.flash('#ffd0f0', 0.4);
      if (!c.replay && args.apply) await args.apply();
      c.shake(0.2);
      await c.say('warden', 'cine.gate.w1');
      c.emote('player', 'exclaim', 1.2);
      await camHome(c);
      await c.bars(false);
    },
  },
  chapter_8: chapter(8, [{ who: 'narrator', key: 'cine.ch8.n1' }, { who: 'warden', key: 'cine.ch8.w1' }], async c => {
    await c.cam(c.player.x, c.player.y - 50, 1.6); c.shake(0.15);
  }),
  arrive_veinbelow: arrive('veinbelow', async c => { c.shake(0.2); await c.say('warden', 'cine.arrive.veinbelow.w'); }),
  boss_deep_warden: bossIntro('deep_warden', [{ who: 'warden', key: 'cine.boss.deep_warden.w1' }, { who: 'narrator', key: 'cine.boss.deep_warden.n1' }]),
  ending: {
    async run(c) {
      const p = c.player;
      await c.bars(true);
      c.music('cinematic');
      const boss = c.entity(e => e.kind === 'boss');
      const altar = c.near('heart_altar');
      const f = boss ? { x: boss.x, y: boss.y - 30 } : altar ? { x: altar.x, y: altar.y - 24 } : { x: p.x, y: p.y - 50 };
      await c.cam(f.x, f.y, 1.4);
      c.fx('magic', f.x, f.y, { color: '#ff5a4a' });
      await c.say('narrator', 'cine.end.n1');
      c.shake(0.15);
      await c.say('warden', 'cine.end.w1');
      await c.cam(p.x, p.y - 14, 1);
      const mara = c.npc('mara', near(c, -84, 6), 'right');
      mara.alpha = 0; c.fade(mara, 1);
      await c.walk(mara, p.x - 22, p.y + 2, 50);
      c.face(mara, 'right'); c.face('player', 'left');
      c.emote('player', 'exclaim', 1.2); c.emote(mara, 'heart', 1.6);
      await c.lines([['mara', 'surprised', 'cine.end.m1'], ['mara', 'worried', 'cine.end.m2'], ['mara', 'neutral', 'cine.end.m3'], ['mara', 'sad', 'cine.end.m4']]);
      const saved = G.state?.flags?.ending_choice;
      const choice = c.replay && saved ? saved
        : await c.choice('narrator', 'cine.end.ask', [{ key: 'cine.end.c_restore', value: 'restore' }, { key: 'cine.end.c_take', value: 'take' }]);
      const restore = choice !== 'take';
      if (restore) {
        c.flash('#ffd0c0', 0.6); c.stinger('discover_mythic'); c.fx('ring', p.x, p.y - 20, { color: '#ff5a4a' }); c.fx('magic', p.x, p.y - 30, { color: '#ffb0a0' });
        await c.say('warden', 'cine.end.r_w');
        c.flag('ending_restore'); c.give('heartstone_shard', 1);
      } else {
        c.sfx('pickup_rare'); c.fx('glint', p.x, p.y - 18, { color: '#ff5a4a' });
        await c.say('warden', 'cine.end.t_w');
        c.flag('ending_exploit'); c.give('heartstone', 1); c.coins(5000);
      }
      c.flag('ending_choice', choice === 'take' ? 'take' : 'restore');
      await c.black(1, 1.2);
      // the valley lights return: home to Greenhaven at dusk
      if (!c.replay) { await c.travel('greenhaven', 'default'); G.camera.release(); G.camera.follow(c.player, true); }
      await c.cam(c.player.x, c.player.y - 70, 0);
      await c.black(0, 1.6);
      c.music('village');
      for (let i = 0; i < 6; i++) c.fx('sparkle', c.player.x - 90 + i * 36, c.player.y - 60 - (i % 3) * 14, { color: '#ffd890' });
      await c.say('narrator', restore ? 'cine.end.r_n' : 'cine.end.t_n');
      await c.cam(c.player.x, c.player.y - 14, 1.6);
      const m2 = c.npc('mara', near(c, -60, 4), 'right');
      const bram = c.npc('bram', near(c, 60, 4), 'left');
      await Promise.all([c.walk(m2, c.player.x - 20, c.player.y + 2), c.walk(bram, c.player.x + 20, c.player.y + 2)]);
      c.emote(bram, restore ? 'heart' : 'dots', 1.6);
      await c.say('mara', restore ? 'cine.end.r_m' : 'cine.end.t_m', { expr: restore ? 'happy' : 'sad' });
      c.flag('ending_done');
      await c.black(1, 1.4);
      await c.card({ title: c.t('cine.end.title'), sub: c.t('cine.end.sub') }, 3.4);
      await c.say('journal', 'cine.end.j1');
      await c.black(0, 1.2);
      await c.bars(false);
    },
  },
};
export const SCENE_IDS = Object.keys(SCENES);
// Scene to play for a hub zone's first arrival
export const ARRIVALS = { mosslight: 'arrive_mosslight', emberdeep: 'arrive_emberdeep', sunscar: 'arrive_sunscar', frostglass: 'arrive_frostglass', verdant: 'arrive_verdant', starfall: 'arrive_starfall', veinbelow: 'arrive_veinbelow' };
export const BOSS_INTROS = { ember_golem: 'boss_ember_golem', deep_warden: 'boss_deep_warden' };
