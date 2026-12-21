// Shops & market tuning (owner: SYS mining/economy). Base sell prices live in items.js (`price`);
// buy prices here: explicit `price`, else the item's `buy` (seeds), else round(price × BUY_MULT).
// stock = units per in-game day (null = unlimited). req: {flag, visited, day, season, tool:[key,lvl], fac:[key,lvl]}.
import { SEED_SHOP } from './crops.js';

const nm = (id, en) => ({ id, en });

export const BUY_MULT = 2.5;          // shop markup over the base sell price
export const MARKET = {
  weekDays: 7,                        // demand refreshes every 7 days (day 1, 8, 15, …)
  itemShare: 0.6, catShare: 0.4,      // demand = item noise × itemShare + category trend × catShare (each -1..1)
  step: 0.01,                         // multipliers are rounded to 1%
  logSize: 24,                        // recent transactions kept for validation / debugging
};
// Shops are opened by prop interactions (`interact: 'shop'`, prop.opts.shop or the prop type below),
// NPC dialogue, or the UI. `upgrades` lists the tool keys serviced there (the forge opens the upgrade screen).
export const SHOPS = {
  general: {
    name: nm('Toko Wira', 'Wira’s Shop'), npc: 'wira', zone: 'greenhaven',
    seeds: true,                                      // + SEED_SHOP[current season]
    items: [
      { id: 'fertilizer', stock: 30 }, { id: 'rice_ball', stock: 10 }, { id: 'baked_potato', stock: 6 },
      { id: 'corn_soup', stock: 4, req: { season: ['summer', 'autumn'] } }, { id: 'rope', stock: 10 }, { id: 'plank', stock: 40 },
      { id: 'chest', stock: 2 }, { id: 'stone_path', stock: 50, price: 12 }, { id: 'blast_charge', stock: 5, req: { visited: 'emberdeep' } },
      { id: 'moonbloom_seed', stock: 2, req: { visited: 'verdant' } },
    ],
  },
  forge: {
    name: nm('Bengkel Edda', 'Edda’s Forge'), npc: 'edda', zone: 'greenhaven',
    upgrades: ['pickaxe', 'backpack', 'lantern', 'sword', 'hoe', 'can', 'boots'],
    items: [
      { id: 'coal', stock: 20, price: 22 }, { id: 'copper_bar', stock: 2, price: 220 }, { id: 'blast_charge', stock: 4 },
      { id: 'iron_bar', stock: 1, price: 380, req: { visited: 'emberdeep' } }, { id: 'rope', stock: 6 },
    ],
  },
  mosslight_post: {
    name: nm('Pos Hutan', 'Forest Post'), npc: null, zone: 'mosslight',
    items: [
      { id: 'glow_tea', stock: 3 }, { id: 'strawberry_seed', stock: 10, req: { season: ['spring'] } }, { id: 'fertilizer', stock: 20 },
      { id: 'rope', stock: 10 }, { id: 'plank', stock: 30 }, { id: 'rice_ball', stock: 10 },
    ],
  },
  ember_camp: {
    name: nm('Kemah Penambang', 'Miners’ Camp'), npc: null, zone: 'emberdeep',
    items: [
      { id: 'miner_stew', stock: 3 }, { id: 'fried_rice', stock: 4 }, { id: 'coal', stock: 30, price: 20 }, { id: 'blast_charge', stock: 8 },
      { id: 'rice_ball', stock: 12 }, { id: 'rope', stock: 10 },
    ],
  },
  sunscar_bazaar: {
    name: nm('Pasar Sunscar', 'Sunscar Bazaar'), npc: null, zone: 'sunscar',
    items: [
      { id: 'chili_seed', stock: 10, req: { season: ['summer'] } }, { id: 'chili_omelet', stock: 4 }, { id: 'blast_charge', stock: 8 },
      { id: 'rope', stock: 10 }, { id: 'baked_potato', stock: 6 },
    ],
  },
  frost_lodge: {
    name: nm('Pondok Salju', 'Snow Lodge'), npc: null, zone: 'frostglass',
    items: [
      { id: 'frost_cabbage_seed', stock: 10, req: { season: ['winter'] } }, { id: 'pumpkin_soup', stock: 4 }, { id: 'corn_soup', stock: 5 },
      { id: 'blast_charge', stock: 6 }, { id: 'rope', stock: 10 },
    ],
  },
  verdant_grove: {
    name: nm('Kebun Verdant', 'Verdant Grove'), npc: null, zone: 'verdant',
    items: [
      { id: 'moonbloom_seed', stock: 4 }, { id: 'glow_tea', stock: 5 }, { id: 'fertilizer', stock: 40 }, { id: 'strawberry_jam', stock: 2 },
    ],
  },
  star_post: {
    name: nm('Pos Bintang', 'Star Post'), npc: null, zone: 'starfall',
    items: [
      { id: 'glow_tea', stock: 5 }, { id: 'miner_stew', stock: 4 }, { id: 'blast_charge', stock: 10 }, { id: 'star_geode', stock: 1, price: 520 },
    ],
  },
  vein_reliquary: {
    name: nm('Relikui Bawah', 'Deep Reliquary'), npc: null, zone: 'veinbelow',
    items: [
      { id: 'miner_stew', stock: 5 }, { id: 'pumpkin_soup', stock: 3 }, { id: 'blast_charge', stock: 10 }, { id: 'relic_shard', stock: 2, price: 260 },
    ],
  },
  // The shipping bin only buys (sell screen).
  bin: { name: nm('Kotak Pengiriman', 'Shipping Bin'), npc: null, zone: null, items: [], sellOnly: true },
};
// Prop type -> shop id (prop.opts.shop overrides). Zone merchants fall back to the zone's shop below.
export const PROP_SHOP = { general_store: 'general', forge: 'forge', shipping_bin: 'bin', tent: 'ember_camp', dig_camp: 'sunscar_bazaar', cabin_snow: 'frost_lodge' };
export const ZONE_SHOP = { greenhaven: 'general', mosslight: 'mosslight_post', emberdeep: 'ember_camp', sunscar: 'sunscar_bazaar', frostglass: 'frost_lodge', verdant: 'verdant_grove', starfall: 'star_post', veinbelow: 'vein_reliquary' };
// Which shop a prop opens: explicit prop.opts.shop, else by prop type, else the hub's shop.
export function shopIdForProp(prop, hubId) { return prop?.opts?.shop || PROP_SHOP[prop?.type] || ZONE_SHOP[hubId] || 'general'; }
export const SEEDS_BY_SEASON = SEED_SHOP;
export const SEED_STOCK = 20;
