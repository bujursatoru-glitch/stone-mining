// NPC conversation tables (owner: SYS story). Text lives in src/i18n/strings/dialogue.js.
// QUEST_TALK[lines-id] (referenced by talk/deliver objectives in src/data/quests.js):
//   talk:    { lines: [spec...] }
//   deliver: { need: key (vars {items}), ask: key, done: [spec...] }
// spec = [who, expression, key] | { who, expr, key, choices: [{ key, value, hearts?, reply: [spec...] }] }
//   a choice spec branches the conversation: the picked option's reply plays, its hearts are granted and the
//   decision is remembered in state.story.choices[<lines-id>] (read by later scenes and small talk).
export const QUEST_TALK = {
  'm1_welcome.edda': { lines: [['edda', 'happy', 'q.welcome.edda.1'], ['edda', 'neutral', 'q.welcome.edda.2'], ['edda', 'happy', 'q.welcome.edda.3']] },
  'm1_welcome.wira': { lines: [['wira', 'happy', 'q.welcome.wira.1'], ['wira', 'happy', 'q.welcome.wira.2'], ['wira', 'neutral', 'q.welcome.wira.3']] },
  'm1_story.bram': { lines: [['bram', 'sad', 'q.story.bram.1'], ['bram', 'worried', 'q.story.bram.2'],
    { who: 'bram', expr: 'sad', key: 'q.story.bram.3', choices: [
      { key: 'q.story.c_comfort', value: 'comfort', hearts: { bram: 30 }, reply: [['bram', 'sad', 'q.story.r_comfort']] },
      { key: 'q.story.c_press', value: 'press', reply: [['bram', 'worried', 'q.story.r_press']] }] },
    ['bram', 'worried', 'q.story.bram.4'], ['bram', 'neutral', 'q.story.bram.5'], ['bram', 'neutral', 'q.story.bram.6']] },
  'm2_niko.niko': { lines: [['niko', 'surprised', 'q.niko.1'], ['niko', 'happy', 'q.niko.2'],
    { who: 'niko', expr: 'worried', key: 'q.niko.3', choices: [
      { key: 'q.niko.c_help', value: 'help', hearts: { niko: 20 }, reply: [['niko', 'happy', 'q.niko.r_help']] },
      { key: 'q.niko.c_tease', value: 'tease', reply: [['niko', 'angry', 'q.niko.r_tease'], ['niko', 'happy', 'q.niko.r_tease2']] }] },
    ['niko', 'happy', 'q.niko.4']] },
  'm2_materials.bram': { need: 'q.materials.need', ask: 'q.materials.ask', done: [['bram', 'happy', 'q.materials.done.1'], ['bram', 'neutral', 'q.materials.done.2']] },
  'm2_lift.bram': { lines: [['bram', 'surprised', 'q.lift.bram.1'],
    { who: 'bram', expr: 'sad', key: 'q.lift.bram.2', choices: [
      { key: 'q.lift.c_why', value: 'why', reply: [['bram', 'sad', 'q.lift.r_why']] },
      { key: 'q.lift.c_open', value: 'open', hearts: { bram: 20 }, reply: [['bram', 'surprised', 'q.lift.r_open'], ['bram', 'happy', 'q.lift.r_open2']] }] },
    ['bram', 'worried', 'q.lift.bram.3'], ['bram', 'neutral', 'q.lift.bram.4']] },
  'm4_survey.niko': { lines: [['niko', 'surprised', 'q.survey.niko.1'], ['niko', 'happy', 'q.survey.niko.2'], ['niko', 'neutral', 'q.survey.niko.3']] },
  'm4_survey.deliver': { need: 'q.survey.need', ask: 'q.survey.ask', done: [['niko', 'happy', 'q.survey.done.1'], ['niko', 'happy', 'q.survey.done.2']] },
  'm4_ruins.ilse': { need: 'q.ruins.need', ask: 'q.ruins.ask', done: [['ilse', 'surprised', 'q.ruins.done.1'], ['ilse', 'neutral', 'q.ruins.done.2']] },
  'm5_coat.edda': { need: 'q.coat.need', ask: 'q.coat.ask', done: [['edda', 'happy', 'q.coat.done.1'], ['edda', 'happy', 'q.coat.done.2']] },
  'm5_ridge.sera': { lines: [['sera', 'worried', 'q.ridge.sera.1'], ['sera', 'neutral', 'q.ridge.sera.2'], ['sera', 'happy', 'q.ridge.sera.3']] },
  'm6_garden.sera': { need: 'q.garden.need', ask: 'q.garden.ask', done: [['sera', 'surprised', 'q.garden.done.1'], ['sera', 'worried', 'q.garden.done.2']] },
  'm7_chart.ilse': { need: 'q.chart.need', ask: 'q.chart.ask', done: [['ilse', 'neutral', 'q.chart.done.1'], ['ilse', 'happy', 'q.chart.done.2']] },
  'm9_signal.niko': { lines: [['niko', 'surprised', 'q.signal.niko.1'], ['niko', 'worried', 'q.signal.niko.2'], ['niko', 'happy', 'q.signal.niko.3']] },
  's_fossils.ilse': { need: 'q.fossils.need', ask: 'q.fossils.ask', done: [['ilse', 'happy', 'q.fossils.done.1']] },
};

