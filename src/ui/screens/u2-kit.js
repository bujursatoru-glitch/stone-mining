// UI screens B shared kit (map, journal, board, lift, travel, discovery). Owner: UI screens B.
// Small DOM helpers + icon helpers with painted fallbacks, so every screen looks finished even while
// art sprites (ART icons) are still being produced. Reads G at call time only.
import { G } from '../../G.js';
import { h } from '../ui.js';
import { t, tr, num } from '../../i18n/i18n.js';
import { ITEMS } from '../../data/items.js';
import { ORES } from '../../data/ores.js';
import { ZONES } from '../../data/zones.js';
import { RARITY, RARITIES, P } from '../../art/palette.js';
import { PixelCanvas, makeCanvas } from '../../art/pixel.js';
import { chrome, navKeys, closeSheet } from '../shell-kit.js';
import { icon as shellIcon, itemIcon as shellItemIcon } from '../shell-icons.js';
import { glyphURL } from './u2-glyphs.js';

export { h, t, tr, num, chrome, navKeys, closeSheet, RARITY, RARITIES };
export const click = () => G.audio?.sfx?.('ui_click');
export const sfx = (n, o) => G.audio?.sfx?.(n, o);

// ---------------------------------------------------------------------------------------------
// Icons
const cache = new Map();
const toURL = (pc, scale) => {
  const src = pc.toCanvas(); const c = makeCanvas(src.width * scale, src.height * scale);
  const x = c.getContext('2d'); x.imageSmoothingEnabled = false; x.drawImage(src, 0, 0, c.width, c.height); return c.toDataURL();
};
// UI glyph: 'map' | 'ui:map' -> data URL ('' if nothing exists)
export function uiIcon(name, scale = 2) {
  if (!name) return '';
  if (name.startsWith('i:')) return itemIconURL(name.slice(2), scale);
  if (name.startsWith('g:')) return glyphURL(name.slice(2), scale);
  const bare = name.startsWith('ui:') ? name.slice(3) : name;
  return shellIcon(bare, scale) || (name.includes(':') ? shellIcon(name, scale) : '') || '';
}
export function img(url, cls = 'ico', alt = '') {
  const el = document.createElement('img'); el.className = cls; el.alt = alt; el.draggable = false;
  if (url) el.src = url; else el.hidden = true; return el;
}
export const uiImg = (name, scale = 2, cls = 'ico') => img(uiIcon(name, scale), cls);

// Painted ore fallback (unique per ore: its own colour ramp + a shape by family).
function paintOre(id) {
  const o = ORES[id]; const [d, m, l, hi] = o.colors; const p = new PixelCanvas(16, 16);
  const rk = RARITIES.indexOf(o.rarity);
  if (rk >= 5) {               // mythic: glowing orb with a dark shell
    p.ellipse(7.5, 8, 6, 6, d); p.ellipse(7.5, 8, 5, 5, m); p.ellipse(7, 7.5, 3, 3, l); p.rect(5, 5, 2, 2, hi); p.set(10, 10, l);
    p.outline(d);
  } else if (/_ore$|^coal$|^stone$|^sulfur$|^meteorite$/.test(id)) {   // rock chunk with mineral nuggets
    const r = P.stone;
    p.poly([[1, 11], [3, 5], [7, 2], [12, 3], [15, 8], [14, 13], [9, 15], [3, 14]], id === 'stone' ? m : r[3]);
    p.poly([[3, 5], [7, 2], [12, 3], [10, 6], [5, 7]], id === 'stone' ? l : r[4]); p.line(4, 5, 7, 3, id === 'stone' ? hi : r[5]);
    if (id !== 'stone') {
      for (const [x, y, s] of [[5, 9, 2], [10, 7, 2], [9, 11, 1], [12, 10, 1], [6, 12, 1]]) { p.rect(x, y, s + 1, s, m); p.set(x, y, l); if (s > 1) p.set(x + 1, y, hi); }
    }
    p.outline(id === 'stone' ? d : r[1]);
  } else {                     // crystal cluster
    p.poly([[3, 14], [2, 8], [4, 5], [6, 9], [6, 14]], m); p.poly([[6, 14], [6, 4], [8, 1], [10, 4], [10, 14]], l);
    p.poly([[10, 14], [10, 7], [12, 5], [14, 8], [13, 14]], m);
    p.line(7, 4, 7, 12, hi); p.set(3, 8, l); p.line(11, 7, 11, 12, l); p.rect(2, 14, 12, 1, d);
    p.outline(d);
  }
  return p;
}
// Item icon URL: atlas 'i:<id>' when baked, else a painted ore or the shell category glyph.
export function itemIconURL(id, scale = 2) {
  if (G.atlas?.has?.('i:' + id)) return G.atlas.dataURL('i:' + id, scale);
  const key = id + '@' + scale; const hit = cache.get(key); if (hit) return hit;
  let url = '';
  if (ORES[id]) { try { url = toURL(paintOre(id), scale); } catch (_) { url = ''; } }
  if (!url) url = shellItemIcon(id, scale, ITEMS[id]?.cat || '') || '';
  if (url) cache.set(key, url);
  return url;
}
export const itemImg = (id, scale = 2, cls = 'ico') => img(itemIconURL(id, scale), cls, tr(ITEMS[id]?.name) || '');
// NPC portrait (48x48) or a lettered medallion.
export function portrait(npc, expr = 'neutral', cls = 'u2-por') {
  const name = 'por:' + npc + ':' + expr;
  const url = G.atlas?.has?.(name) ? G.atlas.dataURL(name, 2) : (G.atlas?.has?.('por:' + npc + ':neutral') ? G.atlas.dataURL('por:' + npc + ':neutral', 2) : '');
  if (url) return img(url, cls + ' img');
  return h('span', { class: cls + ' letter', 'aria-hidden': 'true', text: (npc || '?').charAt(0).toUpperCase() });
}

