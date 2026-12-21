// Frostglass Ridge props (atlas group 'zone:frostglass'). Art: src/art/zones/frostglass.js (props) +
// src/art/tiles/frostglass.js (terrain). Anchor = bottom-centre of the placement tile. The art module
// bakes exactly `variants` x `anim.frames` sprites per id from these defs.
// extent = drawn bounds [x, y, w, h] relative to the anchor (culling / spatial index).
export default {
  // --- trees & shrubs -----------------------------------------------------------------------------
  pine_snow:       { variants: 2, foot: [-4, -5, 8, 5], occlude: [-14, -60, 28, 50], extent: [-17, -68, 36, 71] },
  birch_snow:      { variants: 2, foot: [-3, -4, 6, 4], occlude: [-14, -54, 28, 44], anim: { frames: 4, fps: 2 }, extent: [-18, -60, 38, 63] },
  frost_shrub:     { variants: 2, foot: [-6, -5, 12, 5], extent: [-11, -18, 24, 20] },
  // --- ice & rock --------------------------------------------------------------------------------------
  ice_crystal:     { variants: 2, foot: [-5, -4, 10, 4], anim: { frames: 4, fps: 4 }, light: { r: 40, color: '#9ae0ff', intensity: .7, dy: -12 }, extent: [-11, -30, 24, 33] },
  frozen_waterfall:{ foot: [-20, -8, 40, 8], occlude: [-22, -64, 44, 56], anim: { frames: 6, fps: 6 }, light: { r: 50, color: '#bfe8ff', intensity: .4, dy: -30 }, extent: [-27, -74, 54, 77] },
  snow_rock:       { variants: 2, foot: [-8, -6, 16, 6], extent: [-12, -20, 26, 22] },
  ice_pillar:      { foot: [-6, -5, 12, 5], occlude: [-8, -48, 16, 40], extent: [-11, -54, 24, 57] },
  ice_shards:      { variants: 2, decal: true },
  snow_drift:      { variants: 3, decal: true },
  // --- relics & life --------------------------------------------------------------------------------
  frozen_statue:   { foot: [-8, -6, 16, 6], interact: 'lore', prompt: 'prompt.inspect', extent: [-13, -46, 28, 49] },
  snowman:         { foot: [-5, -4, 10, 4], extent: [-11, -30, 24, 32] },
  snow_log:        { foot: [-12, -6, 24, 6], extent: [-15, -16, 32, 18] },
  sled:            { foot: [-10, -6, 20, 6], extent: [-14, -20, 30, 22] },
  // the surveyors' cabin: door in the middle (lore), warm window light, chimney smoke
  cabin_snow:      { foot: [-30, -24, 60, 24], occlude: [-34, -56, 68, 32], interact: 'lore', prompt: 'prompt.inspect', interactRect: [-8, -10, 16, 12],
                     anim: { frames: 4, fps: 3 }, light: { r: 48, color: '#ffbe6a', intensity: .7, flicker: .06, dy: -14 }, extent: [-38, -76, 76, 79] },
};
