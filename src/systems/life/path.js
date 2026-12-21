// Tile pathing for NPCs / animals / pets. Pure (works on a Uint8Array grid; buildWalkGrid reads a Zone).
//   grid[ty*w+tx] = 0 walkable, 1 blocked
// findPath uses A* with 8-way moves (no corner cutting) and returns tile waypoints after
// line-of-sight smoothing: [[tx,ty], ...] (excluding the start tile), or null.
const TILE = 16;

// Build the walkability grid of a zone: terrain solidity + static prop collision boxes tested
// against a small feet box centred on each tile.
export function buildWalkGrid(zone) {
  const w = zone.w, h = zone.h; const g = new Uint8Array(w * h);
  for (let ty = 0; ty < h; ty++) for (let tx = 0; tx < w; tx++) if (zone.solidTile(tx, ty)) g[ty * w + tx] = 1;
  for (const p of zone.props) {
    const b = p.box; if (!b) continue;
    const x0 = Math.max(0, Math.floor((b.x - 5) / TILE)), x1 = Math.min(w - 1, Math.floor((b.x + b.w + 5) / TILE));
    const y0 = Math.max(0, Math.floor(b.y / TILE)), y1 = Math.min(h - 1, Math.floor((b.y + b.h + 6) / TILE));
    for (let ty = y0; ty <= y1; ty++) for (let tx = x0; tx <= x1; tx++) {
      // feet box of a walker standing on the tile centre (x ± 5, y - 6 .. y) with y = tile bottom - 3
      const fx0 = tx * TILE + 3, fx1 = tx * TILE + 13, fy1 = ty * TILE + 13, fy0 = fy1 - 6;
      if (fx0 < b.x + b.w && fx1 > b.x && fy0 < b.y + b.h && fy1 > b.y) g[ty * w + tx] = 1;
    }
  }
  return g;
}
export const walkable = (g, w, h, tx, ty) => tx >= 0 && ty >= 0 && tx < w && ty < h && g[ty * w + tx] === 0;

// Nearest walkable tile to (tx, ty) within radius r (ring search). Returns [tx, ty] or null.
export function nearestWalkable(g, w, h, tx, ty, r = 8) {
  if (walkable(g, w, h, tx, ty)) return [tx, ty];
  for (let d = 1; d <= r; d++) {
    let best = null, bd = 1e9;
    for (let y = ty - d; y <= ty + d; y++) for (let x = tx - d; x <= tx + d; x++) {
      if (Math.max(Math.abs(x - tx), Math.abs(y - ty)) !== d || !walkable(g, w, h, x, y)) continue;
      const dd = (x - tx) ** 2 + (y - ty) ** 2; if (dd < bd) { bd = dd; best = [x, y]; }
    }
    if (best) return best;
  }
  return null;
}

// --- A* (scratch buffers reused between calls) ---
let cap = 0, gCost = null, fCost = null, came = null, state = null, heap = null;
function ensure(n) {
  if (n <= cap) return;
  cap = n; gCost = new Float32Array(n); fCost = new Float32Array(n); came = new Int32Array(n); state = new Uint8Array(n); heap = new Int32Array(n * 2);
}
const DX = [1, -1, 0, 0, 1, 1, -1, -1], DY = [0, 0, 1, -1, 1, -1, 1, -1];
export function findPath(g, w, h, sx, sy, gx, gy, maxIter = 20000) {
  if (!walkable(g, w, h, gx, gy)) return null;
  if (sx === gx && sy === gy) return [];
  const n = w * h; ensure(n); state.fill(0, 0, n);
  const start = sy * w + sx, goal = gy * w + gx;
  let hn = 0;
  const hfn = (x, y) => { const dx = Math.abs(x - gx), dy = Math.abs(y - gy); return (dx + dy) + (1.4142 - 2) * Math.min(dx, dy); };
  const push = i => { // binary heap on fCost
    let k = hn++; heap[k] = i;
    while (k > 0) { const p = (k - 1) >> 1; if (fCost[heap[p]] <= fCost[heap[k]]) break; const t = heap[p]; heap[p] = heap[k]; heap[k] = t; k = p; }
  };
  const pop = () => {
    const top = heap[0]; heap[0] = heap[--hn]; let k = 0;
    for (;;) { const l = k * 2 + 1, r = l + 1; let m = k; if (l < hn && fCost[heap[l]] < fCost[heap[m]]) m = l; if (r < hn && fCost[heap[r]] < fCost[heap[m]]) m = r; if (m === k) break; const t = heap[m]; heap[m] = heap[k]; heap[k] = t; k = m; }
    return top;
  };
  gCost[start] = 0; fCost[start] = hfn(sx, sy); came[start] = -1; state[start] = 1; push(start);
  let it = 0;
  while (hn > 0 && it++ < maxIter) {
    const cur = pop(); if (state[cur] === 2) continue; state[cur] = 2;
    if (cur === goal) break;
    const cx = cur % w, cy = (cur - cx) / w;
    for (let k = 0; k < 8; k++) {
      const x = cx + DX[k], y = cy + DY[k];
      if (!walkable(g, w, h, x, y)) continue;
      if (k >= 4 && (!walkable(g, w, h, cx + DX[k], cy) || !walkable(g, w, h, cx, cy + DY[k]))) continue;
      const ni = y * w + x; if (state[ni] === 2) continue;
      const ng = gCost[cur] + (k >= 4 ? 1.4142 : 1);
      if (state[ni] === 1 && ng >= gCost[ni]) continue;
      gCost[ni] = ng; fCost[ni] = ng + hfn(x, y); came[ni] = cur; state[ni] = 1; push(ni);
    }
  }
  if (state[goal] !== 2) return null;
  const rev = []; for (let i = goal; i !== start && i >= 0; i = came[i]) rev.push(i);
  const raw = rev.reverse().map(i => [i % w, (i / w) | 0]);
  return smooth(g, w, h, sx, sy, raw);
}
// Supercover line-of-sight between tile centres (walkable along the whole segment, with a margin).
export function lineClear(g, w, h, ax, ay, bx, by) {
  const steps = Math.max(Math.abs(bx - ax), Math.abs(by - ay)) * 4;
  for (let i = 1; i < steps; i++) {
    const t = i / steps, x = ax + (bx - ax) * t + 0.5, y = ay + (by - ay) * t + 0.5;
    for (const [ox, oy] of OFFS) if (!walkable(g, w, h, Math.floor(x + ox), Math.floor(y + oy))) return false;
  }
  return true;
}
const OFFS = [[0, 0], [0.3, 0.3], [-0.3, 0.3], [0.3, -0.3], [-0.3, -0.3]];
function smooth(g, w, h, sx, sy, pts) {
  if (pts.length < 2) return pts;
  const out = []; let ax = sx, ay = sy, i = 0;
  while (i < pts.length) {
    let j = pts.length - 1;
    while (j > i && !lineClear(g, w, h, ax, ay, pts[j][0], pts[j][1])) j--;
    out.push(pts[j]); ax = pts[j][0]; ay = pts[j][1]; i = j + 1;
  }
  return out;
}
