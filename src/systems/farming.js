// Farming (owner: SYS life): tilling, watering (can capacity + refill at water / wells), planting,
// fertiliser, harvest with quality, crop growth per watered night, seasons (out-of-season crops
// wither), rain, sprinklers, placeables (sprinklers, chests, lamps, paths, machines), foraging
// bushes and the greenhouse building.
//   state.farm = { tiles: {'<zone>:<tx>,<ty>': rec (see life/farmcore.js)}, can: water units, forage: {key: dayPicked} }
//   state.placed = [{id, zone, tx, ty}]
// Actions (smart "use"): harvest > place > plant > fertilise > refill > water > clear > till.
// Interaction handlers: well, forage, machine, greenhouse.
import { G } from '../G.js';
import { events } from '../core/events.js';
import { log } from '../core/log.js';
import { registerAction, allActions } from './actions.js';
import { onInteract } from './interact.js';
import { registerSpawner } from '../world/world.js';
import { TERRAINS } from '../world/terrain.js';
import { Crop } from '../world/entities/crop.js';
import { placeType, canPlaceInZone, placedList, tileFree, spawnPlaced, removePlacedProp, drawGhost } from '../world/entities/placeable.js';
import { CROPS, FARMING, FORAGE, GREENHOUSE } from '../data/crops.js';
import { ITEMS } from '../data/items.js';
import { BALANCE } from '../data/balance.js';
import { atlas } from '../render/atlas.js';
import { t, tr } from '../i18n/i18n.js';
import { tileKey, parseKey, newTile, isRipe, inSeason, plantBlocker, plantCrop, waterTile, growNight, harvestCrop, clearCrop, patternTiles, sprinklerTiles, stagesOf } from './life/farmcore.js';
import { calendar, isWet } from './life/clock.js';
import { S, today, zoneKey, itemName, itemIconURL, toastOnce, canPay, pay, el, gfx } from './life/util.js';

const pat = [];
const crops = new Map();          // tile key -> Crop entity (current zone)
let zoneTiles = [];               // [key, rec, tx, ty] for the current zone (overlay drawing)
let canShow = 0, sprayT = 0, ghMap = null;

const F = () => {
  const s = S(); const f = s.farm && typeof s.farm === 'object' ? s.farm : (s.farm = { tiles: {} });
  if (!f.tiles || typeof f.tiles !== 'object') f.tiles = {};
  if (!f.forage || typeof f.forage !== 'object') f.forage = {};
  if (typeof f.can !== 'number' || !isFinite(f.can)) f.can = canCap();
  return f;
};
const canLevel = () => Math.max(0, Math.min(FARMING.canCapacity.length - 1, S()?.tools?.can | 0));
const hoeLevel = () => Math.max(0, Math.min(FARMING.patterns.length - 1, S()?.tools?.hoe | 0));
export const canCap = () => FARMING.canCapacity[canLevel()];
const seasonName = () => calendar(today()).seasonName;
const isGreenhouse = z => zoneKey(z) === 'greenhouse';
const farmZone = z => !!z && FARMING.zones.includes(zoneKey(z));
const recAt = (z, tx, ty) => F().tiles[tileKey(zoneKey(z), tx, ty)] || null;
const tileCenter = (tx, ty) => ({ x: tx * 16 + 8, y: ty * 16 + 12 });
const inFarmRect = (z, tx, ty) => { const f = z.def.farm; return !!f && tx >= f.x && ty >= f.y && tx < f.x + f.w && ty < f.y + f.h; };
const soilId = z => TERRAINS.has(z.style + '.soil') ? z.style + '.soil' : 'greenhaven.soil';
const tmp = [];
function propOnTile(z, tx, ty) {
  tmp.length = 0; const x = tx * 16, y = ty * 16; z.queryStatic(x - 8, y - 8, 32, 32, tmp);
  for (const p of tmp) {
    const b = p.box; if (b && x + 2 < b.x + b.w && x + 14 > b.x && y + 2 < b.y + b.h && y + 14 > b.y) return true;
    if (p.tx === tx && p.ty === ty && !p.def.decal && p.def.interact) return true;
  }
  return false;
}
// Can the hoe turn this tile into soil?
export function canTill(z, tx, ty) {
  if (!farmZone(z) || !z.inb(tx, ty) || recAt(z, tx, ty)) return false;
  const d = z.tDef(tx, ty); if (!d || !d.tillable || d.solid) return false;
  if (!inFarmRect(z, tx, ty) && !d.id.endsWith('.soil')) return false;
  if (propOnTile(z, tx, ty)) return false;
  for (const w of z.warps || []) if (tx >= w.x && tx < w.x + w.w && ty >= w.y && ty < w.y + w.h) return false;
  return true;
}
const isWaterTile = (z, tx, ty) => { const d = z.tDef(tx, ty); return !!d && (!!d.liquid || d.step === 'water') && !/lava|abyss/.test(d.id); };
function nearWell(z, x, y) {
  tmp.length = 0; z.queryStatic(x - 24, y - 24, 48, 48, tmp);
  for (const p of tmp) if (p.def.interact === 'well' && Math.hypot(p.x - x, p.y - 6 - y) < 22) return p;
  return null;
}

