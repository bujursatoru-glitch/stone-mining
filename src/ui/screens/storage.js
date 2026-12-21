// Storage / chests: bag grid and container grid side by side. Click (or Enter) moves a whole stack,
// right-click / long-press / Shift+Enter asks for an amount, drag & drop between and within grids,
// store-all (skips kept stacks), add-to-existing-stacks, take-all and tidy. Owner: UI screens A.
// params: { key: 'home' | '<zone>:<tx>,<ty>', size, title }
import { registerScreen } from '../ui.js';
import { G } from '../../G.js';
import { t, num } from '../../i18n/i18n.js';
import { ITEMS } from '../../data/items.js';
import { FACILITIES } from '../../data/tools.js';
import { containerSlots, transfer } from '../../systems/inventory.js';
import { events } from '../../core/events.js';
import {
  h, itemSlot, tooltip, itemTip, qtyPicker, screenFrame, subscribe, pulse, navKeys, closeSheet, glyphImg, iconImg,
  slotDrag, itemToast, rarityRank,
} from '../components.js';

const click = () => G.audio?.sfx?.('ui_click');
const homeSize = () => FACILITIES.home.levels[Math.min(FACILITIES.home.levels.length - 1, G.state?.fac?.home | 0)].storage || 0;

function sortBox(box) {
  const merged = new Map();
  for (const s of box) if (s) { const m = merged.get(s.id) || { q: 0, keep: false }; m.q += s.q; m.keep = m.keep || !!s.keep; merged.set(s.id, m); }
  const list = [];
  for (const [id, m] of merged) { let q = m.q; const st = ITEMS[id]?.stack || 99; while (q > 0) { const n = Math.min(q, st); list.push({ id, q: n, keep: m.keep }); q -= n; } }
  list.sort((a, b) => rarityRank(ITEMS[b.id]?.rarity) - rarityRank(ITEMS[a.id]?.rarity) || (ITEMS[a.id]?.cat || '').localeCompare(ITEMS[b.id]?.cat || '') || a.id.localeCompare(b.id));
  for (let i = 0; i < box.length; i++) box[i] = list[i] || null;
}

