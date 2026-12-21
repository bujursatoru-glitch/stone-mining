// Zone meta (PRD 5). Surface maps live in src/world/maps/<id>.js; mines are generated
// floors 'mine:<id>:<floor>'. unlock: conditions checked against save flags/tools.
// Each zone needs: distinct tileset (art group 'zone:<style>'), ore table, hazards,
// music/ambience, NPC or lore, and a reason to revisit.
const nm = (id, en) => ({ id, en });
export const ZONES = {
  greenhaven: {
    order: 1, name: nm('Greenhaven', 'Greenhaven'), style: 'greenhaven', music: 'village', ambience: 'village',
    blurb: nm('Desa lembah yang nyaman, kebun, dan tambang tua.', 'Cozy valley village, farm and old quarry.'),
    unlock: null, mine: { floors: 5, style: 'greenhaven', music: 'mine' },
    ores: [['stone', 60, 1, 5], ['coal', 22, 1, 5], ['copper_ore', 20, 1, 5], ['tin_ore', 5, 3, 5], ['amber', 2.2, 3, 5], ['geode', 2, 2, 5]],
    hazards: [], monsters: [['slime', 1, 5]],
  },
  mosslight: {
    order: 2, name: nm('Hutan Mosslight', 'Mosslight Woods'), style: 'mosslight', music: 'forest', ambience: 'forest',
    blurb: nm('Hutan lebat, akar raksasa, dan lubang tambang tersembunyi.', 'Lush forest, giant roots and hidden shafts.'),
    unlock: { flag: 'bridge_repaired' }, mine: { floors: 10, style: 'mosslight', music: 'mine' },
    ores: [['stone', 45, 1, 10], ['copper_ore', 22, 1, 10], ['tin_ore', 18, 1, 10], ['zinc_ore', 6, 4, 10], ['amber', 5, 2, 10], ['jade', 0.6, 7, 10], ['geode', 3, 1, 10], ['fossil_leaf', 1.5, 1, 10]],
    hazards: ['thorns'], monsters: [['slime', 1, 6], ['bat', 3, 10], ['mossling', 5, 10]],
  },
  emberdeep: {
    order: 3, name: nm('Tambang Emberdeep', 'Emberdeep Mine'), style: 'emberdeep', music: 'cave', ambience: 'lava',
    blurb: nm('Gua panas dan mesin tambang tua.', 'Warm caverns and old mining machinery.'),
    unlock: { flag: 'lift_repaired', tool: ['lantern', 1] }, mine: { floors: 20, style: 'emberdeep', music: 'mine_deep', boss: { floor: 20, id: 'ember_golem' } },
    ores: [['stone', 40, 1, 20], ['coal', 18, 1, 20], ['iron_ore', 24, 1, 20], ['sulfur', 12, 1, 20], ['garnet', 4, 5, 20], ['gold_ore', 2.5, 12, 20], ['ruby', 0.7, 14, 20], ['geode', 3, 1, 20], ['star_geode', 0.8, 10, 20]],
    hazards: ['lava', 'steam'], monsters: [['bat', 1, 12], ['ember_slime', 3, 20], ['magma_crab', 8, 20]],
  },
  sunscar: {
    order: 4, name: nm('Lembah Sunscar', 'Sunscar Basin'), style: 'sunscar', music: 'desert', ambience: 'wind',
    blurb: nm('Ngarai kering dan reruntuhan yang terkubur.', 'Dry canyon and buried ruins.'),
    unlock: { flag: 'cartographer_done' }, mine: { floors: 10, style: 'sunscar', music: 'mine' },
    ores: [['stone', 38, 1, 10], ['gold_ore', 20, 1, 10], ['silver_ore', 8, 1, 10], ['citrine', 10, 1, 10], ['ruby', 2.5, 4, 10], ['fossil_shell', 2, 1, 10], ['fossil_bone', 0.8, 5, 10], ['relic_shard', 2.5, 1, 10], ['ancient_coin', 0.5, 6, 10]],
    hazards: ['quicksand', 'heat'], monsters: [['sand_skink', 1, 10], ['dust_wisp', 4, 10]],
  },
  frostglass: {
    order: 5, name: nm('Punggung Frostglass', 'Frostglass Ridge'), style: 'frostglass', music: 'snow', ambience: 'blizzard',
    blurb: nm('Salju, gua es, dan relik yang membeku.', 'Snow, ice caves and frozen relics.'),
    unlock: { flag: 'cold_gear_owned' }, mine: { floors: 15, style: 'frostglass', music: 'mine_deep' },
    ores: [['stone', 36, 1, 15], ['silver_ore', 22, 1, 15], ['iron_ore', 10, 1, 15], ['sapphire', 5, 3, 15], ['diamond', 1.6, 8, 15], ['star_geode', 1.5, 1, 15], ['relic_shard', 1.5, 1, 15]],
    hazards: ['ice', 'cold'], monsters: [['frost_bat', 1, 15], ['ice_golemite', 5, 15]],
  },
  verdant: {
    order: 6, name: nm('Verdant Hollow', 'Verdant Hollow'), style: 'verdant', music: 'biolum', ambience: 'drips',
    blurb: nm('Taman bawah tanah yang berpendar.', 'A bioluminescent underground garden.'),
    unlock: { flag: 'pump_restored' }, mine: { floors: 15, style: 'verdant', music: 'mine_deep' },
    ores: [['stone', 30, 1, 15], ['jade', 10, 1, 15], ['emerald', 6, 1, 15], ['opal', 5, 3, 15], ['mythril_ore', 2.5, 6, 15], ['amber', 6, 1, 15], ['star_geode', 2, 1, 15]],
    hazards: ['spores'], monsters: [['spore_puff', 1, 15], ['vine_lurker', 4, 15]],
  },
  starfall: {
    order: 7, name: nm('Kawah Starfall', 'Starfall Crater'), style: 'starfall', music: 'cosmic', ambience: 'hum',
    blurb: nm('Pecahan meteor dan gravitasi yang aneh.', 'Meteor fragments and strange gravity.'),
    unlock: { flag: 'observatory_decoded' }, mine: { floors: 10, style: 'starfall', music: 'cosmic' },
    ores: [['stone', 26, 1, 10], ['meteorite', 8, 1, 10], ['starstone', 7, 1, 10], ['mythril_ore', 6, 1, 10], ['opal', 4, 1, 10], ['eclipse_ore', 0.25, 6, 10]],
    hazards: ['gravity'], monsters: [['star_mote', 1, 10], ['void_hound', 5, 10]],
  },
  veinbelow: {
    order: 8, name: nm('The Vein Below', 'The Vein Below'), style: 'veinbelow', music: 'ancient', ambience: 'pulse',
    blurb: nm('Kota kuno di bawah tanah dan urat Mythic.', 'An ancient city underground and the Mythic vein.'),
    unlock: { flag: 'chapter7_done' }, mine: { floors: 10, style: 'veinbelow', music: 'ancient', boss: { floor: 10, id: 'deep_warden' } },
    ores: [['stone', 22, 1, 10], ['eclipse_ore', 1.2, 1, 10], ['celestial_core', 0.35, 4, 10], ['mythril_ore', 10, 1, 10], ['diamond', 6, 1, 10], ['ancient_coin', 4, 1, 10], ['relic_shard', 6, 1, 10]],
    hazards: ['pulse'], monsters: [['void_hound', 1, 10], ['warden_shade', 3, 10]],
  },
};
export const ZONE_IDS = Object.keys(ZONES).sort((a, b) => ZONES[a].order - ZONES[b].order);
// ores entries: [itemId, weight, minFloor, maxFloor]. Node HP/hardness from ores.js.
