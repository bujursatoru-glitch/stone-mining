// Every item in the game. Names/descriptions are bilingual inline: {id, en}.
// cat: ore | bar | gem? (gems are cat 'ore') | crop | seed | animal | food | forage |
//      material | machine | deco | quest | fossil | relic | geode | drop
// FILTER groups the inventory tabs (PRD 14): ore, tools, crops, crafting, quest, misc.
// price = base sell price (coins). Buy prices live in shops.js.
import { ORES } from './ores.js';

export const ITEMS = {};
function I(id, cat, rarity, price, name, desc, extra = {}) {
  ITEMS[id] = { id, cat, rarity, price, stack: extra.stack ?? 99, name: { id: name[0], en: name[1] }, desc: { id: desc[0], en: desc[1] }, ...extra };
}

// --- ores & gems (raw) ---------------------------------------------------------
I('stone', 'ore', 'common', 4, ['Batu', 'Stone'], ['Batu biasa. Bahan bangunan dan jalan setapak.', 'Plain stone. Used for building and paths.']);
I('coal', 'ore', 'common', 8, ['Batubara', 'Coal'], ['Bahan bakar tungku. Dibutuhkan untuk melebur bijih.', 'Furnace fuel. Needed to smelt ore.']);
I('copper_ore', 'ore', 'common', 12, ['Bijih Tembaga', 'Copper Ore'], ['Bijih kemerahan. Lebur menjadi batang tembaga.', 'Reddish ore. Smelt into copper bars.']);
I('tin_ore', 'ore', 'uncommon', 15, ['Bijih Timah', 'Tin Ore'], ['Logam lunak keperakan dari Hutan Mosslight.', 'Soft silvery metal from Mosslight Woods.']);
I('zinc_ore', 'ore', 'uncommon', 20, ['Bijih Seng', 'Zinc Ore'], ['Bijih kebiruan untuk paduan logam.', 'Bluish ore used in alloys.']);
I('sulfur', 'ore', 'uncommon', 18, ['Belerang', 'Sulfur'], ['Kristal kuning berbau tajam dari Emberdeep.', 'Pungent yellow crystals from Emberdeep.']);
I('iron_ore', 'ore', 'uncommon', 22, ['Bijih Besi', 'Iron Ore'], ['Bijih kuat untuk alat tingkat menengah.', 'Sturdy ore for mid-tier tools.']);
I('silver_ore', 'ore', 'rare', 40, ['Bijih Perak', 'Silver Ore'], ['Berkilau dingin. Banyak di Frostglass Ridge.', 'Cold gleam. Common in Frostglass Ridge.']);
I('gold_ore', 'ore', 'rare', 60, ['Bijih Emas', 'Gold Ore'], ['Hangat dan berat. Kebanggaan Sunscar Basin.', 'Warm and heavy. The pride of Sunscar Basin.']);
I('amber', 'ore', 'rare', 50, ['Amber', 'Amber'], ['Getah purba yang membatu. Kadang berisi serangga kecil.', 'Fossilised resin. Sometimes holds a tiny insect.']);
I('garnet', 'ore', 'rare', 55, ['Garnet', 'Garnet'], ['Permata merah tua yang tumbuh di dekat panas bumi.', 'Deep red gem that grows near geothermal heat.']);
I('citrine', 'ore', 'rare', 65, ['Sitrin', 'Citrine'], ['Kristal kuning seperti cahaya senja gurun.', 'Yellow crystal like desert dusk light.']);
I('ruby', 'ore', 'epic', 120, ['Rubi', 'Ruby'], ['Permata merah menyala. Inti alat bermutu tinggi.', 'Blazing red gem. Core of high-grade tools.']);
I('sapphire', 'ore', 'epic', 140, ['Safir', 'Sapphire'], ['Biru sedalam danau beku.', 'Blue as a frozen lake.']);
I('emerald', 'ore', 'epic', 150, ['Zamrud', 'Emerald'], ['Hijau hidup dari taman bawah tanah.', 'Living green from the underground garden.']);
I('jade', 'ore', 'epic', 130, ['Giok', 'Jade'], ['Batu halus yang terasa sejuk di tangan.', 'A smooth stone, cool in the hand.']);
I('opal', 'ore', 'epic', 170, ['Opal', 'Opal'], ['Warnanya berubah setiap kali dilihat.', 'Its colours shift every time you look.']);
I('diamond', 'ore', 'epic', 220, ['Berlian', 'Diamond'], ['Material terkeras di lembah.', 'The hardest material in the valley.']);
I('mythril_ore', 'ore', 'legendary', 300, ['Bijih Mythril', 'Mythril Ore'], ['Logam legendaris yang berdenyut pelan.', 'Legendary metal with a faint pulse.']);
I('starstone', 'ore', 'legendary', 420, ['Batu Bintang', 'Starstone'], ['Pecahan langit yang jatuh di Kawah Starfall.', 'A shard of sky that fell into Starfall Crater.']);
I('meteorite', 'ore', 'legendary', 480, ['Meteorit', 'Meteorite'], ['Masih hangat dari perjalanan antarbintang.', 'Still warm from its trip between stars.']);
I('eclipse_ore', 'ore', 'mythic', 900, ['Bijih Gerhana', 'Eclipse Ore'], ['Gelap di luar, menyala di dalam.', 'Dark outside, blazing within.']);
I('celestial_core', 'ore', 'mythic', 1400, ['Inti Selestial', 'Celestial Core'], ['Bola cahaya padat dari urat terdalam.', 'A solid ball of light from the deepest vein.']);
I('heartstone', 'ore', 'mythic', 2000, ['Heartstone', 'Heartstone'], ['Jantung lembah. Menjualnya akan sangat disesali.', 'The valley’s heart. Selling it would be deeply regretted.'], { protect: true });
for (const id in ORES) if (ITEMS[id]) ITEMS[id].ore = true;

