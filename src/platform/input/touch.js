// Virtual touch controls: pixel-art joystick (fixed or floating) + action buttons.
// Positions, size, opacity and joystick mode come from settings.touch (Settings > Controls has
// a live drag editor). The big "use" button shows the current context action (mine, till,
// water, plant, harvest, attack, talk/open...) with its tool icon and a short label.
// Inventory/map/menu live in the HUD's system buttons, so they never overlap the thumbs.
import { G } from '../../G.js';
import { t, missing, onLang } from '../../i18n/i18n.js';
import { events } from '../../core/events.js';
import { PixelCanvas, makeCanvas } from '../../art/pixel.js';
import { P } from '../../art/palette.js';
import { icon } from '../../ui/shell-icons.js';
import { findAction } from '../../systems/actions.js';

export const TOUCH_BUTTONS = [
  { a: 'use', icon: 'pickaxe', label: 'tc.use' },
  { a: 'attack', icon: 'sword', label: 'tc.attack' },
  { a: 'dodge', icon: 'dodge', label: 'tc.dodge' },
  { a: 'interact', icon: 'hand', label: 'tc.interact' },
];

// ---- pixel art for the controls (painted once, published as CSS vars) ----
let artDone = false;
function url(pc, s = 3) { const src = pc.toCanvas(); const c = makeCanvas(src.width * s, src.height * s); const x = c.getContext('2d'); x.imageSmoothingEnabled = false; x.drawImage(src, 0, 0, c.width, c.height); return `url(${c.toDataURL()})`; }
function disc(size, { rim, face, hi, lo, ring, pressed }) {
  const p = new PixelCanvas(size, size); const c = (size - 1) / 2, r = size / 2 - 1;
  for (let y = 0; y < size; y++) for (let x = 0; x < size; x++) {
    const d = Math.hypot(x - c, y - c); if (d > r + .5) continue;
    let col = face;
    if (d > r - .6) col = P.ink;
    else if (d > r - 1.6) col = rim;
    else if (ring && d > r - 2.6) col = ring;
    else { const ny = (y - c) / r, nx = (x - c) / r; const l = -(nx + ny) * .7; if (pressed ? l > .35 : l > .45) col = pressed ? lo : hi; else if (pressed ? l < -.5 : l < -.38) col = pressed ? hi : lo; }
    p.set(x, y, col);
  }
  return p;
}
function stickBase(size) {
  const p = new PixelCanvas(size, size); const c = (size - 1) / 2, r = size / 2 - 1;
  for (let y = 0; y < size; y++) for (let x = 0; x < size; x++) {
    const d = Math.hypot(x - c, y - c); if (d > r + .5) continue;
    let col = null;
    if (d > r - .6) col = P.ink; else if (d > r - 2) col = '#4b4064'; else if (d > r - 3) col = '#2a2238';
    else col = ((x + y) & 1) ? 'rgba(0,0,0,0)' : null;
    if (col && col !== 'rgba(0,0,0,0)') p.set(x, y, col); else if (d <= r - 3) p.blend(x, y, '#1a1424', .5);
  }
  // direction ticks (brass)
  for (const [dx, dy] of [[0, -1], [0, 1], [-1, 0], [1, 0]]) { const x = Math.round(c + dx * (r - 6)), y = Math.round(c + dy * (r - 6)); p.rect(x - 1, y - 1, 2, 2, P.gold[3]); p.set(x - 1, y - 1, P.gold[5]); }
  return p;
}
export function ensureTouchArt() {
  if (artDone || typeof document === 'undefined') return; artDone = true;
  const wood = { rim: P.wood[2], face: P.wood[3], hi: P.wood[4], lo: P.wood[1], ring: P.wood[1] };
  const amber = { rim: '#8a5a1a', face: '#c4862a', hi: '#ffd877', lo: '#7a4a12', ring: '#5c3a10' };
  const st = document.documentElement.style;
  st.setProperty('--tc-btn', url(disc(22, wood)));
  st.setProperty('--tc-btn-p', url(disc(22, { ...wood, pressed: true })));
  st.setProperty('--tc-btn-main', url(disc(28, amber)));
  st.setProperty('--tc-btn-main-p', url(disc(28, { ...amber, pressed: true })));
  st.setProperty('--tc-base', url(stickBase(40)));
  st.setProperty('--tc-knob', url(disc(18, { rim: '#9c94a8', face: '#c8c0cc', hi: '#f8f0f6', lo: '#787086', ring: '#565066' })));
  document.documentElement.classList.add('tc-art');
}