// --- zone runtime ------------------------------------------------------------------------------
function rebuildZoneTiles(z) {
  zoneTiles = [];
  const zk = zoneKey(z) + ':'; const T = F().tiles;
  for (const k in T) if (k.startsWith(zk)) { const { tx, ty } = parseKey(k); zoneTiles.push([k, T[k], tx, ty]); }
}
function ensureCrop(z, key, rec, tx, ty) {
  let c = crops.get(key);
  if (rec && rec.c) {
    if (!c || !c.alive) { c = new Crop(key, rec, tx, ty); z.add(c); crops.set(key, c); }
    else { c.rec = rec; c.sync(); }
  } else if (c) { c.destroy(); crops.delete(key); }
  return c;
}
function spawnFarm(z) {
  crops.clear();
  const zk = zoneKey(z);
  if (farmZone(z)) {
    const T = F().tiles; const pre = zk + ':'; const soil = soilId(z);
    for (const k in T) {
      if (!k.startsWith(pre)) continue;
      const rec = T[k]; const { tx, ty } = parseKey(k);
      if (!z.inb(tx, ty)) { delete T[k]; continue; }
      if (!z.tDef(tx, ty).id.endsWith('.soil')) z.setTerrain(tx, ty, soil);
      if (rec.c) ensureCrop(z, k, rec, tx, ty);
    }
  }
  rebuildZoneTiles(z);
  // placed props of this zone
  for (const r of placedList()) if (r && r.zone === zk && !z.props.some(p => p.tx === r.tx && p.ty === r.ty && p.type === r.id)) spawnPlaced(z, r);
  // forage props
  for (const p of z.props) if (p.def.interact === 'forage') applyForage(z, p);
}

