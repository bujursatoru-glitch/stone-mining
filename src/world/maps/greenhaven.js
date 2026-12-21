// Greenhaven — mountain-valley mining village (hub). 84x64 tiles.
// Layout (tiles): old quarry cut into the northern mountains (mine entrance + Mara's sealed lift),
// observatory hill NE above a stone ledge, village square in the centre (store, forge, museum,
// notice board, well), cartographer by the west canyon road (-> Sunscar), Bram's house under the
// quarry, homestead SW (player house, farm plot, coop, barn, greenhouse, shipping bin), terraced
// fields SE, and the river along the east with the broken bridge (-> Mosslight).
// The map is a function of state: bridge (flags.bridge_repaired), lift (flags.lift_repaired),
// house variant (fac.home).
import { MapCanvas, Props, noise } from '../mapgen/mapkit.js';

const W = 84, H = 64;
const KEY = { '.': 'grass', ',': 'dirt', '=': 'path', 'o': 'cobble', 's': 'soil', '_': 'sand', '#': 'cliff', '~': 'water', 'f': 'floor', 'p': 'planks' };
const GROUND = '.,_';           // natural ground for vegetation
const BRIDGE_Y = [33, 34];
const BRIDGE_X = [64, 68];             // deck columns (river width on the bridge rows)

// --- landmarks (anchor tiles; buildings anchor at the bottom-centre of the facade) ---
export const SPOTS = {
  store: [35, 22], forge: [46, 22], museum: [57, 27], cartographer: [14, 27], bram: [22, 17],
  house: [19, 43], greenhouse: [9, 40], coop: [30, 46], barn: [31, 55], windmill: [59, 41],
  observatory: [63, 9], well: [40, 28], board: [44, 26], cart: [40, 36], mine: [36, 4], lift: [45, 4],
  bin: [23, 45], mailbox: [16, 45], furnace: [12, 45], workbench: [9, 46],
};
export const FARM = { x: 5, y: 49, w: 17, h: 8 };

