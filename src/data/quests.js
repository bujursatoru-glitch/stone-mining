// Quest data (PRD §11–12). Main story chapters 1–8, side quests and daily board requests.
// Pure data: the engine lives in src/systems/quests.js. Text is inline bilingual {id, en}.
//
// Quest fields
//   kind 'main' | 'side', chapter (main), giver (npc id shown in the journal / offers the side quest)
//   title, desc            bilingual
//   req   { quests:[ids], flags:[names], zones:[ids], chapter:n }   prerequisites
//   auto  true             start automatically once req is met (main quests). Side quests are offered by the giver.
//   seq   true             objectives are completed one after another (tracker shows the current one)
//   obj   [ objective ]    see OBJECTIVE TYPES below
//   reward { coins, items:{id:q}, flags:[names], hearts:{npc:points} }
//   scene  cinematic id queued when the quest completes (src/data/cinematics.js)
//   chapterEnd n           completing it closes chapter n (emits story:chapter {n: n+1})
//
// OBJECTIVE TYPES (n defaults to 1)
//   talk {npc, lines}               talk to an NPC (lines: dialogue played by the story system)
//   deliver {npc, items:{id:q}, lines}  hand items to an NPC when talking (removed from the bag)
//   have {item, n}                  hold n of an item (bag or key items)
//   collect {item, n}               gain n of an item after the quest started
//   mine {ore?, n}                  break n rock/ore nodes (ore filters by node ore id)
//   discover {item?, rarity?, n}    discover ores (rarity = minimum rarity)
//   sell {n?, coins?}               sell n items / earn coins by selling
//   upgrade {key, level}            tool or facility at least at level
//   enter {zone}                    arrive in a zone hub (or any of its mine floors)
//   floor {zone, floor}             reach a mine floor (deepest record)
//   harvest {crop?, n} plant {crop?, n} craft {recipe?, n} smelt {item?, n}
//   kill {monster?, n} boss {id}    defeat monsters / a boss
//   flag {flag}                     a story flag becomes true (set by interactions/scenes)
//   visit {n}                       visit n different zones
//   donate {n}                      museum holds n donations
//   discoverCount {n}               ore book holds n entries
//   earn {coins}                    lifetime coins earned from selling (stats.earned)
const T = (id, en) => ({ id, en });

export const CHAPTERS = {
  1: T('Warisan di Greenhaven', 'An Inheritance in Greenhaven'),
  2: T('Jembatan ke Mosslight', 'The Bridge to Mosslight'),
  3: T('Lift Mara', 'Mara’s Lift'),
  4: T('Peta Sang Kartografer', 'The Cartographer’s Map'),
  5: T('Dingin yang Menjaga', 'The Guarding Cold'),
  6: T('Taman yang Bernapas', 'The Breathing Garden'),
  7: T('Pesan dari Bintang', 'A Message from the Stars'),
  8: T('Penjaga Kedalaman', 'The Deep Warden'),
  9: T('Epilog: Sinyal Baru', 'Epilogue: A New Signal'),
};

const QUESTS = {};
function Q(id, def) { QUESTS[id] = { id, seq: false, auto: false, req: {}, reward: {}, ...def }; }
const prev = id => ({ quests: [id] });

// ---------------------------------------------------------------------------------------------
// CHAPTER 1 — An Inheritance in Greenhaven
Q('m1_welcome', { kind: 'main', chapter: 1, auto: true, giver: 'bram', req: { flags: ['intro_done'] },
  title: T('Wajah-Wajah Greenhaven', 'Faces of Greenhaven'),
  desc: T('Bram menyarankanmu menyapa Edda di bengkelnya dan Wira di toko. Mereka akan membantumu memulai.', 'Bram suggests greeting Edda at her forge and Wira at the store. They will help you get started.'),
  obj: [
    { type: 'talk', npc: 'edda', lines: 'm1_welcome.edda' },
    { type: 'talk', npc: 'wira', lines: 'm1_welcome.wira' },
  ],
  reward: { coins: 30, items: { rice_ball: 3 }, hearts: { edda: 20, wira: 20 } } });
Q('m1_stones', { kind: 'main', chapter: 1, auto: true, req: prev('m1_welcome'), giver: 'edda', seq: false,
  title: T('Batu Pertama', 'First Stones'),
  desc: T('Ayunkan beliung di tambang tua utara desa. Edda ingin melihat tembaga pertamamu.', 'Swing your pickaxe at the old quarry north of the village. Edda wants to see your first copper.'),
  obj: [
    { type: 'mine', n: 8, where: 'greenhaven' },
    { type: 'collect', item: 'copper_ore', n: 5, where: 'greenhaven' },
  ],
  reward: { coins: 40, items: { coal: 5 } } });
