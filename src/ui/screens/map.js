// Map screen (M): painted parchment world map of the eight zones + a local map of the current area.
// Owner: UI screens B.
//   World: watercolour map (u2-worldart) with the underground cross-section, veiled locked zones,
//          animated route from where you are to the selected zone, zone pins (focusable) and a
//          details panel (status, unlock requirements, mine depth, ores with silhouettes, hazards,
//          residents, quests there).
//   Local: a miniature of the current zone baked progressively from the real terrain chunks and
//          props (1/4 scale), with the player, NPCs, exits, points of interest and quest markers.
// params: { tab: 'world'|'local', zone?: id }
import { registerScreen } from '../ui.js';
import { G } from '../../G.js';
import { events } from '../../core/events.js';
import { ZONES, ZONE_IDS } from '../../data/zones.js';
import { ITEMS } from '../../data/items.js';
import { NPCS } from '../../data/npcs.js';
import { SHOPS, PROP_SHOP, ZONE_SHOP } from '../../data/shops.js';
import { zoneUnlocked, requirementList } from '../../systems/unlock.js';
import { Ground } from '../../render/chunks.js';
import { TERRAIN_LIST } from '../../world/terrain.js';
import {
  h, t, tr, num, chrome, navKeys, closeSheet, uiImg, itemImg, zoneName, hubOf, tabBar, cycleTab, bar, btn, safe, gfx, reduced, sfx, portrait, img,
} from './u2-kit.js';
import { worldCanvas, WM_W, WM_H, ZONE_POS, routePath, makeCanvas } from './u2-worldart.js';
import { glyphImg, glyphCanvas } from './u2-glyphs.js';

const L = (id, en) => ({ id, en });
// Bilingual labels for points of interest (prop type or interaction key).
const POI = {
  shop: { g: 'shop' }, forge: { g: 'forge' }, museum: { g: 'museum', n: L('Museum', 'Museum') },
  board: { g: 'board', n: L('Papan Permintaan', 'Request Board') }, travel: { g: 'cart', n: L('Stasiun Kereta', 'Cart Station') },
  mine_entrance: { g: 'mine', n: L('Pintu Tambang', 'Mine Entrance') }, lift: { g: 'lift', n: L('Lift Tambang', 'Mine Lift') },
  door: { g: 'home', n: L('Rumahmu', 'Your House') }, bin: { g: 'bin', n: L('Kotak Pengiriman', 'Shipping Bin') },
  furnace: { g: 'furnace', n: L('Tungku', 'Furnace') }, workshop: { g: 'workshop', n: L('Meja Kerja', 'Workbench') },
  kitchen: { g: 'kitchen', n: L('Dapur', 'Kitchen') }, storage: { g: 'chest', n: L('Peti Penyimpanan', 'Storage') },
  observatory: { g: 'star', n: L('Observatorium', 'Observatory') }, bridge: { g: 'bridge', n: L('Jembatan Rusak', 'Broken Bridge') },
  greenhouse: { g: 'greenhouse', n: L('Rumah Kaca', 'Greenhouse') }, coop: { g: 'hen', n: L('Kandang Ayam', 'Coop') },
  barn: { g: 'barn', n: L('Lumbung Ternak', 'Barn') }, npc_home: { g: 'house' }, mail: { g: 'mail', n: L('Kotak Surat', 'Mailbox') },
  well: { g: 'well', n: L('Sumur', 'Well') }, pump: { g: 'star', n: L('Pompa Tua', 'Old Pump') }, gate: { g: 'gate', n: L('Gerbang Kuno', 'Ancient Gate') },
  altar: { g: 'star', n: L('Altar', 'Altar') }, ladder_down: { g: 'ladder_down', n: L('Tangga Turun', 'Ladder Down') },
  ladder_up: { g: 'ladder_up', n: L('Tangga Naik', 'Ladder Up') }, chest: { g: 'chest', n: L('Peti Harta', 'Treasure Chest') },
};
const SKIP = new Set(['sign', 'lore', 'forage', 'dig', 'npc', 'bed', 'machine']);
const HAZ = {
  thorns: L('Duri', 'Thorns'), lava: L('Lava', 'Lava'), steam: L('Uap panas', 'Steam vents'), quicksand: L('Pasir hisap', 'Quicksand'),
  heat: L('Panas terik', 'Scorching heat'), ice: L('Es licin', 'Slippery ice'), cold: L('Dingin membeku', 'Freezing cold'),
  spores: L('Spora', 'Spores'), gravity: L('Gravitasi aneh', 'Odd gravity'), pulse: L('Denyut urat', 'Vein pulse'),
};
const dpr = () => (typeof devicePixelRatio === 'number' && devicePixelRatio > 0 ? devicePixelRatio : 1);
// Largest crisp scale (integer in device pixels) that fits aw x ah.
function crisp(aw, ah, w, hh) {
  const kf = Math.min(aw / w, ah / hh); if (!(kf > 0)) return 1;
  if (kf < 1) return Math.max(0.25, kf);
  const d = dpr(); return Math.max(1, Math.floor(kf * d) / d);
}
const Q = () => G.systems?.quests;
const st = () => G.state;

