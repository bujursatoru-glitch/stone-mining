// Mining, drops, mine events, digging, treasure and collection tuning (owner: SYS mining/economy).
// Gameplay code reads every number from here (or balance.js / ores.js / tools.js).
import { ORES } from './ores.js';

const nm = (id, en) => ({ id, en });

export const RARITY_RANK = { common: 0, uncommon: 1, rare: 2, epic: 3, legendary: 4, mythic: 5 };

export const MINING = {
  staminaPerSwing: 2,          // charged on the impact frame
  staminaTooHard: 1,           // a clang on a too-hard rock still tires a little
  staminaLevelCut: 0.03,       // -3% swing cost per mining level
  staminaLevelCutMax: 0.3,
  aimRadius: 14,               // px around the aim point that selects a node
  reachPad: 10,                // extra px beyond BALANCE.reach for the facing check
  // hit feedback (frames of hitstop at 60 Hz, camera trauma 0..1)
  hitstop:      { common: 2, uncommon: 2, rare: 3, epic: 3, legendary: 4, mythic: 4 },
  breakHitstop: { common: 3, uncommon: 3, rare: 4, epic: 5, legendary: 7, mythic: 9 },
  shake:        { common: 0.07, uncommon: 0.08, rare: 0.1, epic: 0.13, legendary: 0.17, mythic: 0.2 },
  breakShake:   { common: 0.12, uncommon: 0.14, rare: 0.18, epic: 0.24, legendary: 0.34, mythic: 0.45 },
  shakePerHardness: 0.015,
  slowmo: { legendary: 0.45, mythic: 1.5 },     // seconds of half-speed after the final hit
  flashTime: 0.09,                              // white flash on the rock
  chips: { common: 4, uncommon: 5, rare: 6, epic: 7, legendary: 8, mythic: 10 },
  debris: { common: 9, uncommon: 10, rare: 12, epic: 14, legendary: 18, mythic: 24 },
  tooHardCooldown: 1.6,                         // seconds between "too hard" toasts
  // drops
  qty: { common: [1, 2], uncommon: [1, 2], rare: [1, 1], epic: [1, 1], legendary: [1, 1], mythic: [1, 1] },
  qtyOverride: { stone: [1, 3], coal: [1, 2] },
  doubleDropPerTier: 0.04,     // chance of +1 per pickaxe tier above the ore hardness
  bonusStoneChance: 0.2,       // ore nodes also crumble into a stone
  bonusGeodeChance: 0.012,     // any node on floor >= 2 may hide a geode
  quality: { fine: 0.12, pristine: 0.025, luckScale: 0.5 },   // collection specimen quality
  // luck: weights of rarer ores are multiplied by (1 + luck * LUCK_WEIGHT[rarity])
  luckWeight: { common: 0, uncommon: 0.4, rare: 1, epic: 1.4, legendary: 1.6, mythic: 1.2 },
  luckPerDetect: 0.06,         // lantern detect level -> luck
  // mining skill (levels from mining xp)
  xpBase: 18, xpExp: 1.55, maxLevel: 30,
  speedPerLevel: 0.01, speedLevelMax: 0.2,
  // pickups
  pickup: { gravity: 560, bounce: 0.42, friction: 0.62, magnetDelay: 0.38, magnetRange: 44, magnetSpeed: 230, collectDist: 7, maxChunks: 4 },
  popupMerge: 0.35,            // seconds: chunks of the same item collected together show one "+n" popup
  ambient: { sparkleEvery: [1.4, 2.6], glintRange: 44, glintCooldown: 9 },
};

// Pick sound family per ore id (the 'impact' frame plays it).
export const PICK_SFX = {
  stone: 'pick_stone', coal: 'pick_stone', sulfur: 'pick_stone', amber: 'pick_gem',
  copper_ore: 'pick_metal', tin_ore: 'pick_metal', zinc_ore: 'pick_metal', iron_ore: 'pick_metal', silver_ore: 'pick_metal',
  gold_ore: 'pick_metal', mythril_ore: 'pick_metal', meteorite: 'pick_metal', eclipse_ore: 'pick_metal',
  garnet: 'pick_gem', citrine: 'pick_gem', ruby: 'pick_gem', sapphire: 'pick_gem', emerald: 'pick_gem', jade: 'pick_gem',
  opal: 'pick_gem', diamond: 'pick_gem', starstone: 'pick_gem', celestial_core: 'pick_gem', heartstone: 'pick_gem',
};
// Gem-type ores (Crystal Bloom boosts these).
export const GEMS = ['amber', 'garnet', 'citrine', 'ruby', 'sapphire', 'emerald', 'jade', 'opal', 'diamond', 'starstone'];

