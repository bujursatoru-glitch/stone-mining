// UI shell kit: small DOM building blocks shared by the shell screens (main menu, pause,
// settings, save slots, credits) and the HUD. Other screens may import them too.
//   seg, toggle, slider, row, sheet, navKeys, createPadNav, formatting helpers.
import { h } from './ui.js';
import { G } from '../G.js';
import { t, tr, getLang, num, missing } from '../i18n/i18n.js';
import { ZONES } from '../data/zones.js';
import { iconImg } from './shell-icons.js';
import { events } from '../core/events.js';
export { h, iconImg };

const click = () => G.audio?.sfx?.('ui_click');
let uid = 0; export const nextId = p => (p || 'sh') + (++uid);

// Segmented control (radio group). options: [{value, label, icon?}]
export function seg({ options, value, onChange, label = '', cls = '' }) {
  const el = h('div', { class: 'seg ' + cls, role: 'radiogroup', 'aria-label': label });
  const btns = options.map(o => {
    const b = h('button', { class: 'seg-opt', role: 'radio', type: 'button', 'aria-checked': String(o.value === value), 'data-v': String(o.value) },
      o.icon ? iconImg(o.icon, 2) : null, h('span', { text: o.label }));
    b.addEventListener('click', () => { if (b.getAttribute('aria-checked') === 'true') return; set(o.value); click(); onChange(o.value); });
    return b;
  });
  const set = v => { for (const b of btns) b.setAttribute('aria-checked', String(b.dataset.v === String(v))); };
  el.append(...btns); el.set = set; return el;
}
// On/off switch.
export function toggle({ checked, onChange, label = '' }) {
  const b = h('button', { class: 'switch', type: 'button', role: 'switch', 'aria-checked': String(!!checked), 'aria-label': label },
    h('span', { class: 'switch-track' }, h('span', { class: 'switch-knob' })),
    h('span', { class: 'switch-txt', text: checked ? t('set.on') : t('set.off') }));
  b.addEventListener('click', () => { const v = b.getAttribute('aria-checked') !== 'true'; b.setAttribute('aria-checked', String(v)); b.lastChild.textContent = v ? t('set.on') : t('set.off'); click(); onChange(v); });
  return b;
}
// Range slider with live readout. onInput fires while dragging; onChange on release.
export function slider({ value, min = 0, max = 1, step = 0.05, onInput, onChange, format = v => Math.round(v * 100) + '%', label = '' }) {
  const input = h('input', { type: 'range', min, max, step, value, 'aria-label': label });
  const out = h('output', { class: 'slider-val', text: format(+value) });
  const paint = () => { const k = (input.value - min) / (max - min); input.style.setProperty('--k', (k * 100).toFixed(1) + '%'); out.textContent = format(+input.value); };
  input.addEventListener('input', () => { paint(); onInput && onInput(+input.value); });
  input.addEventListener('change', () => { onChange && onChange(+input.value); });
  paint();
  return h('div', { class: 'slider' }, input, out);
}
// Settings row: label (+ description) and a control on the right (stacks on narrow screens).
export function row(label, desc, control, cls = '') {
  return h('div', { class: 'set-row ' + cls }, h('div', { class: 'set-lbl' }, h('div', { class: 'set-name', text: label }), desc ? h('div', { class: 'set-desc', text: desc }) : null), h('div', { class: 'set-ctl' }, control));
}
// Section heading inside a scroll area.
export const section = (title, ...kids) => h('section', { class: 'set-sec' }, h('h3', { class: 'set-h', text: title }), ...kids);

// Standard shell screen chrome: dim backdrop, wood-framed panel with a title bar + close.
//   const c = chrome({ title, icon, onClose }); c.body.append(...); return c.root;
export function chrome({ title = '', icon = null, onClose = null, cls = '', foot = null, wide = null }) {
  const titleEl = h('h2', { text: title, id: nextId('sht') });
  const close = h('button', { class: 'btn ghost icon small', type: 'button', 'aria-label': t('btn.close'), title: t('btn.close') + ' (Esc)', onclick: () => { click(); onClose ? onClose() : G.ui.back(); } }, iconImg('cross', 2), h('span', { text: t('btn.close') }));
  const head = h('div', { class: 'sh-head' }, icon ? iconImg(icon, 2) : null, titleEl, close);
  const body = h('div', { class: 'sh-body scroll' });
  const panel = h('div', { class: 'panel sh-panel ' + cls, 'aria-labelledby': titleEl.id }, head, body, foot ? h('div', { class: 'sh-foot' }, foot) : null);
  if (wide) panel.style.setProperty('--sh-w', wide);
  const root = h('div', { class: 'sh-modal' }, h('div', { class: 'sh-zoom' }, panel));
  root.addEventListener('pointerdown', e => { if (e.target === root || e.target === root.firstChild) { click(); onClose ? onClose() : G.ui.back(); } });
  return { root, panel, head, body, titleEl, closeBtn: close, setTitle: s => { titleEl.textContent = s; } };
}

