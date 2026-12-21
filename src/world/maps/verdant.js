// Verdant Hollow — bioluminescent underground garden (56x44, style verdant, dark).
// North: the drained shaft from Mosslight (pump restored) + cart station. Centre: the glow
// garden around a mirror pool. East: the crystal grove on crystal floor. SW: the spore marsh
// (hazard: spore clouds). SE: the mine entrance into the deep roots. NW: the old root shrine.
import { MapCanvas, Props } from '../mapgen/mapkit.js';

const W = 56, H = 44;
const KEY = { '.': 'moss', 'l': 'loam', '=': 'path', '~': 'water', 'c': 'crystal_floor', '#': 'wall', 'f': 'floor' };
export const SPOTS = { shaft: [27, 4], cart: [36, 7], garden: [27, 21], grove: [45, 18], marsh: [12, 32], mine: [42, 35], shrine: [10, 11], stall: [40, 10] };

let base = null;
function build() {
  const m = new MapCanvas(W, H, '.');
  m.frame('#', 3, 6, { seed: 401 });
  m.blob(27, 1, 7, 3, '#', { seed: 402, rough: .2 });
  m.rect(25, 0, 5, 6, 'f');                                    // the shaft floor coming down from above
  m.blob(44, 31, 7, 3, '#', { seed: 403, rough: .25 });       // rock above the mine entrance
  m.blob(52, 10, 4, 6, '#', { seed: 404, rough: .3 });
  m.blob(20, 14, 2.2, 2, '#', { seed: 405, rough: .4 });
  m.blob(34, 28, 2.4, 1.8, '#', { seed: 406, rough: .4 });
  // ground: dark loam beds, crystal floor in the east grove
  m.blob(27, 21, 10, 7, 'l', { seed: 411, rough: .5, only: '.' });
  m.blob(45, 18, 6.5, 5, 'c', { seed: 412, rough: .4, only: '.l' });
  m.blob(12, 32, 7, 5, 'l', { seed: 413, rough: .5, only: '.' });
  // mirror pool + marsh pools
  m.blob(27, 22, 4.2, 2.6, '~', { seed: 421, rough: .3 });
  m.blob(9, 33, 2.4, 1.6, '~', { seed: 422, rough: .4 });
  m.blob(15, 35, 2, 1.3, '~', { seed: 423, rough: .4 });
  m.blob(13, 29, 1.6, 1.1, '~', { seed: 424, rough: .4 });
  // paths of pale stone
  m.path([[27, 5], [27, 10], [26, 16], [22, 20], [22, 25], [27, 27.5], [32, 26], [33, 22], [31, 18], [27, 17]], 1.8, '=', { seed: 431, wobble: .3 });
  m.path([[33, 21], [39, 19], [43, 18]], 1.6, '=', { seed: 432, wobble: .4 });
  m.path([[29, 27], [34, 31], [39, 34], [42, 36]], 1.6, '=', { seed: 433, wobble: .4 });
  m.path([[22, 25], [17, 29], [13, 31]], 1.4, '=', { seed: 434, wobble: .4 });
  m.path([[26, 10], [18, 10], [12, 12]], 1.4, '=', { seed: 435, wobble: .4 });
  m.path([[28, 8], [33, 8], [36, 8.5]], 1.4, '=', { seed: 436 });
  m.fillPockets('#~', SPOTS.shaft[0], SPOTS.shaft[1] + 2, '#');

  const P = new Props(m, 41);
  m.each((x, y, c) => { if ('=~#'.includes(c)) P.reserve(x, y); return null; });
  // arrival from the shaft
  P.add('mine_beam', 24, 4); P.add('mine_beam', 30, 4); P.add('sign', 30, 7, { text: 'sign.vh_welcome' });
  P.add('cart_station', ...SPOTS.cart); P.reserve(SPOTS.cart[0] - 2, SPOTS.cart[1] - 2, 5, 4);
  // merchant stall by the cart station (opens the hub shop, src/data/shops.js)
  P.add('trade_stall', ...SPOTS.stall, { shop: 'verdant_grove', v: 4 }); P.reserve(SPOTS.stall[0] - 2, SPOTS.stall[1] - 3, 5, 5);
  P.line('rail_h', 39, 8, 46, 8);
  // glow garden around the mirror pool
  for (const [x, y] of [[21, 18], [33, 19], [20, 24], [34, 25], [24, 26]]) P.add('giant_flower', x, y);
  P.add('glow_tree', 19, 21, { v: 0 }); P.add('glow_tree', 35, 22, { v: 1 });
  P.scatter('lily_glow', { on: '~', area: { x: 22, y: 19, w: 11, h: 6 }, n: 6, minDist: 1.6 });
  P.scatter([['biolum_mushroom', 1]], { near: { x: 27, y: 22, r: 8, ry: .7 }, on: '.l', n: 12, minDist: 1.8 });
  P.add('sign', 25, 15, { text: 'sign.vh_garden' });
  // crystal grove
  P.scatter([['crystal_green', 1]], { area: { x: 39, y: 13, w: 13, h: 11 }, on: 'c', n: 12, minDist: 2 });
  P.add('sign', 40, 21, { text: 'sign.vh_grove' });
  // spore marsh (hazard)
  P.scatter([['spore_cloud', 1]], { area: { x: 6, y: 27, w: 13, h: 11 }, on: '.l', n: 5, minDist: 3 });
  P.scatter([['pod_plant', 1]], { area: { x: 5, y: 26, w: 15, h: 13 }, on: '.l', n: 10, minDist: 2 });
  P.add('skull_sign', 18, 29); P.add('sign', 20, 27, { text: 'sign.vh_marsh' });
  // root shrine (lore)
  P.add('glow_tree', SPOTS.shrine[0] - 3, SPOTS.shrine[1] - 1, { v: 1 });
  P.add('crystal_green', SPOTS.shrine[0] + 2, SPOTS.shrine[1], { v: 0 });
  P.add('vine_curtain', 8, 8); P.add('vine_curtain', 13, 8);
  P.add('biolum_mushroom', SPOTS.shrine[0] - 1, SPOTS.shrine[1] + 2, { v: 1 });
  P.add('pod_plant', SPOTS.shrine[0] + 1, SPOTS.shrine[1] + 2, { v: 0 });
  // mine
  P.add('mine_entrance', ...SPOTS.mine, { to: 'mine:verdant:1', zone: 'verdant' }); P.reserve(SPOTS.mine[0] - 2, SPOTS.mine[1] - 2, 5, 4);
  P.add('biolum_mushroom', 39, 36); P.add('biolum_mushroom', 46, 36); P.add('sign', 38, 33, { text: 'sign.vh_mine' });
  // scatter
  P.scatter([['biolum_mushroom', 2], ['crystal_green', 1]], { on: '.l', n: 18, minDist: 4 });
  P.scatter([['vine_curtain', 1]], { area: (x, y) => m.get(x, y - 1) === '#', on: '.lc', n: 8, minDist: 5 });
  P.scatter([['pod_plant', 1]], { on: '.l', n: 10, minDist: 4 });
  P.scatter([['glow_tree', 1]], { on: '.l', n: 6, minDist: 7, clear: 1 });
  P.scatter([['rock_small', 1]], { on: '.lc', n: 8, minDist: 5 });
  base = { rows: m.rows(), props: P.list.slice() };
  return base;
}

