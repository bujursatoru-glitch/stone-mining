// Ore discovery showcase: a non-blocking card that celebrates a find, then gets out of the way.
// Owner: UI screens B. Opened by the mining system with { id, rarity, first, entry?, quality?, ms? }.
//   - never pauses, never takes focus, ignores keys (Esc dismisses), pointer events only on the card
//   - rarity-specific reveal on a small pixel canvas: pop + sparkles (common..rare), ring burst (epic),
//     rotating golden rays + rising motes (legendary), prismatic rays + star burst + double ring (mythic)
//   - name, rarity label + shape, quality, description, "Baru!" tag, ore-book count and value
//   - auto-dismiss (timer pauses while the pointer rests on the card or a pausing screen is on top);
//     clicking the card opens the Ore Book at this item
//   - discoveries that arrive while a card is showing are queued and shown next (deduped, expire)
import { registerScreen } from '../ui.js';
import { G } from '../../G.js';
import { events } from '../../core/events.js';
import { ITEMS } from '../../data/items.js';
import { ORES } from '../../data/ores.js';
import { RARITY, RARITIES } from '../../art/palette.js';
import { h, t, tr, num, uiImg, itemIconURL, itemName, rarityBadge, safe, gfx, reduced } from './u2-kit.js';

const FW = 120, FH = 84, CX = 60, CY = 44;   // fx canvas (art px)
const NP = 64;                               // particle pool size
const PRISM = ['#ff6aa8', '#ffd866', '#6cb0ff', '#8cf0c8', '#c08cff', '#ffffff'];
const rankOf = r => Math.max(0, RARITIES.indexOf(r || 'common'));

// --- queue for finds that arrive while a card is showing -----------------------------------------
const queue = []; const shown = new Map(); let pumpT = 0; let curId = null;
events.on('ore:discovered', p => {
  if (!p?.id || !G.ui?.isOpen?.('discovery')) return;
  const rk = rankOf(p.rarity || ITEMS[p.id]?.rarity);
  if (!(rk >= 5 || (p.first && rk >= 3))) return;         // same rule the mining system uses
  if (p.id === curId || queue.some(q => q.id === p.id)) return;
  queue.push({ id: p.id, rarity: p.rarity || ITEMS[p.id]?.rarity, first: !!p.first, quality: p.quality | 0, at: performance.now() });
});
function pump(tries = 0) {
  clearTimeout(pumpT); pumpT = 0;
  if (!queue.length) return;
  if (!G.ui || G.mode !== 'play' || G.ui.isOpen('discovery')) { pumpT = setTimeout(() => pump(tries + 1), 600); if (tries > 30) queue.length = 0; return; }
  const now = performance.now();
  while (queue.length && (now - queue[0].at > 15000 || (shown.get(queue[0].id) || 0) > queue[0].at)) queue.shift();
  const q = queue[0]; if (!q) return;
  const el = G.ui.open('discovery', { id: q.id, rarity: q.rarity, first: q.first, quality: q.quality, entry: safe(() => G.systems.collection.entry(q.id), null) });
  if (el) queue.shift(); else if (tries < 8) pumpT = setTimeout(() => pump(tries + 1), 220);
}