// Map an action to an icon + label key.
const ACT = {
  mine: ['pickaxe', 'tc.mine'], dig: ['pickaxe', 'tc.dig'], till: ['hoe', 'tc.till'], hoe: ['hoe', 'tc.till'], water: ['can', 'tc.water'],
  plant: ['seed', 'tc.plant'], harvest: ['leaf', 'tc.harvest'], attack: ['sword', 'tc.attack'], eat: ['heart', 'tc.eat'], place: ['plus', 'tc.place'],
  chop: ['pickaxe', 'tc.chop'], pet: ['hand', 'tc.pet'], fill: ['can', 'tc.fill'],
};
const TOOL_ICON = { pickaxe: 'pickaxe', hoe: 'hoe', can: 'can', sword: 'sword' };
function toolIcon(tool) {
  const lvl = G.state?.tools?.[tool] ?? 0; const s = 't:' + tool + ':' + lvl;
  return G.atlas?.has(s) ? s : TOOL_ICON[tool] || 'hand';
}
const btnRadius = (a, size) => (a === 'use' ? 42 : 34) * size;
// Put each button's label above it when another button sits right below (or the screen edge does).
// Shared with the layout editor in settings. els: { action: element }.
export function applyLabelSides(els, pos, size, lw, lh) {
  for (const b of TOUCH_BUTTONS) {
    const pa = pos[b.a], el = els[b.a]; if (!pa || !el) continue;
    const ax = pa[0] * lw, ay = pa[1] * lh, ra = btnRadius(b.a, size); let top = ay + ra + 20 > lh;
    for (const o of TOUCH_BUTTONS) {
      const pb = pos[o.a]; if (o === b || !pb) continue;
      const bx = pb[0] * lw, by = pb[1] * lh, rb = btnRadius(o.a, size);
      if (by > ay && Math.abs(bx - ax) < rb + 34 && by - rb < ay + ra + 20) top = true;
    }
    el.dataset.lbl = top ? 'top' : 'bottom';
  }
}
function hudButtonAt(x, y) {
  const els = document.elementsFromPoint(x, y);
  for (let i = 0; i < els.length; i++) { const b = els[i].closest?.('#hud button'); if (b && !b.disabled) return b; }
  return null;
}
function labelFor(key, fallback) { const s = t(key); if (s !== key) return s; missing.delete(key); return t(fallback); }