// ---------------------------------------------------------------------------------------------
// Local miniature (module cache: one zone at a time, freed on zone change)
const MINI = { zone: null, d: 4, cv: null, ctx: null, ground: null, list: null, i: 0, done: false, props: false, reuse: null, ver: 0 };
function miniFree() { if (MINI.cv) { MINI.cv.width = MINI.cv.height = 1; } if (MINI.reuse?.canvas) MINI.reuse.canvas.width = MINI.reuse.canvas.height = 1; Object.assign(MINI, { zone: null, cv: null, ctx: null, ground: null, list: null, i: 0, done: false, props: false, reuse: null }); }
events.on('zone:enter', () => miniFree());
function miniStart(z, d = 4) {
  if (MINI.zone === z && MINI.cv) return;
  miniFree();
  const W = Math.max(1, Math.round(z.pw / d)), H = Math.max(1, Math.round(z.ph / d));
  const cv = makeCanvas(W, H); const ctx = cv.getContext('2d');
  ctx.fillStyle = z.def?.voidColor || '#0d0a12'; ctx.fillRect(0, 0, W, H);
  ctx.imageSmoothingEnabled = true; try { ctx.imageSmoothingQuality = gfx() === 'low' ? 'medium' : 'high'; } catch (_) { }
  let ground = null; try { ground = new Ground(z); } catch (_) { ground = null; }
  const list = []; const cw = Math.ceil(z.w / 16), ch = Math.ceil(z.h / 16);
  const px = G.player ? G.player.x / 256 : cw / 2, py = G.player ? G.player.y / 256 : ch / 2;
  for (let cy = 0; cy < ch; cy++) for (let cx = 0; cx < cw; cx++) list.push([cx, cy, (cx + 0.5 - px) ** 2 + (cy + 0.5 - py) ** 2]);
  list.sort((a, b) => a[2] - b[2]);                         // reveal outward from the player
  Object.assign(MINI, { zone: z, d, cv, ctx, ground, list, i: 0, done: !ground, props: false, reuse: null, ver: MINI.ver + 1 });
}
// world px -> mini px (rounded so neighbouring chunks/tiles share exact edges: no seams)
const mp = v => Math.round(v / MINI.d);
function miniChunk(cx, cy) {
  const z = MINI.zone, ctx = MINI.ctx, A = G.atlas; if (!z || !ctx) return;
  let c = null;
  const rg = G.renderer?.ground;
  if (rg && rg.zone === z) { const k = rg.cache.get(rg.key(cx, cy)); if (k && !k.dirty && k.canvas.width > 1) c = k; }
  if (!c) { try { c = MINI.ground.bake(cx, cy, MINI.reuse); MINI.reuse = c; } catch (_) { return; } }
  const Lq = c.liquids || [];
  for (let i = 0; i < Lq.length; i += 3) {
    const d = TERRAIN_LIST[Lq[i + 2]]; const s = d && A?.get?.(`tl:${d.id}:0`); if (!s) continue;
    const x0 = mp(Lq[i] * 16), y0 = mp(Lq[i + 1] * 16);
    ctx.drawImage(s.img, s.sx, s.sy, s.w, s.h, x0, y0, mp(Lq[i] * 16 + 16) - x0, mp(Lq[i + 1] * 16 + 16) - y0);
  }
  const X = cx * 256, Y = cy * 256, x0 = mp(X), y0 = mp(Y);
  ctx.drawImage(c.canvas, 0, 0, c.canvas.width, c.canvas.height, x0, y0, mp(X + c.canvas.width) - x0, mp(Y + c.canvas.height) - y0);
}
function miniProps() {
  const z = MINI.zone, ctx = MINI.ctx, A = G.atlas; if (!z || !ctx || !A) return;
  const list = z.props.filter(p => !p.def.decal && !p.hidden).sort((a, b) => (a.y + (a.def.sortBias || 0)) - (b.y + (b.def.sortBias || 0)));
  ctx.save(); ctx.setTransform(1 / MINI.d, 0, 0, 1 / MINI.d, 0, 0);
  for (const p of list) {
    const name = p.sprite + (p.def.anim ? '.f0' : '');
    if (!A.has(name)) continue;
    A.draw(ctx, name, p.x, p.y, p.flip ? { flip: true } : undefined);
  }
  ctx.restore();
  // soft vignette for dark (cave) zones so the miniature reads like a lantern-lit survey
  if (z.dark) { const g = ctx.createRadialGradient(MINI.cv.width / 2, MINI.cv.height / 2, Math.min(MINI.cv.width, MINI.cv.height) * 0.3, MINI.cv.width / 2, MINI.cv.height / 2, Math.max(MINI.cv.width, MINI.cv.height) * 0.75); g.addColorStop(0, 'rgba(0,0,0,0)'); g.addColorStop(1, 'rgba(8,5,14,0.45)'); ctx.fillStyle = g; ctx.fillRect(0, 0, MINI.cv.width, MINI.cv.height); }
}
// Advance the bake within a time budget. Returns true when something changed.
function miniStep(budget) {
  if (!MINI.zone || MINI.done) return false;
  const t0 = performance.now(); let did = false;
  while (MINI.i < MINI.list.length) { const [cx, cy] = MINI.list[MINI.i++]; miniChunk(cx, cy); did = true; if (performance.now() - t0 > budget) return did; }
  if (!MINI.props) { MINI.props = true; miniProps(); did = true; }
  MINI.done = true; if (MINI.reuse?.canvas) MINI.reuse.canvas.width = MINI.reuse.canvas.height = 1; MINI.reuse = null; MINI.ground = null;
  return did;
}

