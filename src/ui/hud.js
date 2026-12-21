// In-game HUD (DOM over the canvas). Contract: createHud(root) -> { update(dt), show(bool), flashCoins(), notifySave(kind) }
// Layout: vitals (hearts, stamina, coins) top-left; tracked quest below it; clock/date/weather,
// system buttons (bag, minimap toggle, menu) and the collapsible minimap top-right; quickbar
// bottom-centre; autosave indicator + optional FPS next to the clock. The play centre stays clear.
// Every DOM write happens only when the underlying value changed.
import { G } from '../G.js';
import { h } from './ui.js';
import { t, tr, onLang, num, getLang } from '../i18n/i18n.js';
import { events } from '../core/events.js';
import { ITEMS } from '../data/items.js';
import { BALANCE } from '../data/balance.js';
import { TERRAIN_LIST } from '../world/terrain.js';
import { icon, itemIcon } from './shell-icons.js';
import { installShellArt } from './shell-art.js';
import { createPadNav, seasonName, zoneLabel } from './shell-kit.js';

const QB = 8;                    // quickbar slots (first bag slots)
const MM_W = 78, MM_H = 56;      // minimap window in tiles
const PREF_KEY = 'stonemining:hud';
const loadPrefs = () => { try { return JSON.parse(localStorage.getItem(PREF_KEY) || '{}') || {}; } catch (_) { return {}; } };
const savePrefs = p => { try { localStorage.setItem(PREF_KEY, JSON.stringify(p)); } catch (_) { } };

