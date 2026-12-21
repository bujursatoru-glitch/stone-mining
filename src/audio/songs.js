// Original compositions for STONE MINING: THE LOST VEIN, written in a tiny step-sequencer notation.
//
// Song fields: bpm (quarter notes), bar (16th steps per bar: 16 = 4/4, 12 = 6/8 or 3/4), key (MIDI of melody tonic),
//   mode, swing (0..0.3 of a 16th on off-steps), vol, rev (reverb send), dly (delay send), mres (16ths per melody token),
//   inst {mel, mel2, arp, pad, bass}, mix {mel, arp, pad, bass, dr}, arp/bass/dr default patterns, sec {...}, form [...].
// Section: ch (one roman numeral per bar; "I,V" = two chords in a bar; "." = tacet), mel (scale degrees, one token per
//   mres 16ths: 1-7, modifiers ' up , down # sharp b flat; "-" hold; "." rest), optional mel2/harm (diatonic offset for a
//   second voice), arp/bass/dr overrides (null = off), crash (cymbal on entry), nomel.
// Patterns per bar: arp "0-9" chord-tone index; bass R=root 5=fifth 8=octave 3=third 7=seventh r=soft root; drums x X o.
// The leitmotif "the lost vein" (3-2-1 / 5,-6-5) recurs in title, village, cinematic and night.

const A_TITLE = {
  ch: 'I iii vi IV I V IV V',
  mel: '3---2-1- 2---5,--- 1-2-3-5- 6------- 5---3-2- 2---7,-5,- 1-2-3-6- 5-------',
};
const B_TITLE = {
  ch: 'vi IV I V vi IV ii V',
  mel: "6-5-6-1'- 6---4--- 5-3-5-1'- 7---5--- 6-1'-2'-3'- 2'---1'--- 6-5-4-3- 2-------",
};

const A_VIL = {
  ch: 'I IV I V I IV V I',
  mel: "3-23-5 6-54-3 2-31-5, 2-17,-5, 3-23-5 6-1'6-5 4-32-7, 1-----",
};
const B_VIL = {
  ch: 'vi IV I V vi ii V V',
  mel: "6-56-1' 1'-61'-2' 3'-2'1'-5 2'----- 6-56-3 4-34-6 5-45-2 5-----",
};

const A_FARM = {
  ch: 'I IVM7 I V vi IVM7 V7 I',
  mel: "5-3-5-6- 1'---6--- 5-3-2-1- 2------- 3-1-3-5- 6---3'-2'- 7-6-5-4- 3-------",
};
const B_FARM = {
  ch: 'vi V IV I vi V IV V',
  mel: "1'-1'-7-1'- 2'---7--- 6-5-6-1'- 5------- 3'-2'-1'-7- 2'---5--- 6-5-4-3- 2---5,---",
};

const A_FOR = {
  ch: 'i IV i IV VII IV i v',
  mel: '1-2-3-5- 6---5--- 3-2-1-2- 3---6,--- 7,-1-2-4- 3---2--- 1-2-3-1- 5,-------',
};
const B_FOR = {
  ch: 'III VII IV i III VII IV IV',
  mel: "5-6-7-5- 4'---2'--- 1'-7-6-5- 5---3--- 5-6-7-1'- 2'---7--- 6-5-6-7- 6---5---",
};

const A_MINE = {
  ch: 'i VII VI VII i VII iv V',
  mel: '1-3-5-3- 2-4-7,-4- 1-3-6-3- 2---7,--- 5-6-5-3- 4-3-2-4- 3-2-1-6,- 7#,-------',
};
const B_MINE = {
  ch: 'VI VII i i VI VII V V', crash: true,
  mel: "6-5-6-1'- 7-6-7-2'- 3'---1'--- 5------- 6-1'-3'-1'- 2'-7-5-7- 7#---2'--- 7#-6-5-3-",
};

const A_DEEP = {
  ch: 'i II i VII i II iv i',
  mel: '1---.... 2---3--- 1------- 7,---5,--- 5---6--- 6---3--- 4---2--- 1-------',
};
const B_DEEP = {
  ch: 'VI VII i i VI VII II II',
  mel: "3'---1'--- 2'---7--- 1'---5--- ........ 6---1'--- 7---5--- 2'---3'--- 2'------.",
};

const A_CAVE = {
  ch: 'i VI iv v i VI VII i',
  mel: "5---..3'- 1'------. 6---..4- 5------- 3'---2'-1'- 6------- 7---5--- 1-------",
};
const B_CAVE = {
  ch: 'VI VII i i iv v VI VII',
  mel: "3---1--- 2---7,--- 3---5--- 1'------. 4---6--- 5---7--- 6---3'--- 2'---7---",
};

