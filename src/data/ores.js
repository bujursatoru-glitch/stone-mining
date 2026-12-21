// Ore definitions. Mining drop tables are derived from `zones` + `depth` + `weight`.
// hardness: minimum pickaxe tier able to break it (0 = wooden pickaxe).
// colors: [dark, mid, light, highlight] used for node overlays, debris and icons.
// glow: light color for rare+ nodes (null = no emission).
export const ORES = {
  stone:        { rarity: 'common',    hardness: 0, hp: 3,  xp: 1,  colors: ['#47444f', '#635f69', '#837d85', '#a7a0a3'], glow: null },
  coal:         { rarity: 'common',    hardness: 0, hp: 4,  xp: 2,  colors: ['#121018', '#1f1a28', '#2e2838', '#5a5468'], glow: null },
  copper_ore:   { rarity: 'common',    hardness: 0, hp: 5,  xp: 3,  colors: ['#5a2a16', '#8f4524', '#c0673a', '#f5b98c'], glow: null },
  tin_ore:      { rarity: 'uncommon',  hardness: 1, hp: 6,  xp: 4,  colors: ['#3c4250', '#5d6676', '#9aa4b2', '#dfe6ec'], glow: null },
  zinc_ore:     { rarity: 'uncommon',  hardness: 1, hp: 6,  xp: 4,  colors: ['#2e3a44', '#4f6472', '#7fa0aa', '#c8e0e0'], glow: null },
  sulfur:       { rarity: 'uncommon',  hardness: 1, hp: 5,  xp: 4,  colors: ['#6a5010', '#a8841c', '#e6cf3a', '#fff4a0'], glow: null },
  iron_ore:     { rarity: 'uncommon',  hardness: 1, hp: 8,  xp: 5,  colors: ['#3a1e1a', '#6a3a30', '#a0624e', '#d8a890'], glow: null },
  silver_ore:   { rarity: 'rare',      hardness: 2, hp: 10, xp: 8,  colors: ['#3c4250', '#8792a2', '#c8d2dc', '#ffffff'], glow: '#b6d4ff' },
  gold_ore:     { rarity: 'rare',      hardness: 2, hp: 10, xp: 9,  colors: ['#6b4510', '#d9a12a', '#f2cd4c', '#fff09a'], glow: '#ffd866' },
  amber:        { rarity: 'rare',      hardness: 1, hp: 7,  xp: 8,  colors: ['#6a2c1a', '#cc6e2c', '#f4a83c', '#ffe0a0'], glow: '#ffb060' },
  garnet:       { rarity: 'rare',      hardness: 2, hp: 9,  xp: 9,  colors: ['#4a0e1e', '#8a1a34', '#c83a5a', '#ff9ab0'], glow: '#ff6a8a' },
  citrine:      { rarity: 'rare',      hardness: 2, hp: 9,  xp: 9,  colors: ['#6a4a08', '#c89a14', '#f4d43c', '#fffac0'], glow: '#ffe060' },
  ruby:         { rarity: 'epic',      hardness: 3, hp: 13, xp: 14, colors: ['#4a0a14', '#a01428', '#e8344a', '#ffb0b8'], glow: '#ff4058' },
  sapphire:     { rarity: 'epic',      hardness: 3, hp: 13, xp: 14, colors: ['#0e1a4a', '#1c3aa0', '#3a6ae8', '#b8d4ff'], glow: '#5a8cff' },
  emerald:      { rarity: 'epic',      hardness: 3, hp: 13, xp: 14, colors: ['#0a3018', '#14743a', '#2ec060', '#b0ffc8'], glow: '#40e080' },
  jade:         { rarity: 'epic',      hardness: 3, hp: 12, xp: 13, colors: ['#123828', '#2a7a5a', '#5cbc8e', '#d0f4e0'], glow: '#70e0b0' },
  opal:         { rarity: 'epic',      hardness: 3, hp: 13, xp: 15, colors: ['#4a3a6a', '#8a9ad0', '#e0c8f0', '#ffffff'], glow: '#e0c0ff' },
  diamond:      { rarity: 'epic',      hardness: 4, hp: 16, xp: 18, colors: ['#3a6a8a', '#8ad0f0', '#d8f6ff', '#ffffff'], glow: '#c8f4ff' },
  mythril_ore:  { rarity: 'legendary', hardness: 4, hp: 20, xp: 26, colors: ['#1a3a4a', '#2a8a9a', '#6ae8e0', '#d8fff8'], glow: '#60fff0' },
  starstone:    { rarity: 'legendary', hardness: 4, hp: 20, xp: 28, colors: ['#1d1640', '#5a3fa0', '#c9a6f2', '#fff4ff'], glow: '#d8b0ff' },
  meteorite:    { rarity: 'legendary', hardness: 4, hp: 22, xp: 30, colors: ['#1a1014', '#4a2a2a', '#c86a3a', '#ffd0a0'], glow: '#ff9050' },
  eclipse_ore:  { rarity: 'mythic',    hardness: 5, hp: 30, xp: 60, colors: ['#0a0614', '#2a1048', '#ea3f7e', '#ffd0f0'], glow: '#ff4aa8' },
  celestial_core:{ rarity: 'mythic',   hardness: 5, hp: 34, xp: 70, colors: ['#0d0a1e', '#3a5ac8', '#a0f0ff', '#ffffff'], glow: '#9af0ff' },
  heartstone:   { rarity: 'mythic',    hardness: 5, hp: 40, xp: 90, colors: ['#3a0a14', '#c8243a', '#ff7a6a', '#fff0d0'], glow: '#ff5a4a' },
};
export const ORE_IDS = Object.keys(ORES);
// Node rock styles per zone (base rock look). Art: sprites `n:<style>:<v>` (v = 0..2).
export const NODE_STYLES = ['greenhaven', 'mosslight', 'emberdeep', 'sunscar', 'frostglass', 'verdant', 'starfall', 'veinbelow'];
