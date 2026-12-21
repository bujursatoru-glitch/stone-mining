// Upgrade (Edda's forge, house, lift, furnace...): tool & facility cards, old -> new stats with arrows,
// cost list with have/need (missing in red), confirm, anvil strike animation + sfx, max-level state.
// Owner: UI screens A.   params: { keys?: [key], title?, shopId? }
import { registerScreen } from '../ui.js';
import { G } from '../../G.js';
import { t, num } from '../../i18n/i18n.js';
import { TOOLS, FACILITIES } from '../../data/tools.js';
import { RECIPES } from '../../data/recipes.js';
import {
  h, tabs, confirm, costList, emptyState, screenFrame, subscribe, pulse, navKeys, closeSheet, glyphImg, iconImg, upgradeIcon,
  upgradeLevel, upgradeMax, upgradeName, statRows, itemToast, isCompact, sheet, itemIcon, itemName,
} from '../components.js';

const click = () => G.audio?.sfx?.('ui_click');
const U = () => G.systems?.upgrades;
const isTool = k => !!TOOLS[k];
const defOf = k => TOOLS[k] || FACILITIES[k] || null;
const reduce = () => document.documentElement.classList.contains('reduce-motion') || !!G.settings?.reduceMotion;

function check(key) {
  const u = U();
  if (u?.canUpgrade) return u.canUpgrade(key);
  const d = defOf(key); const lv = upgradeLevel(key); const nx = d?.levels[lv + 1];
  if (!nx) return { ok: false, maxed: true, coins: 0, coinsMissing: 0, missing: [], items: [] };
  const coins = nx.cost?.coins || 0; const items = Object.entries(nx.cost?.items || {}).map(([id, q]) => ({ id, q, have: G.inventory?.count?.(id) || 0 }));
  return { ok: false, maxed: false, coins, coinsMissing: Math.max(0, coins - (G.state?.coins | 0)), missing: items.filter(x => x.have < x.q), items, unavailable: true };
}
// Extra effect lines for facilities (what the next level unlocks).
function effectLines(key, lvl) {
  const out = [];
  if (key === 'lift' || key === 'home') { const s = t('forge.' + key + '.' + lvl); if (s !== 'forge.' + key + '.' + lvl) out.push(h('li', {}, glyphImg('upgrade', 1), h('span', { text: s }))); }
  if (key === 'furnace' || key === 'workshop') {
    const rs = Object.values(RECIPES).filter(r => r.fac && r.fac[0] === key && r.fac[1] === lvl);
    if (rs.length) out.push(h('li', { class: 'unl' }, h('b', { text: t('forge.unlocks') }), h('span', { class: 'unl-items' }, rs.map(r => h('span', { class: 'ilabel', title: itemName(r.out[0]) }, itemIcon(r.out[0], 1.5), h('span', { text: itemName(r.out[0]) }))))));
  }
  return out;
}