let base = null;
function build() {
  const m = new MapCanvas(W, H, '.');
  // ---------------- terrain ----------------
  // northern mountains (organic), thicker in the middle where the quarry is cut in
  m.frame('#', 3, 6, { sides: 'n', seed: 11 });
  m.frame('#', 2, 4, { sides: 'w', seed: 12 });
  m.frame('#', 1, 3, { sides: 's', seed: 13 });
  m.frame('#', 1, 3, { sides: 'e', seed: 14 });
  m.blob(40, 6, 17, 9, '#', { seed: 21, rough: .15 });          // quarry rock mass
  m.blob(20, 4, 9, 5, '#', { seed: 22, rough: .3 });             // NW shoulder
  m.blob(6, 10, 5, 7, '#', { seed: 23, rough: .3 });
  // the quarry pit (rock floor with dirt and gravel), ramp to the south
  m.blob(40, 8, 11.5, 4.6, 'f', { seed: 31, rough: .18 });
  m.blob(33, 10, 3, 1.5, ',', { seed: 32, rough: .5, only: 'f' });
  m.blob(47, 10.5, 2.4, 1.2, ',', { seed: 33, rough: .5, only: 'f' });
  m.path([[40, 11], [40.5, 13], [41, 16], [41, 19]], 3.2, '=', { seed: 34, rough: .15 });
  m.path([[36, 6], [40, 6.2], [45, 6]], 1.2, ',', { seed: 35, only: 'f' });
  // observatory hill: ledge (2 tiles) along its south side, stairs at x 59-60
  m.rect(53, 3, 20, 11, '.', { only: '#' });
  m.path([[53, 14.5], [60, 14.8], [66, 14.2], [72, 15.5]], 2.2, '#', { seed: 41, rough: .1, straight: true });
  m.rect(52, 4, 2, 12, '#');
  m.rect(59, 13, 2, 4, '=');
  m.path([[59.5, 13], [61, 10.5], [63, 10.5]], 1.6, '=', { seed: 42 });
  m.blob(63, 11, 3.2, 1.6, ',', { seed: 43, rough: .5, only: '.' });
  // river from the NE mountains down to the south edge
  const river = [[76, -2], [75.5, 5], [73, 12], [69, 19], [66.5, 26], [66, 33.5], [66.5, 40], [68, 48], [70.5, 56], [72, 66]];
  m.path(river, 5.4, '~', { seed: 51, rough: .22, wobble: .6 });
  m.path([[75.5, -2], [75, 4]], 4, '~', { seed: 52 });
  // sandy banks on the inner bends
  m.each((x, y, c) => {
    if (c !== '.' || x < 55) return null;
    let near = false; for (let j = -2; j <= 2 && !near; j++) for (let i = -2; i <= 2; i++) if (m.get(x + i, y + j) === '~') { near = true; break; }
    return near && noise(x, y, 55, 4) > .52 ? '_' : null;
  });
  // village square (cobble) + roads
  m.blob(40, 28.6, 6.4, 3.9, 'o', { seed: 61, rough: .22 });
  m.path([[35, 23.4], [36.5, 25.5], [38, 26]], 1.6, 'o', { seed: 62, rough: .2 });              // store doorstep
  m.path([[46, 23.4], [44.5, 25.5], [43, 26]], 1.6, 'o', { seed: 62, rough: .2 });              // forge doorstep
  m.path([[40, 23.5], [40, 25]], 2, 'o', { seed: 62, rough: 0 });
  m.path([[47, 29.5], [53, 29], [57, 28.6], [62, 31.5], [64, 33.5]], 2.4, '=', { seed: 63, wobble: .3 });  // east road -> bridge
  m.rect(54, 28, 7, 1, 'o');                                              // museum forecourt
  m.path([[68, 33.5], [74, 33.5], [80, 33], [84, 33]], 2.4, '=', { seed: 64, wobble: .4 });            // east bank road -> Mosslight
  m.path([[32, 29], [24, 30.5], [16, 31], [8, 32], [0, 32]], 2.3, '=', { seed: 65, wobble: .5 });       // west canyon road -> Sunscar
  // bridge crossing: the river keeps its full width on the two deck rows, both roads meet the banks
  for (const y of BRIDGE_Y) {
    for (let x = BRIDGE_X[0]; x <= BRIDGE_X[1]; x++) m.set(x, y, '~');
    for (const x of [BRIDGE_X[0] - 2, BRIDGE_X[0] - 1, BRIDGE_X[1] + 1, BRIDGE_X[1] + 2]) m.set(x, y, '=');
  }
  m.path([[14, 28], [15, 30]], 1.4, '=', { seed: 66 });
  m.path([[37, 32], [34, 36], [28, 39], [22, 43], [19, 44.6]], 2, '=', { seed: 67, wobble: .4 });        // square -> homestead
  m.path([[40, 33], [40, 37.5]], 2, '=', { seed: 68 });                                               // square -> cart station
  m.path([[25, 41], [29, 45.4], [30, 47.4]], 1.4, '=', { seed: 69 });                                  // -> coop
  m.path([[27, 41], [33, 49], [32, 55.5]], 1.4, '=', { seed: 70, wobble: .3 });                        // -> barn
  m.path([[41, 18], [30, 18.5], [22, 18.5]], 1.4, '=', { seed: 71, wobble: .3 });                      // -> Bram
  m.path([[44, 33], [47, 37], [52, 39.5], [58, 41.2]], 1.6, '=', { seed: 72, wobble: .3 });            // -> terraces
  m.path([[9, 41.5], [13, 43], [17, 44.6]], 1.4, '=', { seed: 73 });                                   // -> greenhouse
  // canyon mouth on the west edge: rock outcrops either side of the road
  m.blob(3, 26, 4, 3.5, '#', { seed: 75, rough: .3 });
  m.blob(3, 38, 4.5, 4, '#', { seed: 76, rough: .3 });
  m.blob(6, 32, 4, 2.2, ',', { seed: 77, rough: .5, only: '.' });
  // terraced fields SE (three terraces stepped by stone ledges, stairs offset like a zig-zag)
  m.path([[44, 45.5], [52, 45.2], [62, 45.6]], 2, '#', { seed: 81, rough: 0, straight: true });
  m.path([[43, 52.5], [52, 52.2], [63, 52.6]], 2, '#', { seed: 82, rough: 0, straight: true });
  m.rect(55, 44, 2, 3, '=');
  m.rect(47, 51, 2, 3, '=');
  for (const y of [41, 43]) m.rect(46, y, 9, 1, 's');
  for (const y of [48, 50]) m.rect(50, y, 11, 1, 's');
  for (const y of [55, 57]) m.rect(45, y, 12, 1, 's');
  m.path([[56, 43], [56, 47], [52, 49.6], [48, 50], [48, 54], [52, 56]], 1, '=', { seed: 83 });
  // homestead: farm plot (bare tillable dirt), worn yard
  m.rect(FARM.x, FARM.y, FARM.w, FARM.h, ',');
  m.blob(19, 45.5, 5, 1.6, ',', { seed: 91, rough: .5, only: '.' });
  m.blob(11, 45, 3.2, 1.6, ',', { seed: 92, rough: .5, only: '.' });
  m.blob(32, 50.5, 4, 2, ',', { seed: 93, rough: .5, only: '.' });
  // worn dirt where people stand (shop fronts, cart station)
  m.blob(40, 37.5, 4, 1.4, ',', { seed: 94, rough: .4, only: '.' });
  m.blob(22, 19, 3, 1.2, ',', { seed: 95, rough: .4, only: '.' });
  m.blob(14, 28.6, 3, 1.2, ',', { seed: 96, rough: .4, only: '.' });
  // small pond by the homestead
  m.blob(4.5, 58.5, 3, 2.2, '~', { seed: 97, rough: .3 });
  m.blob(5, 57, 4.2, 3, '_', { seed: 98, rough: .3, only: '.' });

  m.fillPockets('#', SPOTS.house[0], SPOTS.house[1] + 2, '#');

  // ---------------- props ----------------
  const P = new Props(m, 7);
  const S = SPOTS;
  // keep roads, plaza and building fronts clear of random scatter
  m.each((x, y, c) => { if ('=o~#fs'.includes(c)) P.reserve(x, y); return null; });
  P.reserve(FARM.x - 1, FARM.y - 1, FARM.w + 2, FARM.h + 2);
  // buildings (reserve their whole drawn area + a doorstep)
  const bld = (type, [x, y], opts, rw = 3, rh = 5) => { P.add(type, x, y, opts); P.reserve(x - rw, y - rh, rw * 2 + 1, rh + 2); };
  bld('general_store', S.store, { shop: 'general', npc: 'wira' });
  bld('forge', S.forge, { shop: 'forge', npc: 'edda' });
  bld('museum', S.museum, null, 4, 5);
  bld('cartographer', S.cartographer, { npc: 'niko' });
  bld('bram_house', S.bram, { npc: 'bram' });
  bld('greenhouse', S.greenhouse, { fac: 'greenhouse' }, 3, 4);
  bld('coop', S.coop, { fac: 'coop' }, 2, 3);
  bld('barn', S.barn, { fac: 'barn' }, 3, 4);
  bld('windmill', S.windmill, null, 2, 5);
  bld('observatory', S.observatory, null, 2, 6);
  // village square furniture
  P.add('well', ...S.well);
  P.add('notice_board', ...S.board);
  P.add('cart_station', ...S.cart, { travel: true }); P.reserve(S.cart[0] - 2, S.cart[1] - 2, 5, 4);
  P.line('rail_h', 30, 37, 37, 37); P.line('rail_h', 43, 37, 50, 37);
  P.add('minecart', 50, 37, { dx: 2 });
  for (const [x, y] of [[33, 25], [47, 25], [33, 32], [47, 32], [53, 30], [28, 30], [40, 20], [57, 33]]) P.add('lantern_post', x, y);
  P.add('stone_lantern', 51, 28); P.add('stone_lantern', 51, 31);
  for (const [x, y] of [[34, 31], [35, 31], [45, 31], [46, 31]]) P.add('flowers', x, y, { v: (x + y) % 4 });
  P.add('crate', 38, 23, { dx: -4 }); P.add('barrel', 39, 23, { dx: 2 }); P.add('barrel', 49, 23);
  P.add('anvil', 49, 24, { dx: -2 }); P.add('crate', 31, 24);
  P.add('tree_cherry', 31, 27, { v: 0 }); P.add('tree_cherry', 50, 26, { v: 1 }); P.add('tree_cherry', 37, 34, { v: 1 }); P.add('tree_cherry', 44, 34, { v: 0 });
  P.add('bush', 49, 28, { v: 0 }); P.add('bush', 30, 30, { v: 2 });
  // signs (bilingual texts in src/i18n/strings/zones.js)
  P.add('sign', 38, 33, { text: 'sign.gh_square' });
  P.add('sign', 43, 17, { text: 'sign.gh_quarry' });
  P.add('sign', 29, 37, { text: 'sign.gh_homestead' });
  P.add('sign', 61, 31, { text: 'sign.gh_bridge' });
  P.add('sign', 9, 30, { text: 'sign.gh_canyon' });
  P.add('sign', 61, 17, { text: 'sign.gh_observatory' });
  P.add('sign', 42, 38, { text: 'sign.gh_cart' });
  P.add('sign', 54, 41, { text: 'sign.gh_terraces' });
  // ---- quarry ----
  P.reserve(27, 2, 26, 11);                      // no random scatter inside the pit
  P.add('mine_entrance', ...S.mine, { to: 'mine:greenhaven:1', zone: 'greenhaven' });
  P.add('lift', ...S.lift, { id: 'mara_lift', to: 'emberdeep', at: 'lift', zone: 'emberdeep' });
  P.add('sign', 33, 5, { text: 'sign.gh_mine' });
  P.add('mine_beam', 31, 6); P.add('mine_beam', 49, 7);
  P.line('rail_h', 38, 6, 43, 6);
  P.add('minecart', 39, 6, { dx: 2 });
  P.add('crate', 30, 10); P.add('crate', 31, 10, { dx: 3 }); P.add('barrel', 30, 11, { dx: 4 });
  P.add('lantern_post', 34, 11); P.add('lantern_post', 47, 11);
  P.add('rock_big', 50, 9, { v: 0 }); P.add('rock_small', 29, 8, { v: 1 }); P.add('rock_small', 45, 12, { v: 0 });
  for (const [x, y] of [[33, 8], [43, 9], [37, 11], [48, 5]]) P.add('pebbles', x, y, { v: (x + y) % 3 });
  // ---- observatory hill ----
  P.add('stone_lantern', 60, 12); P.add('stone_lantern', 66, 11);
  P.add('lantern_post', 58, 17);
  P.scatter([['tree_pine', 3], ['tree_oak', 1, { v: 1 }]], { area: { x: 54, y: 4, w: 6, h: 9 }, n: 6, minDist: 2.2 });
  P.scatter([['tree_pine', 1]], { area: { x: 67, y: 4, w: 5, h: 9 }, n: 4, minDist: 2.2 });
  P.scatter([['flowers', 1]], { area: { x: 55, y: 6, w: 15, h: 7 }, n: 10, minDist: 1.5 });
  P.add('rock_big', 70, 12, { v: 1 });
  // ---- homestead ----
  P.add('house_player', ...S.house, { to: 'home', at: 'door', v: 0 }); P.reserve(S.house[0] - 3, S.house[1] - 5, 7, 7);
  P.add('shipping_bin', ...S.bin);
  P.add('mailbox', ...S.mailbox);
  P.add('furnace', ...S.furnace); P.add('workbench', ...S.workbench);
  P.add('anvil', 14, 46, { dx: 4 });
  P.add('crate', 7, 46); P.add('barrel', 7, 45, { dx: 2 });
  // fence around the farm (gate north, next to the house path)
  const fx0 = FARM.x - 1, fx1 = FARM.x + FARM.w, fy0 = FARM.y - 1, fy1 = FARM.y + FARM.h;
  P.line('fence_h', fx0, fy0, fx1, fy0, null, (x) => x >= 15 && x <= 17);
  P.add('gate', 16, fy0);
  P.line('fence_h', fx0, fy1, fx1, fy1);
  P.line('fence_v', fx0, fy0 + 1, fx0, fy1 - 1); P.line('fence_v', fx1, fy0 + 1, fx1, fy1 - 1);
  P.add('scarecrow', 13, 52); P.reserve(13, 52, 1, 1);
  P.add('tree_fruit', 25, 48); P.add('tree_fruit', 26, 52); P.add('tree_fruit', 24, 56);
  // little orchard behind the house: two offset rows of fruit trees, a bench and wildflowers
  for (const [x, y] of [[12, 36], [15, 36], [18, 36], [13, 39], [16, 39], [19, 39]]) P.add('tree_fruit', x, y, null, { pad: 1 });
  P.add('bench', 22, 38); P.add('flower_pot', 21, 38, { dx: -4 }); P.add('wildflowers', 14, 37); P.add('wildflowers', 17, 40);
  P.add('woodpile', 21, 41);
  P.add('hay_bale', 35, 52); P.add('hay_bale', 36, 53, { dx: 4 }); P.add('hay_bale', 27, 46);
  // paddock fence by the barn
  P.line('fence_h', 35, 57, 41, 57); P.line('fence_v', 41, 54, 41, 56); P.line('fence_h', 37, 53, 41, 53, null, x => x === 38 || x === 39);
  // ---- terraced fields ----
  P.add('scarecrow', 51, 42); P.add('scarecrow', 56, 49); P.add('scarecrow', 50, 56);
  P.add('hay_bale', 59, 47); P.add('hay_bale', 60, 47, { dx: 3 }); P.add('hay_bale', 44, 57);
  P.add('log', 60, 54); P.add('stump', 62, 56);
  for (let x = 45; x <= 61; x += 2) P.add('terrace_wall', x, 46, { dx: 4 }, { reserve: false });
  // ---- river: lily pads, cattails, sandy banks ----
  P.scatter('lily_pad', { on: '~', area: { x: 60, y: 6, w: 16, h: 56 }, n: 26, minDist: 2.5, clear: 1, ignoreOcc: true });
  P.scatter([['cattail', 1]], { area: (x, y) => x > 55 && bankTile(m, x, y), on: '._', n: 26, minDist: 2 });
  P.scatter([['stepping_stone', 1]], { area: { x: 56, y: 36, w: 9, h: 18 }, on: '._', n: 5, minDist: 3 });
  P.scatter('lily_pad', { on: '~', area: { x: 1, y: 55, w: 9, h: 7 }, n: 3, minDist: 2, clear: 0, ignoreOcc: true });
  P.scatter([['cattail', 1]], { area: (x, y) => x < 12 && y > 52 && bankTile(m, x, y), on: '._', n: 5, minDist: 1.5 });
  // ---- trees and vegetation (clusters, never on roads) ----
  const forest = (x, y, w, h, n, mix, md = 2.2) => P.scatter(mix, { area: { x, y, w, h }, n, minDist: md, on: GROUND });
  const MIX_W = [['tree_oak', 3], ['tree_pine', 2], ['tree_cherry', .4]];
  forest(4, 7, 13, 18, 22, MIX_W);                    // west woods
  forest(12, 8, 12, 8, 6, MIX_W);
  forest(24, 12, 6, 6, 4, [['tree_oak', 1], ['tree_pine', 1]]);
  forest(2, 18, 6, 6, 4, [['tree_pine', 1]]);
  forest(71, 16, 12, 16, 16, [['tree_oak', 2], ['tree_pine', 2]], 2);   // east bank forest (Mosslight beyond)
  forest(71, 36, 12, 24, 22, [['tree_oak', 2], ['tree_pine', 2]], 2);
  forest(2, 58, 40, 5, 18, [['tree_oak', 2], ['tree_pine', 2], ['tree_fruit', .3]], 2.4);   // south tree line
  forest(42, 58, 24, 5, 10, [['tree_oak', 2], ['tree_pine', 1]], 2.4);
  forest(23, 31, 10, 6, 5, [['tree_oak', 2], ['tree_cherry', 1]], 3);
  forest(48, 33, 9, 6, 4, [['tree_oak', 2], ['tree_cherry', 1]], 3);
  forest(26, 20, 8, 3, 3, [['tree_cherry', 1], ['tree_oak', 1]], 3);
  forest(52, 17, 12, 8, 5, [['tree_oak', 2], ['tree_cherry', 1]], 3);
  forest(3, 40, 4, 8, 3, [['tree_pine', 1]], 2);
  P.scatter([['bush', 3], ['bush_berry', 1]], { area: { x: 3, y: 8, w: 60, h: 52 }, n: 34, minDist: 3, on: '.' });
  P.scatter([['tall_grass', 1]], { area: { x: 2, y: 6, w: 80, h: 56 }, n: 70, minDist: 1.6, on: '.' });
  P.scatter([['flowers', 1]], { area: { x: 2, y: 6, w: 70, h: 56 }, n: 60, minDist: 1.8, on: '.' });
  P.scatter([['rock_small', 1], ['stump', .6], ['log', .3]], { area: { x: 3, y: 8, w: 66, h: 52 }, n: 14, minDist: 6, on: '.,' });
  P.scatter([['flowers', 1]], { area: { x: 44, y: 40, w: 18, h: 18 }, n: 8, minDist: 2, on: '.' });

  base = { rows: m.rows(), props: P.list.slice(), m };
  return base;
}
function bankTile(m, x, y) {
  if (m.get(x, y) === '~') return false;
  return m.get(x + 1, y) === '~' || m.get(x - 1, y) === '~' || m.get(x, y + 1) === '~' || m.get(x, y - 1) === '~';
}

