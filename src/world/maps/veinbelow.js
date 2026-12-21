// The Vein Below — ancient subterranean city (56x44, style veinbelow, dark).
// South: the opened Ancient Gate (from Emberdeep's threshold). The grand avenue runs north between
// pillars and braziers to the Heart Sanctum (heart altar, glowing vein channels). West: the abyss
// with a narrow causeway to the ruined quarter (statue, lore). East: the mine into the Mythic vein
// and an ancient cart platform.
import { MapCanvas, Props } from '../mapgen/mapkit.js';

const W = 56, H = 44;
const KEY = { '.': 'floor', 't': 'tiles', 'r': 'rubble', 'v': 'vein', '~': 'abyss', '#': 'wall' };
export const SPOTS = { gate: [28, 40], altar: [28, 7], avenue: [28, 24], ruins: [8, 22], mine: [47, 24], cart: [44, 36], stall: [40, 36] };

let base = null;
function build() {
  const m = new MapCanvas(W, H, '.');
  m.frame('#', 3, 5, { seed: 601 });
  m.blob(46, 20, 6, 3.4, '#', { seed: 602, rough: .25 });       // rock above the mine
  m.blob(50, 6, 5, 5, '#', { seed: 603, rough: .3 });
  m.blob(6, 6, 5, 4, '#', { seed: 604, rough: .3 });
  // the abyss: a chasm splitting the west quarter off, crossed by a causeway
  m.path([[14, -1], [15, 8], [13, 16], [15, 26], [13, 34], [15, 45]], 4.2, '~', { seed: 611, rough: .3, wobble: .8 });
  m.blob(40, 30, 3, 2, '~', { seed: 612, rough: .35 });
  for (let x = 9; x <= 20; x++) for (const y of [21, 22]) if (m.get(x, y) === '~') m.set(x, y, 't');
  // ground: rubble where the city collapsed
  m.blob(8, 30, 4, 5, 'r', { seed: 621, rough: .5, only: '.' });
  m.blob(40, 12, 5, 3, 'r', { seed: 622, rough: .5, only: '.' });
  m.blob(22, 34, 4, 2, 'r', { seed: 623, rough: .5, only: '.' });
  // grand avenue (tiles) + sanctum plaza + side streets
  m.rect(26, 11, 5, 33, 't');
  m.blob(28, 8, 7.5, 4.2, 't', { seed: 631, rough: .15 });
  m.path([[30, 24], [37, 24], [44, 25.5], [47, 25.6]], 2, 't', { seed: 632, rough: .1 });
  m.path([[26, 22], [21, 21.5], [9, 21.5]], 2, 't', { seed: 633, rough: .1, straight: true });
  m.path([[30, 33], [37, 35], [44, 37.5]], 1.8, 't', { seed: 634, rough: .1 });
  m.blob(8, 21, 4, 3.4, 't', { seed: 635, rough: .25, only: '.r' });
  // glowing vein channels around the sanctum (decorative, kept off walkways)
  m.path([[19, 5], [21, 8], [20, 12]], 1, 'v', { seed: 641, only: '.r' });
  m.path([[37, 5], [35, 8], [36, 12]], 1, 'v', { seed: 642, only: '.r' });
  m.path([[23, 14], [21, 17], [22, 19]], 1, 'v', { seed: 643, only: '.r' });
  m.path([[33, 14], [35, 17], [34, 20]], 1, 'v', { seed: 644, only: '.r' });
  m.fillPockets('#~v', SPOTS.gate[0], SPOTS.gate[1], '#');

  const P = new Props(m, 61);
  m.each((x, y, c) => { if ('t~#v'.includes(c)) P.reserve(x, y); return null; });
  // the heart sanctum
  P.add('heart_altar', ...SPOTS.altar, { id: 'heart_altar' }); P.reserve(SPOTS.altar[0] - 2, SPOTS.altar[1] - 2, 5, 3);
  P.add('brazier', 23, 8); P.add('brazier', 33, 8); P.add('brazier', 24, 11); P.add('brazier', 32, 11);
  P.add('vein_crystal', 21, 6, { v: 0 }); P.add('vein_crystal', 35, 6, { v: 1 });
  for (const [x, y, v] of [[26, 6, 0], [30, 6, 1], [28, 10, 2]]) P.add('rune_floor', x, y, { v });
  P.add('sign', 31, 13, { text: 'sign.vb_sanctum' });
  // avenue pillars, braziers and runes
  for (let y = 14; y <= 38; y += 4) { P.add('ancient_pillar', 25, y, { v: (y >> 2) % 2 }); P.add('ancient_pillar', 31, y, { v: (y >> 2) % 2 }); }
  for (const y of [16, 28, 36]) { P.add('brazier', 24, y + 1); P.add('brazier', 32, y + 1); }
  for (let y = 15; y <= 39; y += 6) P.add('rune_floor', 28, y, { v: (y / 6 | 0) % 3 });
  P.add('ancient_statue', 24, 21, { text: 'lore.vb_statue' }); P.add('ancient_statue', 32, 21, { text: 'lore.vb_statue2' });
  P.add('sign', 30, 39, { text: 'sign.vb_welcome' });
  // west ruined quarter across the causeway
  P.add('ancient_statue', SPOTS.ruins[0], SPOTS.ruins[1] - 3, { text: 'lore.vb_ruins' });
  for (const [x, y, v] of [[5, 18, 0], [11, 17, 1], [5, 25, 1], [11, 26, 0], [7, 29, 1]]) P.add('broken_column', x, y, { v });
  P.add('vein_crystal', 4, 21, { v: 1 }); P.add('brazier', 11, 20); P.add('sign', 19, 20, { text: 'sign.vb_causeway' });
  // mine + cart
  P.add('mine_entrance', ...SPOTS.mine, { to: 'mine:veinbelow:1', zone: 'veinbelow' }); P.reserve(SPOTS.mine[0] - 2, SPOTS.mine[1] - 2, 5, 4);
  P.add('brazier', 44, 27); P.add('brazier', 50, 27); P.add('sign', 42, 23, { text: 'sign.vb_mine' });
  P.add('cart_station', ...SPOTS.cart); P.reserve(SPOTS.cart[0] - 2, SPOTS.cart[1] - 2, 5, 4);
  // merchant stall by the cart station (opens the hub shop, src/data/shops.js)
  P.add('trade_stall', ...SPOTS.stall, { shop: 'vein_reliquary', v: 0 }); P.reserve(SPOTS.stall[0] - 2, SPOTS.stall[1] - 3, 5, 5);
  P.line('rail_h', 46, 37, 51, 37);
  // scatter
  P.scatter([['broken_column', 2], ['ancient_pillar', 1]], { on: '.r', n: 14, minDist: 4 });
  P.scatter([['vein_crystal', 1]], { area: (x, y) => [[1, 0], [-1, 0], [0, 1], [0, -1]].some(([i, j]) => '#~v'.includes(m.get(x + i, y + j))), on: '.r', n: 14, minDist: 4 });
  P.scatter([['rune_floor', 1]], { on: '.r', n: 16, minDist: 4 });
  P.scatter([['rock_small', 1], ['pebbles', 2]], { on: '.r', n: 18, minDist: 3 });
  base = { rows: m.rows(), props: P.list.slice() };
  return base;
}

