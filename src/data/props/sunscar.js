// Sunscar Basin props (atlas group 'zone:sunscar'). Art: src/art/zones/sunscar.js (props) +
// src/art/tiles/sunscar.js (terrain). Anchor = bottom-centre of the placement tile. The art module
// bakes exactly `variants` x `anim.frames` sprites per id from these defs.
// extent = drawn bounds [x, y, w, h] relative to the anchor (culling / spatial index); sprites carry
// their own long low-sun shadows, so no engine blob shadow is used.
export default {
  // --- desert flora ---------------------------------------------------------------------
  cactus:          { variants: 3, foot: [-4, -4, 8, 4], extent: [-12, -40, 30, 43] },
  dead_tree:       { foot: [-4, -4, 8, 4], occlude: [-16, -44, 32, 36], extent: [-22, -54, 50, 57] },
  dune_grass:      { variants: 2, anim: { frames: 4, fps: 3 }, extent: [-9, -18, 18, 20] },
  desert_shrub:    { variants: 2, anim: { frames: 4, fps: 2 }, foot: [-5, -4, 10, 4], extent: [-11, -16, 26, 18] },
  palm:            { variants: 2, foot: [-4, -4, 8, 4], occlude: [-22, -62, 44, 46], anim: { frames: 4, fps: 2 }, extent: [-28, -68, 60, 71] },
  oasis_reeds:     { variants: 2, anim: { frames: 4, fps: 3 }, extent: [-9, -24, 18, 26] },
  // --- rock & ruins -----------------------------------------------------------------------
  sandstone_pillar:{ foot: [-8, -6, 16, 6], occlude: [-10, -56, 20, 48], extent: [-14, -64, 40, 67] },
  ruin_column:     { variants: 2, foot: [-6, -5, 12, 5], occlude: [-8, -48, 16, 40], extent: [-14, -54, 36, 57] },
  ruin_wall:       { foot: [-16, -6, 32, 6], occlude: [-18, -32, 36, 26], extent: [-20, -36, 48, 39] },
  // the right-hand pier has collapsed to a knee-high stump, so only the left pier blocks movement
  ruin_arch:       { foot: [-24, -6, 10, 6], occlude: [-26, -52, 52, 44], extent: [-28, -58, 64, 61] },
  giant_skull:     { foot: [-16, -8, 32, 8], interact: 'lore', prompt: 'prompt.inspect', extent: [-30, -36, 64, 39] },
  obelisk:         { foot: [-6, -5, 12, 5], occlude: [-8, -60, 16, 52], interact: 'lore', prompt: 'prompt.read', anim: { frames: 4, fps: 3 },
                     light: { r: 34, color: '#ffc860', intensity: .5, flicker: .04, dy: -52 }, extent: [-12, -70, 36, 73] },
  statue_head:     { foot: [-12, -7, 24, 7], extent: [-20, -30, 46, 33] },
  clay_pots:       { variants: 2, foot: [-7, -5, 14, 5], extent: [-11, -20, 26, 23] },
  // --- ground decals ---------------------------------------------------------------------------
  sand_ripple:     { variants: 3, decal: true },
  bones:           { variants: 3, decal: true },
  // --- the dig camp ------------------------------------------------------------------------------
  dig_camp:        { foot: [-16, -10, 32, 10], occlude: [-18, -34, 36, 24], extent: [-26, -42, 58, 45], interact: 'shop', prompt: 'prompt.merchant', interactRect: [-12, -12, 24, 14],   // Sunscar Bazaar (PROP_SHOP)
                     light: { r: 40, color: '#ffc070', intensity: .6, flicker: .08, dx: 7, dy: -16 } },
};
