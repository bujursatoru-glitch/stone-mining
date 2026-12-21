// Monster sprites (owner: ART creatures). Bakes m:<id>:<anim>:<d|u|s>:<f> for every id in ENEMIES
// (CONTRACTS §16: idle 4, move 4, attack 4 (impact frame 2), hurt 2, die 5). Feet anchored.
// Designs live in mon_a.js / mon_b.js; this module poses, outlines, dissolves and bakes them.
import { registerBaker } from '../../render/atlas.js';
import { PixelCanvas } from '../pixel.js';
import { DIRS, MON_ANIMS, bake, bakeDone, dissolve, outline } from './kit.js';
import { MONSTERS_A, stdPose, FW, FH, FX, FY } from './mon_a.js';
import { MONSTERS_B } from './mon_b.js';

export const MONSTER_ART = { ...MONSTERS_A, ...MONSTERS_B };
const DIE_K = [0.1, 0.3, 0.52, 0.74, 0.94];

// Paint one outlined frame (exported for QA tools/tests).
const dieBase = new Map();   // id|dir -> outlined hurt pose, reused by the 5 die frames while baking
export function paintMonster(id, anim, dir, f) {
  const def = MONSTER_ART[id]; if (!def) return null;
  if (anim === 'die') {
    const key = id + '|' + dir; let base = dieBase.get(key);
    if (!base) { base = new PixelCanvas(FW, FH); def.paint(base, dir, (def.pose || stdPose)('hurt', 0)); outline(base); dieBase.set(key, base); }
    return dissolve(base, DIE_K[f], def.die || 'fade', { feet: FY, flashC: def.flash, mote: def.mote, seed: 11, cx: FX });
  }
  const p = new PixelCanvas(FW, FH);
  const P = (def.pose || stdPose)(anim, f);
  def.paint(p, dir, P);
  outline(p);
  if (def.post) def.post(p, dir, P);          // glows / sparkles that must not be outlined
  return p;
}

// one baker per monster so the loading screen can breathe between them (atlas.ensure yields)
for (const id in MONSTER_ART) registerBaker('creatures', A => {
  for (const anim in MON_ANIMS) for (const dir of DIRS) for (let f = 0; f < MON_ANIMS[anim]; f++) bake(A, `m:${id}:${anim}:${dir}:${f}`, paintMonster(id, anim, dir, f), FX, FY);
  for (const dir of DIRS) dieBase.delete(id + '|' + dir);
  bakeDone();
});
