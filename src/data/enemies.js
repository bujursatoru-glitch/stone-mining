// Monsters & bosses (PRD combat scope). Owner: SYS combat. Ids are stable (quests, maps, art use them).
// behavior: hop | fly | charge | crawl | float | ranged. Every attack is telegraphed (windup + flash +
// ground marker) and avoidable with the dodge roll. drops: [item, chance, min, max].
// dmg is the damage of one landed attack BEFORE floor scaling and player defense. The player has
// 30 HP for the whole game, so damage stays low: this is a mining game first.
//
// Optional AI / presentation fields (defaults in AI_DEFAULTS):
//   r        hit radius (px)              hh     body height (hit centre = feet - hh/2)
//   fly      hover height (px, 0 = ground) shadow  renderer blob size ('sm'|'md'|'lg')
//   aggro    notice radius (px, needs line of sight)  leash  max distance from home (px)
//   range    distance that triggers the attack     windup telegraph time (s)
//   cd       [min, max] seconds between attacks    knock  knockback taken (1 = normal)
//   armor    flat damage reduction                 coins  [min, max] dropped on death
//   heart    chance to drop a small heart (+HP)    colors [dark, mid, light] hit/death particles
//   light    {r, color, intensity} glow in dark mines   voice  sfx on notice
//   style    behaviour variant: 'ember' (fire patch on landing), 'tank' (slam), 'lash' (cone whip),
//            'blink' (short teleports), 'pack' (double charge)
//   chargeDist / chargeSpeed (charge), keep [min, max] preferred distance + shots/spread/projSpeed (ranged)
export const ENEMIES = {
  slime:        { hp: 8,   dmg: 2,  speed: 30, behavior: 'hop',    xp: 3,  drops: [['slime_gel', .7, 1, 2]], zone: 'greenhaven',
    r: 6, hh: 10, aggro: 72, range: 36, windup: .6, cd: [1.4, 2.2], coins: [1, 2], heart: .14, knock: 1.25,
    colors: ['#2f6b3a', '#6cc25a', '#c8f29a'], voice: 'slime', name: { id: 'Lendir', en: 'Slime' } },
  bat:          { hp: 7,   dmg: 2,  speed: 52, behavior: 'fly',    xp: 4,  drops: [['bat_wing', .5, 1, 1]],
    r: 6, hh: 8, fly: 13, shadow: 'xs', aggro: 92, leash: 210, range: 52, windup: .5, cd: [1.3, 2.1], coins: [1, 3], heart: .08, knock: 1.35,
    colors: ['#3a2440', '#7a5a8c', '#c8a8d8'], voice: 'bat', name: { id: 'Kelelawar Gua', en: 'Cave Bat' } },
  mossling:     { hp: 16,  dmg: 3,  speed: 26, behavior: 'charge', xp: 7,  drops: [['fertilizer', .4, 1, 2], ['glowcap', .1, 1, 1]],
    r: 7, hh: 12, aggro: 80, range: 64, windup: .65, cd: [1.6, 2.4], chargeDist: 74, chargeSpeed: 150, coins: [2, 4], heart: .12,
    colors: ['#2c4a2a', '#5f9a4a', '#b8e08a'], voice: 'growl', name: { id: 'Lumutling', en: 'Mossling' } },
  ember_slime:  { hp: 22,  dmg: 3,  speed: 34, behavior: 'hop',    xp: 9,  drops: [['ember_core', .35, 1, 1], ['slime_gel', .5, 1, 2]],
    r: 7, hh: 11, aggro: 78, range: 40, windup: .55, cd: [1.3, 2.0], coins: [2, 5], heart: .12, style: 'ember',
    colors: ['#7a2418', '#f2702a', '#ffd070'], light: { r: 24, color: '#ff8a3c', intensity: .55 }, voice: 'slime', name: { id: 'Lendir Bara', en: 'Ember Slime' } },
  magma_crab:   { hp: 40,  dmg: 4,  speed: 30, behavior: 'charge', xp: 14, drops: [['ember_core', .5, 1, 2], ['garnet', .05, 1, 1]],
    r: 9, hh: 12, shadow: 'md', aggro: 84, range: 70, windup: .75, cd: [1.8, 2.6], chargeDist: 84, chargeSpeed: 160, armor: 1, knock: .7, coins: [4, 8], heart: .12,
    colors: ['#4a1a1a', '#c2402a', '#ffb050'], light: { r: 18, color: '#ff6a2a', intensity: .35 }, voice: 'growl', name: { id: 'Kepiting Magma', en: 'Magma Crab' } },
  sand_skink:   { hp: 34,  dmg: 4,  speed: 60, behavior: 'crawl',  xp: 12, drops: [['fossil_shell', .06, 1, 1], ['citrine', .05, 1, 1]],
    r: 7, hh: 8, aggro: 96, range: 28, windup: .36, cd: [1.1, 1.8], coins: [4, 8], heart: .1, knock: 1.1,
    colors: ['#6a4a22', '#d0a050', '#f6e0a0'], voice: 'growl', name: { id: 'Kadal Pasir', en: 'Sand Skink' } },
  dust_wisp:    { hp: 28,  dmg: 4,  speed: 40, behavior: 'ranged', xp: 13, drops: [['relic_shard', .12, 1, 1]],
    r: 6, hh: 10, fly: 10, shadow: 'xs', aggro: 110, leash: 220, range: 104, windup: .65, cd: [1.6, 2.4], keep: [56, 92], shots: 1, projSpeed: 84, coins: [4, 8], heart: .1,
    colors: ['#6a5030', '#d8b878', '#fff0c0'], light: { r: 20, color: '#ffd890', intensity: .45 }, voice: 'bat', name: { id: 'Arwah Debu', en: 'Dust Wisp' } },
  frost_bat:    { hp: 36,  dmg: 5,  speed: 58, behavior: 'fly',    xp: 15, drops: [['frost_shard', .5, 1, 1]],
    r: 6, hh: 8, fly: 13, shadow: 'xs', aggro: 96, leash: 220, range: 54, windup: .45, cd: [1.2, 2.0], coins: [5, 9], heart: .1, knock: 1.2,
    colors: ['#24405a', '#6aa8d8', '#e0f4ff'], light: { r: 14, color: '#a8e0ff', intensity: .3 }, voice: 'bat', name: { id: 'Kelelawar Beku', en: 'Frost Bat' } },
  ice_golemite: { hp: 80,  dmg: 6,  speed: 22, behavior: 'charge', xp: 24, drops: [['frost_shard', .7, 1, 3], ['sapphire', .05, 1, 1]],
    r: 10, hh: 16, shadow: 'md', aggro: 80, range: 60, windup: .85, cd: [2.0, 2.8], chargeDist: 60, chargeSpeed: 120, armor: 2, knock: .4, coins: [8, 14], heart: .15, style: 'tank', slamR: 30,
    colors: ['#2a3a5a', '#7ab0d8', '#e8f8ff'], voice: 'growl', name: { id: 'Golemit Es', en: 'Ice Golemite' } },
  spore_puff:   { hp: 50,  dmg: 5,  speed: 28, behavior: 'float',  xp: 20, drops: [['fertilizer', .6, 2, 4]],
    r: 8, hh: 14, fly: 6, aggro: 84, range: 34, windup: .85, cd: [2.0, 2.8], cloudR: 28, coins: [6, 10], heart: .12, knock: .9,
    colors: ['#2a4a40', '#5ad0a8', '#d0fff0'], light: { r: 22, color: '#7ef0d0', intensity: .4 }, voice: 'slime', name: { id: 'Bola Spora', en: 'Spore Puff' } },
  vine_lurker:  { hp: 90,  dmg: 6,  speed: 36, behavior: 'crawl',  xp: 30, drops: [['emerald', .05, 1, 1]],
    r: 9, hh: 12, shadow: 'md', aggro: 88, range: 34, windup: .6, cd: [1.6, 2.4], coins: [8, 14], heart: .15, style: 'lash', lashR: 36, knock: .7,
    colors: ['#1e3a24', '#4a9a52', '#a8e8a0'], voice: 'growl', name: { id: 'Pengintai Sulur', en: 'Vine Lurker' } },
  star_mote:    { hp: 70,  dmg: 6,  speed: 50, behavior: 'fly',    xp: 32, drops: [['starstone', .04, 1, 1]],
    r: 6, hh: 8, fly: 12, shadow: 'xs', aggro: 100, leash: 230, range: 56, windup: .42, cd: [1.3, 2.0], coins: [8, 14], heart: .12, style: 'blink',
    colors: ['#3a2a6a', '#a890f0', '#fff4c8'], light: { r: 22, color: '#d8c8ff', intensity: .5 }, voice: 'bat', name: { id: 'Debu Bintang', en: 'Star Mote' } },
  void_hound:   { hp: 130, dmg: 7,  speed: 62, behavior: 'charge', xp: 45, drops: [['void_essence', .6, 1, 2]],
    r: 8, hh: 11, shadow: 'md', aggro: 104, range: 76, windup: .5, cd: [1.6, 2.3], chargeDist: 92, chargeSpeed: 190, coins: [10, 18], heart: .15, style: 'pack', knock: .8,
    colors: ['#1a1028', '#5a3a8a', '#c8a0ff'], light: { r: 14, color: '#9a6aff', intensity: .3 }, voice: 'growl', name: { id: 'Anjing Hampa', en: 'Void Hound' } },
  warden_shade: { hp: 160, dmg: 7,  speed: 44, behavior: 'ranged', xp: 55, drops: [['void_essence', .8, 1, 2], ['ancient_coin', .1, 1, 1]],
    r: 7, hh: 14, fly: 6, shadow: 'sm', aggro: 112, leash: 230, range: 110, windup: .7, cd: [1.8, 2.6], keep: [60, 96], shots: 3, spread: .32, projSpeed: 92, coins: [12, 20], heart: .15, style: 'blink',
    colors: ['#24102e', '#8a3aa8', '#ffb0e8'], light: { r: 22, color: '#d070ff', intensity: .45 }, voice: 'growl', name: { id: 'Bayang Penjaga', en: 'Warden Shade' } },
};
export const AI_DEFAULTS = {
  r: 6, hh: 10, fly: 0, shadow: 'sm', aggro: 80, leash: 170, range: 40, windup: .6, cd: [1.5, 2.3], knock: 1, armor: 0,
  coins: [1, 3], heart: .1, colors: ['#3a2a3a', '#8a7a8a', '#e8e0e8'], light: null, voice: null, style: null,
  chargeDist: 70, chargeSpeed: 150, keep: [56, 90], shots: 1, spread: .3, projSpeed: 85, slamR: 28, cloudR: 26, lashR: 34,
};
for (const id in ENEMIES) { const e = ENEMIES[id]; e.id = id; for (const k in AI_DEFAULTS) if (e[k] === undefined) e[k] = AI_DEFAULTS[k]; }

