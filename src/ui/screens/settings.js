// Settings (tabs): Grafis, Audio, Kontrol (key remap + touch layout editor), Aksesibilitas, Bahasa.
// Every change goes through setSetting() (persists + emits settings:changed); listeners in
// main.js / audio / FX / touch apply it live. The active tab survives language rebuilds.
import { registerScreen } from '../ui.js';
import { G } from '../../G.js';
import { t, getLang } from '../../i18n/i18n.js';
import { setSetting, DEFAULT_KEYS, DEFAULT_TOUCH } from '../../data/settings.js';
import { h, chrome, seg, toggle, slider, row, section, navKeys, iconImg, closeSheet } from '../shell-kit.js';
import { keyName } from '../hud.js';
import { TOUCH_BUTTONS, ensureTouchArt, applyLabelSides } from '../../platform/input/touch.js';
import { icon } from '../shell-icons.js';

const TABS = [
  { id: 'graphics', icon: 'monitor', label: 'set.tab_graphics' },
  { id: 'audio', icon: 'sound', label: 'set.tab_audio' },
  { id: 'controls', icon: 'keyboard', label: 'set.tab_controls' },
  { id: 'access', icon: 'eye', label: 'set.tab_access' },
  { id: 'lang', icon: 'globe', label: 'set.tab_lang' },
];
const KEY_ACTIONS = ['up', 'down', 'left', 'right', 'run', 'use', 'attack', 'dodge', 'interact', 'eat', 'inventory', 'map', 'journal', 'prevSlot', 'nextSlot', 'slot1', 'slot2', 'slot3', 'slot4', 'slot5', 'slot6', 'slot7', 'slot8'];
const RESERVED = new Set(['Escape', 'MetaLeft', 'MetaRight', 'ContextMenu', 'F5', 'F11', 'F12']);
const S = () => G.settings;
const click = () => G.audio?.sfx?.('ui_click');

// ---- audio preview (throttled) ----
let pvT = 0, ambT = 0;
function preview(key) {
  const now = performance.now(); if (now - pvT < 140) return; pvT = now;
  const A = G.audio; if (!A) return;
  if (key === 'music') return;                       // music keeps playing: the change is audible live
  if (key === 'ambience') {
    if (G.mode === 'menu') { A.ambience?.('forest'); clearTimeout(ambT); ambT = setTimeout(() => { if (G.mode === 'menu') A.ambience?.(null); }, 2600); }
    return;
  }
  A.sfx?.(key === 'ui' ? 'ui_click' : key === 'sfx' ? 'pick_metal' : 'coin');
}

