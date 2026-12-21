// Sleep / end-of-day summary: earnings, items shipped, discoveries, activity and tomorrow's weather,
// with a confirm button that hands over to the time system. Also tracks the day log it shows
// (state.uiDayLog for today, state.uiDayPrev for yesterday; own keys, initialised lazily).
// Owner: UI screens A.  params: { mode: 'confirm' | 'summary', onConfirm?: fn, log?: object }
import { registerScreen } from '../ui.js';
import { G } from '../../G.js';
import { t, num } from '../../i18n/i18n.js';
import { ITEMS } from '../../data/items.js';
import { events } from '../../core/events.js';
import { seasonName } from '../shell-kit.js';
import { h, itemIcon, rarityBadge, rarityRank, itemName, tooltip, itemTip, screenFrame, navKeys, iconImg, glyphImg, priceTag } from '../components.js';

const click = () => G.audio?.sfx?.('ui_click');
const fresh = day => ({ day, earned: 0, spent: 0, soldCoins: 0, sold: {}, found: [], mined: 0, crafted: 0, harvested: 0, kills: 0, quests: 0 });
// Today's log, rolling over to `uiDayPrev` when the in-game day changed.
export function dayLog() {
  const s = G.state; if (!s) return null;
  const day = s.world?.day || 1;
  let L = s.uiDayLog;
  if (!L || typeof L !== 'object') L = s.uiDayLog = fresh(day);
  if (L.day !== day) { s.uiDayPrev = L; L = s.uiDayLog = fresh(day); }
  L.sold ??= {}; L.found ??= [];
  return L;
}
const bump = (k, n = 1) => { const L = dayLog(); if (L && n > 0) L[k] = (L[k] || 0) + n; };
events.on('coins:changed', e => { const L = dayLog(); if (!L || !e) return; if (e.delta > 0 && e.reason !== 'refund') L.earned += e.delta; else if (e.delta < 0) L.spent += -e.delta; });
events.on('sell', e => { const L = dayLog(); if (!L || !e?.id) return; L.sold[e.id] = (L.sold[e.id] || 0) + (e.q || 0); L.soldCoins += e.coins || 0; });
events.on('ore:discovered', e => { const L = dayLog(); if (L && e?.first && !L.found.includes(e.id)) L.found.push(e.id); });
events.on('node:broken', () => bump('mined'));
events.on('craft:done', e => bump('crafted', e?.n || e?.q || 1));
events.on('smelt:done', e => bump('crafted', e?.q || 1));
events.on('crop:harvested', () => bump('harvested'));
events.on('monster:killed', () => bump('kills'));
events.on('quest:complete', () => bump('quests'));
events.on('day:start', () => dayLog());

const WX = { sun: 'sun', clear: 'sun', rain: 'rain', storm: 'storm', snow: 'snow', cloud: 'cloud', cloudy: 'cloud', fog: 'fog', wind: 'wind' };

