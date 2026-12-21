// Small shared helpers for the life systems (time, farming, animals, pets, npcs).
import { G } from '../../G.js';
import { t, tr } from '../../i18n/i18n.js';
import { ITEMS } from '../../data/items.js';

export const S = () => G.state;
export const today = () => G.state?.world?.day || 1;
export const zoneKey = z => (z && (z.saveZone || z.id)) || '';
export const itemName = id => tr(ITEMS[id]?.name) || id;
export const itemIconURL = (id, s = 2) => (G.atlas?.has?.('i:' + id) ? G.atlas.dataURL('i:' + id, s) : null);
export const gfx = () => (G.settings && G.settings.graphics) || 'medium';

// Throttled toasts (keyed), so repeated "use" presses never spam the screen.
const cds = new Map();
export function toastOnce(key, text, opts = {}, seconds = 4) {
  const now = (typeof performance !== 'undefined' ? performance.now() : Date.now()) / 1000;
  if ((cds.get(key) || 0) > now) return false;
  cds.set(key, now + seconds); G.ui?.toast?.(text, opts); return true;
}

// Costs: {coins, items:{id:q}}
export function canPay(cost) {
  if (!cost) return true;
  if ((cost.coins || 0) > (G.state?.coins || 0)) return false;
  for (const id in cost.items || {}) if ((G.inventory?.count?.(id) || 0) < cost.items[id]) return false;
  return true;
}
export function pay(cost, reason) {
  if (!canPay(cost)) return false;
  G.txLock = (G.txLock || 0) + 1;
  try {
    if (cost.coins) { const eco = G.systems.economy; if (!(eco?.spendCoins ? eco.spendCoins(cost.coins, reason) : false)) return false; }
    for (const id in cost.items || {}) G.inventory.remove(id, cost.items[id], { reason });
    return true;
  } finally { G.txLock--; }
}
export const fmtCoins = n => t('life.coins', { n: Math.round(n).toLocaleString(G.settings?.lang === 'en' ? 'en-US' : 'id-ID') });

// Build a simple element (no dependency on the UI router helper at import time).
export function el(tag, attrs = {}, ...kids) {
  const e = document.createElement(tag);
  for (const k in attrs) {
    const v = attrs[k]; if (v == null || v === false) continue;
    if (k === 'class') e.className = v; else if (k === 'text') e.textContent = v; else if (k === 'style' && typeof v === 'object') Object.assign(e.style, v);
    else if (k.startsWith('on')) e.addEventListener(k.slice(2), v); else e.setAttribute(k, v === true ? '' : v);
  }
  for (const c of kids.flat()) if (c != null && c !== false) e.append(c.nodeType ? c : document.createTextNode(String(c)));
  return e;
}