function graphicsTab() {
  const desc = h('div', { class: 'set-desc', text: t('set.gfx_' + S().graphics) });
  return h('div', {},
    section(t('set.sec_quality'),
      row(t('set.graphics'), null, seg({ label: t('set.graphics'), value: S().graphics, options: ['low', 'medium', 'high'].map(v => ({ value: v, label: t('set.q_' + v) })), onChange: v => { setSetting('gfxAuto', false); setSetting('graphics', v); desc.textContent = t('set.gfx_' + v); } })),
      h('div', { class: 'set-row' }, desc),
      row(t('set.fps_cap'), t('set.fps_cap_d'), seg({ label: t('set.fps_cap'), value: S().fpsCap, options: [{ value: 30, label: '30' }, { value: 60, label: '60' }], onChange: v => setSetting('fpsCap', v) })),
      row(t('set.show_fps'), t('set.show_fps_d'), toggle({ checked: S().showFps, label: t('set.show_fps'), onChange: v => setSetting('showFps', v) }))),
    section(t('set.sec_view'),
      row(t('set.zoom'), t('set.zoom_d'), seg({ label: t('set.zoom'), value: S().pixelZoom | 0, options: [{ value: -1, label: t('set.zoom_far') }, { value: 0, label: t('set.zoom_normal') }, { value: 1, label: t('set.zoom_near') }], onChange: v => setSetting('pixelZoom', v) })),
      document.fullscreenEnabled ? row(t('set.fullscreen'), t('set.fullscreen_d'), h('button', { class: 'btn ghost small', type: 'button', onclick: async () => { click(); await G.display?.fullscreen?.(); } }, iconImg('fullscreen', 1), h('span', { text: t('set.fullscreen_toggle') }))) : null));
}
function audioTab() {
  const vol = (key, ico) => row(t('set.vol_' + key), t('set.vol_' + key + '_d'), h('div', { class: 'row', style: { flexWrap: 'nowrap' } }, iconImg(ico, 1.5),
    slider({ value: S()[key], min: 0, max: 1, step: .05, label: t('set.vol_' + key), onInput: v => { setSetting(key, Math.round(v * 100) / 100); preview(key); } })));
  return h('div', {},
    section(t('set.sec_volume'),
      row(t('set.sound_on'), t('set.sound_on_d'), toggle({ checked: !S().muted, label: t('set.sound_on'), onChange: v => { setSetting('muted', !v); G.audio?.unlock?.(); if (v) G.audio?.sfx?.('ui_click'); } })),
      vol('master', 'sound'), vol('music', 'music'), vol('sfx', 'pickaxe'), vol('ambience', 'leaf'), vol('ui', 'hand')),
    h('p', { class: 'set-note', text: t('set.audio_note') }));
}
function accessTab() {
  const pct = v => Math.round(v * 100) + '%';
  return h('div', {},
    section(t('set.sec_read'),
      row(t('set.text_size'), t('set.text_size_d'), slider({ value: S().textSize, min: .85, max: 1.4, step: .05, format: pct, label: t('set.text_size'), onChange: v => setSetting('textSize', Math.round(v * 100) / 100) })),
      row(t('set.ui_scale'), t('set.ui_scale_d'), slider({ value: S().uiScale, min: .8, max: 1.4, step: .05, format: pct, label: t('set.ui_scale'), onChange: v => setSetting('uiScale', Math.round(v * 100) / 100) })),
      row(t('set.cb_labels'), t('set.cb_labels_d'), toggle({ checked: S().colorblindLabels, label: t('set.cb_labels'), onChange: v => setSetting('colorblindLabels', v) }))),
    section(t('set.sec_comfort'),
      row(t('set.reduce_motion'), t('set.reduce_motion_d'), toggle({ checked: S().reduceMotion, label: t('set.reduce_motion'), onChange: v => setSetting('reduceMotion', v) })),
      row(t('set.shake'), t('set.shake_d'), toggle({ checked: S().screenShake, label: t('set.shake'), onChange: v => { setSetting('screenShake', v); if (v) G.camera?.shake?.(.3); } })),
      row(t('set.vibration'), navigator.vibrate ? t('set.vibration_d') : t('set.vibration_na'), toggle({ checked: S().vibration, label: t('set.vibration'), onChange: v => { setSetting('vibration', v); if (v) try { navigator.vibrate?.(30); } catch (_) { } } }))));
}
function langTab() {
  const card = (code, name, sample) => {
    const b = h('button', { class: 'lang-card', type: 'button', role: 'radio', lang: code, 'aria-checked': String(getLang() === code), onclick: () => { if (getLang() === code) return; click(); setSetting('lang', code); } }, h('b', { text: name }), h('span', { text: sample }));
    return b;
  };
  return h('div', {},
    section(t('set.sec_lang'),
      h('p', { class: 'set-note', text: t('set.lang_note') }),
      h('div', { class: 'lang-cards', role: 'radiogroup', 'aria-label': t('set.tab_lang') },
        card('id', 'Bahasa Indonesia', 'Gali urat yang hilang di bawah Greenhaven.'),
        card('en', 'English', 'Dig for the lost vein beneath Greenhaven.'))));
}

