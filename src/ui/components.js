// Shared UI components for the game screens (owner: UI screens A). Other screens may import them.
// Contract (docs/CONTRACTS.md §14):
//   itemIcon(id, scale=3) -> <img>          itemSlot(slot|null, {onClick, selected, showQty, index}) -> <button>
//   rarityBadge(rarity)                      tooltip(el, contentFn)
//   costList(req, {coins}) -> Element        tabs([{id,label,icon,count}], onChange, {value}) -> Element (.set(id))
//   confirm({title, body, okLabel, danger}) -> Promise<bool>
//   statRow(label, from, to, {fmt, lower})   qtyPicker(max, {title, id, unit, initial}) -> Promise<number|null>
// Extras: itemName, itemDesc, rarityLabel, rarityRank, RARITIES, priceTag, coinFly, emptyState, itemTip,
//         screenFrame (wood-framed screen chrome), subscribe (event listeners tied to a screen), navKeys.
// All builders are DOM-only and allocate only when called (never per frame).
import { G } from '../G.js';
import { t, tr, num } from '../i18n/i18n.js';
import { ITEMS } from '../data/items.js';
import { events } from '../core/events.js';
import { h } from './ui.js';
import { icon as shellIcon, itemIcon as shellItemIcon, iconImg } from './shell-icons.js';
import { chrome, navKeys, moveFocus, closeSheet, sheet } from './shell-kit.js';
import { rarityShapeURL, glyphImg, glyphURL, upgradeIcon, upgradeIconURL } from './screens/uia-art.js';
import { TOOLS, FACILITIES } from '../data/tools.js';
export { h, iconImg, navKeys, moveFocus, closeSheet, sheet, glyphImg, glyphURL, upgradeIcon, upgradeIconURL };

export const RARITIES = ['common', 'uncommon', 'rare', 'epic', 'legendary', 'mythic'];
export const rarityRank = r => Math.max(0, RARITIES.indexOf(r));
export const rarityLabel = r => t('rarity.' + (r || 'common'));
export const itemDef = id => ITEMS[id] || null;
export const itemName = id => (ITEMS[id] ? tr(ITEMS[id].name) : String(id || ''));
export const itemDesc = id => (ITEMS[id] ? tr(ITEMS[id].desc) : '');
const click = () => G.audio?.sfx?.('ui_click');

// ---- icons ------------------------------------------------------------------------------------
export function itemIconURL(id, scale = 3) { return shellItemIcon(id, scale, ITEMS[id]?.cat) || ''; }
export function itemIcon(id, scale = 3, cls = '') {
  const img = document.createElement('img');
  img.className = 'it-ico' + (cls ? ' ' + cls : ''); img.alt = ''; img.draggable = false;
  img.style.setProperty('--k', scale);
  const u = id ? itemIconURL(id, scale) : ''; if (u) img.src = u; else img.hidden = true;
  return img;
}
// Generic sprite icon (tools `t:pickaxe:2`, facilities `f:furnace:1`, ui names) with a fallback glyph.
export function spriteIcon(name, scale = 3, fallback = 'bag', cls = '') {
  const img = document.createElement('img');
  img.className = 'it-ico' + (cls ? ' ' + cls : ''); img.alt = ''; img.draggable = false;
  img.style.setProperty('--k', scale);
  const u = shellIcon(name, scale) || shellIcon(fallback, scale); if (u) img.src = u; else img.hidden = true;
  return img;
}

// ---- rarity -------------------------------------------------------------------------------------
// Colour + shape + text label (colour-blind safe).
export function rarityBadge(rarity = 'common', { short = false } = {}) {
  const r = RARITIES.includes(rarity) ? rarity : 'common';
  const u = rarityShapeURL(r, 2);
  return h('span', { class: 'rbadge r-' + r + (u ? ' has-ico' : ''), title: rarityLabel(r) },
    u ? h('img', { src: u, alt: '', class: 'rb-ico', draggable: 'false' }) : h('i', { class: 'rb-shape', 'aria-hidden': 'true' }),
    short ? null : h('span', { text: rarityLabel(r) }));
}

