// NPC roster (PRD 11). Appearance is the brief for the character rig (art) and
// portraits. home: zone + door tile + building prop (night: the NPC is indoors).
// Daily routes live in src/data/schedules.js and run in src/systems/npcs.js.
const nm = (id, en) => ({ id, en });
export const NPCS = {
  edda:  { name: nm('Edda', 'Edda'), role: nm('Pandai Besi', 'Blacksmith'), zone: 'greenhaven',
           look: { skin: 2, hair: '#3a1c1a', hairStyle: 'braid_long', eyes: '#5a2a16', outfit: ['#7d4a2b', '#c0673a'], apron: '#3d2217', accessory: 'goggles', build: 'sturdy' },
           personality: 'blunt, warm, proud of her forge; calls the player "nak"', gifts: { love: ['iron_bar', 'ruby', 'ember_core'], like: ['copper_bar', 'coal'], dislike: ['slime_gel'] } },
  niko:  { name: nm('Niko', 'Niko'), role: nm('Kartografer Muda', 'Young Cartographer'), zone: 'greenhaven',
           look: { skin: 3, hair: '#d9a12a', hairStyle: 'messy_short', eyes: '#2c4c98', outfit: ['#4271c4', '#e2c184'], accessory: 'satchel_scarf', build: 'slim_young' },
           personality: 'excitable, curious, talks fast, loves maps and shortcuts', gifts: { love: ['citrine', 'ancient_coin', 'star_chart'], like: ['amber', 'fossil_leaf'], dislike: ['coal'] } },
  sera:  { name: nm('Sera', 'Sera'), role: nm('Ahli Botani', 'Botanist'), zone: 'greenhaven',
           look: { skin: 4, hair: '#1f5a3a', hairStyle: 'bob_flower', eyes: '#246436', outfit: ['#58b060', '#ecdcb4'], accessory: 'sun_hat', build: 'slim' },
           personality: 'gentle, observant, protective of the ecosystem', gifts: { love: ['moonbloom', 'jade', 'glowcap'], like: ['strawberry', 'emerald'], dislike: ['sulfur'] } },
  bram:  { name: nm('Bram', 'Bram'), role: nm('Pensiunan Penambang', 'Retired Miner'), zone: 'greenhaven',
           look: { skin: 2, hair: '#cfc7c4', hairStyle: 'bald_beard', eyes: '#47444f', outfit: ['#565066', '#946140'], accessory: 'old_helmet', build: 'old_broad' },
           personality: 'gruff storyteller, safety-first, hides guilt about the night the lights went out', gifts: { love: ['miner_stew', 'gold_ore', 'geode'], like: ['coal', 'baked_potato'], dislike: ['void_essence'] } },
  wira:  { name: nm('Wira', 'Wira'), role: nm('Pedagang Mineral', 'Mineral Trader'), zone: 'greenhaven',
           look: { skin: 3, hair: '#2b1d1a', hairStyle: 'tied_back', eyes: '#3a2508', outfit: ['#a8701a', '#5a1626'], accessory: 'merchant_vest', build: 'average' },
           personality: 'cheerful haggler, honest prices, loves shiny things', gifts: { love: ['gold_bar', 'opal'], like: ['silver_ore'], dislike: ['stone'] } },
  ilse:  { name: nm('Ilse', 'Ilse'), role: nm('Kurator Museum', 'Museum Curator'), zone: 'greenhaven',
           look: { skin: 5, hair: '#5a2c88', hairStyle: 'bun_glasses', eyes: '#3a1c5a', outfit: ['#3a3648', '#d4a6f0'], accessory: 'glasses', build: 'slim_tall' },
           personality: 'precise, quietly funny, archives everything', gifts: { love: ['fossil_bone', 'relic_shard'], like: ['fossil_shell'], dislike: ['slime_gel'] } },
  mara:  { name: nm('Mara Vale', 'Mara Vale'), role: nm('Surveyor yang Hilang', 'Missing Surveyor'), zone: null,
           look: { skin: 3, hair: '#8f4524', hairStyle: 'ponytail_bandana', eyes: '#246436', outfit: ['#358a46', '#b9845a'], accessory: 'surveyor_coat', build: 'average' },
           personality: 'brave, scholarly; appears in journal flashbacks and the ending' },
};
export const NPC_IDS = Object.keys(NPCS);
// Homes (door tile = where the NPC appears / disappears) and extra tastes for gifts.
// Gifts are matched by item id (love / like / dislike); everything else is neutral.
const HOMES = {
  edda:  { zone: 'greenhaven', door: [46, 23], building: 'forge' },
  niko:  { zone: 'greenhaven', door: [14, 28], building: 'cartographer' },
  sera:  { zone: 'greenhaven', door: [59, 42], building: 'windmill' },
  bram:  { zone: 'greenhaven', door: [22, 18], building: 'bram_house' },
  wira:  { zone: 'greenhaven', door: [35, 23], building: 'general_store' },
  ilse:  { zone: 'greenhaven', door: [57, 28], building: 'museum' },
};
const MORE_GIFTS = {
  edda:  { like: ['tin_bar', 'iron_ore', 'pumpkin_soup'], dislike: ['wild_berry'] },
  niko:  { like: ['strawberry', 'corn_soup', 'egg'], dislike: ['stone'] },
  sera:  { love: ['frost_cabbage'], like: ['wild_berry', 'pumpkin', 'tomato', 'fertilizer'], dislike: ['coal', 'blast_charge'] },
  bram:  { like: ['potato', 'milk', 'rice_ball', 'sweet_potato'], dislike: ['moonbloom'] },
  wira:  { like: ['gold_ore', 'citrine', 'amber', 'chili'], dislike: ['slime_gel'] },
  ilse:  { like: ['amber', 'ancient_coin', 'glow_tea'], dislike: ['coal'] },
};
for (const id in HOMES) {
  const n = NPCS[id]; n.home = HOMES[id];
  const g = n.gifts || (n.gifts = { love: [], like: [], dislike: [] });
  for (const k of ['love', 'like', 'dislike']) for (const it of (MORE_GIFTS[id][k] || [])) { g[k] ??= []; if (!g[k].includes(it)) g[k].push(it); }
}
// Friendship tuning (points; 100 points = 1 heart).
export const FRIENDSHIP = {
  max: 1000, perHeart: 100, talk: 10,
  gift: { love: 80, like: 45, neutral: 20, dislike: -20 },
  walkSpeed: 38,           // px/s on schedule walks
};

