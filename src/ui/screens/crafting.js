// Crafting stations: furnace (timed smelting jobs with progress bars, collect / cancel, locked slots
// that point to the furnace upgrade), workshop and kitchen (instant recipes). Recipe list with
// requirements and quantities, detail pane with a quantity stepper. Owner: UI screens A.
// params: { station: 'furnace' | 'workshop' | 'kitchen', upgradeKey? }
import { registerScreen } from '../ui.js';
import { G } from '../../G.js';
import { t } from '../../i18n/i18n.js';
import { ITEMS } from '../../data/items.js';
import { RECIPES, STATIONS } from '../../data/recipes.js';
import { FACILITIES } from '../../data/tools.js';
import {
  h, itemIcon, rarityBadge, itemName, itemDesc, tooltip, itemTip, confirm, costList, emptyState, screenFrame, subscribe, pulse,
  navKeys, closeSheet, glyphImg, iconImg, catLabel, stepper, itemToast, isCompact, sheet, progressBar, fmtMinutes, upgradeIcon,
  upgradeLevel, upgradeName, upgradeMax,
} from '../components.js';

const click = () => G.audio?.sfx?.('ui_click');
const C = () => G.systems?.crafting;
const MAX_FURNACE_SLOTS = 4;

function build(params = {}) {
  const station = STATIONS[params.station] ? params.station : 'workshop';
  const isF = station === 'furnace';
  const facKey = params.upgradeKey || STATIONS[station].fac || null;
  const st = { sel: null };
  const c0 = C();
  const title = c0?.stationName ? c0.stationName(station) : station;
  const c = screenFrame({ title, icon: isF ? 'flame' : station === 'kitchen' ? 'food' : 'gear', cls: 'craft-panel craft-' + station });
  const root = c.root; c.body.classList.remove('scroll');
  c.head.querySelector('img.ico')?.replaceWith(isF ? glyphImg('flame', 2) : station === 'workshop' ? glyphImg('hammer', 2) : iconImg('food', 2));
  if (facKey && FACILITIES[facKey]) {
    const lv = upgradeLevel(facKey);
    const upBtn = h('button', { class: 'btn ghost small', type: 'button', title: t('cui.upgrade'), onclick: () => { click(); G.ui.open('upgrade', { keys: [facKey], title: upgradeName(facKey, lv) }); } },
      upgradeIcon(facKey, lv, 2, 'ico'), h('span', { text: upgradeName(facKey, lv) }), lv < upgradeMax(facKey) ? glyphImg('upgrade', 1) : null);
    c.head.insertBefore(h('div', { class: 'inv-head-info' }, upBtn), c.closeBtn);
  }
  if (!c0?.recipes) { c.body.append(emptyState('gear', t('cui.unavailable'))); return root; }

  // ---------- furnace jobs ----------
  const jobsH = h('div', { class: 'jobs-h' });
  const jobsRow = h('div', { class: 'jobs-row' });
  const jobs = isF ? h('section', { class: 'craft-jobs' }, jobsH, jobsRow) : null;
  const list = h('div', { class: 'craft-list scroll', role: 'listbox' });
  const detail = h('div', { class: 'craft-detail panel parch scroll' });
  c.body.append(...(jobs ? [jobs] : []), h('div', { class: 'inv-main craft-main' }, h('div', { class: 'craft-left' }, isF ? null : h('div', { class: 'inv-sec-h' }, h('span', { text: t('cui.recipes') })), list), detail));

  let jobEls = []; let jobSig = '';
  function renderJobs(force) {
    if (!isF) return;
    const Cr = C(); const js = Cr.furnaceJobs(); const slots = Cr.furnaceSlots();
    const sig = js.map(j => j.recipe + ':' + j.q + ':' + j.got + ':' + (j.ready > 0 ? 1 : 0) + ':' + (j.done >= j.q ? 1 : 0)).join('|') + '#' + slots;
    if (!force && sig === jobSig) { updateJobs(js); return; }
    jobSig = sig; jobEls = [];
    const readyN = js.reduce((a, j) => a + j.ready, 0);
    jobsH.replaceChildren(glyphImg('flame', 2), h('h3', { text: t('cui.jobs') }), h('span', { class: 'chip', text: t('cui.slots', { n: js.length, max: slots }) }),
      h('span', { class: 'chip', text: t('cui.speed', { n: (Cr.furnaceSpeed?.() || 1).toFixed(1) }) }),
      h('span', { class: 'jobs-sp' }),
      h('button', { class: 'btn small primary', type: 'button', disabled: !readyN, onclick: () => { click(); collect(null); } }, iconImg('check', 2), h('span', { text: t('cui.collect_all') })));
    const cards = [];
    for (let i = 0; i < MAX_FURNACE_SLOTS; i++) {
      const j = js[i];
      if (j) {
        const r = RECIPES[j.recipe]; const per = r?.out[1] || 1; const fin = j.done >= j.q;
        const bar = progressBar(j.progress, fin ? 'done' : 'fire');
        const lbl = h('small', { class: 'job-t' }); const cnt = h('b', { class: 'job-n' });
        const card = h('div', { class: 'job' + (j.ready > 0 ? ' ready' : '') + (fin ? ' fin' : '') },
          h('div', { class: 'job-ico' }, itemIcon(j.out, 3), h('i', { class: 'job-fire', 'aria-hidden': 'true' })),
          h('div', { class: 'job-txt' }, h('span', { class: 'job-name', text: itemName(j.out) }), cnt, bar, lbl),
          h('div', { class: 'job-acts' },
            j.ready > 0 ? h('button', { class: 'btn small primary', type: 'button', onclick: () => { click(); collect(j.i); } }, h('span', { text: t('cui.collect') + ' ' + (j.ready * per) })) : null,
            !fin ? h('button', { class: 'btn icon small ghost', type: 'button', title: t('cui.cancel'), 'aria-label': t('cui.cancel'), onclick: () => { click(); cancel(j.i); } }, iconImg('cross', 2)) : null));
        tooltip(card, () => itemTip(j.out));
        jobEls.push({ bar, lbl, cnt, card }); cards.push(card);
      } else if (i < slots) {
        cards.push(h('div', { class: 'job empty' }, h('div', { class: 'job-ico' }, glyphImg('flame', 3)), h('div', { class: 'job-txt' }, h('span', { class: 'job-name muted', text: t('cui.slot_empty') }), h('small', { class: 'muted', text: t('cui.slot_free') }))));
      } else {
        const need = FACILITIES.furnace.levels.findIndex(L => (L.slots || 1) > i);
        cards.push(h('button', { class: 'job locked', type: 'button', onclick: () => { click(); G.ui.open('upgrade', { keys: ['furnace'], title: upgradeName('furnace') }); } },
          h('div', { class: 'job-ico' }, iconImg('lock', 2)), h('div', { class: 'job-txt' }, h('span', { class: 'job-name muted', text: t('cui.locked', { name: upgradeName('furnace', Math.max(0, need)) }) }), h('small', { class: 'muted', text: t('cui.upgrade') }))));
      }
    }
    jobsRow.replaceChildren(...cards);
    updateJobs(js);
  }
  function updateJobs(js) {
    for (let k = 0; k < jobEls.length && k < js.length; k++) {
      const j = js[k], e = jobEls[k]; const r = RECIPES[j.recipe]; const per = r?.out[1] || 1;
      e.bar.set(j.progress); e.cnt.textContent = t('cui.done_n', { a: j.done * per, b: j.q * per });
      e.lbl.textContent = j.done >= j.q ? t('cui.ready') : t('cui.remain', { t: fmtMinutes(j.remain) });
    }
  }

  // ---------- recipes ----------
  let rows = [];
  function recipes() { try { return C().recipes(station); } catch (_) { return []; } }
  function renderList() {
    const rs = recipes();
    if (!rs.length) { list.replaceChildren(emptyState('gear', t('cui.no_recipes'))); st.sel = null; return; }
    rs.sort((a, b) => (a.locked - b.locked) || (b.can - a.can));
    if (!st.sel || !rs.some(r => r.id === st.sel)) st.sel = (rs.find(r => r.can) || rs[0]).id;
    rows = rs.map(r => {
      const d = ITEMS[r.out.id];
      const status = r.locked ? h('span', { class: 'cr-st lock' }, iconImg('lock', 1)) : r.can ? h('span', { class: 'cr-st ok', title: t('cui.can') }, iconImg('check', 1)) : h('span', { class: 'cr-st miss', title: t('cui.cannot') }, iconImg('cross', 1));
      const ins = h('span', { class: 'cr-ins' }, r.in.map(x => h('span', { class: 'cr-in' + (x.have >= x.q ? '' : ' miss'), title: itemName(x.id) }, itemIcon(x.id, 1.5), h('small', { text: x.have + '/' + x.q }))));
      const b = h('button', { class: 'shop-row craft-row r-' + (d?.rarity || 'common') + (r.locked ? ' out locked' : '') + (st.sel === r.id ? ' sel' : ''), type: 'button', role: 'option', 'aria-selected': String(st.sel === r.id), 'data-id': r.id, onclick: () => select(r.id) },
        h('span', { class: 'sr-ico' }, itemIcon(r.out.id, 3), r.out.q > 1 ? h('span', { class: 'iq', text: '×' + r.out.q }) : null),
        h('span', { class: 'sr-txt' }, h('b', { text: itemName(r.out.id) }), r.locked ? h('small', { class: 'muted', text: lockText(r) }) : ins),
        h('span', { class: 'cr-side' }, status, r.time ? h('small', { class: 'muted cr-time' }, iconImg('clock', 1), fmtMinutes(r.time)) : null));
      tooltip(b, () => itemTip(r.out.id));
      return b;
    });
    list.replaceChildren(...rows);
  }
  function lockText(r) {
    if (r.need) return t('cui.locked', { name: upgradeName(r.need.fac, r.need.level) });
    const req = RECIPES[r.id]?.req; if (req?.visited) return t('cui.req_visit', { zone: req.visited });
    return t('cui.cannot');
  }
  function select(id) {
    click(); if (st.sel !== id) step = null; st.sel = id;
    for (const r of rows) { const on = r.dataset.id === id; r.classList.toggle('sel', on); r.setAttribute('aria-selected', String(on)); }
    renderDetail(); if (isCompact()) openSheet();
  }
  let step = null;
  function renderDetail(host = detail) {
    const r = recipes().find(x => x.id === st.sel);
    if (!r) { host.replaceChildren(emptyState('gear', t('cui.pick'))); return; }
    const d = ITEMS[r.out.id]; const Cr = C(); const R = RECIPES[r.id];
    const maxQ = R.once ? 1 : Math.max(1, Math.min(99, Cr.maxCraftable ? Cr.maxCraftable(r.id) : 1));
    const out = [h('div', { class: 'inv-hero r-' + d.rarity }, h('div', { class: 'hero-ped' }, itemIcon(r.out.id, 5), r.out.q > 1 ? h('span', { class: 'hero-q', text: '×' + r.out.q }) : null),
      h('div', { class: 'hero-txt' }, h('h3', { text: itemName(r.out.id) }), h('div', { class: 'hero-tags' }, rarityBadge(d.rarity), h('span', { class: 'chip', text: R.once ? t('cui.once') : catLabel(d.cat) })))),
      isF ? null : h('p', { class: 'inv-desc', text: itemDesc(r.out.id) })].filter(Boolean);
    if (r.locked) {
      out.push(h('div', { class: 'craft-lock' }, iconImg('lock', 2), h('span', { text: lockText(r) })));
      if (r.need && FACILITIES[r.need.fac]) out.push(h('button', { class: 'btn ghost block', type: 'button', onclick: () => { click(); G.ui.open('upgrade', { keys: [r.need.fac], title: upgradeName(r.need.fac) }); } }, glyphImg('upgrade', 2), h('span', { text: t('cui.upgrade') + ': ' + upgradeName(r.need.fac, r.need.level) })));
      host.replaceChildren(...out); return;
    }
    const costBox = h('div', { class: 'craft-cost' });
    const timeRow = h('div', { class: 'craft-time' });
    const reason = h('p', { class: 'shop-reason', role: 'status' });
    const verb = isF ? t('cui.smelt') : station === 'kitchen' ? t('cui.cook') : t('cui.make');
    const act = h('button', { class: 'btn primary block shop-act', type: 'button', onclick: () => { click(); make(r.id, step.value, act); } });
    step = stepper({ value: Math.min(Math.max(1, step?.value || 1), maxQ), min: 1, max: maxQ, onChange: () => upd() });
    const upd = () => {
      const q = step.value; const req = {}; for (const x of r.in) req[x.id] = x.q * q;
      costBox.replaceChildren(h('h4', { text: t('cui.needs') }), costList(req, { compact: true }));
      if (isF) timeRow.replaceChildren(iconImg('clock', 1), h('span', { text: fmtMinutes(r.time) + ' ' + t('cui.per_unit') }), h('b', { text: t('cui.total_time', { t: fmtMinutes(r.time * q) }) }));
      const chk = Cr.canCraft(r.id, q);
      const why = chk.ok ? '' : chk.reason === 'missing' ? t('cui.cannot') : chk.reason === 'slots' ? t('cui.full_slots') : chk.reason === 'space' ? t('inv.full') : t('craft.err.' + chk.reason);
      act.disabled = !chk.ok; reason.textContent = why; reason.hidden = !why;
      act.replaceChildren(isF ? glyphImg('flame', 2) : station === 'kitchen' ? iconImg('food', 2) : glyphImg('hammer', 2), h('span', { text: verb + ' ' + q + '×' }));
      if (r.out.q * q > q) act.append(h('small', { text: '→ ' + r.out.q * q }));
    };
    upd();
    out.push(costBox, h('div', { class: 'shop-buybox' }, R.once ? null : h('div', { class: 'shop-qrow' }, h('span', { class: 'muted', text: t('ui.quantity') }), step), isF ? timeRow : null, reason, act));
    host.replaceChildren(...out.filter(Boolean));
  }
  function openSheet() {
    const body = h('div', { class: 'inv-detail sheet-detail' }); renderDetail(body);
    const x = h('button', { class: 'btn ghost icon small sheet-x', type: 'button', 'aria-label': t('btn.close'), onclick: () => { click(); closeSheet(root); } }, iconImg('cross', 2));
    sheet(root, { body: h('div', { class: 'sheet-detail-wrap' }, x, body), cls: 'inv-sheet parch', actions: [] });
    root._sheet.wrap.classList.add('bottom'); root._sheetBody = body;
  }

  // ---------- actions ----------
  function make(id, q, btn) {
    const Cr = C(); const tx = G.systems?.economy?.token?.();
    const n = Cr.craft(id, q, { tx });
    if (!n) { G.audio?.sfx?.('ui_error'); itemToast(t('craft.err.' + (Cr.lastError || 'unknown')), RECIPES[id]?.out[0], { kind: 'warn' }); pulse(btn, 'shake'); renderAll(); return; }
    if (isF) itemToast(t('cui.started', { n, item: itemName(RECIPES[id].out[0]) }), RECIPES[id].out[0], { ms: 1800 });
    step = null; closeSheet(root); renderAll(true);
    if (isF) { const cards = jobsRow.querySelectorAll('.job:not(.empty):not(.locked)'); pulse(cards[cards.length - 1], 'pop'); }
  }
  function collect(i) {
    const Cr = C(); const got = Cr.collect(i);
    if (got.length) {
      G.audio?.sfx?.('pickup_rare');
      itemToast(t('cui.collected', { list: got.map(g => g.q + '× ' + itemName(g.id)).join(', ') }), got[0].id, { kind: 'good', ms: 2200 });
    }
    if (Cr.lastError === 'space') { G.audio?.sfx?.('ui_error'); itemToast(t('inv.full'), null, { kind: 'warn', glyph: 'bag' }); }
    renderAll(true);
  }
  async function cancel(i) {
    const Cr = C(); const j = Cr.furnaceJobs()[i]; if (!j) return;
    const ok = await confirm({ title: t('cui.cancel_title'), body: t('cui.cancel_body', { n: j.q - j.done }), okLabel: t('cui.cancel'), danger: true });
    if (!ok) return;
    if (!Cr.cancel(i)) { G.audio?.sfx?.('ui_error'); itemToast(t('craft.err.' + (Cr.lastError || 'unknown')), null, { kind: 'warn' }); }
    else G.audio?.sfx?.('ui_close');
    renderAll(true);
  }

  function renderAll(force) {
    renderJobs(force); renderList(); renderDetail();
    if (root._sheet && root._sheetBody?.isConnected) renderDetail(root._sheetBody);
  }
  let raf = 0; const queue = () => { if (raf) return; raf = requestAnimationFrame(() => { raf = 0; if (root.isConnected) renderAll(); }); };
  root._unsub = subscribe({ 'inventory:changed': queue, 'item:gained': queue, 'item:lost': queue, 'upgrade:done': () => { jobSig = ''; queue(); } });
  let acc = 0; root._tick = dt => { if (!isF) return; acc += dt; if (acc < 0.25) return; acc = 0; renderJobs(false); };
  root._stepper = () => step;
  renderAll(true);
  return root;
}

registerScreen({
  id: 'crafting', pause: true, modal: true, build,
  onOpen(el) { if (el.querySelector('.craft-furnace')) G.audio?.sfx?.('furnace', { vol: 0.5 }); const f = el.querySelector('.craft-row.sel') || el.querySelector('.craft-row'); if (f && G.input?.lastDevice !== 'touch') requestAnimationFrame(() => f.isConnected && f.focus({ preventScroll: true })); },
  onClose(el) { el._unsub && el._unsub(); },
  onBack(el) { return closeSheet(el); },
  onKey(e, el) {
    if (el._sheet) return navKeys(e, el);
    const s = el._stepper?.();
    if (s && s.isConnected && (e.code === 'Equal' || e.code === 'NumpadAdd' || e.code === 'Minus' || e.code === 'NumpadSubtract')) {
      const b = s.querySelectorAll('button')[e.code === 'Equal' || e.code === 'NumpadAdd' ? 1 : 0]; if (b && !b.disabled) b.click(); return true;
    }
    return navKeys(e, el);
  },
  update(dt, el) { el._tick && el._tick(dt); },
});
