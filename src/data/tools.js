// Tool & facility progression (PRD 8). Each level lists its stats and the cost to
// reach it from the previous level. Upgrades happen at Edda's forge (tools) or the
// relevant building. names: bilingual.
const nm = (id, en) => ({ id, en });
export const TOOLS = {
  pickaxe: {
    levels: [
      { name: nm('Beliung Kayu', 'Wooden Pickaxe'),   power: 1,  speed: 1.00, tier: 0, cost: null },
      { name: nm('Beliung Tembaga', 'Copper Pickaxe'), power: 2,  speed: 1.08, tier: 1, cost: { coins: 250, items: { copper_bar: 3 } } },
      { name: nm('Beliung Besi', 'Iron Pickaxe'),      power: 3,  speed: 1.16, tier: 2, cost: { coins: 900, items: { iron_bar: 4 } } },
      { name: nm('Beliung Emas', 'Gold Pickaxe'),      power: 5,  speed: 1.25, tier: 3, cost: { coins: 2600, items: { gold_bar: 4, garnet: 2 } } },
      { name: nm('Beliung Mythril', 'Mythril Pickaxe'),power: 8,  speed: 1.36, tier: 4, cost: { coins: 8000, items: { mythril_bar: 3, diamond: 2 } } },
      { name: nm('Beliung Gerhana', 'Eclipse Pickaxe'),power: 13, speed: 1.50, tier: 5, cost: { coins: 20000, items: { eclipse_bar: 2, starstone: 2 } } },
    ],
  },
  backpack: {
    levels: [
      { name: nm('Tas Kain', 'Cloth Pack'), slots: 12, cost: null },
      { name: nm('Tas Kulit', 'Leather Pack'), slots: 18, cost: { coins: 400, items: { rope: 2 } } },
      { name: nm('Tas Penambang', 'Miner’s Pack'), slots: 24, cost: { coins: 1200, items: { copper_bar: 2, rope: 3 } } },
      { name: nm('Tas Ekspedisi', 'Expedition Pack'), slots: 32, cost: { coins: 3500, items: { iron_bar: 3, bat_wing: 6 } } },
      { name: nm('Tas Penjelajah', 'Explorer Pack'), slots: 40, cost: { coins: 8000, items: { silver_bar: 3, frost_shard: 5 } } },
      { name: nm('Tas Legenda', 'Legend Pack'), slots: 48, cost: { coins: 16000, items: { mythril_bar: 1, void_essence: 5 } } },
    ],
  },
  lantern: {
    levels: [
      { name: nm('Lentera Biasa', 'Basic Lantern'), radius: 58, detect: 0, cost: null },
      { name: nm('Lentera Terang', 'Bright Lantern'), radius: 76, detect: 1, cost: { coins: 600, items: { copper_bar: 2, coal: 10 } } },
      { name: nm('Lentera Deepglow', 'Deepglow Lantern'), radius: 96, detect: 2, cost: { coins: 3000, items: { silver_bar: 2, glowcap: 5 } } },
      { name: nm('Lentera Pencari Bintang', 'Starfinder Lantern'), radius: 118, detect: 3, cost: { coins: 12000, items: { starstone: 2, opal: 2 } } },
    ],
  },
  sword: {
    levels: [
      { name: nm('Pedang Berkarat', 'Rusty Sword'), dmg: 3, cost: null },
      { name: nm('Pedang Tembaga', 'Copper Sword'), dmg: 5, cost: { coins: 300, items: { copper_bar: 2 } } },
      { name: nm('Pedang Besi', 'Iron Sword'), dmg: 8, cost: { coins: 1100, items: { iron_bar: 3 } } },
      { name: nm('Pedang Mythril', 'Mythril Sword'), dmg: 13, cost: { coins: 7000, items: { mythril_bar: 2, ruby: 1 } } },
      { name: nm('Pedang Gerhana', 'Eclipse Sword'), dmg: 20, cost: { coins: 18000, items: { eclipse_bar: 1, celestial_core: 1 } } },
    ],
  },
  hoe: { levels: [
    { name: nm('Cangkul', 'Hoe'), area: 1, cost: null },
    { name: nm('Cangkul Tembaga', 'Copper Hoe'), area: 3, cost: { coins: 500, items: { copper_bar: 2 } } },
    { name: nm('Cangkul Besi', 'Iron Hoe'), area: 5, cost: { coins: 1500, items: { iron_bar: 2 } } },
  ] },
  can: { levels: [
    { name: nm('Penyiram', 'Watering Can'), area: 1, cost: null },
    { name: nm('Penyiram Tembaga', 'Copper Can'), area: 3, cost: { coins: 500, items: { copper_bar: 2 } } },
    { name: nm('Penyiram Besi', 'Iron Can'), area: 5, cost: { coins: 1500, items: { iron_bar: 2 } } },
  ] },
  boots: { levels: [
    { name: nm('Sandal', 'Sandals'), speed: 0, cost: null },
    { name: nm('Sepatu Kulit', 'Leather Boots'), speed: 0.08, cost: { coins: 700, items: { bat_wing: 4 } } },
    { name: nm('Sepatu Angin', 'Windstep Boots'), speed: 0.15, cost: { coins: 4000, items: { silver_bar: 1, frost_shard: 4 } } },
  ] },
};
// Facilities upgraded at their buildings.
export const FACILITIES = {
  lift: { levels: [
    { name: nm('Lift Rusak', 'Broken Lift'), cost: null },
    { name: nm('Lift Diperbaiki', 'Repaired Lift'), cost: { coins: 200, items: { lift_gear: 1, stone: 20 } } },
    { name: nm('Lift Diperkuat', 'Reinforced Lift'), cost: { coins: 1500, items: { iron_bar: 4, plank: 10 } } },
    { name: nm('Lift Ekspres', 'Express Lift'), cost: { coins: 6000, items: { gold_bar: 3, ember_core: 6 } } },
  ] },
  furnace: { levels: [
    { name: nm('Tungku Batu', 'Stone Furnace'), speed: 1.0, slots: 1, cost: null },
    { name: nm('Tungku Tembaga', 'Copper Furnace'), speed: 1.4, slots: 2, cost: { coins: 500, items: { copper_bar: 3, stone: 30 } } },
    { name: nm('Tungku Besi', 'Iron Furnace'), speed: 1.9, slots: 3, cost: { coins: 2000, items: { iron_bar: 4, ember_core: 3 } } },
    { name: nm('Tungku Mutakhir', 'Advanced Furnace'), speed: 2.6, slots: 4, cost: { coins: 7000, items: { gold_bar: 3, mythril_bar: 1 } } },
  ] },
  workshop: { levels: [
    { name: nm('Meja Dasar', 'Basic Bench'), cost: null },
    { name: nm('Meja Presisi', 'Precision Bench'), cost: { coins: 1800, items: { iron_bar: 3, plank: 15 } } },
    { name: nm('Tempa Relik', 'Relic Forge'), cost: { coins: 9000, items: { mythril_bar: 2, relic_shard: 6 } } },
  ] },
  home: { levels: [
    { name: nm('Rumah Terbengkalai', 'Neglected House'), storage: 0, cost: null },
    { name: nm('Rumah Diperbaiki', 'Repaired House'), storage: 24, cost: { coins: 800, items: { plank: 20, stone: 40 } } },
    { name: nm('Rumah Diperluas', 'Expanded House'), storage: 48, cost: { coins: 5000, items: { plank: 40, iron_bar: 4 } } },
    { name: nm('Rumah Impian', 'Dream House'), storage: 72, cost: { coins: 15000, items: { gold_bar: 4, opal: 2 } } },
  ] },
};