// --- bars ------------------------------------------------------------------------
I('copper_bar', 'bar', 'common', 70, ['Batang Tembaga', 'Copper Bar'], ['Dilebur dari 5 bijih tembaga.', 'Smelted from 5 copper ore.']);
I('tin_bar', 'bar', 'uncommon', 90, ['Batang Timah', 'Tin Bar'], ['Dilebur dari bijih timah.', 'Smelted from tin ore.']);
I('iron_bar', 'bar', 'uncommon', 130, ['Batang Besi', 'Iron Bar'], ['Dilebur dari bijih besi.', 'Smelted from iron ore.']);
I('silver_bar', 'bar', 'rare', 220, ['Batang Perak', 'Silver Bar'], ['Dilebur dari bijih perak.', 'Smelted from silver ore.']);
I('gold_bar', 'bar', 'rare', 320, ['Batang Emas', 'Gold Bar'], ['Dilebur dari bijih emas.', 'Smelted from gold ore.']);
I('mythril_bar', 'bar', 'legendary', 1600, ['Batang Mythril', 'Mythril Bar'], ['Logam terbaik yang bisa dibuat di bengkel biasa.', 'The finest metal an ordinary forge can make.']);
I('eclipse_bar', 'bar', 'mythic', 4800, ['Batang Gerhana', 'Eclipse Bar'], ['Hanya Tempa Relik yang sanggup meleburnya.', 'Only the Relic Forge can smelt it.']);

