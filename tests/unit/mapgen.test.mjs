// Map + mine floor generator tests: determinism, traversability (BFS over solid terrain, solid
// prop feet and ore nodes) for many seeds, data integrity of every hand-made hub map.
import test from 'node:test';
import assert from 'node:assert/strict';
import { generateFloor, checkFloor, oreTable, monsterTable, MINE_STYLES } from '../../src/world/mapgen/minefloor.js';
import { walkGrid, bfs, reachable, footTiles } from '../../src/world/mapgen/mapkit.js';
import { ROOMS } from '../../src/world/mapgen/rooms.js';
import { ZONES } from '../../src/data/zones.js';
import { BALANCE } from '../../src/data/balance.js';
import { PROPS } from '../../src/data/props.js';
import { ITEMS } from '../../src/data/items.js';
import { ENEMIES, BOSSES } from '../../src/data/enemies.js';
import zoneStrings from '../../src/i18n/strings/zones.js';

// docs/CONTRACTS.md §13: terrain local names per style
const TERRAIN = {
  greenhaven: ['water', 'grass', 'dirt', 'path', 'cobble', 'soil', 'sand', 'cliff', 'floor', 'wall', 'planks', 'housewall'],
  mosslight: ['grass', 'moss', 'dirt', 'path', 'water', 'cliff', 'floor', 'wall'],
  emberdeep: ['ash', 'rock', 'path', 'lava', 'cliff', 'floor', 'wall'],
  sunscar: ['sand', 'dune', 'hardpan', 'rock', 'path', 'oasis_water', 'quicksand', 'cliff', 'floor', 'wall'],
  frostglass: ['snow', 'ice', 'packed_snow', 'rock', 'water', 'cliff', 'floor', 'wall'],
  verdant: ['moss', 'loam', 'water', 'path', 'crystal_floor', 'cliff', 'floor', 'wall'],
  starfall: ['regolith', 'glassed', 'path', 'starwater', 'cliff', 'floor', 'wall'],
  veinbelow: ['tiles', 'rubble', 'vein', 'abyss', 'wall', 'floor'],
};
const MAPS = ['greenhaven', 'home', 'mosslight', 'emberdeep', 'sunscar', 'frostglass', 'verdant', 'starfall', 'veinbelow', 'mosslight_shaft', 'emberdeep_gate'];
const HUBS = MAPS.filter(id => ZONES[id]);
const FLAGS_ALL = { bridge_repaired: true, lift_repaired: true, pump_restored: true, chapter7_done: true, cartographer_done: true, cold_gear_owned: true, observatory_decoded: true };
const st = (flags = {}, home = 1) => ({ flags, fac: { home, lift: 0 }, tools: {}, seed: 1 });
const load = async id => (await import(`../../src/world/maps/${id}.js`)).default;
const defOf = async (id, s) => { const m = await load(id); return typeof m === 'function' ? m(s) : m; };
const local = n => n.includes('.') ? n.split('.')[1] : n;
const strings = new Set([...Object.keys(zoneStrings.id)]);

function checkShape(def, label) {
  assert.equal(def.rows.length, def.h, label + ' row count');
  for (const r of def.rows) assert.equal(r.length, def.w, label + ' row width');
  const chars = new Set(def.rows.join(''));
  for (const c of chars) assert.ok(c in def.key, `${label}: char '${c}' missing from key`);
  const allowed = TERRAIN[def.style];
  assert.ok(allowed, label + ' style ' + def.style);
  for (const ch in def.key) {
    const n = def.key[ch]; const style = n.includes('.') ? n.split('.')[0] : def.style;
    assert.ok(TERRAIN[style].includes(local(n)), `${label}: terrain ${n} not in §13 list for ${style}`);
  }
  for (const p of def.props) {
    assert.ok(PROPS[p[0]], `${label}: unknown prop ${p[0]}`);
    assert.ok(p[1] >= 0 && p[2] >= 0 && p[1] < def.w && p[2] < def.h, `${label}: prop ${p[0]} out of bounds`);
    const grp = PROPS[p[0]].group;
    assert.ok(grp === 'props:common' || grp === 'zone:' + def.style, `${label}: prop ${p[0]} is baked in ${grp}, not loaded with style ${def.style}`);
    const o = p[3] || {};
    if (o.text) assert.ok(strings.has(o.text), `${label}: missing string ${o.text}`);
  }
  for (const m of def.markers || []) assert.ok(strings.has(m.label), `${label}: missing marker string ${m.label}`);
  assert.ok(def.spawns && def.spawns.default, label + ' default spawn');
}

