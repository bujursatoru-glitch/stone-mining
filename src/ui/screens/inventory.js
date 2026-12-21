// Inventory (I / Tab): bag grid with quickbar row, category filters, sort, drag & drop / tap-to-move,
// keep toggle, detail pane (desktop) or bottom sheet (compact), item actions (eat, quickbar, keep,
// move, compare, sell at the bin, discard), key items tab and tools tab. Owner: UI screens A.
import { registerScreen } from '../ui.js';
import { G } from '../../G.js';
import { t, tr, num } from '../../i18n/i18n.js';
import { ITEMS, FILTERS } from '../../data/items.js';
import { TOOLS } from '../../data/tools.js';
import { ZONES } from '../../data/zones.js';
import { uses as itemUses, locations as itemLocations } from '../../systems/collection.js';
import {
  h, itemIcon, itemSlot, rarityBadge, rarityRank, itemName, itemDesc, priceTag, tooltip, itemTip, tabs, confirm, qtyPicker,
  costList, emptyState, screenFrame, subscribe, pulse, navKeys, sheet, closeSheet, glyphImg, iconImg, upgradeIcon, coinFly,
  catLabel, upgradeLevel, upgradeMax, upgradeName, statRows, slotDrag, nearBin, itemToast, isCompact, fmtMinutes,
} from '../components.js';

const QB = 8;
const FILTER_TABS = ['all', 'ore', 'crops', 'crafting', 'misc', 'tools', 'quest'];
const FILTER_ICON = { all: 'bag', ore: 'ore', crops: 'leaf', crafting: 'gear', misc: 'scroll', tools: 'pickaxe', quest: 'quest' };
let lastFilter = 'all';
const click = () => G.audio?.sfx?.('ui_click');
const E = () => G.systems?.economy;
const slots = () => G.state?.inv?.slots || [];

function matches(filter, id) {
  if (filter === 'all') return true;
  const c = ITEMS[id]?.cat; return !!c && (FILTERS[filter] || []).includes(c);
}
function sellPrice(id) { const e = E(); if (e?.price) return e.price(id); const d = ITEMS[id]; return d && !d.key && !d.protect ? d.price : 0; }

