// Unified input: keyboard, mouse, touch (virtual controls) and gamepad map onto
// named actions. Gameplay reads input once per fixed step:
//   input.move {x, y, mag}   input.pressed('use')   input.down('run')
import { G } from '../../G.js';
import { DEFAULT_KEYS } from '../../data/settings.js';

const ACTIONS = ['up', 'down', 'left', 'right', 'run', 'use', 'attack', 'dodge', 'interact', 'inventory', 'map', 'journal', 'menu',
  'slot1', 'slot2', 'slot3', 'slot4', 'slot5', 'slot6', 'slot7', 'slot8', 'nextSlot', 'prevSlot', 'eat'];

export function createInput(display) {
  const held = new Set();                 // physical/virtual holds
  const just = new Set();                 // pressed since last step
  let pressedNow = new Set(), prevHeld = new Set();
  const virtual = new Map();              // touch/gamepad holds by source
  const stick = { x: 0, y: 0 };
  const pointer = { cx: 0, cy: 0, lastMove: -1e9, inside: false, down: false };
  const keyListeners = [];
  let keyMap = new Map();
  const inp = {
    move: { x: 0, y: 0, mag: 0 }, lastDevice: 'keyboard', pointer, stick,
    rebuildKeys() {
      keyMap = new Map(); const keys = { ...DEFAULT_KEYS, ...(G.settings?.keys || {}) };
      for (const a of ACTIONS) for (const code of keys[a] || []) { if (!keyMap.has(code)) keyMap.set(code, []); keyMap.get(code).push(a); }
    },
    // UI can intercept raw key events (menus); return true to consume.
    onKey(fn) { keyListeners.push(fn); return () => keyListeners.splice(keyListeners.indexOf(fn), 1); },
    press(a) { just.add(a); },
    setVirtual(src, a, on) { const k = src + ':' + a; if (on) { if (!virtual.has(k)) just.add(a); virtual.set(k, a); } else virtual.delete(k); inp.lastDevice = src === 'pad' ? 'gamepad' : 'touch'; },
    setStick(x, y) { stick.x = x; stick.y = y; inp.lastDevice = 'touch'; },
    down: a => pressedHeld(a),
    pressed: a => pressedNow.has(a),
    consume(a) { pressedNow.delete(a); },
    held: a => pressedHeld(a),
    clear() { held.clear(); just.clear(); pressedNow.clear(); virtual.clear(); stick.x = stick.y = 0; },
    pointerAimActive() { return inp.lastDevice === 'mouse' && pointer.inside && performance.now() - pointer.lastMove < 4000; },
    pointerWorld() { return display.toWorld(pointer.cx, pointer.cy); },
    // Called once per fixed simulation step.
    update() {
      pollPad();
      pressedNow = new Set(just); just.clear();
      let x = 0, y = 0;
      if (pressedHeld('left')) x -= 1; if (pressedHeld('right')) x += 1; if (pressedHeld('up')) y -= 1; if (pressedHeld('down')) y += 1;
      let mag = Math.hypot(x, y); if (mag > 0) { x /= mag; y /= mag; mag = 1; }
      const sm = Math.hypot(stick.x, stick.y);
      if (sm > 0.18) { const k = Math.min(1, (sm - 0.18) / 0.72); x = stick.x / sm * k; y = stick.y / sm * k; mag = k; }
      inp.move.x = x; inp.move.y = y; inp.move.mag = mag;
      prevHeld = new Set(held);
    },
  };
  function pressedHeld(a) { if (held.has(a)) return true; for (const v of virtual.values()) if (v === a) return true; return false; }
  const editable = el => el && (el.tagName === 'INPUT' || el.tagName === 'TEXTAREA' || el.tagName === 'SELECT' || el.isContentEditable);
  window.addEventListener('keydown', e => {
    if (editable(e.target)) return;
    inp.lastDevice = 'keyboard';
    for (const fn of keyListeners) if (fn(e) === true) { e.preventDefault(); return; }
    const acts = keyMap.get(e.code); if (!acts) return;
    if (e.code === 'Tab' || e.code === 'Space' || e.code.startsWith('Arrow')) e.preventDefault();
    for (const a of acts) { if (!held.has(a) && !e.repeat) just.add(a); held.add(a); }
  });
  window.addEventListener('keyup', e => { const acts = keyMap.get(e.code); if (acts) for (const a of acts) held.delete(a); });
  window.addEventListener('blur', () => { held.clear(); virtual.clear(); stick.x = stick.y = 0; });
  const cv = display.canvas;
  cv.addEventListener('pointermove', e => { if (e.pointerType !== 'mouse') return; pointer.cx = e.clientX; pointer.cy = e.clientY; pointer.lastMove = performance.now(); pointer.inside = true; inp.lastDevice = 'mouse'; });
  cv.addEventListener('pointerleave', () => { pointer.inside = false; });
  cv.addEventListener('pointerdown', e => {
    if (e.pointerType !== 'mouse') { inp.lastDevice = 'touch'; return; }
    pointer.cx = e.clientX; pointer.cy = e.clientY; pointer.lastMove = performance.now(); pointer.inside = true; inp.lastDevice = 'mouse';
    if (e.button === 0) { just.add('use'); held.add('mouse_use'); } else if (e.button === 2) just.add('attack');
  });
  window.addEventListener('pointerup', e => { if (e.pointerType === 'mouse') held.delete('mouse_use'); });
  cv.addEventListener('contextmenu', e => e.preventDefault());
  // --- gamepad -------------------------------------------------------------------
  const PAD = { 0: 'use', 1: 'dodge', 2: 'attack', 3: 'interact', 4: 'prevSlot', 5: 'nextSlot', 7: 'run', 8: 'inventory', 9: 'menu', 12: 'up', 13: 'down', 14: 'left', 15: 'right' };
  const padPrev = {};
  function pollPad() {
    const pads = navigator.getGamepads ? navigator.getGamepads() : []; const p = pads && [...pads].find(Boolean); if (!p) return;
    for (const b in PAD) { const on = !!p.buttons[b]?.pressed; if (on !== !!padPrev[b]) { padPrev[b] = on; inp.setVirtual('pad', PAD[b], on); } }
    const ax = p.axes[0] || 0, ay = p.axes[1] || 0;
    if (Math.hypot(ax, ay) > 0.2) { stick.x = ax; stick.y = ay; inp.lastDevice = 'gamepad'; padStick = true; }
    else if (padStick) { stick.x = stick.y = 0; padStick = false; }
  }
  let padStick = false;
  inp.rebuildKeys();
  return inp;
}