// In-screen modal sheet (stays inside the host screen, so Back/Escape can close it first).
// actions: [{label, primary, danger, onClick(close) -> false to keep open}]
export function sheet(host, { title = '', body = null, actions = [], cls = '', onClose = null }) {
  closeSheet(host);
  const close = () => { if (host._sheet !== api) return; host._sheet = null; wrap.classList.remove('in'); setTimeout(() => wrap.remove(), 150); onClose && onClose(); prevFocus?.focus?.({ preventScroll: true }); };
  const prevFocus = document.activeElement;
  const acts = h('div', { class: 'sheet-actions' }, actions.map(a => h('button', {
    class: 'btn' + (a.primary ? ' primary' : '') + (a.danger ? ' danger' : '') + (a.ghost ? ' ghost' : ''), type: 'button', disabled: a.disabled,
    onclick: async ev => { click(); const r = a.onClick ? await a.onClick(close, ev) : undefined; if (r !== false) close(); },
  }, a.icon ? iconImg(a.icon, 2) : null, h('span', { text: a.label }))));
  const panel = h('div', { class: 'panel sheet ' + cls, role: 'dialog', 'aria-modal': 'true', 'aria-label': title }, title ? h('h2', { class: 'sheet-title', text: title }) : null, body, actions.length ? acts : null);
  const wrap = h('div', { class: 'sheet-wrap' }, panel);
  wrap.addEventListener('pointerdown', e => { if (e.target === wrap) close(); });
  // Escape inside a text field: the engine ignores keys typed into editable elements, so close here
  wrap.addEventListener('keydown', e => { if (e.key === 'Escape' && /^(INPUT|TEXTAREA|SELECT)$/.test(e.target.tagName)) { e.preventDefault(); e.stopPropagation(); G.audio?.sfx?.('ui_close'); close(); } });
  host.append(wrap); requestAnimationFrame(() => wrap.classList.add('in'));
  const api = { el: panel, wrap, close, actions: acts };
  host._sheet = api;
  const f = panel.querySelector('[autofocus], textarea, input, button:not([disabled])'); if (f) setTimeout(() => f.focus({ preventScroll: true }), 30);
  return api;
}
export function closeSheet(host) { if (host && host._sheet) { host._sheet.close(); return true; } return false; }

// --- focus navigation (keyboard arrows + gamepad) ---------------------------------
const FOCUSABLE = 'button:not([disabled]), [href], input:not([disabled]), select, textarea, [tabindex]:not([tabindex="-1"])';
function visible(el) { if (el.closest('[hidden]')) return false; const r = el.getBoundingClientRect(); return r.width > 0 && r.height > 0; }
export function focusables(root) { return [...root.querySelectorAll(FOCUSABLE)].filter(visible); }
// Move focus to the nearest focusable in direction dx,dy. Returns true when focus moved.
export function moveFocus(root, dx, dy) {
  const scope = root._sheet ? root._sheet.el : root;
  const list = focusables(scope); if (!list.length) return false;
  const cur = document.activeElement;
  if (!cur || !scope.contains(cur) || cur === document.body) { (scope.querySelector('[aria-checked="true"].tab, [data-default]') || list[0]).focus(); return true; }
  const a = cur.getBoundingClientRect(); const ax = a.left + a.width / 2, ay = a.top + a.height / 2;
  let best = null, bs = Infinity;
  for (const el of list) {
    if (el === cur) continue;
    const b = el.getBoundingClientRect(); const bx = b.left + b.width / 2, by = b.top + b.height / 2;
    const px = (bx - ax) * dx + (by - ay) * dy; if (px <= 4) continue;
    // edge gap along the direction, and perpendicular gap (0 when the boxes overlap on that axis):
    // a wide button above two half-width buttons moves to the nearer row, not the far wide one
    const gap = Math.max(0, dx > 0 ? b.left - a.right : dx < 0 ? a.left - b.right : dy > 0 ? b.top - a.bottom : a.top - b.bottom);
    const perp = dx ? Math.max(0, b.top - a.bottom, a.top - b.bottom) : Math.max(0, b.left - a.right, a.left - b.right);
    const cen = Math.abs((bx - ax) * dy) + Math.abs((by - ay) * dx);
    const s = gap + perp * 3 + cen * .25 + px * .05; if (s < bs) { bs = s; best = el; }
  }
  if (best) { best.focus({ preventScroll: false }); best.scrollIntoView?.({ block: 'nearest' }); G.audio?.sfx?.('ui_hover'); return true; }
  return false;
}
// Arrow-key handler for screen onKey. Leaves text fields and sliders (left/right) alone.
export function navKeys(e, root) {
  const a = document.activeElement; const tag = a?.tagName;
  if (tag === 'TEXTAREA' || (tag === 'INPUT' && a.type !== 'range' && a.type !== 'checkbox')) return false;
  const dir = { ArrowUp: [0, -1], ArrowDown: [0, 1], ArrowLeft: [-1, 0], ArrowRight: [1, 0] }[e.code];
  if (!dir) return false;
  if (tag === 'INPUT' && a.type === 'range' && dir[0] !== 0) return false;
  return moveFocus(root, dir[0], dir[1]);
}
// Gamepad navigation for whichever screen is on top. Call tick(dt) every frame.
export function createPadNav() {
  const prev = { up: false, down: false, left: false, right: false, use: false, dodge: false, menu: false };
  let rep = 0;
  const DIRS = { up: [0, -1], down: [0, 1], left: [-1, 0], right: [1, 0] };
  return {
    tick(dt) {
      const inp = G.input; if (!inp) return;
      const pad = inp.lastDevice === 'gamepad';
      const st = inp.stick; const top = G.ui?.top?.();
      let any = false;
      for (const k in prev) {
        let on = pad && inp.down(k);
        if (pad && k in DIRS && !on && st) { const [dx, dy] = DIRS[k]; on = (dx ? st.x * dx : st.y * dy) > 0.55; }
        const was = prev[k]; prev[k] = on;
        if (!pad) continue;
        if (k === 'menu') { if (on && !was) { if (top) { if (!closeSheet(top.el)) G.ui.back(); } else if (G.mode === 'play') G.ui.open('pause'); } continue; }
        if (!top) continue;
        if (k in DIRS) {
          if (on) { any = true; if (!was) { rep = 0.38; moveFocus(top.el, ...DIRS[k]); } else if ((rep -= dt) <= 0) { rep = 0.11; moveFocus(top.el, ...DIRS[k]); } }
        } else if (on && !was) {
          if (k === 'use') { const a = document.activeElement; if (a && top.el.contains(a)) a.click(); else moveFocus(top.el, 0, 1); }
          else if (k === 'dodge') { if (!closeSheet(top.el)) G.ui.back(); }
        }
      }
      if (!any) rep = 0;
    },
  };
}

