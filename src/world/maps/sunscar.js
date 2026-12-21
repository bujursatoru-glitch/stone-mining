// Sunscar Basin — dry canyon and buried ruins (56x44, style sunscar).
// East: the canyon road from Greenhaven + cart station. Centre-north: the oasis. West: the
// buried ruins (obelisk, arch, columns, dig spots). South: the dig camp and the mine entrance.
// SW: a quicksand flat with warning skulls. NW: the giant skull of an ancient beast.
import { MapCanvas, Props } from '../mapgen/mapkit.js';

const W = 56, H = 44;
const KEY = { '.': 'sand', 'd': 'dune', 'h': 'hardpan', 'r': 'rock', '=': 'path', '~': 'oasis_water', 'q': 'quicksand', '#': 'cliff' };
export const SPOTS = { east: [52, 22], cart: [47, 30], oasis: [29, 12], obelisk: [12, 20], arch: [16, 26], skull: [10, 8], camp: [30, 34], mine: [37, 34], quick: [12, 34] };

let base = null;
function build() {
  const m = new MapCanvas(W, H, '.');
  m.frame('#', 2, 5, { seed: 201 });
  // canyon walls funnel the east road
  m.blob(48, 10, 8, 7, '#', { seed: 202, rough: .3 });
  m.blob(49, 38, 8, 5, '#', { seed: 203, rough: .3 });
  m.blob(40, 30, 7, 3.5, '#', { seed: 204, rough: .25 });      // mesa above the mine entrance
  m.blob(22, 3, 10, 3, '#', { seed: 205, rough: .3 });
  m.blob(3, 26, 3, 5, '#', { seed: 206, rough: .3 });
  m.blob(24, 22, 2, 1.6, '#', { seed: 207, rough: .4 });        // lone rock spire
  // ground variety: dunes, hardpan flats, bare rock shelves
  m.blob(30, 26, 9, 5, 'h', { seed: 211, rough: .5, only: '.' });
  m.blob(44, 20, 6, 4, 'h', { seed: 212, rough: .5, only: '.' });
  m.blob(8, 14, 6, 6, 'd', { seed: 213, rough: .5, only: '.' });
  m.blob(36, 6, 7, 3, 'd', { seed: 214, rough: .5, only: '.' });
  m.blob(20, 38, 9, 3, 'd', { seed: 215, rough: .5, only: '.' });
  m.blob(14, 22, 7, 6, 'r', { seed: 216, rough: .45, only: '.dh' });   // ruin foundations
  // the oasis
  m.blob(29, 12, 4.6, 3, '~', { seed: 221, rough: .3 });
  m.blob(29, 12.5, 6.8, 4.6, 'h', { seed: 222, rough: .3, only: '.d' });
  // quicksand flat (SW)
  m.blob(12, 34, 5, 3, 'q', { seed: 231, rough: .45, only: '.dh' });
  m.blob(16, 31, 2.4, 1.6, 'q', { seed: 232, rough: .4, only: '.dh' });
  // roads
  m.path([[56, 22], [48, 22.5], [41, 21], [35, 18], [32, 16]], 2.4, '=', { seed: 241, wobble: .5 });     // canyon road -> oasis
  m.path([[40, 21], [34, 25], [32, 31], [35, 36]], 1.8, '=', { seed: 242, wobble: .5 });                 // -> dig camp / mine
  m.path([[34, 21], [26, 21], [18, 22], [13, 21.5]], 1.8, '=', { seed: 243, wobble: .5 });               // -> ruins
  m.path([[47, 23], [47, 29]], 1.6, '=', { seed: 244 });                                                  // -> cart station
  m.path([[15, 20], [12, 14], [11, 10]], 1.2, '=', { seed: 245, wobble: .4 });                           // -> giant skull
  m.fillPockets('#~', SPOTS.east[0], SPOTS.east[1], '#');

  const P = new Props(m, 29);
  m.each((x, y, c) => { if ('=~#q'.includes(c)) P.reserve(x, y); return null; });
  // ruins
  P.add('obelisk', ...SPOTS.obelisk, { text: 'lore.ss_obelisk' });
  P.add('ruin_arch', ...SPOTS.arch); P.reserve(SPOTS.arch[0] - 2, SPOTS.arch[1] - 3, 5, 4);
  for (const [x, y, v] of [[9, 18, 0], [18, 18, 1], [9, 24, 1], [19, 23, 0], [7, 21, 0]]) P.add('ruin_column', x, y, { v });
  P.add('ruin_wall', 14, 17); P.add('ruin_wall', 20, 27);
  P.add('sandstone_pillar', 21, 19);
  for (const [x, y] of [[13, 24], [17, 21], [10, 27], [16, 16]]) P.add('dig_spot', x, y, { id: `ss_dig_${x}_${y}` });
  P.add('sign', 22, 23, { text: 'sign.ss_ruins' });
  // giant skull
  P.add('giant_skull', ...SPOTS.skull, { text: 'lore.ss_skull' }); P.reserve(SPOTS.skull[0] - 2, SPOTS.skull[1] - 2, 5, 3);
  P.add('bones', 7, 10, { v: 0 }); P.add('bones', 13, 9, { v: 1 }); P.add('bones', 9, 11, { v: 1 });
  // oasis
  P.scatter([['dune_grass', 2], ['cactus', 1]], { near: { x: 29, y: 12.5, r: 7, ry: .7 }, on: '.hd', n: 14, minDist: 1.6 });
  P.add('sign', 34, 16, { text: 'sign.ss_oasis' });
  // dig camp + mine
  P.add('dig_camp', ...SPOTS.camp); P.reserve(SPOTS.camp[0] - 2, SPOTS.camp[1] - 2, 5, 3);
  P.add('campfire', 27, 37); P.add('crate', 25, 34); P.add('barrel', 25, 35, { dx: 4 }); P.add('crate', 33, 37);
  P.add('mine_entrance', ...SPOTS.mine, { to: 'mine:sunscar:1', zone: 'sunscar' }); P.reserve(SPOTS.mine[0] - 2, SPOTS.mine[1] - 2, 5, 4);
  P.add('mine_beam', 34, 33); P.add('lantern_post', 40, 35); P.add('sign', 35, 37, { text: 'sign.ss_mine' });
  for (const [x, y] of [[29, 38], [23, 37]]) P.add('dig_spot', x, y, { id: `ss_dig_${x}_${y}` });
  // quicksand warnings
  P.add('skull_sign', 17, 34); P.add('skull_sign', 9, 30); P.add('sign', 18, 31, { text: 'sign.ss_quicksand' });
  // cart station + canyon road
  P.add('cart_station', ...SPOTS.cart); P.reserve(SPOTS.cart[0] - 2, SPOTS.cart[1] - 2, 5, 4);
  P.line('rail_h', 49, 31, 53, 31);
  P.add('sign', 50, 20, { text: 'sign.ss_welcome' });
  P.add('lantern_post', 44, 24);
  // scatter: cacti, dead trees, rocks, ripples, bones, pillars
  P.scatter([['cactus', 3], ['dead_tree', 1]], { on: '.dh', n: 26, minDist: 3.5 });
  P.scatter([['sandstone_pillar', 1]], { on: '.dhr', n: 5, minDist: 9, clear: 1 });
  P.scatter([['rock_big', 1], ['rock_small', 2]], { on: '.dhr', n: 14, minDist: 4 });
  P.scatter([['sand_ripple', 1]], { on: '.d', n: 40, minDist: 2 });
  P.scatter([['bones', 1]], { on: '.dh', n: 8, minDist: 6 });
  P.scatter([['dune_grass', 1]], { on: '.d', n: 24, minDist: 2.2 });
  P.scatter([['pebbles', 1]], { on: 'hr', n: 18, minDist: 2 });
  base = { rows: m.rows(), props: P.list.slice() };
  return base;
}