// ---- price / coins --------------------------------------------------------------------------------
export function priceTag(n, { cls = '', sign = '' } = {}) {
  return h('span', { class: 'price ' + cls }, iconImg('coin', 1, 'ico coin-ico'), h('b', { text: sign + num(n || 0) }));
}
// Coins flying from an element to the HUD coin counter (purely visual; respects reduced motion).
export function coinFly(fromEl, amount = 1) {
  if (!fromEl || !fromEl.getBoundingClientRect) return;
  if (document.documentElement.classList.contains('reduce-motion') || G.settings?.reduceMotion) return;
  const a = fromEl.getBoundingClientRect();
  const target = document.querySelector('.hud-coins img') || document.querySelector('.hud-coins');
  const b = target ? target.getBoundingClientRect() : { left: innerWidth - 80, top: 20, width: 0, height: 0 };
  const n = Math.max(1, Math.min(8, Math.ceil(Math.log2(Math.max(2, amount)))));
  const url = shellIcon('coin', 2); if (!url) return;
  for (let i = 0; i < n; i++) {
    const c = document.createElement('img'); c.src = url; c.className = 'coin-fly'; c.alt = '';
    const sx = a.left + a.width / 2 + (Math.random() - 0.5) * 30, sy = a.top + a.height / 2 + (Math.random() - 0.5) * 16;
    const ex = b.left + b.width / 2, ey = b.top + b.height / 2;
    c.style.left = sx + 'px'; c.style.top = sy + 'px';
    document.body.append(c);
    const mid = { x: (sx + ex) / 2 + (Math.random() - 0.5) * 80, y: Math.min(sy, ey) - 40 - Math.random() * 40 };
    const anim = c.animate([
      { transform: 'translate(-50%,-50%) scale(.6)', opacity: 0 },
      { transform: `translate(calc(-50% + ${mid.x - sx}px), calc(-50% + ${mid.y - sy}px)) scale(1.1)`, opacity: 1, offset: 0.45 },
      { transform: `translate(calc(-50% + ${ex - sx}px), calc(-50% + ${ey - sy}px)) scale(.7)`, opacity: 0.9 },
    ], { duration: 520 + i * 55, easing: 'cubic-bezier(.3,.7,.4,1)', delay: i * 35 });
    anim.onfinish = () => c.remove(); anim.oncancel = () => c.remove();
  }
}

// ---- item slot ------------------------------------------------------------------------------------
// A square inventory slot button. The element exposes .setSlot(slot, opts) to update in place.
export function itemSlot(slot, opts = {}) {
  const b = h('button', { class: 'islot', type: 'button' });
  if (opts.index != null) b.dataset.i = opts.index;
  const img = itemIcon(null, opts.scale || 3); const q = h('span', { class: 'iq' }); const lock = h('i', { class: 'ikeep', 'aria-hidden': 'true' });
  const shape = h('img', { class: 'ishape', alt: '', draggable: 'false', 'aria-hidden': 'true' });
  b.append(img, q, lock, shape);
  if (opts.hotkey != null) b.append(h('span', { class: 'ihot', text: String(opts.hotkey) }));
  b._id = undefined;
  b.setSlot = (s, o = {}) => {
    const id = s ? s.id : null; const def = id ? ITEMS[id] : null;
    if (b._id !== id) {
      b._id = id;
      if (id) { const u = itemIconURL(id, opts.scale || 3); if (u) { img.src = u; img.hidden = false; } else img.hidden = true; }
      else { img.hidden = true; img.removeAttribute('src'); }
      for (const r of RARITIES) b.classList.remove('r-' + r);
      if (def) { b.classList.add('r-' + def.rarity); const su = rarityShapeURL(def.rarity, 1); if (su) shape.src = su; }
    }
    b.classList.toggle('empty', !s);
    const showQty = (o.showQty ?? opts.showQty ?? true) && s && (s.q > 1 || o.forceQty);
    q.textContent = showQty ? (s.q > 999 ? '999+' : String(s.q)) : '';
    b.classList.toggle('kept', !!(s && s.keep));
    b.classList.toggle('sel', !!(o.selected ?? false));
    b.classList.toggle('dim', !!o.dim);
    b.setAttribute('aria-label', s ? `${itemName(id)}${s.q > 1 ? ' ×' + s.q : ''}${s.keep ? ' (' + t('ui.kept') + ')' : ''}` : t('ui.empty_slot'));
    if (o.selected != null) b.setAttribute('aria-pressed', String(!!o.selected));
  };
  b.setSlot(slot, { selected: opts.selected, showQty: opts.showQty, dim: opts.dim });
  if (opts.onClick) b.addEventListener('click', ev => opts.onClick(ev, b));
  return b;
}

