// Cart station: ride the old ore-cart rails to another unlocked region. Owner: UI screens B.
// Left: the painted parchment world map with the rail route to the selected destination and a little
// cart rolling along it; locked regions stay veiled. Right: every region with its status, blurb and,
// for locked ones, the exact unlock requirements. Travel: G.systems.mining.cartTravel(id)
// (fallback G.world.travel(id, 'cart')). params: { from?, destinations? }
import { registerScreen } from '../ui.js';
import { G } from '../../G.js';
import { ZONES, ZONE_IDS } from '../../data/zones.js';
import { ITEMS } from '../../data/items.js';
import { zoneUnlocked, requirementList } from '../../systems/unlock.js';
import { P } from '../../art/palette.js';
import { h, t, tr, chrome, navKeys, closeSheet, uiImg, itemImg, btn, bar, safe, gfx, reduced, sfx, reveal, hubOf } from './u2-kit.js';
import { glyphImg } from './u2-glyphs.js';
import { worldCanvas, WM_W, WM_H, ZONE_POS, routePath, makeCanvas } from './u2-worldart.js';

const dpr = () => (typeof devicePixelRatio === 'number' && devicePixelRatio > 0 ? devicePixelRatio : 1);
let CART = null;
function cartSprite() {          // 11x9 ore cart with a lantern, ink outlined
  if (CART) return CART;
  const rows = [
    '....kk.....',
    '...kyyk....',
    'kkkkkkkkkkk',
    'kbbBBBBBbbk',
    'kbwwwwwwwbk',
    'kbbbbbbbbbk',
    '.kbbbbbbbk.',
    '.kkMkkkMkk.',
    '..kmk.kmk..',
  ];
  const pal = { k: '#1a1420', y: '#ffd877', b: P.wood[3], B: P.copper[4], w: P.wood[5], M: P.metal[4], m: P.metal[2] };
  const c = makeCanvas(11, 9); const x = c.getContext('2d');
  rows.forEach((r, j) => [...r].forEach((ch, i) => { if (pal[ch]) { x.fillStyle = pal[ch]; x.fillRect(i, j, 1, 1); } }));
  CART = c; return c;
}

function dests(params) {
  const live = safe(() => G.systems.mining.cartDestinations(), null);
  if (Array.isArray(live) && live.length) return live;
  if (Array.isArray(params.destinations) && params.destinations.length) return params.destinations;
  const s = G.state; const here = hubOf(G.zone?.id);
  return ZONE_IDS.map(id => ({ id, name: tr(ZONES[id].name), unlocked: !!s && zoneUnlocked(s, id), here: id === here, reqs: s ? requirementList(s, id).filter(r => !r.done).map(r => t(r.key, r)) : [] }));
}

