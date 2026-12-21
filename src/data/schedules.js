// NPC daily routes (owner: SYS life). Each entry: [startMinute, zone|null, tx, ty, opts]
//   startMinute: minutes since midnight of the current day (06:00 = 360; after midnight > 1440)
//   zone null  -> the NPC is indoors (walks to its home door, then goes inside)
//   opts: { face: 'up'|'down'|'left'|'right', anim: 'idle'|'work', wander: radiusTiles }
// Lists per NPC: default, rain (rain/storm days), rest (weekday REST_DAY). The entry with the
// latest start <= now is active; before the first entry the NPC is indoors. Points that are not
// walkable on the current map are snapped to the nearest walkable tile at runtime.
export const REST_DAY = 6;            // weekday index 6 = Minggu / Sunday (day 1 = Senin / Monday)

const gh = 'greenhaven';
export const SCHEDULES = {
  edda: {
    default: [
      [360, gh, 48, 24, { anim: 'work', face: 'right' }],
      [720, gh, 42, 29, { face: 'left' }],
      [780, gh, 48, 24, { anim: 'work', face: 'right' }],
      [1050, gh, 41, 32, { face: 'up', wander: 1 }],
      [1230, null],
    ],
    rain: [
      [360, gh, 48, 24, { anim: 'work', face: 'right' }],
      [1200, null],
    ],
    rest: [
      [480, gh, 62, 38, { face: 'right', anim: 'work' }],
      [900, gh, 42, 29, { face: 'left', wander: 1 }],
      [1170, null],
    ],
  },
  wira: {
    default: [
      [420, gh, 36, 24, { face: 'down' }],
      [720, gh, 39, 29, { face: 'up' }],
      [780, gh, 36, 24, { face: 'down' }],
      [1080, gh, 43, 31, { face: 'down', wander: 2 }],
      [1200, null],
    ],
    rain: [
      [420, gh, 36, 24, { face: 'down' }],
      [1140, null],
    ],
    rest: [
      [540, gh, 40, 32, { face: 'down', wander: 2 }],
      [780, gh, 36, 24, { face: 'down' }],
      [1140, null],
    ],
  },
  ilse: {
    default: [
      [480, gh, 56, 29, { face: 'down' }],
      [660, gh, 44, 27, { anim: 'work', face: 'up' }],
      [780, gh, 56, 29, { face: 'down' }],
      [960, gh, 45, 31, { face: 'left', wander: 1 }],
      [1110, null],
    ],
    rain: [
      [480, gh, 56, 29, { face: 'down' }],
      [1080, null],
    ],
  },
  niko: {
    default: [
      [420, gh, 15, 29, { face: 'down' }],
      [570, gh, 38, 38, { face: 'right', wander: 1 }],
      [720, gh, 60, 18, { anim: 'work', face: 'up' }],
      [930, gh, 42, 31, { face: 'down', wander: 2 }],
      [1080, gh, 15, 29, { face: 'down' }],
      [1170, null],
    ],
    rain: [
      [420, gh, 15, 29, { face: 'down' }],
      [600, gh, 38, 38, { face: 'right' }],
      [840, gh, 15, 29, { face: 'down' }],
      [1080, null],
    ],
    rest: [
      [480, gh, 60, 18, { anim: 'work', face: 'up' }],
      [840, gh, 17, 47, { face: 'down', wander: 1 }],
      [1020, gh, 15, 29, { face: 'down' }],
      [1170, null],
    ],
  },
  bram: {
    default: [
      [390, gh, 23, 19, { face: 'down' }],
      [480, gh, 41, 18, { face: 'up' }],
      [660, gh, 37, 30, { face: 'right', wander: 1 }],
      [840, gh, 23, 39, { face: 'down', wander: 2 }],
      [1020, gh, 23, 19, { face: 'down' }],
      [1200, null],
    ],
    rain: [
      [600, gh, 23, 19, { face: 'down' }],
      [960, null],
    ],
  },
  sera: {
    default: [
      [390, gh, 52, 44, { anim: 'work', face: 'up' }],
      [630, gh, 17, 47, { face: 'down', wander: 1 }],
      [750, gh, 63, 44, { anim: 'work', face: 'right' }],
      [900, gh, 50, 49, { anim: 'work', face: 'up' }],
      [1050, gh, 44, 32, { face: 'down', wander: 2 }],
      [1170, null],
    ],
    rain: [
      [390, gh, 52, 44, { anim: 'work', face: 'up' }],
      [720, gh, 63, 44, { face: 'right' }],
      [960, gh, 50, 49, { anim: 'work', face: 'up' }],
      [1140, null],
    ],
  },
};

// Clock tuning (read by src/systems/time.js).
export const TIME_TUNING = {
  earliestSleep: 18 * 60,       // before this the bed asks "nap until tomorrow?" with a different text
  passoutCoinPct: 0.05,         // collapsing at 02:00 away from home costs a small fee ...
  passoutCoinMax: 200,          // ... capped (the PRD asks for gentle penalties)
};