// ---- tooltip (desktop hover) --------------------------------------------------------------------------
let tipEl = null, tipTimer = 0, tipOwner = null;
function tipHide() { clearTimeout(tipTimer); tipOwner = null; if (tipEl) tipEl.classList.remove('on'); }
function tipPlace(el) {
  if (!tipEl) return;
  const r = el.getBoundingClientRect(); const tw = tipEl.offsetWidth, th = tipEl.offsetHeight;
  let x = r.right + 10, y = r.top;
  if (x + tw > innerWidth - 8) x = r.left - tw - 10;
  if (x < 8) { x = Math.max(8, Math.min(innerWidth - tw - 8, r.left + r.width / 2 - tw / 2)); y = r.bottom + 8; }
  if (y + th > innerHeight - 8) y = Math.max(8, innerHeight - th - 8);
  tipEl.style.transform = `translate(${Math.round(x)}px, ${Math.round(y)}px)`;
}
// Shows contentFn() (string | Element | null) next to el on mouse hover (after a short delay).
export function tooltip(el, contentFn) {
  el.addEventListener('pointerenter', e => {
    if (e.pointerType && e.pointerType !== 'mouse') return;
    clearTimeout(tipTimer); tipOwner = el;
    tipTimer = setTimeout(() => {
      if (tipOwner !== el || !el.isConnected) return;
      const c = contentFn(); if (c == null || c === '') return;
      if (!tipEl) { tipEl = h('div', { class: 'sm-tip', role: 'tooltip' }); (document.getElementById('ui') || document.body).append(tipEl); }
      tipEl.replaceChildren(typeof c === 'string' ? h('span', { text: c }) : c);
      tipEl.classList.add('on'); tipPlace(el);
    }, 260);
  });
  el.addEventListener('pointerleave', tipHide);
  el.addEventListener('pointerdown', tipHide);
  return el;
}
export const hideTooltip = tipHide;
events.on('ui:close', tipHide); events.on('ui:open', tipHide);

// Standard item tooltip body.
export function itemTip(id, { q = 0, price = null, extra = null } = {}) {
  const d = ITEMS[id]; if (!d) return null;
  return h('div', { class: 'tip-item' },
    h('div', { class: 'tip-head' }, itemIcon(id, 2), h('div', {}, h('b', { class: 'r-' + d.rarity, text: itemName(id) + (q > 1 ? ' ×' + q : '') }), rarityBadge(d.rarity))),
    h('p', { text: itemDesc(id) }),
    price != null && price > 0 ? h('div', { class: 'tip-row' }, h('span', { class: 'muted', text: t('ui.value') }), priceTag(price)) : null,
    extra);
}

