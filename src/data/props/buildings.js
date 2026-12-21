// Greenhaven buildings (atlas group 'zone:greenhaven'). Owner: ART buildings agent (art in src/art/objects/buildings.js).
// Anchor = bottom-centre of the facade, directly under the door, so the door, the anchor and the
// interaction rect line up. foot = collision box, occlude = fade-when-behind box (roofs/canopy),
// extent = drawn bounds [x,y,w,h] relative to the anchor (culling / spatial index).
// The art module bakes exactly `variants` x `anim.frames` sprites per id from these defs.
const door = { interact: 'door', prompt: 'prompt.enter', interactRect: [-8, -10, 16, 12] };
const warmLight = (dy, r = 40, intensity = 0.5, dx = 0) => ({ r, color: '#ffc070', intensity, flicker: 0.05, dy, dx });
export default {
  // house variant = state.fac.home (0 cabin, 1 cottage, 2 two storeys + workshop, 3 grand house)
  house_player:  { variants: 4, foot: [-44, -26, 88, 26], occlude: [-50, -98, 100, 72], extent: [-56, -104, 112, 110], ...door, light: warmLight(-16, 46, 0.5) },
  forge:         { foot: [-40, -26, 92, 26], occlude: [-46, -86, 92, 60], extent: [-52, -88, 110, 94], anim: { frames: 4, fps: 6 }, interact: 'shop', prompt: 'prompt.forge', interactRect: [-10, -10, 20, 12], light: { r: 56, color: '#ff8a40', intensity: 0.8, flicker: 0.12, dy: -12, dx: 25 } },
  general_store: { foot: [-42, -26, 84, 26], occlude: [-48, -82, 96, 56], extent: [-54, -84, 110, 90], interact: 'shop', prompt: 'prompt.shop', interactRect: [-10, -10, 20, 12], light: warmLight(-14, 44, 0.45, -18) },
  museum:        { foot: [-50, -28, 100, 28], occlude: [-54, -88, 108, 60], extent: [-57, -92, 114, 100], interact: 'museum', prompt: 'prompt.museum', interactRect: [-10, -10, 20, 12] },
  cartographer:  { foot: [-32, -26, 66, 26], occlude: [-40, -88, 80, 62], extent: [-46, -90, 92, 96], interact: 'npc_home', prompt: 'prompt.visit', interactRect: [-8, -10, 16, 12], light: warmLight(-18, 38, 0.4) },
  greenhouse:    { foot: [-38, -26, 76, 26], occlude: [-42, -64, 84, 38], extent: [-47, -76, 94, 82], interact: 'greenhouse', prompt: 'prompt.enter', interactRect: [-8, -10, 16, 12] },
  bram_house:    { foot: [-32, -26, 64, 26], occlude: [-38, -80, 76, 54], extent: [-44, -82, 92, 88], interact: 'npc_home', prompt: 'prompt.visit', interactRect: [-8, -10, 16, 12], light: warmLight(-20, 38, 0.45, 10) },
  observatory:   { foot: [-32, -18, 64, 18], occlude: [-26, -96, 52, 76], extent: [-39, -104, 78, 112], interact: 'observatory', prompt: 'prompt.inspect', interactRect: [-8, -10, 16, 12], light: warmLight(-40, 34, 0.35) },
  coop:          { foot: [-22, -24, 44, 24], occlude: [-28, -50, 56, 26], extent: [-35, -54, 70, 60], interact: 'coop', prompt: 'prompt.inspect', interactRect: [-8, -10, 16, 12] },
  barn:          { foot: [-32, -26, 64, 26], occlude: [-40, -88, 80, 62], extent: [-45, -90, 90, 96], interact: 'barn', prompt: 'prompt.inspect', interactRect: [-8, -10, 16, 12] },
  windmill:      { foot: [-16, -14, 32, 14], occlude: [-46, -110, 92, 92], extent: [-50, -112, 100, 118], anim: { frames: 6, fps: 5 } },
};
