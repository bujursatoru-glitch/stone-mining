// Mosslight Woods props (atlas group 'zone:mosslight'). Art: src/art/zones/mosslight.js
// (+ terrain in src/art/tiles/mosslight.js). Anchor = bottom-centre of the placement tile.
// The art module bakes exactly `variants` x `anim.frames` sprites per id from these defs.
// extent = drawn bounds [x, y, w, h] relative to the anchor (culling / spatial index).
export default {
  // --- trees (canopies fade when the player walks behind them) ---------------------------
  tree_giant:     { foot: [-14, -10, 28, 10], occlude: [-44, -104, 88, 100], anim: { frames: 4, fps: 2 }, extent: [-52, -118, 104, 124] },
  tree_moss:      { variants: 2, foot: [-6, -6, 12, 6], occlude: [-24, -62, 48, 56], anim: { frames: 4, fps: 2 }, extent: [-28, -70, 56, 74] },
  // --- undergrowth ------------------------------------------------------------------------
  fern:           { variants: 3, anim: { frames: 4, fps: 3 }, extent: [-11, -16, 22, 17] },
  mushroom_big:   { foot: [-5, -4, 10, 4], light: { r: 44, color: '#7ef0c8', intensity: .7, dy: -14 }, extent: [-12, -30, 24, 31] },
  mushroom_cluster:{ variants: 2, light: { r: 26, color: '#7ef0c8', intensity: .5, dy: -4 }, extent: [-9, -14, 18, 15] },
  glowcap_patch:  { interact: 'forage', prompt: 'prompt.pick', light: { r: 22, color: '#d8ff90', intensity: .6, dy: -4 }, extent: [-11, -14, 22, 15] },
  glow_flower:    { variants: 2, light: { r: 20, color: '#ffe08a', intensity: .5, dy: -6 }, extent: [-9, -19, 18, 20] },
  // --- wood & stone ---------------------------------------------------------------------
  // root_arch: the left root foot is solid, the player walks under the arch
  root_arch:      { foot: [-22, -6, 10, 6], occlude: [-24, -44, 48, 36], anim: { frames: 4, fps: 2 }, extent: [-32, -46, 64, 48] },
  log_moss:       { foot: [-14, -6, 28, 6], extent: [-20, -18, 40, 20] },
  stone_shrine:   { foot: [-10, -6, 20, 6], interact: 'lore', prompt: 'prompt.read', light: { r: 18, color: '#8ef0c8', intensity: .35, dy: -16 }, extent: [-14, -34, 28, 36] },
  boulder_moss:   { foot: [-10, -8, 20, 8], extent: [-13, -20, 26, 22] },
  stump_moss:     { foot: [-6, -5, 12, 5], extent: [-11, -17, 22, 18] },
  // --- ambience ----------------------------------------------------------------------------
  fireflies:      { decal: false, anim: { frames: 4, fps: 5 }, light: { r: 22, color: '#e0ff90', intensity: .4, flicker: .35, dy: -14 }, extent: [-14, -26, 28, 30] },
  hanging_moss:   { anim: { frames: 4, fps: 2 }, extent: [-10, -29, 20, 30] },
  moss_patch:     { variants: 2, decal: true },
  // --- water --------------------------------------------------------------------------
  // rope_bridge: deck decal covering the placement tile and the tile below (place one per column
  // on the north deck row); the ground under it should be walkable (maps use dirt).
  rope_bridge:    { decal: true, extent: [-8, -20, 16, 40] },
  waterfall:      { anim: { frames: 4, fps: 8 }, foot: [-16, -8, 32, 8], light: { r: 40, color: '#a8f0e0', intensity: .3, dy: -16 }, extent: [-20, -34, 40, 46] },
};
