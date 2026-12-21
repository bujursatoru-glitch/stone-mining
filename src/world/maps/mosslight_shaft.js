// The Flooded Shaft — an old drainage shaft under Mosslight Woods (30x26, style verdant, dark).
// The ancient pump (story interaction 'pump') sits on a stone landing. Until it is restored
// (flags.pump_restored) the lower passage is flooded; afterwards the water is gone, leaving wet
// loam and puddles, and the way down to Verdant Hollow opens.
import { MapCanvas, Props } from '../mapgen/mapkit.js';

const W = 30, H = 26;
const KEY = { '.': 'moss', 'l': 'loam', '=': 'path', '~': 'water', 'c': 'crystal_floor', '#': 'wall', 'f': 'floor' };
const PUMP = [9, 12];

let base = null;
function build() {
  const m = new MapCanvas(W, H, '#');
  m.path([[15, 0], [15, 5], [14, 9], [15, 13], [16, 18], [15, 22], [15, 26]], 4.4, 'f', { seed: 801, rough: .25, wobble: .7 });
  m.blob(15, 11, 8, 4, 'f', { seed: 802, rough: .25 });
  m.blob(16, 19, 8, 4, 'f', { seed: 803, rough: .25 });
  m.blob(11, 9, 4, 2, '.', { seed: 804, rough: .5, only: 'f' });
  m.blob(20, 12, 3, 2, '.', { seed: 805, rough: .5, only: 'f' });
  m.rect(6, 10, 7, 4, '=');                                                // pump landing
  m.path([[15, 1], [15, 6], [12, 10]], 1.6, '=', { seed: 806, only: 'f.' });
  m.frame('#', 1, 1);
  for (let x = 13; x <= 16; x++) for (let y = 0; y <= 1; y++) m.set(x, y, 'f');
  for (let x = 13; x <= 16; x++) for (let y = H - 2; y < H; y++) m.set(x, y, 'f');
  const P = new Props(m, 81);
  P.add('ancient_pump', ...PUMP, { id: 'mosslight_pump', zone: 'verdant' });
  P.add('sign', 13, 13, { text: 'sign.ms_pump' });
  P.add('mine_beam', 12, 3); P.add('mine_beam', 18, 3); P.add('mine_beam', 11, 7); P.add('mine_beam', 19, 8);
  P.add('torch_wall', 12, 1); P.add('torch_wall', 18, 2);
  P.add('vine_curtain', 9, 8); P.add('vine_curtain', 21, 9); P.add('vine_curtain', 22, 16);
  P.add('biolum_mushroom', 20, 10, { v: 0 }); P.add('biolum_mushroom', 8, 15, { v: 1 }); P.add('biolum_mushroom', 22, 13, { v: 1 });
  P.add('crystal_green', 21, 12, { v: 0 }); P.add('pod_plant', 18, 14, { v: 1 });
  P.add('crate', 7, 10, { dx: -2 }); P.add('barrel', 12, 11, { dx: 2 });
  base = { rows: m.rows(), props: P.list.slice() };
  return base;
}

export const pumpRestored = state => !!(state && state.flags && state.flags.pump_restored);

export default function mosslightShaft(state) {
  const b = base || build();
  const rows = b.rows.slice(); const props = b.props.slice();
  const setCh = (x, y, c) => { rows[y] = rows[y].slice(0, x) + c + rows[y].slice(x + 1); };
  const warps = [{ x: 13, y: 1, w: 4, h: 1, to: 'mosslight', at: 'shaft' }];
  if (pumpRestored(state)) {
    for (let y = 15; y < H - 1; y++) for (let x = 1; x < W - 1; x++) if (rows[y][x] === 'f' && ((x * 7 + y * 11) % 13) < 3) setCh(x, y, 'l');
    for (const [x, y] of [[12, 18], [19, 20], [17, 16]]) setCh(x, y, '~');            // puddles left behind
    props.push(['lily_glow', 19, 20, { v: 0 }], ['biolum_mushroom', 11, 20, { v: 0 }], ['biolum_mushroom', 20, 22, { v: 1 }], ['sign', 17, 22, { text: 'sign.ms_down' }]);
    warps.push({ x: 13, y: H - 2, w: 4, h: 1, to: 'verdant', at: 'shaft' });
  } else {
    // the flood: dark water fills the lower shaft
    for (let y = 15; y < H; y++) for (let x = 0; x < W; x++) if (rows[y][x] === 'f' || rows[y][x] === '.') setCh(x, y, '~');
    props.push(['lily_glow', 15, 18, { v: 1 }], ['lily_glow', 18, 21, { v: 0 }]);
  }
  return {
    id: 'mosslight_shaft', style: 'verdant', parent: 'mosslight', w: W, h: H, rows, key: KEY, props, warps,
    spawns: { default: [15, 3], top: [15, 3], bottom: [15, H - 4], pump: [PUMP[0], PUMP[1] + 1] },
    markers: [{ id: 'pump', label: 'area.ms_pump', at: PUMP }],
    dark: true, weather: false, music: 'biolum', ambience: 'drips', voidColor: '#04100c',
    tint: { dark: [10, 30, 50], light: [160, 255, 220], scale: 40, amount: .1 },
  };
}
