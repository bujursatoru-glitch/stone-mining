// Frostglass Ridge — snow, ice caves and frozen relics (56x44, style frostglass).
// South: the trail up from Mosslight + cart station. NW: the frozen waterfall above a slippery
// frozen lake. Centre: the ring of frozen statues (lore). East: the snowed-in surveyors' cabin.
// NE: the ice-cave mine entrance. North: the summit pass to Starfall Crater.
import { MapCanvas, Props } from '../mapgen/mapkit.js';

const W = 56, H = 44;
const KEY = { '.': 'snow', 'p': 'packed_snow', 'i': 'ice', 'r': 'rock', '~': 'water', '#': 'cliff' };
export const SPOTS = { south: [27, 40], cart: [17, 36], falls: [13, 6], lake: [14, 13], statues: [28, 20], cabin: [44, 26], mine: [43, 8], pass: [30, 2], stall: [24, 34] };

let base = null;
function build() {
  const m = new MapCanvas(W, H, '.');
  m.frame('#', 2, 5, { seed: 301 });
  m.blob(14, 2, 10, 4, '#', { seed: 302, rough: .25 });          // cliff with the frozen waterfall
  m.blob(44, 3, 10, 5, '#', { seed: 303, rough: .25 });          // ice-cave crag
  m.blob(3, 30, 5, 8, '#', { seed: 304, rough: .3 });
  m.blob(52, 36, 6, 6, '#', { seed: 305, rough: .3 });
  m.blob(36, 32, 3.4, 2.2, '#', { seed: 306, rough: .35 });
  // frozen lake under the falls: ice sheet with an open-water hole
  m.blob(14, 13, 7, 4.4, 'i', { seed: 311, rough: .35 });
  m.blob(16, 14, 1.8, 1.2, '~', { seed: 312, rough: .3 });
  m.blob(31, 30, 3, 1.8, 'i', { seed: 313, rough: .4, only: '.' });
  m.blob(23, 28, 2.6, 1.4, 'i', { seed: 314, rough: .4, only: '.' });
  // rocky outcrops poking through the snow
  m.blob(38, 16, 4, 2.5, 'r', { seed: 321, rough: .5, only: '.' });
  m.blob(9, 26, 3, 3, 'r', { seed: 322, rough: .5, only: '.' });
  // trails of packed snow (worn by boots)
  m.path([[27, 44], [27, 37], [25, 31], [27, 24], [28, 22]], 2.2, 'p', { seed: 331, wobble: .5 });
  m.path([[28, 18], [29, 12], [30, 6], [30, 0]], 2, 'p', { seed: 332, wobble: .5 });                 // summit pass
  m.path([[31, 21], [37, 22], [42, 25], [44, 27]], 1.8, 'p', { seed: 333, wobble: .5 });              // -> cabin
  m.path([[30, 12], [36, 10], [42, 9.5]], 1.8, 'p', { seed: 334, wobble: .4 });                       // -> mine
  m.path([[25, 20], [20, 17], [17, 16]], 1.6, 'p', { seed: 335, wobble: .4 });                        // -> lake
  m.path([[26, 35], [20, 36], [17, 37]], 1.6, 'p', { seed: 336 });                                    // -> cart
  m.blob(28, 20, 4.2, 2.8, 'p', { seed: 337, rough: .3 });                                             // statue plaza
  m.blob(43, 9.5, 3.6, 1.6, 'p', { seed: 338, rough: .4 });
  m.fillPockets('#~', SPOTS.south[0], SPOTS.south[1] - 1, '#');

  const P = new Props(m, 31);
  m.each((x, y, c) => { if ('p~#i'.includes(c)) P.reserve(x, y); return null; });
  P.add('frozen_waterfall', ...SPOTS.falls); P.reserve(SPOTS.falls[0] - 2, SPOTS.falls[1] - 3, 5, 4);
  P.add('sign', 20, 17, { text: 'sign.fg_lake' });
  // statue circle
  const st = SPOTS.statues;
  P.add('frozen_statue', st[0], st[1] - 3, { text: 'lore.fg_statue' });
  P.add('frozen_statue', st[0] - 4, st[1] + 1, { text: 'lore.fg_statue2' });
  P.add('frozen_statue', st[0] + 4, st[1] + 1, { text: 'lore.fg_statue3' });
  P.add('ice_crystal', st[0] - 2, st[1] - 2, { v: 0 }); P.add('ice_crystal', st[0] + 2, st[1] - 2, { v: 1 }); P.add('ice_crystal', st[0], st[1] + 2, { v: 0 });
  P.add('ice_pillar', st[0] - 5, st[1] - 2); P.add('ice_pillar', st[0] + 5, st[1] - 2);
  // cabin
  P.add('cabin_snow', ...SPOTS.cabin, { text: 'lore.fg_cabin' }); P.reserve(SPOTS.cabin[0] - 3, SPOTS.cabin[1] - 4, 7, 6);
  P.add('snowman', 48, 29); P.add('campfire', 41, 29); P.add('crate', 48, 24); P.add('barrel', 49, 25, { dx: 2 });
  P.add('lantern_post', 40, 26); P.add('sign', 38, 24, { text: 'sign.fg_cabin' });
  // mine
  P.add('mine_entrance', ...SPOTS.mine, { to: 'mine:frostglass:1', zone: 'frostglass' }); P.reserve(SPOTS.mine[0] - 2, SPOTS.mine[1] - 2, 5, 4);
  P.add('mine_beam', 40, 9); P.add('lantern_post', 46, 11); P.add('sign', 39, 11, { text: 'sign.fg_mine' });
  // summit pass
  P.add('sign', 32, 5, { text: 'sign.fg_pass' }); P.add('lantern_post', 28, 6);
  // arrival + cart
  P.add('cart_station', ...SPOTS.cart); P.reserve(SPOTS.cart[0] - 2, SPOTS.cart[1] - 2, 5, 4);
  // merchant stall by the cart station (opens the hub shop, src/data/shops.js)
  P.add('trade_stall', ...SPOTS.stall, { shop: 'frost_lodge', v: 1 }); P.reserve(SPOTS.stall[0] - 2, SPOTS.stall[1] - 3, 5, 5);
  P.line('rail_h', 10, 37, 14, 37);
  P.add('sign', 29, 38, { text: 'sign.fg_welcome' }); P.add('lantern_post', 25, 38);
  // scatter: snowy pines, rocks, drifts, crystals
  P.scatter([['pine_snow', 1]], { on: '.r', n: 46, minDist: 2.6 });
  P.scatter([['snow_rock', 2], ['rock_big', .5]], { on: '.r', n: 14, minDist: 4 });
  P.scatter([['ice_crystal', 1]], { on: '.r', n: 10, minDist: 5 });
  P.scatter([['snow_drift', 1]], { on: '.', n: 30, minDist: 2.4 });
  P.scatter([['ice_pillar', 1]], { area: { x: 6, y: 8, w: 20, h: 12 }, on: '.r', n: 4, minDist: 4 });
  base = { rows: m.rows(), props: P.list.slice() };
  return base;
}