const NODES = [['mythril_ore', 41, 10], ['diamond', 50, 14], ['ancient_coin', 6, 28], ['relic_shard', 4, 15], ['stone', 38, 39], ['mythril_ore', 20, 38], ['eclipse_ore', 9, 33], ['stone', 44, 15]];

export default function veinbelow(state) {
  const b = base || build();
  return {
    id: 'veinbelow', style: 'veinbelow', w: W, h: H, rows: b.rows.slice(), key: KEY, props: b.props.slice(),
    spawns: { default: [28, 40], gate: [28, 40], cart: [SPOTS.cart[0], SPOTS.cart[1] + 2], mine: [SPOTS.mine[0], SPOTS.mine[1] + 2], altar: [28, 10], ruins: [8, 23] },
    warps: [{ x: 26, y: 42, w: 5, h: 1, to: 'emberdeep_gate', at: 'gate' }],
    nodes: NODES.map(n => n.slice()),
    markers: [
      { id: 'sanctum', label: 'area.vb_sanctum', at: SPOTS.altar }, { id: 'avenue', label: 'area.vb_avenue', at: SPOTS.avenue },
      { id: 'ruins', label: 'area.vb_ruins', at: SPOTS.ruins }, { id: 'mine', label: 'area.vb_mine', at: SPOTS.mine },
      { id: 'gate', label: 'area.vb_gate', at: SPOTS.gate },
    ],
    dark: true, weather: false, music: 'ancient', ambience: 'pulse', voidColor: '#0a0410',
    tint: { dark: [40, 0, 40], light: [255, 120, 180], scale: 44, amount: .12 },
  };
}