function build(params = {}) {
  const key = params.key || 'home';
  const size = Math.max(1, params.size || (key === 'home' ? homeSize() : 24) || 24);
  const bag = () => G.state?.inv?.slots || [];
  const box = () => containerSlots(key, size);
  const c = screenFrame({ title: params.title || t('stor.box'), icon: key === 'home' ? 'home' : 'bag', cls: 'stor-panel' });
  const root = c.root;
  c.body.classList.remove('scroll');

  const cnt = { bag: h('span', { class: 'chip' }), box: h('span', { class: 'chip' }) };
  const grids = { bag: h('div', { class: 'igrid stor-grid', 'data-side': 'bag', role: 'grid', 'aria-label': t('stor.bag') }), box: h('div', { class: 'igrid stor-grid', 'data-side': 'box', role: 'grid', 'aria-label': params.title || t('stor.box') }) };
  const els = { bag: [], box: [] };
  const abtn = (glyph, label, fn, cls = '') => h('button', { class: 'btn small ' + cls, type: 'button', onclick: () => { click(); fn(); } }, glyphImg(glyph, 2), h('span', { text: label }));
  const col = (side, title, icon, ...btns) => h('section', { class: 'stor-col stor-' + side },
    h('header', { class: 'stor-h' }, iconImg(icon, 2), h('h3', { text: title }), cnt[side]),
    h('div', { class: 'stor-gwrap scroll' }, grids[side]),
    h('footer', { class: 'stor-f' }, ...btns));
  const bagCol = col('bag', t('stor.bag'), 'bag', abtn('arrow_right', t('stor.store_all'), storeAll, 'primary'), abtn('plus', t('stor.stack'), stackSame, 'ghost'));
  const boxCol = col('box', params.title || t('stor.box'), key === 'home' ? 'home' : 'bag', abtn('arrow_left', t('stor.take_all'), takeAll), abtn('sort', t('stor.sort'), tidy, 'ghost'));
  const arrow = h('div', { class: 'stor-mid', 'aria-hidden': 'true' }, glyphImg('arrow_right', 2), glyphImg('arrow_left', 2));
  const hint = h('p', { class: 'stor-hint muted', text: G.input?.lastDevice === 'touch' ? t('stor.hint_touch') : t('stor.hint_kb') });
  const wrap = h('div', { class: 'stor-main' }, bagCol, arrow, boxCol);
  c.body.append(wrap, hint);

  function make(side) {
    const arr = side === 'bag' ? bag() : box(); const g = grids[side]; g.replaceChildren(); els[side] = [];
    for (let i = 0; i < arr.length; i++) {
      const b = itemSlot(arr[i], { index: i, onClick: ev => move(side, i, ev.shiftKey ? 'ask' : 'all') });
      b.dataset.side = side; b.setAttribute('role', 'gridcell');
      b.addEventListener('contextmenu', e => { e.preventDefault(); move(side, i, 'ask'); });
      tooltip(b, () => { const s = (side === 'bag' ? bag() : box())[i]; return s ? itemTip(s.id, { q: s.q }) : null; });
      g.append(b); els[side].push(b);
    }
  }
  function render() {
    for (const side of ['bag', 'box']) {
      const arr = side === 'bag' ? bag() : box();
      if (arr.length !== els[side].length) make(side);
      let used = 0;
      for (let i = 0; i < arr.length; i++) { if (arr[i]) used++; els[side][i].setSlot(arr[i]); }
      cnt[side].textContent = t('stor.count', { n: used, max: arr.length });
      cnt[side].classList.toggle('bad', used >= arr.length);
    }
  }
  function fullToast(side) { G.audio?.sfx?.('ui_error'); itemToast(t(side === 'bag' ? 'stor.box_full' : 'stor.bag_full'), null, { kind: 'warn', glyph: 'bag' }); }
  async function move(side, i, how) {
    const arr = side === 'bag' ? bag() : box(); const s = arr[i]; if (!s) return;
    let q = s.q;
    if (how === 'ask' && s.q > 1) { q = await qtyPicker(s.q, { id: s.id, initial: s.q, title: t('stor.move_q'), okLabel: t('inv.move') }); if (!q) return; }
    const cur = (side === 'bag' ? bag() : box())[i]; if (!cur || cur.id !== s.id) return;
    const moved = transfer(key, size, side === 'bag' ? 'store' : 'take', i, Math.min(q, cur.q));
    if (!moved) { fullToast(side); pulse(els[side][i], 'shake'); return; }
    G.audio?.sfx?.('pickup', { vol: 0.45, pitch: side === 'bag' ? 0.9 : 1.1 });
    render();
    const other = side === 'bag' ? 'box' : 'bag'; const arr2 = other === 'bag' ? bag() : box();
    const j = arr2.findIndex(x => x && x.id === s.id); if (j >= 0) pulse(els[other][j], 'pop');
    if (moved < q) fullToast(side);
  }
  function bulk(dir, filter) {
    const arr = dir === 'store' ? bag() : box(); let n = 0, blocked = false, skipped = false;
    for (let i = 0; i < arr.length; i++) {
      const s = arr[i]; if (!s) continue;
      if (dir === 'store' && s.keep) { skipped = true; continue; }
      if (filter && !filter(s)) continue;
      const want = s.q; const m = transfer(key, size, dir, i, want); n += m; if (m < want) blocked = true;
    }
    render();
    if (n) { G.audio?.sfx?.('chest_open', { vol: 0.6 }); itemToast(t('stor.moved', { n: num(n) }) + (skipped ? ' · ' + t('stor.kept_skip') : ''), null, { glyph: 'check', kind: 'good', ms: 2000 }); for (const e of els[dir === 'store' ? 'box' : 'bag']) if (!e.classList.contains('empty')) pulse(e, 'pop'); }
    else if (!blocked) { G.audio?.sfx?.('ui_error'); itemToast(t('stor.nothing') + (skipped ? ' ' + t('stor.kept_skip') : ''), null, { glyph: 'bag', ms: 1800 }); }
    if (blocked) fullToast(dir === 'store' ? 'bag' : 'box');
  }
  function storeAll() { bulk('store'); }
  function stackSame() { const ids = new Set(box().filter(Boolean).map(s => s.id)); bulk('store', s => ids.has(s.id)); }
  function takeAll() { bulk('take'); }
  function tidy() {
    sortBox(box()); events.emit('inventory:changed'); render(); G.audio?.sfx?.('ui_tab');
    itemToast(t('stor.sorted'), null, { glyph: 'sort', ms: 1400 });
    grids.box.classList.remove('sorted'); void grids.box.offsetWidth; grids.box.classList.add('sorted');
  }
  slotDrag(wrap, {
    onDrop: (a, b) => {
      const sa = a.dataset.side, sb = b.dataset.side, i = +a.dataset.i, j = +b.dataset.i;
      if (sa === sb) {
        if (sa === 'bag') G.inventory.swap(i, j);
        else { const bx = box(); const A = bx[i], B = bx[j]; if (A && B && A.id === B.id && A.q + B.q <= (ITEMS[A.id]?.stack || 99)) { B.q += A.q; bx[i] = null; } else { bx[i] = B; bx[j] = A; } events.emit('inventory:changed'); }
        G.audio?.sfx?.('pickup', { vol: 0.4 }); render(); pulse(els[sb][j], 'pop');
      } else move(sa, i, 'all');
    },
  });
  root._unsub = subscribe({ 'inventory:changed': () => root.isConnected && render(), 'item:gained': () => root.isConnected && render(), 'item:lost': () => root.isConnected && render() });
  root._move = move;
  make('bag'); make('box'); render();
  return root;
}

registerScreen({
  id: 'storage', pause: true, modal: true, build,
  onOpen(el) { G.audio?.sfx?.('chest_open'); const f = el.querySelector('.stor-box .islot:not(.empty)') || el.querySelector('.stor-bag .islot:not(.empty)') || el.querySelector('.stor-f .btn'); if (f && G.input?.lastDevice !== 'touch') requestAnimationFrame(() => f.isConnected && f.focus({ preventScroll: true })); },
  onClose(el) { el._unsub && el._unsub(); },
  onBack(el) { return closeSheet(el); },
  onKey(e, el) {
    if (el._sheet) return navKeys(e, el);
    const a = document.activeElement;
    if (e.code === 'Enter' && e.shiftKey && a?.classList?.contains('islot') && el.contains(a)) { el._move(a.dataset.side, +a.dataset.i, 'ask'); return true; }
    return navKeys(e, el);
  },
});
