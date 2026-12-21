// The Vein Below props (atlas group 'zone:veinbelow'; art in src/art/zones/veinbelow.js).
// Anchor = feet (bottom-centre of the placement tile). See src/data/props.js for fields.
export default {
  ancient_pillar:    { variants: 2, foot: [-7, -6, 14, 6], occlude: [-9, -62, 18, 54], extent: [-10, -64, 20, 66] },
  ancient_statue:    { foot: [-10, -7, 20, 7], occlude: [-12, -54, 24, 46], extent: [-13, -54, 26, 56], interact: 'lore', prompt: 'prompt.inspect', light: { r: 26, color: '#ff6aa8', intensity: .5, dx: 7, dy: -50 } },
  ancient_gate:      { foot: [-32, -10, 64, 10], occlude: [-34, -72, 68, 62], extent: [-34, -72, 68, 74], interact: 'gate', prompt: 'prompt.open', anim: { frames: 4, fps: 3 }, light: { r: 56, color: '#ff4a6a', intensity: .7, flicker: .06, dy: -34 } },
  // the gate after the story opens it (sunk into the floor; walk through the arch)
  ancient_gate_open: { foot: [-32, -6, 8, 6], solid: false, occlude: [-34, -72, 68, 60], extent: [-34, -72, 68, 74], light: { r: 52, color: '#ff4a8a', intensity: .6, dy: -12 } },
  vein_crystal:      { variants: 2, foot: [-5, -4, 10, 4], light: { r: 48, color: '#ff4aa8', intensity: .9, dy: -12 }, anim: { frames: 4, fps: 3 } },
  heart_altar:       { foot: [-18, -10, 36, 10], extent: [-20, -42, 40, 44], light: { r: 90, color: '#ff5a4a', intensity: 1, flicker: .1, dy: -32 }, interact: 'altar', prompt: 'prompt.inspect', anim: { frames: 6, fps: 5 } },
  rune_floor:        { variants: 3, decal: true },
  brazier:           { foot: [-5, -4, 10, 4], light: { r: 64, color: '#5af0d8', intensity: .9, flicker: .15, dy: -18 }, anim: { frames: 4, fps: 8 } },
  broken_column:     { variants: 2, foot: [-8, -5, 16, 5] },
  // extra set pieces for richer composition
  ancient_obelisk:   { foot: [-6, -5, 12, 5], occlude: [-7, -46, 14, 38], extent: [-8, -46, 16, 48], anim: { frames: 4, fps: 3 }, light: { r: 30, color: '#58d0bc', intensity: .5, dy: -24 } },
  ancient_urn:       { variants: 2, foot: [-5, -4, 10, 4] },
  vein_tendril:      { variants: 2, decal: true },
};