Q('m1_sell', { kind: 'main', chapter: 1, auto: true, req: prev('m1_stones'), giver: 'wira',
  title: T('Harga yang Jujur', 'Honest Prices'),
  desc: T('Wira membeli apa saja yang kamu tambang. Jual hasil tambang di kotak pengiriman atau langsung ke tokonya.', 'Wira buys anything you mine. Sell your haul in the shipping bin or straight to his shop.'),
  obj: [{ type: 'sell', coins: 30, where: 'greenhaven' }],
  reward: { coins: 20, hearts: { wira: 30 } } });
Q('m1_furnace', { kind: 'main', chapter: 1, auto: true, req: prev('m1_sell'), giver: 'edda',
  title: T('Api Tungku', 'Fire in the Furnace'),
  desc: T('Lebur bijih tembaga dengan batubara di tungku untuk membuat batang tembaga pertamamu.', 'Smelt copper ore with coal in the furnace to make your first copper bar.'),
  obj: [{ type: 'have', item: 'copper_bar', n: 1, where: 'greenhaven' }],
  reward: { coins: 50, items: { coal: 5 }, hearts: { edda: 30 } } });
Q('m1_quarry', { kind: 'main', chapter: 1, auto: true, req: prev('m1_furnace'), giver: 'bram', seq: true,
  title: T('Tambang Tua', 'The Old Quarry'),
  desc: T('Lorong tambang tua di bawah Greenhaven sudah lama sepi. Turuni lantainya dan cari jejak Mara.', 'The old shafts beneath Greenhaven have been quiet for years. Descend and look for Mara’s trail.'),
  obj: [
    { type: 'enter', zone: 'mine:greenhaven', where: 'greenhaven' },
    { type: 'floor', zone: 'greenhaven', floor: 3 },
  ],
  reward: { coins: 60, items: { journal_page: 1 }, flags: ['page_quarry'] } });
Q('m1_story', { kind: 'main', chapter: 1, auto: true, req: prev('m1_quarry'), giver: 'bram', chapterEnd: 1, scene: 'chapter_2',
  title: T('Malam Cahaya Padam', 'The Night the Lights Went Out'),
  desc: T('Tunjukkan halaman jurnal Mara kepada Bram. Sepertinya ia tahu lebih banyak daripada yang ia ceritakan.', 'Show Mara’s journal page to Bram. He seems to know more than he lets on.'),
  obj: [{ type: 'talk', npc: 'bram', lines: 'm1_story.bram' }],
  reward: { coins: 80, hearts: { bram: 40 } } });

// ---------------------------------------------------------------------------------------------
// CHAPTER 2 — The Bridge to Mosslight
Q('m2_pickaxe', { kind: 'main', chapter: 2, auto: true, req: prev('m1_story'), giver: 'edda',
  title: T('Beliung yang Lebih Baik', 'A Better Pickaxe'),
  desc: T('Bawa batang tembaga dan koin ke Edda. Beliung tembaga menembus batu yang lebih keras.', 'Bring copper bars and coins to Edda. A copper pickaxe bites through harder rock.'),
  obj: [{ type: 'upgrade', key: 'pickaxe', level: 1, where: 'greenhaven' }],
  reward: { coins: 60, hearts: { edda: 40 } } });
Q('m2_niko', { kind: 'main', chapter: 2, auto: true, req: prev('m2_pickaxe'), giver: 'niko',
  title: T('Peta yang Terputus', 'The Broken Map'),
  desc: T('Niko si kartografer muda sedang kesal. Petanya berhenti tepat di jembatan timur yang runtuh.', 'Niko the young cartographer is frustrated. His map stops right at the collapsed east bridge.'),
  obj: [{ type: 'talk', npc: 'niko', lines: 'm2_niko.niko' }],
  reward: { hearts: { niko: 30 } } });
Q('m2_materials', { kind: 'main', chapter: 2, auto: true, req: prev('m2_niko'), giver: 'bram',
  title: T('Bahan Jembatan', 'Bridge Materials'),
  desc: T('Bram masih ingat cara membangun jembatan tambang. Ia butuh batu dan batang tembaga untuk tiang dan pasaknya.', 'Bram still remembers how to build a mine bridge. He needs stone and copper bars for the posts and pins.'),
  obj: [{ type: 'deliver', npc: 'bram', items: { stone: 25, copper_bar: 2 }, lines: 'm2_materials.bram' }],
  reward: { items: { bridge_kit: 1 }, hearts: { bram: 30 } } });