export function createTouchControls(root, input) {
  const layer = document.createElement('div'); layer.id = 'touch'; layer.setAttribute('aria-hidden', 'true');
  layer.innerHTML = `<div class="tc-zone"></div><div class="tc-stick"><div class="tc-knob"></div></div>` +
    TOUCH_BUTTONS.map(b => `<button class="tc-btn" data-a="${b.a}" tabindex="-1"><img alt=""><span class="tc-lbl"></span></button>`).join('');
  root.appendChild(layer);
  ensureTouchArt();
  const zone = layer.querySelector('.tc-zone'), stickEl = layer.querySelector('.tc-stick'), knob = layer.querySelector('.tc-knob');
  const btnEls = {}; for (const el of layer.querySelectorAll('.tc-btn')) btnEls[el.dataset.a] = el;
  let sid = null, sx = 0, sy = 0, shown = false;
  const R = () => 46 * (G.settings?.touch?.size || 1);
  const place = () => {
    const s = G.settings.touch; layer.style.setProperty('--tc-size', s.size); layer.style.opacity = s.opacity;
    for (const el of layer.querySelectorAll('.tc-btn')) { const p = s.pos[el.dataset.a]; if (!p) continue; el.style.left = (p[0] * 100) + '%'; el.style.top = (p[1] * 100) + '%'; }
    const p = s.pos.stick; stickEl.style.left = (p[0] * 100) + '%'; stickEl.style.top = (p[1] * 100) + '%';
    stickEl.dataset.mode = s.joystick;
    // the stick's touch zone covers the left part of the screen; keep it clear of the buttons
    const minBtnX = Math.min(...TOUCH_BUTTONS.map(b => (s.pos[b.a] || [1, 1])[0]));
    // labels sit under each button unless another button is right below; then above it
    const lw = layer.clientWidth || innerWidth, lh = layer.clientHeight || innerHeight;
    const rad = a => btnRadius(a, s.size);
    applyLabelSides(btnEls, s.pos, s.size, lw, lh);
    // centre the HUD quickbar in the free gap between the stick and the lower right-hand buttons
    let minR = lw;
    for (const b of TOUCH_BUTTONS) { const pb = s.pos[b.a]; if (pb && pb[0] > .5 && pb[1] > .6) minR = Math.min(minR, pb[0] * lw - rad(b.a)); }
    const leftEdge = Math.max(0, p[0] * lw + 60 * s.size);
    document.documentElement.style.setProperty('--tc-qb-shift', Math.round((leftEdge - (lw - minR)) / 2) + 'px');
    zone.style.width = Math.max(28, Math.min(58, (minBtnX - 0.08) * 100, p[0] * 100 + 30)) + '%';
  };
  const vib = ms => { if (G.settings.vibration) try { navigator.vibrate?.(ms); } catch (_) { } };
  zone.addEventListener('pointerdown', e => {
    // HUD buttons that sit under the stick zone (quickbar slots, quest tracker) stay tappable:
    // the zone is above #hud, so pass the tap through to the HUD button beneath it.
    const under = hudButtonAt(e.clientX, e.clientY);
    if (under) { e.preventDefault(); under.click(); return; }
    if (sid !== null) return; sid = e.pointerId; try { zone.setPointerCapture(e.pointerId); } catch (_) { }
    const r = layer.getBoundingClientRect();
    if (G.settings.touch.joystick === 'floating') { stickEl.style.left = (e.clientX - r.left) + 'px'; stickEl.style.top = (e.clientY - r.top) + 'px'; }
    const sr = stickEl.getBoundingClientRect(); sx = sr.left + sr.width / 2; sy = sr.top + sr.height / 2;
    stickEl.classList.add('on'); move(e);
  });
  const move = e => {
    if (e.pointerId !== sid) return;
    let dx = e.clientX - sx, dy = e.clientY - sy; const d = Math.hypot(dx, dy), r = R();
    if (d > r) { dx = dx / d * r; dy = dy / d * r; }
    knob.style.transform = `translate(${Math.round(dx)}px, ${Math.round(dy)}px)`; input.setStick(dx / r, dy / r);
  };
  const end = e => { if (e.pointerId !== sid) return; sid = null; knob.style.transform = ''; input.setStick(0, 0); stickEl.classList.remove('on'); place(); };
  zone.addEventListener('pointermove', move); zone.addEventListener('pointerup', end); zone.addEventListener('pointercancel', end);
  for (const a in btnEls) {
    const el = btnEls[a];
    el.addEventListener('pointerdown', e => { e.preventDefault(); try { el.setPointerCapture(e.pointerId); } catch (_) { } el.classList.add('on'); input.setVirtual('touch', a, true); vib(a === 'use' ? 10 : 8); });
    const up = () => { el.classList.remove('on'); input.setVirtual('touch', a, false); };
    el.addEventListener('pointerup', up); el.addEventListener('pointercancel', up); el.addEventListener('lostpointercapture', up);
    el.addEventListener('contextmenu', e => e.preventDefault());
  }
  // ---- context (icon/label of the use button, interact & attack highlights) ----
  const ctx = { key: '', acc: 0, threat: false };
  function setBtn(a, ico, label) {
    const el = btnEls[a]; const im = el.firstChild; const u = icon(ico, 3) || icon('hand', 3);
    if (im.dataset.k !== ico) { im.dataset.k = ico; im.src = u; }
    const lb = el.lastChild; if (lb.textContent !== label) lb.textContent = label; lb.hidden = !label;
  }
  function labels() {
    setBtn('attack', toolIcon('sword'), t('tc.attack')); setBtn('dodge', 'dodge', t('tc.dodge')); setBtn('interact', 'hand', t('tc.interact'));
    ctx.key = '';
  }
  function contextTick() {
    const pl = G.player; if (!pl || G.mode !== 'play' || !G.zone) return;
    let ico = toolIcon('pickaxe'), label = t('tc.use'), kind = 'none';
    let found = null;
    try { if (pl.state === 'move' || pl.state === 'action') found = findAction(pl, pl.aim()); } catch (_) { found = null; }
    if (found) {
      const id = found.action.id; const m = ACT[id];
      const tool = typeof found.action.tool === 'string' ? found.action.tool : null;
      ico = tool && TOOL_ICON[tool] ? toolIcon(tool) : m ? m[0] : 'hand';
      if ((id === 'plant' || id === 'eat' || id === 'place') && G.inventory?.selected?.()) { const sid = 'i:' + G.inventory.selected().id; if (G.atlas?.has(sid)) ico = sid; }
      label = labelFor('tc.' + id, m ? m[1] : 'tc.use'); kind = 'action';
    } else if (pl.interactTarget) {
      const tg = pl.interactTarget; ico = 'hand';
      try { label = tg.promptText ? tg.promptText() : t(tg.promptKey || tg.def?.prompt || 'prompt.inspect'); } catch (_) { label = t('tc.interact'); }
      kind = 'interact';
    }
    const key = kind + '|' + ico + '|' + label;
    if (key !== ctx.key) { ctx.key = key; btnEls.use.dataset.ctx = kind; setBtn('use', ico, label); }
    // nearby monster -> highlight attack
    let threat = false;
    const z = G.zone; if (z.entities) for (let i = 0; i < z.entities.length; i++) { const e = z.entities[i]; if (e.alive !== false && (e.kind === 'monster' || e.kind === 'boss') && Math.abs(e.x - pl.x) < 64 && Math.abs(e.y - pl.y) < 52) { threat = true; break; } }
    if (threat !== ctx.threat) { ctx.threat = threat; if (threat) layer.dataset.threat = '1'; else delete layer.dataset.threat; }
  }
  const api = {
    layer, place,
    show(on) { shown = !!on; layer.classList.toggle('show', shown); document.documentElement.classList.toggle('touch-ui', shown); if (shown) place(); if (!shown && sid !== null) { sid = null; knob.style.transform = ''; stickEl.classList.remove('on'); const ld = input.lastDevice; input.setStick(0, 0); input.lastDevice = ld; } },
    get shown() { return shown; },
    // highlight the interact button when a target is in range (called by ui.prompt)
    hint(kind) { const v = kind || ''; if (layer.dataset.hint !== v) layer.dataset.hint = v; },
    // called every frame by the HUD
    tick(dt) { if (!shown) return; if ((ctx.acc -= dt) > 0) return; ctx.acc = 0.12; contextTick(); },
    refreshLabels: labels,
  };
  place(); labels();
  window.addEventListener('resize', () => { if (shown) place(); });
  events.on('settings:changed', ({ key }) => { if (key && key.startsWith('touch')) place(); });
  events.on('cinematic:start', () => layer.classList.add('cine'));
  events.on('cinematic:end', () => layer.classList.remove('cine'));
  onLang(labels);
  // auto show/hide: touch devices show controls in play; a key press hides them
  const coarse = matchMedia('(pointer: coarse)').matches;
  api.show(coarse && G.mode === 'play');
  window.addEventListener('pointerdown', e => { if (e.pointerType === 'touch' && G.mode === 'play' && !shown) api.show(true); }, true);
  window.addEventListener('keydown', e => { if (shown && !e.repeat && e.target === document.body) api.show(false); }, true);
  return api;
}
