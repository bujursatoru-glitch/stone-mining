// World manager: zone travel (load map/mine floor, art groups, spawners, camera,
// audio) with fade transitions and autosave on arrival.
import { G } from '../G.js';
import { Zone } from './zone.js';
import { atlas } from '../render/atlas.js';
import { events } from '../core/events.js';
import { log } from '../core/log.js';
import { TILE } from '../core/math.js';
import { ZONES } from '../data/zones.js';

const spawners = [];
// fn(zone, ctx) — systems add entities (NPCs, nodes, crops, monsters, pets) to a new zone.
export function registerSpawner(fn, order = 0) { spawners.push({ fn, order }); spawners.sort((a, b) => a.order - b.order); }
const mapCache = new Map();
let busy = false;

export async function loadDef(id) {
  if (id.startsWith('mine:')) {
    const [, zone, floor] = id.split(':');
    const { generateFloor } = await import('./mapgen/minefloor.js');
    return generateFloor(zone, +floor, G.state ? G.state.seed : 1);
  }
  if (id.startsWith('sampler:')) {
    const [, style, extra] = id.split(':');
    const { samplerDef } = await import('./sampler.js');
    return samplerDef(style, extra === 'common');
  }
  let mod = mapCache.get(id);
  if (!mod) { mod = (await import(`./maps/${id}.js`)).default; mapCache.set(id, mod); }
  return typeof mod === 'function' ? mod(G.state) : mod;
}
export const zoneMeta = id => ZONES[id.startsWith('mine:') ? id.split(':')[1] : (ZONES[id] ? id : (G.zone?.def?.parent || 'greenhaven'))];

// at: [tx, ty] | 'default' | spawn name | {x, y} (world px)
export async function travel(id, at = 'default', { fade = true, reason = 'zone' } = {}) {
  if (busy) return false; busy = true;
  const from = G.zone ? G.zone.id : null;
  try {
    if (fade && G.ui?.fade) await G.ui.fade(1, 220);
    events.emit('zone:leave', { from, to: id });
    const def = await loadDef(id);
    def.id = def.id || id;
    const style = def.style || def.id;
    G.ui?.loading?.(true);
    await atlas.ensure('props:common');
    await atlas.ensure('zone:' + style);
    // free the previous zone's art if we changed style (zone-based asset loading)
    if (G.zone && G.zone.style !== style) atlas.free('zone:' + G.zone.style);
    G.ui?.loading?.(false);
    const zone = new Zone(def);
    zone.saveZone = def.saveZone || id;
    const p = G.player;
    let pos = null;
    if (Array.isArray(at)) pos = { x: at[0] * TILE + 8, y: at[1] * TILE + 14 };
    else if (at && typeof at === 'object') pos = at;
    else { const s = (def.spawns || {})[at] || (def.spawns || {}).default || [Math.floor(def.w / 2), Math.floor(def.h / 2)]; pos = { x: s[0] * TILE + 8, y: s[1] * TILE + 14 }; }
    p.x = p.px = pos.x; p.y = p.py = pos.y; p.vx = p.vy = 0; p.state = 'move'; p.act = null; p.tool = null; p.scriptTarget = null;
    if (def.facing) p.dir = def.facing;
    G.zone = zone; zone.add(p);
    for (const s of spawners) { try { s.fn(zone, { from, reason }); } catch (e) { log.error('spawner', e); } }
    G.renderer.setZone(zone);
    G.camera.setBounds(zone.pw, zone.ph); G.camera.follow(p, true);
    G.lighting?.setZone?.(zone); G.weather?.setZone?.(zone); G.particles?.clear?.();
    const meta = zoneMeta(id);
    G.audio?.music?.(def.music || (id.startsWith('mine:') ? meta?.mine?.music : meta?.music) || 'village');
    G.audio?.ambience?.(def.ambience || meta?.ambience || null);
    const st = G.state; st.player.zone = zone.saveZone;
    const zid = id.startsWith('mine:') ? id.split(':')[1] : id;
    if (ZONES[zid] && !st.zones.visited.includes(zid)) st.zones.visited.push(zid);
    events.emit('zone:enter', { zone, from, id });
    if (fade && G.ui?.fade) G.ui.fade(0, 260);
    if (reason !== 'load') G.systems.save?.autosave?.('zone');
    return true;
  } catch (e) {
    log.error('travel to ' + id + ' failed', e);
    G.ui?.loading?.(false); if (fade && G.ui?.fade) G.ui.fade(0, 200);
    G.ui?.toast?.('⚠ ' + id);
    return false;
  } finally { busy = false; }
}
export const isTraveling = () => busy;

// Warp handling (called by Zone.checkWarps). Locked zones: push back + explain requirements.
export async function tryWarp(w) {
  const target = w.to; const zid = target.startsWith('mine:') ? target.split(':')[1] : target;
  const { zoneUnlocked, requirementList } = await import('../systems/unlock.js');
  if (ZONES[zid] && G.state && !zoneUnlocked(G.state, zid)) {
    const p = G.player; const { t, tr } = await import('../i18n/i18n.js'); const { moveBody } = await import('./collision.js');
    const reqs = requirementList(G.state, zid).filter(r => !r.done).map(r => t(r.key, r));
    G.ui?.toast?.(t('toast.locked_zone', { zone: tr(ZONES[zid].name) }) + (reqs.length ? ' — ' + reqs.join(', ') : ''), { kind: 'warn', icon: 'ui:lock' });
    G.audio?.sfx?.('ui_error');
    // step back out of the warp rect, opposite to the facing direction
    const back = { up: [0, 1], down: [0, -1], left: [1, 0], right: [-1, 0] }[p.dir] || [0, 0];
    if (G.zone) moveBody(G.zone, p, back[0] * 10, back[1] * 10); p.vx = p.vy = 0;
    return false;
  }
  return travel(target, w.at || 'default');
}
G.world = { travel, tryWarp, loadDef, isTraveling };