Q('m2_bridge', { kind: 'main', chapter: 2, auto: true, req: prev('m2_materials'), giver: 'niko',
  title: T('Jembatan Timur', 'The East Bridge'),
  desc: T('Pasang perkakas jembatan di jembatan timur yang runtuh. Hutan Mosslight menunggu di seberang.', 'Fit the bridge kit to the collapsed east bridge. Mosslight Woods waits on the other side.'),
  obj: [{ type: 'flag', flag: 'bridge_repaired', where: 'greenhaven', text: T('Perbaiki jembatan timur', 'Repair the east bridge') }],
  reward: { coins: 100, hearts: { niko: 40 } } });
Q('m2_woods', { kind: 'main', chapter: 2, auto: true, req: prev('m2_bridge'), giver: 'niko', seq: true,
  title: T('Hutan yang Berpendar', 'The Glowing Woods'),
  desc: T('Jelajahi Hutan Mosslight, lalu kembali ke tambang tua untuk mencapai dasarnya.', 'Explore Mosslight Woods, then return to the old quarry to reach its bottom.'),
  obj: [
    { type: 'enter', zone: 'mosslight' },
    { type: 'floor', zone: 'greenhaven', floor: 5 },
  ],
  reward: { coins: 120, items: { journal_page: 1 }, flags: ['page_lift'] } });
Q('m2_lift', { kind: 'main', chapter: 2, auto: true, req: prev('m2_woods'), giver: 'bram', chapterEnd: 2, scene: 'chapter_3',
  title: T('Lift yang Disegel', 'The Sealed Lift'),
  desc: T('Di dasar tambang tua ada lift tua yang disegel dari dalam. Tanyakan pada Bram.', 'At the bottom of the old quarry stands a lift sealed from the inside. Ask Bram about it.'),
  obj: [{ type: 'talk', npc: 'bram', lines: 'm2_lift.bram' }],
  reward: { coins: 80, hearts: { bram: 40 } } });

// ---------------------------------------------------------------------------------------------
// CHAPTER 3 — Mara's Lift: Emberdeep and the Ember Golem
Q('m3_gear', { kind: 'main', chapter: 3, auto: true, req: prev('m2_lift'), giver: 'bram',
  title: T('Roda Gigi yang Hilang', 'The Missing Gear'),
  desc: T('Mara menyembunyikan roda gigi lift di lorong Mosslight. Turuni tambang hutan sampai lantai 5.', 'Mara hid the lift gear in the Mosslight shafts. Descend the forest mine to floor 5.'),
  obj: [{ type: 'floor', zone: 'mosslight', floor: 5 }],
  reward: { items: { lift_gear: 1 }, coins: 100 } });
Q('m3_lantern', { kind: 'main', chapter: 3, auto: true, req: prev('m3_gear'), giver: 'edda',
  title: T('Cahaya untuk Kedalaman', 'Light for the Depths'),
  desc: T('Emberdeep gelap gulita. Edda bisa membuat lentera yang lebih terang dari tembaga dan batubara.', 'Emberdeep is pitch dark. Edda can make a brighter lantern from copper and coal.'),
  obj: [{ type: 'upgrade', key: 'lantern', level: 1, where: 'greenhaven' }],
  reward: { coins: 80, hearts: { edda: 30 } } });
Q('m3_repair', { kind: 'main', chapter: 3, auto: true, req: prev('m3_lantern'), giver: 'bram', scene: 'lift_repaired',
  title: T('Memperbaiki Lift', 'Repairing the Lift'),
  desc: T('Pasang roda gigi, perkuat rangkanya dengan batu, dan hidupkan kembali lift Mara.', 'Fit the gear, brace the frame with stone and bring Mara’s lift back to life.'),
  obj: [{ type: 'upgrade', key: 'lift', level: 1, where: 'greenhaven', text: T('Perbaiki lift di dasar tambang tua', 'Repair the lift at the bottom of the old quarry') }],
  reward: { coins: 150, flags: ['lift_repaired'], hearts: { bram: 40 } } });
Q('m3_emberdeep', { kind: 'main', chapter: 3, auto: true, req: prev('m3_repair'), giver: 'bram', seq: true,
  title: T('Jejak Mara', 'Mara’s Trail'),
  desc: T('Turun dengan lift ke Emberdeep dan ikuti catatan Mara lebih dalam.', 'Ride the lift down to Emberdeep and follow Mara’s notes deeper.'),
  obj: [
    { type: 'enter', zone: 'emberdeep' },
    { type: 'floor', zone: 'emberdeep', floor: 10 },
  ],
  reward: { coins: 250, items: { journal_page: 1 }, flags: ['page_golem'] } });
