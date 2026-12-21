// Achievements & titles (owner: SYS story). Local only. Each achievement measures one number from the
// save (value(ctx)) against a goal; reaching it unlocks the achievement once (state.ach) and, when it
// carries a `title`, a selectable player title. ctx is built by src/systems/achievements.js:
//   { stats, c (own counters), flag(n), found(rarity) (book has any item of that rarity or better),
//     book, museum, tool(k), fac(k), deepest (deepest mine floor anywhere), visited, done(questId),
//     sideDone, mainDone, hearts (best friendship hearts), pets, achieved }
const T = (id, en) => ({ id, en });
const A = (id, icon, goal, value, name, desc, title = null) => ({ id, icon, goal, value, name, desc, title });

export const ACHIEVEMENTS = [
  // --- mining ---
  A('first_swing', 'i:stone', 1, x => x.stats.mined, T('Ayunan Pertama', 'First Swing'), T('Pecahkan batu pertamamu.', 'Break your first rock.'), T('Penambang Muda', 'Young Miner')),
  A('stonebreaker', 'i:copper_ore', 250, x => x.stats.mined, T('Pemecah Batu', 'Stonebreaker'), T('Pecahkan 250 batu dan bijih.', 'Break 250 rocks and ores.')),
  A('quarry_heart', 'i:iron_ore', 2500, x => x.stats.mined, T('Jantung Tambang', 'Heart of the Quarry'), T('Pecahkan 2.500 batu dan bijih.', 'Break 2,500 rocks and ores.'), T('Tangan Besi', 'Iron Hands')),
  A('mountain_mover', 'i:gold_ore', 10000, x => x.stats.mined, T('Pemindah Gunung', 'Mountain Mover'), T('Pecahkan 10.000 batu dan bijih.', 'Break 10,000 rocks and ores.'), T('Pemindah Gunung', 'Mountain Mover')),
  A('deep_10', 'ui:arrow_down', 10, x => x.deepest, T('Sepuluh Lantai', 'Ten Floors Down'), T('Capai lantai 10 di tambang mana pun.', 'Reach floor 10 in any mine.')),
  A('deep_20', 'ui:arrow_down', 20, x => x.deepest, T('Tanpa Dasar', 'Bottomless'), T('Capai lantai 20 Emberdeep.', 'Reach floor 20 of Emberdeep.'), T('Penyelam Batu', 'Stone Diver')),
  // --- discoveries ---
  A('find_rare', 'i:garnet', 1, x => x.found('rare'), T('Kilau Biru', 'Blue Glint'), T('Temukan bijih Langka pertama.', 'Find your first Rare ore.')),
  A('find_epic', 'i:ruby', 1, x => x.found('epic'), T('Kilau Ungu', 'Violet Glint'), T('Temukan bijih Epik pertama.', 'Find your first Epic ore.')),
  A('find_legendary', 'i:starstone', 1, x => x.found('legendary'), T('Cahaya Emas', 'Golden Light'), T('Temukan bijih Legendaris pertama.', 'Find your first Legendary ore.'), T('Pemburu Kilau', 'Glint Hunter')),
  A('find_mythic', 'i:heartstone', 1, x => x.found('mythic'), T('Denyut Merah', 'Red Pulse'), T('Temukan bijih Mitis.', 'Find a Mythic ore.'), T('Pendengar Denyut', 'Pulse Listener')),
  A('book_15', 'ui:journal', 15, x => x.book, T('Buku Bijih', 'Ore Book'), T('Catat 15 temuan di buku koleksi.', 'Record 15 finds in the collection book.')),
  A('book_40', 'ui:journal', 40, x => x.book, T('Ensiklopedia Batu', 'Stone Encyclopedia'), T('Catat 40 temuan di buku koleksi.', 'Record 40 finds in the collection book.'), T('Peneliti Mineral', 'Mineralogist')),
  A('museum_5', 'ui:gem', 5, x => x.museum, T('Penyumbang', 'Donor'), T('Sumbangkan 5 spesimen ke museum.', 'Donate 5 specimens to the museum.')),
  A('museum_30', 'ui:gem', 30, x => x.museum, T('Sayap Baru', 'A New Wing'), T('Sumbangkan 30 spesimen ke museum.', 'Donate 30 specimens to the museum.'), T('Kurator Kehormatan', 'Honorary Curator')),
  // --- economy & upgrades ---
  A('earn_1k', 'ui:coin', 1000, x => x.stats.earned, T('Koin Pertama', 'Pocket Money'), T('Hasilkan 1.000 koin.', 'Earn 1,000 coins.')),
  A('earn_25k', 'ui:coin', 25000, x => x.stats.earned, T('Pedagang Mineral', 'Mineral Dealer'), T('Hasilkan 25.000 koin.', 'Earn 25,000 coins.')),
  A('earn_250k', 'ui:coin', 250000, x => x.stats.earned, T('Saudagar Lembah', 'Valley Magnate'), T('Hasilkan 250.000 koin.', 'Earn 250,000 coins.'), T('Saudagar Lembah', 'Valley Magnate')),
  A('pick_1', 'i:copper_bar', 1, x => x.tool('pickaxe'), T('Beliung Baru', 'A New Pick'), T('Upgrade beliung untuk pertama kali.', 'Upgrade your pickaxe for the first time.')),
  A('pick_max', 'i:gold_bar', 5, x => x.tool('pickaxe'), T('Beliung Legendaris', 'Legendary Pick'), T('Upgrade beliung ke tingkat tertinggi.', 'Upgrade your pickaxe to the top tier.'), T('Mahaguru Beliung', 'Pick Master')),
  A('crafter', 'ui:hammer', 50, x => x.stats.crafted, T('Tangan Terampil', 'Skilled Hands'), T('Buat atau lebur 50 barang.', 'Craft or smelt 50 items.')),
  // --- farm & village ---
  A('harvest_1', 'i:turnip', 1, x => x.stats.harvested, T('Panen Pertama', 'First Harvest'), T('Panen tanaman pertamamu.', 'Harvest your first crop.')),
  A('harvest_200', 'i:strawberry', 200, x => x.stats.harvested, T('Kebun Subur', 'Green Thumb'), T('Panen 200 tanaman.', 'Harvest 200 crops.'), T('Petani Lembah', 'Valley Farmer')),
  A('requests_10', 'ui:quest', 10, x => x.c.requests || 0, T('Tetangga Baik', 'Good Neighbour'), T('Selesaikan 10 permintaan papan.', 'Complete 10 board requests.')),
  A('requests_50', 'ui:quest', 50, x => x.c.requests || 0, T('Andalan Desa', 'Village Mainstay'), T('Selesaikan 50 permintaan papan.', 'Complete 50 board requests.'), T('Sahabat Desa', 'Friend of the Village')),
  A('side_6', 'ui:star', 6, x => x.sideDone, T('Banyak Akal', 'Resourceful'), T('Selesaikan 6 misi sampingan.', 'Complete 6 side quests.')),
  A('friend', 'ui:heart', 8, x => x.hearts, T('Sahabat Karib', 'Best Friends'), T('Capai 8 hati dengan seorang warga.', 'Reach 8 hearts with a villager.')),
  A('pet', 'ui:paw', 1, x => x.pets, T('Teman Setia', 'Loyal Friend'), T('Adopsi hewan peliharaan.', 'Adopt a pet.')),
  // --- adventure & story ---
  A('explorer', 'ui:map', 8, x => x.visited, T('Penjelajah Lembah', 'Valley Explorer'), T('Kunjungi delapan wilayah lembah.', 'Visit all eight regions of the valley.'), T('Penjelajah', 'Pathfinder')),
  A('slayer', 'ui:sword', 100, x => x.stats.kills, T('Penjaga Lorong', 'Tunnel Warden'), T('Kalahkan 100 monster tambang.', 'Defeat 100 mine monsters.')),
  A('golem', 'ui:flame', 1, x => x.flag('boss_ember_golem') ? 1 : 0, T('Bara Padam', 'Embers Out'), T('Kalahkan Golem Bara.', 'Defeat the Ember Golem.'), T('Penakluk Golem', 'Golem Breaker')),
  A('warden', 'ui:gem', 1, x => x.flag('boss_deep_warden') ? 1 : 0, T('Dasar Lembah', 'The Valley Floor'), T('Hadapi Penjaga Kedalaman.', 'Face the Deep Warden.')),
  A('end_restore', 'i:heartstone_shard', 1, x => x.flag('ending_restore') ? 1 : 0, T('Cahaya Kembali', 'The Light Returns'), T('Kembalikan Heartstone ke tempatnya.', 'Return the Heartstone to its place.'), T('Penjaga Cahaya', 'Keeper of the Light')),
  A('end_take', 'i:heartstone', 1, x => x.flag('ending_exploit') ? 1 : 0, T('Mahkota Merah', 'Red Crown'), T('Ambil Heartstone untuk dirimu.', 'Take the Heartstone for yourself.'), T('Raja Heartstone', 'Heartstone Sovereign')),
  A('journal', 'ui:journal', 16, x => x.pages, T('Jurnal Lengkap', 'The Whole Journal'), T('Kumpulkan semua halaman jurnal Mara.', 'Collect every page of Mara\'s journal.'), T('Pewaris Vale', 'Heir of Vale')),
];
export const ACH_IDS = ACHIEVEMENTS.map(a => a.id);
export const ACH = Object.fromEntries(ACHIEVEMENTS.map(a => [a.id, a]));
// Titles are earned through achievements; ids match the achievement that grants them.
export const TITLE_IDS = ACHIEVEMENTS.filter(a => a.title).map(a => a.id);
export const RARITY_ORDER = ['common', 'uncommon', 'rare', 'epic', 'legendary', 'mythic'];