// --- misc finds --------------------------------------------------------------------
I('geode', 'geode', 'uncommon', 30, ['Geode', 'Geode'], ['Bawa ke Bram untuk dibelah. Isinya permata acak.', 'Bring it to Bram to crack open. Holds a random gem.']);
I('star_geode', 'geode', 'rare', 90, ['Geode Bintang', 'Star Geode'], ['Geode langka dari kedalaman. Isinya permata langka.', 'A rare deep geode. Holds a rare gem.']);
I('fossil_leaf', 'fossil', 'uncommon', 45, ['Fosil Daun', 'Leaf Fossil'], ['Jejak daun purba di batu pipih.', 'An ancient leaf pressed into flat stone.']);
I('fossil_shell', 'fossil', 'rare', 80, ['Fosil Kerang', 'Shell Fossil'], ['Bukti lembah ini dulu adalah laut.', 'Proof the valley was once a sea.']);
I('fossil_bone', 'fossil', 'epic', 160, ['Fosil Tulang', 'Bone Fossil'], ['Tulang makhluk raksasa dari Sunscar.', 'Bone of a giant creature from Sunscar.']);
I('relic_shard', 'relic', 'rare', 70, ['Pecahan Relik', 'Relic Shard'], ['Ukiran kota kuno. Kurator museum menyukainya.', 'Carving from the ancient city. The curator loves these.']);
I('ancient_coin', 'relic', 'epic', 200, ['Koin Kuno', 'Ancient Coin'], ['Mata uang kota bawah tanah yang hilang.', 'Currency of the lost underground city.']);

// --- monster drops -----------------------------------------------------------------------
I('slime_gel', 'drop', 'common', 6, ['Gel Lendir', 'Slime Gel'], ['Lengket. Bahan pupuk.', 'Sticky. Used in fertiliser.']);
I('bat_wing', 'drop', 'common', 10, ['Sayap Kelelawar', 'Bat Wing'], ['Tipis dan ringan.', 'Thin and light.']);
I('ember_core', 'drop', 'uncommon', 28, ['Inti Bara', 'Ember Core'], ['Masih hangat. Mempercepat tungku.', 'Still warm. Speeds up a furnace.']);
I('frost_shard', 'drop', 'uncommon', 32, ['Serpih Beku', 'Frost Shard'], ['Tidak pernah mencair.', 'It never melts.']);
I('void_essence', 'drop', 'rare', 75, ['Esensi Hampa', 'Void Essence'], ['Bayangan yang bisa digenggam.', 'A shadow you can hold.']);

// --- farming -----------------------------------------------------------------------
const crops = [
  ['turnip', 'Lobak', 'Turnip', 35, 20], ['potato', 'Kentang', 'Potato', 60, 30], ['strawberry', 'Stroberi', 'Strawberry', 90, 60],
  ['corn', 'Jagung', 'Corn', 55, 40], ['tomato', 'Tomat', 'Tomato', 50, 35], ['chili', 'Cabai', 'Chili', 45, 30], ['rice', 'Padi', 'Rice', 40, 25],
  ['pumpkin', 'Labu', 'Pumpkin', 180, 80], ['eggplant', 'Terong', 'Eggplant', 60, 30], ['sweet_potato', 'Ubi Jalar', 'Sweet Potato', 80, 40],
  ['frost_cabbage', 'Kubis Salju', 'Frost Cabbage', 150, 70], ['moonbloom', 'Bunga Bulan', 'Moonbloom', 320, 150],
];
for (const [id, nid, nen, price, seedPrice] of crops) {
  I(id, 'crop', id === 'moonbloom' ? 'rare' : 'common', price, [nid, nen], ['Hasil panen segar dari kebun.', 'A fresh harvest from the farm.']);
  I(id + '_seed', 'seed', 'common', Math.round(seedPrice / 2), ['Benih ' + nid, nen + ' Seeds'], ['Tanam di tanah yang sudah dicangkul.', 'Plant in tilled soil.'], { crop: id, buy: seedPrice });
}
I('egg', 'animal', 'common', 40, ['Telur', 'Egg'], ['Dari ayam yang bahagia.', 'From a happy chicken.']);
I('milk', 'animal', 'common', 90, ['Susu', 'Milk'], ['Segar dari sapi.', 'Fresh from the cow.']);
I('fertilizer', 'material', 'common', 8, ['Pupuk', 'Fertilizer'], ['Meningkatkan peluang panen berkualitas.', 'Raises the chance of quality crops.']);
I('wild_berry', 'forage', 'common', 15, ['Beri Liar', 'Wild Berry'], ['Dipetik di pinggir hutan.', 'Picked at the forest edge.']);
I('glowcap', 'forage', 'uncommon', 45, ['Jamur Pendar', 'Glowcap'], ['Jamur yang berpendar lembut di Mosslight.', 'A softly glowing mushroom from Mosslight.']);

