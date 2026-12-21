// Player house interior (style greenhaven: planks floor, housewall walls). Grows with the
// home upgrade level (state.fac.home 0..3): neglected -> repaired -> expanded -> dream house.
// The door gap in the front wall is a warp back to Greenhaven ('home_door' spawn).
const KEY = { 'H': 'housewall', 'p': 'planks' };

function room(w, h, doorX) {
  const rows = [];
  for (let y = 0; y < h; y++) {
    let r = '';
    for (let x = 0; x < w; x++) {
      const wall = y < 2 || y >= h - 2 || x === 0 || x === w - 1;
      const door = (x === doorX || x === doorX + 1) && y === h - 2;
      r += wall && !door ? 'H' : 'p';
    }
    rows.push(r);
  }
  return rows;
}

export default function home(state) {
  const lvl = Math.max(0, Math.min(3, (state && state.fac && state.fac.home) | 0));
  const big = lvl >= 2;
  const w = big ? 20 : 16, h = big ? 13 : 12, dx = big ? 9 : 7;
  const rows = room(w, h, dx);
  const fy = h - 3;                       // last floor row
  const props = [];
  const add = (...p) => props.push(p);
  // sleeping corner (top-left), kitchen (top-right), living area in the middle
  const cx = Math.floor(w / 2);
  add('bed', 2, 3);
  add('window_light', 5, 2); add('window_light', w - 6, 2);
  add('kitchen', w - 3, 2);
  add('rug', cx, 6, { dy: 6 });            // table sits on the living-room rug
  add('table', cx, 6);
  add('rug', dx, fy, { dx: 8 });           // doormat centred on the 2-tile door gap
  // the storage box is always here: at level 0 it is the broken one that asks for repairs
  add('storage_box', 5, 3, { id: 'home' });
  add('shelf', cx, 2);
  if (lvl === 0) {
    // neglected: dusty crates, an old barrel, a bit of fallen plaster
    add('crate', 2, fy); add('crate', 3, fy - 1, { dx: 4 }); add('barrel', w - 2, fy);
    add('pebbles', w - 5, fy - 1, { v: 2 });
  } else {
    add('barrel', w - 2, fy); add('crate', 2, fy);
  }
  if (lvl >= 2) {
    add('shelf', 13, 2, { dx: -8 }); add('table', 4, fy - 1); add('rug', 4, fy - 1, { dy: 6 });
    add('crate', w - 2, fy - 2);
  }
  if (lvl >= 3) {
    add('rug', w - 4, fy - 2); add('barrel', 2, fy - 2); add('window_light', 8, 2, { dx: -8 });
  }
  return {
    id: 'home', style: 'greenhaven', parent: 'greenhaven', w, h, rows, key: KEY, props,
    spawns: { default: [3, 5], door: [dx, h - 3], bed: [3, 5] },
    warps: [{ x: dx, y: h - 2, w: 2, h: 1, to: 'greenhaven', at: 'home_door' }],
    music: 'farm', ambience: null, weather: false, tint: false, voidColor: '#140d0c', facing: 'up', interior: true,
    markers: [],
  };
}
