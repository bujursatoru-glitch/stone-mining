// AABB movement against solid tiles, static prop boxes and solid entities.
// Bodies use a feet box: x-w/2 .. x+w/2, y-h .. y  (anchor = feet centre).
import { TILE } from '../core/math.js';
const tmp = [];

export function boxOf(e, x = e.x, y = e.y) { const b = e.body; return { x: x - b.w / 2, y: y - b.h, w: b.w, h: b.h }; }

export function blocked(zone, x, y, w, h, self) {
  const tx0 = Math.floor(x / TILE), tx1 = Math.floor((x + w - 0.01) / TILE);
  const ty0 = Math.floor(y / TILE), ty1 = Math.floor((y + h - 0.01) / TILE);
  for (let ty = ty0; ty <= ty1; ty++) for (let tx = tx0; tx <= tx1; tx++) if (zone.solidTile(tx, ty)) return true;
  tmp.length = 0; zone.queryStatic(x, y, w, h, tmp);
  for (const p of tmp) { const b = p.box; if (b && x < b.x + b.w && x + w > b.x && y < b.y + b.h && y + h > b.y) return true; }
  for (const e of zone.entities) {
    if (!e.solid || e === self || !e.alive || !e.body) continue;
    const bx = e.x - e.body.w / 2, by = e.y - e.body.h;
    if (x < bx + e.body.w && x + w > bx && y < by + e.body.h && y + h > by) return true;
  }
  return false;
}

// Move entity by (dx, dy) with sliding and corner nudging. Returns {hitX, hitY}.
export function moveBody(zone, e, dx, dy) {
  const b = e.body; let hitX = false, hitY = false;
  const bx = () => e.x - b.w / 2, by = () => e.y - b.h;
  if (dx) {
    if (!blocked(zone, bx() + dx, by(), b.w, b.h, e)) e.x += dx;
    else {
      // corner slide: if a small vertical shift frees the path, nudge toward it
      let nudged = false;
      if (!dy) for (let n = 1; n <= 5 && !nudged; n++) for (const s of [-1, 1]) {
        if (!blocked(zone, bx() + dx, by() + s * n, b.w, b.h, e) && !blocked(zone, bx(), by() + s * Math.min(n, 1.2), b.w, b.h, e)) { e.y += s * Math.min(n, Math.abs(dx) + .2); nudged = true; break; }
      }
      if (!nudged) { const st = Math.sign(dx) * .25; let m = 0; while (Math.abs(m + st) <= Math.abs(dx) && !blocked(zone, bx() + st, by(), b.w, b.h, e)) { e.x += st; m += st; } hitX = true; }
    }
  }
  if (dy) {
    if (!blocked(zone, bx(), by() + dy, b.w, b.h, e)) e.y += dy;
    else {
      let nudged = false;
      if (!dx) for (let n = 1; n <= 5 && !nudged; n++) for (const s of [-1, 1]) {
        if (!blocked(zone, bx() + s * n, by() + dy, b.w, b.h, e) && !blocked(zone, bx() + s * Math.min(n, 1.2), by(), b.w, b.h, e)) { e.x += s * Math.min(n, Math.abs(dy) + .2); nudged = true; break; }
      }
      if (!nudged) { const st = Math.sign(dy) * .25; let m = 0; while (Math.abs(m + st) <= Math.abs(dy) && !blocked(zone, bx(), by() + st, b.w, b.h, e)) { e.y += st; m += st; } hitY = true; }
    }
  }
  return { hitX, hitY };
}
