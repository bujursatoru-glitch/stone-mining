// Crafting recipes (owner: SYS mining/economy). Stations: furnace (timed smelting jobs),
// workshop (machines, tools, quest parts), kitchen (food). Times are in-game minutes per unit
// at furnace speed 1.0. `fac: [facilityKey, level]` = facility level needed to see/craft it.
// `req` = extra conditions {flag, visited}; `once: true` = key item made once (hidden when owned).
const nm = (id, en) => ({ id, en });

export const RECIPES = {
  // --- furnace (5 ore + coal -> 1 bar) ------------------------------------------------
  smelt_copper:  { station: 'furnace', out: ['copper_bar', 1], in: { copper_ore: 5, coal: 1 }, time: 30 },
  smelt_tin:     { station: 'furnace', out: ['tin_bar', 1], in: { tin_ore: 5, coal: 1 }, time: 40 },
  smelt_iron:    { station: 'furnace', out: ['iron_bar', 1], in: { iron_ore: 5, coal: 1 }, time: 60 },
  smelt_silver:  { station: 'furnace', out: ['silver_bar', 1], in: { silver_ore: 5, coal: 2 }, time: 90, fac: ['furnace', 1] },
  smelt_gold:    { station: 'furnace', out: ['gold_bar', 1], in: { gold_ore: 5, coal: 2 }, time: 120, fac: ['furnace', 1] },
  smelt_mythril: { station: 'furnace', out: ['mythril_bar', 1], in: { mythril_ore: 5, coal: 3, ember_core: 1 }, time: 240, fac: ['furnace', 2] },
  smelt_eclipse: { station: 'furnace', out: ['eclipse_bar', 1], in: { eclipse_ore: 3, coal: 4, void_essence: 2 }, time: 480, fac: ['furnace', 3], req: { fac: ['workshop', 2] } },

  // --- workshop ---------------------------------------------------------------------------
  craft_stone_path:   { station: 'workshop', out: ['stone_path', 5], in: { stone: 5 }, time: 0 },
  craft_chest:        { station: 'workshop', out: ['chest', 1], in: { plank: 10, copper_bar: 1 }, time: 0 },
  craft_blast:        { station: 'workshop', out: ['blast_charge', 2], in: { coal: 3, sulfur: 1 }, time: 0 },
  craft_fertilizer:   { station: 'workshop', out: ['fertilizer', 5], in: { slime_gel: 2, stone: 2 }, time: 0 },
  craft_sprinkler:    { station: 'workshop', out: ['sprinkler', 1], in: { copper_bar: 1, tin_bar: 1 }, time: 0 },
  craft_iron_sprinkler:{ station: 'workshop', out: ['iron_sprinkler', 1], in: { iron_bar: 2, tin_bar: 1, amber: 1 }, time: 0, fac: ['workshop', 1] },
  craft_crystal_lamp: { station: 'workshop', out: ['crystal_lamp', 1], in: { copper_bar: 1, amber: 1, stone: 10 }, time: 0 },
  craft_statue:       { station: 'workshop', out: ['garden_statue', 1], in: { stone: 60, gold_bar: 1 }, time: 0, fac: ['workshop', 1] },
  craft_ore_sorter:   { station: 'workshop', out: ['ore_sorter', 1], in: { iron_bar: 4, gold_bar: 2, plank: 10 }, time: 0, fac: ['workshop', 1] },
  craft_auto_smelter: { station: 'workshop', out: ['auto_smelter', 1], in: { iron_bar: 5, gold_bar: 3, ember_core: 4 }, time: 0, fac: ['workshop', 1] },
  // quest parts / keys (made once)
  craft_lift_gear:    { station: 'workshop', out: ['lift_gear', 1], in: { copper_bar: 3, coal: 5 }, time: 0, once: true, hideIf: { fac: ['lift', 1] } },
  craft_bridge_kit:   { station: 'workshop', out: ['bridge_kit', 1], in: { plank: 12, rope: 4 }, time: 0, once: true, hideIf: { flag: 'bridge_repaired' } },
  craft_cold_gear:    { station: 'workshop', out: ['cold_gear', 1], in: { rope: 4, bat_wing: 8, iron_bar: 2 }, time: 0, once: true, fac: ['workshop', 1], hideIf: { flag: 'cold_gear_owned' }, setFlag: 'cold_gear_owned' },
  craft_pump_valve:   { station: 'workshop', out: ['pump_valve', 1], in: { iron_bar: 3, zinc_ore: 6, silver_bar: 1 }, time: 0, once: true, req: { visited: 'frostglass' }, hideIf: { flag: 'pump_restored' } },

  // --- kitchen ------------------------------------------------------------------------------
  cook_rice_ball:     { station: 'kitchen', out: ['rice_ball', 2], in: { rice: 1 }, time: 0 },
  cook_baked_potato:  { station: 'kitchen', out: ['baked_potato', 1], in: { potato: 1 }, time: 0 },
  cook_corn_soup:     { station: 'kitchen', out: ['corn_soup', 1], in: { corn: 2, milk: 1 }, time: 0 },
  cook_fried_rice:    { station: 'kitchen', out: ['fried_rice', 1], in: { rice: 1, egg: 1, chili: 1 }, time: 0 },
  cook_miner_stew:    { station: 'kitchen', out: ['miner_stew', 1], in: { potato: 2, tomato: 1, milk: 1 }, time: 0 },
  cook_pumpkin_soup:  { station: 'kitchen', out: ['pumpkin_soup', 1], in: { pumpkin: 1, milk: 1 }, time: 0 },
  cook_chili_omelet:  { station: 'kitchen', out: ['chili_omelet', 1], in: { egg: 2, chili: 1 }, time: 0 },
  cook_glow_tea:      { station: 'kitchen', out: ['glow_tea', 1], in: { glowcap: 2 }, time: 0 },
  cook_jam:           { station: 'kitchen', out: ['strawberry_jam', 1], in: { strawberry: 3 }, time: 0 },
  cook_sweet_potato:  { station: 'kitchen', out: ['baked_potato', 2], in: { sweet_potato: 1, eggplant: 1 }, time: 0 },
};
for (const id in RECIPES) RECIPES[id].id = id;
export const STATIONS = {
  furnace: { name: nm('Tungku', 'Furnace'), fac: 'furnace', sfx: 'furnace' },
  workshop: { name: nm('Bengkel', 'Workshop'), fac: 'workshop', sfx: 'craft' },
  kitchen: { name: nm('Dapur', 'Kitchen'), fac: null, sfx: 'craft' },
};
// Automation (PRD 10): placed machines. Night smelting limit per auto smelter.
export const AUTOMATION = { autoSmeltPerNight: 10, sorterCats: ['ore', 'fossil', 'relic', 'geode'] };
// Food buff ids understood by upgrades.bonus(): mining (speed), luck, defense, speed (move), detect.
export const MAX_BUFFS = 3;
