// Boot: settings -> display/input -> storage -> art -> systems -> UI -> main menu.
import { G } from './G.js';
import { events } from './core/events.js';
import { log } from './core/log.js';
import { createLoop } from './core/loop.js';
import { loadSettings } from './data/settings.js';
import { setLang, loadAllStrings, t } from './i18n/i18n.js';
import { createDisplay } from './platform/display.js';
import { createInput } from './platform/input/input.js';
import { createTouchControls } from './platform/input/touch.js';
import { initStore, store } from './save/store.js';
import { atlas } from './render/atlas.js';
import { Renderer } from './render/renderer.js';
import { Camera } from './render/camera.js';
import { createParticles } from './render/particles.js';
import { createLighting } from './render/lighting.js';
import { createWeather } from './render/weather.js';
import { createPostFx } from './render/postfx.js';
import { createAudio } from './audio/audio.js';
import { createUI } from './ui/ui.js';
import { SYSTEMS } from './systems/index.js';
import { BOOT_GROUPS } from './art/index.js';
import * as uiArt from './art/ui.js';
import { Player } from './world/entities/player.js';
import { travel } from './world/world.js';
import { newGame } from './save/schema.js';
import './ui/screens/index.js';
import { createHud } from './ui/hud.js';

G.events = events; G.atlas = atlas;
window.__SM = G;   // debug/test hook (read-only use in tests)

window.addEventListener('error', e => log.error('window', e.error || e.message));
window.addEventListener('unhandledrejection', e => log.error('promise', e.reason));

// claude.hot (artifact runtime): snapshot the live save on republish; restore on the reloaded page.
const hot = self.claude?.hot;
const hotReady = new Promise(res => {
  const done = d => res(d || {});
  try { if (hot?.ready) { hot.ready(done); setTimeout(() => done(hot?.data), 2500); } else done(hot?.data); } catch (_) { done({}); }
});
try {
  hot?.snapshot?.(() => {
    if (!G.state || !(G.mode === 'play' || G.mode === 'cinematic')) return {};
    const s = G.state;
    events.emit('save:prepare', { reason: 'hot' });   // e.g. items lying on the ground
    if (G.player && G.zone) { s.player.x = Math.round(G.player.x); s.player.y = Math.round(G.player.y); s.player.dir = G.player.dir; s.player.zone = G.zone.saveZone || G.zone.id; }
    return { state: JSON.parse(JSON.stringify(s)) };
  });
} catch (_) { }

