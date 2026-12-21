// Starfall props (atlas group 'zone:starfall'; art in src/art/zones/starfall.js).
// Anchor = feet (bottom-centre of the placement tile). See src/data/props.js for fields.
export default {
  meteor_rock:     { variants: 2, foot: [-10, -8, 20, 8], light: { r: 30, color: '#ff9050', intensity: .5, flicker: .06, dy: -8 } },
  star_crystal:    { variants: 2, foot: [-5, -4, 10, 4], light: { r: 46, color: '#d8b0ff', intensity: .8, dy: -12 }, anim: { frames: 4, fps: 4 } },
  floating_rock:   { variants: 2, anim: { frames: 6, fps: 4 }, extent: [-11, -36, 22, 38], light: { r: 22, color: '#9a80f0', intensity: .35, dy: -2 } },
  observatory_ruin:{ foot: [-24, -18, 48, 18], occlude: [-28, -64, 56, 46], extent: [-30, -64, 60, 66], interact: 'lore', prompt: 'prompt.inspect' },
  crater_rock:     { variants: 2, foot: [-8, -6, 16, 6] },
  gravity_well:    { anim: { frames: 6, fps: 6 }, decal: false, sortBias: -1000, extent: [-17, -16, 34, 22], light: { r: 34, color: '#a080ff', intensity: .5, flicker: .1, dy: -5 } },
  star_dust:       { variants: 3, decal: true },
  // extra set pieces for richer composition
  glass_shard:     { variants: 2, foot: [-6, -4, 12, 4] },
  star_lily:       { anim: { frames: 4, fps: 3 }, light: { r: 24, color: '#c9a6f2', intensity: .5, dy: -10 } },
  astral_monolith: { foot: [-7, -5, 14, 5], occlude: [-9, -46, 18, 38], extent: [-9, -46, 18, 48], light: { r: 30, color: '#c9a6f2', intensity: .5, dy: -22 } },
};