Q('m3_golem', { kind: 'main', chapter: 3, auto: true, req: prev('m3_emberdeep'), giver: 'edda', chapterEnd: 3, scene: 'chapter_4',
  title: T('Golem Bara', 'The Ember Golem'),
  desc: T('Sesuatu yang besar menjaga dasar Emberdeep. Bersiaplah, lalu hadapi Golem Bara di lantai 20.', 'Something huge guards the bottom of Emberdeep. Prepare, then face the Ember Golem on floor 20.'),
  obj: [{ type: 'boss', id: 'ember_golem', where: 'emberdeep', text: T('Kalahkan Golem Bara (Emberdeep lt. 20)', 'Defeat the Ember Golem (Emberdeep fl. 20)') }],
  reward: { coins: 600, hearts: { edda: 30, bram: 30 } } });

// ---------------------------------------------------------------------------------------------
// CHAPTER 4 — The Cartographer's Map (Sunscar)
Q('m4_survey', { kind: 'main', chapter: 4, auto: true, req: prev('m3_golem'), giver: 'niko', seq: true,
  title: T('Survei Niko', 'Niko’s Survey'),
  desc: T('Niko menyusun peta lengkap lembah, seperti yang dulu dimulai Mara. Ia butuh data dari kedalaman.', 'Niko is drawing a full map of the valley, the one Mara started. He needs readings from the depths.'),
  obj: [
    { type: 'talk', npc: 'niko', lines: 'm4_survey.niko' },
    { type: 'floor', zone: 'mosslight', floor: 10 },
    { type: 'floor', zone: 'emberdeep', floor: 12 },
    { type: 'deliver', npc: 'niko', items: { amber: 2, garnet: 1 }, lines: 'm4_survey.deliver' },
  ],
  reward: { coins: 300, flags: ['cartographer_done'], hearts: { niko: 50 } } });
Q('m4_ruins', { kind: 'main', chapter: 4, auto: true, req: prev('m4_survey'), giver: 'ilse', seq: true, chapterEnd: 4, scene: 'chapter_5',
  title: T('Ukiran di Pasir', 'Carvings in the Sand'),
  desc: T('Peta Niko membuka jalan ke Lembah Sunscar. Ilse ingin melihat pecahan relik dari reruntuhannya.', 'Niko’s map opens the way to Sunscar Basin. Ilse wants to see relic shards from its ruins.'),
  obj: [
    { type: 'enter', zone: 'sunscar' },
    { type: 'floor', zone: 'sunscar', floor: 5 },
    { type: 'deliver', npc: 'ilse', items: { relic_shard: 3 }, lines: 'm4_ruins.ilse' },
  ],
  reward: { coins: 450, items: { journal_page: 1 }, flags: ['page_carvings'], hearts: { ilse: 50 } } });

// ---------------------------------------------------------------------------------------------
// CHAPTER 5 — The Guarding Cold (Frostglass)
Q('m5_coat', { kind: 'main', chapter: 5, auto: true, req: prev('m4_ruins'), giver: 'edda',
  title: T('Mantel Penambang Salju', 'The Snow Miner’s Coat'),
  desc: T('Frostglass Ridge membekukan siapa pun yang tak siap. Edda bisa menjahit mantel berlapis besi dan emas.', 'Frostglass Ridge freezes anyone unprepared. Edda can stitch a coat lined with iron and gold.'),
  obj: [{ type: 'deliver', npc: 'edda', items: { iron_bar: 3, gold_bar: 1 }, lines: 'm5_coat.edda' }],
  reward: { items: { cold_gear: 1 }, flags: ['cold_gear_owned'], hearts: { edda: 40 } } });
Q('m5_ridge', { kind: 'main', chapter: 5, auto: true, req: prev('m5_coat'), giver: 'sera', seq: true, chapterEnd: 5, scene: 'chapter_6',
  title: T('Patung di Dalam Es', 'The Statue in the Ice'),
  desc: T('Catatan Mara menyebut “penjaga yang membeku”. Cari di gua-gua es Frostglass.', 'Mara’s notes mention “a guardian frozen in place”. Search the ice caves of Frostglass.'),
  obj: [
    { type: 'enter', zone: 'frostglass' },
    { type: 'floor', zone: 'frostglass', floor: 10 },
    { type: 'talk', npc: 'sera', lines: 'm5_ridge.sera' },
  ],
  reward: { coins: 600, items: { pump_valve: 1, journal_page: 1 }, flags: ['page_frozen'], hearts: { sera: 40 } } });

