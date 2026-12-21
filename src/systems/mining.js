// Mining: ore nodes (surface maps + generated mine floors), the smart-tool 'mine' action with
// hardness vs pickaxe tier, hit feedback synced to the animation 'impact' frame, drops as
// pickup entities, rarity presentation, mythic showcase, XP, node persistence per day,
// mine flow (entrance, ladders, lifts every 5 floors, chests, dig spots, blast charges) and
// Meteor Shower / Crystal Bloom / Rich Vein / Forgotten Cache spawns.
//   state.nodes[zoneId] = {d: day, m: [mined node indices]}
//   state.mining = {xp, lvl, chests:{id:{d,left,empty}}, dug:{key:day}, drops:{zoneId:[[id,q,x,y]]}, event}
//   state.zones.mines[zone] = {deepest, lifts:[floors]}
import { G } from '../G.js';
import { events } from '../core/events.js';
import { registerAction } from './actions.js';
import { registerSpawner } from '../world/world.js';
import { Node } from '../world/entities/node.js';
import { Pickup, flushPopups } from '../world/entities/pickup.js';
import { BeamFx, RingFx, ShowcaseFx, MeteorFx, CacheMarker, BlastFx } from '../world/entities/mine-fx.js';
import { ZONES, ZONE_IDS } from '../data/zones.js';
import { ITEMS } from '../data/items.js';
import { TOOLS, FACILITIES } from '../data/tools.js';
import { BALANCE } from '../data/balance.js';
import { MINING, PICK_SFX, MINE_EVENTS, LIFT, DIG, CHEST_LOOT, CHEST_ROLLS, CHEST_REFILL_DAYS } from '../data/mine-tuning.js';
import { RARITY } from '../art/palette.js';
import { TILE, clamp, DIR_VEC } from '../core/math.js';
import { rng, strSeed, hash2 } from '../core/rng.js';
import * as D from './mine-drops.js';
import { zoneUnlocked, requirementList } from './unlock.js';
import { installInteractions } from './mine-interact.js';
import { t, tr } from '../i18n/i18n.js';

const RANKS = ['common', 'uncommon', 'rare', 'epic', 'legendary', 'mythic'];
let tooHardCd = 0, slowmo = 0, meteorT = 2, lightT = 0, arrive = null, blastCd = 0;

// --- helpers -------------------------------------------------------------------------------------
const S = () => G.state;
const day = () => S()?.world?.day || 1;
const lvl = key => S()?.tools?.[key] | 0;
const pick = () => TOOLS.pickaxe.levels[Math.min(TOOLS.pickaxe.levels.length - 1, lvl('pickaxe'))];
const reduced = () => !!G.settings?.reduceMotion;
const mstate = () => { const s = S(); const m = s.mining || (s.mining = {}); m.xp ??= 0; m.lvl ??= 0; m.chests ??= {}; m.dug ??= {}; m.drops ??= {}; return m; };
const minesRec = z => { const s = S(); const ms = s.zones.mines || (s.zones.mines = {}); const r = ms[z] || (ms[z] = { deepest: 0, lifts: [] }); r.lifts ??= []; r.deepest ??= 0; return r; };
const parseMine = id => { if (!id || !id.startsWith('mine:')) return null; const [, zone, f] = id.split(':'); return { zone, floor: +f || 1 }; };
const zoneOf = zone => { const m = parseMine(zone?.id); if (m) return m.zone; if (zone && ZONES[zone.id]) return zone.id; return zone?.def?.parent || zone?.id || 'greenhaven'; };
const luckFor = zid => (G.systems.upgrades?.bonus?.('luck') || 0) + (G.systems.mineEvents?.luck?.(zid) || 0);
const itemName = id => tr(ITEMS[id]?.name) || id;
const icon = (id, s = 2) => G.atlas?.dataURL?.(id.includes(':') ? id : 'i:' + id, s) || null;
const shake = v => G.camera?.shake(reduced() ? v * 0.5 : v);

