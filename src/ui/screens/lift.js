// Mine lift: pick an unlocked stop (surface or checkpoint floor) and ride. Owner: UI screens B.
// Left: a painted cross-section of the mine shaft (headframe, strata in the zone's colours, lit lift
// stops, explored vs unexplored depth, the guardian's floor) with the cage gliding to the selected
// stop. Right: the stop list with the ores you can find at each depth, lift level and how to unlock
// more stops. params: { zone, floors?, current?, surface? }  (current 0 = on the surface)
import { registerScreen } from '../ui.js';
import { G } from '../../G.js';
import { ZONES } from '../../data/zones.js';
import { ITEMS } from '../../data/items.js';
import { FACILITIES } from '../../data/tools.js';
import { LIFT } from '../../data/mine-tuning.js';
import { BALANCE } from '../../data/balance.js';
import { P } from '../../art/palette.js';
import { hash2 } from '../../core/rng.js';
import { h, t, tr, chrome, navKeys, closeSheet, uiImg, itemImg, btn, bar, safe, gfx, reduced, sfx, reveal, zoneName } from './u2-kit.js';
import { glyphImg } from './u2-glyphs.js';
import { makeCanvas } from './u2-worldart.js';

const AW = 96, AH = 240, TOP = 34, BOT = 230, SX = 34, SW = 26;   // art size, shaft x/width
// Zone colour sets: rock ramp (light -> dark), surface ground, sky, accent (lamps / veins)
const LOOK = {
  greenhaven: { rock: P.earth, ground: P.grass[4], sky: '#9fd3e6', acc: P.copper[4] },
  mosslight: { rock: P.moss, ground: P.leaf[4], sky: '#a8d8c0', acc: P.biolum[4] },
  emberdeep: { rock: [P.ember[0], P.ember[1], P.earth[1], P.earth[2], P.canyon[2], P.canyon[3], P.canyon[4]], ground: P.earth[3], sky: '#e0a880', acc: P.ember[5] },
  sunscar: { rock: P.canyon, ground: P.sand[4], sky: '#f0d8a0', acc: P.gold[4] },
  frostglass: { rock: [P.ice[0], P.ice[1], P.snow[1], P.snow[2], P.snow[3], P.snow[4], P.snow[5]], ground: P.snow[5], sky: '#cfe6f4', acc: P.ice[4] },
  verdant: { rock: P.biolum, ground: P.moss[3], sky: '#88c8b0', acc: P.biolum[5] },
  starfall: { rock: P.cosmic, ground: P.stone[5], sky: '#b8a8e0', acc: P.cosmic[5] },
  veinbelow: { rock: P.cave, ground: P.cave[4], sky: '#5a4a70', acc: P.red[4] },
};
const rampAt = (look, k) => { const r = look.rock; const i = Math.max(0, Math.min(r.length - 1, Math.round((1 - k) * (r.length - 2)))); return r[i]; };

