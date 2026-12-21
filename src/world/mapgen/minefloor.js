// Mine floor generator: generateFloor(zone, floor, seed) -> map def ('mine:<zone>:<floor>').
// Deterministic per (seed, zone, floor). Hand-authored room templates (rooms.js) are placed,
// mirrored and joined by winding tunnels (spanning tree + extra loops = branches and shortcuts),
// edges are eroded for an organic cave look, then the floor is furnished per zone style.
// Guarantees (unit-tested over many seeds): the arrival point reaches the ladder down, the lift
// checkpoint and the boss arena over walkable terrain with solid props AND ore nodes treated as
// blocking; every placed node / monster / chest is reachable.
import { ZONES } from '../../data/zones.js';
import { BALANCE } from '../../data/balance.js';
import { PROPS } from '../../data/props.js';
import { rng, strSeed, hash2 } from '../../core/rng.js';
import { MapCanvas, walkGrid, bfs, footTiles, noise, SOLID_LOCAL, AVOID_LOCAL } from './mapkit.js';
import { ROOMS, ROOM_POOL, mirrored } from './rooms.js';

// Per-style dressing. Terrain names are the style's local names (docs/CONTRACTS.md §13).
export const MINE_STYLES = {
  greenhaven: { alt: 'dirt', alt2: null, pool: 'water', void: '#0d0b10', beams: true, pillar: 'mine_beam', lamp: 'lantern_post', torches: 1,
    glow: [], rocks: [['rock_small', 3], ['rock_big', 1]], decor: [['crate', 2], ['barrel', 2]], decals: [['pebbles', 1]], hazards: [], pools: .25, ambience: 'drips' },
  mosslight: { alt: 'moss', alt2: 'dirt', pool: 'water', void: '#08100c', beams: true, pillar: 'mine_beam', lamp: 'lantern_post', torches: .8,
    glow: [['mushroom_big', 1], ['mushroom_cluster', 2], ['glow_flower', 1]], rocks: [['boulder_moss', 2], ['rock_small', 2], ['rock_big', 1]],
    decor: [['fern', 3], ['log_moss', 1], ['crate', .5]], decals: [['pebbles', 1]], hazards: [], pools: .35, ambience: 'drips' },
  emberdeep: { alt: 'ash', alt2: 'rock', pool: 'lava', void: '#140806', beams: true, pillar: 'mine_scaffold', lamp: 'lantern_post', torches: .8,
    glow: [['crystal_red', 1], ['lava_rock', 1]], rocks: [['lava_rock', 2], ['rock_small', 2], ['rock_big', 1]],
    decor: [['ore_pile', 2], ['crate', 1], ['barrel', 1], ['gear_wheel', .4]], decals: [['pebbles', 1]], hazards: [['steam_vent', 1]], pools: .5, ambience: 'lava' },
  sunscar: { alt: 'hardpan', alt2: 'sand', pool: 'quicksand', void: '#130c08', beams: true, pillar: 'sandstone_pillar', lamp: 'lantern_post', torches: .9,
    glow: [], rocks: [['rock_small', 2], ['rock_big', 1], ['ruin_column', 1]], decor: [['crate', 1], ['barrel', .6]],
    decals: [['bones', 1], ['sand_ripple', 2], ['pebbles', 1]], hazards: [], pools: .35, ambience: 'wind' },
  frostglass: { alt: 'packed_snow', alt2: 'ice', pool: 'water', void: '#090d16', beams: true, pillar: 'ice_pillar', lamp: 'lantern_post', torches: .7,
    glow: [['ice_crystal', 1]], rocks: [['snow_rock', 2], ['rock_small', 1]], decor: [['crate', .5], ['ice_pillar', .5]],
    decals: [['snow_drift', 1], ['pebbles', .5]], hazards: [], pools: .3, ambience: 'wind' },
  verdant: { alt: 'moss', alt2: 'crystal_floor', pool: 'water', void: '#05100d', beams: false, pillar: 'giant_flower', lamp: 'biolum_mushroom', torches: .25,
    glow: [['crystal_green', 2], ['biolum_mushroom', 3], ['glow_tree', .4]], rocks: [['pod_plant', 2], ['rock_small', 1]],
    decor: [['vine_curtain', 1], ['pod_plant', 1]], decals: [['pebbles', .5]], hazards: [['spore_cloud', 1]], pools: .4, ambience: 'drips' },
  starfall: { alt: 'glassed', alt2: 'regolith', pool: 'starwater', void: '#07061a', beams: false, pillar: 'meteor_rock', lamp: 'star_crystal', torches: .2,
    glow: [['star_crystal', 2]], rocks: [['crater_rock', 2], ['meteor_rock', 1]], decor: [['floating_rock', 1]], decals: [['star_dust', 1]],
    hazards: [['gravity_well', 1]], pools: .35, ambience: 'hum' },
  veinbelow: { alt: 'tiles', alt2: 'rubble', pool: 'abyss', void: '#0a0410', beams: false, pillar: 'ancient_pillar', lamp: 'brazier', torches: 0,
    glow: [['vein_crystal', 2]], rocks: [['broken_column', 2], ['rock_small', 1]], decor: [['ancient_pillar', .6]], decals: [['rune_floor', 1]],
    hazards: [], pools: .45, ambience: 'pulse' },
};
const ok = t => !!PROPS[t];
const clean = list => list.filter(e => ok(e[0]) && e[1] > 0);