test('room templates are well formed', () => {
  for (const id in ROOMS) {
    const r = ROOMS[id];
    for (const row of r.rows) assert.equal(row.length, r.w, id);
    assert.ok(/^[ #.,~oObcrChmPLx]*$/.test(r.rows.join('')), id + ' legend');
  }
  assert.ok(ROOMS.start.rows.join('').includes('x'));
  assert.ok(ROOMS.arena.rows.join('').includes('x'));
});

test('generateFloor is deterministic per (zone, floor, seed)', () => {
  for (const [z, f] of [['greenhaven', 1], ['emberdeep', 7], ['veinbelow', 10], ['frostglass', 15]]) {
    const a = generateFloor(z, f, 4242), b = generateFloor(z, f, 4242);
    assert.deepEqual(a, b);
    const c = generateFloor(z, f, 4243);
    assert.notDeepEqual(a.rows, c.rows, 'different seeds give different layouts');
  }
});

test('every mine floor of every zone is traversable for many seeds', () => {
  let n = 0;
  for (const z in ZONES) {
    const floors = ZONES[z].mine.floors;
    for (let f = 1; f <= floors; f++) for (let s = 0; s < 6; s++) {
      const seed = (s * 2654435761 + f * 97) >>> 0;
      const d = generateFloor(z, f, seed); n++;
      const r = checkFloor(d);
      assert.ok(r.ok, `${z}:${f} seed ${seed}: ${r.errors.join('; ')}`);
    }
  }
  assert.ok(n > 500);
});

test('mine floors: exits, lifts, bosses, content tables', () => {
  for (const z in ZONES) {
    const M = ZONES[z].mine, floors = M.floors;
    for (let f = 1; f <= floors; f++) {
      const d = generateFloor(z, f, 777 + f);
      const label = `mine:${z}:${f}`;
      checkShape(d, label);
      assert.equal(d.id, label); assert.equal(d.dark, true);
      assert.equal(d.style, M.style || z);
      // arrival ladder up next to the spawn, pointing at the previous floor or the surface
      const up = d.props.find(p => p[0] === 'ladder_up');
      assert.ok(up, label + ' ladder_up');
      assert.equal(up[3].to, f === 1 ? z : `mine:${z}:${f - 1}`);
      assert.deepEqual([up[1], up[2] + 1], d.spawns.default);
      // ladder down on every floor but the last
      const down = d.props.find(p => p[0] === 'ladder_down');
      if (f < floors) { assert.ok(down && d.ladderDown, label + ' ladder_down'); assert.equal(down[3].to, `mine:${z}:${f + 1}`); assert.deepEqual(d.ladderDown, [down[1], down[2]]); assert.ok(d.spawns.ladder); }
      else assert.ok(!down && !d.ladderDown, label + ' no ladder on last floor');
      // lift checkpoint every BALANCE.liftEvery floors (and always on the last floor)
      const hasLift = !!d.props.find(p => p[0] === 'lift');
      assert.equal(hasLift, f % BALANCE.liftEvery === 0 || f === floors, label + ' lift');
      if (hasLift) { assert.ok(d.lift && d.spawns.lift); }
      // boss arena
      const boss = M.boss && M.boss.floor === f;
      assert.equal(!!d.boss, !!boss, label + ' boss');
      if (boss) { assert.equal(d.boss.id, M.boss.id); assert.equal(d.boss[0], M.boss.id); assert.ok(BOSSES[d.boss.id]); assert.ok(d.arena); }
      // nodes / monsters come from the zone tables for this depth
      const ores = new Set(oreTable(z, f).map(o => o[0])), mons = new Set(monsterTable(z, f).map(o => o[0]));
      assert.ok(d.nodes.length >= 8, label + ' has nodes');
      for (const n of d.nodes) { assert.ok(ores.has(n[0]), `${label}: ore ${n[0]} not allowed at this depth`); assert.ok(ITEMS[n[0]]); }
      for (const m of d.monsters) { assert.ok(mons.has(m[0]), `${label}: monster ${m[0]}`); assert.ok(ENEMIES[m[0]]); }
      assert.ok(d.monsters.length >= 1, label + ' has monsters');
      for (const p of d.props) if (p[0] === 'chest') { assert.ok(p[3].id && p[3].loot.length); for (const [id, q] of p[3].loot) { assert.ok(ITEMS[id], 'loot ' + id); assert.ok(q >= 1); } }
      // no monster spawns right on top of the arrival
      for (const m of d.monsters) assert.ok(Math.abs(m[1] - d.spawns.default[0]) + Math.abs(m[2] - d.spawns.default[1]) > 5, label + ' monster too close to arrival');
    }
  }
});

test('mine styles only reference existing props', () => {
  for (const s in MINE_STYLES) {
    const st2 = MINE_STYLES[s];
    for (const list of [st2.glow, st2.rocks, st2.decor, st2.decals, st2.hazards]) for (const [t] of list) assert.ok(PROPS[t], s + ': ' + t);
    for (const t of [st2.pillar, st2.lamp]) assert.ok(PROPS[t], s + ': ' + t);
  }
});

test('hub maps: shape, props, strings and terrain names', async () => {
  for (const id of MAPS) for (const flags of [{}, FLAGS_ALL]) for (const home of [0, 1, 2, 3]) {
    const d = await defOf(id, st(flags, home));
    checkShape(d, id);
    for (const w of d.warps || []) {
      assert.ok(w.x >= 1 && w.y >= 1 && w.x + w.w <= d.w - 1 && w.y + w.h <= d.h - 1, `${id}: warp must be 1 tile inside the border`);
      assert.ok(MAPS.includes(w.to) || w.to.startsWith('mine:'), `${id}: warp target ${w.to}`);
    }
    for (const n of d.nodes || []) assert.ok(ITEMS[n[0]], id + ' node ' + n[0]);
  }
});

test('hub maps: every spawn, warp and interactive prop is reachable (all unlocks)', async () => {
  for (const id of MAPS) {
    const d = await defOf(id, st(FLAGS_ALL, 2));
    const g = walkGrid(d, { nodes: true, strict: false });
    const [sx, sy] = d.spawns.default;
    assert.equal(g[sy * d.w + sx], 0, `${id}: default spawn blocked`);
    const dist = bfs(g, d.w, d.h, sx, sy);
    for (const k in d.spawns) {
      const [x, y] = d.spawns[k];
      if (id === 'mosslight_shaft' && k === 'bottom') continue;
      assert.ok(dist[y * d.w + x] >= 0, `${id}: spawn '${k}' (${x},${y}) unreachable`);
    }
    for (const w of d.warps || []) {
      let okW = false; for (let y = w.y; y < w.y + w.h; y++) for (let x = w.x; x < w.x + w.w; x++) if (dist[y * d.w + x] >= 0) okW = true;
      assert.ok(okW, `${id}: warp to ${w.to} unreachable`);
    }
    for (const p of d.props) {
      const def = PROPS[p[0]]; if (!def.interact) continue;
      const f = footTiles(p[0], p[1], p[2], p[3]);
      const ok = f ? reachable(dist, d.w, d.h, p[1], f.y1 + 1, 1) || reachable(dist, d.w, d.h, p[1], p[2], 1) : reachable(dist, d.w, d.h, p[1], p[2], 1);
      assert.ok(ok, `${id}: ${p[0]} at ${p[1]},${p[2]} unreachable`);
    }
    for (const n of d.nodes || []) assert.ok(reachable(dist, d.w, d.h, n[1], n[2], 1), `${id}: node ${n.join(',')} unreachable`);
    for (const n of d.npcs || []) assert.ok(dist[n[2] * d.w + n[1]] >= 0, `${id}: npc ${n[0]} home unreachable`);
  }
});

test('hub maps: mine entrance, cart spawn and links per the world graph', async () => {
  for (const id of HUBS) {
    const d = await defOf(id, st(FLAGS_ALL));
    assert.ok(d.spawns.cart, id + ' cart spawn');
    assert.ok(d.props.some(p => p[0] === 'cart_station'), id + ' cart station');
    const me = d.props.find(p => p[0] === 'mine_entrance');
    assert.ok(me, id + ' mine entrance'); assert.equal(me[3].to, `mine:${id}:1`); assert.ok(d.spawns.mine);
    assert.equal(d.style, ZONES[id].style);
  }
  const gh = await defOf('greenhaven', st({}));
  assert.ok(gh.props.some(p => p[0] === 'house_player' && p[3].to === 'home'));
  assert.ok(gh.props.some(p => p[0] === 'lift' && p[3].to === 'emberdeep'));
  assert.ok(gh.spawns.home_door && gh.spawns.lift && gh.spawns.east && gh.spawns.west);
  assert.ok(gh.farm && gh.farm.w >= 10 && gh.farm.h >= 6);
  for (let y = gh.farm.y; y < gh.farm.y + gh.farm.h; y++) for (let x = gh.farm.x; x < gh.farm.x + gh.farm.w; x++) assert.equal(gh.key[gh.rows[y][x]], 'dirt', 'farm plot is bare tillable dirt');
  const home = await defOf('home', st({}));
  assert.ok(home.warps.some(w => w.to === 'greenhaven' && w.at === 'home_door'));
  for (const t of ['bed', 'kitchen', 'table', 'rug']) assert.ok(home.props.some(p => p[0] === t), 'home ' + t);
  const home1 = await defOf('home', st({}, 1));
  assert.ok(home1.props.some(p => p[0] === 'storage_box'));
  const ed = await defOf('emberdeep', st({}));
  assert.ok(ed.props.some(p => p[0] === 'lift' && p[3].to === 'greenhaven'));
});

test('flags change the maps: bridge, pump, ancient gate', async () => {
  const reach = (d, a, b) => { const g = walkGrid(d, { nodes: false, strict: false }); const dist = bfs(g, d.w, d.h, ...d.spawns[a]); const [x, y] = d.spawns[b]; return dist[y * d.w + x] >= 0; };
  const ghBroken = await defOf('greenhaven', st({})), ghFixed = await defOf('greenhaven', st({ bridge_repaired: true }));
  assert.ok(ghBroken.props.some(p => p[0] === 'bridge_broken'));
  assert.ok(!ghFixed.props.some(p => p[0] === 'bridge_broken') && ghFixed.props.some(p => p[0] === 'bridge'));
  assert.equal(reach(ghBroken, 'default', 'east'), false, 'east bank cut off while the bridge is broken');
  assert.equal(reach(ghFixed, 'default', 'east'), true, 'repaired bridge connects the east road');
  const shaftWet = await defOf('mosslight_shaft', st({})), shaftDry = await defOf('mosslight_shaft', st({ pump_restored: true }));
  assert.ok(!shaftWet.warps.some(w => w.to === 'verdant') && shaftDry.warps.some(w => w.to === 'verdant'));
  assert.equal(reach(shaftDry, 'top', 'bottom'), true);
  assert.ok(shaftWet.props.some(p => p[0] === 'ancient_pump'));
  const gateShut = await defOf('emberdeep_gate', st({})), gateOpen = await defOf('emberdeep_gate', st({ chapter7_done: true }));
  assert.ok(gateShut.props.some(p => p[0] === 'ancient_gate') && !gateShut.warps.some(w => w.to === 'veinbelow'));
  assert.ok(!gateOpen.props.some(p => p[0] === 'ancient_gate') && gateOpen.warps.some(w => w.to === 'veinbelow'));
});

test('zone strings are bilingual', () => {
  const id = Object.keys(zoneStrings.id), en = Object.keys(zoneStrings.en);
  assert.deepEqual(new Set(id), new Set(en));
  for (const k of id) { assert.ok(zoneStrings.id[k].length > 0 && zoneStrings.en[k].length > 0, k); }
});