// --- food (modest temporary buffs; never required for progression) --------------
const food = (id, nid, nen, price, eff, descId, descEn, rar = 'common') => I(id, 'food', rar, price, [nid, nen], [descId, descEn], { food: eff });
food('rice_ball', 'Nasi Kepal', 'Rice Ball', 25, { st: 20 }, 'Bekal sederhana penambang. +20 stamina.', 'A miner’s simple lunch. +20 stamina.');
food('baked_potato', 'Kentang Panggang', 'Baked Potato', 70, { st: 35, hp: 5 }, '+35 stamina, +5 nyawa.', '+35 stamina, +5 health.');
food('corn_soup', 'Sup Jagung', 'Corn Soup', 90, { st: 40, hp: 10 }, '+40 stamina, +10 nyawa.', '+40 stamina, +10 health.');
food('fried_rice', 'Nasi Goreng', 'Fried Rice', 120, { st: 55, hp: 10, buff: { id: 'mining', mult: 0.1, min: 240 } }, '+55 stamina. Kecepatan menambang +10% selama 4 jam.', '+55 stamina. Mining speed +10% for 4 hours.');
food('miner_stew', 'Semur Penambang', 'Miner’s Stew', 160, { st: 70, hp: 20, buff: { id: 'luck', mult: 0.1, min: 240 } }, '+70 stamina. Keberuntungan +10% selama 4 jam.', '+70 stamina. Luck +10% for 4 hours.', 'uncommon');
food('pumpkin_soup', 'Sup Labu', 'Pumpkin Soup', 260, { st: 80, hp: 30, buff: { id: 'defense', add: 2, min: 360 } }, 'Hangat. Pertahanan +2 selama 6 jam.', 'Warming. Defense +2 for 6 hours.', 'uncommon');
food('chili_omelet', 'Telur Dadar Cabai', 'Chili Omelet', 110, { st: 45, hp: 15, buff: { id: 'speed', mult: 0.08, min: 240 } }, 'Pedas! Kecepatan jalan +8% selama 4 jam.', 'Spicy! Move speed +8% for 4 hours.');
food('glow_tea', 'Teh Pendar', 'Glow Tea', 150, { st: 30, buff: { id: 'detect', add: 1, min: 360 } }, 'Ore langka berkilau lebih jelas selama 6 jam.', 'Rare ore sparkles more clearly for 6 hours.', 'uncommon');
food('strawberry_jam', 'Selai Stroberi', 'Strawberry Jam', 200, { st: 50, hp: 25 }, 'Manis sekali. +50 stamina, +25 nyawa.', 'Very sweet. +50 stamina, +25 health.');

