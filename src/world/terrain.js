// Terrain registry (data only). Zone art modules call defineTerrain() for each terrain
// they paint. Ids are '<zone>.<name>' e.g. 'greenhaven.grass'; maps use local names.
//
// def = {
//   id, priority,             // higher priority terrains overlay their edges onto lower ones
//   variants: [{ w, paint(p, {v, frame}) }],   // 16x16 painters; MUST be seamless/tileable
//   edge: { depth, jitter, rim, shadow, fringe:[colors], fringeDensity },
//   liquid: { frames, fps },  // animated, drawn under the ground chunk (water, lava)
//   wall: { top(p,{v}), face(p,{v}), faceVariants, rim, rimDark, capH },  // solid rock/cliff
//   solid, step ('grass'|'dirt'|'stone'|'sand'|'snow'|'wood'|'water'), tillable, light
// }
export const TERRAINS = new Map();
export const TERRAIN_LIST = [];       // index -> def (index 0 = 'void')
const defaults = { priority: 10, variants: [], solid: false, step: 'dirt', liquid: null, wall: null, edge: null, tillable: false };

export function defineTerrain(def) {
  const d = { ...defaults, ...def };
  if (d.wall) d.solid = true;
  if (d.liquid && d.solid !== false) d.solid = d.solid ?? true;
  if (TERRAINS.has(d.id)) { Object.assign(TERRAINS.get(d.id), d); return TERRAINS.get(d.id); }
  d.index = TERRAIN_LIST.length; TERRAIN_LIST.push(d); TERRAINS.set(d.id, d);
  return d;
}
// Index 0 is the void (outside map / unpainted): drawn as darkness, solid.
defineTerrain({ id: 'void', priority: -1, solid: true, variants: [] });

export const terrainOf = id => TERRAINS.get(id);
export const terrainIndex = id => { const t = TERRAINS.get(id); if (!t) throw new Error('unknown terrain ' + id); return t.index; };
