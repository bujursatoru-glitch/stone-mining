// Emberdeep — underground cavern camp (56x44, style emberdeep, dark). Reached by Mara's
// repaired lift from the Greenhaven quarry. North: lift landing + cart platform. West: Mara's
// last camp (lore). East: the old drill and conveyor works (lore). Middle: a lava river with two
// rock crossings. SE: Emberdeep mine entrance. SW: the deep tunnel down to the Ancient Threshold
// (the sealed gate to The Vein Below).
import { MapCanvas, Props } from '../mapgen/mapkit.js';

const W = 56, H = 44;
const KEY = { '.': 'floor', 'a': 'ash', 'r': 'rock', '=': 'path', '~': 'lava', '#': 'wall', 'c': 'cliff' };
export const SPOTS = { lift: [28, 7], cart: [19, 8], camp: [10, 15], drill: [44, 14], mine: [43, 34], deep: [9, 41] };

let base = null;
function build() {
  const m = new MapCanvas(W, H, '.');
  m.frame('#', 3, 6, { seed: 101 });
  m.blob(28, 1, 14, 4, '#', { seed: 102, rough: .2 });
  m.blob(4, 30, 5, 7, '#', { seed: 103, rough: .3 });
  m.blob(52, 8, 5, 6, '#', { seed: 104, rough: .3 });
  m.blob(44, 30, 7, 3.4, '#', { seed: 105, rough: .2 });       // rock mass above the mine entrance
  m.blob(26, 36, 4, 3, '#', { seed: 106, rough: .35 });
  m.blob(30, 15, 2.4, 2, '#', { seed: 107, rough: .4 });       // pillar rocks
  m.blob(52, 40, 6, 5, '#', { seed: 108, rough: .3 });
  // ground: ash drifts and bare rock shelves
  m.blob(12, 15, 7, 5, 'a', { seed: 111, rough: .5, only: '.' });
  m.blob(44, 15, 8, 5, 'r', { seed: 112, rough: .5, only: '.' });
  m.blob(28, 10, 7, 3.2, 'r', { seed: 113, rough: .3, only: '.' });
  m.blob(16, 32, 8, 4, 'a', { seed: 114, rough: .5, only: '.' });
  m.blob(38, 37, 6, 3, 'a', { seed: 115, rough: .5, only: '.' });
  // lava river (west -> east) with two natural rock crossings
  m.path([[-1, 21], [8, 22.5], [16, 21.5], [24, 24], [32, 23.5], [40, 25.5], [48, 24], [57, 26]], 3.2, '~', { seed: 121, rough: .3, wobble: .6 });
  for (const cx of [17, 38]) for (let y = 15; y < 32; y++) for (let x = cx - 1; x <= cx + 1; x++) if (m.get(x, y) === '~') m.set(x, y, 'r');
  // trodden paths between the landmarks
  m.path([[28, 9], [24, 12], [18, 17], [17, 22], [15, 28], [12, 34], [9, 42]], 1.8, '=', { seed: 131, wobble: .4, only: '.ar' });
  m.path([[28, 9], [34, 12], [38, 18], [38, 23], [40, 29], [43, 35]], 1.8, '=', { seed: 132, wobble: .4, only: '.ar' });
  m.path([[22, 9], [16, 12], [12, 16]], 1.4, '=', { seed: 133, only: '.ar' });
  m.path([[33, 11], [40, 13], [44, 15]], 1.4, '=', { seed: 134, only: '.ar' });
  // the deep tunnel opening (SW) through the wall frame
  m.path([[9, 36], [9, 44]], 2.4, '=', { seed: 135 });
  // a raised rock ledge behind the drill (cliff wall feel)
  m.path([[38, 6], [44, 6.5], [50, 8]], 2, 'c', { seed: 136, straight: true });
  m.fillPockets('#c~', SPOTS.lift[0], SPOTS.lift[1] + 2, '#');

  const P = new Props(m, 23);
  m.each((x, y, c) => { if ('=~#c'.includes(c)) P.reserve(x, y); return null; });
  // lift landing
  P.add('lift', ...SPOTS.lift, { id: 'mara_lift', to: 'greenhaven', at: 'lift', zone: 'greenhaven' }); P.reserve(SPOTS.lift[0] - 2, SPOTS.lift[1] - 1, 5, 3);
  P.add('mine_scaffold', 24, 6); P.add('mine_scaffold', 32, 6);
  P.add('lantern_post', 25, 9); P.add('lantern_post', 31, 9);
  P.add('sign', 30, 10, { text: 'sign.ed_landing' });
  P.add('cart_station', ...SPOTS.cart); P.reserve(SPOTS.cart[0] - 2, SPOTS.cart[1] - 2, 5, 4);
  P.line('rail_h', 8, 9, 17, 9); P.add('minecart', 9, 9, { dx: 4 });
  // Mara's camp
  P.add('mara_camp', ...SPOTS.camp, { text: 'lore.ed_mara_camp' });
  P.add('tent', 7, 12); P.add('campfire', 12, 18);
  P.add('crate', 14, 13); P.add('crate', 15, 14, { dx: 3 }); P.add('barrel', 6, 16);
  P.add('lantern_post', 9, 18); P.add('sign', 15, 17, { text: 'sign.ed_camp' });
  // old machinery
  P.add('old_drill', ...SPOTS.drill, { text: 'lore.ed_drill' });
  for (let x = 38; x <= 47; x++) P.add('conveyor', x, 18);
  P.add('gear_wheel', 49, 12); P.add('gear_wheel', 40, 11);
  P.add('ore_pile', 48, 17, { dx: 4 }); P.add('ore_pile', 37, 17);
  P.add('mine_scaffold', 48, 14);
  P.add('lantern_post', 41, 16); P.add('sign', 36, 14, { text: 'sign.ed_works' });
  // lava crossings: warning signs and glowing lava rocks
  P.add('skull_sign', 15, 19); P.add('skull_sign', 40, 21);
  P.add('sign', 19, 19, { text: 'sign.ed_lava' });
  // mine entrance
  P.add('mine_entrance', ...SPOTS.mine, { to: 'mine:emberdeep:1', zone: 'emberdeep' }); P.reserve(SPOTS.mine[0] - 2, SPOTS.mine[1] - 2, 5, 4);
  P.add('mine_beam', 39, 34); P.add('mine_beam', 47, 34); P.add('lantern_post', 46, 36); P.add('sign', 40, 36, { text: 'sign.ed_mine' });
  // deep tunnel
  P.add('mine_beam', 7, 38); P.add('mine_beam', 11, 38); P.add('torch_wall', 7, 35); P.add('sign', 12, 36, { text: 'sign.ed_deep' });
  // scatter: lava rocks along the river, crystals against walls, steam vents, rubble
  const nearLava = (x, y) => [[1, 0], [-1, 0], [0, 1], [0, -1], [2, 0], [-2, 0], [0, 2], [0, -2]].some(([i, j]) => m.get(x + i, y + j) === '~');
  const nearWall = (x, y) => [[1, 0], [-1, 0], [0, 1], [0, -1]].some(([i, j]) => m.get(x + i, y + j) === '#');
  P.scatter([['lava_rock', 1]], { area: (x, y) => nearLava(x, y), on: '.ar', n: 12, minDist: 3 });
  P.scatter([['steam_vent', 1]], { area: (x, y) => nearLava(x, y), on: '.ar', n: 6, minDist: 6 });
  P.scatter([['crystal_red', 1]], { area: (x, y) => nearWall(x, y), on: '.ar', n: 14, minDist: 4 });
  P.scatter([['rock_small', 2], ['rock_big', 1], ['ore_pile', .5]], { area: (x, y) => nearWall(x, y), on: '.ar', n: 14, minDist: 4 });
  P.scatter([['pebbles', 1]], { on: '.ar', n: 30, minDist: 2 });
  // wall torches on north wall faces (warm pools of light around the camp)
  const faces = []; m.each((x, y, c) => { if (c === '#' && m.get(x, y + 1) && '.ar='.includes(m.get(x, y + 1)) && m.get(x, y - 1) === '#') faces.push([x, y]); return null; });
  const lit = []; for (const [x, y] of faces) { if (lit.some(([a, b]) => (a - x) ** 2 + (b - y) ** 2 < 49)) continue; lit.push([x, y]); P.add('torch_wall', x, y, null, { reserve: false }); }
  base = { rows: m.rows(), props: P.list.slice() };
  return base;
}