function nodeRec(key, isMine) {
  const s = S(); const n = s.nodes || (s.nodes = {}); let r = n[key];
  const d = day();
  if (!r || typeof r !== 'object' || !Array.isArray(r.m)) r = n[key] = { d, m: [] };
  else if (isMine ? r.d !== d : d - r.d >= BALANCE.nodeRespawnDays) { r.d = d; r.m = []; }
  return r;
}
// Mining skill
export function miningLevel() { return D.levelFromXp(mstate().xp); }
function addXp(n) {
  const m = mstate(); const before = D.levelFromXp(m.xp); m.xp += n; S().player.xp = (S().player.xp || 0) + n;
  const after = D.levelFromXp(m.xp);
  if (after > before) {
    m.lvl = after; G.audio?.sfx('level_up');
    G.ui?.toast?.(t('mine.level_up', { n: after }), { icon: icon('ui:pickaxe'), kind: 'good', ms: 3000 });
    const p = G.player; if (p) { G.particles?.emit('ring', p.x, p.y - 6, { color: '#ffd866' }); G.particles?.popup(t('mine.level_short', { n: after }), p.x, p.y - 34, '#ffd866'); }
    events.emit('mining:level', { level: after });
  }
}
function swingSpeed() {
  const lv = miningLevel();
  return (pick().speed || 1) * (1 + (G.systems.upgrades?.bonus?.('miningSpeed') || 0) + Math.min(MINING.speedLevelMax, lv * MINING.speedPerLevel));
}
function swingCost(node) {
  if (!node || node.info.hardness > pick().tier) return MINING.staminaTooHard;
  const cut = Math.min(MINING.staminaLevelCutMax, miningLevel() * MINING.staminaLevelCut);
  return Math.max(0.5, MINING.staminaPerSwing * (1 - cut));
}
// Node selection for the smart tool: closest to the aim point, else the nearest in reach in front.
function findNode(player, aim) {
  const z = G.zone; if (!z) return null;
  let best = null, bs = Infinity; const R = MINING.aimRadius, reach = BALANCE.reach + MINING.reachPad;
  const [fx, fy] = DIR_VEC[player.dir] || [0, 1]; const smart = G.settings?.smartTool !== false;
  for (const e of z.entities) {
    if (e.kind !== 'node' || !e.alive) continue;
    const cx = e.x, cy = e.y - 6;
    const da = Math.hypot(cx - aim.x, cy - aim.y); let sc = Infinity;
    if (da < R) sc = da;
    else if (smart) {
      const dx = cx - player.x, dy = cy - (player.y - 6), dp = Math.hypot(dx, dy);
      if (dp < reach && dx * fx + dy * fy > dp * 0.2) sc = R + dp;
    }
    if (sc < bs) { bs = sc; best = e; }
  }
  return best;
}
// Requirement text for a node too hard for the current pickaxe.
function neededPickName(hardness) { const L = TOOLS.pickaxe.levels.find(l => l.tier >= hardness); return L ? tr(L.name) : ''; }

// --- hit & break -----------------------------------------------------------------------------------
export function hitNode(player, node, dmgOverride = null) {
  if (!node || !node.alive) return false;
  const info = node.info, P = pick(), px = player ? player.x : node.x - 10;
  if (info.hardness > P.tier) {
    node.bounce(px);
    G.audio?.sfx('pick_metal', { x: node.x, y: node.y, pitch: 0.55, vol: 0.9 });
    G.particles?.emit('spark', node.x + (px < node.x ? -5 : 5), node.y - 8, { n: 5 });
    G.hitstop = Math.max(G.hitstop | 0, 2); shake(0.05);
    if (tooHardCd <= 0) { tooHardCd = MINING.tooHardCooldown; G.ui?.toast?.(t('toast.too_hard', { tool: neededPickName(info.hardness) }), { icon: icon('ui:lock'), kind: 'warn', ms: 2200 }); G.audio?.sfx('ui_error', { vol: 0.5 }); }
    events.emit('node:hit', { node, dmg: 0, tooHard: true });
    return false;
  }
  const dmg = dmgOverride ?? (P.power || 1);
  const broken = node.hit(dmg, px);
  const r = info.rarity, c = info.colors;
  G.audio?.sfx(PICK_SFX[node.ore] || (info.rank >= 2 ? 'pick_gem' : 'pick_stone'), { x: node.x, y: node.y, pitch: 0.92 + Math.random() * 0.16 });
  const n = MINING.chips[r] || 4;
  G.particles?.emit('chips', node.x + (px < node.x ? -3 : 3), node.y - 8, { color: c[1], n: Math.ceil(n / 2) });
  G.particles?.emit('chips', node.x, node.y - 9, { color: c[2], n: Math.floor(n / 2) });
  if (info.rank >= 2) G.particles?.emit('glint', node.x, node.y - 10, { color: c[3] });
  if (!broken) { shake(MINING.shake[r] + info.hardness * MINING.shakePerHardness); G.hitstop = Math.max(G.hitstop | 0, MINING.hitstop[r] || 2); }
  events.emit('node:hit', { node, dmg });
  if (broken) breakNode(player, node);
  return true;
}

function spawnDrops(x, y, id, q, spread = 1) {
  const z = G.zone; if (!z || q <= 0) return;
  const chunks = Math.min(q, MINING.pickup.maxChunks); let left = q;
  for (let i = 0; i < chunks; i++) {
    const n = i === chunks - 1 ? left : Math.max(1, Math.floor(q / chunks)); left -= n;
    const a = Math.random() * Math.PI * 2, sp = (26 + Math.random() * 34) * spread;
    z.add(new Pickup(id, n, x + Math.cos(a) * 2, y - 2, { vx: Math.cos(a) * sp, vy: Math.sin(a) * sp * 0.6 + 6, vz: 95 + Math.random() * 55, z: 6, delay: MINING.pickup.magnetDelay + i * 0.06 }));
  }
}