// Bosses: single-facing sprites b:<id>:<anim>:<f>. phases: HP ratios where the next phase starts
// (enrage roar, faster patterns, new attacks). attacks: weights per phase [p1, p2, p3].
export const BOSSES = {
  ember_golem: { hp: 600,  dmg: 6, xp: 300, zone: 'emberdeep', drops: [['ruby', 1, 2, 3], ['ember_core', 1, 5, 8], ['journal_page', 1, 1, 1]],
    name: { id: 'Golem Bara', en: 'Ember Golem' }, title: { id: 'Penjaga Tungku Purba', en: 'Keeper of the Ancient Furnace' },
    r: 20, hh: 44, body: [30, 12], speed: 24, shadow: 'xl', armor: 0, coins: [180, 240],
    phases: [.66, .33], speedUp: [1, 1.12, 1.28], ringSpeed: 92, ringMax: 118, ringDmg: 4, rings: [1, 2, 3],
    hazard: 'lava', adds: ['ember_slime'], maxAdds: 3,
    attacks: { slam: [5, 4, 4], sweep: [4, 3, 3], summon: [0, 2, 2], hazard: [0, 3, 4], volley: [0, 0, 0], blink: [0, 0, 0] },
    colors: ['#4a1810', '#e0602a', '#ffd070'], ring: ['#ff7a2a', '#ffd070'], tele: '#ff5a2a',
    light: { r: 64, color: '#ff8a3c', intensity: .8, dy: -26 }, music: 'boss' },
  deep_warden: { hp: 2200, dmg: 9, xp: 1200, zone: 'veinbelow', drops: [['heartstone_shard', 1, 1, 1]],
    name: { id: 'Penjaga Kedalaman', en: 'The Deep Warden' }, title: { id: 'Pelindung Urat Mitos', en: 'Guardian of the Mythic Vein' },
    r: 20, hh: 50, body: [28, 12], speed: 34, shadow: 'xl', armor: 1, coins: [600, 800],
    phases: [.66, .33], speedUp: [1, 1.12, 1.25], ringSpeed: 100, ringMax: 126, ringDmg: 6, rings: [2, 2, 3],
    hazard: 'vein', adds: ['warden_shade', 'void_hound'], maxAdds: 3,
    attacks: { slam: [4, 3, 3], sweep: [4, 3, 3], summon: [0, 2, 2], hazard: [2, 3, 4], volley: [3, 3, 3], blink: [0, 0, 3] },
    colors: ['#1a0a2a', '#9a4ae0', '#ffc8f0'], ring: ['#c060ff', '#ffd0f8'], tele: '#d04aff',
    light: { r: 72, color: '#d070ff', intensity: .85, dy: -30 }, music: 'boss' },
};
for (const id in BOSSES) BOSSES[id].id = id;

