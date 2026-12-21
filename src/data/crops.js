// Crops & homestead tuning (PRD 9). Owner: SYS life. Systems read every number from here.
// CROPS: days = days per growth stage (stages = days.length, then harvestable = ripe stage N).
// regrow: watered days to re-fruit after a harvest (0 = single harvest). seasons: when it grows
// outdoors (a greenhouse zone ignores seasons). yield: [min, max] items per harvest.
export const CROPS = {
  turnip:        { seasons: ['spring'], days: [1, 1, 2], regrow: 0, yield: [1, 1] },
  potato:        { seasons: ['spring'], days: [1, 2, 2, 1], regrow: 0, yield: [1, 2] },
  strawberry:    { seasons: ['spring'], days: [1, 2, 2, 2], regrow: 3, yield: [1, 2] },
  corn:          { seasons: ['summer', 'autumn'], days: [2, 2, 3, 3], regrow: 4, yield: [1, 1] },
  tomato:        { seasons: ['summer'], days: [2, 2, 2, 2], regrow: 3, yield: [1, 2] },
  chili:         { seasons: ['summer'], days: [1, 2, 2], regrow: 3, yield: [1, 2] },
  rice:          { seasons: ['summer'], days: [1, 2, 2, 2], regrow: 0, yield: [1, 2] },
  pumpkin:       { seasons: ['autumn'], days: [2, 3, 3, 3], regrow: 0, yield: [1, 1] },
  eggplant:      { seasons: ['autumn'], days: [1, 2, 2, 1], regrow: 4, yield: [1, 1] },
  sweet_potato:  { seasons: ['autumn'], days: [2, 2, 2], regrow: 0, yield: [1, 2] },
  frost_cabbage: { seasons: ['winter'], days: [2, 3, 3], regrow: 0, yield: [1, 1] },
  moonbloom:     { seasons: ['spring', 'summer', 'autumn', 'winter'], days: [2, 3, 3, 4], regrow: 0, yield: [1, 1] },
};
// Seed shop stock by season (Wira's general store).
export const SEED_SHOP = {
  spring: ['turnip_seed', 'potato_seed', 'strawberry_seed'],
  summer: ['corn_seed', 'tomato_seed', 'chili_seed', 'rice_seed'],
  autumn: ['corn_seed', 'pumpkin_seed', 'eggplant_seed', 'sweet_potato_seed'],
  winter: ['frost_cabbage_seed'],
};

// --- farming ----------------------------------------------------------------------------------
export const FARMING = {
  canCapacity: [24, 40, 64],            // watering-can water units by can level (1 unit per tile)
  // tile offsets (relative to the aimed tile, rotated to the facing direction: +y = forward)
  // for each hoe / can level. Level 0 = one tile, 1 = a row of three across, 2 = a 3+2 wedge.
  patterns: [
    [[0, 0]],
    [[-1, 0], [0, 0], [1, 0]],
    [[-1, 0], [0, 0], [1, 0], [0, 1], [-1, 1], [1, 1]],
  ],
  stamina: { till: 2, water: 1, plant: 0.5, harvest: 0, clear: 1.5, refill: 0 },
  revertDays: 3,                        // empty, never-planted tilled soil returns to its terrain after N dry days
  zones: ['greenhaven', 'greenhouse'],  // hubs where the player may till outside def.farm (on soil only)
  placeZones: ['greenhaven', 'home', 'greenhouse'],   // where machines / decor can be placed
  rainKinds: ['rain', 'storm'],         // weather that waters outdoor crops
  // Harvest quality (0 normal, 1 good ★, 2 excellent ★★). care = watered days / growing days.
  quality: { base2: 0.02, fert2: 0.16, care2: 0.12, base1: 0.12, fert1: 0.3, care1: 0.28, perfectCare: 0.95 },
  qualityYield: [0, 1, 2],              // extra items granted by quality tier (quality is yield-based)
  qualityColors: ['#fff8ee', '#cfe0ff', '#ffd866'],
  sprinkler: { sprinkler: 'plus', iron_sprinkler: 'square' },   // plus = 4 adjacent, square = 8 around
  maxTilesPerZone: 600,
};