// Nodes that are not plain ores (zone ore tables list some of these; events spawn others).
// drops: [[itemId, weight, qMin, qMax]] rolled once (plus the bonus rules above).
export const SPECIAL_NODES = {
  geode:        { rarity: 'uncommon', hardness: 0, hp: 5,  xp: 4,  rock: 'geode', colors: ['#3a3040', '#6a5a78', '#a890c0', '#e8d8ff'], glow: null, drops: [['geode', 1, 1, 1]] },
  star_geode:   { rarity: 'rare', hardness: 1, hp: 9,  xp: 9,  rock: 'geode', colors: ['#1d1640', '#4a3a90', '#9a8ae0', '#f0e8ff'], glow: '#b0a0ff', drops: [['star_geode', 1, 1, 1]] },
  fossil_leaf:  { rarity: 'uncommon', hardness: 0, hp: 4,  xp: 4,  colors: ['#4a4030', '#7a6a4a', '#b0a070', '#e8dcb0'], glow: null, drops: [['fossil_leaf', 1, 1, 1]] },
  fossil_shell: { rarity: 'rare', hardness: 1, hp: 6,  xp: 7,  colors: ['#5a4a38', '#9a8060', '#d8c098', '#fff0d0'], glow: null, drops: [['fossil_shell', 1, 1, 1]] },
  fossil_bone:  { rarity: 'epic', hardness: 2, hp: 10, xp: 12, colors: ['#5a4a3a', '#a08868', '#e0d0b0', '#fffaf0'], glow: '#ffe8c0', drops: [['fossil_bone', 1, 1, 1]] },
  relic_shard:  { rarity: 'rare', hardness: 1, hp: 6,  xp: 7,  colors: ['#3a2c48', '#6a5080', '#a890c8', '#e8d8ff'], glow: '#c0a0ff', drops: [['relic_shard', 1, 1, 2]] },
  ancient_coin: { rarity: 'epic', hardness: 2, hp: 9,  xp: 12, colors: ['#5a3a10', '#a07020', '#e0b040', '#fff0a0'], glow: '#ffd860', drops: [['ancient_coin', 1, 1, 1]] },
  // Meteor Shower fragments (surface, any zone): soft enough for a starter pickaxe.
  meteor_fragment: { rarity: 'rare', hardness: 0, hp: 7, xp: 10, rock: 'starfall', overlay: 'meteorite', colors: ORES.meteorite.colors, glow: '#ff9050',
    drops: [['stone', 30, 1, 2], ['iron_ore', 26, 1, 3], ['copper_ore', 18, 2, 4], ['gold_ore', 10, 1, 2], ['star_geode', 9, 1, 1], ['geode', 12, 1, 1], ['meteorite', 3, 1, 1]] },
  // Crystal Bloom clusters (mine floors of the bloom zone).
  bloom_crystal: { rarity: 'rare', hardness: 0, hp: 6, xp: 8, rock: null, overlay: 'opal', colors: ORES.opal.colors, glow: '#e0c0ff',
    drops: [['amber', 22, 1, 1], ['garnet', 18, 1, 1], ['citrine', 18, 1, 1], ['jade', 10, 1, 1], ['opal', 6, 1, 1], ['sapphire', 5, 1, 1], ['emerald', 5, 1, 1], ['ruby', 4, 1, 1], ['geode', 12, 1, 2]] },
};

// Mythic protection: after `start` mythic-eligible nodes mined without a mythic, the mythic weight
// ramps linearly up to `maxMult` over the next `ramp` nodes. It only ever raises the odds slightly;
// a Mythic is never guaranteed (see tests/unit/drops.test.mjs).
export const PITY = { ramp: 1200, maxMult: 1.75 };

// Mine lift facility: what the lift can reach (in-mine checkpoints work at every level).
export const LIFT = { checkpointLevel: 0, deepestLevel: 2, anyFloorLevel: 3 };

// Mine events (PRD 7): deterministic per day + save seed, announced in the morning, always optional.
export const MINE_EVENTS = {
  graceDays: 2,                 // no events on the first days (tutorial clarity)
  chance: 0.32,                 // per day
  kinds: {
    rich_vein:       { w: 1.2, icon: 'copper_ore', extraNodes: 0.45, qtyBonus: 1, name: nm('Hari Urat Kaya', 'Rich Vein Day') },
    crystal_bloom:   { w: 1.0, icon: 'opal', gemMult: 3, clusters: [2, 4], name: nm('Mekar Kristal', 'Crystal Bloom') },
    meteor_shower:   { w: 0.8, icon: 'meteorite', fragments: [3, 5], name: nm('Hujan Meteor', 'Meteor Shower') },
    forgotten_cache: { w: 0.8, icon: 'ancient_coin', name: nm('Harta Terlupakan', 'Forgotten Cache') },
  },
  luck: { rich_vein: 0.1, crystal_bloom: 0.15, meteor_shower: 0.05, forgotten_cache: 0.05 },
};