// Letters in the homestead mailbox (texts: src/i18n/strings/life.js 'mail.<id>.title|body').
// when: { day: n } (from absolute day n), { season: i, dos: d } (that season day each year),
//       { hearts: [npc, n] }, { flag: name }. gift: {itemId: q} claimed when the letter is read.
export const MAIL = [
  { id: 'welcome', from: 'wira', when: { day: 1 }, gift: { turnip_seed: 6, potato_seed: 2 } },
  { id: 'sera_farm', from: 'sera', when: { day: 3 }, gift: { fertilizer: 4 } },
  { id: 'bram_safety', from: 'bram', when: { day: 4 }, gift: { rice_ball: 2 } },
  { id: 'edda_tools', from: 'edda', when: { day: 6 } },
  { id: 'niko_strays', from: 'niko', when: { day: 2 } },
  { id: 'ilse_museum', from: 'ilse', when: { day: 8 } },
  { id: 'summer', from: 'sera', when: { season: 1, dos: 1 }, gift: { corn_seed: 3, tomato_seed: 3 } },
  { id: 'autumn', from: 'sera', when: { season: 2, dos: 1 }, gift: { pumpkin_seed: 2, eggplant_seed: 3 } },
  { id: 'winter', from: 'sera', when: { season: 3, dos: 1 }, gift: { frost_cabbage_seed: 4 } },
  { id: 'spring2', from: 'wira', when: { season: 0, dos: 1, minYear: 2 }, gift: { strawberry_seed: 4 } },
  { id: 'edda_h3', from: 'edda', when: { hearts: ['edda', 3] }, gift: { copper_bar: 2 } },
  { id: 'niko_h3', from: 'niko', when: { hearts: ['niko', 3] }, gift: { amber: 1 } },
  { id: 'sera_h3', from: 'sera', when: { hearts: ['sera', 3] }, gift: { strawberry_seed: 5 } },
  { id: 'bram_h3', from: 'bram', when: { hearts: ['bram', 3] }, gift: { miner_stew: 1 } },
  { id: 'wira_h3', from: 'wira', when: { hearts: ['wira', 3] }, gift: { geode: 2 } },
  { id: 'ilse_h3', from: 'ilse', when: { hearts: ['ilse', 3] }, gift: { fossil_leaf: 1 } },
];