// ---------------------------------------------------------------------------------------------
// Small components
export const itemName = id => tr(ITEMS[id]?.name) || id;
export function zoneName(id) {
  if (!id) return '';
  if (id.startsWith('mine:')) { const [, z, f] = id.split(':'); return (tr(ZONES[z]?.name) || z) + ' · ' + t('hud.floor', { n: f }); }
  if (ZONES[id]) return tr(ZONES[id].name);
  const k = 'zone.' + id + '.name'; const s = t(k); return s !== k ? s : id;
}
// Hub zone id for any zone/map id ('mine:emberdeep:3' -> 'emberdeep', 'home' -> 'greenhaven').
export function hubOf(id) {
  if (!id) return 'greenhaven';
  if (id.startsWith('mine:')) return id.split(':')[1];
  if (ZONES[id]) return id;
  const parent = G.zone && G.zone.id === id ? G.zone.def?.parent : null;
  if (parent && ZONES[parent]) return parent;
  return { home: 'greenhaven', mosslight_shaft: 'mosslight', emberdeep_gate: 'emberdeep' }[id] || 'greenhaven';
}
// Rarity badge: colour + shape + label (colour-blind safe).
export const rarityBadge = r => h('span', { class: 'badge r-' + (r || 'common') }, t('rarity.' + (r || 'common')));
// Horizontal tab bar. tabs: [{id, label, icon, count?}] -> el with .select(id)
export function tabBar(tabs, current, onChange, label = '') {
  const el = h('div', { class: 'u2-tabs', role: 'tablist', 'aria-label': label });
  const btns = tabs.map(tb => {
    const b = h('button', { class: 'u2-tab', type: 'button', role: 'tab', 'aria-selected': String(tb.id === current), 'data-tab': tb.id },
      tb.icon ? uiImg(tb.icon, 2) : null, h('span', { text: tb.label }), tb.count != null ? h('span', { class: 'u2-count', text: String(tb.count) }) : null);
    b.addEventListener('click', () => { if (b.getAttribute('aria-selected') === 'true') return; sfx('ui_tab'); select(tb.id); onChange(tb.id); });
    return b;
  });
  const select = id => { for (const b of btns) b.setAttribute('aria-selected', String(b.dataset.tab === id)); };
  el.append(...btns); el.select = select; el.ids = tabs.map(x => x.id);
  return el;
}
// Cycle the selected tab of a tab bar (keyboard Q/E, [ ], PageUp/PageDown).
export function cycleTab(e, bar) {
  if (!bar) return false;
  const k = e.code; const dir = (k === 'BracketRight' || k === 'PageDown' || k === 'KeyE') ? 1 : (k === 'BracketLeft' || k === 'PageUp' || k === 'KeyQ') ? -1 : 0;
  if (!dir) return false;
  const btns = [...bar.querySelectorAll('.u2-tab')]; const i = btns.findIndex(b => b.getAttribute('aria-selected') === 'true');
  const n = btns[(i + dir + btns.length) % btns.length]; n?.click(); n?.focus({ preventScroll: true }); return true;
}
// Progress bar (value/max) with an accessible label.
export function bar(cur, max, cls = '') {
  const k = max > 0 ? Math.max(0, Math.min(1, cur / max)) : 0;
  return h('div', { class: 'u2-bar ' + cls, role: 'progressbar', 'aria-valuemin': '0', 'aria-valuemax': String(max), 'aria-valuenow': String(cur) }, h('i', { style: { width: (k * 100).toFixed(1) + '%' } }));
}
export const btn = (label, onclick, cls = '', iconName = null, attrs = {}) => h('button', { class: 'btn ' + cls, type: 'button', ...attrs, onclick: e => { click(); onclick(e); } }, iconName ? uiImg(iconName, 2) : null, h('span', { text: label }));
export const empty = (text, iconName = null) => h('div', { class: 'u2-empty' }, iconName ? uiImg(iconName, 3) : null, h('p', { text }));
// Format seconds as "1 j 05 m" / "12 m"
export function dur(sec) {
  sec = Math.max(0, Math.round(sec || 0)); const hh = Math.floor(sec / 3600), mm = Math.floor(sec / 60) % 60, ss = sec % 60;
  if (hh) return t('u2.fmt_hm', { h: hh, m: String(mm).padStart(2, '0') });
  if (mm) return t('u2.fmt_ms', { m: mm, s: String(ss).padStart(2, '0') });
  return t('u2.fmt_s', { s: ss });
}
// Keep a selected element visible inside its scroll parent.
export function reveal(el) { try { el?.scrollIntoView?.({ block: 'nearest' }); } catch (_) { } }
// Run fn safely (systems may still be in progress): returns fallback on throw.
export function safe(fn, fallback = null) { try { const v = fn(); return v === undefined ? fallback : v; } catch (e) { return fallback; } }
// Graphics tier helper
export const gfx = () => G.settings?.graphics || 'medium';
export const reduced = () => !!G.settings?.reduceMotion || (typeof matchMedia === 'function' && matchMedia('(prefers-reduced-motion: reduce)').matches);