export function mineKey(st) {
  return { '#': 'wall', '.': 'floor', ',': st.alt || 'floor', ';': st.alt2 || st.alt || 'floor', '~': st.pool || 'floor' };
}
// Ore table rows valid for this floor: [itemId, weight]
export function oreTable(zone, floor) {
  return (ZONES[zone]?.ores || []).filter(o => floor >= o[2] && floor <= o[3]).map(o => [o[0], o[1]]);
}
export function monsterTable(zone, floor) {
  return (ZONES[zone]?.monsters || []).filter(o => floor >= o[1] && floor <= o[2]).map(o => [o[0], 1 + Math.min(4, (floor - o[1]) * .35)]);
}

export function generateFloor(zone, floor, seed = 1) {
  if (!ZONES[zone] || !ZONES[zone].mine) zone = 'greenhaven';
  const Z = ZONES[zone]; const floors = Z.mine.floors;
  floor = Math.max(1, Math.min(floors, floor | 0 || 1));
  let def = null;
  for (let attempt = 0; attempt < 8; attempt++) {
    def = build(zone, Z, floor, seed >>> 0, attempt);
    if (checkFloor(def).ok) return def;
  }
  return def;
}

function build(zone, Z, floor, seed, attempt) {
  const R = rng(strSeed(`${zone}:${floor}:${seed}:${attempt}`));
  const sname = Z.mine.style || Z.style || zone;
  const st = MINE_STYLES[sname] || MINE_STYLES.greenhaven;
  const floors = Z.mine.floors, last = floor >= floors;
  const boss = Z.mine.boss && Z.mine.boss.floor === floor ? Z.mine.boss : null;
  const liftHere = floor % BALANCE.liftEvery === 0 || last;
  const depth = floor / floors;
  const W = 46 + Math.min(18, floor) + (boss ? 8 : 0), H = 36 + Math.min(10, floor >> 1) + (boss ? 6 : 0);
  const m = new MapCanvas(W, H, '#');
  const poolSolid = SOLID_LOCAL.has(st.pool), poolAvoid = AVOID_LOCAL.has(st.pool);

  // ---------------- rooms ----------------
  const rooms = [];
  const fits = (x, y, w, h) => {
    if (x < 3 || y < 3 || x + w > W - 3 || y + h > H - 3) return false;
    for (const o of rooms) if (x < o.x + o.w + 3 && x + w + 3 > o.x && y < o.y + o.h + 3 && y + h + 3 > o.y) return false;
    return true;
  };
  const place = (tpl, pref) => {
    for (let k = 0; k < 400; k++) {
      const t = mirrored(tpl, R.chance(.5), tpl.id === 'arena' || tpl.id === 'treasure' ? false : R.chance(.5));
      const x = pref ? Math.round(pref.x - t.w / 2) + R.int(-pref.j, pref.j) : R.int(3, W - 3 - t.w);
      const y = pref ? Math.round(pref.y - t.h / 2) + R.int(-pref.jy, pref.jy) : R.int(3, H - 3 - t.h);
      if (!fits(x, y, t.w, t.h)) continue;
      const room = { id: tpl.id, t, x, y, w: t.w, h: t.h, ax: x + (t.w >> 1), ay: y + (t.h >> 1) };
      t.rows.forEach((row, j) => { const i = row.indexOf('x'); if (i >= 0) { room.ax = x + i; room.ay = y + j; } });
      rooms.push(room); return room;
    }
    return null;
  };
  let start, arena = null;
  if (boss) {
    arena = place(ROOMS.arena, { x: W / 2, y: 3 + ROOMS.arena.h / 2, j: 3, jy: 1 });
    start = place(ROOMS.start, { x: W / 2, y: H - 7, j: 10, jy: 2 });
  } else {
    const corner = R.int(0, 3);
    start = place(ROOMS.start, { x: corner & 1 ? W - 10 : 10, y: corner & 2 ? H - 9 : 9, j: 4, jy: 3 });
  }
  if (!start) start = place(ROOMS.start, null);
  const want = Math.min(10, 5 + Math.floor(floor / 3)) - (boss ? 2 : 0);
  const total = ROOM_POOL.reduce((s, r) => s + r.weight, 0);
  for (let i = 0; i < want * 3 && rooms.length < want + 1 + (arena ? 1 : 0); i++) {
    let pick = R.next() * total, tpl = ROOM_POOL[0];
    for (const r of ROOM_POOL) { pick -= r.weight; if (pick <= 0) { tpl = r; break; } }
    if (tpl.id === 'lake' || tpl.id === 'chasm') { if (!st.pool) continue; }
    place(tpl, null);
  }
  if (R.chance(.35 + depth * .2)) place(ROOMS.treasure, null);
  // stamp templates
  const feats = [];
  for (const r of rooms) r.t.rows.forEach((row, j) => {
    for (let i = 0; i < row.length; i++) {
      const c = row[i], x = r.x + i, y = r.y + j;
      if (c === ' ' || c === '#') continue;
      if (c === ',' || c === '~') { m.set(x, y, c === '~' && !st.pool ? '.' : c); continue; }
      m.set(x, y, '.');
      if (c !== '.' && c !== 'x') feats.push({ c, x, y, room: r });
    }
  });

  // ---------------- tunnels (MST + loops) ----------------
  const edges = []; const inTree = [rooms[0]]; const rest = rooms.slice(1);
  const d2 = (a, b) => (a.ax - b.ax) ** 2 + (a.ay - b.ay) ** 2;
  while (rest.length) {
    let best = null;
    for (const a of inTree) for (const b of rest) { const d = d2(a, b); if (!best || d < best.d) best = { a, b, d }; }
    edges.push([best.a, best.b]); inTree.push(best.b); rest.splice(rest.indexOf(best.b), 1);
  }
  const extra = 1 + (floor % 2) + (rooms.length > 7 ? 1 : 0);
  for (let k = 0; k < extra * 6 && edges.length < rooms.length - 1 + extra; k++) {
    const a = R.pick(rooms), b = R.pick(rooms);
    if (a === b || edges.some(e => (e[0] === a && e[1] === b) || (e[0] === b && e[1] === a))) continue;
    if (d2(a, b) > 30 * 30) continue;
    edges.push([a, b]);
  }
  for (const [a, b] of edges) {
    const mid = R.chance(.5) ? [b.ax + R.int(-2, 2), a.ay + R.int(-1, 1)] : [a.ax + R.int(-1, 1), b.ay + R.int(-2, 2)];
    const width = R.pick([2, 2, 2.4, 2.6, 1.8]);
    m.path([[a.ax, a.ay], mid, [b.ax, b.ay]], width, '.', { seed: R.int(1, 1e6), rough: .35, wobble: .9, only: '#~' });
  }
  // organic erosion of tunnel / room edges, then remove 1-tile slivers
  const eros = [];
  for (let y = 3; y < H - 3; y++) for (let x = 3; x < W - 3; x++) {
    if (m.get(x, y) !== '#') continue;
    const nb = (m.get(x + 1, y) !== '#') + (m.get(x - 1, y) !== '#') + (m.get(x, y + 1) !== '#') + (m.get(x, y - 1) !== '#');
    if (nb && hash2(x, y, seed + attempt) < .14 + nb * .06) eros.push(x, y);
  }
  for (let i = 0; i < eros.length; i += 2) m.set(eros[i], eros[i + 1], '.');
  m.tidy('#', '.', 2);
  m.frame('#', 2, 2);
  // alt-floor patches (style texture variety)
  const ns = R.int(1, 1e6);
  m.each((x, y, c) => {
    if (c !== '.') return null;
    if (st.alt && noise(x, y, ns, 5) > .62) return ',';
    if (st.alt2 && noise(x, y, ns + 9, 4) > .69) return ';';
    return null;
  });
  // extra hazard pools in larger rooms
  if (st.pool) for (const r of rooms) {
    if (r === start || r === arena || r.id === 'treasure' || r.w * r.h < 80 || !R.chance(st.pools * (.6 + depth))) continue;
    const cx = r.x + R.int(2, r.w - 3), cy = r.y + R.int(2, r.h - 3);
    m.blob(cx, cy, R.float(1.2, 2.4), R.float(1, 1.8), '~', { seed: R.int(1, 1e6), rough: .4, only: '.,;' });
  }
  // keep the arrival room and the arena floor clear of pools
  for (const r of [start, arena]) if (r) for (let y = r.y; y < r.y + r.h; y++) for (let x = r.x; x < r.x + r.w; x++) if (m.get(x, y) === '~') m.set(x, y, '.');

  // ---------------- connectivity ----------------
  const blockedT = c => c === '#' || (c === '~' && (poolSolid || poolAvoid));
  const terrainGrid = () => { const g = new Uint8Array(W * H); for (let i = 0; i < W * H; i++) g[i] = blockedT(m.g[i]) ? 1 : 0; return g; };
  const ax = start.ax, ay = start.ay;
  // join every sealed pocket to the main cave with a short passage (hidden pockets behind pillars / pools)
  for (let guard = 0; guard < 60; guard++) {
    const g = terrainGrid(), dist = bfs(g, W, H, ax, ay);
    let u = -1; for (let i = 0; i < W * H; i++) if (!g[i] && dist[i] < 0) { u = i; break; }
    if (u < 0) break;
    const reg = bfs(new Uint8Array(W * H), W, H, u % W, (u / W) | 0);   // open-field distances from the pocket
    let best = -1, bd = 1e9; for (let i = 0; i < W * H; i++) if (dist[i] >= 0 && reg[i] >= 0 && reg[i] < bd) { bd = reg[i]; best = i; }
    if (best < 0) break;
    // walk downhill on reg from best to u, opening tiles
    let i = best;
    for (let s = 0; s < 400 && i !== u; s++) {
      const x = i % W, y = (i / W) | 0;
      if (blockedT(m.g[i])) m.g[i] = '.';
      let nx = i; for (const j of [i - 1, i + 1, i - W, i + W]) { if (j < 0 || j >= W * H) continue; if (reg[j] >= 0 && reg[j] < reg[nx]) nx = j; }
      if (nx === i) break; i = nx;
      if (x < 2 || y < 2 || x >= W - 2 || y >= H - 2) break;
    }
    if (blockedT(m.g[u])) m.g[u] = '.';
  }

  // ---------------- exits ----------------
  let g = terrainGrid(); let dist = bfs(g, W, H, ax, ay);
  let exitRoom = arena;
  if (!exitRoom) { let bd = -1; for (const r of rooms) { if (r === start) continue; const d = dist[r.ay * W + r.ax]; if (d > bd) { bd = d; exitRoom = r; } } }
  if (!exitRoom) exitRoom = start;
  const floorAt = (x, y) => { const c = m.get(x, y); return c === '.' || c === ',' || c === ';'; };
  const open3 = (x, y) => floorAt(x - 1, y) && floorAt(x, y) && floorAt(x + 1, y) && floorAt(x, y + 1) && floorAt(x - 1, y + 1) && floorAt(x + 1, y + 1);
  const nearOpen = (x0, y0, avoid, minR = 0) => {
    for (let r = minR; r < 9; r++) for (let j = -r; j <= r; j++) for (let i = -r; i <= r; i++) {
      if (Math.max(Math.abs(i), Math.abs(j)) !== r) continue;
      const x = x0 + i, y = y0 + j; if (!open3(x, y) || dist[y * W + x] < 0) continue;
      if (avoid && avoid.some(a => Math.abs(a[0] - x) < 3 && Math.abs(a[1] - y) < 3)) continue;
      return [x, y];
    }
    return null;
  };
  // the arrival spot needs open floor around it
  for (let j = -1; j <= 2; j++) for (let i = -1; i <= 1; i++) if (!floorAt(ax + i, ay + j)) m.set(ax + i, ay + j, '.');
  g = terrainGrid(); dist = bfs(g, W, H, ax, ay);
  const ladderDown = last ? null : (nearOpen(exitRoom.ax, exitRoom.ay, null) || nearOpen(ax, ay, null, 4));
  let lift = null;
  if (liftHere) {
    const avoid = [[ax, ay]]; if (ladderDown) avoid.push(ladderDown);
    lift = boss ? nearOpen(ax + 3, ay, avoid, 0) : nearOpen(exitRoom.ax + 3, exitRoom.ay, avoid, 0);
    if (!lift) lift = nearOpen(ax, ay, avoid, 3);
  }
  const bossAt = boss ? [arena.ax, arena.ay] : null;

  // reserve the critical paths (+1 tile margin) so nothing solid is placed on them
  const reserved = new Uint8Array(W * H);
  const res = (x, y, r = 1) => { for (let j = -r; j <= r; j++) for (let i = -r; i <= r; i++) { const X = x + i, Y = y + j; if (X >= 0 && Y >= 0 && X < W && Y < H) reserved[Y * W + X] = 1; } };
  const tracePath = (tx, ty) => {
    let i = ty * W + tx; if (dist[i] < 0) return;
    for (let s = 0; s < W * H && dist[i] > 0; s++) {
      const x = i % W, y = (i / W) | 0; res(x, y, 1);
      let nx = i; for (const j of [i - 1, i + 1, i - W, i + W]) if (j >= 0 && j < W * H && dist[j] >= 0 && dist[j] < dist[nx]) nx = j;
      if (nx === i) break; i = nx;
    }
  };
  res(ax, ay, 2);
  const targets = [];
  if (ladderDown) targets.push([ladderDown[0], ladderDown[1] + 1]);
  if (lift) targets.push([lift[0], lift[1] + 1]);
  if (bossAt) targets.push(bossAt);
  for (const t of targets) { tracePath(t[0], t[1]); res(t[0], t[1] - (t === bossAt ? 0 : 1), t === bossAt ? 3 : 2); }

  // ---------------- props ----------------
  const props = []; const occ = new Uint8Array(W * H);
  const canFoot = (type, x, y, o) => {
    const f = footTiles(type, x, y, o); if (!f) return !occ[y * W + x];
    for (let j = f.y0; j <= f.y1; j++) for (let i = f.x0; i <= f.x1; i++) { if (i < 0 || j < 0 || i >= W || j >= H) return false; const k = j * W + i; if (reserved[k] || occ[k] || !floorAt(i, j)) return false; }
    return true;
  };
  const put = (type, x, y, o) => {
    if (!ok(type)) return false;
    const e = o ? [type, x, y, o] : [type, x, y]; props.push(e);
    const f = footTiles(type, x, y, o); if (f) { for (let j = f.y0; j <= f.y1; j++) for (let i = f.x0; i <= f.x1; i++) if (i >= 0 && j >= 0 && i < W && j < H) occ[j * W + i] = 1; } else occ[y * W + x] = 1;
    return true;
  };
  const putSolid = (type, x, y, o) => canFoot(type, x, y, o) && put(type, x, y, o);
  const pickAny = list => { const l = list.filter(e => e[1] > 0); if (!l.length) return null; let t = R.next() * l.reduce((s, e) => s + e[1], 0); for (const e of l) { t -= e[1]; if (t <= 0) return e[0]; } return l[l.length - 1][0]; };
  const pickW = list => { const l = clean(list); if (!l.length) return null; let t = R.next() * l.reduce((s, e) => s + e[1], 0); for (const e of l) { t -= e[1]; if (t <= 0) return e[0]; } return l[l.length - 1][0]; };
  const isSolidProp = t => { const d = PROPS[t]; return !!(d && d.foot && d.solid !== false); };
  const decorAt = (t, x, y, o) => t && (isSolidProp(t) ? putSolid(t, x, y, o) : (!reserved[y * W + x] || PROPS[t]?.decal) && !occ[y * W + x] && floorAt(x, y) && put(t, x, y, o));

  // exits
  const zoneId = zone;
  put('ladder_up', ax, ay, floor === 1 ? { to: zoneId, at: 'mine', zone: zoneId, floor: 0 } : { to: `mine:${zoneId}:${floor - 1}`, at: 'ladder', zone: zoneId, floor: floor - 1 });
  if (ladderDown) put('ladder_down', ladderDown[0], ladderDown[1], { to: `mine:${zoneId}:${floor + 1}`, at: 'default', zone: zoneId, floor: floor + 1 });
  if (lift) put('lift', lift[0], lift[1], { zone: zoneId, floor, checkpoint: true });
  // arrival camp: a lamp and a few supplies
  const lampT = ok(st.lamp) ? st.lamp : 'lantern_post';
  const lampSpot = [[ax - 3, ay - 1], [ax + 3, ay - 1], [ax - 3, ay + 1], [ax + 3, ay + 1]].find(([x, y]) => floorAt(x, y) && !occ[y * W + x]);
  if (lampSpot) { const k = lampSpot[1] * W + lampSpot[0]; const was = reserved[k]; reserved[k] = 0; if (!putSolid(lampT, lampSpot[0], lampSpot[1])) reserved[k] = was; }
  // template features
  const chestLoot = () => {
    const tab = oreTable(zone, floor).filter(o => o[0] !== 'stone' && o[0] !== 'coal');
    const out = []; const pool = tab.map(o => [o[0], 1 / Math.sqrt(o[1])]);
    for (let k = 0; k < 2 && pool.length; k++) { const id = pickAny(pool.filter(p => !out.some(o => o[0] === p[0]))) || pool[0][0]; const w = tab.find(o => o[0] === id)[1]; out.push([id, w < 3 ? 1 : R.int(2, 4)]); }
    return out;
  };
  let chests = 0; const nodeSpots = [];
  for (const f of feats) {
    const { c, x, y } = f; if (!floorAt(x, y)) continue;
    if (c === 'o' || c === 'O') { nodeSpots.push([x, y, c === 'O']); continue; }
    if (reserved[y * W + x] && c !== 'h' && c !== 'C') continue;
    if (c === 'b') decorAt(st.beams ? 'mine_beam' : st.pillar, x, y);
    else if (c === 'P') decorAt(st.pillar, x, y);
    else if (c === 'L') decorAt(lampT, x, y);
    else if (c === 'c') decorAt(pickW(st.glow.length ? st.glow : st.rocks), x, y);
    else if (c === 'r') decorAt(pickW(st.rocks), x, y);
    else if (c === 'h') { if (!occ[y * W + x]) put('rail_h', x, y); }
    else if (c === 'm') decorAt('minecart', x, y);
    else if (c === 'C') { const k = y * W + x; reserved[k] = 0; if (putSolid('chest', x, y, { id: `mine_${zone}_${floor}_${chests}`, loot: chestLoot() })) chests++; }
  }
  // wall torches on north wall faces (fewer and further apart the deeper you go: lantern matters)
  if (st.torches > 0) {
    const cand = [];
    for (let y = 2; y < H - 2; y++) for (let x = 2; x < W - 2; x++) if (m.get(x, y) === '#' && floorAt(x, y + 1) && m.get(x, y - 1) === '#' && m.get(x - 1, y) === '#' && m.get(x + 1, y) === '#' && dist[(y + 1) * W + x] >= 0) cand.push([x, y]);
    R.shuffle(cand);
    const spacing = 5 + Math.round(depth * 5), want = Math.round(cand.length / 6 * st.torches * (1.1 - depth * .55));
    const placed = [];
    // always light the arrival and the exits
    for (const t of [[ax, ay], ladderDown, lift].filter(Boolean)) { let best = null, bd = 1e9; for (const c of cand) { const d = (c[0] - t[0]) ** 2 + (c[1] - t[1]) ** 2; if (d < bd && d < 50) { bd = d; best = c; } } if (best && !placed.includes(best)) { placed.push(best); put('torch_wall', best[0], best[1]); } }
    for (const c of cand) { if (placed.length >= want + 3) break; if (placed.some(p => (p[0] - c[0]) ** 2 + (p[1] - c[1]) ** 2 < spacing * spacing)) continue; placed.push(c); put('torch_wall', c[0], c[1]); }
  }
  // support beams along tunnel walls (mining zones)
  const floorList = []; for (let y = 2; y < H - 2; y++) for (let x = 2; x < W - 2; x++) if (floorAt(x, y) && dist[y * W + x] >= 0) floorList.push([x, y]);
  R.shuffle(floorList);
  const wallN = (x, y) => m.get(x, y - 1) === '#';
  const wallCount = (x, y) => (m.get(x + 1, y) === '#') + (m.get(x - 1, y) === '#') + (m.get(x, y + 1) === '#') + (m.get(x, y - 1) === '#');
  const spaced = (list, x, y, d) => list.every(p => (p[0] - x) ** 2 + (p[1] - y) ** 2 >= d * d);
  if (st.beams) { const bl = []; for (const [x, y] of floorList) { if (bl.length > 6 + floor / 2) break; if (wallN(x, y) && wallCount(x, y) === 1 && spaced(bl, x, y, 6) && putSolid('mine_beam', x, y)) bl.push([x, y]); } }
  // glow decor (crystals / mushrooms): light sources, more of them deeper in glowing zones
  const nGlow = st.glow.length ? Math.round(6 + floorList.length / 90 + depth * 6) : 0;
  { const gl = []; for (const [x, y] of floorList) { if (gl.length >= nGlow) break; if (wallCount(x, y) >= 1 && spaced(gl, x, y, 4) && decorAt(pickW(st.glow), x, y, R.chance(.5) ? { flip: true } : undefined)) gl.push([x, y]); } }
  // rocks / zone decor / decals
  { const rl = []; const n = Math.round(floorList.length / 45); for (const [x, y] of floorList) { if (rl.length >= n) break; if (wallCount(x, y) >= 1 && spaced(rl, x, y, 3) && decorAt(pickW(st.rocks), x, y)) rl.push([x, y]); } }
  { const dl = []; const n = Math.round(floorList.length / 70); for (const [x, y] of floorList) { if (dl.length >= n) break; if (spaced(dl, x, y, 5) && decorAt(pickW(st.decor), x, y)) dl.push([x, y]); } }
  { const dl = []; const n = Math.round(floorList.length / 30); for (const [x, y] of floorList) { if (dl.length >= n) break; if (spaced(dl, x, y, 2) && !reserved[y * W + x] && decorAt(pickW(st.decals), x, y, { v: R.int(0, 2) })) dl.push([x, y]); } }
  // hazard props (off the critical path; more of them deeper)
  if (st.hazards.length) { const hl = []; const n = Math.round(1 + depth * 4); for (const [x, y] of floorList) { if (hl.length >= n) break; if (!reserved[y * W + x] && !occ[y * W + x] && spaced(hl, x, y, 6) && (x - ax) ** 2 + (y - ay) ** 2 > 64 && put(pickW(st.hazards), x, y)) hl.push([x, y]); } }

  // ---------------- ore nodes ----------------
  // rebuild the blocked grid with props so we never seal anything off
  const blockGrid = () => { const gg = terrainGrid(); for (const p of props) { const f = footTiles(p[0], p[1], p[2], p[3]); if (f) for (let j = f.y0; j <= f.y1; j++) for (let i = f.x0; i <= f.x1; i++) if (i >= 0 && j >= 0 && i < W && j < H) gg[j * W + i] = 1; } return gg; };
  const table = oreTable(zone, floor); const rich = table.filter(o => o[0] !== 'stone' && o[0] !== 'coal');
  const nodes = []; const nodeAt = new Uint8Array(W * H);
  const choke = (x, y) => (m.get(x - 1, y) === '#' && m.get(x + 1, y) === '#') || (m.get(x, y - 1) === '#' && m.get(x, y + 1) === '#');
  const canNode = (x, y) => { const k = y * W + x; return floorAt(x, y) && !reserved[k] && !occ[k] && !nodeAt[k] && !choke(x, y) && dist[k] >= 0; };
  const addNode = (x, y, isRich) => { const id = pickAny(isRich && rich.length ? rich : table); if (!id) return; nodes.push([id, x, y]); nodeAt[y * W + x] = 1; };
  for (const [x, y, isRich] of nodeSpots) if (canNode(x, y)) addNode(x, y, isRich);
  const target = Math.min(48, Math.round(14 + floor * .6 + rooms.length * 1.6 + floorList.length / 60));
  for (const [x, y] of floorList) {               // veins hug the walls, grown in small clusters
    if (nodes.length >= target) break;
    if (wallCount(x, y) < 1 || !canNode(x, y) || R.next() > .35) continue;
    addNode(x, y, R.chance(.08 + depth * .1));
    const n = R.int(0, 3);
    for (let k = 0; k < n; k++) { const nx = x + R.int(-1, 1), ny = y + R.int(-1, 1); if (canNode(nx, ny) && wallCount(nx, ny) >= 1) addNode(nx, ny, false); }
  }
  // Prune until connected: nodes and decorative solid props must never seal a floor region off.
  const keep = new Set(['ladder_up', 'ladder_down', 'lift', 'chest']);
  let full, fd;
  for (let pass = 0; pass < 12; pass++) {
    full = blockGrid(); for (const n of nodes) full[n[2] * W + n[1]] = 1;
    fd = bfs(full, W, H, ax, ay);
    const lost = new Set(); for (let i = 0; i < W * H; i++) if (!full[i] && fd[i] < 0) lost.add(i);
    const reach = i => fd[i] >= 0;
    let changed = false;
    for (let k = nodes.length - 1; k >= 0; k--) {
      const i = nodes[k][2] * W + nodes[k][1]; const nb = [i - 1, i + 1, i - W, i + W];
      if (nb.some(j => lost.has(j)) || !nb.some(reach)) { nodeAt[i] = 0; nodes.splice(k, 1); changed = true; }
    }
    if (lost.size) for (let k = props.length - 1; k >= 0; k--) {
      const p = props[k]; if (keep.has(p[0])) continue; const f = footTiles(p[0], p[1], p[2], p[3]); if (!f) continue;
      let touch = false; for (let j = f.y0 - 1; j <= f.y1 + 1 && !touch; j++) for (let i = f.x0 - 1; i <= f.x1 + 1; i++) if (lost.has(j * W + i)) { touch = true; break; }
      if (touch) { props.splice(k, 1); changed = true; }
    }
    if (!changed) break;
  }
  // chests must be openable
  for (let k = props.length - 1; k >= 0; k--) { const p = props[k]; if (p[0] !== 'chest') continue; const i = p[2] * W + p[1]; if (![i - 1, i + 1, i - W, i + W].some(j => fd[j] >= 0)) props.splice(k, 1); }

  // ---------------- monsters ----------------
  const monsters = []; const mt = monsterTable(zone, floor);
  if (mt.length) {
    const want = Math.min(14, Math.round((1.5 + floor * .55 + rooms.length * .35) * (boss ? .5 : 1)));
    const ml = [];
    for (const [x, y] of floorList) {
      if (ml.length >= want) break;
      const k = y * W + x; if (fd[k] < 10 || full[k] || nodeAt[k] || !spaced(ml, x, y, 5)) continue;
      if (arena && x >= arena.x && x < arena.x + arena.w && y >= arena.y && y < arena.y + arena.h) continue;
      if (x >= start.x - 2 && x < start.x + start.w + 2 && y >= start.y - 2 && y < start.y + start.h + 2) continue;
      ml.push([x, y]); monsters.push([pickAny(mt), x, y]);
    }
  }

  // ---------------- def ----------------
  const id = `mine:${zone}:${floor}`;
  const spawns = { default: [ax, ay + 1], arrival: [ax, ay + 1] };
  if (ladderDown) spawns.ladder = [ladderDown[0], ladderDown[1] + 1];
  if (lift) spawns.lift = [lift[0], lift[1] + 1];
  const def = {
    id, style: sname, parent: zone, zone, floor, floors, last, w: W, h: H, rows: m.rows(), key: mineKey(st), props, nodes, monsters,
    boss: boss ? Object.assign([boss.id, bossAt[0], bossAt[1]], { id: boss.id, tx: bossAt[0], ty: bossAt[1], x: bossAt[0] * 16 + 8, y: bossAt[1] * 16 + 14 }) : null,
    arena: arena ? { x: arena.x, y: arena.y, w: arena.w, h: arena.h } : null,
    ladderDown: ladderDown || null, lift: lift || null, spawns, warps: [],
    dark: true, weather: false, music: Z.mine.music || 'mine', ambience: st.ambience, voidColor: st.void,
    depth, monsterScale: 1 + (floor - 1) * .06, chests, seed,
  };
  return def;
}