// ---------------------------------------------------------------------------------------------
// Data helpers
function questByZone() {
  const out = {}; const list = safe(() => Q()?.active?.(), []) || [];
  for (const v of list) {
    const o = v.objectives?.[v.current >= 0 ? v.current : 0]; const where = o?.where;
    if (!where) continue; const z = hubOf(where); (out[z] ||= []).push(v);
  }
  return out;
}
function trackedView() { return safe(() => Q()?.tracked?.(), null); }
function poiLabel(p) {
  const it = p.def.interact, type = p.type;
  if (it === 'shop') { const sid = p.opts?.shop || PROP_SHOP[type] || ZONE_SHOP[hubOf(G.zone?.id)]; const s = SHOPS[sid]; return s ? tr(s.name) : tr(L('Toko', 'Shop')); }
  if (it === 'npc_home') { for (const id in NPCS) if (NPCS[id].home?.building === type) return t('u2.map.home_of', { npc: tr(NPCS[id].name) }); return tr(L('Rumah Warga', 'Villager’s House')); }
  if (it === 'door') { const to = p.opts?.to; if (to && to !== 'home') return zoneName(to); }
  const d = POI[type] || POI[it]; return d?.n ? tr(d.n) : (it || type);
}
function poiGlyph(p) {
  const it = p.def.interact, type = p.type;
  if (it === 'shop') { const sid = p.opts?.shop || PROP_SHOP[type]; return SHOPS[sid]?.upgrades ? 'forge' : 'shop'; }
  return (POI[type] || POI[it])?.g || 'star';
}
// Points of interest in the current zone: [{id, kind, glyph, label, x, y (world px), group, prop?, npc?, warp?}]
function collectPois(z) {
  const out = []; if (!z) return out;
  const seen = new Set();
  for (const p of z.props) {
    const it = p.def?.interact; if (!it || SKIP.has(it) || p.hidden) continue;
    if (it === 'chest' && !String(z.id).startsWith('mine:') && !p.opts?.loot) continue;
    const label = poiLabel(p); const key = it + ':' + label + ':' + Math.round(p.x / 96) + ':' + Math.round(p.y / 96);
    if (seen.has(key)) continue; seen.add(key);
    out.push({ id: 'p' + out.length, kind: it, glyph: poiGlyph(p), label, x: p.x, y: p.y - 10, group: 'place', prop: p });
  }
  for (const w of z.warps || []) {
    const cx = (w.x + (w.w || 1) / 2) * 16, cy = (w.y + (w.h || 1) / 2) * 16;
    const dir = w.x <= 2 ? 'w' : w.x >= z.w - 3 ? 'e' : w.y <= 2 ? 'n' : 's';
    const hub = hubOf(w.to); const locked = ZONES[hub] && st() ? !zoneUnlocked(st(), hub) : false;
    out.push({ id: 'w' + out.length, kind: 'exit', glyph: 'exit', dir, label: zoneName(w.to), x: cx, y: cy, group: 'exit', warp: w, locked, hub });
  }
  for (const e of z.entities) {
    if (!e.alive || e.hidden || e.kind !== 'npc') continue;
    const id = e.npcId || e.npc || (NPCS[e.id] ? e.id : null); if (!id || !NPCS[id]) continue;
    out.push({ id: 'n' + id, kind: 'npc', glyph: 'npc', label: tr(NPCS[id].name), role: tr(NPCS[id].role), x: e.x, y: e.y, group: 'npc', npc: id, ent: e, mark: safe(() => G.systems.story?.npcMark?.(id), null) });
  }
  return out;
}
// Which POI kinds the tracked quest points at in this zone.
function questKinds(z) {
  const v = trackedView(); const set = new Set(); if (!v || !z) return set;
  const o = v.objectives?.[v.current >= 0 ? v.current : 0]; if (!o) return set;
  const here = hubOf(z.id); const where = o.where ? hubOf(o.where) : null;
  if (where && where !== here) { set.add('exit:' + where); return set; }
  const ty = o.type;
  if (ty === 'floor' || ty === 'boss' || ty === 'mine' || ty === 'discover' || (ty === 'enter' && String(o.where || '').startsWith('mine:'))) set.add('mine_entrance'), set.add('ladder_down'), set.add('lift');
  if (ty === 'upgrade') set.add('shop');
  if (ty === 'donate') set.add('museum');
  if (ty === 'sell') set.add('bin');
  if (ty === 'craft') set.add('workshop');
  if (ty === 'smelt') set.add('furnace');
  if (ty === 'deliver' && v.kind === 'daily') set.add('board');
  return set;
}

