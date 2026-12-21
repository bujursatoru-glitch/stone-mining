// Mosslight Woods — ancient forest hub (56x44, style mosslight).
// West: the road from Greenhaven's east bridge + cart station. Centre: the Elder Tree glade
// with the moss shrine. NW: waterfall and stream crossed by a rope bridge. NE: the hidden
// shaft (mine entrance). SE: the flooded shaft mouth (-> mosslight_shaft, ancient pump).
// N: mountain trail to Frostglass Ridge (needs cold-weather gear).
import { MapCanvas, Props } from '../mapgen/mapkit.js';

const W = 56, H = 44;
const KEY = { '.': 'grass', 'm': 'moss', ',': 'dirt', '=': 'path', '~': 'water', '#': 'cliff', 'f': 'floor' };
export const SPOTS = { west: [3, 23], cart: [9, 31], tree: [28, 19], shrine: [31, 23], mine: [45, 8], shaft: [46, 36], north: [27, 2], waterfall: [13, 7], stall: [5, 31] };

let base = null;
function build() {
  const m = new MapCanvas(W, H, '.');
  // mossy forest floor with patches of grass, organic cliff frame (forest edge)
  m.blob(28, 22, 22, 16, 'm', { seed: 3, rough: .5, scale: 4 });
  m.blob(14, 30, 7, 5, '.', { seed: 4, rough: .5, only: 'm' });
  m.blob(40, 14, 6, 4, '.', { seed: 5, rough: .5, only: 'm' });
  m.frame('#', 2, 4, { seed: 7 });
  m.blob(46, 4, 10, 6, '#', { seed: 8, rough: .25 });           // NE crag with the hidden shaft
  m.blob(12, 3, 8, 5, '#', { seed: 9, rough: .25 });            // NW crag (waterfall)
  m.blob(50, 38, 9, 6, '#', { seed: 10, rough: .25 });          // SE crag (flooded shaft)
  m.blob(3, 40, 6, 5, '#', { seed: 11, rough: .3 });
  m.blob(53, 22, 4, 6, '#', { seed: 12, rough: .3 });
  // the north trail gap
  m.path([[27, 0], [27.5, 4], [26, 9], [27, 14]], 2.4, '=', { seed: 13, wobble: .5 });
  // stream: from the waterfall down to the south edge, widening into a pond
  m.path([[13, 8], [14, 12], [17, 17], [17.5, 23], [16, 29], [19, 35], [22, 45]], 2.6, '~', { seed: 21, rough: .3, wobble: .5 });
  m.blob(18, 33, 3.6, 2.6, '~', { seed: 22, rough: .3 });
  m.blob(13, 9, 3, 1.5, '~', { seed: 23, rough: .2 });
  // main road: west edge -> rope bridge -> glade -> branches
  m.path([[0, 23], [7, 23.3], [14, 22.5], [17.5, 22.6], [22, 22], [27, 23]], 2.4, '=', { seed: 31, wobble: .4 });
  m.path([[28, 25], [34, 27], [40, 31], [45, 35.5]], 2, '=', { seed: 32, wobble: .5 });      // -> flooded shaft
  m.path([[30, 17], [35, 14], [41, 11], [45, 9.5]], 2, '=', { seed: 33, wobble: .5 });       // -> hidden shaft
  m.path([[8, 24], [8.5, 29], [9, 32]], 1.6, '=', { seed: 34 });                               // -> cart station
  m.path([[26, 14], [27, 17]], 2, '=', { seed: 35 });
  // rope bridge deck over the stream (dirt under a rope-bridge decal)
  for (let x = 14; x <= 21; x++) for (const y of [22, 23]) if (m.get(x, y) === '~') m.set(x, y, ',');
  // glade around the Elder Tree (worn dirt ring)
  m.blob(28.5, 21.5, 5.5, 3.6, ',', { seed: 41, rough: .5, only: 'm.' });
  m.blob(28.5, 21.5, 3.4, 2, 'm', { seed: 42, rough: .4, only: ',' });
  // flooded shaft mouth: a rocky basin in the SE crag
  m.blob(46, 37, 4.4, 2.6, 'f', { seed: 51, rough: .25, only: '#.m,=' });
  m.rect(45, 33, 3, 3, '=');
  m.blob(43, 9, 4, 2.2, 'f', { seed: 52, rough: .3, only: '#.m,=' });   // shaft yard
  m.fillPockets('#~', SPOTS.west[0], SPOTS.west[1], '#');

  const P = new Props(m, 17);
  m.each((x, y, c) => { if ('=~#f'.includes(c)) P.reserve(x, y); return null; });
  P.reserve(23, 17, 11, 9);   // glade clearing
  // --- landmarks ---
  P.add('tree_giant', ...SPOTS.tree); P.reserve(SPOTS.tree[0] - 3, SPOTS.tree[1] - 6, 7, 7);
  P.add('stone_shrine', ...SPOTS.shrine, { text: 'lore.ml_shrine' });
  P.add('waterfall', ...SPOTS.waterfall);
  for (let x = 14; x <= 21; x++) if (m.get(x, 22) === ',') P.add('rope_bridge', x, 22);
  P.add('cart_station', ...SPOTS.cart); P.reserve(SPOTS.cart[0] - 2, SPOTS.cart[1] - 2, 5, 4);
  // merchant stall by the cart station (opens the hub shop, src/data/shops.js)
  P.add('trade_stall', ...SPOTS.stall, { shop: 'mosslight_post', v: 2 }); P.reserve(SPOTS.stall[0] - 2, SPOTS.stall[1] - 3, 5, 5);
  P.line('rail_v', 9, 33, 9, 38);
  P.add('mine_entrance', ...SPOTS.mine, { to: 'mine:mosslight:1', zone: 'mosslight' }); P.reserve(SPOTS.mine[0] - 2, SPOTS.mine[1] - 2, 5, 4);
  P.add('mine_beam', 41, 9); P.add('crate', 48, 10); P.add('barrel', 49, 9, { dx: 3 }); P.add('lantern_post', 42, 11);
  P.add('log_moss', 37, 12);
  // the flooded shaft: a dark opening in the SE crag, an old warning sign
  P.add('sign', 43, 34, { text: 'sign.ml_shaft' });
  P.add('lantern_post', 48, 34);
  P.add('mine_beam', 44, 36); P.add('mine_beam', 48, 36);
  // signs
  P.add('sign', 5, 21, { text: 'sign.ml_welcome' });
  P.add('sign', 29, 13, { text: 'sign.ml_trail' });
  P.add('sign', 11, 31, { text: 'sign.ml_cart' });
  P.add('sign', 39, 12, { text: 'sign.ml_mine' });
  // glade dressing: glowing mushrooms, flowers, fireflies
  for (const [x, y] of [[24, 19], [33, 20], [25, 24], [32, 25], [23, 22], [34, 23]]) P.add('mushroom_cluster', x, y, { v: (x + y) % 2 });
  P.add('mushroom_big', 22, 20); P.add('mushroom_big', 35, 21);
  for (const [x, y] of [[26, 25], [30, 18], [24, 21], [33, 22]]) P.add('glow_flower', x, y, { v: (x * y) % 2 });
  P.add('fireflies', 27, 21); P.add('fireflies', 31, 20); P.add('fireflies', 18, 30); P.add('fireflies', 40, 26);
  P.add('lantern_post', 21, 24); P.add('lantern_post', 26, 15);
  // --- forest ---
  const MIX = [['tree_moss', 1]];
  P.scatter([['tree_giant', 1]], { area: { x: 3, y: 3, w: 50, h: 38 }, n: 4, minDist: 12, on: '.m', clear: 2 });
  P.scatter(MIX, { area: { x: 2, y: 2, w: 52, h: 40 }, n: 70, minDist: 2.4, on: '.m' });
  P.scatter([['root_arch', 1]], { area: { x: 30, y: 26, w: 12, h: 12 }, n: 1, minDist: 4, on: '.m', clear: 1 });
  P.scatter([['root_arch', 1]], { area: { x: 34, y: 14, w: 10, h: 6 }, n: 1, minDist: 4, on: '.m', clear: 1 });
  P.scatter([['log_moss', 1], ['boulder_moss', 2]], { area: { x: 3, y: 3, w: 50, h: 38 }, n: 12, minDist: 5, on: '.m' });
  P.scatter([['fern', 1]], { area: { x: 2, y: 2, w: 52, h: 40 }, n: 70, minDist: 1.5, on: '.m' });
  P.scatter([['mushroom_cluster', 1]], { area: { x: 2, y: 2, w: 52, h: 40 }, n: 18, minDist: 3, on: 'm' });
  P.scatter([['mushroom_big', 1]], { area: { x: 2, y: 2, w: 52, h: 40 }, n: 6, minDist: 6, on: 'm' });
  P.scatter([['glow_flower', 1]], { area: { x: 2, y: 2, w: 52, h: 40 }, n: 16, minDist: 3, on: '.m' });
  P.scatter([['glowcap_patch', 1]], { area: { x: 3, y: 3, w: 50, h: 38 }, n: 4, minDist: 8, on: 'm' });
  P.scatter([['fireflies', 1]], { area: { x: 3, y: 3, w: 50, h: 38 }, n: 6, minDist: 7, on: '.m' });
  P.scatter([['fern', 1]], { area: (x, y) => m.get(x, y) !== '~' && [[1, 0], [-1, 0], [0, 1], [0, -1]].some(([i, j]) => m.get(x + i, y + j) === '~'), on: '.m,', n: 10, minDist: 2 });
    base = { rows: m.rows(), props: P.list.slice() };
  return base;
}

