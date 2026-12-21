// Request board: daily villager requests pinned on a cork board (accept, track, deliver).
// Data: G.systems.quests.boardRequests() / acceptRequest(id) / deliver(id) / track(id). The quest system
// shows the toasts; this screen adds the tactile feedback (pin pop, "done" stamp, coin burst).
// Owner: UI screens B.
import { registerScreen } from '../ui.js';
import { G } from '../../G.js';
import { ITEMS } from '../../data/items.js';
import { BOARD } from '../../data/quests.js';
import { h, t, tr, num, chrome, navKeys, closeSheet, uiImg, itemImg, itemName, btn, empty, safe, sfx, portrait, reduced } from './u2-kit.js';

const Q = () => G.systems?.quests;
const RANK = { common: 0, uncommon: 1, rare: 2, epic: 3, legendary: 4, mythic: 5 };
// stable pseudo-random tilt per request id
const tilt = id => { let x = 0; for (let i = 0; i < id.length; i++) x = (x * 31 + id.charCodeAt(i)) | 0; return ((x >>> 0) % 7 - 3) * 0.45; };
const PAPER = ['#f8f0dc', '#f4ead0', '#f8ecd8', '#eef0dc'];
const PIN = ['#c83a44', '#4271c4', '#58b060', '#d8b42c', '#a86ad4'];