function build(params = {}) {
  const all = params.keys && params.keys.length ? params.keys.filter(defOf) : [...Object.keys(TOOLS), ...Object.keys(FACILITIES)];
  const groups = { tools: all.filter(isTool), facilities: all.filter(k => !isTool(k)) };
  const st = { group: groups.tools.length ? 'tools' : 'facilities', key: null, busy: false };
  const c = screenFrame({ title: params.title || t('forge.title'), icon: 'hammer', cls: 'forge-panel' });
  const root = c.root; c.body.classList.remove('scroll');
  c.head.querySelector('img.ico')?.replaceWith(glyphImg('anvil', 2));
  const coinNum = h('b', { text: num(G.state?.coins || 0) });
  c.head.insertBefore(h('div', { class: 'inv-head-info' }, h('span', { class: 'chip' }, iconImg('coin', 1), coinNum)), c.closeBtn);

  const both = groups.tools.length && groups.facilities.length;
  const tabEl = both ? tabs([{ id: 'tools', label: t('forge.tools'), icon: 'pickaxe' }, { id: 'facilities', label: t('forge.facilities'), icon: 'home' }], id => { st.group = id; st.key = null; renderAll(); }, { value: st.group }) : null;
  const list = h('div', { class: 'forge-list scroll' });
  const detail = h('div', { class: 'forge-detail' });
  const left = h('div', { class: 'forge-left' }, tabEl, list);
  c.body.append(h('div', { class: 'forge-main' }, left, detail));
  if (!U()?.upgrade) detail.append(h('p', { class: 'shop-reason', text: t('forge.unavailable') }));

  let cards = [];
  function renderList() {
    const keys = groups[st.group]; if (!st.key || !keys.includes(st.key)) st.key = keys.find(k => check(k).ok) || keys[0];
    cards = keys.map(k => {
      const lv = upgradeLevel(k), mx = upgradeMax(k), ch = check(k);
      const status = ch.maxed ? h('span', { class: 'fstat max' }, iconImg('star', 1), t('forge.max')) : ch.ok ? h('span', { class: 'fstat ok' }, iconImg('check', 1), t('forge.ready')) : h('span', { class: 'fstat miss', text: t('forge.missing') });
      const b = h('button', { class: 'tool-card forge-card' + (st.key === k ? ' sel' : '') + (ch.ok ? ' ready' : '') + (ch.maxed ? ' maxed' : ''), type: 'button', 'aria-pressed': String(st.key === k), 'data-k': k,
        onclick: () => { click(); st.key = k; for (const x of cards) { const on = x.dataset.k === k; x.classList.toggle('sel', on); x.setAttribute('aria-pressed', String(on)); } renderDetail(); if (isCompact()) openSheet(); } },
        h('span', { class: 'tc-ico' }, upgradeIcon(k, lv, 3)),
        h('span', { class: 'tc-txt' }, h('b', { text: upgradeName(k, lv) }), h('small', { class: 'muted', text: t('tool.' + k) + ' · ' + t('inv.tool_lv', { n: lv + 1, max: mx + 1 }) })),
        status,
        h('span', { class: 'tc-pips', 'aria-hidden': 'true' }, Array.from({ length: mx + 1 }, (_, n) => h('i', { class: n <= lv ? 'on' : '' }))));
      return b;
    });
    list.replaceChildren(...cards);
  }
  function renderDetail(host = detail) {
    const k = st.key; if (!k) { host.replaceChildren(emptyState('hammer', t('cui.pick'))); return; }
    const lv = upgradeLevel(k), mx = upgradeMax(k), ch = check(k); const d = defOf(k);
    const stage = h('div', { class: 'forge-stage' + (ch.maxed ? ' maxed' : '') });
    if (ch.maxed) {
      stage.append(h('div', { class: 'fs-item cur big' }, upgradeIcon(k, lv, 5), h('span', { class: 'fs-ribbon', text: t('forge.max') })));
    } else {
      stage.append(h('div', { class: 'fs-item cur' }, upgradeIcon(k, lv, 4), h('small', { text: t('ui.lv', { n: lv + 1 }) })),
        h('div', { class: 'fs-arrow', 'aria-hidden': 'true' }, glyphImg('arrow_right', 3)),
        h('div', { class: 'fs-item nxt' }, upgradeIcon(k, lv + 1, 5), h('small', { text: t('ui.lv', { n: lv + 2 }) })));
    }
    stage.append(h('div', { class: 'fs-anvil', 'aria-hidden': 'true' }, glyphImg('anvil', 4)), h('div', { class: 'fs-work', 'aria-hidden': 'true' }, upgradeIcon(k, lv, 3)), h('div', { class: 'fs-hammer', 'aria-hidden': 'true' }, glyphImg('hammer', 4)), h('div', { class: 'fs-sparks', 'aria-hidden': 'true' }, Array.from({ length: 10 }, (_, i) => h('i', { style: { '--a': (i * 36 + 8) + 'deg', '--d': (26 + (i * 7) % 22) + 'px' } }))));
    const title = h('div', { class: 'fd-title', title: t('tool.d.' + k) }, h('h3', { text: ch.maxed ? upgradeName(k, lv) : upgradeName(k, lv + 1) }), ch.maxed ? null : h('small', { class: 'muted' }, upgradeName(k, lv), ' → ', h('b', { text: upgradeName(k, lv + 1) })));
    const body = h('div', { class: 'fd-body scroll' });
    if (ch.maxed) body.append(h('p', { class: 'fd-desc', text: t('tool.d.' + k) }));
    const rows = statRows(k, lv); if (rows.length) body.append(h('h4', { text: ch.maxed ? t('inv.tool_stats') : t('forge.stats') }), h('div', { class: 'stat-list' }, rows));
    if (!ch.maxed) {
      const fx = effectLines(k, lv + 1); if (fx.length) body.append(h('ul', { class: 'fd-fx' }, fx));
      body.append(h('h4', { text: t('forge.cost') }), costList(d.levels[lv + 1].cost?.items || {}, { coins: d.levels[lv + 1].cost?.coins || 0 }));
    } else body.append(h('p', { class: 'fd-max' }, iconImg('star', 2), h('span', { text: t('forge.maxed') })));
    const foot = h('div', { class: 'fd-foot' });
    if (!ch.maxed) {
      const why = ch.unavailable ? t('forge.unavailable') : ch.coinsMissing ? t('forge.need_coins', { n: num(ch.coinsMissing) }) : ch.missing?.length ? t('forge.need_items') : '';
      const btn = h('button', { class: 'btn primary block fd-btn' + (ch.ok ? ' ready' : ''), type: 'button', disabled: !ch.ok || st.busy, onclick: () => { click(); doUpgrade(k, stage, btn); } }, glyphImg('hammer', 2), h('span', { text: t('forge.upgrade') }));
      if (why) foot.append(h('p', { class: 'shop-reason fd-why', text: why })); foot.append(btn);
    }
    host.replaceChildren(stage, title, body, foot);
    host.classList.toggle('maxed', !!ch.maxed);
  }
  function openSheet() {
    const body = h('div', { class: 'forge-detail in-sheet' }); renderDetail(body);
    const x = h('button', { class: 'btn ghost icon small sheet-x', type: 'button', 'aria-label': t('btn.close'), onclick: () => { click(); closeSheet(root); } }, iconImg('cross', 2));
    sheet(root, { body: h('div', { class: 'sheet-detail-wrap' }, x, body), cls: 'forge-sheet', actions: [] });
    root._sheet.wrap.classList.add('bottom'); root._sheetBody = body;
  }
  async function doUpgrade(k, stage, btn) {
    const u = U(); if (!u?.upgrade || st.busy) return;
    const lv = upgradeLevel(k); const d = defOf(k); const cost = d.levels[lv + 1].cost || {};
    const ok = await confirm({ title: t('forge.confirm_title', { name: upgradeName(k, lv + 1) }),
      body: h('div', { class: 'fd-confirm' }, h('p', { text: t('forge.confirm_body') }), costList(cost.items || {}, { coins: cost.coins || 0, compact: true })), okLabel: t('forge.upgrade') });
    if (!ok) return;
    const tx = G.systems?.economy?.token?.();
    st.busy = true; btn.disabled = true;
    const strikes = reduce() ? 0 : 3;
    stage.classList.add('forging');
    for (let i = 0; i < strikes; i++) {
      await new Promise(r => setTimeout(r, 230));
      if (!root.isConnected) break;
      G.audio?.sfx?.('pick_metal', { pitch: 0.9 + i * 0.08, vol: 0.7 });
      stage.classList.remove('strike'); void stage.offsetWidth; stage.classList.add('strike');
      if (G.settings?.vibration && navigator.vibrate) try { navigator.vibrate(18); } catch (_) { /* ignore */ }
    }
    await new Promise(r => setTimeout(r, strikes ? 200 : 0));
    const done = u.upgrade(k, { tx });
    stage.classList.remove('forging', 'strike'); st.busy = false;
    if (!done) { G.audio?.sfx?.('ui_error'); itemToast(t('upg.err.' + (u.lastError || 'unknown')), null, { kind: 'warn', glyph: 'anvil' }); renderAll(); return; }
    renderAll();
    const host = root._sheet && root._sheetBody?.isConnected ? root._sheetBody : detail;
    const ns = host.querySelector('.forge-stage'); if (ns) { ns.classList.add('levelup'); setTimeout(() => ns.classList.remove('levelup'), 900); }
    const card = cards.find(x => x.dataset.k === k); if (card) pulse(card, 'pop');
  }
  function renderAll() {
    coinNum.textContent = num(G.state?.coins || 0);
    renderList(); renderDetail();
    if (root._sheet && root._sheetBody?.isConnected) renderDetail(root._sheetBody);
  }
  let raf = 0; const queue = () => { if (raf || st.busy) return; raf = requestAnimationFrame(() => { raf = 0; if (root.isConnected) renderAll(); }); };
  root._unsub = subscribe({ 'coins:changed': queue, 'inventory:changed': queue, 'item:gained': queue, 'item:lost': queue });
  root._cycle = () => { if (!tabEl) return; const n = st.group === 'tools' ? 'facilities' : 'tools'; tabEl.set(n); G.audio?.sfx?.('ui_tab'); st.group = n; st.key = null; renderAll(); };
  root._busy = () => st.busy;
  renderAll();
  return root;
}

registerScreen({
  id: 'upgrade', pause: true, modal: true, build,
  onOpen(el) { const f = el.querySelector('.forge-card.sel') || el.querySelector('.forge-card'); if (f && G.input?.lastDevice !== 'touch') requestAnimationFrame(() => f.isConnected && f.focus({ preventScroll: true })); },
  onClose(el) { el._unsub && el._unsub(); },
  onBack(el) { if (el._busy?.()) return true; return closeSheet(el); },
  onKey(e, el) {
    if (el._sheet) return navKeys(e, el);
    if (e.code === 'BracketRight' || e.code === 'BracketLeft' || e.code === 'PageUp' || e.code === 'PageDown') { el._cycle(); return true; }
    return navKeys(e, el);
  },
  update(dt, el) { const inp = G.input; if (inp?.lastDevice === 'gamepad' && !el._sheet && (inp.pressed('nextSlot') || inp.pressed('prevSlot'))) el._cycle(); },
});