// Quarry ore nodes (respawn daily; mining system spawns def.nodes)
const NODES = [
  ['stone', 30, 7], ['coal', 32, 7], ['stone', 31, 8], ['copper_ore', 33, 9], ['stone', 35, 10], ['coal', 36, 9], ['stone', 38, 9],
  ['stone', 43, 8], ['stone', 44, 10], ['copper_ore', 45, 9], ['stone', 47, 8], ['coal', 48, 9], ['stone', 34, 7], ['copper_ore', 47, 10],
];

// Tiles of the east bridge deck (water when broken)
export function bridgeTiles(rows) {
  const out = [];
  for (const y of BRIDGE_Y) for (let x = 58; x < 72; x++) if (rows[y][x] === '~') out.push([x, y]);
  return out;
}

export default function greenhaven(state) {
  const b = base || build();
  const flags = (state && state.flags) || {};
  const rows = b.rows.slice();
  const props = b.props.slice();
  const setCh = (x, y, c) => { rows[y] = rows[y].slice(0, x) + c + rows[y].slice(x + 1); };
  // --- the east bridge ---
  const deck = bridgeTiles(b.rows);
  const xs = deck.map(d => d[0]); const bx0 = Math.min(...xs), bx1 = Math.max(...xs);
  if (flags.bridge_repaired) {
    for (const [x, y] of deck) { setCh(x, y, 'p'); if (y === BRIDGE_Y[0]) props.push(['bridge', x, y]); }
  } else {
    // stubs: two deck columns on the west bank, one on the east; the middle span is gone and
    // the broken pieces (over water, blocking) carry the 'bridge' repair interaction
    for (const [x, y] of deck) {
      const stub = x <= bx0 + 1 || x >= bx1;
      if (stub) setCh(x, y, 'p');
      if (y !== BRIDGE_Y[0]) continue;
      if (stub) props.push(['bridge', x, y]);
      else props.push(['bridge_broken', x, y, { id: 'east_bridge', dy: 8, v: (x - bx0) % 3 }]);
    }
    props.push(['sign', bx0 - 2, BRIDGE_Y[1] + 1, { text: 'sign.gh_bridge_broken' }]);
  }
  // --- Mara's lift ---
  const [lx, ly] = SPOTS.lift;
  if (flags.lift_repaired || ((state && state.fac && state.fac.lift) | 0) >= 1) {
    props.push(['lantern_post', lx - 2, ly + 1], ['lantern_post', lx + 2, ly + 1], ['sign', lx + 3, ly + 2, { text: 'sign.gh_lift_open' }]);
  } else {
    props.push(['crate', lx - 2, ly + 1], ['barrel', lx + 2, ly + 1], ['skull_sign', lx + 3, ly + 2], ['sign', lx - 3, ly + 2, { text: 'sign.gh_lift_sealed' }]);
  }
  // --- player house look follows the home upgrade level ---
  const lvl = Math.max(0, Math.min(3, (state && state.fac && state.fac.home) | 0));
  for (let i = 0; i < props.length; i++) if (props[i][0] === 'house_player') props[i] = ['house_player', props[i][1], props[i][2], { ...props[i][3], v: lvl }];
  return {
    id: 'greenhaven', style: 'greenhaven', w: W, h: H, rows, key: KEY, props,
    spawns: {
      default: [SPOTS.house[0], SPOTS.house[1] + 2], home_door: [SPOTS.house[0], SPOTS.house[1] + 1],
      cart: [SPOTS.cart[0], SPOTS.cart[1] + 2], mine: [SPOTS.mine[0], SPOTS.mine[1] + 2], lift: [SPOTS.lift[0], SPOTS.lift[1] + 2],
      east: [79, 33], west: [3, 32], observatory: [SPOTS.observatory[0], SPOTS.observatory[1] + 2], square: [40, 31],
    },
    warps: [
      { x: 82, y: 31, w: 1, h: 4, to: 'mosslight', at: 'west' },
      { x: 1, y: 30, w: 1, h: 4, to: 'sunscar', at: 'east' },
    ],
    nodes: NODES.map(n => n.slice()),
    npcs: [['edda', 46, 24], ['wira', 36, 25], ['ilse', 56, 29], ['niko', 15, 29], ['bram', 23, 19], ['sera', 52, 43]],
    farm: { ...FARM },
    markers: [
      { id: 'square', label: 'area.gh_square', at: [40, 28] }, { id: 'quarry', label: 'area.gh_quarry', at: [40, 8] },
      { id: 'homestead', label: 'area.gh_homestead', at: [18, 47] }, { id: 'observatory', label: 'area.gh_observatory', at: [63, 9] },
      { id: 'terraces', label: 'area.gh_terraces', at: [53, 48] }, { id: 'bridge', label: 'area.gh_bridge', at: [66, 33] },
      { id: 'canyon', label: 'area.gh_canyon', at: [4, 32] }, { id: 'cart', label: 'area.gh_cart', at: [40, 36] },
    ],
    music: 'village', ambience: 'village', weather: true, facing: 'down',
  };
}