// Sword & feel tuning. Angles are HALF arcs in radians (in front of the swing direction).
export const COMBAT = {
  light: { reach: 23, arc: 1.25, mult: [1, 1.25], stamina: 1.5, knock: 95, hitstop: 3, shake: .06, comboWindow: .42, lunge: 46 },
  heavy: { reach: 31, arc: 1.9, mult: 1.8, chargeMult: 2.6, chargeTime: .55, stamina: 5, knock: 175, hitstop: 6, shake: .22, holdToHeavy: .16, lunge: 70 },
  crit: { chance: .08, mult: 1.5 },
  autoAim: { range: 40 },
  stunBonus: 1.5,          // damage multiplier on stunned / staggered targets (charge into a wall, boss weak point)
  dmgFloorScale: .4,       // monster damage grows with depth at 40% of the HP growth
  defensePerSword: .5,     // player defense from sword level (rounded down)
  wakeIframes: 2,
};
// Defeat (player:defeated): wake up at home. Gentle by design: never key items, never kept/rare stacks.
export const DEFEAT = {
  coinPct: .05, coinMax: 250,     // lose 5% of coins, at most 250
  itemStacks: 2, itemPct: .3,     // up to 2 random common/uncommon unkept stacks lose 30%
  hp: 1, st: .6,                  // wake with full health, 60% stamina
  minutes: 90,                    // time passes while you recover (if the time system offers advance())
  zone: 'home', at: 'bed',
};