function breakNode(player, node) {
  const s = S(), info = node.info, rk = info.rank, r = info.rarity, z = G.zone;
  const cur = parseMine(z?.id); const zid = cur ? cur.zone : zoneOf(z); const floor = cur ? cur.floor : 0;
  const luck = luckFor(zid);
  const ev = G.systems.mineEvents?.today?.();
  const qtyBonus = cur && ev && ev.kind === 'rich_vein' && ev.zone === zid ? MINE_EVENTS.kinds.rich_vein.qtyBonus : 0;
  const rr = rng(strSeed(`drop|${s.seed}|${node.key}|${day()}|${node.idx}|${s.stats?.mined | 0}`));
  const drops = D.rollDrops(node.ore, rr, { tier: pick().tier, luck, qtyBonus, floor });
  const quality = D.rollQuality(rr, luck);
  // persistence + stats
  if (node.key) { const rec = nodeRec(node.key, !!cur); if (!rec.m.includes(node.idx)) rec.m.push(node.idx); }
  s.stats.mined = (s.stats.mined | 0) + 1;
  if (node.eligible) s.econ.pity = D.nextPity(s.econ.pity | 0, node.ore, true);
  // feedback
  const x = node.x, y = node.y;
  G.particles?.emit('debris', x, y - 6, { colors: info.colors, n: MINING.debris[r] || 10 });
  G.particles?.emit('dust', x, y - 2, { n: 6 });
  G.audio?.sfx(rk >= 2 ? 'ore_break_rare' : 'rock_break', { x, y });
  shake(MINING.breakShake[r] + info.hardness * MINING.shakePerHardness);
  G.hitstop = Math.max(G.hitstop | 0, MINING.breakHitstop[r] || 3);
  const glow = info.glow || RARITY[r]?.glow || '#ffffff';
  if (rk >= 2) G.particles?.emit('sparkle', x, y - 8, { color: glow, n: 6 + rk * 3 });
  if (rk >= 3) { G.particles?.emit('ring', x, y - 6, { color: glow }); z?.add(new RingFx(x, y, glow, 0.5, 18 + rk * 3)); }
  if (rk >= 4) {
    z?.add(new BeamFx(x, y, glow, rk >= 5 ? 1.4 : 0.9, rk >= 5 ? 9 : 6));
    G.fx?.flash?.(glow, rk >= 5 ? 0.3 : 0.15);
    if (!reduced()) slowmo = Math.max(slowmo, MINING.slowmo[r] || 0);
    G.particles?.emit('magic', x, y - 10, { color: glow, n: 12 });
  }
  if (rk >= 5) { z?.add(new ShowcaseFx(x, y, info.colors, glow, 1.6)); z?.add(new RingFx(x, y, '#ffffff', 0.8, 34)); }
  for (const d of drops) spawnDrops(x, y - 4, d.id, d.q, rk >= 4 ? 0.7 : 1);
  addXp(info.xp || 1);
  // collection + discovery presentation
  for (const d of drops) {
    const res = G.systems.collection?.discover?.(d.id, { zone: z?.id, floor, quality, q: d.q });
    if (!res) continue;
    const dr = ITEMS[d.id]?.rarity || 'common', drk = RANKS.indexOf(dr);
    if (drk >= 5) showcase(d.id, res, quality);
    else if (res.first) {
      if (drk >= 3) { G.audio?.sfx(drk >= 4 ? 'discover_legendary' : 'discover_epic'); openDiscovery(d.id, res, quality, 1800); }
      else { if (drk >= 2) G.audio?.sfx('discover_rare'); G.ui?.toast?.(t('toast.new_discovery', { item: itemName(d.id) }), { icon: icon(d.id), rarity: dr, ms: 2600 }); }
    } else if (quality === 2 && drk >= 1) G.ui?.toast?.(t('mine.pristine', { item: itemName(d.id) }), { icon: icon(d.id), rarity: dr });
  }
  events.emit('node:broken', { node, ore: node.ore, drops, quality, zone: zid, floor });
  node.destroy();
}
function openDiscovery(id, res, quality, ms) {
  setTimeout(() => {
    if (G.mode !== 'play' || !G.ui) return;
    const el = G.ui.open?.('discovery', { id, rarity: ITEMS[id]?.rarity, first: res.first, entry: res.entry, quality, ms });
    // no discovery screen available: fall back to a long rarity toast so the moment is never lost
    if (!el && !G.ui.isOpen?.('discovery')) G.ui.toast?.(t(res.first ? 'toast.new_discovery' : 'mine.found_again', { item: itemName(id) }), { icon: icon(id), rarity: ITEMS[id]?.rarity, ms: 4200 });
  }, 450);
}
// Mythic: unique 1.5 s showcase — slow motion, beam + prismatic rays, distinctive sting, discovery card.
function showcase(id, res, quality) {
  G.audio?.sfx('discover_mythic'); G.audio?.stinger?.('discover_mythic');
  if (!reduced()) slowmo = Math.max(slowmo, MINING.slowmo.mythic);
  openDiscovery(id, res, quality, 1500);
  if (!res.first) G.ui?.toast?.(t('mine.mythic_again', { item: itemName(id) }), { icon: icon(id), rarity: 'mythic', ms: 3600 });
}