function build(params = {}) {
  const list = dests(params);
  const from = (list.find(d => d.here) || {}).id || hubOf(params.from || G.zone?.id);
  const locked = list.filter(d => !d.unlocked).map(d => d.id);
  const open = list.filter(d => d.unlocked && !d.here);
  let sel = (open[0] || list.find(d => !d.here) || list[0]).id;

  const c = chrome({ title: t('u2.tr.title'), icon: null, cls: 'u2-panel u2-tp', wide: 'min(1280px, 100%)' });
  c.head.prepend(glyphImg('cart', 2, 'ico glyph'));
  c.body.classList.remove('scroll'); c.body.classList.add('u2-body');
  const cv = h('canvas', { class: 'u2-cv', width: WM_W, height: WM_H, 'aria-hidden': 'true' });
  const pins = h('div', { class: 'u2-pins', 'aria-hidden': 'true' });
  const frame = h('div', { class: 'u2-frame parch-frame' }, cv, pins);
  const stage = h('div', { class: 'u2-stage' }, frame);
  const rows = h('div', { class: 'u2-trlist scroll', role: 'listbox', 'aria-label': t('u2.tr.dest') });
  const det = h('div', { class: 'u2-trdet', 'aria-live': 'polite' });
  const goBtn = h('button', { class: 'btn primary u2-go', type: 'button', onclick: () => go() });
  const side = h('aside', { class: 'u2-side u2-trside u2-det' }, h('h4', { text: t('u2.tr.dest') }), rows, det, h('div', { class: 'u2-lfoot' }, goBtn));
  c.body.append(h('p', { class: 'u2-trnote' }, uiImg('map', 1), h('span', { text: t('u2.tr.note') })), h('div', { class: 'u2-map u2-trmap' }, stage, side));

  const btns = new Map();
  for (const d of list) {
    const Z = ZONES[d.id]; if (!Z) continue;
    const status = d.here ? h('span', { class: 'chip ok', text: t('u2.map.here') }) : d.unlocked ? null : h('span', { class: 'chip bad' }, uiImg('lock', 1), t('u2.map.locked'));
    const b = h('button', {
      class: 'u2-trrow' + (d.unlocked ? '' : ' locked') + (d.here ? ' here' : ''), type: 'button', role: 'option', 'aria-selected': 'false', 'data-zone': d.id,
      onclick: () => { if (sel === d.id && d.unlocked && !d.here) go(); else { select(d.id); sfx('ui_tab'); } },
    }, glyphImg(d.here ? 'pin' : d.unlocked ? 'cart' : 'gate', 2, 'ico glyph'), h('span', { class: 'u2-lname' }, h('b', { text: d.name || tr(Z.name) }), h('small', { text: tr(Z.blurb) })), status);
    b.addEventListener('focus', () => { if (sel !== d.id) select(d.id); });
    btns.set(d.id, b); rows.append(b);
    const zp = ZONE_POS[d.id];
    if (zp) pins.append(h('span', {
      class: 'u2-zpin flat' + (d.unlocked ? '' : ' locked') + (d.here ? ' here' : '') + (zp.under ? ' under' : ''), 'data-zone': d.id,
      style: { left: (zp.x / WM_W * 100).toFixed(2) + '%', top: (zp.y / WM_H * 100).toFixed(2) + '%' },
      onclick: () => { select(d.id); sfx('ui_tab'); btns.get(d.id)?.focus({ preventScroll: true }); },
    }, d.unlocked ? null : uiImg('lock', 1, 'ico tiny'), h('span', { text: d.name || tr(Z.name) })));
  }

  const A = { base: worldCanvas(locked), x: cv.getContext('2d'), t: 0, acc: 0, k: 0, sw: 0, sh: 0, dirty: true, going: 0, pts: null, len: 0, u: 0 };
  function select(id) {
    sel = id; const d = list.find(q => q.id === id) || {};
    for (const [k, b] of btns) b.setAttribute('aria-selected', String(k === id));
    reveal(btns.get(id));
    for (const p of pins.children) p.setAttribute('aria-pressed', String(p.dataset.zone === id));
    // flatten the route once per selection: [x0,y0,x1,y1,...] + cumulative length
    const polys = routePath(from, id); const pts = [];
    for (const pl of polys) for (const [px, py] of pl) { const n = pts.length; if (n >= 2 && pts[n - 2] === px && pts[n - 1] === py) continue; pts.push(px, py); }
    let len = 0; for (let i = 2; i < pts.length; i += 2) len += Math.hypot(pts[i] - pts[i - 2], pts[i + 1] - pts[i - 1]);
    A.pts = pts.length >= 4 ? pts : null; A.len = len; A.u = 0; A.dirty = true;
    // details
    const Z = ZONES[id]; det.replaceChildren();
    det.append(h('div', { class: 'u2-det-h' }, h('h3', { text: d.name || tr(Z.name) }),
      d.here ? h('span', { class: 'chip ok', text: t('u2.map.here') }) : d.unlocked ? h('span', { class: 'chip', text: (G.state?.zones?.visited || []).includes(id) ? t('u2.map.visited') : t('u2.map.unlocked') }) : h('span', { class: 'chip bad' }, uiImg('lock', 1), t('u2.map.locked'))));
    if (!d.unlocked) {
      const reqs = G.state ? requirementList(G.state, id) : [];
      det.append(h('h4', { text: t('u2.map.requires') }), h('ul', { class: 'u2-reqs' }, reqs.length ? reqs.map(r => h('li', { class: r.done ? 'ok' : 'no' }, uiImg(r.done ? 'check' : 'cross', 1), h('span', { text: t(r.key, r) })))
        : (d.reqs || []).length ? d.reqs.map(s => h('li', { class: 'no' }, uiImg('cross', 1), h('span', { text: s }))) : h('li', { class: 'no' }, h('span', { text: t('u2.map.req_story') }))));
    } else if (Z.mine) {
      const deep = safe(() => G.systems.mining.deepest(id), 0) || 0;
      const ores = [...new Set(Z.ores.map(o => o[0]))].filter(o => ITEMS[o] && o !== 'stone').slice(0, 8);
      const C = G.systems.collection;
      det.append(h('div', { class: 'u2-kv' }, h('span', { text: t('u2.map.depth', { n: deep, max: Z.mine.floors }) }), bar(deep, Z.mine.floors, 'gold')),
        h('div', { class: 'u2-ores' }, ores.map(o => { const fd = !!safe(() => C?.found?.(o), false); return h('span', { class: 'u2-ore r-' + ITEMS[o].rarity + (fd ? '' : ' unknown'), title: fd ? tr(ITEMS[o].name) : t('u2.col.unknown') }, itemImg(o, 2)); })));
    }
    const lab = d.here ? t('u2.map.here') : d.unlocked ? t('u2.tr.go', { zone: d.name || tr(Z.name) }) : t('u2.map.locked');
    goBtn.replaceChildren(glyphImg(d.unlocked ? 'cart' : 'gate', 2, 'ico glyph'), h('span', { text: lab }));
    goBtn.disabled = !d.unlocked || !!d.here;
  }
  function go() {
    const d = list.find(q => q.id === sel); if (!d || !d.unlocked || d.here || A.going) return;
    A.going = 1;
    const fire = () => {
      if (G.ui.isOpen('travel')) G.ui.close('travel');
      const M = G.systems?.mining;
      if (M?.cartTravel) M.cartTravel(d.id); else G.world?.travel?.(d.id, 'cart', { reason: 'cart' });
    };
    if (reduced() || !A.pts) fire(); else { sfx('ui_confirm'); A.u = 0; setTimeout(fire, 520); }
  }
  function draw(dt) {
    const aw = stage.clientWidth - 8, ah = stage.clientHeight - 8;
    if (aw !== A.sw || ah !== A.sh) {
      A.sw = aw; A.sh = ah; const kf = Math.min(aw / WM_W, ah / WM_H); const d = dpr();
      A.k = kf >= 1 ? Math.max(1, Math.floor(kf * d) / d) : Math.max(0.25, kf);
      frame.style.width = Math.round(WM_W * A.k) + 'px'; frame.style.height = Math.round(WM_H * A.k) + 'px'; frame.style.setProperty('--k', A.k); A.dirty = true;
    }
    const anim = !reduced() && gfx() !== 'low';
    if (anim) { A.acc += dt; A.t += dt; if (A.acc < 1 / 30 && !A.dirty) return; } else if (!A.dirty) return;
    const step = A.acc || dt; A.acc = 0; A.dirty = false;
    const x = A.x; x.imageSmoothingEnabled = false; x.clearRect(0, 0, WM_W, WM_H); x.drawImage(A.base, 0, 0);
    const lockedSel = locked.includes(sel);
    if (A.pts) {
      // rails: sleepers + two-tone line along the route
      const p = A.pts; let k = 0;
      for (let i = 2; i < p.length; i += 2) {
        const x0 = p[i - 2], y0 = p[i - 1], x1 = p[i], y1 = p[i + 1]; const n = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0)) || 1;
        for (let s = 0; s < n; s++, k++) {
          const px = Math.round(x0 + (x1 - x0) * s / n), py = Math.round(y0 + (y1 - y0) * s / n);
          x.fillStyle = '#3a2618'; x.fillRect(px, py + 1, 1, 1);
          x.fillStyle = lockedSel ? '#c8a070' : (k % 4 === 0 ? P.wood[2] : '#e8d0a0'); x.fillRect(px, py, 1, 1);
        }
      }
      // cart rolling along the route (loops; faster when departing)
      if (!lockedSel && A.len > 0) {
        const speed = A.going ? 140 : 26; const total = A.len + 30;
        A.u = anim ? (A.u + speed * step) % total : A.len * 0.5;
        const u = Math.min(A.len, A.u); let rem = u, cx = p[0], cy = p[1];
        for (let i = 2; i < p.length; i += 2) {
          const sl = Math.hypot(p[i] - p[i - 2], p[i + 1] - p[i - 1]);
          if (rem <= sl) { const f = sl ? rem / sl : 0; cx = p[i - 2] + (p[i] - p[i - 2]) * f; cy = p[i - 1] + (p[i + 1] - p[i - 1]) * f; break; }
          rem -= sl; cx = p[i]; cy = p[i + 1];
        }
        const cs = cartSprite(); const bob = anim && ((A.t * 12) | 0) % 2 ? 1 : 0;
        x.drawImage(cs, Math.round(cx - 5), Math.round(cy - 8 - bob));
        if (A.going && anim) { x.fillStyle = 'rgba(255,248,238,0.7)'; for (let i = 1; i < 4; i++) x.fillRect(Math.round(cx - 6 - i * 3), Math.round(cy - 3 + ((i + ((A.t * 10) | 0)) % 2)), 2, 1); }
      }
    }
    // selected ring
    const zp = ZONE_POS[sel];
    if (zp) {
      const rx = Math.max(12, zp.r * 0.62), ry = zp.under ? rx * 0.42 : rx * 0.62; const N = 72; const rot = anim ? A.t * 0.5 : 0;
      for (let i = 0; i < N; i++) {
        if ((i >> 1) % 2) continue; const a = i / N * Math.PI * 2 + rot;
        const px = Math.round(zp.x + Math.cos(a) * rx), py = Math.round(zp.y + Math.sin(a) * ry);
        x.fillStyle = '#3a2618'; x.fillRect(px, py + 1, 1, 1); x.fillStyle = lockedSel ? '#e0c8a0' : '#fff4c0'; x.fillRect(px, py, 1, 1);
      }
    }
    // station marker where you stand
    const hz = ZONE_POS[from];
    if (hz) { const ph = anim ? (A.t % 1.6) / 1.6 : 0.4; const r = 3 + ph * 9; x.globalAlpha = 1 - ph; x.fillStyle = '#5fe0c8'; for (let i = 0; i < 24; i++) { const a = i / 24 * Math.PI * 2; x.fillRect(Math.round(hz.x + Math.cos(a) * r), Math.round(hz.y + Math.sin(a) * r * 0.6), 1, 1); } x.globalAlpha = 1; }
  }

  c.root._tick = draw;
  c.root._focus = () => { reveal(btns.get(sel)); if (G.input?.lastDevice !== 'touch') btns.get(sel)?.focus({ preventScroll: true }); };
  select(sel);
  return c.root;
}

registerScreen({
  id: 'travel', pause: true, modal: true, className: 'u2-screen',
  build,
  onOpen(el) { requestAnimationFrame(() => { el._tick?.(0); el._focus?.(); }); },
  update(dt, el) { try { el._tick?.(dt); } catch (e) { if (!el._err) { el._err = true; console.error('travel update', e); } } },
  onKey(e, el) { return navKeys(e, el); },
  onBack(el) { return closeSheet(el); },
});