// ---------------------------------------------------------------------------------------------
// CHAPTER 6 — The Breathing Garden (Verdant Hollow)
Q('m6_pump', { kind: 'main', chapter: 6, auto: true, req: prev('m5_ridge'), giver: 'sera',
  title: T('Pompa Kuno', 'The Ancient Pump'),
  desc: T('Pasang katup kuno pada pompa di Hutan Mosslight untuk mengeringkan lorong yang banjir.', 'Fit the ancient valve to the pump in Mosslight Woods to drain the flooded shaft.'),
  obj: [{ type: 'flag', flag: 'pump_restored', where: 'mosslight', text: T('Pulihkan pompa kuno di Mosslight', 'Restore the ancient pump in Mosslight') }],
  reward: { coins: 300, hearts: { sera: 30 } } });
Q('m6_garden', { kind: 'main', chapter: 6, auto: true, req: prev('m6_pump'), giver: 'sera', seq: true, chapterEnd: 6, scene: 'chapter_7',
  title: T('Napas Taman', 'The Garden’s Breath'),
  desc: T('Sera yakin denyut di bawah tanah menghidupi taman Verdant Hollow. Bawakan contoh dari kedalamannya.', 'Sera believes the pulse underground keeps Verdant Hollow alive. Bring her samples from its depths.'),
  obj: [
    { type: 'enter', zone: 'verdant' },
    { type: 'floor', zone: 'verdant', floor: 8 },
    { type: 'deliver', npc: 'sera', items: { emerald: 1, jade: 1 }, lines: 'm6_garden.sera' },
  ],
  reward: { coins: 800, items: { journal_page: 1 }, flags: ['page_garden'], hearts: { sera: 60 } } });

// ---------------------------------------------------------------------------------------------
// CHAPTER 7 — A Message from the Stars (Observatory, Starfall, the Ancient Gate)
Q('m7_chart', { kind: 'main', chapter: 7, auto: true, req: prev('m6_garden'), giver: 'ilse',
  title: T('Peta Bintang', 'The Star Chart'),
  desc: T('Ilse bisa menyusun peta bintang dari ukiran relik, asalkan ada safir untuk lensa pembacanya.', 'Ilse can assemble a star chart from the relic carvings, given a sapphire for her reading lens.'),
  obj: [{ type: 'deliver', npc: 'ilse', items: { sapphire: 1, relic_shard: 3 }, lines: 'm7_chart.ilse' }],
  reward: { items: { star_chart: 1 }, hearts: { ilse: 40 } } });
Q('m7_observatory', { kind: 'main', chapter: 7, auto: true, req: prev('m7_chart'), giver: 'niko',
  title: T('Observatorium Tua', 'The Old Observatory'),
  desc: T('Bawa peta bintang ke observatorium Greenhaven dan pecahkan catatan denyut yang direkam sepuluh tahun lalu.', 'Take the star chart to Greenhaven’s observatory and decode the pulse it recorded ten years ago.'),
  obj: [{ type: 'flag', flag: 'observatory_decoded', where: 'greenhaven', text: T('Pecahkan catatan di observatorium', 'Decode the records at the observatory') }],
  reward: { coins: 400, hearts: { niko: 30, ilse: 30 } } });
Q('m7_crater', { kind: 'main', chapter: 7, auto: true, req: prev('m7_observatory'), giver: 'niko', seq: true,
  title: T('Kawah Starfall', 'Starfall Crater'),
  desc: T('Denyut itu menunjuk ke kawah meteor. Di dasarnya mungkin ada kunci menuju kota kuno.', 'The pulse points to the meteor crater. At its bottom may lie the key to the ancient city.'),
  obj: [
    { type: 'enter', zone: 'starfall' },
    { type: 'floor', zone: 'starfall', floor: 10 },
  ],
  reward: { coins: 900, items: { deep_key: 1, journal_page: 1 }, flags: ['page_stars'] } });
