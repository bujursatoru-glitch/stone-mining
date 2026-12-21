// Shop: buy / sell tabs, daily stock, weekly demand (this week vs base, next week preview),
// inline quantity stepper with totals, confirmation for rare+ sales and "sell all unkept",
// coin animation. The shipping bin opens it in sell-only mode. Owner: UI screens A.
// params: { shopId = 'general', mode: 'buy' | 'sell' }
import { registerScreen } from '../ui.js';
import { G } from '../../G.js';
import { t, tr, num } from '../../i18n/i18n.js';
import { ITEMS } from '../../data/items.js';
import { SHOPS } from '../../data/shops.js';
import {
  h, itemIcon, rarityBadge, rarityRank, itemName, itemDesc, priceTag, tooltip, itemTip, tabs, confirm, emptyState, screenFrame,
  subscribe, pulse, navKeys, closeSheet, glyphImg, iconImg, coinFly, catLabel, stepper, itemToast, isCompact, sheet,
} from '../components.js';

const click = () => G.audio?.sfx?.('ui_click');
const E = () => G.systems?.economy;
const RARE = 2;

function build(params = {}) {
  const shopId = SHOPS[params.shopId] ? params.shopId : 'general';
  const def = SHOPS[shopId]; const sellOnly = !!def.sellOnly;
  const st = { tab: sellOnly ? 'sell' : (params.mode === 'sell' ? 'sell' : 'buy'), sel: null, shownCoins: G.state?.coins | 0 };
  const c = screenFrame({ title: tr(def.name), icon: sellOnly ? 'coin' : 'bag', cls: 'shop-panel' + (sellOnly ? ' bin' : '') });
  const root = c.root; c.body.classList.remove('scroll');
  const coinNum = h('b', { text: num(st.shownCoins) });
  const coinsChip = h('span', { class: 'chip shop-coins' }, iconImg('coin', 1), coinNum);
  c.head.insertBefore(h('div', { class: 'inv-head-info' }, coinsChip), c.closeBtn);

  const e0 = E();
  if (!e0 || typeof e0.shop !== 'function') { c.body.append(emptyState('coin', t('ui.unavailable'))); return root; }

  const tabEl = sellOnly ? null : tabs([{ id: 'buy', label: t('shop.buy'), icon: 'bag' }, { id: 'sell', label: t('shop.sell'), icon: 'coin' }], id => { st.tab = id; st.sel = null; step = null; renderAll(true); }, { value: st.tab, cls: 'shop-tabs' });
  const market = h('div', { class: 'shop-market' });
  const top = h('div', { class: 'inv-top' }, tabEl || h('div', { class: 'shop-binlbl' }, glyphImg('sell', 2), h('span', { text: t('shop.sell') })), market);
  const list = h('div', { class: 'shop-list scroll', role: 'listbox' });
  const detail = h('div', { class: 'shop-detail panel parch scroll' });
  const sellAllBtn = h('button', { class: 'btn primary', type: 'button', onclick: () => { click(); sellAll(); } }, glyphImg('sell', 2), h('span', { text: t('shop.sell_all') }));
  const sellAllInfo = h('span', { class: 'muted shop-foot-info' });
  const foot = h('div', { class: 'shop-foot' }, sellAllInfo, sellAllBtn);
  const leftCol = h('div', { class: 'shop-left' }, list, foot);
  c.body.append(top, h('div', { class: 'inv-main shop-main' }, leftCol, detail));

  // ---------- data ----------
  function buyEntries() { try { return E().shop(shopId); } catch (_) { return []; } }
  function sellEntries() {
    const map = new Map();
    for (const s of G.state?.inv?.slots || []) {
      if (!s) continue; let m = map.get(s.id); if (!m) { m = { id: s.id, free: 0, kept: 0 }; map.set(s.id, m); }
      if (s.keep) m.kept += s.q; else m.free += s.q;
    }
    const e = E(); const out = [];
    for (const m of map.values()) { m.block = e.sellBlock ? e.sellBlock(m.id) : null; m.price = e.price(m.id); out.push(m); }
    out.sort((a, b) => (!!a.block - !!b.block) || (!a.free - !b.free) || b.price * b.free - a.price * a.free || a.id.localeCompare(b.id));
    return out;
  }

  // ---------- market banner ----------
  function renderMarket() {
    const e = E(); const day = G.state?.world?.day || 1; const nd = e.nextRefreshDay?.() ?? day + 7; const n = nd - day;
    market.replaceChildren(iconImg('clock', 1), h('span', { text: n <= 1 ? t('shop.refresh_1', { day: nd }) : t('shop.refresh', { day: nd, n }) }));
    market.title = t('shop.market');
  }
  function trend(id) {
    const e = E(); const d = e.demandInfo ? e.demandInfo(id) : { mult: 1, next: 1, trend: 'flat' };
    const pct = Math.round((d.mult - 1) * 100);
    const now = pct > 0 ? h('span', { class: 'trend up', title: t('shop.demand_up') }, glyphImg('trend_up', 1), '+' + pct + '%')
      : pct < 0 ? h('span', { class: 'trend down', title: t('shop.demand_down') }, glyphImg('trend_down', 1), pct + '%')
      : h('span', { class: 'trend flat', title: t('shop.demand_flat') }, '±0%');
    return { d, now };
  }

  // ---------- list ----------
  let rowEls = []; let step = null;
  function renderList() {
    rowEls = [];
    if (st.tab === 'buy') {
      const ents = buyEntries();
      if (!ents.length) { list.replaceChildren(emptyState('bag', t('shop.empty_buy'), t('shop.empty_buy_sub'))); st.sel = null; return; }
      if (!st.sel || !ents.some(x => x.id === st.sel)) st.sel = (ents.find(x => x.stock > 0) || ents[0]).id;
      list.replaceChildren(...ents.map(en => {
        const d = ITEMS[en.id]; const out = en.stock <= 0; const afford = (G.state.coins | 0) >= en.price;
        const r = h('button', { class: 'shop-row r-' + d.rarity + (out ? ' out' : '') + (st.sel === en.id ? ' sel' : ''), type: 'button', role: 'option', 'aria-selected': String(st.sel === en.id), 'data-id': en.id, onclick: () => select(en.id) },
          h('span', { class: 'sr-ico' }, itemIcon(en.id, 3)),
          h('span', { class: 'sr-txt' }, h('b', { text: itemName(en.id) }), h('small', { class: 'muted', text: out ? t('shop.sold_out') : en.stock === Infinity ? t('shop.unlimited') : t('shop.left', { n: en.stock }) })),
          h('span', { class: 'sr-price' + (afford ? '' : ' poor') }, priceTag(en.price)));
        tooltip(r, () => itemTip(en.id)); rowEls.push(r); return r;
      }));
    } else {
      const ents = sellEntries();
      if (!ents.length || ents.every(x => x.block || !x.free) && !ents.some(x => x.kept)) {
        list.replaceChildren(emptyState('coin', t('shop.nothing'), t('shop.nothing_sub'))); if (!ents.length) { st.sel = null; return; }
      }
      if (!st.sel || !ents.some(x => x.id === st.sel)) st.sel = ents[0].id;
      list.replaceChildren(...ents.map(en => {
        const d = ITEMS[en.id]; const { now } = trend(en.id);
        const r = h('button', { class: 'shop-row r-' + d.rarity + (en.block || !en.free ? ' out' : '') + (st.sel === en.id ? ' sel' : ''), type: 'button', role: 'option', 'aria-selected': String(st.sel === en.id), 'data-id': en.id, onclick: () => select(en.id) },
          h('span', { class: 'sr-ico' }, itemIcon(en.id, 3), en.free > 1 ? h('span', { class: 'iq', text: en.free > 999 ? '999+' : String(en.free) }) : null),
          h('span', { class: 'sr-txt' }, h('b', { text: itemName(en.id) }),
            h('small', { class: 'muted' }, en.block === 'protected' ? t('shop.protected') : t('shop.in_bag', { n: en.free }), en.kept ? h('span', { class: 'sr-kept', title: t('shop.kept_count', { n: en.kept }) }, glyphImg('keep', 1), String(en.kept)) : null)),
          h('span', { class: 'sr-price' }, en.price > 0 ? priceTag(en.price) : h('span', { class: 'muted', text: '—' }), en.price > 0 ? now : null));
        tooltip(r, () => itemTip(en.id, { q: en.free + en.kept, price: en.price })); rowEls.push(r); return r;
      }));
    }
  }
  function select(id) {
    click(); if (st.sel !== id) step = null; st.sel = id;
    for (const r of rowEls) { const on = r.dataset.id === id; r.classList.toggle('sel', on); r.setAttribute('aria-selected', String(on)); }
    renderDetail();
    if (isCompact()) openSheet();
  }

  // ---------- detail ----------
  function renderDetail(host = detail) {
    const id = st.sel;
    if (!id || !ITEMS[id]) { host.replaceChildren(emptyState(st.tab === 'buy' ? 'bag' : 'coin', t('shop.pick'))); return; }
    const d = ITEMS[id]; const e = E();
    const out = [h('div', { class: 'inv-hero r-' + d.rarity }, h('div', { class: 'hero-ped' }, itemIcon(id, 5)),
      h('div', { class: 'hero-txt' }, h('h3', { text: itemName(id) }), h('div', { class: 'hero-tags' }, rarityBadge(d.rarity), h('span', { class: 'chip', text: catLabel(d.cat) })))),
      h('p', { class: 'inv-desc', text: itemDesc(id) })];
    const kv = h('div', { class: 'kv' });
    const total = h('div', { class: 'shop-total' });
    const reason = h('p', { class: 'shop-reason', role: 'status' });
    let act;
    if (st.tab === 'buy') {
      const en = buyEntries().find(x => x.id === id);
      if (!en) { host.replaceChildren(emptyState('bag', t('shop.pick'))); return; }
      const coins = G.state.coins | 0; const space = G.inventory?.space?.(id) ?? 0;
      const max = Math.max(0, Math.min(en.stock === Infinity ? 99 : en.stock, Math.floor(coins / Math.max(1, en.price)), space === Infinity ? 99 : space, 99));
      kv.append(h('span', { text: t('shop.price') }), priceTag(en.price),
        h('span', { text: t('shop.stock_today') }), h('b', { text: en.stock === Infinity ? '∞' : String(en.stock) }),
        h('span', { text: t('inv.compare_have') }), h('b', { text: num(G.inventory?.count?.(id) || 0) }));
      step = stepper({ value: Math.min(Math.max(1, step?.value || 1), Math.max(1, max)), min: 1, max: Math.max(1, max), onChange: () => upd() });
      act = h('button', { class: 'btn primary block shop-act', type: 'button', onclick: () => { click(); doBuy(id, step.value, act); } });
      const upd = () => {
        const q = step.value; total.replaceChildren(h('span', { class: 'muted', text: t('ui.total') }), priceTag(en.price * q));
        let why = '';
        if (en.stock <= 0) why = t('shop.sold_out'); else if (space <= 0) why = t('shop.bag_full'); else if (coins < en.price * q) why = t('shop.need_coins', { n: num(en.price * q - coins) });
        act.disabled = !!why; reason.textContent = why; reason.hidden = !why;
        act.replaceChildren(glyphImg('buy', 2), h('span', { text: t('shop.buy_btn', { n: q }) }));
      };
      upd();
    } else {
      const en = sellEntries().find(x => x.id === id);
      if (!en) { host.replaceChildren(emptyState('coin', t('shop.pick'))); return; }
      const { d: dm, now } = trend(id); const base = e.basePrice ? e.basePrice(id) : d.price; const next = e.nextPrice ? e.nextPrice(id) : base;
      const nextTrend = dm.trend === 'up' ? h('span', { class: 'trend up' }, glyphImg('trend_up', 1)) : dm.trend === 'down' ? h('span', { class: 'trend down' }, glyphImg('trend_down', 1)) : h('span', { class: 'trend flat', text: '=' });
      if (en.price > 0) {
        kv.append(h('span', { text: t('shop.this_week') }), h('span', { class: 'kv-v' }, priceTag(en.price), now),
          h('span', { text: t('shop.base') }), priceTag(base),
          h('span', { text: t('shop.next_week') }), h('span', { class: 'kv-v' }, priceTag(next), nextTrend),
          h('span', { text: t('shop.have') }), h('b', { text: num(en.free) }));
      }
      out.push(kv);
      if (en.kept) out.push(h('div', { class: 'chip ok inv-kept' }, glyphImg('keep', 1), h('span', { text: t('shop.kept_count', { n: en.kept }) }),
        h('button', { class: 'btn ghost small', type: 'button', onclick: () => { click(); unkeep(id); } }, t('shop.unkeep'))));
      if (en.block === 'protected' || en.price <= 0) { out.push(h('p', { class: 'shop-reason', text: t('shop.protected') })); host.replaceChildren(...out); return; }
      step = stepper({ value: Math.min(Math.max(1, step?.value || en.free), Math.max(1, en.free)), min: 1, max: Math.max(1, en.free), onChange: () => upd() });
      act = h('button', { class: 'btn primary block shop-act', type: 'button', onclick: () => { click(); doSell(id, step.value, act); } });
      const upd = () => {
        const q = step.value; total.replaceChildren(h('span', { class: 'muted', text: t('ui.total') }), priceTag(en.price * q));
        const why = en.free <= 0 ? t('shop.kept') : ''; act.disabled = !!why; reason.textContent = why; reason.hidden = !why;
        act.replaceChildren(glyphImg('sell', 2), h('span', { text: t('shop.sell_btn', { n: q }) }));
      };
      upd();
      host.replaceChildren(...out, h('div', { class: 'shop-buybox' }, h('div', { class: 'shop-qrow' }, h('span', { class: 'muted', text: t('ui.quantity') }), step), total, reason, act));
      return;
    }
    out.push(kv, h('div', { class: 'shop-buybox' }, h('div', { class: 'shop-qrow' }, h('span', { class: 'muted', text: t('ui.quantity') }), step), total, reason, act));
    host.replaceChildren(...out);
  }
  function openSheet() {
    const body = h('div', { class: 'inv-detail sheet-detail shop-sheet-body' }); renderDetail(body);
    const x = h('button', { class: 'btn ghost icon small sheet-x', type: 'button', 'aria-label': t('btn.close'), onclick: () => { click(); closeSheet(root); } }, iconImg('cross', 2));
    sheet(root, { body: h('div', { class: 'sheet-detail-wrap' }, x, body), cls: 'inv-sheet parch', actions: [] });
    root._sheet.wrap.classList.add('bottom'); root._sheetBody = body;
  }

  // ---------- actions ----------
  function doBuy(id, q, btn) {
    const e = E(); const ok = e.buy(shopId, id, q, { tx: e.token?.() });
    if (!ok) { G.audio?.sfx?.('ui_error'); itemToast(e.errorText?.() || t('ui.unavailable'), id, { kind: 'warn' }); pulse(btn, 'shake'); renderAll(); return; }
    itemToast(t('shop.bought', { n: q, item: itemName(id) }), id, { kind: 'good', ms: 1800 });
    pulse(btn, 'pulse'); closeSheet(root); renderAll();
  }
  async function doSell(id, q, btn) {
    const e = E(); const unit = e.price(id);
    if (rarityRank(ITEMS[id].rarity) >= RARE) {
      const ok = await confirm({ title: t('inv.sell_title', { item: itemName(id) }), body: t('inv.sell_rare', { rarity: t('rarity.' + ITEMS[id].rarity), n: q, coins: num(unit * q) }), okLabel: t('shop.sell_btn', { n: q }), danger: true });
      if (!ok) return;
    }
    const coins = e.sellItem(id, q, { tx: e.token?.() });
    if (coins > 0) { coinFly(btn, coins); G.audio?.sfx?.('coin'); itemToast(t('shop.sold', { coins: num(coins), n: q, item: itemName(id) }), id, { kind: 'good', ms: 1800 }); closeSheet(root); }
    else { G.audio?.sfx?.('ui_error'); itemToast(e.errorText?.() || t('ui.unavailable'), id, { kind: 'warn' }); }
    renderAll();
  }
  function unkeep(id) {
    const sl = G.state.inv.slots; sl.forEach((s, i) => { if (s && s.id === id && s.keep) G.inventory.toggleKeep(i); });
    G.audio?.sfx?.('ui_tab'); itemToast(t('inv.kept_off'), id, { ms: 1400 }); renderAll();
  }
  async function sellAll() {
    const e = E(); if (!e.previewSellAll) return;
    const pv = e.previewSellAll();
    if (!pv.items.length) { G.audio?.sfx?.('ui_error'); itemToast(t('shop.nothing'), null, { glyph: 'coin' }); return; }
    const shown = pv.items.slice(0, 8);
    const body = h('div', { class: 'sellall' },
      h('p', { text: t('shop.sell_all_body') }),
      h('ul', { class: 'sellall-list' }, shown.map(x => h('li', { class: 'r-' + ITEMS[x.id].rarity }, itemIcon(x.id, 2), h('span', { text: itemName(x.id) }), h('small', { class: 'muted', text: '×' + x.q }), priceTag(x.coins))),
        pv.items.length > shown.length ? h('li', { class: 'muted' }, t('inv.and_more', { n: pv.items.length - shown.length })) : null),
      pv.rare ? h('p', { class: 'warn-box' }, glyphImg('keep', 1), t('shop.rare_warn')) : null,
      h('div', { class: 'qp-total' }, h('span', { class: 'muted', text: t('ui.total') }), priceTag(pv.coins)));
    const tok = e.token?.();
    const ok = await confirm({ title: t('shop.sell_all_title'), body, okLabel: t('shop.sell_all') + ' · ' + num(pv.coins), danger: pv.rare });
    if (!ok) return;
    const coins = e.sellAllUnkept({ tx: tok });
    if (coins > 0) { coinFly(sellAllBtn, coins); G.audio?.sfx?.('sell'); setTimeout(() => G.audio?.sfx?.('coin'), 120); itemToast(t('econ.sold_total', { coins: num(coins) }), null, { glyph: 'coin', kind: 'good' }); }
    else if (e.lastError) { G.audio?.sfx?.('ui_error'); itemToast(e.errorText?.(), null, { kind: 'warn' }); }
    renderAll();
  }

  // ---------- coins counter animation ----------
  let anim = 0;
  function tweenCoins() {
    const target = G.state?.coins | 0; const from = st.shownCoins; if (from === target) return;
    cancelAnimationFrame(anim); const t0 = performance.now(); const dur = 420;
    coinsChip.classList.toggle('up', target > from); coinsChip.classList.toggle('down', target < from); pulse(coinsChip, 'pulse');
    const stepf = now => { const k = Math.min(1, (now - t0) / dur); const v = Math.round(from + (target - from) * (1 - Math.pow(1 - k, 3))); coinNum.textContent = num(v); if (k < 1) anim = requestAnimationFrame(stepf); else { st.shownCoins = target; coinsChip.classList.remove('up', 'down'); } };
    st.shownCoins = target; anim = requestAnimationFrame(stepf);
  }

  function renderAll() {
    renderMarket(); renderList(); renderDetail();
    if (root._sheet && root._sheetBody?.isConnected) renderDetail(root._sheetBody);
    foot.hidden = st.tab !== 'sell';
    if (st.tab === 'sell') { const pv = E().previewSellAll?.() || { coins: 0, items: [] }; sellAllBtn.disabled = !pv.items.length; sellAllInfo.replaceChildren(pv.items.length ? h('span', {}, t('sleep.items_n', { n: pv.items.reduce((a, b) => a + b.q, 0) }), ' · ', priceTag(pv.coins)) : h('span', { text: t('shop.nothing_sub') })); }
  }
  let raf = 0; const queue = () => { if (raf) return; raf = requestAnimationFrame(() => { raf = 0; if (root.isConnected) renderAll(); }); };
  root._unsub = subscribe({ 'coins:changed': () => { if (root.isConnected) tweenCoins(); }, 'inventory:changed': queue, 'item:gained': queue, 'item:lost': queue });
  root._cycle = () => { if (!tabEl) return; const n = st.tab === 'buy' ? 'sell' : 'buy'; tabEl.set(n); G.audio?.sfx?.('ui_tab'); st.tab = n; st.sel = null; renderAll(); };
  root._stepper = () => step;
  renderAll();
  return root;
}

