// Main menu: animated title scene (src/ui/menu-scene.js) + pixel logo + menu.
// Lanjutkan (most recent slot; disabled with a reason when there is none), Main Baru,
// Muat, Pengaturan, Kredit; language + fullscreen in the footer. Audio unlocks on the
// first click/key. Keyboard (arrows/Enter) and gamepad (via the HUD pad navigator) work.
import { registerScreen } from '../ui.js';
import { G } from '../../G.js';
import { t, getLang } from '../../i18n/i18n.js';
import { setSetting } from '../../data/settings.js';
import { h, navKeys, iconImg, fmtAgo, zoneLabel } from '../shell-kit.js';
import { createMenuScene } from '../menu-scene.js';
import { paintLogo } from '../shell-logo.js';
import { installShellArt } from '../shell-art.js';
import { mostRecent, loadAndPlay } from '../shell-saves.js';
import { P } from '../../art/palette.js';
import { events } from '../../core/events.js';

const VERSION = '0.1.0';
// The scene outlives a language rebuild (ui.refresh): kept at module level, disposed when the menu really closes.
let scene = null, sceneCanvas = null, disposeT = 0;
let logoBase = null, logoVein = null;
let busy = false;

function ensureScene() {
  clearTimeout(disposeT);
  if (!scene) { sceneCanvas = h('canvas', { class: 'mm-scene', 'aria-hidden': 'true' }); scene = createMenuScene(sceneCanvas); sceneCanvas.scene = scene; }
  return sceneCanvas;
}
function logoEl() {
  if (G.atlas?.has?.('ui:logo')) { const s = G.atlas.get('ui:logo'); const i = h('img', { alt: 'STONE MINING', src: G.atlas.dataURL('ui:logo', 1), draggable: 'false' }); i.dataset.w = s.w; i.dataset.h = s.h; return i; }
  if (!logoBase) { const p = paintLogo(); logoVein = p.vein || []; logoBase = p.toCanvas(); }
  const c = h('canvas', { width: logoBase.width, height: logoBase.height, role: 'img', 'aria-label': 'STONE MINING' });
  c.getContext('2d').drawImage(logoBase, 0, 0); c.dataset.w = logoBase.width; c.dataset.h = logoBase.height;
  return c;
}
function sizeLogo(el) {
  const w = +el.dataset.w || 120, hh = +el.dataset.h || 60;
  // effective zoom of the menu wrapper (ui scale, plus the large-display boost from css/ui.css)
  const wrap = el.closest('.mm-wrap'); const us = (wrap && wrap.isConnected && parseFloat(getComputedStyle(wrap).zoom)) || G.settings?.uiScale || 1;
  const k = Math.max(2, Math.min(6, Math.floor(Math.min(innerWidth * .4 / us / w, innerHeight * (innerHeight <= 520 ? .25 : .3) / us / hh))));
  el.style.width = (w * k) + 'px'; el.style.height = (hh * k) + 'px';
}