Q('m7_gate', { kind: 'main', chapter: 7, auto: true, req: prev('m7_crater'), giver: 'bram', chapterEnd: 7, scene: 'chapter_8',
  title: T('Gerbang Kuno', 'The Ancient Gate'),
  desc: T('Gerbang batu raksasa di Emberdeep punya lubang kunci berbentuk bintang. Gunakan Kunci Kedalaman.', 'The giant stone gate in Emberdeep has a star-shaped keyhole. Use the Deep Key.'),
  obj: [{ type: 'flag', flag: 'gate_opened', where: 'emberdeep', text: T('Buka gerbang kuno di Emberdeep', 'Open the ancient gate in Emberdeep') }],
  reward: { coins: 500, flags: ['chapter7_done'] } });

// ---------------------------------------------------------------------------------------------
// CHAPTER 8 — The Deep Warden
Q('m8_below', { kind: 'main', chapter: 8, auto: true, req: prev('m7_gate'), giver: 'mara', seq: true,
  title: T('Kota di Bawah Urat', 'The City Beneath the Vein'),
  desc: T('Masuki The Vein Below dan turuni kota kuno menuju jantung lembah.', 'Enter The Vein Below and descend the ancient city towards the valley’s heart.'),
  obj: [
    { type: 'enter', zone: 'veinbelow' },
    { type: 'floor', zone: 'veinbelow', floor: 5 },
  ],
  reward: { coins: 1000, items: { journal_page: 1 }, flags: ['page_city'] } });
Q('m8_warden', { kind: 'main', chapter: 8, auto: true, req: prev('m8_below'), giver: 'mara', seq: true, chapterEnd: 8,
  title: T('Penjaga Kedalaman', 'The Deep Warden'),
  desc: T('Sang Penjaga menunggu di lantai terdalam. Hadapi dia, lalu putuskan nasib Heartstone.', 'The Warden waits on the deepest floor. Face it, then decide the Heartstone’s fate.'),
  obj: [
    { type: 'boss', id: 'deep_warden', where: 'veinbelow', text: T('Hadapi Penjaga Kedalaman (Vein Below lt. 10)', 'Face the Deep Warden (Vein Below fl. 10)') },
    { type: 'flag', flag: 'ending_done', text: T('Tentukan nasib Heartstone', 'Decide the Heartstone’s fate') },
  ],
  reward: { coins: 3000 } });
Q('m9_signal', { kind: 'main', chapter: 9, auto: true, req: prev('m8_warden'), giver: 'niko',
  title: T('Sinyal Baru', 'A New Signal'),
  desc: T('Lampu lembah menyala lagi, tapi jurnal Mara mencatat sinyal baru dari langit. Temui Niko.', 'The valley lights are back, but Mara’s journal has logged a new signal from the sky. Meet Niko.'),
  obj: [{ type: 'talk', npc: 'niko', lines: 'm9_signal.niko' }],
  reward: { coins: 500, items: { journal_page: 1 }, flags: ['page_signal', 'postgame'] } });

// ---------------------------------------------------------------------------------------------
// SIDE QUESTS — offered by their giver once the prerequisites are met
Q('s_seeds', { kind: 'side', giver: 'sera', req: prev('m1_welcome'),
  title: T('Benih Pertama', 'First Seeds'),
  desc: T('Sera ingin melihat kebun warisan Mara hidup lagi. Cangkul tanah, tanam benih, dan panen hasilnya.', 'Sera wants to see Mara’s old garden alive again. Till the soil, plant seeds and harvest the crop.'),
  obj: [{ type: 'plant', n: 3, where: 'greenhaven' }, { type: 'harvest', n: 3, where: 'greenhaven' }],
  reward: { coins: 60, items: { strawberry_seed: 5, fertilizer: 5 }, hearts: { sera: 50 } } });
Q('s_safety', { kind: 'side', giver: 'bram', req: prev('m1_stones'),
  title: T('Pelajaran Keselamatan', 'A Safety Lesson'),
  desc: T('“Lendir di tambang itu kecil, tapi jangan diremehkan.” Kalahkan beberapa lendir dan buktikan kamu siap.', '“Mine slimes are small, but never underestimate them.” Defeat a few slimes to prove you are ready.'),
  obj: [{ type: 'kill', monster: 'slime', n: 5, where: 'greenhaven' }],
  reward: { coins: 80, items: { miner_stew: 2 }, hearts: { bram: 40 } } });
Q('s_shine', { kind: 'side', giver: 'wira', req: prev('m1_sell'),
  title: T('Kilau Pertama', 'First Shine'),
  desc: T('Wira berjanji membayar mahal untuk kabar penemuan langka pertamamu.', 'Wira promises a fine reward for news of your first rare find.'),
  obj: [{ type: 'discover', rarity: 'rare', n: 1 }],
  reward: { coins: 200, hearts: { wira: 40 } } });