// ---- controls ----
function controlsTab(host) {
  const hint = h('div', { class: 'key-hint', role: 'status', 'aria-live': 'polite' });
  const keysBox = h('div', { class: 'keys' });
  let listening = null;   // {action, i, btn}
  const keys = () => ({ ...DEFAULT_KEYS, ...(S().keys || {}) });
  function renderKeys(flash) {
    keysBox.textContent = '';
    keysBox.append(h('div', { class: 'key-row', 'aria-hidden': 'true' }, h('span', { class: 'k-name muted', text: t('set.key_action') }), h('span', { class: 'muted', text: t('set.key_primary') }), h('span', { class: 'muted', text: t('set.key_alt') })));
    const K = keys();
    for (const a of KEY_ACTIONS) {
      const list = K[a] || [];
      const cells = [0, 1].map(i => {
        const code = list[i];
        const b = h('button', { class: 'key-btn' + (code ? '' : ' empty') + (flash && flash.a === a ? ' flash' : ''), type: 'button', 'aria-label': t('act.' + a) + ' ' + (i ? t('set.key_alt') : t('set.key_primary')) + ': ' + (code ? keyName(code) : t('set.key_none')), text: code ? keyName(code) : t('set.key_none') });
        b.addEventListener('click', () => { click(); startListen(a, i, b); });
        b.addEventListener('contextmenu', e => { e.preventDefault(); clearKey(a, i); });
        return b;
      });
      keysBox.append(h('div', { class: 'key-row' }, h('span', { class: 'k-name', text: t('act.' + a) }), ...cells));
    }
  }
  function startListen(a, i, b) {
    stopListen();
    listening = { a, i, b }; b.classList.add('listening'); b.textContent = t('set.key_press');
    hint.textContent = t('set.key_listening', { action: t('act.' + a) });
  }
  function stopListen() { if (listening) { listening.b.classList.remove('listening'); listening = null; renderKeys(); } }
  function commit(K, note, flash) { setSetting('keys', K); G.input?.rebuildKeys?.(); hint.textContent = note || ''; listening = null; renderKeys(flash); }
  function clearKey(a, i) { const K = structuredClone(keys()); const l = (K[a] || []).slice(); l.splice(i, 1); K[a] = l; commit(K, t('set.key_cleared', { action: t('act.' + a) })); }
  function assign(code) {
    const { a, i } = listening;
    if (RESERVED.has(code)) { hint.textContent = t('set.key_reserved', { key: keyName(code) }); G.audio?.sfx?.('ui_error'); return; }
    const K = structuredClone(keys());
    const mine = (K[a] || []).slice(); const prev = mine[i];
    let note = '', flash = null;
    for (const b of KEY_ACTIONS) {
      if (b === a) continue; const l = K[b] || []; const j = l.indexOf(code);
      if (j >= 0) {
        const nl = l.slice(); if (prev) nl[j] = prev; else nl.splice(j, 1); K[b] = nl;
        note = prev ? t('set.key_swapped', { key: keyName(code), other: t('act.' + b), prev: keyName(prev) }) : t('set.key_moved', { key: keyName(code), other: t('act.' + b) });
        flash = { a: b };
      }
    }
    const dup = mine.indexOf(code); if (dup >= 0 && dup !== i) mine.splice(dup, 1);
    mine[Math.min(i, mine.length)] = code; K[a] = mine.filter(Boolean);
    G.audio?.sfx?.('ui_tab');
    commit(K, note || t('set.key_set', { action: t('act.' + a), key: keyName(code) }), flash);
  }
  host._keyCapture = e => {
    if (!listening) return false;
    if (e.code === 'Backspace' || e.code === 'Delete') { const { a, i } = listening; listening = null; clearKey(a, i); return true; }
    if (e.repeat) return true;
    assign(e.code); return true;
  };
  host._cancelCapture = () => { if (!listening) return false; stopListen(); hint.textContent = t('set.key_cancel'); return true; };
  renderKeys();
  const tc = S().touch;
  const sizeSl = slider({ value: tc.size, min: .7, max: 1.4, step: .05, format: v => Math.round(v * 100) + '%', label: t('set.touch_size'), onChange: v => setSetting('touch.size', Math.round(v * 100) / 100) });
  const opSl = slider({ value: tc.opacity, min: .3, max: 1, step: .05, format: v => Math.round(v * 100) + '%', label: t('set.touch_opacity'), onChange: v => setSetting('touch.opacity', Math.round(v * 100) / 100) });
  const kb = section(t('set.sec_keyboard'),
      h('p', { class: 'set-note', text: t('set.keys_note') }), hint, keysBox,
      h('div', { class: 'row', style: { marginTop: '10px' } },
        h('button', { class: 'btn ghost small', type: 'button', onclick: async () => { click(); const ok = await G.ui.dialog({ title: t('set.keys_reset'), body: t('set.keys_reset_q'), actions: [{ label: t('btn.cancel'), value: false }, { label: t('set.reset'), value: true, danger: true }], dismiss: false }); if (ok) commit(structuredClone(DEFAULT_KEYS), t('set.keys_reset_done')); } }, iconImg('arrow_left', 1), h('span', { text: t('set.keys_reset') }))));
  const touchSec = section(t('set.sec_touch'),
      row(t('set.touch_layout'), t('set.touch_layout_d'), h('button', { class: 'btn primary small', type: 'button', onclick: () => { click(); openEditor(host); } }, iconImg('touch', 1), h('span', { text: t('set.touch_edit') }))),
      row(t('set.joystick'), t('set.joystick_d'), seg({ label: t('set.joystick'), value: tc.joystick, options: [{ value: 'floating', label: t('set.joy_floating') }, { value: 'fixed', label: t('set.joy_fixed') }], onChange: v => setSetting('touch.joystick', v) })),
      row(t('set.touch_size'), null, sizeSl),
      row(t('set.touch_opacity'), null, opSl),
      row(t('set.autorun'), t('set.autorun_d'), toggle({ checked: S().autoRun, label: t('set.autorun'), onChange: v => setSetting('autoRun', v) })));
  const padSec = section(t('set.sec_pad'), h('p', { class: 'set-note', text: t('set.pad_note') }));
  // touch players see their controls first; keyboard players get the key table first
  const touchFirst = !!G.touch?.shown || matchMedia('(pointer: coarse)').matches;
  return touchFirst ? h('div', {}, touchSec, kb, padSec) : h('div', {}, kb, touchSec, padSec);
}

