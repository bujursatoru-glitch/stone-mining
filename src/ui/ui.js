// UI core: screen router (stack), toasts, dialogs, fades, loading, interaction prompt.
// Screens are registered by modules in src/ui/screens/*.js:
//   registerScreen({ id, pause: true, modal: true, className, build(params) -> HTMLElement,
//                    onOpen?(el, params), onClose?(el), update?(dt), onKey?(e) -> bool })
// The router guarantees: one instance per id, consistent Back/Escape, no double opens,
// gameplay paused while a pausing screen is open, focus moved into the screen.
import { G } from '../G.js';
import { t } from '../i18n/i18n.js';
import { events } from '../core/events.js';
import { log } from '../core/log.js';

const screens = new Map();
export function registerScreen(def) { screens.set(def.id, { pause: true, modal: true, ...def }); }
export const h = (tag, attrs = {}, ...kids) => {
  const el = document.createElement(tag);
  for (const k in attrs) {
    const v = attrs[k]; if (v == null || v === false) continue;
    if (k === 'class') el.className = v; else if (k === 'text') el.textContent = v; else if (k === 'html') el.innerHTML = v;
    else if (k.startsWith('on')) el.addEventListener(k.slice(2), v); else if (k === 'style' && typeof v === 'object') Object.assign(el.style, v);
    else el.setAttribute(k, v === true ? '' : v);
  }
  for (const c of kids.flat()) if (c != null && c !== false) el.append(c.nodeType ? c : document.createTextNode(String(c)));
  return el;
};