const A_DES = {
  ch: 'I II I II iv II I I',
  mel: '1-2-3-4- 6---5-4- 3-4-3-2- 2------- 4-5-6-5- 4-3-2-3- 2-1-7,-1- 1-------',
};
const B_DES = {
  ch: 'iv iv I I II II I I', crash: true,
  mel: "4'-3'-2'-1'- 6---5--- 5-6-5-4- 3------- 2'-1'-7-6- 5---6--- 5-4-3-2- 1-------",
};

const A_SNOW = {
  ch: 'i VI III VII i iv VI V',
  mel: "5-1'-2'-3'- 3'---1'--- 5-3-5-1'- 7---4--- 3-4-5-1'- 1'---6--- 6-5-3-6- 7#-------",
};
const B_SNOW = {
  ch: 'III VII i VI III VII VI V',
  mel: "3-5-3-2- 2---4--- 3-2-1-5,- 1---6,--- 3-5-1'-7- 7-6-5-4- 3-1-3-6- 5-------",
};

const A_BIO = {
  ch: 'I II I II vi II IM7 II',
  mel: "5-----3- 4---6--- 5-3-1-3- 2------- 1'---7--- 6---4--- 5-7-1'-3'- 2'------.",
};
const B_BIO = {
  ch: 'vi iii V II vi iii II I',
  mel: "6---3--- 5---7--- 5-7-2'-7- 6---4--- 1'-7-6-5- 3-5-7-5- 4-6-2'-6- 5-------",
};

const A_COS = {
  ch: 'I II vii V I II vii II',
  mel: "1'------- 2'------- 7---4--- 5------- 3'---5'--- 4'---2'--- 2'---7--- 6-------",
};
const B_COS = {
  ch: 'vi V II II vi V II I',
  mel: "6-1'-3'-1'- 7-2'-5'-2'- 6-2'-4'-2'- 6------- 3'------- 2'---7--- 4'---2'--- 1'-------",
};

const A_ANC = {
  ch: 'i II i VII i II iv i',
  mel: "5------- 6------- 5---3--- 4------- 1'------- 2'---1'--- 7---6--- 5-------",
};
const B_ANC = {
  ch: 'VI VII i i VI VII II i',
  mel: "3------- 4------- 5---6--- 5------- 1'---3'--- 7------- 6---2'--- 1'-------",
};

const A_BOSS = {
  ch: 'i i VI V i i iv V', crash: true,
  mel: "1--15-1'- 7---5--- 6-5-3-1- 2------- 1--15-3'- 2'-1'-7-5- 6-4-1-4- 5---7---",
};
const B_BOSS = {
  ch: 'VI iv V i VI iv V V', crash: true,
  mel: "3'---1'--- 1'---6--- 7---2'--- 1'------- 3'-2'-1'-7- 6-7-1'-6- 5-7-2'-5'- 5'-------",
};

const A_CIN = {
  ch: 'i VI III VII i VI iv V',
  mel: "5---3--- 3---1--- 5---7--- 4---2--- 5---1'--- 6---5--- 4---6--- 5---7#---",
};
const B_CIN = {
  ch: 'III VII VI III iv i V V',
  mel: "7---5--- 2'---1'--- 3'---1'--- 7---5--- 1'---6--- 5---3--- 2---7#,--- 5-------",
};

const A_NIGHT = {
  ch: 'I vi IV V I vi ii V',
  mel: "5---3- 1---3- 4---6- 5----- 3---5- 1'---6- 4---2- 5-----",
};
const B_NIGHT = {
  ch: 'IV I ii V IV I V I',
  mel: "6-5-4- 3----- 4-3-2- 7,----- 6-1'-6- 5---3- 2---7,- 1-----",
};

