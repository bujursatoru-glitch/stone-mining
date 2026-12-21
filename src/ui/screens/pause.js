// Pause menu: resume, journal / map shortcuts, settings, save now (shows the result),
// back to title (saves first; asks before leaving if the save failed).
import { registerScreen } from '../ui.js';
import { G } from '../../G.js';
import { t, num } from '../../i18n/i18n.js';
import { events } from '../../core/events.js';
import { saveGame } from '../../save/manager.js';
import { h, chrome, navKeys, iconImg, fmtPlaytime, fmtClock, seasonName, zoneLabel } from '../shell-kit.js';
import { keyName } from '../hud.js';

let saving = false;
function build() {
  const c = chrome({ title: t('pause.title'), icon: 'menu' });
  const s = G.state;
  const w = s?.world || {};
  const sum = h('div', { class: 'pause-sum' },
    h('span', {}, iconImg('home', 1), s?.name || ''),
    h('span', {}, iconImg('season_' + ((w.season | 0) % 4), 1), t('slots.day_season', { day: w.day ?? 1, season: seasonName(w.season | 0) })),
    h('span', {}, iconImg('map', 1), zoneLabel(G.zone?.id || s?.player?.zone)),
    h('span', {}, iconImg('coin', 1), num(s?.coins || 0)),
    h('span', {}, iconImg('clock', 1), t('slots.playtime', { t: fmtPlaytime(s?.playtime) })));
  const msg = h('div', { class: 'pause-save-msg', role: 'status', 'aria-live': 'polite' });
  if (s?.savedAt) msg.textContent = t('pause.last_saved', { time: fmtClock(s.savedAt) });
  const kh = a => { const k = (G.settings.keys[a] || [])[0]; return k ? keyName(k) : ''; };
  const b = (icon, label, onclick, cls = '', hint = '') => h('button', { class: 'btn ' + cls, type: 'button', onclick: () => { G.audio?.sfx?.('ui_click'); onclick(); } }, iconImg(icon, 2), h('span', { text: label }), hint ? h('span', { class: 'kbd', 'aria-hidden': 'true', text: hint }) : null);
  const saveBtn = b('save', t('pause.save'), () => doSave(msg, saveBtn));
  const nav = h('div', { class: 'pause-nav' },
    b('play', t('pause.resume'), () => G.ui.close('pause'), 'primary wide'),
    b('journal', t('pause.journal'), () => { G.ui.close('pause'); setTimeout(() => G.ui.open('journal'), 140); }, 'ghost', kh('journal')),
    b('map', t('pause.map'), () => { G.ui.close('pause'); setTimeout(() => G.ui.open('map'), 140); }, 'ghost', kh('map')),
    saveBtn,
    b('gear', t('pause.settings'), () => G.ui.open('settings')),
    b('lantern', t('pause.help'), () => G.ui.open('help', { tab: 'howto' })),
    b('home', t('pause.quit'), () => quit(msg), 'danger wide'));
  c.body.append(sum, nav, msg);
  return c.root;
}
async function doSave(msg, btn) {
  if (saving) return; saving = true; btn.disabled = true;
  msg.className = 'pause-save-msg'; msg.textContent = t('hud.saving');
  let ok = false; try { ok = await saveGame('manual'); } catch (_) { ok = false; }
  if (!ok && (G.txLock || 0) > 0) { await new Promise(r => setTimeout(r, 400)); try { ok = await saveGame('manual'); } catch (_) { ok = false; } }
  saving = false; btn.disabled = false;
  if (ok) { msg.className = 'pause-save-msg ok'; msg.textContent = t('pause.saved_at', { time: fmtClock(Date.now()) }); G.audio?.sfx?.('save'); }
  else { msg.className = 'pause-save-msg bad'; msg.textContent = t('pause.save_failed'); G.audio?.sfx?.('ui_error'); }
  return ok;
}
async function quit(msg) {
  if (saving) return;
  msg.className = 'pause-save-msg'; msg.textContent = t('pause.saving_quit');
  let ok = false; saving = true;
  try { ok = await saveGame('quit'); } catch (_) { ok = false; } finally { saving = false; }
  if (!ok) {
    const leave = await G.ui.dialog({ title: t('pause.quit_fail_title'), body: t('pause.quit_fail_body'), actions: [{ label: t('btn.cancel'), value: false, primary: true }, { label: t('pause.quit_anyway'), value: true, danger: true }], dismiss: false });
    if (!leave) { msg.className = 'pause-save-msg bad'; msg.textContent = t('pause.save_failed'); return; }
  }
  events.emit('game:quit', { saved: ok });
  // the router ignores an open() within 120 ms of a close: close our stack under the fade,
  // wait, then show the title (re-tried once if it was still refused)
  await G.ui.fade?.(1, 200);
  G.ui.closeAll();
  await new Promise(r => setTimeout(r, 130));
  await G.showMenu();
  if (!G.ui.isOpen('mainmenu')) { await new Promise(r => setTimeout(r, 140)); G.ui.open('mainmenu'); }
  G.ui.fade?.(0, 300);
}
registerScreen({
  id: 'pause', pause: true, modal: true,
  build,
  // start on "Resume" rather than the close button (keyboard / gamepad)
  onOpen(el) { if (G.input?.lastDevice !== 'touch') setTimeout(() => el.querySelector('.pause-nav .btn.primary')?.focus({ preventScroll: true }), 0); },
  onKey(e, el) { return navKeys(e, el); },
});
