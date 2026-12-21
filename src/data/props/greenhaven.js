// Greenhaven props (atlas group 'zone:greenhaven'). Art: src/art/zones/greenhaven.js (nature,
// village decoration) + src/art/tiles/greenhaven.js (terrain). Buildings live in ./buildings.js.
// Anchor = bottom-centre of the placement tile. The art module bakes exactly `variants` x
// `anim.frames` sprites per id from these defs, so names can never drift apart.
// extent = drawn bounds [x,y,w,h] relative to the anchor (culling / spatial index).
const TREE = { foot: [-5, -6, 10, 6], extent: [-26, -66, 52, 70] };
export default {
  // --- trees (canopies fade when the player walks behind them) ---------------------------
  tree_oak:      { ...TREE, variants: 2, occlude: [-22, -58, 44, 44], anim: { frames: 4, fps: 2 } },
  tree_cherry:   { ...TREE, variants: 2, occlude: [-22, -56, 44, 42], anim: { frames: 4, fps: 3 } },
  tree_maple:    { ...TREE, variants: 2, occlude: [-21, -54, 42, 40], anim: { frames: 4, fps: 2 } },
  tree_pine:     { foot: [-4, -5, 8, 5], variants: 2, occlude: [-14, -62, 28, 50], extent: [-16, -66, 32, 70] },
  tree_fruit:    { foot: [-4, -5, 8, 5], occlude: [-16, -42, 32, 30], anim: { frames: 4, fps: 2 }, extent: [-18, -46, 36, 50] },
  bamboo:        { foot: [-6, -4, 12, 4], variants: 2, occlude: [-10, -46, 20, 36], anim: { frames: 4, fps: 2 }, extent: [-12, -48, 24, 50] },
  // --- shrubs, grasses, flowers -------------------------------------------------------
  bush:          { variants: 3, foot: [-7, -6, 14, 6] },
  bush_berry:    { foot: [-7, -6, 14, 6], interact: 'forage', prompt: 'prompt.pick' },
  bush_berry_picked: { foot: [-7, -6, 14, 6] },
  tall_grass:    { variants: 3, anim: { frames: 4, fps: 3 } },
  wildflowers:   { variants: 3, anim: { frames: 4, fps: 2 } },
  fern_clump:    { variants: 2 },
  mushrooms:     { variants: 2 },
  flowers:       { variants: 4, decal: true },
  petals:        { variants: 2, decal: true },
  leaf_litter:   { variants: 2, decal: true },
  // --- rocks & wood -------------------------------------------------------------------
  stepping_stone:{ variants: 3, decal: true },
  mossy_rock:    { variants: 2, foot: [-7, -5, 14, 5] },
  stump:         { foot: [-6, -5, 12, 5] },
  log:           { foot: [-12, -6, 24, 6], extent: [-16, -16, 32, 18] },
  woodpile:      { foot: [-11, -6, 22, 6], extent: [-14, -20, 28, 22] },
  // --- water's edge ------------------------------------------------------------------
  lily_pad:      { variants: 2, decal: true },
  cattail:       { variants: 2, anim: { frames: 4, fps: 2 } },
  // Bridges are 2 tiles wide. Deck decals lie on walkable tiles (terrain `planks` under both deck
  // tiles gives wood footsteps). bridge = east-west span: place one per column on the NORTH deck
  // row (the sprite covers that tile and the one below). bridge_v = north-south span: place one
  // per row on the WEST deck column (covers that tile and the one to its right).
  bridge:        { decal: true, extent: [-8, -16, 16, 34] },
  bridge_v:      { decal: true, extent: [-8, -16, 34, 16] },
  // Broken span pieces stand over water (missing boards are transparent so the river shows
  // through), centred on the 2-tile deck: place on the north deck row with dy: 8 (or on the west
  // deck column with dx: 8 for _v). 3 dilapidation variants; neighbouring tiles differ.
  bridge_broken: { variants: 3, sortBias: -1000, foot: [-8, -16, 16, 16], interact: 'bridge', prompt: 'prompt.repair', extent: [-8, -24, 16, 32] },
  bridge_broken_v: { variants: 3, sortBias: -1000, foot: [-8, -16, 16, 16], interact: 'bridge', prompt: 'prompt.repair', extent: [-16, -16, 32, 16] },
  // --- rice terraces & farm ---------------------------------------------------------------
  terrace_wall:  { variants: 3, foot: [-8, -6, 16, 6] },
  rice_paddy:    { variants: 2, decal: true },
  rice_rack:     { foot: [-14, -4, 28, 4], extent: [-16, -26, 32, 28] },
  hay_bale:      { foot: [-8, -7, 16, 7] },
  scarecrow:     { foot: [-3, -3, 6, 3], extent: [-14, -34, 28, 36] },
  // --- village life ----------------------------------------------------------------
  stone_lantern: { foot: [-4, -4, 8, 4], light: { r: 48, color: '#ffc070', intensity: .8, flicker: .06, dy: -18 }, anim: { frames: 4, fps: 6 } },
  mine_lantern:  { foot: [-2, -3, 4, 3], light: { r: 56, color: '#ffb860', intensity: .85, flicker: .1, dx: 5, dy: -18 }, anim: { frames: 4, fps: 6 }, extent: [-6, -32, 16, 33] },
  mailbox:       { foot: [-3, -3, 6, 3], interact: 'mail', prompt: 'prompt.read' },
  laundry_line:  { foot: [-23, -3, 46, 3], anim: { frames: 4, fps: 3 }, extent: [-26, -30, 52, 32] },
  flower_pot:    { variants: 3, foot: [-4, -3, 8, 3] },
  bench:         { foot: [-10, -5, 20, 5] },
  ore_crate:     { variants: 2, foot: [-8, -8, 16, 8] },
  tool_rack:     { foot: [-10, -4, 20, 4], extent: [-12, -26, 24, 28] },
  rail_bumper:   { foot: [-6, -6, 12, 6] },
};