// --- actions -------------------------------------------------------------------------------------
function cost(base, n) { return base * (1 + 0.35 * Math.max(0, n - 1)); }
function feedbackTile(tx, ty, kind) {
  const { x, y } = tileCenter(tx, ty); const P = G.particles; if (!P) return;
  if (kind === 'till') { P.emit('chips', x, y + 2, { color: '#7a5034', n: 4 }); P.emit('dust', x, y + 3, { n: 2, color: '#b08a62' }); }
  else if (kind === 'water') P.emit('splash', x, y + 1, { n: 4, color: '#8fd0ff' });
  else if (kind === 'plant') P.emit('leaf', x, y - 2, { n: 2, color: '#7cc860' });
  else if (kind === 'fert') P.emit('sparkle', x, y, { color: '#e8f4c0', n: 3 });
}
function till(player, tg) {
  const z = G.zone; const day = today(); const T = F().tiles; const zk = zoneKey(z); const soil = soilId(z);
  let n = 0;
  for (const [tx, ty] of tg.tiles) {
    if (!canTill(z, tx, ty)) continue;
    const d = z.tDef(tx, ty); const k = tileKey(zk, tx, ty);
    T[k] = newTile(d.id.endsWith('.soil') ? null : d.id, day);
    if (isWet(S().world.weather) && !isGreenhouse(z) && z.def.weather !== false) T[k].w = day;
    z.setTerrain(tx, ty, soil); feedbackTile(tx, ty, 'till'); n++;
  }
  if (n) { G.audio?.sfx('till', { x: tg.x, y: tg.y }); rebuildZoneTiles(z); events.emit('farm:till', { n }); }
}
function clearWithered(player, tg) {
  const z = G.zone; const rec = recAt(z, tg.tx, tg.ty); if (!rec) return;
  clearCrop(rec); ensureCrop(z, tileKey(zoneKey(z), tg.tx, tg.ty), rec, tg.tx, tg.ty);
  G.audio?.sfx('till', { x: tg.x, y: tg.y, pitch: 0.85 });
  G.particles?.emit('debris', tg.x, tg.y - 2, { colors: ['#8a6a3a', '#5c4a2a', '#a8884a'], n: 6 });
}
function water(player, tg) {
  const f = F(); const z = G.zone; const day = today(); let n = 0;
  for (const [tx, ty] of tg.tiles) {
    if (f.can <= 0) break;
    const rec = recAt(z, tx, ty); if (!rec || rec.w === day) continue;
    waterTile(rec, day); f.can -= 1; n++; feedbackTile(tx, ty, 'water');
  }
  G.audio?.sfx('water_can', { x: tg.x, y: tg.y });
  canShow = 2.2;
  if (f.can <= 0) toastOnce('can_empty', t('farm.can_empty'), { kind: 'warn' });
  if (n) events.emit('farm:water', { n });
}
function refill(player, tg) {
  const f = F(); const cap = canCap(); f.can = cap; canShow = 2.2;
  G.audio?.sfx('splash', { x: tg.x, y: tg.y }); G.audio?.sfx('water_can', { x: tg.x, y: tg.y, pitch: 0.8, vol: 0.6 });
  G.particles?.emit('splash', tg.x, tg.y, { n: 8, color: '#8fd0ff' });
  G.particles?.popup(t('farm.refilled', { n: cap }), player.x, player.y - 30, '#9ad8ff');
}
function plant(player, tg) {
  const z = G.zone; const rec = recAt(z, tg.tx, tg.ty); const sel = G.inventory.selected();
  if (!rec || !sel || sel.id !== tg.seed) return;
  const crop = ITEMS[tg.seed].crop;
  if (plantBlocker(rec, crop, seasonName(), isGreenhouse(z))) return;
  if (!G.inventory.remove(tg.seed, 1, { reason: 'plant' })) return;
  plantCrop(rec, crop, today());
  ensureCrop(z, tileKey(zoneKey(z), tg.tx, tg.ty), rec, tg.tx, tg.ty);
  feedbackTile(tg.tx, tg.ty, 'plant'); G.audio?.sfx('plant', { x: tg.x, y: tg.y });
  S().stats.planted = (S().stats.planted || 0) + 1;
  events.emit('crop:planted', { id: crop, quality: 0 });
}
function fertilize(player, tg) {
  const rec = recAt(G.zone, tg.tx, tg.ty); if (!rec || rec.f) return;
  if (!G.inventory.remove('fertilizer', 1, { reason: 'fertilize' })) return;
  rec.f = 1; feedbackTile(tg.tx, tg.ty, 'fert'); G.audio?.sfx('plant', { x: tg.x, y: tg.y, pitch: 1.25 });
}
const Q_LABEL = ['', '★', '★★'];
function harvest(player, tg) {
  const z = G.zone; const key = tileKey(zoneKey(z), tg.tx, tg.ty); const rec = F().tiles[key];
  if (!isRipe(rec)) return;
  const got = harvestCrop(rec, Math.random); if (!got) return;
  const { x, y } = tileCenter(tg.tx, tg.ty);
  const added = G.inventory.add(got.id, got.q, { source: 'harvest' }) || 0;
  if (added < got.q) {
    // bag full: the rest pops out as a pickup that waits on the ground
    import('../world/entities/pickup.js').then(({ Pickup }) => { if (G.zone === z) z.add(new Pickup(got.id, got.q - added, x, y, { vz: 60, vx: (Math.random() - 0.5) * 30, vy: 10 })); }).catch(e => log.error('pickup', e));
  }
  ensureCrop(z, key, rec, tg.tx, tg.ty);
  G.audio?.sfx('harvest', { x, y, pitch: 1 + got.quality * 0.08 });
  G.particles?.emit('leaf', x, y - 6, { n: 4, color: '#8ad070' });
  if (got.quality > 0) { G.particles?.emit('sparkle', x, y - 10, { color: FARMING.qualityColors[got.quality], n: 4 + got.quality * 3 }); G.audio?.sfx('pickup_rare', { x, y, vol: 0.6 }); }
  G.particles?.popup('+' + got.q + ' ' + itemName(got.id) + (got.quality ? ' ' + Q_LABEL[got.quality] : ''), x, y - 24, FARMING.qualityColors[got.quality]);
  const st = S().stats; st.harvested = (st.harvested || 0) + got.q;
  if (got.quality === 2) toastOnce('q2', t('farm.excellent', { item: itemName(got.id) }), { icon: itemIconURL(got.id), kind: 'good' }, 8);
  events.emit('crop:harvested', { id: got.id, quality: got.quality, q: got.q });
}
function place(player, tg) {
  const z = G.zone; const sel = G.inventory.selected(); if (!sel || sel.id !== tg.item) return;
  if (!tileFree(z, tg.tx, tg.ty)) return;
  if (!G.inventory.remove(tg.item, 1, { reason: 'place' })) return;
  const rec = { id: tg.type, zone: zoneKey(z), tx: tg.tx, ty: tg.ty };
  placedList().push(rec); spawnPlaced(z, rec);
  G.audio?.sfx('craft', { x: tg.x, y: tg.y, vol: 0.7 }); G.particles?.emit('dust', tg.x, tg.y + 3, { n: 5 });
  events.emit('placed', { id: tg.type, zone: rec.zone });
}