const NODES = [['silver_ore', 47, 12], ['stone', 39, 7], ['iron_ore', 38, 17], ['sapphire', 49, 8], ['stone', 9, 25], ['silver_ore', 8, 9], ['stone', 22, 7], ['relic_shard', 35, 33]];

export default function frostglass(state) {
  const b = base || build();
  return {
    id: 'frostglass', style: 'frostglass', w: W, h: H, rows: b.rows.slice(), key: KEY, props: b.props.slice(),
    spawns: { default: [27, 39], south: [27, 39], cart: [SPOTS.cart[0], SPOTS.cart[1] + 2], mine: [SPOTS.mine[0], SPOTS.mine[1] + 2], north: [30, 4], cabin: [44, 28], statues: [28, 20] },
    warps: [
      { x: 25, y: 42, w: 5, h: 1, to: 'mosslight', at: 'north' },
      { x: 28, y: 1, w: 5, h: 1, to: 'starfall', at: 'south' },
    ],
    nodes: NODES.map(n => n.slice()),
    markers: [
      { id: 'falls', label: 'area.fg_falls', at: SPOTS.falls }, { id: 'statues', label: 'area.fg_statues', at: SPOTS.statues },
      { id: 'cabin', label: 'area.fg_cabin', at: SPOTS.cabin }, { id: 'mine', label: 'area.fg_mine', at: SPOTS.mine },
      { id: 'pass', label: 'area.fg_pass', at: SPOTS.pass }, { id: 'cart', label: 'area.fg_cart', at: SPOTS.cart },
    ],
    music: 'snow', ambience: 'blizzard', weather: true, tint: { dark: [30, 40, 90], light: [240, 250, 255], scale: 56, amount: .1 },
  };
}
