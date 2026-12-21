// Help: Introduction (world, story, characters, why you mine), How to Play (the guided tutorial: steps that
// complete from real play, progress, start / skip / restart, ore rarity legend) and Objectives.
// Opened from the main menu, the pause menu, and once for new games right after the opening scene
// (params.welcome: footer offers Start tutorial / Skip). Tutorial logic lives in systems/tutorial.js.
import { registerScreen } from '../ui.js';
import { G } from '../../G.js';
import { t } from '../../i18n/i18n.js';
import { events } from '../../core/events.js';
import { DEFAULT_KEYS } from '../../data/settings.js';
import { RARITY, RARITIES } from '../../art/palette.js';
import { h, chrome, iconImg } from '../shell-kit.js';

const TABS = [{ id: 'intro', icon: 'book', label: 'help.tab_intro' }, { id: 'howto', icon: 'pickaxe', label: 'help.tab_howto' }, { id: 'goals', icon: 'star', label: 'help.tab_goals' }];
const PEOPLE = ['mara', 'bram', 'edda', 'wira', 'sera', 'niko', 'ilse'];
const GOALS = ['explore', 'collect', 'rare', 'sell', 'tools', 'regions', 'challenges', 'rarest', 'progress'];
const sfx = n => G.audio?.sfx?.(n);
const tut = () => G.systems?.tutorial || null;

function device() {
  const d = G.input?.lastDevice;
  if (d === 'touch') return 'touch';
  if (d === 'mouse' || d === 'keyboard' || d === 'gamepad') return 'kb';
  return typeof matchMedia === 'function' && matchMedia('(pointer: coarse)').matches ? 'touch' : 'kb';
}
function key(action) {
  const k = (G.settings?.keys?.[action] || DEFAULT_KEYS[action] || [])[0] || '';
  if (k.startsWith('Key')) return k.slice(3);
  return ({ ArrowUp: '↑', ArrowDown: '↓', ArrowLeft: '←', ArrowRight: '→', Space: 'Space', ShiftLeft: 'Shift', Tab: 'Tab', Escape: 'Esc' })[k] || k;
}
// step text for the player's input device (help.s.<id>.touch / .kb), with their own key bindings
function stepText(id) {
  const vars = { up: key('up'), down: key('down'), left: key('left'), right: key('right'), use: key('use'), interact: key('interact'), inventory: key('inventory'), map: key('map'), journal: key('journal'), goal: 50 };
  return t('help.s.' + id + '.' + device(), vars);
}

function section(title, ...kids) { return h('section', { class: 'help-sec' }, h('h3', { text: title }), ...kids); }

function introTab() {
  return h('div', { class: 'help-tab' },
    h('p', { class: 'help-lead', text: t('help.intro.lead') }),
    section(t('help.intro.world_t'), h('p', { text: t('help.intro.world') })),
    section(t('help.intro.story_t'), h('p', { text: t('help.intro.story') })),
    section(t('help.intro.people_t'), h('ul', { class: 'help-people' }, ...PEOPLE.map(id => h('li', {}, h('b', { text: t('help.p.' + id + '.n') }), h('span', { text: t('help.p.' + id) }))))),
    section(t('help.intro.why_t'), h('p', { text: t('help.intro.why') })));
}

function howtoTab(root) {
  const T = tut(), p = G.state && T ? T.progress() : null;
  const wrap = h('div', { class: 'help-tab' });
  if (!p) {
    wrap.append(h('p', { class: 'help-note', text: t('help.tut_nogame') }));
  } else {
    const pct = Math.round(p.count / p.total * 100);
    const status = p.finished ? t('help.tut_finished') : p.on ? t('help.tut_on') : p.skipped ? t('help.tut_skipped') : t('help.tut_off');
    wrap.append(h('div', { class: 'help-prog' },
      h('div', { class: 'help-prog-top' }, h('b', { text: t('help.tut_progress', { n: p.count, total: p.total }) }), h('span', { class: 'help-status', text: status })),
      h('div', { class: 'bar', role: 'progressbar', 'aria-valuemin': '0', 'aria-valuemax': String(p.total), 'aria-valuenow': String(p.count) }, h('i', { style: { width: pct + '%' } }))));
    const acts = h('div', { class: 'help-acts' });
    const redraw = () => { root._show?.('howto'); };
    if (!p.finished && !p.on) acts.append(h('button', { class: 'btn primary', type: 'button', 'data-act': 'start', onclick: () => { sfx('ui_click'); T.begin(); redraw(); } }, h('span', { text: p.count ? t('help.tut_resume') : t('help.tut_start') })));
    if (p.on) acts.append(h('button', { class: 'btn ghost', type: 'button', 'data-act': 'skip', onclick: () => { sfx('ui_click'); T.skip(); redraw(); } }, h('span', { text: t('help.tut_stop') })));
    if (p.count) acts.append(h('button', { class: 'btn ghost', type: 'button', 'data-act': 'restart', onclick: () => { sfx('ui_click'); T.restart(); redraw(); } }, h('span', { text: t('help.tut_restart') })));
    wrap.append(acts);
  }
  const list = h('ol', { class: 'help-steps' });
  const steps = tut()?.STEPS || [];
  for (const id of steps) {
    const done = !!p?.done.includes(id), cur = p?.on && p.current === id;
    list.append(h('li', { class: 'help-step' + (done ? ' done' : '') + (cur ? ' cur' : ''), 'data-step': id },
      h('span', { class: 'help-mark', 'aria-hidden': 'true', text: done ? '✓' : cur ? '▶' : '' }),
      h('div', {}, h('b', { text: t('help.s.' + id) }), h('small', { text: stepText(id) }))));
  }
  wrap.append(list);
  wrap.append(section(t('help.rarity_t'), h('p', { text: t('help.rarity') }),
    h('div', { class: 'help-rar' }, ...RARITIES.map(r => h('span', { class: 'help-chip', style: { '--rc': RARITY[r].color } }, h('i'), h('span', { text: t('rarity.' + r) }))))));
  return wrap;
}