// ---- cost list --------------------------------------------------------------------------------------
// req: {id:q} | [[id,q]] | {coins, items:{id:q}}. opts.coins: coin cost. Missing rows are red with a cross icon.
export function costList(req, { coins = 0, have = null, compact = false } = {}) {
  let pairs = [];
  if (Array.isArray(req)) pairs = req;
  else if (req && typeof req === 'object') {
    if (req.items || 'coins' in req) { coins = coins || req.coins || 0; pairs = Object.entries(req.items || {}); }
    else pairs = Object.entries(req);
  }
  const count = have || (id => G.inventory?.count?.(id) ?? 0);
  const ul = h('ul', { class: 'cost-list' + (compact ? ' compact' : '') });
  let ok = true;
  if (coins > 0) {
    const cur = G.state?.coins | 0; const good = cur >= coins; ok = ok && good;
    ul.append(h('li', { class: 'cost ' + (good ? 'ok' : 'miss') },
      iconImg('coin', 2, 'ico'), h('span', { class: 'cn', text: t('hud.coins') }),
      h('span', { class: 'ch' }, h('b', { text: num(coins) }), compact ? null : h('small', { text: ' / ' + num(cur) })),
      iconImg(good ? 'check' : 'cross', 1, 'ico cst')));
  }
  for (const [id, q] of pairs) {
    const n = count(id); const good = n >= q; ok = ok && good;
    ul.append(h('li', { class: 'cost ' + (good ? 'ok' : 'miss'), title: itemName(id) },
      itemIcon(id, 2), h('span', { class: 'cn', text: itemName(id) }),
      h('span', { class: 'ch' }, h('b', { text: num(n) }), h('small', { text: ' / ' + num(q) })),
      iconImg(good ? 'check' : 'cross', 1, 'ico cst')));
  }
  ul.ok = ok; ul.dataset.ok = String(ok);
  return ul;
}

// ---- tabs ---------------------------------------------------------------------------------------------
// items: [{id, label, icon, count}] ; onChange(id). Returns element with .set(id) and .value
export function tabs(items, onChange, { value = null, cls = '', label = '' } = {}) {
  const el = h('div', { class: 'ctabs ' + cls, role: 'tablist', 'aria-label': label });
  const btns = items.map(it => {
    const b = h('button', { class: 'ctab', type: 'button', role: 'tab', 'data-id': it.id, 'aria-selected': 'false', title: it.title || it.label },
      it.icon ? (it.icon.includes(':') ? spriteIcon(it.icon, 2, 'bag', 'ico') : iconImg(it.icon, 2)) : null,
      h('span', { class: 'ctl', text: it.label }),
      'count' in it ? h('span', { class: 'ctc', text: String(it.count ?? ''), 'data-zero': it.count ? null : '' }) : null);
    b.addEventListener('click', () => { if (el.value === it.id) return; G.audio?.sfx?.('ui_tab'); set(it.id); onChange && onChange(it.id); });
    return b;
  });
  const set = id => { el.value = id; for (const b of btns) { const on = b.dataset.id === id; b.setAttribute('aria-selected', String(on)); b.tabIndex = 0; b.toggleAttribute('data-default', on); } };
  el.append(...btns); el.set = set; el.buttons = btns;
  el.setCount = (id, n) => { const b = btns.find(x => x.dataset.id === id); const c = b && b.querySelector('.ctc'); if (c) { c.textContent = String(n); c.toggleAttribute('data-zero', !n); } };
  set(value ?? items[0]?.id);
  return el;
}

// ---- confirm ------------------------------------------------------------------------------------------
export async function confirm({ title = '', body = '', okLabel = null, cancelLabel = null, danger = false } = {}) {
  if (!G.ui?.dialog) return false;
  const v = await G.ui.dialog({
    title, body,
    actions: [{ label: cancelLabel || t('btn.cancel'), value: false }, { label: okLabel || t('btn.confirm'), value: true, primary: !danger, danger }],
    dismiss: false,
  });
  return v === true;
}

// ---- stat comparison row ----------------------------------------------------------------------------------
// statRow('Kekuatan', 2, 3) → "Kekuatan  2 → 3" (green when better). `lower: true` means lower is better.
export function statRow(label, from, to, { fmt = v => String(v), lower = false, icon = null, glyph = null } = {}) {
  const same = to == null || to === from;
  const better = !same && (lower ? to < from : to > from);
  return h('div', { class: 'stat-row' + (same ? ' same' : better ? ' up' : ' down') },
    icon ? iconImg(icon, 1.5) : glyph ? glyphImg(glyph, 2, 'ico sg') : null,
    h('span', { class: 'sl', text: label }),
    h('span', { class: 'sv' }, h('span', { class: 'sf', text: fmt(from) }),
      same ? null : h('span', { class: 'sa', 'aria-hidden': 'true' }, iconImg('arrow_right', 1, 'ico')),
      same ? null : h('b', { class: 'st', text: fmt(to) })));
}