const NODES = [['stone', 40, 8], ['copper_ore', 47, 11], ['tin_ore', 44, 7], ['stone', 50, 11], ['amber', 39, 10], ['fossil_leaf', 15, 15], ['stone', 33, 33], ['copper_ore', 35, 34]];

export default function mosslight(state) {
  const b = base || build();
  return {
    id: 'mosslight', style: 'mosslight', w: W, h: H, rows: b.rows.slice(), key: KEY, props: b.props.slice(),
    spawns: {
      default: SPOTS.west, west: SPOTS.west, cart: [SPOTS.cart[0], SPOTS.cart[1] + 2], mine: [SPOTS.mine[0], SPOTS.mine[1] + 2],
      north: [27, 4], shaft: [SPOTS.shaft[0], SPOTS.shaft[1] - 2], glade: [28, 23],
    },
    warps: [
      { x: 1, y: 21, w: 1, h: 5, to: 'greenhaven', at: 'east' },
      { x: 25, y: 1, w: 5, h: 1, to: 'frostglass', at: 'south' },
      { x: 45, y: 37, w: 3, h: 1, to: 'mosslight_shaft', at: 'top' },
    ],
    nodes: NODES.map(n => n.slice()),
    markers: [
      { id: 'glade', label: 'area.ml_glade', at: SPOTS.tree }, { id: 'falls', label: 'area.ml_falls', at: SPOTS.waterfall },
      { id: 'mine', label: 'area.ml_mine', at: SPOTS.mine }, { id: 'shaft', label: 'area.ml_shaft', at: SPOTS.shaft },
      { id: 'trail', label: 'area.ml_trail', at: SPOTS.north }, { id: 'cart', label: 'area.ml_cart', at: SPOTS.cart },
    ],
    music: 'forest', ambience: 'forest', weather: true, tint: { dark: [10, 24, 30], light: [220, 255, 200], scale: 48, amount: .12 },
  };
}