// ---------------------------------------------------------------------------------------------
// Overlay sprites (art resolution)
const SPR = {};
function spr(name) {
  if (SPR[name]) return SPR[name];
  const c = makeCanvas(16, 16); const x = c.getContext('2d');
  const px = (pts, col) => { x.fillStyle = col; for (const [a, b] of pts) x.fillRect(a, b, 1, 1); };
  if (name === 'player') {   // teal teardrop pin with ink outline and white core
    const rows = ['..kkkkk..', '.kttttTk.', 'kttTTTttk', 'kttTwTttk', 'kttTTTttk', '.kttttttk', '..kttttk.', '...kttk..', '....kk...'];
    const pal = { k: '#1a1420', t: '#20867a', T: '#5fe0c8', w: '#fff8ee' };
    rows.forEach((r, j) => [...r].forEach((ch, i) => { if (pal[ch]) { x.fillStyle = pal[ch]; x.fillRect(i, j, 1, 1); } }));
    c.ax = 4; c.ay = 8;
  } else if (name === 'quest') {
    const rows = ['..k..', '.kgk.', 'kgdgk', 'kgdgk', 'kgggk', 'kgdgk', '.kgk.', '..k..'];
    const pal = { k: '#1a1420', g: '#f2cd4c', d: '#5a2a16' };
    rows.forEach((r, j) => [...r].forEach((ch, i) => { if (pal[ch]) { x.fillStyle = pal[ch]; x.fillRect(i, j, 1, 1); } }));
    c.ax = 2; c.ay = 7;
  } else if (name === 'npc') {
    px([[1, 0], [2, 0], [0, 1], [3, 1], [0, 2], [3, 2], [1, 3], [2, 3]], '#1a1420'); px([[1, 1], [2, 1], [1, 2], [2, 2]], '#f0b98f');
    c.ax = 1.5; c.ay = 3;
  }
  SPR[name] = c; return c;
}
const NPC_COL = { edda: '#c0673a', niko: '#4271c4', sera: '#58b060', bram: '#837d85', wira: '#d9a12a', ilse: '#a86ad4', mara: '#358a46' };