export const SONGS = {
  title: {
    bpm: 76, key: 74, mode: 'major', vol: 1.0, rev: 0.45, dly: 0.12,
    inst: { mel: 'flute', mel2: 'harp', arp: 'harp', pad: 'strings', bass: 'fbass' },
    mix: { mel: 1, arp: 0.7, pad: 0.9, bass: 0.7 },
    arp: '0.1.2.3.4.3.2.1.', bass: 'R.......5.......',
    sec: { A: A_TITLE, B: B_TITLE, A2: { ...A_TITLE, harm: -2 }, I: { ch: 'I IV I V', nomel: true } },
    form: ['I', 'A', 'B', 'A2', 'B'],
  },
  village: {
    bpm: 108, bar: 12, key: 67, mode: 'major', vol: 0.9, rev: 0.25,
    inst: { mel: 'flute', mel2: 'pluck', arp: 'pluck', pad: 'organ', bass: 'fbass' },
    mix: { mel: 0.95, arp: 0.8, pad: 0.35, bass: 0.8, dr: 0.8 },
    arp: '0.1.2.3.2.1.', bass: 'R.....5.....',
    dr: { p: 'X.x.x.X.x.x.', t: 'x.....o.....', r: '......x.....' },
    sec: { A: A_VIL, B: B_VIL, A2: { ...A_VIL, harm: -2 }, I: { ch: 'I IV I V', nomel: true, dr: { p: 'o.o.o.o.o.o.' } } },
    form: ['I', 'A', 'B', 'A2', 'B'],
  },
  farm: {
    bpm: 92, key: 72, mode: 'major', vol: 0.8, rev: 0.25, dly: 0.1,
    inst: { mel: 'ocarina', mel2: 'kalimba', arp: 'kalimba', pad: 'pad', bass: 'fbass' },
    mix: { mel: 0.9, arp: 0.6, pad: 0.6, bass: 0.75, dr: 0.6 },
    arp: '0..2..4.3..2..1.', bass: 'R.....R.5.......',
    dr: { p: '..x...x...x...x.', k: 'o.......o.......', r: '....o.......o...' },
    sec: { A: A_FARM, B: B_FARM, A2: { ...A_FARM, harm: -2 } },
    form: ['A', 'B', 'A2', 'B'],
  },
  forest: {
    bpm: 84, key: 64, mode: 'dorian', vol: 0.8, rev: 0.35, dly: 0.15,
    inst: { mel: 'flute', mel2: 'harp', arp: 'harp', pad: 'glass', bass: 'fbass' },
    mix: { mel: 0.95, arp: 0.6, pad: 0.7, bass: 0.7, dr: 0.6 },
    arp: '0.2.1.3.2.4.3.2.', bass: 'R.......R...5...',
    dr: { t: 'x.....x...x.....', p: '....o.......o...' },
    sec: { A: A_FOR, B: B_FOR, A2: { ...A_FOR, harm: 2 } },
    form: ['A', 'B', 'A2', 'B'],
  },
  mine: {
    bpm: 100, key: 69, mode: 'minor', vol: 0.85, rev: 0.3,
    inst: { mel: 'marimba', mel2: 'kalimba', arp: 'pluck', pad: 'pad', bass: 'bass' },
    mix: { mel: 1, arp: 0.5, pad: 0.55, bass: 0.7, dr: 0.75 },
    arp: '0.2.1.2.0.2.1.2.', bass: 'R..R..R.R..R.5..',
    dr: { k: 'x.....x...x.....', c: '....x.......x...', h: '..o...o...o...o.' },
    sec: { A: A_MINE, B: B_MINE, A2: { ...A_MINE, harm: -2 }, I: { ch: 'i VII VI V', nomel: true } },
    form: ['I', 'A', 'B', 'A2', 'B'],
  },
  mine_deep: {
    bpm: 72, key: 62, mode: 'phrygian', vol: 0.55, rev: 0.5, dly: 0.2,
    inst: { mel: 'bell', mel2: 'glass', arp: 'kalimba', pad: 'strings', bass: 'sub' },
    mix: { mel: 0.8, arp: 0.5, pad: 0.8, bass: 0.8, dr: 0.6 },
    arp: '0.....2.....1...', bass: 'R---------------',
    dr: { t: 'x.........o.....', c: '......o.........' },
    sec: { A: A_DEEP, B: B_DEEP },
    form: ['A', 'B'],
  },
  cave: {
    bpm: 66, key: 66, mode: 'minor', vol: 0.55, rev: 0.55, dly: 0.25,
    inst: { mel: 'kalimba', mel2: 'bell', arp: 'kalimba', pad: 'glass', bass: 'sub' },
    mix: { mel: 0.9, arp: 0.45, pad: 0.85, bass: 0.7 },
    arp: '0.....1.....2...', bass: 'R---------------',
    sec: { A: A_CAVE, B: { ...B_CAVE, dr: { t: 'o...............' } } },
    form: ['A', 'B'],
  },
  desert: {
    bpm: 100, key: 62, mode: 'phrydom', vol: 0.95, rev: 0.3,
    inst: { mel: 'reed', mel2: 'pluck', arp: 'pluck', pad: 'pad', bass: 'fbass' },
    mix: { mel: 0.9, arp: 0.65, pad: 0.45, bass: 0.75, dr: 0.8 },
    arp: '0.0.2...1.0.2...', bass: 'R.......R...5...',
    dr: { d: 'x.......x.......', e: '..x...x.....x.x.', p: 'o.o.o.o.o.o.o.o.' },
    sec: { A: A_DES, B: B_DES, A2: { ...A_DES, harm: 2 } },
    form: ['A', 'B', 'A2', 'B'],
  },
  snow: {
    bpm: 78, key: 71, mode: 'minor', vol: 1.0, rev: 0.45, dly: 0.12,
    inst: { mel: 'musicbox', mel2: 'bell', arp: 'harp', pad: 'strings', bass: 'fbass' },
    mix: { mel: 1, arp: 0.5, pad: 0.75, bass: 0.65, dr: 0.5 },
    arp: '0...2...1...2...', bass: 'R.......5.......',
    dr: { j: 'o...o...o...o...' },
    sec: { A: A_SNOW, B: B_SNOW, A2: { ...A_SNOW, harm: -2 } },
    form: ['A', 'B', 'A2', 'B'],
  },
  biolum: {
    bpm: 84, key: 68, mode: 'lydian', vol: 0.68, rev: 0.5, dly: 0.35,
    inst: { mel: 'bell', mel2: 'kalimba', arp: 'kalimba', pad: 'glass', bass: 'sub' },
    mix: { mel: 0.8, arp: 0.55, pad: 0.8, bass: 0.7, dr: 0.45 },
    arp: '0..2..1..3..2.1.', bass: 'R---------------',
    dr: { p: '....o.......o...' },
    sec: { A: A_BIO, B: B_BIO, A2: { ...A_BIO, harm: -2 } },
    form: ['A', 'B', 'A2', 'B'],
  },
  cosmic: {
    bpm: 70, key: 60, mode: 'lydian', vol: 0.6, rev: 0.55, dly: 0.35,
    inst: { mel: 'bell', mel2: 'glass', arp: 'sarp', pad: 'strings', bass: 'sub' },
    mix: { mel: 0.8, arp: 0.5, pad: 0.75, bass: 0.7, dr: 0.5 },
    arp: '0123432101234321', bass: 'R---------------',
    sec: { A: { ...A_COS, dr: { w: '............x...' } }, B: B_COS },
    form: ['A', 'B'],
  },
  ancient: {
    bpm: 64, key: 61, mode: 'phrygian', vol: 0.55, rev: 0.55, dly: 0.1,
    inst: { mel: 'choir', mel2: 'organ', arp: 'bell', pad: 'organ', bass: 'sub' },
    mix: { mel: 0.8, arp: 0.35, pad: 0.6, bass: 0.8, dr: 0.7 },
    arp: '0.......2.......', bass: 'R---------------',
    dr: { t: 'x.......o...o...', b: 'o...............' },
    sec: { A: A_ANC, B: B_ANC },
    form: ['A', 'B'],
  },
  boss: {
    bpm: 150, key: 64, mode: 'harm', vol: 0.65, rev: 0.2,
    inst: { mel: 'lead', mel2: 'brass', arp: 'sarp', pad: 'strings', bass: 'bass' },
    mix: { mel: 0.9, arp: 0.5, pad: 0.6, bass: 0.85, dr: 0.9 },
    arp: '0.1.2.1.0.1.2.1.', bass: 'R.R.R.R.R.R.8.R.',
    dr: { k: 'X..x..x.x..x..x.', s: '....X.......X...', h: 'x.x.x.x.x.x.x.x.' },
    sec: { A: A_BOSS, B: B_BOSS, A2: { ...A_BOSS, harm: -2 } },
    form: ['A', 'B', 'A2', 'B'],
  },
  cinematic: {
    bpm: 70, key: 62, mode: 'minor', vol: 0.95, rev: 0.45,
    inst: { mel: 'strings', mel2: 'piano', arp: 'piano', pad: 'pad', bass: 'fbass' },
    mix: { mel: 1.2, arp: 0.6, pad: 0.7, bass: 0.7, dr: 0.6 },
    arp: '0...1...2...1...', bass: 'R.......5.......',
    sec: { A: { ...A_CIN, dr: { b: 'o...............' } }, B: { ...B_CIN, crash: true } },
    form: ['A', 'B'],
  },
  night: {
    bpm: 84, bar: 12, key: 63, mode: 'major', vol: 1.0, rev: 0.4, dly: 0.12,
    inst: { mel: 'musicbox', mel2: 'harp', arp: 'harp', pad: 'pad', bass: 'fbass' },
    mix: { mel: 0.9, arp: 0.45, pad: 0.6, bass: 0.55 },
    arp: '0...1...2...', bass: 'R...........',
    sec: { A: A_NIGHT, B: B_NIGHT, A2: { ...A_NIGHT, harm: -2 } },
    form: ['A', 'B', 'A2', 'B'],
  },
};