function build(params = {}) {
  const st = { filter: params.filter || lastFilter, sel: -1, key: null, tool: null, mode: null, from: -1 };
  if (!FILTER_TABS.includes(st.filter)) st.filter = 'all';
  const coinsChip = h('span', { class: 'chip inv-coins' }, iconImg('coin', 1), h('b', { text: num(G.state?.coins || 0) }));
  const slotChip = h('span', { class: 'chip inv-count' });
  const sortBtn = h('button', { class: 'btn ghost small', type: 'button', title: t('inv.sort') }, glyphImg('sort', 2), h('span', { text: t('inv.sort') }));
  const c = screenFrame({ title: t('inv.title'), icon: 'bag', cls: 'inv-panel' });
  c.head.insertBefore(h('div', { class: 'inv-head-info' }, coinsChip, slotChip), c.closeBtn);
  const root = c.root;

  // ---- filter tabs ----
  const tabEl = tabs(FILTER_TABS.map(id => (id === 'tools' ? { id, label: t('inv.f.' + id), icon: FILTER_ICON[id] } : { id, label: t('inv.f.' + id), icon: FILTER_ICON[id], count: 0 })), id => { st.filter = lastFilter = id; st.sel = -1; st.key = null; st.tool = null; setMode(null); renderAll(); }, { value: st.filter, cls: 'inv-tabs', label: t('inv.title') });
  const top = h('div', { class: 'inv-top' }, tabEl, sortBtn);

  // ---- grids ----
  const banner = h('div', { class: 'inv-banner', hidden: true, role: 'status' });
  const qbGrid = h('div', { class: 'igrid inv-qb', role: 'grid', 'aria-label': t('inv.quickbar') });
  const bagGrid = h('div', { class: 'igrid inv-bag', role: 'grid', 'aria-label': t('inv.backpack') });
  const freeLbl = h('span', { class: 'muted' });
  const gridWrap = h('div', { class: 'inv-grids' },
    h('div', { class: 'inv-sec-h' }, h('span', { text: t('inv.quickbar') }), h('span', { class: 'kbd', text: '1–8' })), qbGrid,
    h('div', { class: 'inv-sec-h' }, h('span', { text: t('inv.backpack') }), freeLbl), bagGrid);
  const altPane = h('div', { class: 'inv-alt', hidden: true });
  const hint = h('p', { class: 'inv-hint muted', text: G.input?.lastDevice === 'touch' ? t('inv.tip_touch') : t('inv.tip_kb') });
  const left = h('div', { class: 'inv-left scroll' }, banner, gridWrap, altPane, hint);
  const detail = h('div', { class: 'inv-detail panel parch scroll', 'aria-live': 'polite' });
  const main = h('div', { class: 'inv-main' }, left, detail);
  c.body.classList.remove('scroll'); c.body.append(top, main);

  let slotEls = [];
  function makeGrid() {
    qbGrid.replaceChildren(); bagGrid.replaceChildren(); slotEls = [];
    const sl = slots();
    for (let i = 0; i < sl.length; i++) {
      const b = itemSlot(sl[i], { index: i, hotkey: i < QB ? i + 1 : null, onClick: () => onSlot(i) });
      b.setAttribute('role', 'gridcell');
      tooltip(b, () => { const s = slots()[i]; return s ? itemTip(s.id, { q: s.q, price: sellPrice(s.id) }) : null; });
      b.addEventListener('contextmenu', e => { e.preventDefault(); const s = slots()[i]; if (s) { G.inventory.toggleKeep(i); G.audio?.sfx?.('ui_tab'); itemToast(t(slots()[i]?.keep ? 'inv.kept_on' : 'inv.kept_off'), s.id); } });
      (i < QB ? qbGrid : bagGrid).append(b); slotEls.push(b);
    }
  }
  slotDrag(gridWrap, {
    canDrag: el => !el.classList.contains('empty') && st.filter !== 'tools' && st.filter !== 'quest',
    onDrop: (a, b) => { const i = +a.dataset.i, j = +b.dataset.i; G.inventory.swap(i, j); G.audio?.sfx?.('pickup', { vol: 0.5 }); st.sel = j; setMode(null); renderAll(); pulse(slotEls[j], 'pop'); },
  });

  // ---- selection / modes ----
  function setMode(m, from = -1) {
    st.mode = m; st.from = from; root.classList.toggle('inv-moving', m === 'move'); root.classList.toggle('inv-comparing', m === 'compare');
    if (!m) { banner.hidden = true; return; }
    const id = slots()[from]?.id;
    banner.hidden = false;
    banner.replaceChildren(itemIcon(id, 2), h('span', { text: t(m === 'move' ? 'inv.move_hint' : 'inv.compare_hint', { item: itemName(id) }) }),
      h('button', { class: 'btn ghost small', type: 'button', onclick: () => { click(); setMode(null); renderAll(); } }, t('inv.cancel')));
  }
  function onSlot(i) {
    const s = slots()[i];
    if (st.mode === 'move') {
      if (i !== st.from) { G.inventory.swap(st.from, i); G.audio?.sfx?.('pickup', { vol: 0.5 }); st.sel = i; pulse(slotEls[i], 'pop'); }
      setMode(null); renderAll(); return;
    }
    if (st.mode === 'compare') {
      if (s && i !== st.from) { const a = st.from; setMode(null); renderAll(); openCompare(a, i); return; }
      if (!s) return;
    }
    click(); st.sel = i; renderAll();
    if (s && isCompact()) openDetailSheet();
  }

  // ---- render ----
  function renderSlots() {
    const sl = slots(); if (sl.length !== slotEls.length) makeGrid();
    const sel = st.filter === 'tools' || st.filter === 'quest' ? -1 : st.sel;
    let used = 0;
    for (let i = 0; i < sl.length; i++) {
      const s = sl[i]; if (s) used++;
      slotEls[i].setSlot(s, { selected: i === sel, dim: !!(st.filter !== 'all' && (!s || !matches(st.filter, s.id))) });
      slotEls[i].classList.toggle('move-src', st.mode && i === st.from);
    }
    slotChip.replaceChildren(iconImg('bag', 1), h('span', { text: t('inv.slots', { n: used, max: sl.length }) }));
    slotChip.classList.toggle('bad', used >= sl.length);
    freeLbl.textContent = used >= sl.length ? t('inv.full') : t('inv.free', { n: sl.length - used });
    for (const id of FILTER_TABS) {
      if (id === 'tools') continue;
      const n = id === 'quest' ? Object.keys(G.state?.keyItems || {}).length : sl.filter(s => s && matches(id, s.id)).length;
      tabEl.setCount(id, n);
    }
  }
  function renderAll() {
    const alt = st.filter === 'tools' || st.filter === 'quest';
    gridWrap.hidden = alt; altPane.hidden = !alt; sortBtn.disabled = alt;
    hint.hidden = alt;
    renderSlots();
    if (st.filter === 'tools') renderTools(); else if (st.filter === 'quest') renderKeys();
    renderDetail(detail);
    if (root._sheet && root._sheetBody && root._sheetBody.isConnected) renderDetail(root._sheetBody);
    coinsChip.lastChild.textContent = num(G.state?.coins || 0);
  }

  // ---- tools tab ----
  function renderTools() {
    const keys = Object.keys(TOOLS); if (!st.tool) st.tool = keys[0];
    altPane.replaceChildren(h('p', { class: 'muted inv-note', text: t('inv.tools_note') }), h('div', { class: 'inv-tools' }, keys.map(k => {
      const lv = upgradeLevel(k), mx = upgradeMax(k);
      const b = h('button', { class: 'tool-card' + (st.tool === k ? ' sel' : ''), type: 'button', 'aria-pressed': String(st.tool === k), onclick: () => { click(); st.tool = k; renderAll(); if (isCompact()) openDetailSheet(); } },
        h('span', { class: 'tc-ico' }, upgradeIcon(k, lv, 3)),
        h('span', { class: 'tc-txt' }, h('b', { text: upgradeName(k, lv) }), h('small', { class: 'muted', text: t('tool.' + k) })),
        h('span', { class: 'tc-lv' + (lv >= mx ? ' max' : '') }, lv >= mx ? t('forge.max') : t('inv.tool_lv', { n: lv + 1, max: mx + 1 })),
        h('span', { class: 'tc-pips', 'aria-hidden': 'true' }, Array.from({ length: mx + 1 }, (_, n) => h('i', { class: n <= lv ? 'on' : '' }))));
      return b;
    })));
  }
  // ---- key items tab ----
  function renderKeys() {
    const k = G.state?.keyItems || {}; const ids = Object.keys(k).filter(id => ITEMS[id]);
    if (!ids.length) { altPane.replaceChildren(emptyState('quest', t('inv.key_empty'), t('inv.key_note'))); st.key = null; return; }
    if (!st.key || !k[st.key]) st.key = ids[0];
    const grid = h('div', { class: 'igrid inv-keys' }, ids.map(id => {
      const b = itemSlot({ id, q: k[id] }, { selected: st.key === id, onClick: () => { click(); st.key = id; renderAll(); if (isCompact()) openDetailSheet(); } });
      tooltip(b, () => itemTip(id, { q: k[id] })); return b;
    }));
    altPane.replaceChildren(h('p', { class: 'muted inv-note', text: t('inv.key_note') }), grid);
  }

  // ---- detail ----
  function renderDetail(host) {
    if (st.filter === 'tools') { host.replaceChildren(...toolDetail(st.tool)); return; }
    if (st.filter === 'quest') { host.replaceChildren(...(st.key ? itemDetail(st.key, G.state.keyItems[st.key] || 0, -1) : [emptyState('quest', t('inv.key_empty'))])); return; }
    const s = slots()[st.sel];
    if (!s) { host.replaceChildren(emptyState('bag', t('inv.pick'))); return; }
    host.replaceChildren(...itemDetail(s.id, s.q, st.sel));
  }
  function hero(iconEl, name, rarity, sub, badge = true) {
    return h('div', { class: 'inv-hero r-' + rarity }, h('div', { class: 'hero-ped' }, iconEl),
      h('div', { class: 'hero-txt' }, h('h3', { class: 'r-' + rarity, text: name }), h('div', { class: 'hero-tags' }, badge ? rarityBadge(rarity) : null, sub ? h('span', { class: 'chip', text: sub }) : null)));
  }
  function itemDetail(id, q, i) {
    const d = ITEMS[id]; const s = i >= 0 ? slots()[i] : null;
    const out = [hero(itemIcon(id, 5), itemName(id), d.rarity, d.key ? t('inv.key_badge') : catLabel(d.cat)), h('p', { class: 'inv-desc', text: itemDesc(id) })];
    // stats
    const price = sellPrice(id); const rows = h('div', { class: 'kv' });
    rows.append(h('span', { text: t('inv.stack') }), h('b', { text: d.key ? String(q) : `${q} / ${d.stack}` }));
    if (!d.key) {
      rows.append(h('span', { text: t('inv.sell_price') }), price > 0 ? h('span', { class: 'kv-v' }, priceTag(price), trendMark(id)) : h('span', { class: 'muted', text: t('inv.not_sellable') }));
      if (price > 0 && q > 1) rows.append(h('span', { text: t('inv.stack_value') }), priceTag(price * q));
    }
    out.push(rows);
    if (s && s.keep) out.push(h('div', { class: 'chip ok inv-kept' }, glyphImg('keep', 1), h('span', { text: t('inv.kept_on') })));
    // food
    const f = d.food;
    if (f) {
      const lines = [];
      if (f.st) lines.push(h('li', {}, iconImg('stamina', 1), t('inv.food.st', { n: f.st })));
      if (f.hp) lines.push(h('li', {}, iconImg('heart', 1), t('inv.food.hp', { n: f.hp })));
      if (f.buff) { const b = f.buff; lines.push(h('li', {}, iconImg('star', 1), t('inv.buff.' + b.id, { p: Math.round((b.mult || 0) * 100), n: b.add || 0 }) + ' · ' + t('inv.buff.time', { t: fmtMinutes(b.min) }))); }
      out.push(h('h4', { text: t('inv.food') }), h('ul', { class: 'inv-list' }, lines));
    }
    // found in
    const loc = d.ore || ['fossil', 'relic', 'geode'].includes(d.cat) ? itemLocations(id) : [];
    if (loc.length) {
      out.push(h('h4', { text: t('inv.found_in') }), h('ul', { class: 'inv-list' }, loc.slice(0, 4).map(l => h('li', {}, iconImg('map', 1),
        h('span', { text: (ZONES[l.zone] ? tr(ZONES[l.zone].name) : l.zone) + ' · ' + (l.f0 === l.f1 ? t('inv.floor', { a: l.f0 }) : t('inv.floors', { a: l.f0, b: l.f1 })) })))));
    }
    // used for
    const u = d.key || d.food ? [] : itemUses(id);
    if (u.length || ['ore', 'bar', 'fossil', 'relic', 'geode', 'drop'].includes(d.cat)) {
      out.push(h('h4', { text: t('inv.used_for') }));
      if (!u.length) out.push(h('p', { class: 'muted small', text: t('inv.no_uses') }));
      else {
        const shown = u.slice(0, 5);
        out.push(h('ul', { class: 'inv-list uses' }, shown.map(x => x.kind === 'recipe'
          ? h('li', {}, itemIcon(x.out, 1), h('span', { text: itemName(x.out) }), h('small', { class: 'muted', text: '×' + x.q }))
          : h('li', {}, upgradeIcon(x.id, x.level, 1), h('span', { text: t(x.kind === 'tool' ? 'inv.use.tool' : 'inv.use.facility', { name: upgradeName(x.id, x.level) }) }), h('small', { class: 'muted', text: '×' + x.q }))),
          u.length > shown.length ? h('li', { class: 'muted' }, t('inv.and_more', { n: u.length - shown.length })) : null));
      }
    }
    if (i >= 0) out.push(actions(id, i));
    return out;
  }
  function trendMark(id) {
    const e = E(); if (!e?.demandInfo) return null;
    const m = e.demandInfo(id).mult;
    if (m > 1.001) return h('span', { class: 'trend up', title: t('shop.demand_up') }, glyphImg('trend_up', 1), '+' + Math.round((m - 1) * 100) + '%');
    if (m < 0.999) return h('span', { class: 'trend down', title: t('shop.demand_down') }, glyphImg('trend_down', 1), Math.round((m - 1) * 100) + '%');
    return null;
  }
  function actions(id, i) {
    const d = ITEMS[id]; const s = slots()[i];
    const btn = (glyph, label, fn, cls = '', disabled = false) => h('button', { class: 'btn small ' + cls, type: 'button', disabled, onclick: () => { click(); fn(); } }, glyphImg(glyph, 2), h('span', { text: label }));
    const row = h('div', { class: 'inv-acts' });
    if (d.food) row.append(btn('food', t('inv.eat'), () => doEat(i), 'primary'));
    if (nearBin() && sellPrice(id) > 0 && !s.keep) row.append(btn('sell', t('inv.sell'), () => doSell(i), d.food ? '' : 'primary'));
    const ibtn = (glyph, label, fn, cls = '') => { const b = btn(glyph, label, fn, 'icon ghost ' + cls); b.title = label; b.setAttribute('aria-label', label); return b; };
    row.append(
      btn('plus', t('inv.to_qb'), () => openQuickbar(i), i < QB ? 'ghost' : ''),
      h('span', { class: 'acts-icons' },
      ibtn('keep', s.keep ? t('inv.unkeep') : t('inv.keep'), () => { G.inventory.toggleKeep(i); G.audio?.sfx?.('ui_tab'); itemToast(t(slots()[i]?.keep ? 'inv.kept_on' : 'inv.kept_off'), id, { ms: 1600 }); renderAll(); }, s.keep ? 'vein' : ''),
      ibtn('arrow_right', t('inv.move'), () => { closeSheet(root); setMode('move', i); renderAll(); }),
      ibtn('eye', t('inv.compare'), () => { closeSheet(root); setMode('compare', i); renderAll(); }),
      ibtn('trash', t('inv.trash'), () => doTrash(i), 'danger-t')));
    return row;
  }

  // ---- actions ----
  function doEat(i) {
    const s = slots()[i]; if (!s) return; const C = G.systems?.crafting;
    if (!C?.eat) { itemToast(t('ui.unavailable'), s.id, { kind: 'warn' }); return; }
    const id = s.id;
    if (C.eat(id)) { itemToast(t('inv.ate', { item: itemName(id) }), id, { kind: 'good', ms: 1600 }); closeSheet(root); }
    else { G.audio?.sfx?.('ui_error'); itemToast(t('craft.err.' + (C.lastError || 'unknown')), id, { kind: 'warn' }); }
    renderAll();
  }
  async function doSell(i) {
    const s = slots()[i]; const e = E(); if (!s || !e?.sellSlot) return;
    const id = s.id, unit = e.price(id);
    let q = s.q;
    if (q > 1) { q = await qtyPicker(s.q, { id, unit, initial: s.q, okLabel: t('inv.sell'), title: t('inv.sell_title', { item: itemName(id) }) }); if (!q) return; }
    if (rarityRank(ITEMS[id].rarity) >= 2) {
      const ok = await confirm({ title: t('inv.sell_title', { item: itemName(id) }), body: t('inv.sell_rare', { rarity: t('rarity.' + ITEMS[id].rarity), n: q, coins: num(unit * q) }), okLabel: t('inv.sell'), danger: true });
      if (!ok) return;
    }
    const cur = slots()[i]; if (!cur || cur.id !== id) return;
    const coins = e.sellSlot(i, q, { tx: e.token?.() });
    if (coins > 0) { coinFly(slotEls[i] || detail, coins); G.audio?.sfx?.('coin'); itemToast(t('inv.sold', { coins: num(coins), n: q, item: itemName(id) }), null, { glyph: 'coin', kind: 'good' }); closeSheet(root); }
    else { G.audio?.sfx?.('ui_error'); itemToast(e.errorText?.() || t('ui.unavailable'), id, { kind: 'warn' }); }
    renderAll();
  }
  async function doTrash(i) {
    const s = slots()[i]; if (!s) return; const id = s.id;
    if (ITEMS[id].protect || ITEMS[id].key) { G.audio?.sfx?.('ui_error'); itemToast(t('inv.cant_trash'), id, { kind: 'warn' }); return; }
    let q = s.q;
    if (q > 1) { q = await qtyPicker(s.q, { id, initial: 1, okLabel: t('inv.trash'), title: t('inv.trash_title', { item: itemName(id) }), danger: true, note: t('inv.trash_body') }); if (!q) return; }
    else if (!(await confirm({ title: t('inv.trash_title', { item: itemName(id) }), body: t('inv.trash_body'), okLabel: t('inv.trash'), danger: true }))) return;
    const cur = slots()[i]; if (!cur || cur.id !== id) return;
    const n = G.inventory.takeFromSlot(i, q, { reason: 'trash' });
    G.audio?.sfx?.('ui_close'); itemToast(t('inv.trashed', { n, item: itemName(id) }), id, { ms: 1800 });
    closeSheet(root); renderAll();
  }
  function openQuickbar(i) {
    const s = slots()[i]; if (!s) return; const id = s.id;
    const grid = h('div', { class: 'igrid qb-pick' });
    for (let n = 0; n < Math.min(QB, slots().length); n++) {
      const b = itemSlot(slots()[n], { hotkey: n + 1, selected: n === i, onClick: () => { assignQb(i, n); sh.close(); } });
      grid.append(b);
    }
    const sh = sheet(root, { title: t('inv.qb_title'), body: h('div', { class: 'qb-sheet' }, h('div', { class: 'qp-item' }, itemIcon(id, 3), h('b', { class: 'r-' + ITEMS[id].rarity, text: itemName(id) })), h('p', { text: t('inv.qb_body') }), grid), actions: [{ label: t('btn.cancel'), ghost: true }] });
    setTimeout(() => grid.querySelector('.islot')?.focus({ preventScroll: true }), 40);
  }
  function assignQb(i, n) {
    const s = slots()[i]; if (!s || n >= slots().length) return;
    const id = s.id;
    if (i !== n) G.inventory.swap(i, n);
    st.sel = n; G.audio?.sfx?.('ui_tab'); itemToast(t('inv.qb_done', { item: itemName(id), n: n + 1 }), id, { ms: 1600 });
    renderAll(); pulse(slotEls[n], 'pop');
  }
  function openCompare(a, b) {
    const A = slots()[a], B = slots()[b]; if (!A || !B) return;
    const col = s => { const d = ITEMS[s.id]; return { s, d, price: sellPrice(s.id), uses: itemUses(s.id).length, have: G.inventory.count(s.id) }; };
    const x = col(A), y = col(B);
    const row = (label, va, vb, fmt = v => String(v), better = 'high') => {
      const cmp = (p, q) => better === 'none' || p === q ? '' : (better === 'high' ? p > q : p < q) ? ' win' : '';
      return [h('span', { class: 'cmp-l', text: label }), h('span', { class: 'cmp-v' + cmp(va, vb) }, fmt(va)), h('span', { class: 'cmp-v' + cmp(vb, va) }, fmt(vb))];
    };
    const coin = v => v > 0 ? priceTag(v) : h('span', { class: 'muted', text: '—' });
    const grid = h('div', { class: 'cmp-grid' },
      h('span'), h('div', { class: 'cmp-h' }, itemIcon(A.id, 3), h('b', { class: 'r-' + x.d.rarity, text: itemName(A.id) })), h('div', { class: 'cmp-h' }, itemIcon(B.id, 3), h('b', { class: 'r-' + y.d.rarity, text: itemName(B.id) })),
      ...row(t('inv.compare_rarity'), rarityRank(x.d.rarity), rarityRank(y.d.rarity), v => rarityBadge(['common', 'uncommon', 'rare', 'epic', 'legendary', 'mythic'][v])),
      ...row(t('inv.compare_price'), x.price, y.price, coin),
      ...row(t('inv.compare_have'), x.have, y.have, v => num(v)),
      ...row(t('inv.compare_stack'), x.d.stack, y.d.stack, v => String(v)),
      ...row(t('inv.compare_uses'), x.uses, y.uses, v => String(v)),
      ...(x.d.food || y.d.food ? [...row(t('inv.compare_st'), x.d.food?.st || 0, y.d.food?.st || 0, v => v ? '+' + v : '—'), ...row(t('inv.compare_hp'), x.d.food?.hp || 0, y.d.food?.hp || 0, v => v ? '+' + v : '—')] : []));
    sheet(root, { title: t('inv.compare_title'), body: grid, cls: 'cmp-sheet', actions: [{ label: t('inv.compare_done'), primary: true }] });
  }
  function openDetailSheet() {
    const body = h('div', { class: 'inv-detail sheet-detail' });
    renderDetail(body);
    const x = h('button', { class: 'btn ghost icon small sheet-x', type: 'button', 'aria-label': t('btn.close'), title: t('btn.close'), onclick: () => { click(); closeSheet(root); } }, iconImg('cross', 2));
    sheet(root, { title: '', body: h('div', { class: 'sheet-detail-wrap' }, x, body), cls: 'inv-sheet parch', actions: [] });
    root._sheet.wrap.classList.add('bottom');
    root._sheetBody = body;
  }

  // ---- tool detail ----
  function toolDetail(k) {
    if (!k) return [emptyState('pickaxe', t('inv.pick'))];
    const lv = upgradeLevel(k), mx = upgradeMax(k);
    const out = [hero(upgradeIcon(k, lv, 5), upgradeName(k, lv), lv >= mx ? 'legendary' : lv >= 3 ? 'epic' : lv >= 1 ? 'rare' : 'common', t('inv.tool_lv', { n: lv + 1, max: mx + 1 }), false),
      h('p', { class: 'inv-desc', text: t('tool.d.' + k) })];
    out.push(h('h4', { text: t('inv.tool_stats') }), h('div', { class: 'stat-list' }, statRows(k, lv)));
    if (lv < mx) {
      const next = TOOLS[k].levels[lv + 1];
      out.push(h('h4', { text: t('inv.tool_next', { name: tr(next.name) }) }), costList(next.cost?.items || {}, { coins: next.cost?.coins || 0, compact: true }));
      out.push(h('p', { class: 'muted small', text: t('inv.tool_where') }));
    } else out.push(h('div', { class: 'chip ok' }, iconImg('star', 1), h('span', { text: t('inv.tool_max') })));
    return out;
  }

  // ---- sort ----
  sortBtn.addEventListener('click', () => {
    click();
    const modes = ['rarity', 'category', 'value'];
    const sh = sheet(root, { title: t('inv.sort'), body: h('div', { class: 'sort-opts' }, modes.map(m => h('button', { class: 'btn block', type: 'button', onclick: () => {
      G.inventory.sort(m); G.audio?.sfx?.('ui_tab'); st.sel = -1; sh.close(); renderAll(); itemToast(t('inv.sorted') + ' · ' + t('inv.sort.' + m), null, { glyph: 'sort', ms: 1400 });
      gridWrap.classList.remove('sorted'); void gridWrap.offsetWidth; gridWrap.classList.add('sorted');
    } }, glyphImg(m === 'rarity' ? 'star' : m === 'category' ? 'sort' : 'coin', 2), h('span', { text: t('inv.sort.' + m) })))), actions: [{ label: t('btn.cancel'), ghost: true }] });
  });

  // ---- live updates ----
  let raf = 0; const queue = () => { if (raf) return; raf = requestAnimationFrame(() => { raf = 0; if (root.isConnected) renderAll(); }); };
  root._unsub = subscribe({ 'inventory:changed': queue, 'item:gained': queue, 'item:lost': queue, 'coins:changed': queue, 'upgrade:done': queue });
  root._st = st; root._render = renderAll; root._setMode = setMode;
  root._keyAct = (code) => {
    const i = st.sel; const s = slots()[i];
    if (st.filter === 'tools' || st.filter === 'quest') return false;
    if (/^Digit[1-8]$/.test(code) && s) { assignQb(i, +code.slice(5) - 1); return true; }
    if (code === 'KeyK' && s) { G.inventory.toggleKeep(i); G.audio?.sfx?.('ui_tab'); itemToast(t(slots()[i]?.keep ? 'inv.kept_on' : 'inv.kept_off'), s.id, { ms: 1400 }); renderAll(); return true; }
    if ((code === 'Delete' || code === 'KeyX') && s) { doTrash(i); return true; }
    if (code === 'KeyE' && s && ITEMS[s.id].food) { doEat(i); return true; }
    return false;
  };
  root._cycle = d => { const k = FILTER_TABS.indexOf(st.filter); const n = FILTER_TABS[(k + d + FILTER_TABS.length) % FILTER_TABS.length]; tabEl.set(n); G.audio?.sfx?.('ui_tab'); st.filter = lastFilter = n; st.sel = -1; setMode(null); renderAll(); };
  makeGrid();
  if (params.select != null) st.sel = params.select;
  else if (st.filter !== 'tools' && st.filter !== 'quest') { const f = slots().findIndex(s => s && matches(st.filter, s.id)); st.sel = f; }
  renderAll();
  return root;
}

registerScreen({
  id: 'inventory', pause: true, modal: true, build,
  onOpen(el) { const f = el.querySelector('.islot.sel') || el.querySelector('.islot:not(.empty)') || el.querySelector('.ctab'); if (f && G.input?.lastDevice !== 'touch') requestAnimationFrame(() => f.isConnected && f.focus({ preventScroll: true })); },
  onClose(el) { el._unsub && el._unsub(); },
  onBack(el) {
    if (closeSheet(el)) return true;
    if (el._st?.mode) { el._setMode(null); el._render(); return true; }
    return false;
  },
  onKey(e, el) {
    if (el._sheet) return navKeys(e, el);
    if (e.code === 'BracketRight' || e.code === 'PageDown') { el._cycle(1); return true; }
    if (e.code === 'BracketLeft' || e.code === 'PageUp') { el._cycle(-1); return true; }
    if (el._keyAct(e.code)) return true;
    return navKeys(e, el);
  },
  update(dt, el) {
    const inp = G.input; if (!inp || inp.lastDevice !== 'gamepad' || el._sheet) return;
    if (inp.pressed('nextSlot')) el._cycle(1); else if (inp.pressed('prevSlot')) el._cycle(-1);
  },
});