// --- spawning --------------------------------------------------------------------------------------
// Open 3x3 floor area, away from spawns/exits and other nodes/props: placing a node there can never cut a path.
function freeSpot(zone, tx, ty, avoid) {
  if (tx < 2 || ty < 2 || tx >= zone.w - 2 || ty >= zone.h - 2) return false;
  for (let j = -1; j <= 1; j++) for (let i = -1; i <= 1; i++) if (zone.solidTile(tx + i, ty + j)) return false;
  for (const [ax, ay, r] of avoid) if (Math.abs(ax - tx) <= r && Math.abs(ay - ty) <= r) return false;
  // keep clear of solid prop footprints (node body + a small margin) and of anything interactable
  const x0 = tx * TILE - 3, y0 = ty * TILE + 2, x1 = x0 + 22, y1 = y0 + 18;
  for (const p of zone.queryStatic(tx * TILE - 16, ty * TILE - 16, 48, 48)) {
    if (p.def.interact && Math.abs(p.x - (tx * TILE + 8)) < 26 && Math.abs(p.y - (ty * TILE + 15)) < 26) return false;
    const b = p.box; if (b && b.x < x1 && b.x + b.w > x0 && b.y < y1 && b.y + b.h > y0) return false;
  }
  for (const e of zone.entities) if (e.alive && e.kind !== 'fx' && Math.abs(e.x - (tx * TILE + 8)) < 20 && Math.abs(e.y - (ty * TILE + 15)) < 20) return false;
  const f = zone.def.farm; if (f && tx >= f.x - 1 && ty >= f.y - 1 && tx <= f.x + f.w && ty <= f.y + f.h) return false;
  return true;
}
function avoidList(zone) {
  const d = zone.def, out = [];
  for (const k in d.spawns || {}) out.push([d.spawns[k][0], d.spawns[k][1], 3]);
  if (d.ladderDown) out.push([d.ladderDown[0], d.ladderDown[1], 2]);
  if (d.lift) out.push([d.lift[0], d.lift[1], 2]);
  for (const w of d.warps || []) out.push([w.x + (w.w >> 1), w.y + (w.h >> 1), 3]);
  return out;
}
function pickSpots(zone, n, r) {
  const out = [], avoid = avoidList(zone);
  for (let tries = 0; tries < n * 60 && out.length < n; tries++) {
    const tx = 2 + Math.floor(r.next() * (zone.w - 4)), ty = 2 + Math.floor(r.next() * (zone.h - 4));
    if (!freeSpot(zone, tx, ty, avoid)) continue;
    if (out.some(([x, y]) => Math.abs(x - tx) < 2 && Math.abs(y - ty) < 2)) continue;
    out.push([tx, ty]); avoid.push([tx, ty, 1]);
  }
  return out;
}
export function spawnNode(ore, tx, ty, { idx = 900 + Math.floor(Math.random() * 99), key = '', zone = G.zone, eligible = false, fixed = false } = {}) {
  if (!zone || !D.nodeInfo(ore)) return null;
  const cur = parseMine(zone.id); const zid = cur ? cur.zone : zoneOf(zone);
  const style = (cur ? ZONES[zid]?.mine?.style : null) || zone.style || zid;
  const v = Math.floor(hash2(tx, ty, 5) * 3);
  const n = new Node(ore, tx * TILE + 8, ty * TILE + 15, { style, v, idx, key, fixed });
  n.eligible = eligible; n.setDetect(G.systems.upgrades?.bonus?.('detect') || 0);
  return zone.add(n);
}
function spawnZone(zone) {
  const s = S(); if (!s) return;
  const def = zone.def, id = zone.id, cur = parseMine(id), isMine = !!cur, d = day();
  const zid = cur ? cur.zone : zoneOf(zone);
  const ev = G.systems.mineEvents?.today?.() || null;
  const evZ = ev && ev.zone && ev.zone === zid ? ev : null;
  const list = Array.isArray(def.nodes) ? def.nodes : [];
  const rec = nodeRec(id, isMine);
  let ores = null, eligible = false;
  if (isMine && ZONES[zid]) {
    ores = D.rollFloorOres(list, { seed: s.seed, key: id, day: d, zone: zid, floor: cur.floor, luck: luckFor(zid), event: evZ, pity: s.econ.pity | 0, pityStart: BALANCE.mythicPityRolls });
    eligible = D.mythicEligible(D.oreTable(zid, cur.floor));
  }
  for (let i = 0; i < list.length; i++) {
    if (rec.m.includes(i)) continue;
    const nd = list[i]; const ore = ores ? ores[i] : nd[0];
    spawnNode(ore, nd[1], nd[2], { idx: i, key: id, zone, eligible, fixed: !!nd[3]?.fixed });
  }
  const er = rng(strSeed(`evspawn|${s.seed}|${id}|${d}`));
  // Rich Vein Day: extra ore nodes on this zone's floors
  if (isMine && evZ?.kind === 'rich_vein') {
    const extra = Math.max(2, Math.round(list.length * MINE_EVENTS.kinds.rich_vein.extraNodes));
    const table = D.oreTable(zid, cur.floor, { luck: luckFor(zid) });
    pickSpots(zone, extra, er).forEach(([tx, ty], j) => { if (!rec.m.includes(1000 + j)) spawnNode(D.rollOre(table, er), tx, ty, { idx: 1000 + j, key: id, zone, eligible }); });
  }
  // Crystal Bloom: glowing crystal clusters
  if (isMine && evZ?.kind === 'crystal_bloom') {
    const [a, b] = MINE_EVENTS.kinds.crystal_bloom.clusters;
    pickSpots(zone, er.int(a, b), er).forEach(([tx, ty], j) => { if (!rec.m.includes(1100 + j)) spawnNode('bloom_crystal', tx, ty, { idx: 1100 + j, key: id, zone }); });
  }
  // Meteor Shower: fragments land on every hub surface that has a mine
  if (!isMine && ev?.kind === 'meteor_shower' && ZONES[id]?.mine) {
    const [a, b] = MINE_EVENTS.kinds.meteor_shower.fragments;
    pickSpots(zone, er.int(a, b), er).forEach(([tx, ty], j) => { if (!rec.m.includes(2000 + j)) spawnNode('meteor_fragment', tx, ty, { idx: 2000 + j, key: id, zone }); });
  }
  // Forgotten Cache: a glowing chest on the announced floor
  if (isMine && evZ?.kind === 'forgotten_cache' && evZ.floor === cur.floor) {
    const cid = `cache:${zid}:${d}`; const crec = mstate().chests[cid];
    if (!crec || !crec.empty) {
      const spots = pickSpots(zone, 6, er); const sp = def.spawns?.default || [0, 0];
      spots.sort((p, q) => (Math.abs(q[0] - sp[0]) + Math.abs(q[1] - sp[1])) - (Math.abs(p[0] - sp[0]) + Math.abs(p[1] - sp[1])));
      if (spots[0]) { const p = zone.addProp('chest', spots[0][0], spots[0][1], { id: cid, cache: true }); if (p) { p.marker = zone.add(new CacheMarker(p.x, p.y)); } }
    }
  }
  // dig spots regrow after DIG.regrow days
  const dug = mstate().dug;
  for (const p of zone.props.slice()) if (p.type === 'dig_spot') { const k = id + ':' + p.tx + ',' + p.ty; if (dug[k] != null && d - dug[k] < DIG.regrow) zone.removeProp(p); }
  // opened treasure chests show their open sprite
  for (const p of zone.props) if (p.type === 'chest') { const rec2 = mstate().chests[chestId(zone, p)]; if (rec2?.empty && G.atlas?.has?.('p:chest_open')) p.sprite = 'p:chest_open'; }
  // items left on the ground
  const left = mstate().drops[id];
  if (Array.isArray(left)) { for (const [iid, q, x, y] of left) if (ITEMS[iid] && q > 0) zone.add(new Pickup(iid, q, x, y, { settled: true, delay: 0.2 })); delete mstate().drops[id]; }
  // arrival placement for ladders / lifts / mine entrance (set by the mine flow before travel)
  if (arrive && arrive.id === id) { placeArrival(zone, arrive.kind); }
  arrive = null;
  updateLantern(zone);
}
function placeArrival(zone, kind) {
  const d = zone.def, p = G.player; let at = null;
  if (kind === 'down' && d.ladderDown) at = d.ladderDown;
  else if (kind === 'lift' && d.lift) at = d.lift;
  else if (kind === 'entrance') {
    if (d.spawns?.mine) { const [tx, ty] = d.spawns.mine; p.x = p.px = tx * TILE + 8; p.y = p.py = ty * TILE + 14; p.dir = 'down'; return; }
    const me = zone.props.find(q => q.type === 'mine_entrance'); if (me) at = [me.tx, me.ty];
  }
  if (!at) return;
  for (const [dx, dy] of [[0, 1], [1, 1], [-1, 1], [1, 0], [-1, 0], [0, 2], [2, 0], [-2, 0], [0, -1]]) {
    const tx = at[0] + dx, ty = at[1] + dy;
    if (zone.solidTile(tx, ty)) continue;
    const x = tx * TILE + 8, y = ty * TILE + 14;
    if (zone.queryStatic(x - 5, y - 6, 10, 6).some(q => q.box && x + 5 > q.box.x && x - 5 < q.box.x + q.box.w && y > q.box.y && y - 6 < q.box.y + q.box.h)) continue;
    p.x = p.px = x; p.y = p.py = y; p.dir = 'down'; return;
  }
}
// Persist pickups lying on the ground (bag was full) per zone.
function saveDrops() {
  const z = G.zone, s = S(); if (!z || !s) return;
  const list = [];
  for (const e of z.entities) if (e.kind === 'pickup' && e.alive && e.q > 0 && list.length < 60) list.push([e.item, e.q, Math.round(e.x), Math.round(e.y)]);
  const m = mstate(); if (list.length) m.drops[z.id] = list; else delete m.drops[z.id];
}
// Lantern: light radius from the lantern level in dark zones / at night; detection makes rare ores glow.
function updateLantern(zone = G.zone) {
  const p = G.player; if (!p || !zone) return;
  const L = TOOLS.lantern.levels[Math.min(TOOLS.lantern.levels.length - 1, lvl('lantern'))];
  const night = !!G.systems.time?.isNight?.();
  if (zone.dark || night) {
    if (!p.light || p.light._src === 'lantern') p.light = { r: L.radius, color: '#ffd9a0', intensity: 1, flicker: 0.05, dy: -10, _src: 'lantern' };
  } else if (p.light && p.light._src === 'lantern') p.light = null;
  const det = G.systems.upgrades?.bonus?.('detect') || 0;
  for (const e of zone.entities) if (e.kind === 'node') e.setDetect(det);
}