// Small talk: NPCs with full tables. Mara only appears in scenes.
export const TALKERS = ['edda', 'niko', 'sera', 'bram', 'wira', 'ilse'];
export const ROTATING = 6;          // dlg.<npc>.r1..r6
// Story stage per chapter -> dlg.<npc>.s<n>
export const STAGE_OF_CHAPTER = { 1: 1, 2: 2, 3: 3, 4: 4, 5: 4, 6: 5, 7: 5, 8: 6, 9: 7 };
// Expression overrides for flavour (default: greetings happy, rest neutral)
export const EXPR = {
  'dlg.bram.night': 'sad', 'dlg.bram.r5': 'sad', 'dlg.bram.r6': 'worried', 'dlg.bram.s3': 'sad', 'dlg.bram.s5': 'sad', 'dlg.bram.s6': 'worried', 'dlg.bram.s7': 'happy',
  'dlg.edda.r2': 'happy', 'dlg.edda.r5': 'happy', 'dlg.edda.s4': 'worried', 'dlg.edda.s7': 'happy', 'dlg.edda.rain': 'angry',
  'dlg.niko.r1': 'happy', 'dlg.niko.r5': 'worried', 'dlg.niko.s2': 'happy', 'dlg.niko.s4': 'happy', 'dlg.niko.s7': 'surprised', 'dlg.niko.night': 'worried',
  'dlg.sera.r2': 'worried', 'dlg.sera.s6': 'worried', 'dlg.sera.s7': 'happy', 'dlg.sera.s7x': 'sad', 'dlg.sera.s5': 'happy',
  'dlg.wira.r3': 'happy', 'dlg.wira.s4': 'surprised', 'dlg.wira.s6': 'worried', 'dlg.wira.s7': 'happy', 'dlg.wira.night': 'neutral',
  'dlg.ilse.r2': 'neutral', 'dlg.ilse.s4': 'surprised', 'dlg.ilse.s7': 'happy', 'dlg.ilse.evening': 'neutral',
};
export const GIFT_EXPR = { love: 'happy', like: 'happy', neutral: 'neutral', dislike: 'angry' };
// Fallback friendship points for gifts when the NPC system has no gift() of its own.
export const GIFT_POINTS = { love: 80, like: 45, neutral: 20, dislike: -20 };
// Lore props that hide one of Mara's journal pages (flag page_<id> on first inspection).
export const LORE_PAGES = { mara_camp: 'camp', stone_shrine: 'shrine', frozen_statue: 'statue', obelisk: 'obelisk', observatory_ruin: 'ruin', ancient_statue: 'ancient' };
// Journal page order (story chronology). Pages unlock through flags page_<id> (quest rewards, scenes, lore).
export const PAGES = ['intro', 'quarry', 'lift', 'shrine', 'camp', 'golem', 'obelisk', 'carvings', 'frozen', 'statue', 'garden', 'stars', 'ruin', 'ancient', 'city', 'signal'];
