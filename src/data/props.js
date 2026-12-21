// Prop registry: static world objects (trees, buildings, rocks, machines, decals).
// Per-zone files in ./props/ export plain objects that are merged here.
//
// Prop def fields (all optional except sprite):
//   sprite: atlas name ('p:<id>'); variants: n  -> sprites 'p:<id>:<v>'
//   anim: {frames, fps}  -> frames 'p:<id>[:<v>].f<n>' (only animated on medium/high)
//   foot: [x, y, w, h]   collision box relative to the anchor (anchor = bottom-centre of
//                        the placement tile: x = tx*16+8, y = ty*16+16). No foot = walkable.
//   solid: false         disable collision even with a foot
//   occlude: [x,y,w,h]   if the player is behind (smaller y) and inside -> sprite fades
//   decal: true          baked flat into the ground chunk (flowers, paths, rugs)
//   shadow: 'xs'|'sm'|'md'|'lg'|'xl'   soft blob shadow (null if the sprite has its own)
//   interact: key        handled by src/systems/interact.js handlers; prompt: i18n key
//   interactRect: [x,y,w,h]  aim area for interaction (default: 18px around anchor)
//   light: {r, color, intensity, flicker, dy}   light source (see lighting)
//   sortBias: px added to y for depth sorting (rugs -1000, roofs +)
//   group: atlas group that bakes the sprite ('props:common' or 'zone:<style>')
import common from './props/common.js';
import greenhaven from './props/greenhaven.js';
import buildings from './props/buildings.js';
import mosslight from './props/mosslight.js';
import emberdeep from './props/emberdeep.js';
import sunscar from './props/sunscar.js';
import frostglass from './props/frostglass.js';
import verdant from './props/verdant.js';
import starfall from './props/starfall.js';
import veinbelow from './props/veinbelow.js';

export const PROPS = {};
for (const [group, set] of [['props:common', common], ['zone:greenhaven', greenhaven], ['zone:greenhaven', buildings], ['zone:mosslight', mosslight], ['zone:emberdeep', emberdeep], ['zone:sunscar', sunscar], ['zone:frostglass', frostglass], ['zone:verdant', verdant], ['zone:starfall', starfall], ['zone:veinbelow', veinbelow]]) {
  for (const id in set) PROPS[id] = { sprite: 'p:' + id, group, ...set[id] };
}