function build() {
  const c = chrome({ title: t('board.title'), icon: 'quest', cls: 'u2-panel u2-bp', wide: 'min(1120px, 100%)' });
  c.body.classList.remove('scroll'); c.body.classList.add('u2-body');
  const head = h('div', { class: 'u2-bhead' });
  const cork = h('div', { class: 'u2-cork scroll' });
  c.body.append(head, h('div', { class: 'u2-corkframe' }, cork));
  let busy = false;
  const render = (flash = null) => {
    const list = safe(() => Q().boardRequests(), []) || [];
    const day = G.state?.world?.day || 1;
    const accepted = list.filter(r => r.accepted && !r.done).length, max = BOARD?.maxAccepted ?? 3;
    head.replaceChildren(
      h('div', { class: 'u2-bh-l' }, h('b', { text: t('u2.b.day', { d: day }) }), h('span', { class: 'chip' + (accepted >= max ? ' warn' : ''), text: t('u2.b.accepted', { n: accepted, max }) })),
      h('p', { class: 'u2-note', text: t('board.note') }));
    cork.replaceChildren();
    if (!list.length) { cork.append(h('div', { class: 'u2-note-card empty' }, empty(t('board.empty'), 'quest'))); return; }
    const sorted = list.slice().sort((a, b) => (a.done - b.done) || (b.accepted - a.accepted));
    sorted.forEach((r, i) => cork.append(note(r, i, accepted >= max, flash)));
  };
  function note(r, i, full, flash) {
    const it = ITEMS[r.item]; const rar = it?.rarity || 'common';
    const enough = r.have >= r.n;
    const card = h('article', { class: 'u2-note-card' + (r.done ? ' done' : r.accepted ? ' acc' : '') + (flash === r.id ? ' pop' : ''), 'data-id': r.id, style: { '--tilt': tilt(r.id) + 'deg', '--paper': PAPER[i % PAPER.length], '--pin': PIN[(i * 3 + 1) % PIN.length] } });
    card.append(h('i', { class: 'u2-tack', 'aria-hidden': 'true' }));
    card.append(h('header', { class: 'u2-nh' }, portrait(r.npc, r.done ? 'happy' : 'neutral', 'u2-por'), h('div', {}, h('b', { text: r.npcName }), h('small', { text: r.done ? t('board.completed') : r.accepted ? t('u2.b.in_progress') : t('u2.b.new') }))));
    card.append(h('p', { class: 'u2-nq', text: r.desc }));
    card.append(h('div', { class: 'u2-nitem r-' + rar },
      h('span', { class: 'u2-rf r-' + rar }, itemImg(r.item, 3)),
      h('div', {}, h('b', { text: itemName(r.item) }), h('span', { class: 'u2-have' + (enough ? ' ok' : ''), text: t('u2.b.have', { have: num(Math.min(r.have, 9999)), n: num(r.n) }) }))));
    card.append(h('div', { class: 'u2-nrew' }, h('span', { class: 'u2-rw coin' }, uiImg('coin', 2), h('b', { text: '+' + num(r.coins) })), r.hearts ? h('span', { class: 'u2-rw heart' }, uiImg('heart', 2), h('span', { text: t('u2.b.friend') })) : null));
    const acts = h('div', { class: 'u2-nacts' });
    if (r.done) card.append(h('span', { class: 'u2-stamp', text: t('board.completed') }));
    else if (!r.accepted) {
      acts.append(btn(t('board.accept'), () => accept(r), 'primary', null, full ? { title: t('board.full', { n: BOARD?.maxAccepted ?? 3 }) } : {}));
    } else {
      const d = btn(t('board.deliver'), () => deliver(r), enough ? 'primary' : '', 'check');
      if (!enough) { d.disabled = true; d.title = t('board.missing', { n: r.n - r.have, item: itemName(r.item) }); }
      acts.append(d, btn(r.tracked ? t('quest.tracked') : t('quest.track'), () => track(r), r.tracked ? 'ghost small on' : 'ghost small', 'map', { 'aria-pressed': String(!!r.tracked) }));
      if (!enough) acts.append(h('small', { class: 'u2-miss', text: t('board.missing', { n: r.n - r.have, item: itemName(r.item) }) }));
    }
    if (acts.children.length) card.append(acts);
    return card;
  }
  function accept(r) {
    if (busy) return;
    const ok = safe(() => Q().acceptRequest(r.id), false);
    if (ok) { sfx('ui_tab', { pitch: 1.2 }); render(r.id); focusCard(r.id); }
  }
  function track(r) { if (safe(() => Q().track(r.tracked ? null : r.id), false) !== false) { render(); focusCard(r.id); } }
  async function deliver(r) {
    if (busy) return;
    const rar = ITEMS[r.item]?.rarity || 'common';
    if (RANK[rar] >= 2) {
      busy = true;
      const v = await G.ui.dialog({ title: t('u2.b.confirm_t', { n: r.n, item: itemName(r.item) }), body: t('u2.b.confirm_b', { npc: r.npcName, coins: num(r.coins) }),
        actions: [{ label: t('board.deliver'), value: true, primary: true }, { label: t('btn.cancel'), value: false }], dismiss: false });
      busy = false; if (!v) return;
    }
    const res = safe(() => Q().deliver(r.id), null);
    if (!res?.ok) { sfx('ui_error'); if (res?.reason === 'missing') G.ui.toast(t('board.missing', { n: Object.values(res.missing || {})[0] || r.n, item: itemName(r.item) }), { kind: 'warn' }); render(); return; }
    // stamp animation, then rebuild
    const card = cork.querySelector(`[data-id="${CSS.escape(r.id)}"]`);
    if (card && !reduced()) {
      busy = true; card.classList.add('done', 'stamping'); card.append(h('span', { class: 'u2-stamp', text: t('board.completed') }));
      card.querySelector('.u2-nacts')?.remove();
      setTimeout(() => { busy = false; render(); }, 650);
    } else render();
  }
  function focusCard(id) {
    if (G.input?.lastDevice === 'touch') return;
    requestAnimationFrame(() => cork.querySelector(`[data-id="${CSS.escape(id)}"] button:not([disabled])`)?.focus({ preventScroll: false }));
  }
  c.root._render = render;
  render();
  return c.root;
}

registerScreen({
  id: 'board', pause: true, modal: true, className: 'u2-screen',
  build,
  onKey(e, el) { return navKeys(e, el); },
  onBack(el) { return closeSheet(el); },
});