// Treasure: mine chests (refill weekly) and Forgotten Cache loot. Entries [itemId, weight, qMin, qMax].
export const CHEST_LOOT = {
  base: [['coal', 14, 3, 8], ['copper_ore', 12, 4, 9], ['rice_ball', 8, 1, 2], ['geode', 9, 1, 2], ['rope', 6, 1, 3], ['blast_charge', 5, 1, 3], ['fertilizer', 5, 2, 5]],
  greenhaven: [['tin_ore', 8, 2, 4], ['amber', 3, 1, 1], ['baked_potato', 5, 1, 2]],
  mosslight: [['tin_ore', 10, 3, 6], ['zinc_ore', 6, 2, 4], ['glowcap', 7, 1, 3], ['fossil_leaf', 4, 1, 1], ['jade', 1, 1, 1]],
  emberdeep: [['iron_ore', 12, 3, 6], ['sulfur', 8, 2, 5], ['ember_core', 6, 1, 3], ['garnet', 3, 1, 1], ['star_geode', 2, 1, 1]],
  sunscar: [['gold_ore', 10, 2, 4], ['citrine', 6, 1, 2], ['relic_shard', 6, 1, 2], ['fossil_shell', 4, 1, 1], ['ancient_coin', 1, 1, 1]],
  frostglass: [['silver_ore', 10, 2, 5], ['frost_shard', 8, 1, 3], ['sapphire', 3, 1, 1], ['star_geode', 3, 1, 1]],
  verdant: [['jade', 6, 1, 2], ['emerald', 4, 1, 1], ['glowcap', 6, 2, 4], ['amber', 6, 1, 3], ['star_geode', 3, 1, 1]],
  starfall: [['meteorite', 3, 1, 1], ['starstone', 3, 1, 1], ['opal', 4, 1, 1], ['mythril_ore', 4, 1, 2], ['star_geode', 5, 1, 2]],
  veinbelow: [['mythril_ore', 8, 1, 3], ['diamond', 4, 1, 1], ['relic_shard', 8, 1, 3], ['ancient_coin', 4, 1, 2], ['void_essence', 5, 1, 2]],
};
export const CHEST_ROLLS = { mine: [2, 3], cache: [4, 5], cacheCoins: [120, 60] };   // cacheCoins: base + per zone order
export const CHEST_REFILL_DAYS = 7;

// Dig spots (decal 'X' marks): loot per zone; spots regrow after `regrow` days.
export const DIG = {
  regrow: 3,
  loot: {
    base: [['stone', 20, 1, 3], ['geode', 8, 1, 1], ['fertilizer', 8, 1, 3], ['wild_berry', 6, 1, 2]],
    greenhaven: [['copper_ore', 12, 1, 3], ['fossil_leaf', 4, 1, 1]],
    mosslight: [['fossil_leaf', 8, 1, 1], ['amber', 4, 1, 1], ['glowcap', 6, 1, 2]],
    emberdeep: [['sulfur', 8, 1, 3], ['ember_core', 4, 1, 1]],
    sunscar: [['fossil_shell', 8, 1, 1], ['relic_shard', 8, 1, 1], ['fossil_bone', 2, 1, 1], ['ancient_coin', 2, 1, 1]],
    frostglass: [['frost_shard', 8, 1, 2], ['relic_shard', 4, 1, 1]],
    verdant: [['amber', 8, 1, 2], ['jade', 2, 1, 1]],
    starfall: [['star_geode', 6, 1, 1], ['meteorite', 1, 1, 1]],
    veinbelow: [['relic_shard', 10, 1, 2], ['ancient_coin', 4, 1, 1]],
  },
};

// Museum: predictable milestone rewards (PRD 10). n = specimens donated.
export const MUSEUM_MILESTONES = [
  { n: 3,  coins: 300,  items: { fertilizer: 10 } },
  { n: 6,  coins: 600,  items: { crystal_lamp: 1 } },
  { n: 10, coins: 1200, items: { star_geode: 2 } },
  { n: 15, coins: 2500, items: { iron_sprinkler: 2 } },
  { n: 20, coins: 4000, items: { garden_statue: 1 } },
  { n: 25, coins: 7000, items: { auto_smelter: 1 } },
  { n: 29, coins: 15000, items: { ore_sorter: 1 }, title: 'curator_friend' },
];
// Geode cracking (Bram's service; also used by any NPC/UI): weighted results by geode type.
export const GEODE = {
  fee: { geode: 25, star_geode: 60 },
  loot: {
    geode: [['stone', 16, 2, 4], ['coal', 10, 2, 3], ['copper_ore', 10, 2, 4], ['amber', 14, 1, 1], ['garnet', 12, 1, 1], ['citrine', 10, 1, 1], ['jade', 8, 1, 1], ['fossil_leaf', 8, 1, 1], ['opal', 3, 1, 1], ['emerald', 2, 1, 1], ['ruby', 2, 1, 1], ['sapphire', 2, 1, 1]],
    star_geode: [['garnet', 10, 1, 2], ['citrine', 10, 1, 2], ['jade', 10, 1, 1], ['opal', 12, 1, 1], ['ruby', 10, 1, 1], ['sapphire', 10, 1, 1], ['emerald', 10, 1, 1], ['diamond', 6, 1, 1], ['starstone', 3, 1, 1], ['fossil_shell', 6, 1, 1], ['relic_shard', 8, 1, 2]],
  },
};