const NODES = [['iron_ore', 34, 8], ['coal', 21, 12], ['stone', 6, 20], ['sulfur', 47, 20], ['iron_ore', 50, 18], ['stone', 33, 30], ['coal', 22, 29], ['sulfur', 30, 39], ['stone', 46, 38], ['iron_ore', 18, 38]];

export default function emberdeep(state) {
  const b = base || build();
  return {
    id: 'emberdeep', style: 'emberdeep', w: W, h: H, rows: b.rows.slice(), key: KEY, props: b.props.slice(),
    spawns: {
      default: [SPOTS.lift[0], SPOTS.lift[1] + 2], lift: [SPOTS.lift[0], SPOTS.lift[1] + 2], cart: [SPOTS.cart[0], SPOTS.cart[1] + 2],
      mine: [SPOTS.mine[0], SPOTS.mine[1] + 2], deep: [9, 39], camp: [11, 17],
    },
    warps: [{ x: 7, y: 42, w: 4, h: 1, to: 'emberdeep_gate', at: 'entry' }],
    nodes: NODES.map(n => n.slice()),
    markers: [
      { id: 'lift', label: 'area.ed_landing', at: SPOTS.lift }, { id: 'camp', label: 'area.ed_camp', at: SPOTS.camp },
      { id: 'works', label: 'area.ed_works', at: SPOTS.drill }, { id: 'lava', label: 'area.ed_lava', at: [28, 24] },
      { id: 'mine', label: 'area.ed_mine', at: SPOTS.mine }, { id: 'deep', label: 'area.ed_deep', at: SPOTS.deep },
    ],
    dark: true, weather: false, music: 'cave', ambience: 'lava', voidColor: '#140806',
    tint: { dark: [40, 10, 20], light: [255, 170, 90], scale: 40, amount: .12 },
  };
}