// --- ranch (coop / barn) ------------------------------------------------------------------------
export const ANIMALS = {
  chicken: { product: 'egg', price: 400, home: 'coop', daysToProduce: 1, speed: 22, sfx: 'cluck', body: 'sm' },
  cow:     { product: 'milk', price: 1200, home: 'barn', daysToProduce: 1, speed: 14, sfx: 'moo', body: 'lg' },
};
const nm = (id, en) => ({ id, en });
// Building levels (state.fac.coop / state.fac.barn). capacity = animals housed; cost to reach the level.
export const RANCH = {
  coop: {
    kind: 'chicken',
    levels: [
      { name: nm('Kandang Ayam Tua', 'Old Coop'), capacity: 2, cost: null },
      { name: nm('Kandang Ayam', 'Coop'), capacity: 4, cost: { coins: 900, items: { plank: 20, stone: 20 } } },
      { name: nm('Kandang Ayam Besar', 'Big Coop'), capacity: 8, cost: { coins: 3200, items: { plank: 40, copper_bar: 4 } } },
    ],
  },
  barn: {
    kind: 'cow',
    levels: [
      { name: nm('Lumbung Tua', 'Old Barn'), capacity: 1, cost: null },
      { name: nm('Lumbung', 'Barn'), capacity: 2, cost: { coins: 1800, items: { plank: 30, stone: 30 } } },
      { name: nm('Lumbung Besar', 'Big Barn'), capacity: 4, cost: { coins: 5200, items: { plank: 50, iron_bar: 3 } } },
    ],
  },
  hayPrice: 8,                // coins per hay unit (feeder stock, shared by coop + barn)
  hayMax: 120,
  hayBundle: 10,
  hayStart: 10,
  grazeSeasons: ['spring', 'summer', 'autumn'],   // animals outside on fair days graze (no hay used)
  heartsMax: 1000,            // friendship points (100 = 1 heart)
  pet: 15, fed: 6, hungry: -20, outsideBonus: 4,
  goodQuality: 600,           // >= this many points: chance of a bonus product
  hours: [390, 1110],         // animals roam outside 06:30–18:30 on fair weather
  names: {
    chicken: ['Pipit', 'Kenari', 'Mentega', 'Bolu', 'Kemiri', 'Gula', 'Kacang', 'Melati', 'Wijen', 'Jahe'],
    cow: ['Mochi', 'Belang', 'Kapas', 'Cokelat', 'Susu', 'Tahu', 'Awan', 'Dadih'],
  },
};
// Roaming yards per building (tiles, Greenhaven). door = tile kept clear in front of the entrance.
export const YARDS = {
  greenhaven: {
    coop: { x: 25, y: 48, w: 10, h: 4, door: [30, 47] },
    barn: { x: 34, y: 54, w: 7, h: 3, door: [31, 56] },
  },
};

// --- pets ---------------------------------------------------------------------------------------
export const PETS = {
  cat: { name: { id: 'Kucing', en: 'Cat' }, perk: 'Kadang menemukan ore kecil di tambang', perkEn: 'Sometimes sniffs out small ore in mines', speed: 92, sfx: 'meow', names: ['Mochi', 'Kuro', 'Oyen', 'Belang', 'Nori', 'Kapuk'] },
  dog: { name: { id: 'Anjing', en: 'Dog' }, perk: 'Menggonggong saat monster mendekat', perkEn: 'Barks when monsters approach', speed: 100, sfx: 'bark', names: ['Kopi', 'Bento', 'Brownie', 'Jago', 'Pepper', 'Tempe'] },
};
export const PET_TUNING = {
  strayDay: 2,                // stray cat + dog appear near the homestead from this day (or flag pet_offer)
  followGap: 20, catchUp: 64, teleport: 200,
  sitAfter: 3.5, sleepAfter: 16,
  pet: 25, heartsMax: 1000,
  findChance: 0.5,            // chance per day that the pet finds something (when hearts >= findHearts)
  findHearts: 100,
  // things a pet may dig up on the surface (weights) / sniff out in mines (cat perk)
  finds: [['wild_berry', 5], ['stone', 3], ['fertilizer', 3], ['copper_ore', 2], ['coal', 2], ['amber', 0.3]],
  mineFinds: [['copper_ore', 4], ['coal', 3], ['tin_ore', 2], ['iron_ore', 1.5], ['amber', 0.3]],
  barkRange: 96,
};
// Foraging (bush_berry / glowcap_patch props): item, seasons it bears, regrow days.
export const FORAGE = {
  bush_berry: { item: 'wild_berry', q: [1, 3], seasons: ['spring', 'summer', 'autumn'], regrow: 2, emptySprite: 'p:bush' },
  glowcap_patch: { item: 'glowcap', q: [1, 2], seasons: null, regrow: 3 },
};

// --- greenhouse (state.fac.greenhouse: 0 = ruined, 1 = restored) ----------------------------------
// Restoring needs a cost; growing inside needs the 'greenhouse' interior map (seasons ignored).
export const GREENHOUSE = {
  repair: { coins: 2500, items: { plank: 30, copper_bar: 4, stone: 40 } },
  map: 'greenhouse', at: 'door',
};
// Tips on the farm (cooldowns so hints never spam).
export const FARM_HINTS = { cooldown: 6 };