// ---- quantity picker --------------------------------------------------------------------------------------
// Resolves to the chosen amount (1..max) or null when cancelled.
export async function qtyPicker(max, { title = null, id = null, unit = 0, initial = 1, okLabel = null, min = 1, danger = false, note = null } = {}) {
  max = Math.max(0, Math.floor(max)); if (max < min) return null;
  if (!G.ui?.dialog) return null;
  let q = Math.max(min, Math.min(max, Math.floor(initial)));
  const out = h('output', { class: 'qp-n', text: String(q) });
  const total = unit ? h('div', { class: 'qp-total' }) : null;
  const range = h('input', { type: 'range', min, max, step: 1, value: q, 'aria-label': t('ui.quantity') });
  const set = v => { q = Math.max(min, Math.min(max, Math.round(v))); out.textContent = String(q); range.value = q;
    range.style.setProperty('--k', ((q - min) / Math.max(1, max - min) * 100).toFixed(1) + '%');
    if (total) total.replaceChildren(h('span', { class: 'muted', text: t('ui.total') }), priceTag(unit * q)); };
  range.addEventListener('input', () => set(+range.value));
  const step = d => h('button', { class: 'btn icon small qp-step', type: 'button', 'aria-label': d > 0 ? '+1' : '-1', onclick: () => { click(); set(q + d); } }, iconImg(d > 0 ? 'plus' : 'minus', 2));
  const quick = (lbl, v) => h('button', { class: 'btn ghost small qp-q', type: 'button', onclick: () => { click(); set(v); } }, lbl);
  const body = h('div', { class: 'qpick' },
    id ? h('div', { class: 'qp-item' }, itemIcon(id, 3), h('div', {}, h('b', { class: 'r-' + (ITEMS[id]?.rarity || 'common'), text: itemName(id) }), unit ? h('div', { class: 'muted' }, t('ui.each'), ' ', priceTag(unit)) : null)) : null,
    h('div', { class: 'qp-row' }, step(-1), out, step(1)),
    h('div', { class: 'qp-slider slider' }, range),
    h('div', { class: 'qp-quick' }, quick('1', 1), max >= 4 ? quick('½', Math.max(1, Math.floor(max / 2))) : null, quick(t('ui.max') + ' ' + max, max)),
    note ? h('p', { class: 'muted qp-note', text: note }) : null,
    total);
  body.addEventListener('keydown', e => {
    if (e.target === range) return;
    if (e.code === 'ArrowUp' || e.code === 'ArrowRight') { set(q + 1); e.preventDefault(); e.stopPropagation(); }
    else if (e.code === 'ArrowDown' || e.code === 'ArrowLeft') { set(q - 1); e.preventDefault(); e.stopPropagation(); }
  });
  set(q);
  const v = await G.ui.dialog({ title: title || t('ui.how_many'), body,
    actions: [{ label: t('btn.cancel'), value: null }, { label: okLabel || t('btn.ok'), value: 'ok', primary: !danger, danger }], dismiss: null });
  return v === 'ok' ? q : null;
}

// ---- misc building blocks -------------------------------------------------------------------------------------
export function emptyState(iconName, text, sub = '') {
  return h('div', { class: 'empty-state' }, iconName ? iconImg(iconName, 3) : null, h('p', { text }), sub ? h('small', { class: 'muted', text: sub }) : null);
}
// Wood-framed screen chrome (title bar + close + body) shared with the shell screens.
export function screenFrame({ title, icon = null, cls = '', wide = null, foot = null, onClose = null }) {
  return chrome({ title, icon, cls: 'gs-panel ' + cls, wide, foot, onClose });
}
// Subscribe to events for the lifetime of a screen element: returns an unsubscribe-all fn.
export function subscribe(map) {
  const offs = []; for (const k in map) offs.push(events.on(k, map[k]));
  return () => { for (const o of offs) o(); offs.length = 0; };
}
// Brief pulse animation on an element (feedback for actions).
export function pulse(el, cls = 'pulse') { if (!el) return; el.classList.remove(cls); void el.offsetWidth; el.classList.add(cls); }
// Coloured inline label for an item name.
export function itemLabel(id, q = 0) {
  return h('span', { class: 'ilabel r-' + (ITEMS[id]?.rarity || 'common') }, itemIcon(id, 1), h('span', { text: itemName(id) + (q > 1 ? ' ×' + q : '') }));
}