Q('s_museum', { kind: 'side', giver: 'ilse', req: prev('m1_quarry'),
  title: T('Lemari yang Kosong', 'Empty Cabinets'),
  desc: T('Museum Ilse nyaris kosong sejak tambang ditutup. Sumbangkan lima spesimen.', 'Ilse’s museum has been nearly empty since the mines closed. Donate five specimens.'),
  obj: [{ type: 'donate', n: 5, where: 'greenhaven' }],
  reward: { coins: 300, items: { glow_tea: 2 }, hearts: { ilse: 60 } } });
Q('s_blade', { kind: 'side', giver: 'edda', req: prev('m2_pickaxe'),
  title: T('Bilah yang Tajam', 'A Sharper Blade'),
  desc: T('“Pedang berkarat itu memalukan bengkelku.” Tingkatkan pedangmu di tempat Edda.', '“That rusty sword embarrasses my forge.” Upgrade your sword at Edda’s.'),
  obj: [{ type: 'upgrade', key: 'sword', level: 1, where: 'greenhaven' }],
  reward: { coins: 120, items: { iron_ore: 5 }, hearts: { edda: 50 } } });
Q('s_explorer', { kind: 'side', giver: 'niko', req: prev('m2_bridge'),
  title: T('Jejak Penjelajah', 'Explorer’s Footsteps'),
  desc: T('Niko mengumpulkan cap kunjungan. Datangi empat wilayah berbeda di lembah.', 'Niko collects visit stamps. Set foot in four different regions of the valley.'),
  obj: [{ type: 'visit', n: 4 }],
  reward: { coins: 500, hearts: { niko: 60 } } });
Q('s_geodes', { kind: 'side', giver: 'bram', req: prev('m1_quarry'),
  title: T('Isi Perut Bumi', 'What the Earth Hides'),
  desc: T('Bram rindu membelah geode. Kumpulkan tiga geode dari tambang mana saja.', 'Bram misses cracking geodes. Collect three geodes from any mine.'),
  obj: [{ type: 'collect', item: 'geode', n: 3 }],
  reward: { items: { star_geode: 1 }, coins: 100, hearts: { bram: 40 } } });
Q('s_moon', { kind: 'side', giver: 'sera', req: { quests: ['s_seeds', 'm2_bridge'] },
  title: T('Bunga Bulan', 'The Moonbloom'),
  desc: T('Bunga Bulan hanya mekar bagi petani yang sabar. Panen satu untuk koleksi Sera.', 'Moonbloom only blossoms for patient farmers. Harvest one for Sera’s collection.'),
  obj: [{ type: 'harvest', crop: 'moonbloom', n: 1, where: 'greenhaven' }],
  reward: { coins: 400, items: { glow_tea: 2 }, hearts: { sera: 80 } } });
Q('s_furnace', { kind: 'side', giver: 'edda', req: prev('m1_furnace'),
  title: T('Tungku yang Lapar', 'A Hungry Furnace'),
  desc: T('“Tungku yang dingin cepat retak.” Lebur sepuluh batang logam apa saja.', '“A cold furnace cracks.” Smelt ten metal bars of any kind.'),
  obj: [{ type: 'smelt', n: 10 }],
  reward: { coins: 300, items: { coal: 20 }, hearts: { edda: 50 } } });
Q('s_trader', { kind: 'side', giver: 'wira', req: prev('m2_pickaxe'),
  title: T('Pedagang Ulung', 'Master Trader'),
  desc: T('Wira ingin tahu apakah kamu punya bakat dagang. Hasilkan 3.000 koin dari penjualan.', 'Wira wonders if you have a head for trade. Earn 3,000 coins from selling.'),
  obj: [{ type: 'earn', coins: 3000 }],
  reward: { items: { garden_statue: 1 }, hearts: { wira: 60 } } });
Q('s_fossils', { kind: 'side', giver: 'ilse', req: prev('m4_survey'),
  title: T('Daun dan Kerang', 'Leaves and Shells'),
  desc: T('Ilse menyusun pameran “Lembah yang Dulu Laut”. Ia butuh fosil daun dan fosil kerang.', 'Ilse is curating “The Valley That Was a Sea”. She needs a leaf fossil and a shell fossil.'),
  obj: [{ type: 'deliver', npc: 'ilse', items: { fossil_leaf: 1, fossil_shell: 1 }, lines: 's_fossils.ilse' }],
  reward: { coins: 600, hearts: { ilse: 60 } } });