// --- crafting materials & placeables ------------------------------------------------
I('plank', 'material', 'common', 10, ['Papan Kayu', 'Plank'], ['Untuk memperbaiki jembatan dan bangunan.', 'For repairing bridges and buildings.']);
I('rope', 'material', 'common', 12, ['Tali', 'Rope'], ['Tali rami yang kuat.', 'Strong hemp rope.']);
I('sprinkler', 'machine', 'uncommon', 120, ['Penyiram', 'Sprinkler'], ['Menyiram 4 petak di sekitarnya setiap pagi.', 'Waters the 4 adjacent tiles every morning.'], { place: 'sprinkler' });
I('iron_sprinkler', 'machine', 'rare', 300, ['Penyiram Besi', 'Iron Sprinkler'], ['Menyiram 8 petak di sekitarnya setiap pagi.', 'Waters the 8 surrounding tiles every morning.'], { place: 'iron_sprinkler' });
I('chest', 'machine', 'common', 60, ['Peti', 'Chest'], ['Menyimpan 24 jenis barang.', 'Stores 24 stacks of items.'], { place: 'chest' });
I('crystal_lamp', 'deco', 'uncommon', 150, ['Lampu Kristal', 'Crystal Lamp'], ['Menerangi rumah dan kebun di malam hari.', 'Lights your home and farm at night.'], { place: 'crystal_lamp' });
I('blast_charge', 'machine', 'uncommon', 40, ['Bahan Peledak', 'Blast Charge'], ['Memecahkan batu di sekitarnya. Aman bagi pemain.', 'Shatters nearby rocks. Safe for the player.'], { use: 'blast' });
I('stone_path', 'deco', 'common', 6, ['Jalan Batu', 'Stone Path'], ['Hiasan jalan setapak untuk kebunmu.', 'A decorative path for your farm.'], { place: 'stone_path' });
I('garden_statue', 'deco', 'rare', 500, ['Patung Taman', 'Garden Statue'], ['Trofi kebanggaan penambang ulung.', 'A trophy for a seasoned miner.'], { place: 'garden_statue' });
I('ore_sorter', 'machine', 'epic', 900, ['Penyortir Bijih', 'Ore Sorter'], ['Otomasi: memindahkan bijih dari tas ke peti saat pulang.', 'Automation: moves ore from your bag to a chest when you get home.'], { place: 'ore_sorter' });
I('auto_smelter', 'machine', 'epic', 1200, ['Peleburan Otomatis', 'Auto Smelter'], ['Otomasi: melebur bijih dari peti setiap malam.', 'Automation: smelts ore from a chest every night.'], { place: 'auto_smelter' });

// --- quest / key items (never sellable, never lost) ------------------------------
const Q = (id, nid, nen, did, den) => I(id, 'quest', 'rare', 0, [nid, nen], [did, den], { stack: 1, key: true });
Q('mara_journal', 'Jurnal Mara', 'Mara’s Journal', 'Catatan survei Mara Vale. Buka dari menu Jurnal.', 'Mara Vale’s survey notes. Open it from the Journal.');
Q('lift_gear', 'Roda Gigi Lift', 'Lift Gear', 'Suku cadang untuk memperbaiki lift tambang.', 'A spare part for repairing the mine lift.');
Q('bridge_kit', 'Perkakas Jembatan', 'Bridge Kit', 'Papan dan tali untuk jembatan hutan.', 'Planks and rope for the forest bridge.');
Q('cold_gear', 'Mantel Penambang Salju', 'Snow Miner’s Coat', 'Melindungi dari dingin Frostglass Ridge.', 'Protects against the cold of Frostglass Ridge.');
Q('pump_valve', 'Katup Pompa Kuno', 'Ancient Pump Valve', 'Bagian pompa kuno di Verdant Hollow.', 'A part of the ancient pump in Verdant Hollow.');
Q('star_chart', 'Peta Bintang', 'Star Chart', 'Catatan observatorium yang sudah dipecahkan.', 'The decoded observatory records.');
Q('deep_key', 'Kunci Kedalaman', 'Deep Key', 'Membuka gerbang menuju The Vein Below.', 'Opens the gate to The Vein Below.');
Q('heartstone_shard', 'Serpih Heartstone', 'Heartstone Shard', 'Berdenyut seirama dengan lembah.', 'It pulses in time with the valley.');
I('journal_page', 'quest', 'uncommon', 0, ['Halaman Jurnal', 'Journal Page'], ['Halaman jurnal Mara yang tercecer.', 'A torn page from Mara’s journal.'], { stack: 99, key: true });

export const FILTERS = {
  ore: ['ore', 'bar'], tools: ['tool'], crops: ['crop', 'seed', 'animal', 'forage'],
  crafting: ['material', 'machine', 'deco', 'food', 'drop'], quest: ['quest'], misc: ['fossil', 'relic', 'geode'],
};
export const filterOf = id => { const c = ITEMS[id]?.cat; for (const f in FILTERS) if (FILTERS[f].includes(c)) return f; return 'misc'; };
export const ITEM_IDS = Object.keys(ITEMS);