const NODES = [['stone', 42, 26], ['gold_ore', 45, 15], ['citrine', 38, 9], ['stone', 6, 30], ['relic_shard', 11, 23], ['silver_ore', 20, 33], ['stone', 25, 7], ['fossil_shell', 5, 12], ['gold_ore', 43, 35]];

export default function sunscar(state) {
  const b = base || build();
  return {
    id: 'sunscar', style: 'sunscar', w: W, h: H, rows: b.rows.slice(), key: KEY, props: b.props.slice(),
    spawns: { default: SPOTS.east, east: SPOTS.east, cart: [SPOTS.cart[0], SPOTS.cart[1] + 2], mine: [SPOTS.mine[0], SPOTS.mine[1] + 2], ruins: [15, 23], oasis: [33, 14] },
    warps: [{ x: 54, y: 20, w: 1, h: 5, to: 'greenhaven', at: 'west' }],
    nodes: NODES.map(n => n.slice()),
    markers: [
      { id: 'road', label: 'area.ss_road', at: SPOTS.east }, { id: 'oasis', label: 'area.ss_oasis', at: SPOTS.oasis },
      { id: 'ruins', label: 'area.ss_ruins', at: SPOTS.obelisk }, { id: 'skull', label: 'area.ss_skull', at: SPOTS.skull },
      { id: 'camp', label: 'area.ss_camp', at: SPOTS.camp }, { id: 'quick', label: 'area.ss_quick', at: SPOTS.quick },
    ],
    music: 'desert', ambience: 'wind', weather: true, tint: { dark: [60, 20, 30], light: [255, 230, 170], scale: 60, amount: .1 },
  };
}