export function createUI(root) {
  const layer = h('div', { id: 'screens' }); root.append(layer);
  const toasts = h('div', { id: 'toasts', 'aria-live': 'polite' }); root.append(toasts);
  const fadeEl = h('div', { id: 'fade' }); root.append(fadeEl);
  const loadEl = h('div', { id: 'loading' }, h('div', { class: 'spinner' }), h('span', { text: t('loading') })); root.append(loadEl);
  const promptEl = h('div', { id: 'prompt' }); root.append(promptEl);
  const stack = []; let lastNav = 0;
  const ui = {
    root, stack,
    isOpen: id => id ? stack.some(s => s.id === id) : stack.length > 0,
    top: () => stack[stack.length - 1] || null,
    open(id, params = {}) {
      const def = screens.get(id); if (!def) { log.warn('no screen ' + id); return null; }
      if (performance.now() - lastNav < 120) return null; lastNav = performance.now();
      if (ui.isOpen(id)) { ui.closeTo(id); return ui.top().el; }
      let el; try { el = def.build(params); } catch (e) { log.error('screen build ' + id, e); return null; }
      el.classList.add('screen', 'screen-' + id); if (def.className) el.classList.add(...def.className.split(' '));
      el.setAttribute('role', def.modal ? 'dialog' : 'region'); el.dataset.screen = id;
      layer.append(el); const entry = { id, def, el, params }; stack.push(entry);
      requestAnimationFrame(() => el.classList.add('in'));
      def.onOpen && def.onOpen(el, params);
      const f = el.querySelector('[autofocus], button, [tabindex]'); if (f && G.input?.lastDevice !== 'touch') f.focus({ preventScroll: true });
      ui.syncPause(); G.audio?.sfx('ui_open'); events.emit('ui:open', { id }); return el;
    },
    close(id) {
      const i = id ? stack.findIndex(s => s.id === id) : stack.length - 1; if (i < 0) return;
      const [entry] = stack.splice(i, 1); lastNav = performance.now();
      entry.def.onClose && entry.def.onClose(entry.el);
      entry.el.classList.remove('in'); entry.el.classList.add('out');
      setTimeout(() => entry.el.remove(), 160);
      ui.syncPause(); G.audio?.sfx('ui_close'); events.emit('ui:close', { id: entry.id });
    },
    // Rebuild every open screen in place (e.g. after a language change); keeps the stack and params.
    refresh() {
      for (const entry of stack) {
        let el; try { el = entry.def.build(entry.params); } catch (e) { log.error('screen rebuild ' + entry.id, e); continue; }
        el.classList.add('screen', 'screen-' + entry.id, 'in'); if (entry.def.className) el.classList.add(...entry.def.className.split(' '));
        el.setAttribute('role', entry.def.modal ? 'dialog' : 'region'); el.dataset.screen = entry.id;
        entry.def.onClose && entry.def.onClose(entry.el);
        entry.el.replaceWith(el); entry.el = el;
        entry.def.onOpen && entry.def.onOpen(el, entry.params);
      }
      loadEl.querySelector('span').textContent = t('loading');
    },
    closeTo(id) { while (stack.length && ui.top().id !== id) ui.close(); },
    closeAll() { while (stack.length) ui.close(); },
    back() { const top = ui.top(); if (!top) return false; if (top.def.onBack && top.def.onBack(top.el) === true) return true; if (top.def.noBack) return true; ui.close(); return true; },
    toggle(id, params) { if (ui.isOpen(id)) ui.close(id); else ui.open(id, params); },
    syncPause() { G.paused = stack.some(s => s.def.pause); document.body.classList.toggle('ui-open', stack.some(s => s.def.modal)); },
    update(dt) { for (const s of stack) s.def.update && s.def.update(dt, s.el); },
    toast(text, { icon = null, rarity = null, ms = 2200, kind = '' } = {}) {
      const el = h('div', { class: 'toast ' + kind + (rarity ? ' r-' + rarity : '') }, icon ? h('img', { src: icon, alt: '' }) : null, h('span', { text }));
      toasts.append(el); while (toasts.children.length > 4) toasts.firstChild.remove();
      requestAnimationFrame(() => el.classList.add('in'));
      setTimeout(() => { el.classList.add('out'); setTimeout(() => el.remove(), 250); }, ms);
      return el;
    },
    // Modal confirm dialog. actions: [{label, value, primary, danger}] -> Promise(value)
    dialog({ title = '', body = '', actions = [{ label: t('btn.ok'), value: true, primary: true }], dismiss = null } = {}) {
      return new Promise(res => {
        const id = 'dialog'; let done = false;
        // A choice here is a deliberate decision, not a double tap: clear the nav debounce so the caller can open
        // the screen it leads to (forge "Upgrade tools", bin "Choose", museum "Ore book") straight away.
        const finish = v => { if (done) return; done = true; ui.close(id); lastNav = 0; res(v); };
        registerScreen({ id, pause: true, modal: true, build: () => h('div', { class: 'dialog-wrap' },
          h('div', { class: 'panel dialog' }, title ? h('h2', { text: title }) : null,
            typeof body === 'string' ? h('p', { text: body }) : body,
            h('div', { class: 'row actions' }, actions.map(a => h('button', { class: 'btn' + (a.primary ? ' primary' : '') + (a.danger ? ' danger' : ''), onclick: () => finish(a.value) }, a.label))))),
          onBack: () => { finish(dismiss); return true; } });
        lastNav = 0; ui.open(id);
      });
    },
    fade(to, ms = 220) { return new Promise(res => { fadeEl.style.transitionDuration = ms + 'ms'; fadeEl.style.opacity = to; fadeEl.classList.toggle('on', to > 0); setTimeout(res, ms + 20); }); },
    loading(on, text) { loadEl.classList.toggle('on', !!on); if (text) loadEl.querySelector('span').textContent = text; },
    // Interaction prompt near the target (DOM, follows the world position)
    prompt(target) {
      if (!target || G.mode !== 'play' || G.paused) { promptEl.classList.remove('on'); G.touch?.hint(null); return; }
      const key = target.promptKey || target.def?.prompt || 'prompt.inspect';
      const label = target.promptText ? target.promptText() : t(key);
      if (promptEl.textContent !== label) promptEl.textContent = label;
      const p = G.display.worldToCSS(target.x, target.y - (target.promptH || target.def?.promptH || 26));
      promptEl.style.transform = `translate(${Math.round(p.x)}px, ${Math.round(p.y)}px) translate(-50%, -100%)`;
      promptEl.classList.add('on'); G.touch?.hint('interact');
    },
  };
  // Escape / menu key: back navigation, else open pause menu during play
  G.input.onKey(e => {
    if (e.code === 'Escape' || (G.settings.keys.menu || []).includes(e.code)) {
      if (ui.stack.length) { ui.back(); return true; }
      if (G.mode === 'play') { ui.open('pause'); return true; }
    }
    const top = ui.top(); if (top && top.def.onKey && top.def.onKey(e, top.el) === true) return true;
    if (top && top.def.modal && !['inventory', 'map', 'journal'].some(k => (G.settings.keys[k] || []).includes(e.code))) return false;
    return false;
  });
  return ui;
}