export function createHud(root) {
  installShellArt();
  const prefs = loadPrefs();
  const img = (name, s, cls) => { const i = h('img', { alt: '', draggable: 'false', class: cls || null }); const u = icon(name, s); if (u) i.src = u; return i; };
  // ---------- DOM ----------
  const el = h('div', { id: 'hud', class: 'off' });
  const hz = h('div', { class: 'hz' }); el.append(hz);
  const hearts = h('div', { class: 'hud-hearts', role: 'img' });
  const stBar = h('div', { class: 'bar', role: 'progressbar', 'aria-valuemin': '0' }, h('b'), h('i'));
  const stRow = h('div', { class: 'hud-st' }, img('stamina', 2), stBar);
  const coinVal = h('span', { class: 'v', text: '0' }), coinDelta = h('span', { class: 'delta' });
  const coins = h('div', { class: 'hud-coins' }, img('coin', 2), coinVal, coinDelta);
  const vitals = h('div', { class: 'hud-vitals plate' }, hearts, stRow, coins);
  const qT = h('span', { class: 'q-tt' }), qD = h('div', { class: 'q-d' }), qP = h('div', { class: 'q-p' });
  const quest = h('button', { class: 'hud-quest', type: 'button', hidden: true, onclick: () => { G.audio?.sfx?.('ui_click'); G.ui.open('journal'); } },
    h('div', { class: 'q-t' }, img('quest', 1), qT), qD, qP);
  // tutorial tracker: current step of the guided tutorial; tap for Help > How to Play
  const tT = h('span', { class: 'q-tt' }), tS = h('div', { class: 'q-d tstep' }), tBarI = h('i');
  const tutEl = h('button', { class: 'hud-quest hud-tut', type: 'button', hidden: true, onclick: () => { G.audio?.sfx?.('ui_click'); G.ui.open('help', { tab: 'howto' }); } },
    h('div', { class: 'q-t' }, img('lantern', 1), tT), tS, h('span', { class: 'tbar' }, tBarI));
  // top-right
  const wx = img('sun', 2, 'wx'), tm = h('div', { class: 'tm', text: '06:00' }), seasonIco = img('season_0', 1), dtTxt = h('span');
  const clock = h('div', { class: 'hud-clock plate', role: 'timer' }, wx, tm, h('div', { class: 'dt' }, seasonIco, dtTxt));
  const saveTxt = h('span'); const save = h('div', { class: 'hud-save', role: 'status', 'aria-live': 'polite' }, img('save', 1), saveTxt);
  const fps = h('div', { class: 'hud-fps', hidden: true });
  const btn = (ico, onclick, cls = '') => h('button', { class: 'hud-btn plate ' + cls, type: 'button', onclick: e => { G.audio?.sfx?.('ui_click'); onclick(e); } }, img(ico, 2));
  const bagBtn = btn('bag', () => G.ui.toggle('inventory'));
  const mapBtn = btn('map', () => setMinimap(!mmOpen));
  const menuBtn = btn('menu', () => G.ui.open('pause'));
  const mmCanvas = h('canvas', { width: MM_W, height: MM_H }); const mmZone = h('span', { class: 'mm-zone' });
  const minimap = h('button', { class: 'hud-map plate', type: 'button', onclick: () => { G.audio?.sfx?.('ui_click'); if (!G.ui.open('map')) setMinimap(false); } }, mmCanvas, mmZone);
  const tr_ = h('div', { class: 'hud-tr' }, h('div', { class: 'hud-trow' }, h('div', { class: 'hud-status' }, fps, save), clock, bagBtn, mapBtn, menuBtn), minimap);
  // quickbar
  const qbLabel = h('div', { class: 'qb-label' });
  const slots = [];
  const qb = h('div', { class: 'hud-qb plate', role: 'toolbar' }, qbLabel);
  for (let i = 0; i < QB; i++) {
    const it = h('img', { class: 'it', alt: '', draggable: 'false', hidden: true }), q = h('span', { class: 'q' }), n = h('span', { class: 'n', text: String(i + 1) });
    const b = h('button', { class: 'qs', type: 'button', 'data-i': i, onclick: () => select(i, true) }, it, q, n);
    slots.push({ b, it, q, id: undefined, qty: -1, keep: false, rar: '' }); qb.append(b);
  }
  hz.append(vitals, h('div', { class: 'hud-left' }, quest, tutEl), tr_, qb);
  root.append(el);

  // ---------- labels (bilingual) ----------
  function labels() {
    bagBtn.title = t('hud.bag') + keyHint('inventory'); bagBtn.setAttribute('aria-label', t('hud.bag'));
    mapBtn.title = t('hud.minimap'); mapBtn.setAttribute('aria-label', t('hud.minimap'));
    menuBtn.title = t('hud.menu') + keyHint('menu'); menuBtn.setAttribute('aria-label', t('hud.menu'));
    minimap.title = t('hud.open_map') + keyHint('map'); minimap.setAttribute('aria-label', t('hud.open_map'));
    quest.title = t('hud.open_journal') + keyHint('journal');
    qb.setAttribute('aria-label', t('hud.quickbar'));
    stBar.setAttribute('aria-label', t('hud.st'));
    last.hp = last.hpMax = last.st = last.day = last.qv = last.zone = last.wx = -1; last.tmk = '';
    for (const s of slots) s.id = undefined;
  }
  const keyHint = a => { const k = (G.settings?.keys?.[a] || [])[0]; return k ? ' (' + keyName(k) + ')' : ''; };

  // ---------- state ----------
  const last = { hp: -1, hpMax: -1, st: -1, stMax: -1, coins: -1, disp: 0, sel: -1, day: -1, tmk: '', wx: -1, season: -1, zone: -1, qv: -1, fpsT: 0, mmTile: -1, mmBuilt: null, mmT: 0, qbT: 0, deltaT: 0, tutT: 0, tutKey: null, tutCount: -1, tutFin: 0 };
  let visible = false, mmOpen = prefs.minimap ?? !matchMedia('(pointer: coarse)').matches;
  let heartImgs = [], hitT = 0, saveT = 0, labelT = 0;
  const padNav = createPadNav();
  function setMinimap(on) { mmOpen = on; minimap.hidden = !on; mapBtn.classList.toggle('on', on); prefs.minimap = on; savePrefs(prefs); last.mmTile = -1; }
  setMinimap(mmOpen);

  // ---------- vitals ----------
  function heartUnit(max) { return 5 * Math.max(1, Math.ceil(max / 60)); }
  function renderHearts(hp, max) {
    const unit = heartUnit(max), n = Math.ceil(max / unit);
    if (heartImgs.length !== n) { hearts.textContent = ''; heartImgs = []; for (let i = 0; i < n; i++) { const im = h('img', { alt: '', draggable: 'false' }); heartImgs.push(im); hearts.append(im); } }
    for (let i = 0; i < n; i++) {
      const v = hp - i * unit; const name = v >= unit ? 'heart' : v >= unit / 2 ? 'heart_half' : v > 0 ? 'heart_half' : 'heart_empty';
      const u = icon(name, 2); if (heartImgs[i].dataset.k !== name) { heartImgs[i].dataset.k = name; heartImgs[i].src = u; }
    }
    hearts.setAttribute('aria-label', t('hud.hp') + ' ' + Math.ceil(hp) + '/' + max);
    hearts.classList.toggle('low', hp > 0 && hp <= max * .25);
  }
  function vitalsTick(dt) {
    const p = G.state.player;
    const hp = Math.max(0, Math.ceil(p.hp)), hpMax = p.hpMax | 0;
    if (hp !== last.hp || hpMax !== last.hpMax) {
      if (hp < last.hp && last.hp >= 0) { hearts.classList.remove('hit'); void hearts.offsetWidth; hearts.classList.add('hit'); hitT = .35; }
      last.hp = hp; last.hpMax = hpMax; renderHearts(hp, hpMax);
    }
    if (hitT > 0 && (hitT -= dt) <= 0) hearts.classList.remove('hit');
    const st = Math.round(p.st * 2) / 2, stMax = p.stMax;
    if (st !== last.st || stMax !== last.stMax) {
      const k = Math.max(0, Math.min(1, st / stMax));
      stBar.lastChild.style.transform = 'scaleX(' + k.toFixed(3) + ')';
      if (st < last.st || last.st < 0) stBar.firstChild.style.transform = 'scaleX(' + Math.max(k, Math.min(1, (last.st < 0 ? st : last.st) / stMax)).toFixed(3) + ')';
      else stBar.firstChild.style.transform = 'scaleX(' + k.toFixed(3) + ')';
      clearTimeout(stBar._t); stBar._t = setTimeout(() => { stBar.firstChild.style.transform = 'scaleX(' + k.toFixed(3) + ')'; }, 30);
      stBar.classList.toggle('low', k > 0 && k <= .25); stBar.classList.toggle('empty', k <= 0);
      stBar.setAttribute('aria-valuenow', String(Math.round(st))); stBar.setAttribute('aria-valuemax', String(Math.round(stMax)));
      last.st = st; last.stMax = stMax;
    }
    // coins: animated count toward the real value
    const c = G.state.coins | 0;
    if (last.coins < 0) { last.coins = c; last.disp = c; coinVal.textContent = num(c); }
    else if (c !== last.coins) {
      const d = c - last.coins; last.coins = c;
      coinDelta.textContent = (d > 0 ? '+' : '−') + num(Math.abs(d)); coinDelta.className = 'delta on ' + (d > 0 ? 'pos' : 'neg'); last.deltaT = 1.4;
      coins.classList.remove('bump'); void coins.offsetWidth; coins.classList.add('bump');
    }
    if (last.disp !== c) {
      const diff = c - last.disp; const step = Math.sign(diff) * Math.max(1, Math.abs(diff) * Math.min(1, dt * 9));
      const nd = Math.abs(step) >= Math.abs(diff) ? c : Math.round(last.disp + step);
      if (nd !== last.disp) { last.disp = nd; coinVal.textContent = num(nd); }
    }
    if (last.deltaT > 0 && (last.deltaT -= dt) <= 0) coinDelta.classList.remove('on');
  }
  // ---------- clock ----------
  function clockTick() {
    const w = G.state.world; let now = null;
    try { now = G.systems.time?.now?.() || null; } catch (_) { now = null; }
    const min = now?.min ?? w.min ?? 360, day = now?.day ?? w.day ?? 1, season = now?.season ?? w.season ?? 0;
    const hr = Math.floor(min / 60) % 24, m10 = Math.floor((min % 60) / 10) * 10;
    const key = hr * 100 + m10;
    if (key !== last.tmk) {
      last.tmk = key; tm.textContent = String(hr).padStart(2, '0') + ':' + String(m10).padStart(2, '0');
      const night = min >= 19 * 60 || min < 6 * 60, late = min >= 24 * 60;
      clock.classList.toggle('night', night); clock.classList.toggle('late', late);
      last.wx = -1;
    }
    const weather = w.weather || 'sun'; const night = min >= 19 * 60 || min < 6 * 60;
    const wk = (night && (weather === 'sun' || weather === 'cloud') ? 'night' : weather);
    if (wk !== last.wx) { last.wx = wk; const u = icon(wk === 'sun' ? 'sun' : wk, 2) || icon('sun', 2); if (u) wx.src = u; wx.alt = t('weather.' + weather); clock.title = t('weather.' + weather); }
    const dos = ((day - 1) % BALANCE.seasonDays) + 1;
    if (dos !== last.day || season !== last.season) {
      last.day = dos; last.season = season;
      dtTxt.textContent = t('hud.date', { season: seasonName(season), day: dos });
      const u = icon('season_' + (season % 4), 1); if (u) seasonIco.src = u;
    }
  }
  // ---------- quest tracker ----------
  function questTick() {
    let v = null; try { v = G.systems.quests?.tracked?.() || null; } catch (_) { v = null; }
    if (v === last.qv) return; last.qv = v;
    if (!v) { quest.hidden = true; return; }
    quest.hidden = false;
    const o = v.objectives && v.objectives[v.current >= 0 ? v.current : 0];
    qT.textContent = v.title || '';
    qD.textContent = o ? o.text : (v.desc || '');
    const where = v.destination || o?.whereName || '';
    qP.textContent = o && o.n > 1 ? num(Math.min(o.cur, o.n)) + ' / ' + num(o.n) + (where ? '  ' + where : '') : where;
    qP.hidden = !qP.textContent;
    quest.classList.toggle('done', !!(o && o.done));
  }
  // ---------- tutorial tracker ----------
  function tutTick(dt) {
    if ((last.tutT -= dt) > 0) return; last.tutT = 0.25;
    let p = null; try { p = G.systems.tutorial?.progress?.() || null; } catch (_) { p = null; }
    if (!p) { tutEl.hidden = true; last.tutKey = null; return; }
    if (p.finished && last.tutCount >= 0 && last.tutCount < p.total) last.tutFin = 5;   // just finished: show it briefly
    last.tutCount = p.count;
    if (last.tutFin > 0) last.tutFin -= 0.25;
    const show = p.on || last.tutFin > 0;
    const key = show ? (p.on ? p.count + ':' + p.current : 'fin') + ':' + getLang() : '';
    if (key === last.tutKey) return; last.tutKey = key;
    tutEl.hidden = !show; if (!show) return;
    tutEl.classList.toggle('fin', !p.on);
    tT.textContent = t('help.tut_hud', { n: p.count, total: p.total });
    tS.textContent = p.on ? t('help.s.' + p.current) : t('help.tut_hud_done');
    tBarI.style.width = Math.round(p.count / p.total * 100) + '%';
  }
  // ---------- quickbar ----------
  function select(i, fromClick) {
    const s = G.state; if (!s) return;
    const size = s.inv.slots.length; i = ((i % Math.min(QB, size)) + Math.min(QB, size)) % Math.min(QB, size);
    if (s.sel === i && !fromClick) return;
    s.sel = i; G.audio?.sfx?.('ui_tab'); events.emit('quickbar:select', { i });
    const sl = s.inv.slots[i];
    showLabel(sl ? tr(ITEMS[sl.id]?.name) : t('hud.empty_slot'));
    slots[i].b.classList.remove('pop'); void slots[i].b.offsetWidth; slots[i].b.classList.add('pop');
    qbTick(true);
  }
  function showLabel(text) { qbLabel.textContent = text; qbLabel.classList.add('on'); labelT = 1.3; }
  function qbTick(force) {
    const s = G.state; const inv = s.inv.slots;
    for (let i = 0; i < QB; i++) {
      const S = slots[i], sl = inv[i];
      if (i >= inv.length) { if (!S.b.hidden) S.b.hidden = true; continue; } else if (S.b.hidden) S.b.hidden = false;
      const id = sl ? sl.id : null, q = sl ? sl.q : 0, keep = !!(sl && sl.keep);
      if (id !== S.id) {
        S.id = id;
        if (id) { const u = itemIcon(id, 2, ITEMS[id]?.cat); if (u) { S.it.src = u; S.it.hidden = false; } else S.it.hidden = true; const r = ITEMS[id]?.rarity || 'common'; if (r !== S.rar) { if (S.rar) S.b.classList.remove('r-' + S.rar); S.b.classList.add('r-' + r); S.rar = r; } S.b.title = tr(ITEMS[id]?.name) + ' (' + (i + 1) + ')'; }
        else { S.it.hidden = true; if (S.rar) S.b.classList.remove('r-' + S.rar); S.rar = ''; S.b.title = t('hud.empty_slot') + ' (' + (i + 1) + ')'; }
        S.qty = -1;
      }
      if (q !== S.qty) { S.qty = q; S.q.textContent = q > 1 ? String(q) : ''; }
      if (keep !== S.keep) { S.keep = keep; S.b.classList.toggle('keep', keep); }
    }
    const sel = s.sel | 0;
    if (sel !== last.sel || force) { if (last.sel >= 0 && slots[last.sel]) { slots[last.sel].b.classList.remove('sel'); slots[last.sel].b.removeAttribute('aria-pressed'); } if (slots[sel]) { slots[sel].b.classList.add('sel'); slots[sel].b.setAttribute('aria-pressed', 'true'); } last.sel = sel; }
  }
  // keyboard: number keys / next / prev (doesn't consume the key)
  G.input?.onKey?.(e => {
    if (!visible || e.repeat || G.mode !== 'play' || G.paused || G.ui?.top?.()) return false;
    const K = G.settings.keys || {};
    for (let i = 0; i < QB; i++) if ((K['slot' + (i + 1)] || []).includes(e.code)) { select(i); return false; }
    if ((K.nextSlot || []).includes(e.code)) select((G.state.sel | 0) + 1);
    else if ((K.prevSlot || []).includes(e.code)) select((G.state.sel | 0) - 1);
    return false;
  });
  // mouse wheel over the world cycles the quickbar
  G.display?.canvas?.addEventListener('wheel', e => { if (!visible || G.mode !== 'play' || G.paused) return; select((G.state.sel | 0) + (e.deltaY > 0 ? 1 : -1)); }, { passive: true });
  // gamepad shoulder buttons
  const padPrev = { nextSlot: false, prevSlot: false };
  function padSlots() {
    const inp = G.input; if (!inp || inp.lastDevice !== 'gamepad' || G.paused) { padPrev.nextSlot = padPrev.prevSlot = false; return; }
    for (const k in padPrev) { const on = inp.down(k); if (on && !padPrev[k]) select((G.state.sel | 0) + (k === 'nextSlot' ? 1 : -1)); padPrev[k] = on; }
  }

  // ---------- minimap ----------
  const termCol = new Map(); let sampleCtx = null;
  function terrainColor(idx) {
    let c = termCol.get(idx); if (c !== undefined) return c;
    const d = TERRAIN_LIST[idx]; c = 0xff1a1420;
    if (d && d.id !== 'void') {
      const A = G.atlas; const name = A.has('tv:' + d.id + ':0') ? 'tv:' + d.id + ':0' : A.has('tl:' + d.id + ':0') ? 'tl:' + d.id + ':0' : null;
      let r = 90, g = 80, b = 100;
      if (name) {
        try {
          // copy into a private scratch canvas first: reading back the shared atlas page would make
          // the browser de-accelerate it (slower world rendering)
          const s = A.get(name), sw = Math.min(16, s.w), sh = Math.min(16, s.h);
          if (!sampleCtx) { const sc = document.createElement('canvas'); sc.width = sc.height = 16; sampleCtx = sc.getContext('2d', { willReadFrequently: true }); }
          sampleCtx.clearRect(0, 0, 16, 16); sampleCtx.drawImage(s.img, s.sx, s.sy, sw, sh, 0, 0, sw, sh);
          const x = sampleCtx.getImageData(0, 0, sw, sh).data;
          let n = 0; r = g = b = 0; for (let i = 0; i < x.length; i += 4) if (x[i + 3] > 0) { r += x[i]; g += x[i + 1]; b += x[i + 2]; n++; }
          if (n) { r /= n; g /= n; b /= n; } else { r = 90; g = 80; b = 100; }
        } catch (_) { /* tainted or missing: heuristic below */ }
      } else {
        const id = d.id; if (/water|lava|abyss|starwater/.test(id)) { r = 40; g = 110; b = 160; } if (/lava/.test(id)) { r = 220; g = 90; b = 30; }
        else if (/grass|moss/.test(id)) { r = 80; g = 140; b = 70; } else if (/sand|dune/.test(id)) { r = 210; g = 180; b = 120; } else if (/snow|ice/.test(id)) { r = 200; g = 220; b = 235; }
      }
      if (d.solid && !d.liquid) { r *= .55; g *= .5; b *= .62; }
      c = (255 << 24 | (b & 255) << 16 | (g & 255) << 8 | (r & 255)) >>> 0;
    }
    termCol.set(idx, c); return c;
  }
  let mmBase = null, mmImg = null;
  function buildMinimap(z) {
    if (!mmBase || mmBase.width !== z.w || mmBase.height !== z.h) { mmBase = document.createElement('canvas'); mmBase.width = z.w; mmBase.height = z.h; mmImg = mmBase.getContext('2d').createImageData(z.w, z.h); }
    const data = new Uint32Array(mmImg.data.buffer); const T = z.terrain, S = z.solidT;
    for (let i = 0, n = z.w * z.h; i < n; i++) {
      let c = terrainColor(T[i]);
      if (S[i]) { const r = c & 255, g = (c >> 8) & 255, b = (c >> 16) & 255; c = (255 << 24 | ((b * .62) | 0) << 16 | ((g * .6) | 0) << 8 | ((r * .66) | 0)) >>> 0; }
      data[i] = c;
    }
    const x = mmBase.getContext('2d'); x.putImageData(mmImg, 0, 0);
    x.fillStyle = '#f2cd4c'; for (const w of z.warps || []) x.fillRect(w.x, w.y, Math.max(1, w.w || 1), Math.max(1, w.h || 1));
    last.mmBuilt = z; last.mmT = 0; last.mmTile = -1;
  }
  const mctx = mmCanvas.getContext('2d');
  function minimapTick(dt) {
    const z = G.zone, p = G.player; if (!z || !p || !mmOpen) return;
    if (last.mmBuilt !== z) { buildMinimap(z); const lbl = zoneLabel(z.id); if (mmZone.textContent !== lbl) mmZone.textContent = lbl; }
    else if ((last.mmT += dt) > 4) buildMinimap(z);
    const tx = Math.floor(p.x / 16), ty = Math.floor((p.y - 4) / 16), key = ty * 4096 + tx;
    if (key === last.mmTile) return; last.mmTile = key;
    const sx = Math.max(0, Math.min(z.w - MM_W, tx - (MM_W >> 1))), sy = Math.max(0, Math.min(z.h - MM_H, ty - (MM_H >> 1)));
    mctx.fillStyle = '#120e18'; mctx.fillRect(0, 0, MM_W, MM_H);
    const ox = z.w < MM_W ? (MM_W - z.w) >> 1 : 0, oy = z.h < MM_H ? (MM_H - z.h) >> 1 : 0;
    mctx.drawImage(mmBase, sx, sy, Math.min(MM_W, z.w), Math.min(MM_H, z.h), ox, oy, Math.min(MM_W, z.w), Math.min(MM_H, z.h));
    const px = tx - sx + ox, py = ty - sy + oy;
    mctx.fillStyle = '#1a1420'; mctx.fillRect(px - 2, py - 2, 5, 5);
    mctx.fillStyle = '#fff4e0'; mctx.fillRect(px - 1, py - 1, 3, 3);
    mctx.fillStyle = '#5fe0c8'; mctx.fillRect(px, py, 1, 1);
  }
  events.on('zone:enter', () => { last.mmBuilt = null; });

  // ---------- autosave indicator ----------
  function saveState(kind) {
    save.classList.remove('busy', 'err');
    if (kind === 'start') { saveTxt.textContent = t('hud.saving'); save.classList.add('on', 'busy'); saveT = 8; }
    else if (kind === 'done') { saveTxt.textContent = t('hud.saved'); save.classList.add('on'); saveT = 1.8; }
    else if (kind === 'error') { saveTxt.textContent = t('hud.save_failed'); save.classList.add('on', 'err'); saveT = 5; }
  }
  events.on('save:start', () => saveState('start'));
  events.on('save:done', () => saveState('done'));
  events.on('save:error', () => saveState('error'));

  // ---------- FPS ----------
  function fpsTick(dt) {
    const on = !!G.settings.showFps; if (fps.hidden === on) fps.hidden = !on; if (!on) return;
    if ((last.fpsT -= dt) > 0) return; last.fpsT = .5;
    const f = G.loop?.fps; if (!f) return;
    fps.textContent = f.value + ' FPS  ' + f.frameMs.toFixed(1) + ' ms';
    fps.classList.toggle('warn', f.value < 50 && f.value >= 30); fps.classList.toggle('bad', f.value < 30);
  }

  onLang(() => labels());
  // colour-blind rarity shapes (toasts, quickbar, item grids) follow settings.colorblindLabels
  const syncCb = () => document.documentElement.classList.toggle('cb-labels', !!G.settings?.colorblindLabels);
  syncCb();
  events.on('settings:changed', e => { if (!e || e.key === 'colorblindLabels') syncCb(); });
  labels();
  return {
    el,
    update(dt) {
      padNav.tick(dt);
      G.touch?.tick?.(dt);
      const play = G.mode === 'play' && !!G.state;
      const want = visible && (play || G.mode === 'loading') && G.mode !== 'cinematic';
      if (el.classList.contains('off') === want) el.classList.toggle('off', !want);
      if (!want || !G.state) return;
      vitalsTick(dt); clockTick(); questTick(); tutTick(dt); padSlots();
      if ((last.qbT -= dt) <= 0) { last.qbT = .1; qbTick(false); }
      minimapTick(dt); fpsTick(dt);
      if (labelT > 0 && (labelT -= dt) <= 0) qbLabel.classList.remove('on');
      if (saveT > 0 && (saveT -= dt) <= 0) save.classList.remove('on');
    },
    show(on) { visible = !!on; if (on) { last.coins = -1; last.qv = -1; last.tutKey = null; last.tutCount = -1; last.tutFin = 0; last.mmBuilt = null; for (const s of slots) s.id = undefined; last.sel = -1; } },
    flashCoins() { coins.classList.remove('bump'); void coins.offsetWidth; coins.classList.add('bump'); },
    notifySave(kind = 'done') { saveState(kind); },
    select,
  };
}

// Readable key names for hints and the remap screen.
export function keyName(code) {
  if (!code) return '';
  if (code.startsWith('Key')) return code.slice(3);
  if (code.startsWith('Digit')) return code.slice(5);
  if (code.startsWith('Numpad')) return 'Num ' + code.slice(6);
  const M = { ArrowUp: '↑', ArrowDown: '↓', ArrowLeft: '←', ArrowRight: '→', Space: t('key.space'), Escape: 'Esc', Enter: 'Enter', Tab: 'Tab', ShiftLeft: 'Shift', ShiftRight: 'Shift R', ControlLeft: 'Ctrl', ControlRight: 'Ctrl R', AltLeft: 'Alt', AltRight: 'Alt R', Backspace: '⌫', CapsLock: 'Caps', Backquote: '`', Minus: '-', Equal: '=', BracketLeft: '[', BracketRight: ']', Semicolon: ';', Quote: "'", Comma: ',', Period: '.', Slash: '/', Backslash: '\\' };
  return M[code] || code;
}