// Full-screen drag editor for the touch controls (positions are fractions of the viewport).
function openEditor(host) {
  ensureTouchArt();
  closeEditor(host);
  const tc = structuredClone(S().touch);
  const area = h('div', { class: 'tle', role: 'dialog', 'aria-label': t('set.touch_layout') });
  area.style.setProperty('--tc-size', tc.size);
  const bg = h('div', { class: 'tle-bg' }), grid = h('div', { class: 'tle-grid' });
  try { if (G.mode === 'play' && G.display?.canvas) area.style.setProperty('--tle-shot', `url(${G.display.canvas.toDataURL('image/jpeg', .6)})`); } catch (_) { }
  const ctrls = [];
  const stick = h('div', { class: 'tc-stick', 'data-a': 'stick', 'data-mode': 'fixed', title: t('tc.stick') }, h('div', { class: 'tc-knob' }));
  ctrls.push(stick);
  for (const b of TOUCH_BUTTONS) { const e = h('div', { class: 'tc-btn', 'data-a': b.a, title: t(b.label) }, h('img', { alt: '', src: icon(b.icon, 3) }), h('span', { class: 'tc-lbl', text: t(b.label) })); ctrls.push(e); }
  const btnMap = {}; for (const e of ctrls) btnMap[e.dataset.a] = e;
  const sides = () => applyLabelSides(btnMap, tc.pos, tc.size, area.clientWidth || innerWidth, area.clientHeight || innerHeight);
  const placeAll = () => { for (const e of ctrls) { const p = tc.pos[e.dataset.a] || [.5, .5]; e.style.left = (p[0] * 100) + '%'; e.style.top = (p[1] * 100) + '%'; } area.style.setProperty('--tc-size', tc.size); sides(); for (const e of ctrls) e.style.opacity = tc.opacity; };
  for (const e of ctrls) {
    e.addEventListener('pointerdown', ev => {
      ev.preventDefault(); try { e.setPointerCapture(ev.pointerId); } catch (_) { } e.classList.add('dragging');
      const r = area.getBoundingClientRect();
      const mv = m => { const x = Math.max(.04, Math.min(.96, (m.clientX - r.left) / r.width)), y = Math.max(.08, Math.min(.96, (m.clientY - r.top) / r.height)); tc.pos[e.dataset.a] = [Math.round(x * 1000) / 1000, Math.round(y * 1000) / 1000]; e.style.left = (x * 100) + '%'; e.style.top = (y * 100) + '%'; };
      const up = () => { e.classList.remove('dragging'); sides(); e.removeEventListener('pointermove', mv); e.removeEventListener('pointerup', up); e.removeEventListener('pointercancel', up); setSetting('touch.pos.' + e.dataset.a, tc.pos[e.dataset.a]); G.audio?.sfx?.('ui_tab'); };
      e.addEventListener('pointermove', mv); e.addEventListener('pointerup', up); e.addEventListener('pointercancel', up);
    });
  }
  const bar = h('div', { class: 'tle-bar panel slate' },
    h('span', { class: 'lbl', text: t('set.touch_size') }),
    slider({ value: tc.size, min: .7, max: 1.4, step: .05, format: v => Math.round(v * 100) + '%', label: t('set.touch_size'), onInput: v => { tc.size = Math.round(v * 100) / 100; placeAll(); }, onChange: v => setSetting('touch.size', Math.round(v * 100) / 100) }),
    h('span', { class: 'lbl', text: t('set.touch_opacity') }),
    slider({ value: tc.opacity, min: .3, max: 1, step: .05, format: v => Math.round(v * 100) + '%', label: t('set.touch_opacity'), onInput: v => { tc.opacity = Math.round(v * 100) / 100; placeAll(); }, onChange: v => setSetting('touch.opacity', Math.round(v * 100) / 100) }),
    h('button', { class: 'btn ghost small', type: 'button', onclick: async () => { click(); const d = structuredClone(DEFAULT_TOUCH); tc.pos = d.pos; tc.size = d.size; tc.opacity = d.opacity; setSetting('touch', { ...structuredClone(S().touch), pos: d.pos, size: d.size, opacity: d.opacity }); placeAll(); } }, iconImg('arrow_left', 1), h('span', { text: t('set.reset') })),
    h('button', { class: 'btn primary small', type: 'button', onclick: () => { click(); closeEditor(host); } }, iconImg('check', 1), h('span', { text: t('set.done') })));
  const tip = h('div', { class: 'tle-tip', text: t('set.touch_tip') });
  area.append(bg, grid, ...ctrls, bar, tip);
  placeAll();
  host.append(area); host._editor = area; sides();
  setTimeout(() => bar.querySelector('.btn.primary')?.focus({ preventScroll: true }), 30);
}
function closeEditor(host) { if (host._editor) { host._editor.remove(); host._editor = null; host.querySelector('.set-pane .btn.primary')?.focus?.({ preventScroll: true }); return true; } return false; }