// ---------------------------------------------------------------------------------------------
function build(params = {}) {
  const S = { tab: params.tab || (G.zone ? 'local' : 'world'), sel: null, lsel: null, t: 0, acc: 0, world: null, local: null, cur: hubOf(G.zone?.id) };
  S.sel = params.zone && ZONES[params.zone] ? params.zone : S.cur;
  const c = chrome({ title: t('u2.map.title'), icon: 'map', cls: 'u2-panel u2-mapp', wide: 'min(1360px, 100%)' });
  c.body.classList.remove('scroll'); c.body.classList.add('u2-body');
  const tabs = tabBar([{ id: 'local', label: t('u2.map.local'), icon: 'map' }, { id: 'world', label: t('u2.map.world'), icon: 'globe' }], S.tab, id => { S.tab = id; render(); }, t('u2.map.title'));
  const here = h('div', { class: 'u2-where' });
  const top = h('div', { class: 'u2-toprow' }, tabs, here);
  const main = h('div', { class: 'u2-map' });
  c.body.append(top, main);
  c.root._S = S; c.root._tabs = tabs;
  const zl = G.zone ? (String(G.zone.id).startsWith('mine:') ? zoneName(G.zone.id) : zoneName(G.zone.id)) : '';
  here.append(glyphImg('pin', 2), h('span', { text: t('u2.map.you_are', { zone: zl || zoneName(S.cur) }) }));

  function render() {
    main.replaceChildren(); S.world = S.local = null;
    if (S.tab === 'world' || !G.zone) buildWorld(); else buildLocal();
  }

  // ------------------------------------------------------------------ world
  function buildWorld() {
    const locked = ZONE_IDS.filter(id => !st() || !zoneUnlocked(st(), id));
    const base = worldCanvas(locked);
    const cv = h('canvas', { class: 'u2-cv', width: WM_W, height: WM_H, 'aria-hidden': 'true' });
    const pins = h('div', { class: 'u2-pins' });
    const frame = h('div', { class: 'u2-frame parch-frame' }, cv, pins);
    const stage = h('div', { class: 'u2-stage' }, frame);
    const side = h('aside', { class: 'u2-side scroll', 'aria-live': 'polite' });
    main.append(stage, side);
    const qz = questByZone(); const tv = trackedView();
    const tz = tv ? hubOf(tv.objectives?.[Math.max(0, tv.current)]?.where || '') : null;
    const W = { cv, ctx: cv.getContext('2d'), base, frame, stage, side, pins: {}, locked: new Set(locked), qz, tz: tv && tv.objectives?.[Math.max(0, tv.current)]?.where ? tz : null, k: 0, sw: 0, sh: 0, dirty: true };
    S.world = W;
    for (const id of ZONE_IDS) {
      const zp = ZONE_POS[id]; if (!zp) continue;
      const lk = W.locked.has(id);
      const b = h('button', {
        class: 'u2-zpin' + (lk ? ' locked' : '') + (id === S.cur ? ' here' : '') + (zp.under ? ' under' : ''), type: 'button', 'data-zone': id,
        style: { left: (zp.x / WM_W * 100).toFixed(2) + '%', top: (zp.y / WM_H * 100).toFixed(2) + '%' },
        'aria-label': zoneName(id) + (lk ? ' — ' + t('u2.map.locked') : '') + (id === S.cur ? ' — ' + t('u2.map.here') : ''),
        onclick: () => { if (S.sel !== id) { sfx('ui_tab'); S.sel = id; selectZone(); } },
      }, lk ? uiImg('lock', 1, 'ico tiny') : null, h('span', { text: zoneName(id) }), qz[id]?.length ? h('i', { class: 'u2-qdot', 'aria-hidden': 'true', text: '!' }) : null);
      b.addEventListener('focus', () => { if (S.sel !== id) { S.sel = id; selectZone(); } });
      W.pins[id] = b; pins.append(b);
    }
    selectZone();
  }
  function selectZone() {
    const W = S.world; if (!W) return;
    for (const id in W.pins) W.pins[id].setAttribute('aria-pressed', String(id === S.sel));
    W.dirty = true; W.side.replaceChildren(zoneDetails(S.sel, W));
  }
  function zoneDetails(id, W) {
    const Z = ZONES[id]; const s = st(); const lk = W.locked.has(id); const out = h('div', { class: 'u2-det' });
    const status = id === S.cur ? h('span', { class: 'chip ok', text: t('u2.map.here') }) : lk ? h('span', { class: 'chip bad' }, uiImg('lock', 1), t('u2.map.locked')) : h('span', { class: 'chip', text: (s?.zones?.visited || []).includes(id) ? t('u2.map.visited') : t('u2.map.unlocked') });
    out.append(h('div', { class: 'u2-det-h' }, h('h3', { text: zoneName(id) }), status));
    out.append(h('p', { class: 'u2-blurb', text: tr(Z.blurb) }));
    if (lk) {
      const reqs = s ? requirementList(s, id) : [];
      out.append(h('h4', { text: t('u2.map.requires') }), h('ul', { class: 'u2-reqs' }, reqs.length ? reqs.map(r => h('li', { class: r.done ? 'ok' : 'no' }, uiImg(r.done ? 'check' : 'cross', 1), h('span', { text: t(r.key, r) }))) : h('li', { class: 'no' }, h('span', { text: t('u2.map.req_story') }))));
    }
    if (Z.mine) {
      const deep = safe(() => G.systems.mining?.deepest?.(id), 0) || (s?.zones?.mines?.[id]?.deepest | 0);
      const boss = Z.mine.boss;
      out.append(h('h4', {}, glyphImg('mine', 1), h('span', { text: t('u2.map.mine') })),
        h('div', { class: 'u2-kv' }, h('span', { text: t('u2.map.depth', { n: deep, max: Z.mine.floors }) }), bar(deep, Z.mine.floors, 'gold')),
        ...(boss ? [h('p', { class: 'u2-note', text: t('u2.map.boss_floor', { n: boss.floor }) + (s?.flags?.['boss_' + boss.id] ? ' ✔' : '') })] : []));
    }
    const ores = [...new Set(Z.ores.map(o => o[0]))].filter(o => ITEMS[o]);
    const C = G.systems.collection;
    out.append(h('h4', { text: t('u2.map.ores') }), h('div', { class: 'u2-ores' }, ores.map(o => {
      const found = !!safe(() => C?.found?.(o), false); const r = ITEMS[o].rarity;
      const cell = h('span', { class: 'u2-ore r-' + r + (found ? '' : ' unknown'), title: found ? tr(ITEMS[o].name) : t('u2.col.unknown') }, itemImg(o, 2));
      return cell;
    })));
    if (Z.hazards?.length) out.append(h('h4', { text: t('u2.map.hazards') }), h('div', { class: 'u2-chips' }, Z.hazards.map(k => h('span', { class: 'chip warn', text: tr(HAZ[k]) || k }))));
    const res = Object.keys(NPCS).filter(n => NPCS[n].zone === id);
    if (res.length) out.append(h('h4', { text: t('u2.map.residents') }), h('div', { class: 'u2-chips' }, res.map(n => h('span', { class: 'chip npc' }, portrait(n, 'neutral', 'u2-por tiny'), h('span', { text: tr(NPCS[n].name) })))));
    const qs = W.qz[id] || [];
    if (qs.length) out.append(h('h4', { text: t('u2.map.quests_here') }), h('ul', { class: 'u2-qlist' }, qs.map(v => h('li', { class: v.tracked ? 'tracked' : '' }, glyphImg('quest', 1), h('span', { text: v.title })))));
    const acts = h('div', { class: 'u2-acts' });
    if (id === S.cur && G.zone) acts.append(btn(t('u2.map.open_local'), () => { S.tab = 'local'; tabs.select('local'); render(); }, 'primary', 'map'));
    if (acts.children.length) out.append(acts);
    return out;
  }
  function drawWorld(dt) {
    const W = S.world; if (!W) return;
    const aw = W.stage.clientWidth - 8, ah = W.stage.clientHeight - 8;
    if (aw !== W.sw || ah !== W.sh) { W.sw = aw; W.sh = ah; const k = crisp(aw, ah, WM_W, WM_H); W.k = k; W.frame.style.width = Math.round(WM_W * k) + 'px'; W.frame.style.height = Math.round(WM_H * k) + 'px'; W.frame.style.setProperty('--k', k); W.dirty = true; }
    const anim = !reduced() && gfx() !== 'low';
    if (!anim && !W.dirty) return;
    if (anim) { S.acc += dt; if (S.acc < 1 / 30 && !W.dirty) return; S.acc = 0; }
    W.dirty = false;
    const x = W.ctx, tm = S.t;
    x.imageSmoothingEnabled = false; x.clearRect(0, 0, WM_W, WM_H); x.drawImage(W.base, 0, 0);
    // route from here to the selected zone (marching dashes)
    if (S.sel && S.sel !== S.cur) {
      const polys = routePath(S.cur, S.sel); const off = anim ? Math.floor(tm * 10) % 6 : 0; let k = 0;
      for (const pts of polys) for (let i = 0; i < pts.length - 1; i++) {
        const [x0, y0] = pts[i], [x1, y1] = pts[i + 1]; const n = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0)) || 1;
        for (let s = 0; s < n; s++, k++) {
          if ((k + 6 - off) % 6 >= 4) continue;
          const px = Math.round(x0 + (x1 - x0) * s / n), py = Math.round(y0 + (y1 - y0) * s / n);
          x.fillStyle = '#3a2618'; x.fillRect(px, py + 1, 1, 1); x.fillStyle = W.locked.has(S.sel) ? '#c8a070' : '#ffd877'; x.fillRect(px, py, 1, 1);
        }
      }
    }
    // selected zone: rotating dashed ring
    const zp = ZONE_POS[S.sel];
    if (zp) {
      const rx = Math.max(12, zp.r * 0.62), ry = zp.under ? rx * 0.42 : rx * 0.62; const N = 72; const rot = anim ? tm * 0.5 : 0;
      for (let i = 0; i < N; i++) {
        if ((i >> 1) % 2) continue; const a = i / N * Math.PI * 2 + rot;
        const px = Math.round(zp.x + Math.cos(a) * rx), py = Math.round(zp.y + Math.sin(a) * ry);
        x.fillStyle = '#3a2618'; x.fillRect(px, py + 1, 1, 1); x.fillStyle = W.locked.has(S.sel) ? '#e0c8a0' : '#fff4c0'; x.fillRect(px, py, 1, 1);
      }
    }
    // quest markers
    for (const id in W.qz) {
      const z = ZONE_POS[id]; if (!z) continue; const q = spr('quest'); const bob = anim ? Math.round(Math.sin(tm * 3 + z.x) * 1) : 0;
      x.drawImage(q, Math.round(z.x + 12 - q.ax), Math.round(z.y - 14 - q.ay + bob));
    }
    // you-are-here pin with a pulse ring
    const cz = ZONE_POS[S.cur];
    if (cz) {
      if (anim) { const ph = (tm % 1.6) / 1.6; const r = 3 + ph * 10; x.globalAlpha = 1 - ph; x.fillStyle = '#5fe0c8'; for (let i = 0; i < 28; i++) { const a = i / 28 * Math.PI * 2; x.fillRect(Math.round(cz.x + Math.cos(a) * r), Math.round(cz.y + Math.sin(a) * r * 0.6), 1, 1); } x.globalAlpha = 1; }
      const p = spr('player'); const bob = anim ? Math.round(Math.abs(Math.sin(tm * 2.6)) * -2) : 0;
      x.drawImage(p, Math.round(cz.x - p.ax), Math.round(cz.y - p.ay - 2 + bob));
    }
  }

  // ------------------------------------------------------------------ local
  function buildLocal() {
    const z = G.zone;
    const cv = h('canvas', { class: 'u2-cv', width: 1, height: 1, 'aria-hidden': 'true' });
    const pins = h('div', { class: 'u2-pins' });
    const frame = h('div', { class: 'u2-frame local' + (z.dark ? ' dark' : '') }, cv, pins);
    const stage = h('div', { class: 'u2-stage' }, frame);
    const side = h('aside', { class: 'u2-side scroll' });
    main.append(stage, side);
    const pois = collectPois(z); const qk = questKinds(z);
    for (const p of pois) p.quest = (p.kind === 'exit' && qk.has('exit:' + p.hub)) || qk.has(p.kind) || (p.kind === 'npc' && !!p.mark);
    const Lc = { z, cv, ctx: cv.getContext('2d'), frame, stage, side, pins: {}, pois, k: 0, sw: 0, sh: 0, dirty: true, ready: false };
    S.local = Lc;
    const pw = z.pw, ph = z.ph;
    for (const p of pois) {
      if (p.kind === 'npc') continue;                       // NPCs are live dots on the canvas
      const b = h('button', {
        class: 'u2-poi k-' + p.kind + (p.quest ? ' quest' : '') + (p.locked ? ' locked' : '') + (p.dir ? ' d-' + p.dir : ''), type: 'button', 'data-poi': p.id,
        style: { left: (p.x / pw * 100).toFixed(2) + '%', top: (p.y / ph * 100).toFixed(2) + '%' }, 'aria-label': p.label, title: p.label,
        onclick: () => selectPoi(p.id, true),
      }, glyphImg(p.glyph, 2), h('span', { class: 'u2-poi-l', text: p.label }));
      b.addEventListener('focus', () => selectPoi(p.id, false));
      Lc.pins[p.id] = b; pins.append(b);
    }
    // area labels from the map def
    for (const m of z.def?.markers || []) {
      const lbl = t(m.label); if (!m.at || lbl === m.label) continue;
      pins.prepend(h('span', { class: 'u2-area', style: { left: ((m.at[0] * 16 + 8) / pw * 100).toFixed(2) + '%', top: ((m.at[1] * 16 + 8) / ph * 100).toFixed(2) + '%' }, text: lbl }));
    }
    Lc.me = h('span', { class: 'u2-me', 'aria-hidden': 'true' }, glyphImg('pin', 2)); pins.append(Lc.me); Lc.mx = Lc.my = -1;
    side.replaceChildren(localSide(Lc));
  }
  // Keep area captions readable: nudge a caption below/above when it overlaps a POI medallion.
  function nudgeLabels(Lc) {
    const marks = [...Lc.frame.querySelectorAll('.u2-poi')].map(b => b.getBoundingClientRect());
    for (const el of Lc.frame.querySelectorAll('.u2-area')) {
      el.style.marginTop = '0px';
      for (const dy of [0, 20, -20, 38, -38]) {
        el.style.marginTop = dy + 'px'; const r = el.getBoundingClientRect();
        if (!marks.some(m => m.left < r.right && m.right > r.left && m.top < r.bottom && m.bottom > r.top)) break;
      }
    }
  }
  function localSide(Lc) {
    const z = Lc.z; const out = h('div', { class: 'u2-det' });
    const mine = String(z.id).startsWith('mine:');
    out.append(h('div', { class: 'u2-det-h' }, h('h3', { text: zoneName(z.id) }), mine ? h('span', { class: 'chip', text: t('u2.map.mine') }) : null));
    if (mine) {
      const [, zz, f] = z.id.split(':'); const Z = ZONES[zz];
      const deep = safe(() => G.systems.mining?.deepest?.(zz), 0);
      const nodes = safe(() => G.systems.mining?.nodes?.().length, 0) || 0;
      const mons = z.entities.filter(e => e.alive && (e.kind === 'monster' || e.kind === 'boss')).length;
      out.append(h('div', { class: 'u2-stats' },
        h('div', {}, h('b', { text: f }), h('small', { text: t('u2.map.floor_of', { max: Z?.mine?.floors || '?' }) })),
        h('div', {}, h('b', { text: String(deep) }), h('small', { text: t('u2.map.deepest') })),
        h('div', {}, h('b', { text: String(nodes) }), h('small', { text: t('u2.map.nodes_left') })),
        h('div', {}, h('b', { text: String(mons) }), h('small', { text: t('u2.map.monsters') }))));
    } else if (ZONES[z.id]) out.append(h('p', { class: 'u2-blurb', text: tr(ZONES[z.id].blurb) }));
    const tv = trackedView();
    if (tv) {
      const o = tv.objectives?.[Math.max(0, tv.current)];
      out.append(h('div', { class: 'u2-track' }, glyphImg('quest', 2), h('div', {}, h('b', { text: tv.title }), o ? h('small', { text: o.text + (o.n > 1 ? ' (' + num(Math.min(o.cur, o.n)) + '/' + num(o.n) + ')' : '') + (o.whereName && hubOf(o.where) !== hubOf(z.id) ? ' — ' + o.whereName : '') }) : null)));
    }
    const groups = [['place', t('u2.map.places')], ['npc', t('u2.map.people')], ['exit', t('u2.map.exits')]];
    for (const [g, title] of groups) {
      const list = Lc.pois.filter(p => p.group === g); if (!list.length) continue;
      out.append(h('h4', { text: title }), h('div', { class: 'u2-legend' }, list.map(p => {
        const b = h('button', { class: 'u2-leg' + (p.quest ? ' quest' : '') + (p.locked ? ' locked' : ''), type: 'button', 'data-poi': p.id, onclick: () => selectPoi(p.id, true) },
          p.kind === 'npc' ? portrait(p.npc, 'neutral', 'u2-por tiny') : glyphImg(p.glyph, 2, 'ico glyph' + (p.dir ? ' d-' + p.dir : '')),
          h('span', { class: 'u2-leg-t' }, h('span', { text: p.label }), p.role ? h('small', { text: p.role }) : p.locked ? h('small', { text: t('u2.map.locked') }) : null),
          p.quest ? glyphImg('quest', 1) : null);
        return b;
      })));
    }
    if (!Lc.pois.length) out.append(h('p', { class: 'u2-note', text: t('u2.map.nothing') }));
    return out;
  }
  function selectPoi(id, fromClick) {
    const Lc = S.local; if (!Lc) return;
    if (S.lsel !== id && fromClick) sfx('ui_tab');
    S.lsel = id; Lc.dirty = true;
    for (const k in Lc.pins) Lc.pins[k].setAttribute('aria-pressed', String(k === id));
    for (const b of Lc.side.querySelectorAll('.u2-leg')) b.setAttribute('aria-pressed', String(b.dataset.poi === id));
  }
  function drawLocal(dt) {
    const Lc = S.local; if (!Lc) return;
    if (G.zone !== Lc.z) { render(); return; }
    const aw = Lc.stage.clientWidth - 8, ah = Lc.stage.clientHeight - 8;
    if (aw < 40 || ah < 40) return;                          // not laid out yet
    if (!Lc.ready) {
      // pick the miniature scale so it fills the stage at a crisp integer display scale (k)
      const k = ah >= 760 && aw >= 900 ? 3 : ah < 280 ? 1 : 2;
      const d = Math.max(2, Math.min(8, Math.max(Lc.z.pw / (aw / k), Lc.z.ph / (ah / k)) * 1.01 + 0.01));   // margin: rounding must not tip the fit below k
      if (!(MINI.zone === Lc.z && MINI.cv)) miniStart(Lc.z, d);
      Lc.cv.width = MINI.cv.width; Lc.cv.height = MINI.cv.height; Lc.ready = true; Lc.sw = -1;
    }
    const budget = gfx() === 'low' ? 5 : 9;
    if (miniStep(budget)) Lc.dirty = true;
    const W = MINI.cv.width, H = MINI.cv.height;
    if (aw !== Lc.sw || ah !== Lc.sh) { Lc.sw = aw; Lc.sh = ah; const k = crisp(aw, ah, W, H); Lc.k = k; Lc.frame.style.width = Math.round(W * k) + 'px'; Lc.frame.style.height = Math.round(H * k) + 'px'; Lc.dirty = true; requestAnimationFrame(() => nudgeLabels(Lc)); }
    const pl = G.player;
    if (pl && Lc.me) { const mx = Math.round(pl.x / 8), my = Math.round(pl.y / 8); if (mx !== Lc.mx || my !== Lc.my) { Lc.mx = mx; Lc.my = my; Lc.me.style.left = (pl.x / Lc.z.pw * 100).toFixed(2) + '%'; Lc.me.style.top = (pl.y / Lc.z.ph * 100).toFixed(2) + '%'; } }
    const anim = !reduced() && gfx() !== 'low';
    if (anim) { S.acc += dt; if (S.acc >= 1 / 20) { S.acc = 0; Lc.dirty = true; } }
    if (!Lc.dirty) return; Lc.dirty = false;
    const x = Lc.ctx, tm = S.t; x.imageSmoothingEnabled = false;
    x.clearRect(0, 0, W, H); x.drawImage(MINI.cv, 0, 0);
    if (!MINI.done) {     // unbaked chunks: parchment fog
      x.fillStyle = 'rgba(20,14,24,0.55)';
      for (let i = MINI.i; i < MINI.list.length; i++) { const [cx, cy] = MINI.list[i]; const x0 = mp(cx * 256), y0 = mp(cy * 256); x.fillRect(x0, y0, mp(cx * 256 + 256) - x0, mp(cy * 256 + 256) - y0); }
    }
    // exits: arrow wedges at the edge
    for (const p of Lc.pois) {
      const px = mp(p.x), py = mp(p.y);
      if (p.kind === 'npc') {
        const live = p.ent && p.ent.alive ? p.ent : null; const ex = live ? mp(live.x) : px, ey = live ? mp(live.y) : py;
        x.fillStyle = '#1a1420'; x.fillRect(ex - 2, ey - 2, 5, 5); x.fillStyle = NPC_COL[p.npc] || '#e0b073'; x.fillRect(ex - 1, ey - 1, 3, 3); x.fillStyle = '#fff8ee'; x.fillRect(ex - 1, ey - 1, 1, 1);
        if (p.quest) { const q = spr('quest'); x.drawImage(q, ex - q.ax, ey - 4 - q.ay + (anim ? Math.round(Math.sin(tm * 3) * 1) : 0)); }
      }
    }
    // selection ring
    const sp = Lc.pois.find(p => p.id === S.lsel);
    if (sp) {
      const ex = mp(sp.ent?.alive ? sp.ent.x : sp.x), ey = mp(sp.ent?.alive ? sp.ent.y : sp.y); const r = 7 + (anim ? Math.round(Math.sin(tm * 5)) : 0);
      for (let i = 0; i < 40; i++) { if ((i >> 1) % 2) continue; const a = i / 40 * Math.PI * 2 + (anim ? tm : 0); const px = Math.round(ex + Math.cos(a) * r), py = Math.round(ey + Math.sin(a) * r); x.fillStyle = '#1a1420'; x.fillRect(px, py + 1, 1, 1); x.fillStyle = '#ffd877'; x.fillRect(px, py, 1, 1); }
    }
    // player pulse (the pin itself is a DOM marker above the medallions)
    if (pl) {
      const ex = mp(pl.x), ey = mp(pl.y);
      if (anim) { const ph = (tm % 1.4) / 1.4; const r = 2 + ph * 8; x.globalAlpha = 1 - ph; x.fillStyle = '#5fe0c8'; for (let i = 0; i < 24; i++) { const a = i / 24 * Math.PI * 2; x.fillRect(Math.round(ex + Math.cos(a) * r), Math.round(ey + Math.sin(a) * r * 0.7), 1, 1); } x.globalAlpha = 1; }
    }
  }

  c.root._render = render;
  c.root._tick = dt => { S.t += dt; if (S.world) drawWorld(dt); else if (S.local) drawLocal(dt); };
  c.root._focusFirst = () => { const W = S.world || S.local; if (!W) return; const b = S.world ? W.pins[S.sel] : Object.values(W.pins)[0]; if (b && G.input?.lastDevice !== 'touch') b.focus({ preventScroll: true }); };
  render();
  return c.root;
}

registerScreen({
  id: 'map', pause: true, modal: true, className: 'u2-screen',
  build,
  onOpen(el) { el._tick?.(0); requestAnimationFrame(() => { el._tick?.(0); el._focusFirst?.(); }); },
  update(dt, el) { try { el._tick?.(dt); } catch (e) { if (!el._err) { el._err = true; console.error('map update', e); } } },
  onKey(e, el) {
    if (e.type && e.type !== 'keydown') return false;
    if (cycleTab(e, el._tabs)) return true;
    return navKeys(e, el);
  },
  onBack(el) { return closeSheet(el); },
});
