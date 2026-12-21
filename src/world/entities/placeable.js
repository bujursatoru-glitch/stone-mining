// Placeables (owner: SYS life): items with ITEMS[id].place (sprinklers, chests, lamps, paths,
// statues, automation machines) placed on a tile as props and persisted in state.placed as
// {id, zone, tx, ty}. Also the translucent placement ghost drawn while such an item is selected.
import { G } from '../../G.js';
import { atlas } from '../../render/atlas.js';
import { PROPS } from '../../data/props.js';
import { ITEMS } from '../../data/items.js';
import { FARMING } from '../../data/crops.js';

const tmp = [];
export const placeType = id => ITEMS[id]?.place || null;
export const zoneKeyOf = z => (z && (z.saveZone || z.id)) || '';
export const canPlaceInZone = z => !!z && FARMING.placeZones.includes(zoneKeyOf(z));

export function placedList() {
  const s = G.state; if (!Array.isArray(s.placed)) s.placed = [];
  return s.placed;
}
export function placedAt(zoneKey, tx, ty) {
  for (const p of placedList()) if (p && p.zone === zoneKey && p.tx === tx && p.ty === ty) return p;
  return null;
}
// Is the tile free for a new placeable? (no solid terrain, prop box, crop, warp or door front)
export function tileFree(zone, tx, ty, { allowSoil = false } = {}) {
  if (!zone || zone.solidTile(tx, ty)) return false;
  const d = zone.tDef(tx, ty); if (d.liquid || d.step === 'water') return false;
  const x = tx * 16, y = ty * 16;
  tmp.length = 0; zone.queryStatic(x - 16, y - 16, 48, 48, tmp);
  for (const p of tmp) {
    const b = p.box;
    if (b && x + 1 < b.x + b.w && x + 15 > b.x && y + 1 < b.y + b.h && y + 15 > b.y) return false;
    if (p.tx === tx && p.ty === ty && !p.def.decal) return false;
    if (p.def.decal && p.tx === tx && p.ty === ty && p.def.interact) return false;
    const ir = p.def.interactRect;
    if (ir && p.def.interact && (p.def.interact === 'door' || p.def.interact === 'npc_home' || p.def.foot?.[2] > 30)) {
      // keep a tile clear in front of building doors
      const rx = p.x + ir[0], ry = p.y + ir[1];
      if (x < rx + ir[2] && x + 16 > rx && y < ry + ir[3] + 16 && y + 16 > ry) return false;
    }
  }
  for (const w of zone.warps || []) if (tx >= w.x - 1 && tx <= w.x + w.w && ty >= w.y - 1 && ty <= w.y + w.h) return false;
  if (!allowSoil) {
    const rec = G.state?.farm?.tiles?.[zoneKeyOf(zone) + ':' + tx + ',' + ty];
    if (rec) return false;
  }
  for (const e of zone.entities) if (e.alive && e.kind === 'crop' && e.tx === tx && e.ty === ty) return false;
  return true;
}
// Add the prop for a placed record to a zone (spawn or fresh placement).
export function spawnPlaced(zone, rec) {
  const def = PROPS[rec.id]; if (!def) return null;
  const opts = { placed: true, id: rec.id === 'chest' ? 'placed:' + rec.zone + ':' + rec.tx + ',' + rec.ty : undefined, storage: rec.id === 'chest' ? true : undefined, v: rec.v };
  const p = zone.addProp(rec.id, rec.tx, rec.ty, opts);
  if (p && def.decal) zone.dirty.add(rec.ty * zone.w + rec.tx);
  return p;
}
export function removePlacedProp(zone, prop) {
  zone.removeProp(prop);
  if (prop.def.decal) zone.dirty.add(prop.ty * zone.w + prop.tx);
}

// Ghost preview (afterEntities hook): the selected placeable at the aimed tile.
export function drawGhost(ctx) {
  const p = G.player, z = G.zone; if (!p || !z || G.mode !== 'play' || G.paused || p.state !== 'move') return;
  const sel = G.inventory?.selected?.(); const type = sel && placeType(sel.id); if (!type || !canPlaceInZone(z)) return;
  const def = PROPS[type]; if (!def) return;
  const aim = p.aim(); const tx = aim.tx, ty = aim.ty;
  const ok = tileFree(z, tx, ty);
  const x = tx * 16, y = ty * 16;
  const pulse = 0.5 + 0.5 * Math.sin((G.renderer?.time || 0) * 5);
  ctx.globalAlpha = 0.35 + 0.15 * pulse;
  ctx.fillStyle = ok ? '#8cf0a0' : '#ff7a7a';
  ctx.fillRect(x, y, 16, 1); ctx.fillRect(x, y + 15, 16, 1); ctx.fillRect(x, y + 1, 1, 14); ctx.fillRect(x + 15, y + 1, 1, 14);
  ctx.globalAlpha = 0.12; ctx.fillRect(x + 1, y + 1, 14, 14);
  ctx.globalAlpha = 1;
  const name = def.sprite + (def.variants > 1 ? ':0' : '') + (def.anim ? '.f0' : '');
  if (atlas.has(name)) atlas.draw(ctx, name, x + 8, y + 16, { alpha: ok ? 0.62 : 0.3 });
}