function selectedSeed() { const s = G.inventory?.selected?.(); return s && ITEMS[s.id]?.cat === 'seed' ? s.id : null; }
function aimTile(aim) { return [aim.tx, aim.ty]; }

function registerActions() {
  registerAction({
    id: 'harvest', priority: 80, anim: 'plant', tool: null, stamina: 0,
    test(player, aim) {
      const z = G.zone; if (!farmZone(z)) return null;
      const [tx, ty] = aimTile(aim); let rec = recAt(z, tx, ty);
      if (isRipe(rec)) return { tx, ty, ...tileCenter(tx, ty) };
      // the tile under the feet (standing on a crop)
      const fx = Math.floor(player.x / 16), fy = Math.floor((player.y - 2) / 16); rec = recAt(z, fx, fy);
      return isRipe(rec) ? { tx: fx, ty: fy, ...tileCenter(fx, fy) } : null;
    },
    impact: harvest,
  });
  registerAction({
    id: 'place', priority: 72, anim: 'plant', tool: null, stamina: 0,
    test(player, aim) {
      const sel = G.inventory?.selected?.(); const type = sel && placeType(sel.id); if (!type) return null;
      const z = G.zone;
      if (!canPlaceInZone(z)) { toastOnce('place_zone', t('farm.place_zone')); return null; }
      const [tx, ty] = aimTile(aim);
      if (!tileFree(z, tx, ty)) { toastOnce('place_blocked', t('farm.place_blocked'), {}, 2.5); return null; }
      return { tx, ty, item: sel.id, type, ...tileCenter(tx, ty) };
    },
    impact: place,
  });
  registerAction({
    id: 'plant', priority: 70, anim: 'plant', tool: null, stamina: FARMING.stamina.plant,
    test(player, aim) {
      const seed = selectedSeed(); if (!seed) return null; const z = G.zone;
      if (!farmZone(z)) { toastOnce('seed_zone', t('farm.seed_zone')); return null; }
      const [tx, ty] = aimTile(aim); const rec = recAt(z, tx, ty); const crop = ITEMS[seed].crop;
      const why = plantBlocker(rec, crop, seasonName(), isGreenhouse(z));
      if (!why) return { tx, ty, seed, ...tileCenter(tx, ty) };
      if (why === 'season') toastOnce('season_' + crop, t('farm.out_of_season', { item: itemName(crop), seasons: CROPS[crop].seasons.map(s => t('season.' + s)).join(', ') }), { icon: itemIconURL(seed), kind: 'warn' });
      else if (why === 'untilled' && canTill(z, tx, ty)) return null;        // falls through to the hoe
      return null;
    },
    impact: plant,
  });
  registerAction({
    id: 'fertilize', priority: 69, anim: 'plant', tool: null, stamina: FARMING.stamina.plant,
    test(player, aim) {
      const s = G.inventory?.selected?.(); if (!s || s.id !== 'fertilizer' || !farmZone(G.zone)) return null;
      const [tx, ty] = aimTile(aim); const rec = recAt(G.zone, tx, ty);
      if (!rec) { toastOnce('fert_soil', t('farm.fert_soil')); return null; }
      if (rec.f) { toastOnce('fert_done', t('farm.fert_done'), {}, 2.5); return null; }
      if (rec.c && rec.s > 0) { toastOnce('fert_late', t('farm.fert_late')); return null; }
      return { tx, ty, ...tileCenter(tx, ty) };
    },
    impact: fertilize,
  });
  registerAction({
    id: 'refill', priority: 45, anim: 'water', tool: 'can', stamina: FARMING.stamina.refill,
    test(player, aim) {
      const z = G.zone; if (!z) return null;
      const f = F(); if (f.can >= canCap()) return null;
      const [tx, ty] = aimTile(aim);
      if (isWaterTile(z, tx, ty)) return { tx, ty, ...tileCenter(tx, ty) };
      const w = nearWell(z, aim.x, aim.y); if (w) return { tx: w.tx, ty: w.ty, x: w.x, y: w.y - 8 };
      return null;
    },
    impact: refill,
  });
  registerAction({
    id: 'water', priority: 40, anim: 'water', tool: 'can',
    stamina: (p, tg) => cost(FARMING.stamina.water, tg.tiles.length),
    speed: () => 1 + canLevel() * 0.08,
    test(player, aim) {
      const z = G.zone; if (!farmZone(z)) return null;
      const [tx, ty] = aimTile(aim); const rec = recAt(z, tx, ty); const day = today();
      if (!rec || rec.w === day) return null;
      if (F().can <= 0) { toastOnce('can_empty', t('farm.can_empty'), { kind: 'warn' }); G.audio?.sfx('ui_error', { vol: 0.5 }); return null; }
      const tiles = patternTiles(canLevel(), player.dir, tx, ty, pat).filter(([x, y]) => { const r = recAt(z, x, y); return r && r.w !== day; }).map(a => a.slice());
      return { tx, ty, tiles, ...tileCenter(tx, ty) };
    },
    impact: water,
  });
  registerAction({
    id: 'clear', priority: 35, anim: 'hoe', tool: 'hoe', stamina: FARMING.stamina.clear,
    test(player, aim) {
      const z = G.zone; if (!farmZone(z)) return null;
      const [tx, ty] = aimTile(aim); const rec = recAt(z, tx, ty);
      return rec && rec.c && rec.d ? { tx, ty, ...tileCenter(tx, ty) } : null;
    },
    impact: clearWithered,
  });
  registerAction({
    id: 'till', priority: 30, anim: 'hoe', tool: 'hoe',
    stamina: (p, tg) => cost(FARMING.stamina.till, tg.tiles.length),
    speed: () => 1 + hoeLevel() * 0.08,
    test(player, aim) {
      const z = G.zone; if (!farmZone(z)) return null;
      const [tx, ty] = aimTile(aim); if (!canTill(z, tx, ty)) return null;
      const tiles = patternTiles(hoeLevel(), player.dir, tx, ty, pat).filter(([x, y]) => canTill(z, x, y)).map(a => a.slice());
      return { tx, ty, tiles, ...tileCenter(tx, ty) };
    },
    impact: till,
  });
}
// Crop entity "interact": harvest through the player animation.
function harvestAt(z, tx, ty, player) {
  if (!player || player.state !== 'move' || G.zone !== z) return;
  const rec = recAt(z, tx, ty); if (!isRipe(rec)) return;
  const a = harvestActionRef; if (a) player.startAction(a, { tx, ty, ...tileCenter(tx, ty) });
}
let harvestActionRef = null, refillRef = null;