// Validate traversability: arrival -> ladder down / lift / boss with terrain, solid props AND ore nodes blocking.
export function checkFloor(def) {
  const errors = [];
  const g = walkGrid(def, { nodes: true, strict: true });
  const [sx, sy] = def.spawns.default; const W = def.w, H = def.h;
  if (g[sy * W + sx]) errors.push('spawn blocked');
  const dist = bfs(g, W, H, sx, sy);
  const near = (x, y) => { for (const [i, j] of [[0, 0], [0, 1], [1, 0], [-1, 0], [0, -1]]) { const X = x + i, Y = y + j; if (X >= 0 && Y >= 0 && X < W && Y < H && dist[Y * W + X] >= 0) return true; } return false; };
  if (!def.last && !def.ladderDown) errors.push('no ladder down');
  if (def.ladderDown && !near(...def.ladderDown)) errors.push('ladder unreachable');
  if (def.lift && dist[(def.lift[1] + 1) * W + def.lift[0]] < 0) errors.push('lift unreachable');
  if (def.boss && !near(def.boss.tx, def.boss.ty)) errors.push('boss unreachable');
  if (def.last && !def.lift) errors.push('last floor without lift');
  for (const n of def.nodes) if (!near(n[1], n[2]) && ![[1, 0], [-1, 0], [0, 1], [0, -1]].some(([i, j]) => dist[(n[2] + j) * W + n[1] + i] >= 0)) errors.push('node unreachable ' + n.join(','));
  for (const mo of def.monsters) if (dist[mo[2] * W + mo[1]] < 0) errors.push('monster unreachable');
  return { ok: !errors.length, errors };
}