// Short musical stingers on the music bus (music ducks under them).
// notes: [instrument, midi, startBeat, durBeats, vel]; drums: [drum, startBeat, vel].
export const STINGERS = {
  discover: { bpm: 120, notes: [['harp', 67, 0, 1, .8], ['harp', 71, .25, 1, .8], ['harp', 74, .5, 1, .8], ['harp', 79, .75, 2, .9], ['strings', 55, 0, 3, .8], ['strings', 62, 0, 3, .7], ['strings', 71, .75, 2.5, .7], ['bell', 83, 1, 2, .7]] },
  discover_mythic: { bpm: 72, notes: [['choir', 57, 0, 3, .9], ['choir', 64, 0, 3, .8], ['choir', 69, 0, 3, .8], ['strings', 45, 0, 3, .9], ['choir', 53, 3, 3, .9], ['choir', 60, 3, 3, .8], ['choir', 65, 3, 3, .8], ['strings', 41, 3, 3, .9], ['choir', 57, 6, 4, 1], ['choir', 64, 6, 4, .9], ['choir', 69, 6, 4, .9], ['choir', 73, 6, 4, .8], ['strings', 45, 6, 4, 1], ['bell', 81, 6, 3, .8]], drums: [['b', 0, .8], ['b', 3, .7], ['b', 6, 1], ['x', 6, .7]] },
  unlock: { bpm: 120, notes: [['harp', 60, 0, 1, .8], ['harp', 64, .25, 1, .8], ['harp', 67, .5, 1, .8], ['harp', 72, .75, 1, .8], ['brass', 60, 1, 2.5, .8], ['brass', 64, 1, 2.5, .7], ['brass', 67, 1, 2.5, .7], ['bell', 84, 1, 2, .7], ['bell', 79, 1.5, 2, .6]], drums: [['b', 1, .7], ['x', 1, .5]] },
  boss: { bpm: 90, notes: [['brass', 40, 0, .5, 1], ['brass', 47, 0, .5, .9], ['brass', 41, 1, .5, 1], ['brass', 48, 1, .5, .9], ['brass', 40, 2, 2, 1], ['brass', 46, 2, 2, .9], ['choir', 64, 2, 2.5, .8], ['choir', 70, 2, 2.5, .8], ['strings', 28, 0, 4.5, 1]], drums: [['b', 0, 1], ['b', 1, 1], ['b', 2, 1], ['x', 2, .8]] },
  victory: { bpm: 132, notes: [['brass', 67, 0, .4, .9], ['brass', 67, .5, .4, .9], ['brass', 67, 1, .4, .9], ['brass', 72, 1.5, 2.5, 1], ['brass', 64, 1.5, 2.5, .8], ['brass', 76, 1.5, 2.5, .8], ['harp', 84, 1.5, 1, .8], ['harp', 88, 1.75, 1, .8], ['harp', 91, 2, 1, .8], ['harp', 96, 2.25, 2, .8], ['strings', 48, 1.5, 3, .9]], drums: [['s', 0, .6], ['s', .5, .6], ['s', 1, .7], ['b', 1.5, 1], ['x', 1.5, .8]] },
  defeat: { bpm: 70, notes: [['piano', 69, 0, 1, .7], ['piano', 67, 1, 1, .7], ['piano', 65, 2, 1, .7], ['piano', 64, 3, 2, .7], ['strings', 50, 0, 5, .8], ['strings', 57, 0, 5, .7], ['strings', 53, 2, 3, .6]] },
  chapter: { bpm: 76, notes: [['flute', 78, 0, 1, .8], ['flute', 76, 1, .5, .8], ['flute', 74, 1.5, .5, .8], ['flute', 76, 2, 2, .8], ['harp', 62, 0, 2, .7], ['harp', 66, .5, 2, .7], ['harp', 69, 1, 2, .7], ['strings', 50, 0, 4, .8], ['strings', 57, 0, 4, .7], ['bell', 86, 2, 2, .6]] },
};
STINGERS.discover_rare = STINGERS.discover;
STINGERS.discover_epic = STINGERS.discover;
STINGERS.discover_legendary = STINGERS.unlock;
