// Verdant Hollow props (atlas group 'zone:verdant'; also used by the flooded shaft under
// Mosslight and by the verdant mine floors). Art: src/art/zones/verdant.js (+ terrain in
// src/art/tiles/verdant.js). Anchor = bottom-centre of the placement tile. The art module bakes
// exactly `variants` x `anim.frames` sprites per id from these defs.
// extent = drawn bounds [x, y, w, h] relative to the anchor (culling / spatial index).
export default {
  // --- glowing flora ------------------------------------------------------------------------
  glow_tree:      { variants: 2, foot: [-6, -6, 12, 6], occlude: [-24, -62, 48, 52], light: { r: 56, color: '#5af0c0', intensity: .7, dy: -30 }, anim: { frames: 4, fps: 2 }, extent: [-30, -72, 60, 76] },
  giant_flower:   { foot: [-6, -5, 12, 5], occlude: [-16, -46, 36, 38], light: { r: 36, color: '#ff9ae0', intensity: .6, dx: 4, dy: -30 }, anim: { frames: 4, fps: 3 }, extent: [-20, -50, 40, 52] },
  biolum_mushroom:{ variants: 2, foot: [-4, -3, 8, 3], light: { r: 32, color: '#60e0ff', intensity: .7, dy: -10 }, extent: [-11, -22, 22, 24] },
  pod_plant:      { variants: 2, foot: [-5, -4, 10, 4], light: { r: 18, color: '#c8ff70', intensity: .3, dy: -10 }, extent: [-12, -22, 24, 24] },
  glow_grass:     { variants: 2, anim: { frames: 4, fps: 3 }, extent: [-8, -13, 16, 14] },
  // vine_curtain: place on the open tile just below a rock face; vines hang over the face
  vine_curtain:   { anim: { frames: 4, fps: 3 }, occlude: [-12, -40, 24, 36], light: { r: 20, color: '#86f6dc', intensity: .3, dy: -6 }, extent: [-14, -44, 28, 46] },
  // --- crystals & rock -----------------------------------------------------------------------
  crystal_green:  { variants: 2, foot: [-5, -4, 10, 4], light: { r: 36, color: '#40ff90', intensity: .7, dy: -10 }, anim: { frames: 4, fps: 4 }, extent: [-11, -24, 22, 26] },
  stalagmite_glow:{ variants: 2, foot: [-5, -4, 10, 4], extent: [-10, -32, 20, 34] },
  root_pillar:    { foot: [-8, -6, 16, 6], occlude: [-16, -60, 32, 50], anim: { frames: 4, fps: 2 }, extent: [-18, -60, 36, 64] },
  // --- machines ----------------------------------------------------------------------------
  // ancient_pump: variant 0 = broken, 1 = restored. Maps may pass {v}; otherwise the art module
  // picks it from flags.pump_restored on zone enter (src/art/zones/verdant.js syncPumps).
  ancient_pump:   { variants: 2, foot: [-20, -14, 40, 14], occlude: [-22, -54, 44, 40], interact: 'pump', prompt: 'prompt.inspect', interactRect: [-22, -16, 44, 18], anim: { frames: 4, fps: 6 }, extent: [-26, -58, 52, 62] },
  // --- hazards & water ------------------------------------------------------------------------
  spore_cloud:    { anim: { frames: 4, fps: 4 }, light: { r: 26, color: '#b0ff90', intensity: .25, flicker: .2, dy: -10 }, extent: [-20, -24, 40, 32] },
  lily_glow:      { variants: 2, decal: true },
};