function build() {
  installShellArt();
  const cv = ensureScene();
  const logo = logoEl();
  const note = h('span', { class: 'mm-note', text: t('menu.checking') });
  const btn = (id, icon, label, onclick, extra) => h('button', { class: 'btn mm-btn', type: 'button', id: 'mm-' + id, onclick }, iconImg(icon, 2), h('span', { class: 'mm-txt' }, h('span', { text: label }), extra || null));
  const cont = btn('continue', 'play', t('menu.continue'), () => doContinue(), note);
  cont.disabled = true;
  const btnNew = btn('new', 'plus', t('menu.new'), () => { unlock(); G.ui.open('saveslots', { mode: 'new' }); });
  const nav = h('nav', { class: 'mm-nav', 'aria-label': t('menu.nav') },
    cont, btnNew,
    btn('load', 'book', t('menu.load'), () => { unlock(); G.ui.open('saveslots', { mode: 'load' }); }),
    btn('settings', 'gear', t('menu.settings'), () => { unlock(); G.ui.open('settings'); }),
    btn('help', 'lantern', t('menu.help'), () => { unlock(); G.ui.open('help'); }),
    btn('credits', 'scroll', t('menu.credits'), () => { unlock(); G.ui.open('credits'); }));
  const other = getLang() === 'id' ? 'en' : 'id';
  const langBtn = h('button', { class: 'btn ghost small', type: 'button', lang: other, title: t('menu.lang_tip'), onclick: () => { unlock(); G.audio?.sfx?.('ui_click'); setSetting('lang', other); } }, iconImg('globe', 1), h('span', { text: other === 'en' ? 'English' : 'Bahasa Indonesia' }));
  const fsBtn = document.fullscreenEnabled ? h('button', { class: 'btn ghost small', type: 'button', onclick: async () => { unlock(); G.audio?.sfx?.('ui_click'); await G.display?.fullscreen?.(); } }, iconImg('fullscreen', 1), h('span', { text: t('menu.fullscreen') })) : null;
  const el = h('div', { class: 'mm' },
    cv, h('div', { class: 'mm-shade' }),
    h('div', { class: 'mm-wrap' },
      h('div', { class: 'mm-logo' }, logo, h('div', { class: 'mm-sub', text: t('game.subtitle') })),
      nav),
    h('div', { class: 'mm-foot' }, h('span', { class: 'ver', text: 'v' + VERSION }), h('span', { class: 'ver', text: t('menu.studio') }), h('span', { class: 'spacer' }), langBtn, fsBtn));
  el._parts = { cont, note, btnNew, logo, nav };
  refreshContinue(el, true);
  return el;
}
// Continue target: the most recent slot. Re-checked whenever the menu is on top again
// (a save may have been imported, deleted or restored from the cloud in the slot screen).
let rcSeq = 0;
function refreshContinue(el, initial) {
  const k = ++rcSeq;
  mostRecent().then(best => {
    const p = el._parts; if (!p || k !== rcSeq) return;
    const { cont, note, btnNew } = p;
    el._recent = best;
    cont.disabled = !best; cont.classList.toggle('primary', !!best); btnNew.classList.toggle('primary', !best);
    if (best) { note.textContent = t('menu.continue_note', { name: best.meta.name, day: best.meta.day ?? 1, zone: zoneLabel(best.meta.zone), ago: fmtAgo(best.meta.savedAt) }); cont.removeAttribute('title'); }
    else { note.textContent = t('menu.no_save'); cont.title = t('menu.no_save'); }
    if (initial && G.input?.lastDevice !== 'touch' && G.ui?.top?.()?.id === 'mainmenu') (best ? cont : btnNew).focus({ preventScroll: true });
  });
}
let unlocked = false;
function unlock() { if (unlocked) return; unlocked = true; try { G.audio?.unlock?.(); G.audio?.music?.('title'); } catch (_) { } }
async function doContinue() {
  const el = G.ui.top()?.el; const best = el?._recent; if (!best || busy) return;
  unlock(); busy = true;
  try { G.ui.loading(true, t('loading')); await loadAndPlay(best.n, { meta: best.meta }); }
  finally { busy = false; G.ui.loading(false); }
}
function layout(el) {
  if (!scene) return;
  scene.resize(innerWidth, innerHeight, Math.min(window.devicePixelRatio || 1, 3));
  sizeLogo(el._parts.logo);
}
let onResize = null, onPtr = null, onFirst = null, offClose = null;

registerScreen({
  id: 'mainmenu', pause: false, modal: true, noBack: true,
  build,
  onOpen(el) {
    layout(el);
    onResize = () => layout(el); window.addEventListener('resize', onResize);
    onPtr = e => { if (e.pointerType === 'mouse' && scene) scene.pointer(e.clientX / innerWidth - .5, e.clientY / innerHeight - .5); };
    el.addEventListener('pointermove', onPtr);
    onFirst = () => unlock(); el.addEventListener('pointerdown', onFirst, { once: true }); window.addEventListener('keydown', onFirst, { once: true });
    G.audio?.music?.('title');   // queued until audio is unlocked by the first gesture anywhere
    el._logoT = 0;
    offClose?.(); offClose = events.on('ui:close', () => { if (G.ui.top()?.id === 'mainmenu' && el._parts) refreshContinue(el, false); });
  },
  onClose(el) {
    window.removeEventListener('resize', onResize); window.removeEventListener('keydown', onFirst); offClose?.(); offClose = null;
    el._parts = null;
    // dispose unless the menu is rebuilt right away (language change)
    clearTimeout(disposeT);
    disposeT = setTimeout(() => { if (!G.ui.isOpen('mainmenu') && scene) { scene.dispose(); scene = null; sceneCanvas = null; } }, 400);
  },
  update(dt, el) {
    if (!scene) return;
    // the scene only animates while it is the visible top layer or under a translucent modal
    scene.update(Math.min(dt, .1)); scene.draw();
    // logo vein shimmer
    const lg = el._parts?.logo; if (lg && lg.tagName === 'CANVAS' && logoVein && logoVein.length && !G.settings.reduceMotion) {
      el._logoT += dt; if (el._logoT < 1 / 15) return; const tt = (performance.now() / 1000);
      el._logoT = 0;
      const x = lg.getContext('2d'); x.drawImage(logoBase, 0, 0);
      const n = logoVein.length, head = (tt * 40) % (n + 60);
      for (let i = 0; i < n; i++) { const d = head - i; if (d < 0 || d > 10) continue; const [vx, vy] = logoVein[i]; x.fillStyle = d < 3 ? P.white : P.biolum[5]; x.fillRect(vx, vy, 1, 1); }
    }
  },
  onKey(e, el) { if (e.code === 'Enter' || e.code === 'Space') unlock(); return navKeys(e, el); },
});
