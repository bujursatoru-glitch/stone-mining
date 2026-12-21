// Emberdeep props (atlas group 'zone:emberdeep'; art in src/art/zones/emberdeep.js).
// Anchor = feet (bottom-centre of the placement tile). See src/data/props.js for fields.
export default {
  mine_scaffold:  { foot: [-16, -6, 32, 6], occlude: [-18, -52, 36, 44], extent: [-18, -54, 36, 56], light: { r: 40, color: '#ffc070', intensity: .7, flicker: .1, dx: -8, dy: -37 } },
  lava_rock:      { variants: 2, foot: [-8, -6, 16, 6], light: { r: 30, color: '#ff6a20', intensity: .6, flicker: .08, dy: -6 } },
  steam_vent:     { anim: { frames: 6, fps: 8 }, interact: null, extent: [-11, -34, 22, 34] },
  crystal_red:    { variants: 2, foot: [-5, -4, 10, 4], light: { r: 40, color: '#ff4a5a', intensity: .8, dy: -10 }, anim: { frames: 4, fps: 3 } },
  old_drill:      { foot: [-18, -10, 36, 10], occlude: [-22, -48, 46, 38], extent: [-22, -48, 46, 50], interact: 'lore', prompt: 'prompt.inspect' },
  conveyor:       { anim: { frames: 4, fps: 6 }, sortBias: -1000 },
  ore_pile:       { foot: [-8, -5, 16, 5] },
  tent:           { foot: [-16, -10, 32, 10], occlude: [-18, -30, 36, 22], extent: [-19, -30, 38, 32], interact: 'shop', prompt: 'prompt.merchant', interactRect: [-12, -12, 24, 14] },   // Miners' Camp shop (PROP_SHOP)
  gear_wheel:     { foot: [-10, -6, 20, 6], anim: { frames: 4, fps: 3 } },
  mara_camp:      { foot: [-12, -7, 24, 7], interact: 'lore', prompt: 'prompt.inspect', light: { r: 34, color: '#ffc070', intensity: .6, flicker: .1, dx: 10, dy: -16 } },
  // extra set pieces for richer composition (maps may place these freely)
  basalt_columns: { variants: 2, foot: [-11, -6, 22, 6], occlude: [-13, -39, 26, 32], extent: [-13, -40, 26, 41] },
  magma_seep:     { foot: [-6, -5, 12, 5], anim: { frames: 4, fps: 5 }, light: { r: 34, color: '#ff7020', intensity: .75, flicker: .15, dy: -4 } },
  sulfur_crust:   { variants: 2, decal: true },
  steam_pipe:     { foot: [-15, -4, 30, 4] },
};