function build(params = {}) {
  const c = chrome({ title: t('set.title'), icon: 'gear' });
  const root = c.root;
  const tabs = h('div', { class: 'set-tabs', role: 'tablist', 'aria-orientation': 'vertical' });
  const pane = h('div', { class: 'set-pane scroll', role: 'tabpanel' });
  const tabBtns = TABS.map(tb => {
    const b = h('button', { class: 'tab', type: 'button', role: 'tab', id: 'tab-' + tb.id, 'aria-selected': 'false', 'aria-controls': 'set-pane' }, iconImg(tb.icon, 1.5), h('span', { text: t(tb.label) }));
    b.addEventListener('click', () => { if (params.tab !== tb.id) { G.audio?.sfx?.('ui_tab'); show(tb.id); } });
    return b;
  });
  tabs.append(...tabBtns); pane.id = 'set-pane';
  function show(id) {
    params.tab = id; root._keyCapture = null; root._cancelCapture = null;
    for (const b of tabBtns) b.setAttribute('aria-selected', String(b.id === 'tab-' + id));
    pane.setAttribute('aria-labelledby', 'tab-' + id);
    pane.textContent = ''; pane.scrollTop = 0;
    const f = { graphics: graphicsTab, audio: audioTab, controls: () => controlsTab(root), access: accessTab, lang: langTab }[id] || graphicsTab;
    pane.append(f());
  }
  // body without the generic scroll: the pane scrolls on its own
  c.body.classList.remove('scroll'); c.body.style.padding = '0'; c.body.style.display = 'flex'; c.body.style.minHeight = '0'; c.body.style.flex = '1';
  c.body.append(h('div', { class: 'set-layout', style: { flex: '1' } }, tabs, pane));
  show(TABS.some(x => x.id === params.tab) ? params.tab : (G.input?.lastDevice === 'touch' && !params.tab ? 'graphics' : 'graphics'));
  if (params.editor) setTimeout(() => openEditor(root), 0);
  return root;
}

registerScreen({
  id: 'settings', pause: true, modal: true,
  build,
  onOpen(el) { const sel = el.querySelector('.tab[aria-selected=true]'); if (sel && G.input?.lastDevice !== 'touch') sel.focus({ preventScroll: true }); },
  onBack(el) { if (el._cancelCapture && el._cancelCapture()) return true; if (closeEditor(el)) return true; if (closeSheet(el)) return true; return false; },
  onKey(e, el) {
    if (el._keyCapture && el._keyCapture(e)) return true;
    // tab switching with Q/E style shoulder keys (PageUp/PageDown)
    if (e.code === 'PageDown' || e.code === 'PageUp') { const tabs = [...el.querySelectorAll('.tab')]; const i = tabs.findIndex(b => b.getAttribute('aria-selected') === 'true'); const n = tabs[(i + (e.code === 'PageDown' ? 1 : -1) + tabs.length) % tabs.length]; n.click(); n.focus(); return true; }
    return navKeys(e, el);
  },
});