// --- mine flow -------------------------------------------------------------------------------------
export function current() { return parseMine(G.zone?.id); }
export function liftFloors(zoneId) {
  const meta = ZONES[zoneId]; if (!meta?.mine || !S()) return [1];
  const m = minesRec(zoneId), max = meta.mine.floors, deep = Math.min(max, m.deepest || 0);
  const set = new Set([1]);
  for (const f of m.lifts) if (f <= deep) set.add(f);
  const L = S().fac?.lift | 0;
  if (L >= LIFT.deepestLevel && deep > 0) set.add(deep);
  if (L >= LIFT.anyFloorLevel) for (let f = 1; f <= deep; f++) set.add(f);
  return [...set].sort((a, b) => a - b);
}
export async function enterMine(zoneId, floor = 1, { arrive: kind = null } = {}) {
  const meta = ZONES[zoneId]; if (!meta?.mine) return false;
  if (S() && !zoneUnlocked(S(), zoneId)) { lockedToast(zoneId); return false; }
  floor = clamp(floor | 0, 1, meta.mine.floors);
  const id = `mine:${zoneId}:${floor}`;
  arrive = kind ? { id, kind } : null;
  G.audio?.sfx(kind === 'lift' ? 'lift' : 'ladder');
  const ok = await G.world.travel(id, 'default', { reason: 'mine' });
  if (!ok) arrive = null;
  return ok;
}
export function descend() {
  const c = current(); if (!c) return false;
  const max = ZONES[c.zone]?.mine?.floors || 1;
  if (c.floor >= max) { G.ui?.toast?.(t('mine.bottom'), { icon: icon('ui:arrow_down') }); return false; }
  return enterMine(c.zone, c.floor + 1);
}
export function ascend() {
  const c = current(); if (!c) return false;
  if (c.floor <= 1) return toSurface(c.zone);
  return enterMine(c.zone, c.floor - 1, { arrive: 'down' });
}
export async function toSurface(zoneId = current()?.zone) {
  if (!zoneId) return false;
  arrive = { id: zoneId, kind: 'entrance' }; G.audio?.sfx('ladder');
  const ok = await G.world.travel(zoneId, 'default', { reason: 'mine' });
  if (!ok) arrive = null;
  return ok;
}
// floor 0 = surface
export function liftTo(zoneId, floor) { G.audio?.sfx('lift'); return floor <= 0 ? toSurface(zoneId) : enterMine(zoneId, floor, { arrive: 'lift' }); }
function lockedToast(zid) {
  const reqs = requirementList(S(), zid).filter(r => !r.done).map(r => t(r.key, r));
  G.ui?.toast?.(t('toast.locked_zone', { zone: tr(ZONES[zid].name) }) + (reqs.length ? ' — ' + reqs.join(', ') : ''), { kind: 'warn', icon: icon('ui:lock') });
  G.audio?.sfx('ui_error');
}
function onZoneEnter({ zone, id }) {
  const c = parseMine(id); const s = S(); if (!s) return;
  if (c) {
    const m = minesRec(c.zone); const first = c.floor > (m.deepest || 0);
    if (first) m.deepest = c.floor;
    const isLift = c.floor % BALANCE.liftEvery === 0 || !!zone.def.lift;
    if (isLift && !m.lifts.includes(c.floor)) { m.lifts.push(c.floor); m.lifts.sort((a, b) => a - b); setTimeout(() => G.ui?.toast?.(t('mine.lift_unlocked', { n: c.floor }), { icon: icon('ui:arrow_up'), kind: 'good' }), 700); }
    setTimeout(() => G.ui?.toast?.(tr(ZONES[c.zone].name) + ' · ' + t('hud.floor', { n: c.floor }) + (first ? ' ★' : ''), { icon: icon('ui:pickaxe'), ms: 1800 }), 300);
    events.emit('mine:floor', { zone: c.zone, floor: c.floor, first });
  }
}
// cart station destinations (travel screen helper)
export function cartDestinations() {
  const s = S();
  return ZONE_IDS.map(id => ({ id, name: tr(ZONES[id].name), unlocked: !!s && zoneUnlocked(s, id), here: zoneOf(G.zone) === id, reqs: s ? requirementList(s, id).filter(r => !r.done).map(r => t(r.key, r)) : [] }));
}
export function cartTravel(id) {
  const s = S(); if (!ZONES[id] || !s) return false;
  if (!zoneUnlocked(s, id)) { lockedToast(id); return false; }
  G.audio?.sfx('door');
  return G.world.travel(id, 'cart', { reason: 'cart' });
}

