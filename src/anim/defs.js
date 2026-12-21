// Shared animation timing. The character rig MUST draw exactly `frames` frames per
// direction for each animation; gameplay reacts to the listed frame events.
// Directions: down, up, side (right; left is mirrored at draw time).
export const PLAYER_ANIMS = {
  idle:     { frames: 4, fps: 3, loop: true },
  walk:     { frames: 8, fps: 10, loop: true, events: { 1: 'step', 5: 'step' } },
  run:      { frames: 8, fps: 14, loop: true, events: { 1: 'step', 5: 'step' } },
  mine:     { frames: 6, durs: [70, 90, 60, 50, 110, 90], events: { 3: 'impact' } },   // windup, raise, top, swing, contact, recover
  hoe:      { frames: 5, durs: [80, 90, 60, 120, 90], events: { 3: 'impact' } },
  water:    { frames: 5, durs: [90, 90, 170, 170, 90], events: { 2: 'impact' } },
  plant:    { frames: 3, durs: [90, 150, 90], events: { 1: 'impact' } },
  attack:   { frames: 5, durs: [50, 50, 60, 90, 80], events: { 2: 'impact' } },
  heavy:    { frames: 7, durs: [120, 120, 120, 60, 60, 120, 120], events: { 3: 'whoosh', 4: 'impact' } },
  hurt:     { frames: 2, durs: [120, 200] },
  dodge:    { frames: 5, durs: [50, 70, 70, 70, 60] },
  interact: { frames: 3, durs: [90, 180, 90], events: { 1: 'impact' } },
  eat:      { frames: 4, durs: [120, 170, 170, 120], events: { 2: 'impact' } },
  victory:  { frames: 4, durs: [120, 120, 160, 600] },
  defeat:   { frames: 5, durs: [100, 120, 150, 200, 700] },
};
// NPCs share the rig: idle, walk, work (hammering / sweeping / writing), talk.
export const NPC_ANIMS = {
  idle: PLAYER_ANIMS.idle, walk: PLAYER_ANIMS.walk,
  work: { frames: 4, fps: 6, loop: true, events: { 2: 'work' } },
  talk: { frames: 4, fps: 5, loop: true },
};