// --- night -------------------------------------------------------------------------------------
function night(ctx) {
  const f = F(); const T = f.tiles; const sum = ctx.summary || {};
  const wetToday = isWet(ctx.weather);
  const cur = G.zone; const curKey = zoneKey(cur);
  for (const k in T) {
    const rec = T[k]; if (!rec || typeof rec !== 'object') { delete T[k]; continue; }
    const { zone } = parseKey(k);
    const gh = zone === 'greenhouse';
    const r = growNight(rec, { prevDay: ctx.prevDay, newSeason: ctx.season, greenhouse: gh });
    if (r === 'ripe') sum.ripe = (sum.ripe || 0) + 1;
    else if (r === 'grew') sum.grew = (sum.grew || 0) + 1;
    else if (r === 'withered') sum.withered = (sum.withered || 0) + 1;
    else if (r === 'revert') {
      delete T[k];
      if (cur && zone === curKey && rec.o) { const { tx, ty } = parseKey(k); cur.setTerrain(tx, ty, rec.o); }
      continue;
    }
    if (wetToday && !gh) { rec.w = ctx.day; rec.dry = 0; }
  }
  // sprinklers water their tiles every morning
  for (const p of placedList()) {
    if (!p || !FARMING.sprinkler[p.id]) continue;
    for (const [tx, ty] of sprinklerTiles(p.id, p.tx, p.ty)) { const rec = T[tileKey(p.zone, tx, ty)]; if (rec) { rec.w = ctx.day; rec.dry = 0; } }
  }
  // forage bushes regrow (state keeps the pick day; nothing to do) — the can is refilled by the well, not by sleeping
  if (cur) { for (const [key, rec, tx, ty] of zoneTiles) ensureCrop(cur, key, T[key], tx, ty); rebuildZoneTiles(cur); }
  sprayT = 4;
}