async function boot() {
  const bar = document.querySelector('#boot .bar i'), msg = document.querySelector('#boot .msg');
  const step = (p, text) => { if (bar) bar.style.width = Math.round(p * 100) + '%'; if (msg && text) msg.textContent = text; };
  G.settings = loadSettings(); setLang(G.settings.lang);
  G.debug = /[?&#]debug/.test(location.href);
  step(0.05);
  const display = G.display = createDisplay(document.getElementById('game'));
  G.input = createInput(display);
  const kind = await initStore();
  await loadAllStrings();
  step(0.1, t('loading'));
  // art groups used everywhere
  for (let i = 0; i < BOOT_GROUPS.length; i++) { await atlas.ensure(BOOT_GROUPS[i]); step(0.1 + 0.7 * (i + 1) / BOOT_GROUPS.length); }
  try { uiArt.installUiCss && uiArt.installUiCss(atlas); } catch (e) { log.error('ui css', e); }
  G.camera = new Camera(); G.renderer = new Renderer(display);
  G.particles = createParticles(); G.lighting = createLighting(); G.weather = createWeather(); G.fx = createPostFx();
  G.audio = createAudio();
  const root = document.getElementById('ui');
  G.ui = createUI(root);
  G.touch = createTouchControls(root, G.input);
  for (const s of SYSTEMS) { G.systems[s.id] = s; try { s.init && s.init(); } catch (e) { log.error('init ' + s.id, e); } }
  G.hud = createHud(root);
  // engine-level reactions to settings (screens call setSetting from src/data/settings.js)
  const applyCssSettings = () => { const r = document.documentElement.style; r.setProperty('--ui-scale', G.settings.uiScale); r.setProperty('--text-scale', G.settings.textSize); document.documentElement.classList.toggle('reduce-motion', !!G.settings.reduceMotion); };
  applyCssSettings();
  events.on('settings:changed', ({ key }) => {
    if (key === 'lang') { setLang(G.settings.lang); G.ui.refresh(); }
    if (key === 'pixelZoom') G.display.resize?.();
    if (key === 'uiScale' || key === 'textSize' || key === 'reduceMotion') applyCssSettings();
  });
  step(1);
  document.getElementById('boot')?.classList.add('done');
  setTimeout(() => document.getElementById('boot')?.remove(), 600);
  if (kind !== 'indexeddb') setTimeout(() => G.ui.toast(t('err.storage'), { ms: 5000, kind: 'warn' }), 1200);
  const loop = G.loop = createLoop({ update, render, ui: frameUI });
  loop.start();
  // dev shortcut (local testing only): ?dev=<zoneId|mine:zone:floor> starts a throwaway game there
  const dev = new URLSearchParams(location.search).get('dev');
  // Republish of the artifact reloads the page: resume the running session from the hot snapshot.
  const hotData = await hotReady;
  if (!dev && hotData && hotData.state && typeof hotData.state === 'object') {
    try {
      const { validate } = await import('./save/schema.js');
      const v = validate(hotData.state);
      if (v.ok) { await startGame(v.state, { isNew: false }); return; }
    } catch (e) { log.warn('hot resume failed', e); }
  }
  if (dev) { const st = newGame({ slot: 9, name: 'Dev' }); st.zones.unlocked = Object.keys((await import('./data/zones.js')).ZONES); st.player.zone = dev; await startGame(st, { isNew: false }); G.ui.closeAll(); return; }
  await showMenu();
}

export async function showMenu() {
  G.mode = 'menu'; G.paused = false; G.touch?.show(false); G.hud?.show(false);
  G.ui.closeAll();
  G.ui.open('mainmenu');
  events.emit('menu:show');
}
// Start a new game or continue an existing state.
export async function startGame(state, { isNew = false } = {}) {
  G.state = state; G.mode = 'loading';
  G.ui.closeAll();
  G.player = new Player(0, 0);
  for (const s of SYSTEMS) { try { s.start && s.start(state, { isNew }); } catch (e) { log.error('start ' + s.id, e); } }
  const p = state.player;
  const at = (p.x != null && p.y != null) ? { x: p.x, y: p.y } : 'default';
  events.emit('game:prestart', { state, isNew });   // e.g. bake the player's look before the first frame
  const ok = await travel(p.zone || 'greenhaven', at, { reason: 'load' });
  if (!ok && p.zone !== 'greenhaven') await travel('greenhaven', 'default', { reason: 'load' });
  if (p.dir) G.player.dir = p.dir;
  G.mode = 'play'; G.hud?.show(true); G.touch?.show(matchMedia('(pointer: coarse)').matches || G.input.lastDevice === 'touch');
  events.emit('game:start', { isNew });
}
G.startGame = startGame; G.showMenu = showMenu; G.newGame = newGame;

function update(dt) {
  G.input.update();
  if (G.input.pressed('inventory') && (G.mode === 'play')) G.ui.toggle('inventory');
  if (G.input.pressed('map') && G.mode === 'play') G.ui.toggle('map');
  if (G.input.pressed('journal') && G.mode === 'play') G.ui.toggle('journal');
  if (G.mode === 'play' || G.mode === 'cinematic') {
    if (!G.paused) {
      for (const s of SYSTEMS) if (s.update) s.update(dt);
      G.zone && G.zone.update(dt);
      for (const s of SYSTEMS) if (s.lateUpdate) s.lateUpdate(dt);
    }
    G.camera.update(dt);
  } else if (G.mode === 'menu') {
    G.menuUpdate && G.menuUpdate(dt);
    if (G.zone) { G.zone.update(dt); G.camera.update(dt); }
  }
  G.particles.update(dt); G.weather.update(dt); G.lighting.update(dt); G.fx.update && G.fx.update(dt); G.audio.update && G.audio.update(dt);
}
function render(alpha) { G.renderer.render(alpha, 1 / 60); }
function frameUI(dt) {
  G.ui.update(dt);
  G.hud && G.hud.update && G.hud.update(dt);
  G.ui.prompt(G.player && G.mode === 'play' ? G.player.interactTarget : null);
}
boot().catch(e => { log.error('boot', e); const m = document.querySelector('#boot .msg'); if (m) m.textContent = 'Error: ' + e.message; });
