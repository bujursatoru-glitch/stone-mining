// Starfall Crater — meteor fragments and strange gravity (56x44, style starfall).
// South: the summit trail from Frostglass + cart station. Centre: the crater, ringed by a raised
// rim with two breaches, glassed floor and the fallen star's core (star crystals, gravity wells).
// NW: the ruined observatory on the outer slope (lore). East: starwater pools. West: the mine
// cut into a meteor spur.
import { MapCanvas, Props } from '../mapgen/mapkit.js';

const W = 56, H = 44;
const KEY = { '.': 'regolith', 'g': 'glassed', '=': 'path', '~': 'starwater', '#': 'cliff' };
export const SPOTS = { south: [28, 40], cart: [40, 37], core: [28, 20], ruin: [11, 9], pools: [47, 18], mine: [8, 27], stall: [36, 35] };

let base = null;
function build() {
  const m = new MapCanvas(W, H, '.');
  m.frame('#', 2, 5, { seed: 501 });
  m.blob(5, 30, 5, 4, '#', { seed: 502, rough: .3 });             // meteor spur (mine)
  m.blob(52, 36, 5, 5, '#', { seed: 503, rough: .3 });
  // crater: rim ring with breaches south and east
  const cx = 28, cy = 20, rx = 14, ry = 10;
  m.each((x, y) => {
    const d = Math.sqrt(((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2);
    if (d < .86) return 'g';
    if (d < 1.06) return '#';
    return null;
  });
  m.path([[28, 26], [28, 33]], 3, '=', { seed: 511 });               // south breach
  m.path([[36, 21], [44, 20.5]], 2.6, '=', { seed: 512 });           // east breach
  // starwater inside the crater and outside to the east
  m.blob(21, 16, 2.6, 1.6, '~', { seed: 521, rough: .35 });
  m.blob(35, 25, 2, 1.3, '~', { seed: 522, rough: .35, only: 'g' });
  m.blob(47, 18, 4, 2.6, '~', { seed: 523, rough: .35 });
  m.blob(49, 24, 2.4, 1.6, '~', { seed: 524, rough: .35 });
  // glassed splash zones outside the rim
  m.blob(14, 34, 5, 2.5, 'g', { seed: 531, rough: .5, only: '.' });
  m.blob(44, 10, 4, 2.5, 'g', { seed: 532, rough: .5, only: '.' });
  // paths
  m.path([[28, 44], [28, 36], [28, 33]], 2.4, '=', { seed: 541, wobble: .4 });
  m.path([[28, 25], [28, 22]], 2, '=', { seed: 542 });
  m.path([[27, 36], [18, 32], [11, 29], [8, 29]], 1.8, '=', { seed: 543, wobble: .5 });      // -> mine
  m.path([[30, 36], [36, 37.5], [40, 38.5]], 1.6, '=', { seed: 544 });                       // -> cart
  m.path([[44, 21], [46, 15], [42, 10], [30, 7], [18, 7], [12, 10]], 1.6, '=', { seed: 545, wobble: .6 });   // rim walk -> ruin
  m.fillPockets('#~', SPOTS.south[0], SPOTS.south[1], '#');

  const P = new Props(m, 53);
  m.each((x, y, c) => { if ('=~#'.includes(c)) P.reserve(x, y); return null; });
  // the fallen star's core
  P.add('meteor_rock', cx, cy - 1, { v: 0 }); P.add('meteor_rock', cx - 3, cy + 1, { v: 1 }); P.add('meteor_rock', cx + 3, cy, { v: 1 });
  for (const [x, y] of [[cx - 2, cy - 3], [cx + 2, cy - 3], [cx - 5, cy - 1], [cx + 5, cy - 2], [cx - 1, cy + 3], [cx + 2, cy + 3]]) P.add('star_crystal', x, y, { v: (x + y) % 2 });
  P.add('gravity_well', cx - 7, cy + 2); P.add('gravity_well', cx + 7, cy - 3); P.add('gravity_well', cx - 4, cy - 6);
  for (const [x, y] of [[cx - 9, cy - 4], [cx + 9, cy + 2], [cx + 4, cy + 6], [cx - 6, cy + 6]]) P.add('floating_rock', x, y, { v: (x * y) % 2 });
  P.add('sign', 30, 27, { text: 'sign.sf_crater' });
  // observatory ruin (NW outer slope)
  P.add('observatory_ruin', ...SPOTS.ruin, { text: 'lore.sf_ruin' }); P.reserve(SPOTS.ruin[0] - 3, SPOTS.ruin[1] - 4, 7, 5);
  P.add('star_crystal', 7, 11, { v: 1 }); P.add('crater_rock', 15, 11, { v: 0 }); P.add('lantern_post', 14, 9);
  // pools
  P.add('sign', 43, 23, { text: 'sign.sf_pools' });
  P.scatter([['star_crystal', 1]], { near: { x: 47, y: 20, r: 7 }, on: '.g', n: 6, minDist: 2.4 });
  // mine
  P.add('mine_entrance', ...SPOTS.mine, { to: 'mine:starfall:1', zone: 'starfall' }); P.reserve(SPOTS.mine[0] - 2, SPOTS.mine[1] - 2, 5, 4);
  P.add('lantern_post', 11, 28); P.add('sign', 12, 31, { text: 'sign.sf_mine' }); P.add('mine_beam', 5, 28, { dx: 2 });
  // arrival + cart
  P.add('cart_station', ...SPOTS.cart); P.reserve(SPOTS.cart[0] - 2, SPOTS.cart[1] - 2, 5, 4);
  // merchant stall by the cart station (opens the hub shop, src/data/shops.js)
  P.add('trade_stall', ...SPOTS.stall, { shop: 'star_post', v: 3 }); P.reserve(SPOTS.stall[0] - 2, SPOTS.stall[1] - 3, 5, 5);
  P.line('rail_h', 42, 38, 48, 38);
  P.add('sign', 31, 39, { text: 'sign.sf_welcome' }); P.add('lantern_post', 25, 38);
  // scatter
  P.scatter([['crater_rock', 2], ['meteor_rock', 1]], { on: '.g', n: 22, minDist: 3.5 });
  P.scatter([['star_crystal', 1]], { on: '.g', n: 10, minDist: 5 });
  P.scatter([['floating_rock', 1]], { on: '.', n: 6, minDist: 6 });
  P.scatter([['star_dust', 1]], { on: '.g', n: 40, minDist: 2 });
  P.scatter([['gravity_well', 1]], { on: '.', n: 2, minDist: 10, clear: 1 });
  P.scatter([['rock_small', 1]], { on: '.', n: 10, minDist: 4 });
  base = { rows: m.rows(), props: P.list.slice() };
  return base;
}

const NODES = [['meteorite', 24, 17], ['starstone', 33, 15], ['stone', 19, 22], ['meteorite', 36, 19], ['mythril_ore', 31, 13], ['stone', 6, 22], ['opal', 49, 13], ['starstone', 18, 36], ['stone', 44, 31]];

export default function starfall(state) {
  const b = base || build();
  return {
    id: 'starfall', style: 'starfall', w: W, h: H, rows: b.rows.slice(), key: KEY, props: b.props.slice(),
    spawns: { default: [28, 39], south: [28, 39], cart: [SPOTS.cart[0], SPOTS.cart[1] + 2], mine: [SPOTS.mine[0], SPOTS.mine[1] + 2], core: [28, 24], ruin: [11, 11] },
    warps: [{ x: 26, y: 42, w: 5, h: 1, to: 'frostglass', at: 'north' }],
    nodes: NODES.map(n => n.slice()),
    markers: [
      { id: 'core', label: 'area.sf_core', at: SPOTS.core }, { id: 'ruin', label: 'area.sf_ruin', at: SPOTS.ruin },
      { id: 'pools', label: 'area.sf_pools', at: SPOTS.pools }, { id: 'mine', label: 'area.sf_mine', at: SPOTS.mine },
      { id: 'cart', label: 'area.sf_cart', at: SPOTS.cart },
    ],
    music: 'cosmic', ambience: 'hum', weather: false, voidColor: '#07061a',
    tint: { dark: [30, 10, 60], light: [220, 200, 255], scale: 48, amount: .14 },
  };
}
