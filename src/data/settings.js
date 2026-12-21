// Global settings (not per save slot), persisted in localStorage when available.
import { G } from '../G.js';
export const DEFAULT_KEYS = {
  up: ['KeyW', 'ArrowUp'], down: ['KeyS', 'ArrowDown'], left: ['KeyA', 'ArrowLeft'], right: ['KeyD', 'ArrowRight'],
  run: ['ShiftLeft', 'ShiftRight'], use: ['KeyJ', 'KeyC'], attack: ['KeyK', 'KeyX'], dodge: ['Space'], interact: ['KeyE', 'Enter'],
  inventory: ['KeyI', 'Tab'], map: ['KeyM'], journal: ['KeyL'], menu: ['Escape'],
  slot1: ['Digit1'], slot2: ['Digit2'], slot3: ['Digit3'], slot4: ['Digit4'], slot5: ['Digit5'], slot6: ['Digit6'], slot7: ['Digit7'], slot8: ['Digit8'],
  nextSlot: ['KeyR'], prevSlot: ['KeyQ'], eat: ['KeyF'],
};
export const DEFAULT_TOUCH = {
  size: 1, opacity: 0.85, joystick: 'floating',
  // positions as fractions of the safe viewport (x from left, y from top); editable in settings
  pos: { stick: [0.16, 0.72], use: [0.88, 0.70], attack: [0.78, 0.82], dodge: [0.92, 0.48], interact: [0.76, 0.58], inventory: [0.95, 0.12] },
};
export const DEFAULT_SETTINGS = {
  v: 1, lang: 'id', graphics: 'medium', fpsCap: 60, showFps: false, pixelZoom: 0,
  master: 1, music: 0.6, sfx: 0.8, ambience: 0.6, ui: 0.7, audioVoices: 24, muted: false, gfxAuto: true,
  screenShake: true, vibration: true, textSize: 1, uiScale: 1, autoRun: true, smartTool: true,
  reduceMotion: false, colorblindLabels: true, tapToMove: false,
  keys: DEFAULT_KEYS, touch: DEFAULT_TOUCH,
};
// First-run graphics for this device: low on little memory (deviceMemory <= 2, most 2-3 GB phones) or on a
// touch device with <= 4 cores; medium otherwise. Runtime step-down is systems/autoquality.js.
export function firstRunGraphics(nav = typeof navigator !== 'undefined' ? navigator : {}, coarse = false) {
  const mem = Number(nav.deviceMemory), cores = Number(nav.hardwareConcurrency);
  if (Number.isFinite(mem) && mem > 0 && mem <= 2) return 'low';
  if (coarse && Number.isFinite(cores) && cores > 0 && cores <= 4) return 'low';
  return 'medium';
}
const KEY = 'stonemining:settings';
export function loadSettings() {
  let s = null;
  try { s = JSON.parse(localStorage.getItem(KEY) || 'null'); } catch (_) { }
  const merged = structuredClone(DEFAULT_SETTINGS);
  if (s && typeof s === 'object') {
    for (const k in merged) if (k in s && typeof s[k] === typeof merged[k]) merged[k] = (k === 'keys' || k === 'touch') ? { ...merged[k], ...s[k] } : s[k];
    if (s.touch?.pos) merged.touch.pos = { ...DEFAULT_TOUCH.pos, ...s.touch.pos };
  } else {
    // first run: follow device language only if no choice was saved (default Indonesian)
    merged.lang = 'id';
    // first run on a low-end device: start on low graphics (systems/autoquality.js)
    try { merged.graphics = firstRunGraphics(navigator, typeof matchMedia === 'function' && matchMedia('(pointer: coarse)').matches); } catch (_) { }
  }
  return merged;
}
export function saveSettings() { try { localStorage.setItem(KEY, JSON.stringify(G.settings)); return true; } catch (_) { return false; } }
// Change one setting (dot path allowed, e.g. 'volume.music'), persist, and notify listeners:
// events 'settings:changed' {key, value}. Audio, FX/graphics, display (uiScale/textSize), input and
// i18n subscribe to this; the settings screen only calls setSetting.
export function setSetting(key, value) {
  const parts = key.split('.'); let o = G.settings;
  for (let i = 0; i < parts.length - 1; i++) o = o[parts[i]] ??= {};
  o[parts[parts.length - 1]] = value;
  saveSettings();
  G.events?.emit('settings:changed', { key, value });
}