// --- foraging --------------------------------------------------------------------------------------
const forageKey = (z, p) => zoneKey(z) + ':' + p.tx + ',' + p.ty;
function forageReady(z, p) {
  const def = FORAGE[p.type]; if (!def) return false;
  if (def.seasons && !def.seasons.includes(seasonName())) return false;
  const last = F().forage[forageKey(z, p)];
  return last == null || today() - last >= def.regrow;
}
function applyForage(z, p) {
  const def = FORAGE[p.type]; if (!def) return;
  if (!p._forageDef) p._forageDef = p.def;
  const ready = forageReady(z, p);
  if (ready) { p.def = p._forageDef; p.sprite = p._forageSprite || p.sprite; p.hidden = false; return; }
  p._forageSprite = p._forageSprite || p.sprite;
  p.def = { ...p._forageDef, interact: null };
  const picked = 'p:' + p.type + '_picked';
  if (atlas.has(picked)) p.sprite = picked;
  else if (def.emptySprite && atlas.has(def.emptySprite + (p.variant != null && atlas.has(def.emptySprite + ':' + p.variant) ? ':' + p.variant : ''))) p.sprite = def.emptySprite + (atlas.has(def.emptySprite + ':' + p.variant) ? ':' + p.variant : '');
  else p.hidden = true;
}
function forage(player, p) {
  const z = G.zone; const def = FORAGE[p.type]; if (!def || !forageReady(z, p)) return;
  const q = def.q[0] + Math.floor(Math.random() * (def.q[1] - def.q[0] + 1));
  const added = G.inventory.add(def.item, q, { source: 'forage' }) || 0;
  if (!added) { G.ui?.toast?.(t('farm.bag_full'), { kind: 'warn' }); G.audio?.sfx('ui_error'); return; }
  F().forage[forageKey(z, p)] = today();
  player.anim?.play?.('interact', { restart: true });
  G.audio?.sfx('harvest', { x: p.x, y: p.y, pitch: 1.15 });
  G.particles?.emit('leaf', p.x, p.y - 10, { n: 5, color: '#6cbf58' });
  G.particles?.popup('+' + added + ' ' + itemName(def.item), p.x, p.y - 26, '#ffe8b0');
  events.emit('forage', { id: def.item, q: added });
  applyForage(z, p);
}

