// Contextual tutorial hints (owner: SYS story). Short, non-blocking cards above the quickbar, each shown
// once per save (state.story.hints). Wording follows the active input device (keyboard / touch /
// gamepad) and the player's own key bindings. Strings: src/i18n/strings/tutorial.js.
import { G } from '../G.js';
import { t } from '../i18n/i18n.js';
import { DEFAULT_KEYS } from '../data/settings.js';

const SHOW = 7.5;            // seconds a hint stays up (paused while a modal screen is open)
let el = null, txt = null, bar = null, cur = null;
const queue = [];

const CSS = `
#sm-hint { position: absolute; left: 50%; bottom: calc(92px + var(--safe-b, 0px)); z-index: 5; transform: translate(-50%, 10px);
  display: flex; align-items: center; gap: 10px; max-width: min(560px, calc(100% - 32px)); padding: 8px 12px 10px 10px;
  background: rgba(26, 20, 36, .95); border: 2px solid var(--amber, #e0a43a); box-shadow: 0 0 0 2px var(--ink, #1a1420), 0 4px 0 rgba(0,0,0,.35);
  color: var(--text, #fff4e0); font-family: var(--font); font-size: var(--fs-sm, .875rem); line-height: 1.3; opacity: 0; pointer-events: none;
  transition: opacity 180ms cubic-bezier(.2,.8,.3,1), transform 180ms cubic-bezier(.2,.8,.3,1); zoom: var(--ui-scale, 1); }
#sm-hint.on { opacity: 1; transform: translate(-50%, 0); pointer-events: auto; }
#sm-hint .ic { flex: none; width: 26px; height: 26px; display: grid; place-items: center; background: var(--amber, #e0a43a); color: var(--ink, #1a1420);
  font-weight: 700; font-size: 1rem; box-shadow: inset -2px -2px 0 rgba(0,0,0,.25), inset 2px 2px 0 rgba(255,255,255,.3); }
#sm-hint .tx b { color: var(--amber-hi, #ffd877); font-weight: 400; }
#sm-hint .tx kbd { display: inline-block; min-width: 1.4em; padding: 0 4px; margin: 0 1px; text-align: center; font-family: inherit; font-size: .92em;
  color: var(--ink, #1a1420); background: var(--paper, #ecdcb4); box-shadow: inset 0 -2px 0 var(--paper-lo, #d9bf90); }
#sm-hint .x { flex: none; align-self: flex-start; width: 28px; height: 28px; margin: -4px -6px -4px 2px; border: 0; background: none; color: var(--muted, #a99db6);
  font: inherit; font-size: 1.1rem; cursor: pointer; }
#sm-hint .x:hover, #sm-hint .x:focus-visible { color: var(--text, #fff4e0); outline: none; }
#sm-hint .bar { position: absolute; left: 0; bottom: 0; height: 2px; width: 100%; background: var(--amber, #e0a43a); transform-origin: 0 50%; opacity: .7; }
body.ui-open #sm-hint, body.cinematic #sm-hint { opacity: 0; pointer-events: none; }
@media (max-height: 460px) { #sm-hint { bottom: calc(78px + var(--safe-b, 0px)); } }
`;

function build() {
  if (el || typeof document === 'undefined') return;
  const st = document.createElement('style'); st.id = 'sm-hint-css'; st.textContent = CSS; document.head.append(st);
  el = document.createElement('div'); el.id = 'sm-hint'; el.setAttribute('role', 'status'); el.setAttribute('aria-live', 'polite');
  const ic = document.createElement('span'); ic.className = 'ic'; ic.textContent = '?';
  txt = document.createElement('span'); txt.className = 'tx';
  const x = document.createElement('button'); x.className = 'x'; x.type = 'button'; x.textContent = '×';
  x.addEventListener('click', e => { e.stopPropagation(); G.audio?.sfx('ui_click'); dismiss(); });
  bar = document.createElement('span'); bar.className = 'bar';
  el.append(ic, txt, x, bar);
  (G.ui?.root || document.body).append(el);
}