// --- chests, dig spots, blast charges --------------------------------------------------------------
const chestId = (zone, p) => p.opts?.id || `${zone.id}:${p.tx},${p.ty}`;
function rollChest(zid, floor, r, cache) {
  const table = [...CHEST_LOOT.base, ...(CHEST_LOOT[zid] || [])];
  const [a, b] = cache ? CHEST_ROLLS.cache : CHEST_ROLLS.mine; const n = r.int(a, b); const out = new Map();
  for (let i = 0; i < n; i++) { const l = D.rollLoot(table, r); if (ITEMS[l.id]) out.set(l.id, (out.get(l.id) || 0) + l.q + (cache && floor > 4 ? 1 : 0)); }
  return [...out];
}
export function openChest(player, prop) {
  const z = G.zone, o = prop.opts || {}, s = S(); if (!z || !s) return;
  const cur = parseMine(z.id); const zid = cur ? cur.zone : zoneOf(z);
  const treasure = o.loot || o.cache || o.treasure || (cur && !o.storage);
  if (!treasure) { G.ui?.open?.('storage', { key: chestId(z, prop), size: 24, title: itemName('chest') }); return; }
  const id = chestId(z, prop), chests = mstate().chests; let rec = chests[id];
  if (rec && cur && !o.cache && day() - rec.d >= CHEST_REFILL_DAYS) { delete chests[id]; rec = null; }
  if (rec?.empty) { G.ui?.toast?.(t('mine.chest_empty'), { icon: icon('ui:check') }); return; }
  const r = rng(strSeed(`chest|${s.seed}|${id}|${rec?.d ?? day()}`));
  let loot = rec?.left || (Array.isArray(o.loot) ? o.loot : rollChest(zid, cur?.floor || 1, r, !!o.cache));
  if (o.cache && !rec) { const coins = CHEST_ROLLS.cacheCoins[0] + CHEST_ROLLS.cacheCoins[1] * (ZONES[zid]?.order || 1); G.systems.economy?.addCoins?.(coins, 'cache'); G.particles?.emit('coin', prop.x, prop.y - 10, { n: 10 }); G.particles?.popup('+' + coins, prop.x, prop.y - 26, '#ffd866'); G.audio?.sfx('coin'); }
  G.txLock = (G.txLock || 0) + 1; const remain = [];
  try {
    for (const [iid, q] of loot) {
      const added = G.inventory.add(iid, q, { source: 'chest' });
      if (added) { G.particles?.popup('+' + added + ' ' + itemName(iid), prop.x, prop.y - 24 - remain.length * 0, RARITY[ITEMS[iid]?.rarity]?.color || '#fff'); G.systems.collection?.discover?.(iid, { zone: z.id, floor: cur?.floor || 0 }); }
      if (added < q) remain.push([iid, q - added]);
    }
    chests[id] = { d: rec?.d ?? day(), left: remain.length ? remain : null, empty: !remain.length };
  } finally { G.txLock = Math.max(0, (G.txLock || 0) - 1); }
  G.audio?.sfx('chest_open', { x: prop.x, y: prop.y });
  G.particles?.emit('sparkle', prop.x, prop.y - 10, { color: '#ffe8a0', n: 12 });
  if (!remain.length) { if (G.atlas?.has?.('p:chest_open')) prop.sprite = 'p:chest_open'; if (prop.marker) { prop.marker.destroy(); prop.marker = null; } }
  else G.ui?.toast?.(t('toast.bag_full'), { kind: 'warn' });
  if (o.cache && !rec) G.ui?.toast?.(t('evt.cache_found'), { icon: icon('ancient_coin'), rarity: 'epic' });
  events.emit('chest:open', { id, cache: !!o.cache });
}
export function dig(player, prop) {
  if (!player || prop._dug) return;
  player.startAction({ id: 'dig', anim: 'hoe', tool: 'hoe', stamina: MINING.staminaPerSwing, impact: () => doDig(prop) }, { x: prop.x, y: prop.y - 4 }, null);
}
function doDig(prop) {
  const z = G.zone, s = S(); if (!z || prop._dug) return; prop._dug = true;
  const cur = parseMine(z.id); const zid = cur ? cur.zone : zoneOf(z);
  const k = z.id + ':' + prop.tx + ',' + prop.ty;
  const r = rng(strSeed(`dig|${s.seed}|${k}|${day()}`));
  const l = D.rollLoot([...DIG.loot.base, ...(DIG.loot[zid] || [])], r);
  G.audio?.sfx('till', { x: prop.x, y: prop.y }); setTimeout(() => G.audio?.sfx('pickup'), 160);
  G.particles?.emit('dust', prop.x, prop.y - 4, { n: 10 }); G.particles?.emit('chips', prop.x, prop.y - 4, { color: '#8a6a4a', n: 6 });
  spawnDrops(prop.x, prop.y - 4, l.id, l.q, 0.6);
  mstate().dug[k] = day();
  z.removeProp(prop); z.dirty.add(prop.ty * z.w + prop.tx);
  events.emit('dig', { zone: z.id, id: l.id, q: l.q });
}
function blast(x, y) {
  const z = G.zone; if (!z) return;
  G.audio?.sfx('blast', { x, y }); shake(0.5); G.hitstop = Math.max(G.hitstop | 0, 4);
  G.particles?.emit('debris', x, y - 6, { colors: ['#47444f', '#837d85', '#ffb040'], n: 26 });
  G.particles?.emit('smoke', x, y - 6, { n: 10 }); G.particles?.emit('ring', x, y - 4, { color: '#ffb060' });
  z.add(new RingFx(x, y, '#ffd890', 0.45, 34));
  const R = 34, tier = pick().tier + 1, targets = [];
  for (const e of z.entities) if (e.kind === 'node' && e.alive && Math.hypot(e.x - x, e.y - y) < R) targets.push(e);
  for (const e of targets) { if (e.info.hardness <= tier) breakNode(null, e); else e.bounce(x); }
  // the blast never hurts the player (PRD: safe for the player); monsters are left to combat
  events.emit('blast', { x, y, r: R });
}