function goalsTab() {
  return h('div', { class: 'help-tab' },
    h('p', { class: 'help-lead', text: t('help.goals.lead') }),
    h('ul', { class: 'help-goals' }, ...GOALS.map(id => h('li', {}, h('b', { text: t('help.g.' + id) }), h('span', { text: t('help.g.' + id + '.d') })))));
}

function build(params = {}) {
  const welcome = !!params.welcome;
  const close = () => { sfx('ui_click'); G.ui.close('help'); };
  let foot;
  if (welcome) {
    foot = h('div', { class: 'row', style: { gap: '8px', justifyContent: 'flex-end', flexWrap: 'wrap' } },
      h('button', { class: 'btn ghost', type: 'button', 'data-act': 'welcome-skip', onclick: () => { tut()?.skip(); close(); } }, h('span', { text: t('help.welcome_skip') })),
      h('button', { class: 'btn primary', type: 'button', 'data-act': 'welcome-start', onclick: () => { tut()?.begin(); close(); } }, h('span', { text: t('help.welcome_start') })));
  } else foot = h('button', { class: 'btn primary', type: 'button', onclick: close }, h('span', { text: t('btn.back') }));
  const c = chrome({ title: welcome ? t('help.welcome_title') : t('help.title'), icon: 'lantern', foot, onClose: welcome ? () => { tut()?.skip(); close(); } : null });
  const root = c.root;
  const tabs = h('div', { class: 'set-tabs', role: 'tablist', 'aria-orientation': 'vertical' });
  const pane = h('div', { class: 'set-pane scroll help-pane', role: 'tabpanel', id: 'help-pane' });
  const tabBtns = TABS.map(tb => {
    const b = h('button', { class: 'tab', type: 'button', role: 'tab', id: 'htab-' + tb.id, 'aria-selected': 'false', 'aria-controls': 'help-pane' }, iconImg(tb.icon, 1.5), h('span', { text: t(tb.label) }));
    b.addEventListener('click', () => { if (params.tab !== tb.id) { sfx('ui_tab'); show(tb.id); } });
    return b;
  });
  tabs.append(...tabBtns);
  function show(id) {
    params.tab = id;
    for (const b of tabBtns) b.setAttribute('aria-selected', String(b.id === 'htab-' + id));
    pane.setAttribute('aria-labelledby', 'htab-' + id);
    const keep = pane.scrollTop, same = root._tab === id; root._tab = id;
    pane.textContent = '';
    pane.append(id === 'howto' ? howtoTab(root) : id === 'goals' ? goalsTab() : introTab());
    pane.scrollTop = same ? keep : 0;
  }
  root._show = show;
  c.body.classList.remove('scroll'); c.body.style.padding = '0'; c.body.style.display = 'flex'; c.body.style.minHeight = '0'; c.body.style.flex = '1';
  c.body.append(h('div', { class: 'set-layout', style: { flex: '1' } }, tabs, pane));
  show(TABS.some(x => x.id === params.tab) ? params.tab : 'intro');
  return root;
}

let off = null;
registerScreen({
  id: 'help', pause: true, modal: true,
  build,
  onOpen(el) { off?.(); off = events.on('tutorial:step', () => { if (el._tab === 'howto') el._show('howto'); }); },
  onClose() { off?.(); off = null; },
  onBack(el) { if (G.ui.top()?.params?.welcome) { tut()?.skip(); } return false; },
});