// --- machines / placed props ----------------------------------------------------------------------
async function machine(player, prop) {
  const z = G.zone; const o = prop.opts || {};
  if (!o.placed) return;
  const type = prop.type; const item = Object.keys(ITEMS).find(id => ITEMS[id].place === type) || type;
  const automation = type === 'ore_sorter' || type === 'auto_smelter';
  if (automation) {
    const ok = await G.ui.dialog({ title: itemName(item), body: tr(ITEMS[item]?.desc) + '\n\n' + t('farm.machine_working'), actions: [{ label: t('farm.pickup'), value: 'pick' }, { label: t('btn.ok'), value: false, primary: true }], dismiss: false });
    if (ok !== 'pick') return;
  }
  if ((G.inventory.space?.(item) ?? 1) <= 0) { G.ui?.toast?.(t('farm.bag_full'), { kind: 'warn' }); G.audio?.sfx('ui_error'); return; }
  const list = placedList(); const zk = zoneKey(z);
  const i = list.findIndex(r => r && r.zone === zk && r.tx === prop.tx && r.ty === prop.ty && r.id === type);
  if (i >= 0) list.splice(i, 1);
  removePlacedProp(z, prop);
  G.inventory.add(item, 1, { source: 'pickup' });
  G.audio?.sfx('pickup', { x: prop.x, y: prop.y }); G.particles?.emit('dust', prop.x, prop.y, { n: 4 });
}

// --- greenhouse ----------------------------------------------------------------------------------
async function greenhouseMapExists() {
  if (ghMap !== null) return ghMap;
  try { await import('../world/maps/' + GREENHOUSE.map + '.js'); ghMap = true; } catch (_) { ghMap = false; }
  return ghMap;
}
async function greenhouse(player, prop) {
  const s = S(); const lvl = s.fac?.greenhouse | 0;
  if (lvl <= 0) {
    const { costList } = await import('../ui/components.js');
    const body = el('div', {}, el('p', { text: t('farm.gh_ruined') }), costList(GREENHOUSE.repair));
    const can = canPay(GREENHOUSE.repair);
    const v = await G.ui.dialog({ title: t('farm.gh_title'), body, actions: [{ label: t('btn.cancel'), value: false }, { label: t('farm.gh_repair'), value: 'repair', primary: can }], dismiss: false });
    if (v !== 'repair') return;
    if (!can || !pay(GREENHOUSE.repair, 'greenhouse')) { G.audio?.sfx('ui_error'); G.ui.toast(t('farm.gh_cannot'), { kind: 'warn' }); return; }
    s.fac.greenhouse = 1;
    G.audio?.sfx('upgrade'); G.particles?.emit('ring', prop.x, prop.y - 20, { color: '#9df0a8' }); G.particles?.emit('sparkle', prop.x, prop.y - 30, { color: '#d8ffd0', n: 14 });
    G.ui.toast(t('farm.gh_done'), { kind: 'good', ms: 4200 });
    events.emit('upgrade:done', { key: 'greenhouse', level: 1 });
    G.systems.save?.autosave?.('upgrade');
    return;
  }
  if (await greenhouseMapExists()) { G.audio?.sfx('door', { x: prop.x, y: prop.y }); G.world.travel(GREENHOUSE.map, GREENHOUSE.at); return; }
  G.ui.dialog({ title: t('farm.gh_title'), body: t('farm.gh_soon'), actions: [{ label: t('btn.ok'), value: true, primary: true }] });
}

// --- drawing hooks -------------------------------------------------------------------------------
function drawSoil(ctx, cam) {
  const z = G.zone; if (!z || !zoneTiles.length) return;
  const day = today(); const x0 = cam.ox - 16, y0 = cam.oy - 16, x1 = cam.ox + cam.w + 16, y1 = cam.oy + cam.h + 16;
  for (let i = 0; i < zoneTiles.length; i++) {
    const e = zoneTiles[i]; const rec = e[1]; const x = e[2] * 16, y = e[3] * 16;
    if (x < x0 || x > x1 || y < y0 || y > y1) continue;
    atlas.draw(ctx, 'cr:tilled', x + 8, y + 16);
    if (rec.w === day) atlas.draw(ctx, 'cr:wet', x + 8, y + 16);
    if (rec.f) atlas.draw(ctx, 'cr:fert', x + 8, y + 16);
  }
}
function drawCan(ctx) {
  if (canShow <= 0) return; const p = G.player; if (!p || G.zone == null) return;
  const f = F(); const cap = canCap(); const x = Math.round(p.ix ?? p.x) - 8, y = Math.round(p.iy ?? p.y) - 36;
  const a = Math.min(1, canShow * 2); ctx.globalAlpha = a;
  ctx.fillStyle = '#1c2438'; ctx.fillRect(x - 1, y - 1, 18, 5);
  ctx.fillStyle = '#34405e'; ctx.fillRect(x, y, 16, 3);
  const w = Math.round(16 * Math.max(0, f.can) / cap);
  ctx.fillStyle = f.can <= cap * 0.2 ? '#ff9a6a' : '#5ab8ff'; ctx.fillRect(x, y, w, 3);
  ctx.fillStyle = '#bfe8ff'; if (w > 1) ctx.fillRect(x, y, w, 1);
  ctx.globalAlpha = 1;
}