// --- formatting ----------------------------------------------------------------------
export function fmtPlaytime(sec) {
  sec = Math.max(0, Math.floor(sec || 0)); const hh = Math.floor(sec / 3600), mm = Math.floor(sec / 60) % 60;
  return hh ? t('fmt.hm', { h: hh, m: mm }) : t('fmt.m', { m: Math.max(mm, sec > 0 ? 1 : 0) });
}
export function fmtAgo(ts) {
  if (!ts) return t('fmt.never');
  const d = (Date.now() - ts) / 1000;
  if (d < 60) return t('fmt.just_now');
  if (d < 3600) return t('fmt.min_ago', { n: Math.floor(d / 60) });
  if (d < 86400) return t('fmt.hour_ago', { n: Math.floor(d / 3600) });
  try { return new Date(ts).toLocaleDateString(getLang() === 'id' ? 'id-ID' : 'en-GB', { day: 'numeric', month: 'short', year: 'numeric' }); } catch (_) { return new Date(ts).toDateString(); }
}
export function fmtClock(ts) {
  try { return new Date(ts).toLocaleTimeString(getLang() === 'id' ? 'id-ID' : 'en-GB', { hour: '2-digit', minute: '2-digit' }); } catch (_) { return ''; }
}
export const SEASON_KEYS = ['season.spring', 'season.summer', 'season.autumn', 'season.winter'];
export const seasonName = i => t(SEASON_KEYS[((i | 0) % 4 + 4) % 4]);
// Human zone label for an id ('greenhaven', 'home', 'mine:emberdeep:12').
export function zoneLabel(id) {
  if (!id) return '';
  if (id.startsWith('mine:')) { const [, z, f] = id.split(':'); return t('menu.zone_mine', { zone: ZONES[z] ? tr(ZONES[z].name) : z, n: f }); }
  if (ZONES[id]) return tr(ZONES[id].name);
  const k = 'zone.' + id + '.name'; const s = t(k); if (s !== k) return s; missing.delete(k);
  if (id === 'home') return t('menu.zone_home');
  return id.charAt(0).toUpperCase() + id.slice(1);
}
export { num };

// Return keyboard/gamepad focus to the control that was last focused in screen `id` when a screen
// opened on top of it closes (e.g. main menu -> settings -> back). Call from the screen's build().
const focusWatch = new Set();
export function keepFocus(id, el) {
  el.addEventListener('focusin', e => { const tg = e.target; if (tg && tg.matches && tg.matches('button, [tabindex], input, select, textarea')) el._lastFocus = tg; });
  if (focusWatch.has(id)) return; focusWatch.add(id);
  events.on('ui:close', () => {
    const top = G.ui?.top?.(); if (!top || top.id !== id || G.input?.lastDevice === 'touch') return;
    const f = top.el._lastFocus;
    const tgt = f && f.isConnected && !f.disabled ? f : top.el.querySelector('button:not([disabled])');
    if (tgt) tgt.focus({ preventScroll: true });
  });
}