// Pretty key label: KeyE -> E, ArrowUp -> ↑, ShiftLeft -> Shift
function keyLabel(action) {
  const k = (G.settings?.keys?.[action] || DEFAULT_KEYS[action] || [])[0]; if (!k) return '?';
  if (k.startsWith('Key')) return k.slice(3);
  if (k.startsWith('Digit')) return k.slice(5);
  const map = { ArrowUp: '↑', ArrowDown: '↓', ArrowLeft: '←', ArrowRight: '→', ShiftLeft: 'Shift', ShiftRight: 'Shift', ControlLeft: 'Ctrl', Space: 'Space', Enter: 'Enter', Escape: 'Esc', Tab: 'Tab' };
  return map[k] || k;
}
const esc = s => String(s).replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
function device() {
  const d = G.input?.lastDevice;
  if (d === 'touch') return 'touch';
  if (d === 'gamepad') return 'pad';
  if (d !== 'mouse' && d !== 'keyboard' && typeof matchMedia === 'function' && matchMedia('(pointer: coarse)').matches) return 'touch';
  return 'kb';
}
function render(id) {
  const KEYS = ['up', 'down', 'left', 'right', 'run', 'use', 'attack', 'dodge', 'interact', 'inventory', 'map', 'journal', 'eat'];
  const vars = {}; for (const a of KEYS) vars[a] = '\u0001' + a + '\u0002';
  let s = esc(t('tut.' + id + '.' + device(), vars));
  s = s.replace(/\u0001(\w+)\u0002/g, (m, a) => '<kbd>' + esc(keyLabel(a)) + '</kbd>').replace(/\*([^*]+)\*/g, '<b>$1</b>');
  return s;
}

function seen() { const s = G.state; if (!s) return null; s.story ??= {}; return (s.story.hints ??= []); }
function show(h) {
  build(); if (!el) return;
  cur = { id: h.id, t: h.sec || SHOW, max: h.sec || SHOW, until: h.until || null };
  txt.innerHTML = render(h.id);
  el.querySelector('.x').setAttribute('aria-label', t('tut.dismiss'));
  el.classList.add('on');
  bar.style.transform = 'scaleX(1)';
  G.audio?.sfx('ui_hover', { pitch: 1.25, vol: 0.6 });
}
function dismiss() {
  cur = null; if (el) el.classList.remove('on');
}

export const hints = {
  // Queue a hint (once per save). opts: { until: () => bool (auto-dismiss when true), sec, force,
  //   when: () => bool (only show while true), defer: keep waiting while `when` is false instead of dropping }
  hint(id, opts = {}) {
    const list = seen(); if (!list) return false;
    if (!opts.force && list.includes(id)) return false;
    if (cur?.id === id || queue.some(q => q.id === id)) return false;
    if (!list.includes(id)) list.push(id);
    // The newest hint is the most relevant one (it matches what the player just did): it goes to the
    // front, and a hint that has already been readable for a while makes way for it.
    queue.unshift({ id, ...opts });
    while (queue.length > 4) { const d = queue.pop(); const k = list.indexOf(d.id); if (k >= 0) list.splice(k, 1); }   // dropped: may show again later
    if (cur && cur.max - cur.t > 2.2) cur.t = Math.min(cur.t, 0.35);
    return true;
  },
  seen(id) { return !!seen()?.includes(id); },
  get current() { return cur ? cur.id : null; },
  dismiss,
  reset() { queue.length = 0; dismiss(); },
  // Re-render on language/device change
  refresh() { if (cur && txt) txt.innerHTML = render(cur.id); },
  update(dt) {
    if (!G.state) { if (cur || queue.length) hints.reset(); return; }
    const blocked = G.mode !== 'play' || G.paused || (G.ui?.stack?.length > 0);
    if (cur) {
      if (cur.until && safe(cur.until)) cur.t = Math.min(cur.t, 0.6);
      if (!blocked) {
        cur.t -= dt;
        bar.style.transform = 'scaleX(' + Math.max(0, cur.t / cur.max).toFixed(3) + ')';
        if (cur.t <= 0) dismiss();
      }
      return;
    }
    if (blocked || !queue.length) return;
    const next = queue.shift();
    if (next.until && safe(next.until)) return;    // already done: skip silently
    if (next.when && !safe(next.when)) {
      if (next.defer) queue.push(next);              // wrong place for it right now (e.g. a town hint in a mine): wait
      return;                                        // otherwise no longer relevant (e.g. the player left the mine)
    }
    show(next);
  },
};
function safe(fn) { try { return !!fn(); } catch (_) { return false; } }