// --- system --------------------------------------------------------------------------------------
const system = {
  id: 'farming',
  init() {
    registerActions();
    for (const a of allActions()) { if (a.id === 'harvest') harvestActionRef = a; if (a.id === 'refill') refillRef = a; }
    registerSpawner((zone) => { try { spawnFarm(zone); } catch (e) { log.error('farm spawn', e); } }, 20);
    onInteract('well', (player, p) => {
      const f = F(); const cap = canCap();
      if (f.can >= cap) { G.audio?.sfx('splash', { x: p.x, y: p.y, vol: 0.5 }); G.particles?.emit('splash', p.x, p.y - 12, { n: 4, color: '#8fd0ff' }); G.ui.toast(t('farm.well_full'), { ms: 1800 }); return; }
      player.startAction?.(refillRef, { tx: p.tx, ty: p.ty, x: p.x, y: p.y - 8 });
    });
    onInteract('forage', forage);
    onInteract('machine', machine);
    onInteract('greenhouse', greenhouse);
    G.renderer?.on?.('beforeEntities', (ctx, cam) => drawSoil(ctx, cam));
    G.renderer?.on?.('afterEntities', ctx => { drawGhost(ctx); drawCan(ctx); });
    events.on('upgrade:done', ({ key } = {}) => { if (key === 'can') { F().can = canCap(); } });
  },
  start(state, { isNew } = {}) {
    crops.clear(); zoneTiles = [];
    const f = F(); if (isNew) f.can = canCap();
    f.can = Math.max(0, Math.min(canCap(), f.can));
    // rainy day on load: outdoor soil counts as watered
    const day = state.world?.day || 1;
    if (isWet(state.world?.weather)) for (const k in f.tiles) { const rec = f.tiles[k]; if (rec && !k.startsWith('greenhouse:')) rec.w = day; }
  },
  update(dt) {
    if (canShow > 0) canShow -= dt;
    if (sprayT > 0) {
      sprayT -= dt;
      const z = G.zone; if (!z || gfx() === 'low' || (G.frame & 7)) return;
      const zk = zoneKey(z);
      for (const p of placedList()) {
        if (!p || p.zone !== zk || !FARMING.sprinkler[p.id]) continue;
        const x = p.tx * 16 + 8, y = p.ty * 16 + 10; const a = Math.random() * Math.PI * 2, r = p.id === 'iron_sprinkler' ? 18 : 12;
        G.particles?.emit('splash', x + Math.cos(a) * r, y + Math.sin(a) * r * 0.6, { n: 2, color: '#a8dcff' });
      }
    }
  },
  night,
  // API
  harvestAt, canTill, canCap,
  can: () => ({ water: F().can, cap: canCap() }),
  tile: (zone, tx, ty) => F().tiles[tileKey(zone, tx, ty)] || null,
  // QA / scripted helpers (used by tests and the dev eval): till + plant + water a tile directly.
  devPlant(tx, ty, crop = 'turnip', stage = 0) {
    const z = G.zone; if (!z || !CROPS[crop]) return false;
    const k = tileKey(zoneKey(z), tx, ty); const T = F().tiles;
    if (!T[k]) { const d = z.tDef(tx, ty); T[k] = newTile(d.id.endsWith('.soil') ? null : d.id, today()); z.setTerrain(tx, ty, soilId(z)); }
    plantCrop(T[k], crop, today()); T[k].s = Math.min(stage, stagesOf(crop)); T[k].w = today();
    ensureCrop(z, k, T[k], tx, ty); rebuildZoneTiles(z); return true;
  },
};
export default system;