// Static backdrop per zone (strata + shaft + headframe); cached, at most two zones kept.
const BACK = new Map();
function backdrop(zone, max) {
  const key = zone + ':' + max; const hit = BACK.get(key); if (hit) return hit;
  const look = LOOK[zone] || LOOK.greenhaven;
  const c = makeCanvas(AW, AH); const x = c.getContext('2d');
  // sky + hills
  const g = x.createLinearGradient(0, 0, 0, 28); g.addColorStop(0, look.sky); g.addColorStop(1, '#f8f0dc'); x.fillStyle = g; x.fillRect(0, 0, AW, 28);
  for (let i = 0; i < AW; i++) { const hgt = 22 + Math.round(Math.sin(i * 0.11) * 2 + Math.sin(i * 0.29 + 1) * 1.3); x.fillStyle = look.ground; x.fillRect(i, hgt, 1, 28 - hgt); }
  // strata with speckles and a few ore veins
  for (let y = 28; y < AH; y++) {
    const k = (y - 28) / (AH - 28); const wob = Math.round(Math.sin(y * 0.07) * 2);
    for (let i = 0; i < AW; i++) {
      const n = hash2(i, y, 71); const band = ((y + Math.round(Math.sin(i * 0.05 + y * 0.01) * 3) + wob) / 14 | 0) % 2;
      let col = rampAt(look, k * 0.92 + (band ? 0.06 : 0));
      if (n > 0.965) col = rampAt(look, Math.max(0, k - 0.25)); else if (n < 0.03) col = P.ink;
      x.fillStyle = col; x.fillRect(i, y, 1, 1);
    }
  }
  for (let v = 0; v < 9; v++) {                 // veins
    const vx = (hash2(v, 3, 91) * (AW - 10)) | 0, vy = 40 + ((hash2(v, 7, 91) * (AH - 60)) | 0);
    if (vx > SX - 8 && vx < SX + SW + 4) continue;
    x.fillStyle = look.acc; for (let s = 0; s < 6; s++) x.fillRect(vx + s, vy + Math.round(Math.sin(s + v) * 1.5), 1, 1);
  }
  x.fillStyle = 'rgba(26,20,32,0.28)'; x.fillRect(0, 28, AW, 2);   // ground shadow line
  // shaft
  x.fillStyle = P.ink; x.fillRect(SX - 1, 26, SW + 2, BOT - 26 + 4);
  x.fillStyle = '#16121c'; x.fillRect(SX, 26, SW, BOT - 26 + 3);
  for (let y = 30; y < BOT + 3; y += 6) { x.fillStyle = 'rgba(255,255,255,0.03)'; x.fillRect(SX + 2, y, SW - 4, 1); }
  // guide rails (wood)
  for (const rx of [SX + 2, SX + SW - 4]) { x.fillStyle = P.wood[2]; x.fillRect(rx, 26, 2, BOT - 23); x.fillStyle = P.wood[4]; x.fillRect(rx, 26, 1, BOT - 23); }
  // headframe: A-frame + wheel
  x.fillStyle = P.wood[1];
  for (let s = 0; s < 22; s++) { x.fillRect(SX - 2 + (s * 0.35 | 0), 26 - s, 2, 1); x.fillRect(SX + SW - (s * 0.35 | 0), 26 - s, 2, 1); }
  x.fillStyle = P.wood[3]; x.fillRect(SX + 4, 6, SW - 8, 2); x.fillRect(SX + 2, 16, SW - 4, 1);
  const wx = SX + SW / 2, wy = 6;
  x.fillStyle = P.metal[1]; for (let a = 0; a < 32; a++) { const t2 = a / 32 * Math.PI * 2; x.fillRect(Math.round(wx + Math.cos(t2) * 5), Math.round(wy + Math.sin(t2) * 5), 1, 1); }
  x.fillStyle = P.metal[3]; x.fillRect(wx - 1, wy - 1, 2, 2);
  // floor ledges (static part)
  for (let f = 1; f <= max; f++) { const y = floorY(f, max); x.fillStyle = P.ink; x.fillRect(SX + SW + 1, y + 1, 5, 1); }
  if (BACK.size > 2) BACK.clear();
  BACK.set(key, c); return c;
}
const floorY = (f, max) => f <= 0 ? 22 : Math.round(TOP + 4 + (f - 1) * (BOT - TOP - 4) / Math.max(1, max - 1));
const dpr = () => (typeof devicePixelRatio === 'number' && devicePixelRatio > 0 ? devicePixelRatio : 1);

