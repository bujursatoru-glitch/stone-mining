// The Ancient Threshold — the bottom of Emberdeep's deep tunnel (32x24, style veinbelow, dark).
// A carved antechamber ending at the Ancient Gate (story interaction 'gate'). The gate stays
// sealed until the story opens it (flags.chapter7_done / flags.vein_gate_open); then it has sunk
// into the floor and the passage north leads to The Vein Below.
import { MapCanvas, Props } from '../mapgen/mapkit.js';

const W = 32, H = 24;
const KEY = { '.': 'floor', 't': 'tiles', 'r': 'rubble', 'v': 'vein', '#': 'wall' };
const GX = 16, GY = 6;

let base = null;
function build() {
  const m = new MapCanvas(W, H, '#');
  m.blob(16, 12, 11, 6.5, '.', { seed: 701, rough: .2 });
  m.rect(9, 6, 14, 12, '.');
  m.path([[16, 24], [16, 15]], 3, '.', { seed: 702 });                   // tunnel up from Emberdeep
  m.blob(8, 16, 3, 2, 'r', { seed: 703, rough: .5, only: '.' });
  m.blob(24, 15, 3, 2, 'r', { seed: 704, rough: .5, only: '.' });
  m.rect(13, 6, 7, 12, 't');                                                // carved processional floor
  m.rect(11, 7, 11, 3, 't');
  m.path([[9, 8], [8, 11], [9, 14]], 1, 'v', { seed: 705, only: '.r' });
  m.path([[23, 8], [24, 11], [23, 14]], 1, 'v', { seed: 706, only: '.r' });
  m.frame('#', 1, 1);
  m.rect(14, 22, 5, 2, '.');
  const P = new Props(m, 71);
  P.add('ancient_statue', 10, 10, { text: 'lore.eg_statue' }); P.add('ancient_statue', 22, 10, { text: 'lore.eg_statue2' });
  P.add('brazier', 12, 13); P.add('brazier', 20, 13); P.add('brazier', 12, 8); P.add('brazier', 20, 8);
  for (const [x, y, v] of [[16, 11, 0], [16, 15, 1], [14, 9, 2], [18, 9, 2]]) P.add('rune_floor', x, y, { v });
  P.add('broken_column', 7, 13, { v: 0 }); P.add('broken_column', 25, 12, { v: 1 });
  P.add('vein_crystal', 7, 9, { v: 0 }); P.add('vein_crystal', 25, 9, { v: 1 });
  P.add('mine_beam', 14, 20); P.add('mine_beam', 18, 20); P.add('torch_wall', 14, 18); P.add('torch_wall', 18, 18);
  P.add('sign', 19, 17, { text: 'sign.eg_threshold' });
  P.add('pebbles', 10, 16, { v: 1 }); P.add('pebbles', 22, 17, { v: 0 }); P.add('rock_small', 8, 12, { v: 1 });
  base = { rows: m.rows(), props: P.list.slice() };
  return base;
}

export const gateOpen = state => !!(state && state.flags && (state.flags.chapter7_done || state.flags.vein_gate_open));

export default function emberdeepGate(state) {
  const b = base || build();
  const rows = b.rows.slice(); const props = b.props.slice(); const warps = [{ x: 14, y: 22, w: 4, h: 1, to: 'emberdeep', at: 'deep' }];
  const setCh = (x, y, c) => { rows[y] = rows[y].slice(0, x) + c + rows[y].slice(x + 1); };
  if (gateOpen(state)) {
    // the gate has sunk into the floor: an open, rune-lit passage north
    for (let y = 1; y < GY + 1; y++) for (let x = GX - 2; x <= GX + 1; x++) setCh(x, y, 't');
    props.push(['ancient_pillar', GX - 4, GY, { v: 0 }], ['ancient_pillar', GX + 3, GY, { v: 1 }], ['rune_floor', GX, GY - 1, { v: 0 }], ['rune_floor', GX - 1, GY - 3, { v: 1 }], ['vein_crystal', GX - 3, GY - 2, { v: 1 }], ['vein_crystal', GX + 2, GY - 2, { v: 0 }]);
    warps.push({ x: GX - 2, y: 1, w: 4, h: 1, to: 'veinbelow', at: 'gate' });
  } else {
    props.push(['ancient_gate', GX, GY, { id: 'ancient_gate', to: 'veinbelow', at: 'gate', zone: 'veinbelow' }]);
  }
  return {
    id: 'emberdeep_gate', style: 'veinbelow', parent: 'emberdeep', w: W, h: H, rows, key: KEY, props, warps,
    spawns: { default: [16, 20], entry: [16, 20], gate: [GX, GY + 3] },
    markers: [{ id: 'gate', label: 'area.eg_gate', at: [GX, GY] }],
    dark: true, weather: false, music: 'ancient', ambience: 'pulse', voidColor: '#0a0410',
    tint: { dark: [40, 0, 40], light: [255, 120, 180], scale: 44, amount: .1 },
  };
}