// ---- formatting -------------------------------------------------------------------------------------------
// In-game minutes -> "1 jam 30 mnt".
export function fmtMinutes(min) {
  min = Math.max(0, Math.ceil(min || 0)); const hh = Math.floor(min / 60), mm = min % 60;
  return hh && mm ? t('ui.min_h', { h: hh, m: mm }) : hh ? t('ui.h', { h: hh }) : t('ui.m', { m: mm });
}
export const catLabel = cat => { const k = 'ui.cat.' + cat; const s = t(k); return s === k ? cat : s; };

// ---- tool / facility helpers (shared by inventory "tools" tab and the forge) --------------------------
export const isToolKey = k => !!TOOLS[k];
export const upgradeDef = k => TOOLS[k] || FACILITIES[k] || null;
export const upgradeMax = k => Math.max(0, (upgradeDef(k)?.levels.length || 1) - 1);
export function upgradeLevel(k) {
  const U = G.systems?.upgrades; if (U?.level) return U.level(k);
  const s = G.state || {}; const v = TOOLS[k] ? s.tools?.[k] : s.fac?.[k]; return Math.max(0, Math.min(upgradeMax(k), v | 0));
}
export const upgradeName = (k, lvl = upgradeLevel(k)) => tr(upgradeDef(k)?.levels[lvl]?.name) || t('tool.' + k);
// Display info for a stat of a tool/facility level: {label, fmt, icon}
const pct = v => Math.round(v * 100) + '%';
export function statInfo(key, stat) {
  switch (stat) {
    case 'power': return { label: t('forge.stat.power'), fmt: v => String(v), icon: 'pickaxe' };
    case 'speed':
      if (key === 'boots') return { label: t('forge.stat.move'), fmt: v => '+' + pct(v), icon: 'boot' };
      if (key === 'furnace') return { label: t('forge.stat.fspeed'), fmt: v => '×' + (+v).toFixed(1), icon: 'flame' };
      return { label: t('forge.stat.speed'), fmt: v => '×' + (+v).toFixed(2), icon: 'clock' };
    case 'tier': return { label: t('forge.stat.tier'), fmt: v => t('ui.lv', { n: v }), icon: 'ore' };
    case 'slots': return key === 'furnace' ? { label: t('forge.stat.fslots'), fmt: v => t('forge.slot_n', { n: v }), icon: 'flame' } : { label: t('forge.stat.slots'), fmt: v => t('forge.slot_n', { n: v }), icon: 'bag' };
    case 'radius': return { label: t('forge.stat.radius'), fmt: v => t('forge.tiles', { n: (v / 16).toFixed(1) }), icon: 'lantern' };
    case 'detect': return { label: t('forge.stat.detect'), fmt: v => '+' + v, icon: 'gem' };
    case 'dmg': return { label: t('forge.stat.dmg'), fmt: v => String(v), icon: 'sword' };
    case 'area': return { label: t('forge.stat.area'), fmt: v => t('forge.tiles', { n: v }), icon: 'leaf' };
    case 'storage': return { label: t('forge.stat.storage'), fmt: v => t('forge.slot_n', { n: v }), icon: 'home' };
    default: return { label: stat, fmt: v => String(v), icon: null };
  }
}
// [{stat, from, to}] for level lvl -> lvl+1 (or current stats when to is undefined).
export function upgradeStats(key, lvl = upgradeLevel(key)) {
  const d = upgradeDef(key); if (!d) return []; const a = d.levels[lvl], b = d.levels[lvl + 1];
  const out = []; const src = b || a;
  for (const k in src) { if (k === 'name' || k === 'cost') continue; out.push({ stat: k, from: a?.[k], to: b ? b[k] : undefined }); }
  return out;
}
export function statRows(key, lvl = upgradeLevel(key)) {
  return upgradeStats(key, lvl).map(r => { const si = statInfo(key, r.stat); return statRow(si.label, r.from, r.to, { fmt: si.fmt, icon: null, glyph: si.icon }); });
}