function build(params = {}) {
  const summary = params.mode === 'summary';
  const s = G.state || {}; const w = s.world || {};
  const L = params.log || (summary ? s.uiDayPrev : dayLog()) || fresh(w.day || 1);
  const c = screenFrame({ title: summary ? t('sleep.morning_title') : t('sleep.title'), icon: 'night', cls: 'sleep-panel' });
  const root = c.root;
  // night-sky banner
  const stars = h('div', { class: 'sl-stars', 'aria-hidden': 'true' }, Array.from({ length: 22 }, (_, i) => h('i', { style: { left: ((i * 37) % 100) + '%', top: ((i * 53) % 70) + '%', animationDelay: ((i * 0.37) % 2.4).toFixed(2) + 's' } })));
  const day = L.day || w.day || 1;
  const banner = h('div', { class: 'sl-banner' }, stars, h('div', { class: 'sl-moon', 'aria-hidden': 'true' }),
    h('div', { class: 'sl-date' }, h('b', { text: t('sleep.day', { day, season: seasonName(w.season | 0), year: w.year || 1 }) }), h('span', { class: 'sl-name', text: s.name || '' })));
  const net = (L.earned || 0) - (L.spent || 0);
  const tile = (icon, label, val, cls) => h('div', { class: 'sl-tile ' + cls }, iconImg(icon, 2), h('span', { class: 'muted', text: label }), h('b', { text: val }));
  const tiles = h('div', { class: 'sl-tiles' },
    tile('coin', t('sleep.earned'), '+' + num(L.earned || 0), 'up'),
    tile('coin', t('sleep.spent'), L.spent ? '−' + num(L.spent) : '0', L.spent ? 'down' : ''),
    tile('star', t('sleep.net'), (net >= 0 ? '+' : '−') + num(Math.abs(net)), net >= 0 ? 'up' : 'down'));
  // shipped
  const soldIds = Object.keys(L.sold || {}).filter(id => ITEMS[id]).sort((a, b) => rarityRank(ITEMS[b].rarity) - rarityRank(ITEMS[a].rarity) || L.sold[b] - L.sold[a]);
  const soldN = soldIds.reduce((a, id) => a + L.sold[id], 0);
  const shipped = h('section', { class: 'sl-sec' }, h('h4', {}, glyphImg('sell', 1), h('span', { text: t('sleep.shipped') }), soldN ? h('small', { class: 'muted' }, t('sleep.items_n', { n: soldN }), ' · ', priceTag(L.soldCoins || 0)) : null),
    soldIds.length ? h('div', { class: 'sl-items' }, soldIds.slice(0, 14).map(id => { const b = h('div', { class: 'sl-it r-' + ITEMS[id].rarity }, itemIcon(id, 2), h('span', { class: 'iq', text: '×' + L.sold[id] })); tooltip(b, () => itemTip(id, { q: L.sold[id] })); return b; }),
      soldIds.length > 14 ? h('span', { class: 'muted sl-more', text: t('inv.and_more', { n: soldIds.length - 14 }) }) : null)
      : h('p', { class: 'muted sl-none', text: t('sleep.none_sold') }));
  // discoveries
  const found = (L.found || []).filter(id => ITEMS[id]);
  const disc = h('section', { class: 'sl-sec' }, h('h4', {}, iconImg('gem', 1), h('span', { text: t('sleep.discoveries') })),
    found.length ? h('div', { class: 'sl-found' }, found.map(id => h('div', { class: 'sl-find r-' + ITEMS[id].rarity }, itemIcon(id, 3), h('div', {}, h('b', { text: itemName(id) }), rarityBadge(ITEMS[id].rarity)), h('span', { class: 'sl-first', text: t('sleep.first') }))))
      : h('p', { class: 'muted sl-none', text: t('sleep.none_found') }));
  // activity
  const acts = [['pickaxe', 'sleep.mined', L.mined], ['gear', 'sleep.crafted', L.crafted], ['leaf', 'sleep.harvested', L.harvested], ['sword', 'sleep.kills', L.kills], ['quest', 'sleep.quests', L.quests]].filter(a => a[2] > 0);
  const act = acts.length ? h('section', { class: 'sl-sec' }, h('h4', {}, iconImg('journal', 1), h('span', { text: t('sleep.activity') })),
    h('div', { class: 'sl-acts' }, acts.map(([ic, k, n]) => h('span', { class: 'chip' }, iconImg(ic, 1), h('span', { text: t(k) }), h('b', { text: num(n) }))))) : null;
  // weather
  const wx = summary ? (w.weather || 'sun') : (w.tomorrow || w.weather || 'sun');
  const wk = WX[wx] || 'sun';
  const fk = 'sleep.forecast.' + wk; const ft = t(fk);
  const weather = h('section', { class: 'sl-wx wx-' + wk }, h('div', { class: 'sl-wx-ico' }, iconImg(wk, 4)),
    h('div', {}, h('small', { class: 'muted', text: summary ? t('sleep.today_weather') : t('sleep.tomorrow') }), h('b', { text: t('weather.' + wk) !== 'weather.' + wk ? t('weather.' + wk) : wk }), h('p', { text: ft === fk ? '' : ft })));
  const grid = h('div', { class: 'sl-grid' }, h('div', { class: 'sl-col' }, tiles, shipped, disc, act), weather);
  c.body.append(banner, grid);
  // footer actions
  const T = G.systems?.time;
  const can = summary || typeof params.onConfirm === 'function' || typeof T?.sleep === 'function';
  const later = summary ? null : h('button', { class: 'btn ghost', type: 'button', onclick: () => { click(); G.ui.close('sleep'); } }, h('span', { text: t('sleep.later') }));
  const go = h('button', { class: 'btn primary sl-go', type: 'button', disabled: !can, onclick: () => { click(); confirmSleep(); } }, iconImg(summary ? 'sun' : 'night', 2), h('span', { text: summary ? t('sleep.start_day') : t('sleep.confirm') }));
  const foot = h('div', { class: 'sl-foot' }, h('p', { class: 'muted', text: summary ? '' : can ? t('sleep.question') : t('sleep.unavailable') }), h('div', { class: 'row' }, later, go));
  c.panel.append(foot);
  let done = false;
  function confirmSleep() {
    if (done) return; done = true; go.disabled = true;
    if (summary) { G.ui.close('sleep'); return; }
    G.audio?.sfx?.('sleep');
    G.ui.close('sleep');
    try {
      if (typeof params.onConfirm === 'function') params.onConfirm();
      else T.sleep();
    } catch (e) { done = false; G.ui?.toast?.(t('sleep.unavailable'), { kind: 'warn' }); }
  }
  root._go = go;
  return root;
}

registerScreen({
  id: 'sleep', pause: true, modal: true, build,
  onOpen(el) { const f = el.querySelector('.sl-go:not([disabled])') || el.querySelector('.sl-foot .btn'); if (f && G.input?.lastDevice !== 'touch') requestAnimationFrame(() => f.isConnected && f.focus({ preventScroll: true })); },
  onKey(e, el) { return navKeys(e, el); },
});