const NODES = [['jade', 48, 15], ['emerald', 44, 22], ['stone', 50, 20], ['amber', 6, 22], ['jade', 15, 6], ['stone', 33, 38], ['opal', 47, 25], ['stone', 7, 18]];

export default function verdant(state) {
  const b = base || build();
  return {
    id: 'verdant', style: 'verdant', w: W, h: H, rows: b.rows.slice(), key: KEY, props: b.props.slice(),
    spawns: { default: [27, 7], shaft: [27, 7], cart: [SPOTS.cart[0], SPOTS.cart[1] + 2], mine: [SPOTS.mine[0], SPOTS.mine[1] + 2], garden: [27, 26] },
    warps: [{ x: 25, y: 1, w: 5, h: 1, to: 'mosslight_shaft', at: 'bottom' }],
    nodes: NODES.map(n => n.slice()),
    markers: [
      { id: 'shaft', label: 'area.vh_shaft', at: SPOTS.shaft }, { id: 'garden', label: 'area.vh_garden', at: SPOTS.garden },
      { id: 'grove', label: 'area.vh_grove', at: SPOTS.grove }, { id: 'marsh', label: 'area.vh_marsh', at: SPOTS.marsh },
      { id: 'mine', label: 'area.vh_mine', at: SPOTS.mine }, { id: 'shrine', label: 'area.vh_shrine', at: SPOTS.shrine },
    ],
    dark: true, weather: false, music: 'biolum', ambience: 'drips', voidColor: '#04100c',
    tint: { dark: [10, 30, 50], light: [160, 255, 220], scale: 40, amount: .12 },
  };
}