registerScreen({
  id: 'shop', pause: true, modal: true, build,
  onOpen(el) { const f = el.querySelector('.shop-row.sel') || el.querySelector('.shop-row') || el.querySelector('.ctab'); if (f && G.input?.lastDevice !== 'touch') requestAnimationFrame(() => f.isConnected && f.focus({ preventScroll: true })); },
  onClose(el) { el._unsub && el._unsub(); },
  onBack(el) { return closeSheet(el); },
  onKey(e, el) {
    if (el._sheet) return navKeys(e, el);
    if (e.code === 'BracketRight' || e.code === 'BracketLeft' || e.code === 'PageUp' || e.code === 'PageDown') { el._cycle(); return true; }
    const s = el._stepper?.();
    if (s && (e.code === 'Equal' || e.code === 'NumpadAdd' || e.code === 'Minus' || e.code === 'NumpadSubtract')) {
      const b = s.querySelectorAll('button')[e.code === 'Equal' || e.code === 'NumpadAdd' ? 1 : 0]; if (b && !b.disabled) b.click(); return true;
    }
    return navKeys(e, el);
  },
  update(dt, el) { const inp = G.input; if (inp?.lastDevice === 'gamepad' && !el._sheet && (inp.pressed('nextSlot') || inp.pressed('prevSlot'))) el._cycle(); },
});