// ---- inline quantity stepper (shop / crafting detail panes) ----------------------------------------------
// Returns element with .value, .set(v), .setMax(max). onChange(v).
export function stepper({ value = 1, min = 1, max = 99, onChange = null, label = '' } = {}) {
  let v = value, mx = max;
  const out = h('output', { class: 'stp-n', 'aria-live': 'polite' });
  const minus = h('button', { class: 'btn icon small stp-b', type: 'button', 'aria-label': '-1', title: '-1' }, iconImg('minus', 2));
  const plus = h('button', { class: 'btn icon small stp-b', type: 'button', 'aria-label': '+1', title: '+1' }, iconImg('plus', 2));
  const maxB = h('button', { class: 'btn ghost small stp-max', type: 'button' }, t('ui.max'));
  const el = h('div', { class: 'stepper', role: 'group', 'aria-label': label || t('ui.quantity') }, minus, out, plus, maxB);
  const set = (n, silent) => {
    const nv = Math.max(Math.min(min, mx), Math.min(mx, Math.round(n))); const changed = nv !== v; v = nv;
    out.textContent = String(v); minus.disabled = v <= min; plus.disabled = v >= mx; maxB.disabled = v >= mx || mx <= min;
    el.value = v; if (changed && !silent && onChange) onChange(v);
  };
  minus.addEventListener('click', () => { click(); set(v - 1); });
  plus.addEventListener('click', () => { click(); set(v + 1); });
  maxB.addEventListener('click', () => { click(); set(mx); });
  el.addEventListener('keydown', e => {
    if (e.code === 'PageUp') { set(v + 10); e.preventDefault(); } else if (e.code === 'PageDown') { set(v - 10); e.preventDefault(); }
  });
  el.set = n => set(n, true); el.setMax = m => { mx = Math.max(0, m | 0); set(v, true); };
  v = -1; set(value, true);
  return el;
}

// ---- progress bar ---------------------------------------------------------------------------------------------
export function progressBar(k = 0, cls = '') {
  const fill = h('i', { class: 'pb-fill' });
  const el = h('div', { class: 'pbar ' + cls, role: 'progressbar', 'aria-valuemin': '0', 'aria-valuemax': '100' }, fill);
  el.set = v => { v = Math.max(0, Math.min(1, v)); fill.style.transform = `scaleX(${v})`; el.setAttribute('aria-valuenow', String(Math.round(v * 100))); };
  el.set(k); return el;
}