// --- system ----------------------------------------------------------------------------------------
const mining = {
  id: 'mining',
  init() {
    registerAction({
      id: 'mine', priority: 50,
      test: (player, aim) => findNode(player, aim),
      anim: 'mine', tool: 'pickaxe',
      stamina: (player, node) => swingCost(node),
      speed: () => swingSpeed(),
      impact: (player, node) => hitNode(player, node),
    });
    // Blast charge (selected in the hotbar): place in front, shatters nearby rocks after a short fuse.
    registerAction({
      id: 'blast', priority: 60, anim: 'interact', tool: null, stamina: 0,
      test(player, aim) {
        const sel = G.inventory?.selected?.(); if (!sel || sel.id !== 'blast_charge' || blastCd > 0) return null;
        const z = G.zone; if (!z) return null;
        let near = false; for (const e of z.entities) if (e.kind === 'node' && e.alive && Math.hypot(e.x - aim.x, e.y - aim.y) < 48) { near = true; break; }
        if (!near) return null;
        const tx = Math.floor(aim.x / TILE), ty = Math.floor(aim.y / TILE); if (z.solidTile(tx, ty)) return null;
        return { x: aim.x, y: aim.y + 4 };
      },
      impact(player, tgt) {
        if (!G.inventory.remove('blast_charge', 1, { reason: 'use' })) return;
        blastCd = 0.8; G.audio?.sfx('ui_click'); G.zone.add(new BlastFx(tgt.x, tgt.y, 1.4, blast));
      },
    });
    registerSpawner((zone) => spawnZone(zone), 10);
    installInteractions(mining);
    events.on('zone:enter', onZoneEnter);
    events.on('zone:leave', saveDrops);
    events.on('save:prepare', saveDrops);
    events.on('upgrade:done', ({ key }) => { if (key === 'lantern' || key === 'pickaxe') updateLantern(); });
    events.on('time:hour', () => updateLantern());
    events.on('food:eaten', () => updateLantern());
    events.on('day:start', () => {
      // prune stale floor records so the save stays small
      const s = S(); if (!s?.nodes) return; const d = day();
      for (const k in s.nodes) if (k.startsWith('mine:') && s.nodes[k]?.d !== d) delete s.nodes[k];
      const ch = mstate().chests; for (const k in ch) if (k.startsWith('cache:') && ch[k].d !== d && ch[k].empty) delete ch[k];
    });
  },
  start(state) {
    state.nodes ??= {}; state.zones ??= {}; state.zones.mines ??= {}; state.econ ??= {}; state.econ.pity ??= 0;
    state.mining ??= {}; mstate();
    tooHardCd = 0; slowmo = 0; arrive = null;
  },
  update(dt) {
    flushPopups(dt);
    if (tooHardCd > 0) tooHardCd -= dt;
    if (blastCd > 0) blastCd -= dt;
    if (slowmo > 0) { slowmo -= dt; G.hitstop = Math.max(G.hitstop | 0, 1); }   // every other frame frozen = half speed
    // meteor streaks across the night sky during a Meteor Shower (surface only, medium/high graphics)
    const z = G.zone;
    if (z && !z.dark && (G.settings?.graphics || 'medium') !== 'low' && !parseMine(z.id)) {
      meteorT -= dt;
      if (meteorT <= 0) {
        meteorT = 1.5 + Math.random() * 3;
        if (G.systems.mineEvents?.active?.('meteor_shower') && (G.systems.time?.isNight?.() || (S()?.world?.min || 0) >= 1140)) {
          const cam = G.camera; const x = cam.ox + Math.random() * cam.w, y = cam.oy + Math.random() * cam.h * 0.4;
          z.add(new MeteorFx(x, y, -60 - Math.random() * 40, 70 + Math.random() * 30, 0.7));
        }
      }
    }
    lightT -= dt; if (lightT <= 0) { lightT = 2; updateLantern(); }
  },
  // API
  current, enterMine, descend, ascend, toSurface, liftTo, liftFloors, hitNode, spawnNode, openChest, dig,
  cartDestinations, cartTravel, level: miningLevel,
  xpInfo() { const xp = mstate().xp, lv = miningLevel(); return { level: lv, xp, cur: D.xpForLevel(lv), next: lv >= MINING.maxLevel ? null : D.xpForLevel(lv + 1) }; },
  deepest: zid => S() ? minesRec(zid).deepest || 0 : 0,
  pickaxe: () => ({ ...pick(), level: lvl('pickaxe') }),
  // QA helper: hit the node nearest to the player (or a given node) as if swinging the pickaxe.
  mineNearest(r = 64) { const p = G.player; const n = G.zone?.nearest(p.x, p.y, r, e => e.kind === 'node'); return n ? hitNode(p, n) : false; },
  nodes: () => (G.zone?.entities || []).filter(e => e.kind === 'node' && e.alive),
};
export default mining;