function build(params = {}) {
  const zone = ZONES[params.zone]?.mine ? params.zone : (safe(() => G.systems.mining.current()?.zone) || 'greenhaven');
  const Z = ZONES[zone]; const max = Z.mine.floors; const boss = Z.mine.boss?.floor || 0;
  const M = G.systems?.mining;
  const cur = params.current != null ? params.current | 0 : (safe(() => M.current()?.zone === zone ? M.current().floor : 0, 0) || 0);
  const floors = (Array.isArray(params.floors) && params.floors.length ? params.floors : safe(() => M.liftFloors(zone), [1]) || [1]).slice().sort((a, b) => a - b);
  const deep = Math.max(cur, safe(() => M.deepest(zone), 0) || 0);
  const lifts = G.state?.zones?.mines?.[zone]?.lifts || [];
  const lvl = G.state?.fac?.lift | 0;
  const stops = (cur > 0 || params.surface ? [0] : []).concat(floors);
  let sel = cur > 0 && cur >= floors[floors.length - 1] ? 0 : floors.filter(f => f !== cur).pop() ?? stops[0];

  const c = chrome({ title: t('mine.lift_title', { zone: tr(Z.name) }), icon: null, cls: 'u2-panel u2-lp', wide: 'min(900px, 100%)' });
  c.head.prepend(glyphImg('lift', 2, 'ico glyph'));
  c.body.classList.remove('scroll'); c.body.classList.add('u2-body');
  const cv = h('canvas', { class: 'u2-cv', width: AW, height: AH, 'aria-hidden': 'true' });
  const tags = h('div', { class: 'u2-ltags', 'aria-hidden': 'true' });
  const frame = h('div', { class: 'u2-lframe' }, cv, tags);
  const stage = h('div', { class: 'u2-lstage' }, frame);
  const list = h('div', { class: 'u2-lstops scroll', role: 'listbox', 'aria-label': t('u2.l.stops') });
  const info = h('div', { class: 'u2-linfo' });
  const goBtn = h('button', { class: 'btn primary u2-go', type: 'button', onclick: () => go() });
  const side = h('aside', { class: 'u2-side u2-lside u2-det' }, info, h('h4', { text: t('u2.l.stops') }), list, h('div', { class: 'u2-lfoot' }, goBtn));
  c.body.append(h('div', { class: 'u2-lift' }, stage, side));

  // header info: level, depth, hints for more stops
  const lvName = tr(FACILITIES.lift.levels[Math.min(FACILITIES.lift.levels.length - 1, lvl)]?.name) || '';
  const next = (() => { const ev = BALANCE.liftEvery || 5; for (let f = ev; f <= max; f += ev) if (!lifts.includes(f) && f > deep) return f; return 0; })();
  const hints = [];
  if (next) hints.push(t('u2.l.next_cp', { n: next })); else hints.push(t('u2.l.all_cp'));
  if (lvl < LIFT.deepestLevel) hints.push(t('u2.l.up_deep')); else if (lvl < LIFT.anyFloorLevel) hints.push(t('u2.l.up_any'));
  info.append(
    h('div', { class: 'u2-det-h' }, h('h3', { text: tr(Z.name) }), h('span', { class: 'chip', text: lvName })),
    h('div', { class: 'u2-kv' }, h('span', { text: t('u2.map.depth', { n: deep, max }) }), bar(deep, max, 'gold')),
    ...(boss ? [h('p', { class: 'u2-note warn', text: t('u2.map.boss_floor', { n: boss }) + (G.state?.flags?.['boss_' + Z.mine.boss.id] ? ' ✔' : '') })] : []),
    h('ul', { class: 'u2-lhints' }, hints.map(s => h('li', { text: s }))));

  const ores = [...new Set(Z.ores.map(o => o[0]))].filter(o => ITEMS[o] && o !== 'stone');
  const C = G.systems.collection;
  const rows = new Map();
  for (const f of stops) {
    const here = f === cur;
    const oresAt = f > 0 ? ores.filter(o => Z.ores.some(r => r[0] === o && f >= r[2] && f <= r[3])).slice(0, 6) : [];
    const label = f === 0 ? t('mine.surface') : t('hud.floor', { n: f });
    const sub = f === 0 ? t('u2.l.surface_d', { zone: tr(Z.name) }) : '';
    const tg = h('span', { class: 'u2-ltg' },
      here ? h('span', { class: 'chip ok', text: t('u2.map.here') }) : null,
      f > 0 && f === deep ? h('span', { class: 'chip', text: t('u2.l.deepest') }) : null,
      f > 0 && f === boss ? h('span', { class: 'chip bad', text: t('u2.l.boss') }) : null);
    const r = h('button', {
      class: 'u2-lstop' + (here ? ' here' : ''), type: 'button', role: 'option', 'data-f': String(f), 'aria-selected': 'false',
      onclick: () => { if (sel === f && f !== cur) go(); else { select(f); sfx('ui_tab'); } },
    }, glyphImg(f === 0 ? 'ladder_up' : 'lift', 2, 'ico glyph'),
      h('span', { class: 'u2-lname' }, h('b', { text: label }), sub ? h('small', { text: sub }) : null,
        oresAt.length ? h('span', { class: 'u2-lores' }, oresAt.map(o => { const fd = !!safe(() => C?.found?.(o), false); return h('span', { class: 'u2-ore mini r-' + ITEMS[o].rarity + (fd ? '' : ' unknown'), title: fd ? tr(ITEMS[o].name) : t('u2.col.unknown') }, itemImg(o, 1)); })) : null),
      tg);
    r.addEventListener('focus', () => { if (sel !== f) select(f); });
    rows.set(f, r); list.append(r);
    // tag on the shaft illustration
    tags.append(h('span', { class: 'u2-ltag' + (f === 0 ? ' top' : '') + (here ? ' here' : ''), 'data-f': String(f), style: { top: (floorY(f, max) / AH * 100).toFixed(2) + '%' }, onclick: () => { select(f); sfx('ui_tab'); }, text: f === 0 ? '▲' : String(f) }));
  }
  if (!stops.includes(cur)) tags.append(h('span', { class: 'u2-ltag here' + (cur === 0 ? ' top' : ''), style: { top: (floorY(cur, max) / AH * 100).toFixed(2) + '%' }, text: cur === 0 ? '●' : String(cur) }));
  if (boss && !stops.includes(boss)) tags.append(h('span', { class: 'u2-ltag boss', style: { top: (floorY(boss, max) / AH * 100).toFixed(2) + '%' }, text: '☠' }));

  // animation state
  const A = { y: floorY(cur, max), ty: floorY(cur, max), t: 0, acc: 0, k: 0, sw: 0, sh: 0, dirty: true, going: false, back: backdrop(zone, max), x: cv.getContext('2d') };
  function select(f) {
    sel = f;
    for (const [k, r] of rows) r.setAttribute('aria-selected', String(k === f));
    reveal(rows.get(f));
    for (const tg of tags.children) tg.classList.toggle('sel', tg.dataset.f === String(f));
    A.dirty = true;
    const lab = f === cur ? t('u2.map.here') : f === 0 ? t('u2.l.go_surface') : f > cur ? t('u2.l.go_down', { n: f }) : t('u2.l.go_up', { n: f });
    goBtn.replaceChildren(glyphImg(f === 0 ? 'ladder_up' : 'lift', 2, 'ico glyph'), h('span', { text: lab }));
    goBtn.disabled = f === cur;
  }
  function go() {
    if (A.going || sel === cur) return;
    A.going = true; const f = sel; A.ty = floorY(f, max);
    const fire = () => { if (G.ui.isOpen('lift')) G.ui.close('lift'); safe(() => G.systems.mining.liftTo(zone, f)); };
    if (reduced()) fire(); else { sfx('ui_confirm'); setTimeout(fire, 460); }
  }
  function draw(dt) {
    const aw = stage.clientWidth - 8, ah = stage.clientHeight - 8;
    if (aw !== A.sw || ah !== A.sh) {
      A.sw = aw; A.sh = ah; const kf = Math.min(aw / AW, ah / AH); const d = dpr();
      A.k = kf >= 1 ? Math.max(1, Math.floor(kf * d) / d) : Math.max(0.5, kf);
      frame.style.width = Math.round(AW * A.k) + 'px'; frame.style.height = Math.round(AH * A.k) + 'px'; A.dirty = true;
    }
    const anim = !reduced() && gfx() !== 'low';
    const speed = A.going ? 420 : 120;
    if (A.y !== A.ty) { const d = A.ty - A.y; const s = Math.sign(d) * Math.min(Math.abs(d), speed * dt); A.y = anim ? A.y + s : A.ty; A.dirty = true; }
    if (anim) { A.acc += dt; if (A.acc < 1 / 30 && !A.dirty) return; A.acc = 0; } else if (!A.dirty) return;
    A.dirty = false; A.t += dt;
    const x = A.x; x.imageSmoothingEnabled = false; x.drawImage(A.back, 0, 0);
    // unexplored depth veil
    if (deep < max) { const y0 = floorY(Math.max(1, deep), max) + 5; x.fillStyle = 'rgba(18,16,24,0.62)'; x.fillRect(0, y0, AW, AH - y0); x.fillStyle = 'rgba(18,16,24,0.5)'; for (let i = 0; i < AW; i += 2) x.fillRect(i, y0 - 1, 1, 1); }
    // stops: lamps (lit = lift stop), dim ledges for explored floors
    for (let f = 1; f <= max; f++) {
      const y = floorY(f, max); const stop = floors.includes(f);
      if (f > deep && !stop) continue;
      x.fillStyle = stop ? P.wood[4] : P.wood[2]; x.fillRect(SX + SW + 1, y, 6, 1);
      if (stop) {
        const fl = anim ? (hash2(f, (A.t * 8) | 0, 5) > 0.85 ? 0.6 : 1) : 1;
        x.globalAlpha = 0.25 * fl; x.fillStyle = '#ffd877'; x.fillRect(SX + SW + 4, y - 5, 7, 7); x.globalAlpha = 1;
        x.fillStyle = P.ink; x.fillRect(SX + SW + 6, y - 4, 3, 4); x.fillStyle = f === sel ? '#fff4c0' : '#ffc24a'; x.fillRect(SX + SW + 7, y - 3, 1, 2);
      }
      if (f === boss) { x.fillStyle = P.red[3]; x.fillRect(SX + SW + 1, y + 2, 6, 1); }
    }
    // selection marker (blinking chevron) on the left of the shaft
    const sy = floorY(sel, max); const on = !anim || ((A.t * 3) | 0) % 2 === 0;
    if (on) { x.fillStyle = '#ffd877'; x.fillRect(SX - 6, sy - 2, 1, 5); x.fillRect(SX - 5, sy - 1, 1, 3); x.fillRect(SX - 4, sy, 1, 1); }
    // cable + cage
    const cy = Math.round(A.y); const cx = SX + 6, cw = SW - 12;
    x.fillStyle = P.metal[2]; x.fillRect(SX + SW / 2, 7, 1, Math.max(0, cy - 9 - 7));
    x.fillStyle = P.ink; x.fillRect(cx - 1, cy - 10, cw + 2, 12);
    x.fillStyle = P.metal[2]; x.fillRect(cx, cy - 9, cw, 10);
    x.fillStyle = '#2a2030'; x.fillRect(cx + 1, cy - 8, cw - 2, 8);
    x.fillStyle = '#ffd877'; x.globalAlpha = 0.85; x.fillRect(cx + 2, cy - 7, cw - 4, 2); x.globalAlpha = 1;
    x.fillStyle = P.metal[4]; for (let i = cx + 1; i < cx + cw - 1; i += 3) x.fillRect(i, cy - 8, 1, 8);
    x.fillStyle = P.metal[5]; x.fillRect(cx, cy - 9, cw, 1); x.fillStyle = P.metal[1]; x.fillRect(cx, cy, cw, 1);
  }

  c.root._tick = draw;
  c.root._focus = () => { reveal(rows.get(sel)); if (G.input?.lastDevice !== 'touch') rows.get(sel)?.focus({ preventScroll: true }); };
  select(sel);
  return c.root;
}

registerScreen({
  id: 'lift', pause: true, modal: true, className: 'u2-screen',
  build,
  onOpen(el) { requestAnimationFrame(() => { el._tick?.(0); el._focus?.(); }); },
  update(dt, el) { try { el._tick?.(dt); } catch (e) { if (!el._err) { el._err = true; console.error('lift update', e); } } },
  onKey(e, el) { return navKeys(e, el); },
  onBack(el) { return closeSheet(el); },
});