function build(params = {}) {
  const id = ITEMS[params.id] ? params.id : 'stone';
  const it = ITEMS[id]; const rarity = params.rarity || it.rarity || 'common'; const rk = rankOf(rarity);
  const R = RARITY[rarity] || RARITY.common;
  const first = !!params.first; const q = params.quality | 0;
  const anim = !reduced(); const low = gfx() === 'low';
  const intro = Math.max(0.6, Math.min(1.8, params.ms ? params.ms / 1000 : rk >= 4 ? 1.5 : rk === 3 ? 1.0 : 0.7));
  const life = intro + Math.min(4.2, 2.4 + (first ? 0.6 : 0) + rk * 0.2);
  curId = id; shown.set(id, performance.now());

  const cv = h('canvas', { class: 'u2-dfx', width: FW, height: FH, 'aria-hidden': 'true' });
  const prog = h('i', {});
  const kicker = rk >= 5 ? t('u2.d.k_mythic') : rk === 4 ? t('u2.d.k_legend') : first ? t('u2.d.k_new') : t('u2.d.k_again');
  const P = safe(() => G.systems.collection.progress(), null);
  const price = it.price || 0;
  const coarse = G.input?.lastDevice === 'touch';
  const card = h('div', { class: 'u2-dcard r-' + rarity + (rk >= 4 ? ' big' : '') + (anim ? '' : ' still'), role: 'status', 'aria-live': 'polite', style: { '--rc': R.color, '--rg': R.glow || R.color, '--rd': R.dark } },
    h('div', { class: 'u2-dstage' }, cv),
    h('div', { class: 'u2-dtext' },
      h('div', { class: 'u2-dk' }, h('span', { text: kicker }), first ? h('span', { class: 'u2-dnew', text: t('u2.d.new') }) : null),
      h('h3', { class: 'r-' + rarity, text: itemName(id) }),
      h('div', { class: 'u2-chips' }, rarityBadge(rarity), q > 0 ? h('span', { class: 'chip q' + q, text: t('col.quality.' + q) }) : null),
      h('p', { class: 'u2-dd', text: tr(it.desc) || '' }),
      h('div', { class: 'u2-dfoot' },
        P ? h('span', {}, uiImg('book', 1), h('span', { text: t('u2.d.book', { n: P.found, total: P.total }) })) : null,
        price ? h('span', {}, uiImg('coin', 1), h('b', { text: num(price) })) : null,
        h('small', { class: 'u2-dhint', text: t(coarse ? 'u2.d.tap' : 'u2.d.click') }))),
    h('div', { class: 'u2-dprog', 'aria-hidden': 'true' }, prog));
  const root = h('div', { class: 'u2-disc' }, card);

  let hover = false, done = false;
  card.addEventListener('pointerenter', () => { hover = true; });
  card.addEventListener('pointerleave', () => { hover = false; });
  card.addEventListener('click', () => {
    if (done) return; done = true; G.audio?.sfx?.('ui_click');
    G.ui.close('discovery');
    setTimeout(() => G.ui.open('journal', { tab: 'collection', item: id }), 180);
  });

  // fx state (all preallocated)
  const x = cv.getContext('2d'); x.imageSmoothingEnabled = false;
  const icon = new Image(); let iconOk = false; icon.onload = () => { iconOk = true; }; icon.src = itemIconURL(id, 1);
  const cols = ORES[id]?.colors || [R.dark, R.color, R.glow || R.color, '#ffffff'];
  const pal = rk >= 5 ? PRISM : [cols[1], cols[2], cols[3] || '#ffffff', R.glow || R.color];
  const n = low ? 16 : rk >= 4 ? NP : rk === 3 ? 40 : 24;
  const pp = new Float32Array(NP * 6);            // x, y, vx, vy, life, colour index
  const S = { t: 0, acc: 0, el: 0, shake: 0, burst: false, burst2: false, progAt: -1 };
  function emit(count, speed, up) {
    for (let i = 0, k = 0; i < NP && k < count; i++) {
      const o = i * 6; if (pp[o + 4] > 0) continue; k++;
      const a = Math.random() * Math.PI * 2, v = speed * (0.4 + Math.random() * 0.8);
      pp[o] = CX + Math.cos(a) * 4; pp[o + 1] = CY + Math.sin(a) * 4;
      pp[o + 2] = Math.cos(a) * v; pp[o + 3] = Math.sin(a) * v - (up ? 18 : 0);
      pp[o + 4] = 0.6 + Math.random() * 0.9; pp[o + 5] = (Math.random() * pal.length) | 0;
    }
  }
  function ring(r, col, a) {
    x.globalAlpha = Math.max(0, a); x.fillStyle = col; const N = Math.max(16, (r * 4) | 0);
    for (let i = 0; i < N; i++) { const ang = i / N * Math.PI * 2; x.fillRect(Math.round(CX + Math.cos(ang) * r), Math.round(CY + Math.sin(ang) * r * 0.8), 1, 1); }
    x.globalAlpha = 1;
  }
  function rays(count, len, rot, alpha, prism) {
    for (let i = 0; i < count; i++) {
      const a = rot + i / count * Math.PI * 2, w = 0.11;
      x.globalAlpha = alpha * (i % 2 ? 0.55 : 1); x.fillStyle = prism ? PRISM[i % 5] : (i % 2 ? (R.glow || R.color) : '#fff4c0');
      x.beginPath(); x.moveTo(CX, CY); x.lineTo(CX + Math.cos(a - w) * len, CY + Math.sin(a - w) * len * 0.8); x.lineTo(CX + Math.cos(a + w) * len, CY + Math.sin(a + w) * len * 0.8); x.closePath(); x.fill();
    }
    x.globalAlpha = 1;
  }
  function frame(dt) {
    S.t += dt; const tm = S.t; const k = Math.min(1, tm / intro);
    x.clearRect(0, 0, FW, FH);
    // backdrop glow
    const ga = rk >= 3 ? 0.35 + 0.15 * Math.sin(tm * 3) : 0.22;
    x.globalAlpha = ga * Math.min(1, tm * 3); x.fillStyle = R.glow || R.color;
    for (let r = 26; r > 4; r -= 4) { x.globalAlpha = ga * (1 - r / 30) * Math.min(1, tm * 3); x.beginPath(); x.ellipse(CX, CY, r * 1.3, r, 0, 0, Math.PI * 2); x.fill(); }
    x.globalAlpha = 1;
    if (anim) {
      if (rk >= 4) rays(rk >= 5 ? 14 : 10, 30 + 22 * Math.min(1, tm / 0.5), tm * (rk >= 5 ? 0.9 : 0.6), (rk >= 5 ? 0.5 : 0.42) * Math.min(1, tm * 2), rk >= 5);
      // bursts
      if (!S.burst && tm > intro * 0.35) { S.burst = true; emit(n, rk >= 4 ? 60 : 42, rk >= 4); S.shake = rk >= 4 ? 0.25 : 0.12; }
      if (rk >= 5 && !S.burst2 && tm > intro * 0.8) { S.burst2 = true; emit(n >> 1, 70, false); }
      const rt = tm - intro * 0.35;
      if (rt > 0 && rt < 0.7 && rk >= 2) ring(6 + rt * 60, '#fff4c0', 1 - rt / 0.7);
      if (rk >= 5) { const r2 = tm - intro * 0.8; if (r2 > 0 && r2 < 0.8) ring(6 + r2 * 55, PRISM[((tm * 10) | 0) % 5], 1 - r2 / 0.8); }
      // particles
      for (let i = 0; i < NP; i++) {
        const o = i * 6; if (pp[o + 4] <= 0) continue;
        pp[o + 4] -= dt; pp[o] += pp[o + 2] * dt; pp[o + 1] += pp[o + 3] * dt; pp[o + 2] *= 0.96; pp[o + 3] = pp[o + 3] * 0.96 + (rk >= 4 ? -6 : 14) * dt;
        const lf = pp[o + 4]; x.globalAlpha = Math.min(1, lf * 2); x.fillStyle = pal[pp[o + 5] | 0];
        const px = Math.round(pp[o]), py = Math.round(pp[o + 1]);
        x.fillRect(px, py, 1, 1); if (lf > 0.7 && rk >= 3) { x.fillRect(px - 1, py, 3, 1); x.fillRect(px, py - 1, 1, 3); }
      }
      x.globalAlpha = 1;
      // ambient motes for the top tiers
      if (rk >= 4 && !low && ((tm * 20) | 0) % 3 === 0) emit(1, 8, true);
    }
    // icon: pixel pop (integer scales), with a slight shake on the burst
    if (iconOk) {
      let s = 3;
      if (anim) { const p = tm / Math.max(0.3, intro * 0.4); s = p < 0.3 ? 1 : p < 0.6 ? 2 : p < 0.85 ? 4 : 3; }
      S.shake = Math.max(0, S.shake - dt);
      const sx = S.shake > 0 ? ((tm * 60) | 0) % 2 ? 1 : -1 : 0;
      const w = 16 * s; const dx = Math.round(CX - w / 2 + sx), dy = Math.round(CY - w / 2 + (anim && k >= 1 ? Math.round(Math.sin(tm * 2.4)) : 0));
      if (rk >= 3) { x.globalAlpha = 0.9; x.fillStyle = '#1a1420'; x.fillRect(dx + 2, dy + w - 1, w - 4, 2); x.globalAlpha = 1; }
      x.drawImage(icon, dx, dy, w, w);
      // glint sweeping across the icon once the reveal settles
      if (anim && k >= 1 && rk >= 2) { const g = ((tm - intro) * 30) % 70 - 10; if (g >= 0 && g < w) { x.globalAlpha = 0.55; x.fillStyle = '#ffffff'; x.fillRect(dx + g, dy + 2, 1, w - 4); x.globalAlpha = 1; } }
    }
  }
  root._tick = dt => {
    if (done) return;
    const above = G.ui?.top?.()?.id !== 'discovery' && G.paused;
    if (!hover && !above) S.el += dt;
    // fx at ~30 fps (lower cost on low-end), timer every frame
    S.acc += dt; if (S.acc >= (low ? 1 / 20 : 1 / 30) || S.t === 0) { frame(S.acc || dt); S.acc = 0; }
    const left = Math.max(0, 1 - S.el / life); const q2 = Math.round(left * 100);
    if (q2 !== S.progAt) { S.progAt = q2; prog.style.transform = 'scaleX(' + (q2 / 100) + ')'; }
    if (S.el >= life) { done = true; G.ui.close('discovery'); }
  };
  root._done = () => { done = true; };
  return root;
}

registerScreen({
  id: 'discovery', pause: false, modal: false, className: 'u2-dscreen',
  build,
  onOpen(el) { el._tick?.(0); },
  onClose(el) { el._done?.(); curId = null; if (queue.length) { clearTimeout(pumpT); pumpT = setTimeout(() => pump(0), 700); } },
  update(dt, el) { try { el._tick?.(dt); } catch (e) { if (!el._err) { el._err = true; console.error('discovery update', e); } } },
  onKey() { return false; },
});