// ---- drag & drop between item slots -------------------------------------------------------------------------------
// Mouse: drag after 6 px. Touch/pen: long-press (300 ms) then drag. canDrag(slotEl) -> bool;
// onDrop(fromEl, toEl) is called when released over another `.islot` inside `root` (or extra drop roots).
// The click that follows a drag is swallowed so it does not also select/transfer.
export function slotDrag(root, { canDrag = el => !el.classList.contains('empty'), onDrop, onStart = null, onEnd = null } = {}) {
  let st = null;
  const reduce = () => document.documentElement.classList.contains('reduce-motion');
  const begin = () => {
    const img = st.src.querySelector('img.it-ico');
    const g = h('div', { class: 'drag-ghost' }); if (img && img.src) g.append(h('img', { src: img.src, alt: '' }));
    document.body.append(g); st.ghost = g; st.active = true; st.src.classList.add('dragging');
    root.classList.add('is-dragging'); place(st.x, st.y); G.audio?.sfx?.('ui_hover');
    if (G.settings?.vibration && navigator.vibrate) try { navigator.vibrate(12); } catch (_) { /* ignore */ }
    onStart && onStart(st.src);
  };
  const place = (x, y) => { if (st?.ghost) st.ghost.style.transform = `translate(${x}px, ${y}px) translate(-50%, -60%)${reduce() ? '' : ' scale(1.12)'}`; };
  const over = (x, y) => { const e = document.elementFromPoint(x, y); return e ? e.closest('.islot') : null; };
  const end = (drop) => {
    if (!st) return; clearTimeout(st.timer);
    const s = st; st = null;
    if (s.active) {
      s.src.classList.remove('dragging'); root.classList.remove('is-dragging'); s.ghost?.remove();
      if (s.hover) s.hover.classList.remove('drop-over');
      if (drop && s.hover && s.hover !== s.src && onDrop) onDrop(s.src, s.hover);
      root._dragJustEnded = performance.now();
      onEnd && onEnd();
    }
  };
  root.addEventListener('pointerdown', e => {
    if (e.button !== 0 && e.pointerType === 'mouse') return;
    const el = e.target.closest('.islot'); if (!el || !root.contains(el) || !canDrag(el)) return;
    st = { src: el, x: e.clientX, y: e.clientY, sx: e.clientX, sy: e.clientY, id: e.pointerId, active: false, hover: null, ghost: null, timer: 0, touch: e.pointerType !== 'mouse' };
    if (st.touch) st.timer = setTimeout(() => { if (st && !st.active) { begin(); try { root.setPointerCapture(st.id); } catch (_) { /* ignore */ } } }, 300);
  });
  root.addEventListener('pointermove', e => {
    if (!st || e.pointerId !== st.id) return;
    st.x = e.clientX; st.y = e.clientY;
    if (!st.active) {
      const d = Math.hypot(st.x - st.sx, st.y - st.sy);
      if (st.touch) { if (d > 10) { clearTimeout(st.timer); st = null; } return; }
      if (d < 6) return; begin(); try { root.setPointerCapture(st.id); } catch (_) { /* ignore */ }
    }
    e.preventDefault(); place(st.x, st.y);
    const o = over(st.x, st.y); const target = o && o !== st.src ? o : null;
    if (target !== st.hover) { st.hover?.classList.remove('drop-over'); st.hover = target; target?.classList.add('drop-over'); }
  });
  root.addEventListener('pointerup', e => { if (st && e.pointerId === st.id) end(true); });
  root.addEventListener('pointercancel', () => end(false));
  root.addEventListener('lostpointercapture', () => { if (st?.active) end(true); });
  root.addEventListener('click', e => { if (root._dragJustEnded && performance.now() - root._dragJustEnded < 250) { e.stopPropagation(); e.preventDefault(); } }, true);
  root.addEventListener('contextmenu', e => { if (st?.active) e.preventDefault(); });
  return { cancel: () => end(false), get active() { return !!st?.active; } };
}

// ---- world helpers ------------------------------------------------------------------------------------------------
// True when the player stands next to a shipping bin (selling from the bag is allowed there).
export function nearBin(r = 44) {
  const z = G.zone, p = G.player; if (!z || !p || !Array.isArray(z.props)) return false;
  for (const pr of z.props) if ((pr.def?.interact === 'bin' || pr.type === 'shipping_bin') && Math.abs(pr.x - p.x) < r && Math.abs(pr.y - p.y) < r) return true;
  return false;
}
// Toast with an item icon (feedback helper).
export function itemToast(text, id = null, opts = {}) {
  G.ui?.toast?.(text, { icon: id ? itemIconURL(id, 2) : (opts.glyph ? glyphURL(opts.glyph, 2) : null), rarity: id ? ITEMS[id]?.rarity : null, ...opts });
}
// True for small screens / phones in landscape (detail panes become bottom sheets).
export const isCompact = () => typeof matchMedia === 'function' && matchMedia('(max-width: 900px), (max-height: 500px)').matches;