Q('s_deepmap', { kind: 'side', giver: 'niko', req: prev('m5_coat'),
  title: T('Peta Kedalaman', 'Charting the Deep'),
  desc: T('Niko ingin menandai lantai 15 Frostglass di petanya. Jangan lupa mantelmu.', 'Niko wants floor 15 of Frostglass on his map. Don’t forget your coat.'),
  obj: [{ type: 'floor', zone: 'frostglass', floor: 15 }],
  reward: { coins: 1200, hearts: { niko: 60 } } });
Q('s_collector', { kind: 'side', giver: 'ilse', req: prev('m3_golem'),
  title: T('Buku Ore yang Tebal', 'A Thick Ore Book'),
  desc: T('Catat lima belas jenis ore berbeda di buku koleksimu.', 'Record fifteen different ores in your collection book.'),
  obj: [{ type: 'discoverCount', n: 15 }],
  reward: { coins: 1500, items: { crystal_lamp: 1 }, hearts: { ilse: 50 } } });

export { QUESTS };
export const QUEST_IDS = Object.keys(QUESTS);
export const MAIN_ORDER = QUEST_IDS.filter(id => QUESTS[id].kind === 'main');

// ---------------------------------------------------------------------------------------------
// DAILY BOARD REQUESTS (PRD §10 fair retention: rotating, never punishing missed days).
// pool entries: [npc, itemId, min, max, availability]
//   availability: zone id that must be unlocked | 'season' (crop in season) | null (always)
export const BOARD = {
  perDay: 3,              // fresh offers each day
  maxAccepted: 3,         // accepted requests stay until delivered (no expiry, no penalty)
  bonus: [1.3, 1.6],      // reward = sell price × qty × bonus (normal selling stays worthwhile)
  hearts: 25,             // friendship points for the requester
  pool: [
    ['edda', 'coal', 8, 15, 'greenhaven'], ['edda', 'copper_ore', 8, 14, 'greenhaven'], ['edda', 'copper_bar', 2, 3, 'greenhaven'],
    ['edda', 'iron_ore', 6, 12, 'emberdeep'], ['edda', 'iron_bar', 1, 3, 'emberdeep'], ['edda', 'sulfur', 4, 8, 'emberdeep'], ['edda', 'ember_core', 2, 4, 'emberdeep'],
    ['wira', 'stone', 20, 40, 'greenhaven'], ['wira', 'amber', 1, 2, 'greenhaven'], ['wira', 'gold_ore', 3, 6, 'emberdeep'],
    ['wira', 'citrine', 1, 2, 'sunscar'], ['wira', 'silver_ore', 3, 6, 'frostglass'], ['wira', 'opal', 1, 1, 'verdant'], ['wira', 'egg', 3, 6, 'greenhaven'],
    ['sera', 'turnip', 3, 6, 'season'], ['sera', 'potato', 3, 5, 'season'], ['sera', 'strawberry', 2, 4, 'season'], ['sera', 'corn', 2, 4, 'season'],
    ['sera', 'tomato', 3, 5, 'season'], ['sera', 'pumpkin', 1, 2, 'season'], ['sera', 'frost_cabbage', 1, 3, 'season'], ['sera', 'wild_berry', 4, 8, 'greenhaven'],
    ['sera', 'glowcap', 2, 4, 'mosslight'], ['sera', 'fertilizer', 4, 8, 'greenhaven'],
    ['bram', 'coal', 10, 20, 'greenhaven'], ['bram', 'geode', 1, 2, 'greenhaven'], ['bram', 'slime_gel', 4, 8, 'greenhaven'], ['bram', 'tin_ore', 5, 10, 'mosslight'],
    ['bram', 'rice_ball', 2, 3, 'greenhaven'], ['bram', 'star_geode', 1, 1, 'emberdeep'],
    ['niko', 'bat_wing', 3, 5, 'mosslight'], ['niko', 'fossil_leaf', 1, 1, 'mosslight'], ['niko', 'zinc_ore', 4, 8, 'mosslight'], ['niko', 'relic_shard', 2, 3, 'sunscar'],
    ['niko', 'frost_shard', 2, 4, 'frostglass'], ['niko', 'meteorite', 1, 1, 'starfall'],
    ['ilse', 'fossil_shell', 1, 1, 'sunscar'], ['ilse', 'relic_shard', 1, 3, 'sunscar'], ['ilse', 'jade', 1, 1, 'mosslight'], ['ilse', 'ancient_coin', 1, 1, 'sunscar'],
    ['ilse', 'garnet', 1, 2, 'emberdeep'], ['ilse', 'sapphire', 1, 1, 'frostglass'],
  ],
};
