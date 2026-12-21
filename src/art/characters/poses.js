// Pose library: pose(anim, dir, frame, spec, tool) -> pose object for paintFigure.
// Frame counts / impact frames follow src/anim/defs.js (PLAYER_ANIMS, NPC_ANIMS):
//   mine 6 (impact 3) · hoe 5 (3) · water 5 (2) · plant 3 (1) · attack 5 (2) · heavy 7 (whoosh 3, impact 4)
//   interact 3 (1) · eat 4 (2) · hurt 2 · dodge 5 · victory 4 · defeat 5 · idle 4 · walk 8 · run 8
//   NPC: work 4 (event 2), talk 4.
// Coordinates are anchor-relative (feet at 0, up is negative). Tool grip (x,y) = hand centre.

const D2R = Math.PI / 180;
function base() {
  return { by: 0, bx: 0, hx: 0, hy: 0, lift: 0, sq: 0, feet: [[0, 0], [0, 0]], hands: [[0, 0], [0, 0]], abs: null,
    eyes: 'open', mouth: 'none', blush: 0, sway: 0, bounce: 0, tool: null, item: null, itemBack: null, fx: null, special: null, armBack: null, phase: 0 };
}
const P = o => Object.assign(base(), o);

// Put both hands on a tool grip (two-handed) or only the right hand.
function grip(p, t, two) {
  const a = t.a * D2R;
  const r = [Math.round(t.x - 1), Math.round(t.y - 1)];
  let l = null;
  if (two) { const gx = t.x - Math.cos(a) * 2.6, gy = t.y - Math.sin(a) * 2.6; l = [Math.round(gx - 1), Math.round(gy - 1)]; }
  p.abs = [r, l || (p.abs && p.abs[1]) || null];
  return p;
}
function tool(kind, x, y, a, len, layer, extra) { return Object.assign({ kind, x, y, a, len, layer }, extra || {}); }

// ---------------- locomotion ----------------
const IDLE = {
  d: [{}, {}, { sq: -1 }, { sq: -1, bounce: 1 }],
  s: [{}, {}, { sq: -1 }, { sq: -1, bounce: 1 }],
  u: [{}, {}, { sq: -1 }, { sq: -1, bounce: 1 }],
};
function walk(dir, f, run) {
  const k = run ? 1 : 0;
  // body bob per frame (contact, down, pass, up)
  const bob = [0, 1, 0, -k, 0, 1, 0, -k][f];
  const prevBob = [0, 1, 0, -k, 0, 1, 0, -k][(f + 7) % 8];
  if (dir === 's') {
    const st = run ? [3, 2, 0, -2, -3, -2, 0, 2] : [2, 1, 0, -1, -2, -1, 0, 1];
    const R = st[f], L = -st[f];
    const liftR = [0, 0, 0, 0, 0, 0, -1, -1][f] - (run && (f === 6 || f === 7) ? 1 : 0);
    const liftL = [0, 0, -1, -1, 0, 0, 0, 0][f] - (run && (f === 2 || f === 3) ? 1 : 0);
    const arm = run ? 2 : 1.5;
    return P({ by: bob, bx: run ? 1 : 0, hx: run ? 1 : 0, lift: run && (f === 3 || f === 7) ? -1 : 0,
      feet: [[R, liftR], [L, liftL]],
      hands: [[Math.round(-R * arm / 2), run ? -2 : 0], [Math.round(R * arm / 2), run ? -2 : 0]],
      sway: run ? -2 : -1, bounce: prevBob, mouth: run ? 'open' : 'none' });
  }
  // front / back: feet lift alternately, arms swing (forward = toward camera in d)
  const liftR = [0, 0, 0, 0, 0, 0, -1, -1][f] - (run && f === 7 ? 1 : 0);
  const liftL = [0, 0, -1, -1, 0, 0, 0, 0][f] - (run && f === 3 ? 1 : 0);
  const sw = [1, 1, 1, 0, -1, -1, -1, 0][f] * (run ? 2 : 1);
  const fwd = dir === 'd' ? 1 : -1;
  return P({ by: bob, lift: run && (f === 3 || f === 7) ? -1 : 0, feet: [[0, liftR], [0, liftL]],
    hands: [[run ? (dir === 'd' ? 1 : -1) : 0, -sw * fwd * (run ? 1 : 1) - (run ? 1 : 0)], [run ? (dir === 'd' ? -1 : 1) : 0, sw * fwd - (run ? 1 : 0)]],
    sway: [0, 1, 1, 0, 0, -1, -1, 0][f], bounce: prevBob, mouth: run && dir === 'd' ? 'open' : 'none' });
}

// ---------------- tool actions ----------------
const MINE = {
  s: [
    { by: 1, bx: -1, t: [0, -9, -150, 10] },
    { sq: 1, bx: -1, t: [-3, -15, -165, 10, 'back'], eyes: 'focus', behind: true },
    { bx: -1, hy: -1, t: [-4, -18, 172, 10, 'back'], eyes: 'focus', behind: true },
    { by: 1, bx: 1, sq: -1, t: [6, -9, 18, 10], eyes: 'focus', mouth: 'grit', impact: true },
    { by: 1, bx: 1, sq: -1, t: [6, -9, 8, 10], eyes: 'focus', mouth: 'grit' },
    { t: [3, -10, -50, 10] },
  ],
  d: [
    { by: 1, t: [-5, -9, -100, 10, 'front'] },
    { sq: 1, t: [-6, -20, -98, 9, 'back'], eyes: 'focus', behind: true },
    { hy: -1, t: [-1, -28, -86, 8, 'back'], eyes: 'focus', behind: true },
    { by: 1, sq: -1, t: [-2, -6, 92, 7, 'front', true], eyes: 'focus', mouth: 'grit', impact: true },
    { by: 1, sq: -1, t: [-2, -7, 96, 6, 'front', true], eyes: 'focus', mouth: 'grit' },
    { t: [-4, -8, 150, 9, 'front'] },
  ],
  u: [
    { by: 1, t: [5, -10, -100, 10, 'front'] },
    { sq: 1, t: [4, -18, -110, 9, 'front'] },
    { hy: 1, t: [2, -22, 100, 6, 'front', true] },
    { by: 1, sq: -1, t: [3, -14, -76, 11, 'back'], impact: true },
    { by: 1, sq: -1, t: [3, -13, -80, 10, 'back'] },
    { t: [5, -10, -95, 10, 'front'] },
  ],
};
const HOE = {
  s: [
    { by: 1, bx: -1, t: [1, -10, -145, 11] },
    { sq: 1, bx: -1, t: [-3, -15, -160, 11, 'back'], eyes: 'focus', behind: true },
    { bx: -1, hy: -1, t: [-4, -18, 175, 11, 'back'], eyes: 'focus', behind: true },
    { by: 1, bx: 1, sq: -1, t: [5, -8, 52, 10], eyes: 'focus', mouth: 'grit', impact: true },
    { t: [3, -9, -40, 11] },
  ],
  d: [
    { by: 1, t: [-5, -9, -100, 11, 'front'] },
    { sq: 1, t: [-6, -20, -98, 10, 'back'], eyes: 'focus', behind: true },
    { hy: -1, t: [-1, -28, -86, 9, 'back'], eyes: 'focus', behind: true },
    { by: 1, sq: -1, t: [-2, -5, 90, 8, 'front', true], eyes: 'focus', mouth: 'grit', impact: true },
    { t: [-4, -8, 140, 10, 'front'] },
  ],
  u: [
    { by: 1, t: [5, -10, -100, 11, 'front'] },
    { sq: 1, t: [4, -18, -110, 10, 'front'] },
    { hy: 1, t: [2, -22, 100, 6, 'front', true] },
    { by: 1, sq: -1, t: [4, -12, -80, 9, 'back'], impact: true },
    { t: [5, -10, -95, 10, 'front'] },
  ],
};
const ATTACK = {
  s: [
    { bx: -1, t: [-2, -15, -140, 9], eyes: 'focus' },
    { t: [2, -16, -70, 9], eyes: 'focus' },
    { bx: 1, t: [7, -10, 5, 10], eyes: 'focus', mouth: 'grit', impact: true, smear: [1, -11, 12, -80, 10] },
    { bx: 1, by: 1, t: [5, -7, 60, 9], eyes: 'focus' },
    { t: [3, -9, 75, 8] },
  ],
  d: [
    { t: [-7, -14, -150, 9, 'back'], eyes: 'focus' },
    { t: [-6, -12, -110, 9, 'back'], eyes: 'focus' },
    { by: 1, t: [-2, -6, 80, 9, 'front', true], eyes: 'focus', mouth: 'grit', impact: true, smear: [-1, -8, 10, 165, 25] },
    { by: 1, t: [3, -7, 30, 9, 'front'], eyes: 'focus' },
    { t: [-5, -8, 110, 8, 'front'] },
  ],
  u: [
    { t: [5, -14, -40, 9, 'front'] },
    { t: [4, -15, -80, 9, 'back'] },
    { by: 1, t: [2, -15, -100, 11, 'back'], impact: true, smear: [0, -14, 12, -20, -165] },
    { by: 1, t: [-4, -13, -160, 9, 'back'] },
    { t: [5, -9, -70, 8, 'front'] },
  ],
};
const HEAVY = {
  s: [
    { by: 1, bx: -1, t: [0, -12, -110, 10], eyes: 'focus' },
    { sq: 1, bx: -1, t: [-3, -18, -165, 10, 'back'], eyes: 'focus', behind: true },
    { sq: 1, bx: -1, t: [-3, -18, -170, 10, 'back'], eyes: 'focus', mouth: 'grit', glint: true, behind: true },
    { t: [4, -15, -40, 10], eyes: 'focus', mouth: 'grit', smear: [0, -12, 13, -150, -40], lines: true },
    { by: 2, bx: 1, sq: -1, t: [7, -6, 35, 10], eyes: 'focus', mouth: 'grit', impact: true, smear: [1, -10, 13, -40, 30] },
    { by: 2, bx: 1, sq: -1, t: [7, -6, 38, 10], eyes: 'focus', mouth: 'grit' },
    { t: [3, -9, -20, 10] },
  ],
  d: [
    { by: 1, t: [-3, -11, -100, 10, 'front'], eyes: 'focus' },
    { sq: 1, t: [-1, -28, -90, 10, 'back'], eyes: 'focus', behind: true },
    { sq: 1, t: [-1, -28, -92, 10, 'back'], eyes: 'focus', mouth: 'grit', glint: true, behind: true },
    { t: [-1, -14, 60, 9, 'front'], eyes: 'focus', mouth: 'grit', smear: [-1, -14, 11, -90, 80] },
    { by: 2, sq: -1, t: [-1, -5, 90, 10, 'front', true], eyes: 'focus', mouth: 'grit', impact: true },
    { by: 2, sq: -1, t: [-1, -5, 90, 10, 'front', true], eyes: 'focus', mouth: 'grit' },
    { t: [-4, -8, 120, 9, 'front'] },
  ],
  u: [
    { by: 1, t: [3, -11, -80, 10, 'front'] },
    { sq: 1, t: [0, -21, 100, 8, 'front', true] },
    { sq: 1, t: [0, -21, 102, 8, 'front', true], glint: true },
    { t: [1, -17, -70, 10, 'back'], smear: [1, -16, 12, 60, -70] },
    { by: 2, sq: -1, t: [1, -15, -88, 12, 'back'], impact: true },
    { by: 2, sq: -1, t: [1, -15, -88, 12, 'back'] },
    { t: [5, -9, -60, 9, 'front'] },
  ],
};
const WATER = {
  s: [
    { t: [3, -8, 0, 0, 'front'], tilt: 0 },
    { t: [5, -9, 0, 0, 'front'], tilt: 1 },
    { bx: 1, t: [6, -9, 0, 0, 'front'], tilt: 2, pour: [4, 7], impact: true },
    { bx: 1, t: [6, -9, 0, 0, 'front'], tilt: 2, pour: [4, 7] },
    { t: [3, -8, 0, 0, 'front'], tilt: 0 },
  ],
  d: [
    { t: [-5, -8, 0, 0, 'front'], tilt: 0 },
    { t: [-3, -7, 0, 0, 'front'], tilt: 1 },
    { by: 1, t: [-2, -6, 0, 0, 'front'], tilt: 2, pour: [-1, 5], impact: true },
    { by: 1, t: [-2, -6, 0, 0, 'front'], tilt: 2, pour: [-1, 5] },
    { t: [-5, -8, 0, 0, 'front'], tilt: 0 },
  ],
  u: [
    { t: [6, -9, 0, 0, 'front'], tilt: 0 },
    { t: [6, -11, 0, 0, 'front'], tilt: 1 },
    { t: [6, -12, 0, 0, 'back'], tilt: 2, impact: true },
    { t: [6, -12, 0, 0, 'back'], tilt: 2 },
    { t: [6, -9, 0, 0, 'front'], tilt: 0 },
  ],
};

function toolPose(table, dir, f, kind, tier, flatDefault) {
  const k = table[dir][f]; const [x, y, a, len, layer, flat] = k.t;
  const p = P({ by: k.by | 0, bx: k.bx | 0, sq: k.sq | 0, hy: k.hy | 0, eyes: k.eyes || 'open', mouth: k.mouth || 'none', armsBehind: !!k.behind });
  const t = tool(kind, x, y, a, len, layer || 'front', { tier, flat: !!flat });
  if (kind === 'can') { t.tilt = k.tilt; t.view = dir; t.fx = 1; }
  p.tool = t;
  grip(p, t, kind === 'pickaxe' || kind === 'hoe' || (kind === 'sword' && table === HEAVY));
  if (kind === 'can') p.abs = [[x - 1, y - 1], null];
  // tool hand in front / back view drawn behind the body when the tool is behind
  if (dir === 'u' && (layer === 'back')) p.armBack = 0;
  const fx = [];
  if (k.smear && kind === 'sword') { const [cx, cy, rad, a0, a1] = k.smear; fx.push({ kind: 'smear', x: cx, y: cy, r: rad, a0, a1, c: '#fff8ee', c2: tier >= 3 ? '#a8fff0' : '#d8e4f0' }); }
  if (k.lines && dir === 's') fx.push({ kind: 'lines', x: -8, y: -18, n: 3, len: 4, dir: -1 });
  if (k.glint) { const tip = [x + Math.cos(a * D2R) * len, y + Math.sin(a * D2R) * len]; fx.push({ kind: 'spark', x: Math.round(tip[0]), y: Math.round(tip[1]) }); }
  if (k.pour) fx.push({ kind: 'pour', dx: k.pour[0], dy: k.pour[1], ph: k.impact ? 0 : 1, dir });
  if (fx.length) p.fx = fx;
  p.sway = k.bx ? -k.bx : 0; p.bounce = k.by ? 1 : 0;
  return p;
}

// ---------------- other player actions ----------------
function plant(dir, f) {
  const by = [2, 3, 1][f];
  const p = P({ by, eyes: f === 1 ? 'focus' : 'open', mouth: f === 1 ? 'smile' : 'none', bounce: f === 1 ? 1 : 0 });
  if (dir === 's') { p.abs = [[[3, -6], [6, -3], [2, -7]][f], null]; p.bx = f === 1 ? 1 : 0; p.hx = f === 1 ? 1 : 0; p.hy = f === 1 ? 1 : 0; }
  else if (dir === 'd') { p.abs = [[[-5, -4], [-3, -2], [-6, -5]][f], null]; p.hy = f === 1 ? 1 : 0; }
  else { p.abs = [[[5, -5], [4, -6], [5, -5]][f], null]; }
  if (f === 0 && dir !== 'u') p.item = { kind: 'seed', x: p.abs[0][0], y: p.abs[0][1] - 1 };
  return p;
}
function interact(dir, f) {
  const p = P({ eyes: 'open', mouth: f === 1 ? 'smile' : 'none' });
  if (dir === 's') { p.abs = [[[3, -10], [6, -11], [2, -8]][f], null]; p.bx = f === 1 ? 1 : 0; }
  else if (dir === 'd') { p.abs = [[[-5, -8], [-3, -6], [-6, -7]][f], null]; }
  else { p.abs = [[[5, -12], [3, -15], [5, -9]][f], null]; p.armBack = f === 1 ? 0 : null; }
  return p;
}
function eat(dir, f) {
  const p = P({ eyes: ['open', 'closed', 'happy', 'happy'][f], mouth: ['smile', 'open', 'chew', 'smile'][f], blush: f >= 2 ? 2 : 1 });
  if (dir === 's') { const h = [[3, -10], [5, -14], [5, -14], [3, -9]][f]; p.abs = [h, null]; p.item = { kind: 'food', x: h[0] + 1, y: h[1] - 1, bitten: f >= 2 }; if (f === 3) p.item = null; }
  else if (dir === 'd') { const h = [[-4, -9], [-2, -12], [-2, -12], [-5, -8]][f]; p.abs = [h, null]; p.item = { kind: 'food', x: h[0] + 1, y: h[1] - 1, bitten: f >= 2 }; if (f === 3) p.item = null; }
  else { p.abs = [[[5, -10], [3, -16], [3, -16], [5, -9]][f], null]; }
  if (f === 2) p.by = 0;
  if (f === 1 || f === 2) p.hy = 1;
  return p;
}
function hurt(dir, f) {
  const back = dir === 's' ? -1 : 0;
  if (f === 0) return P({ bx: back, hx: back, hy: -1, eyes: 'hurt', mouth: 'open', hands: [[-1, -3], [1, -3]], sway: dir === 's' ? 2 : 1, bounce: -1, fx: [{ kind: 'sweat', x: dir === 's' ? 5 : 6, y: -25 }] });
  return P({ by: 1, eyes: 'half', mouth: 'frown', hands: [[0, -1], [0, -1]], sway: 1, bounce: 1 });
}
function dodge(dir, f) {
  if (f === 0) return P({ by: 2, bx: dir === 's' ? 1 : 0, hx: dir === 's' ? 1 : 0, eyes: 'focus', hands: [[dir === 's' ? -2 : 0, -1], [dir === 's' ? 1 : 0, -1]], sway: -1 });
  if (f === 4) return P({ by: 1, eyes: 'open', hands: [[0, -1], [0, -1]], sway: 1, bounce: 1 });
  const fx = dir === 's' ? [{ kind: 'lines', x: -8, y: -12, n: 3, len: 4, dir: -1 }] : [{ kind: 'dust', x: -5, y: -1 }];
  return P({ special: 'tuck', phase: f === 2 ? 1 : 0, lift: f === 2 ? -1 : 0, fx });
}
function victory(dir, f) {
  if (f === 0) return P({ by: 2, eyes: 'closed', mouth: 'smile', hands: [[0, -1], [0, -1]], blush: 2 });
  if (f === 1) return P({ lift: -3, eyes: 'happy', mouth: 'open', hands: [[dir === 'u' ? 1 : -1, -10], [dir === 'u' ? -1 : 1, -10]], blush: 2, bounce: 2, sway: 0 });
  if (f === 2) return P({ lift: -4, eyes: 'happy', mouth: 'open', hands: [[0, -11], [0, -2]], blush: 2, bounce: 1, fx: [{ kind: 'spark', x: dir === 's' ? 2 : dir === 'd' ? -8 : 7, y: -30 }] });
  return P({ eyes: 'happy', mouth: 'smile', hands: [[0, -10], [0, 0]], blush: 2, fx: [{ kind: 'spark', x: dir === 's' ? 3 : dir === 'd' ? -9 : 8, y: -29 }] });
}
function defeat(dir, f) {
  if (f === 0) return P({ bx: dir === 's' ? -1 : 0, hy: -1, eyes: 'hurt', mouth: 'open', hands: [[-1, -2], [1, -2]], sway: 1 });
  if (f === 1) return P({ by: 2, hy: 1, eyes: 'half', mouth: 'frown', hands: [[0, 0], [0, 0]], bounce: 1 });
  if (f === 2) return P({ by: 4, hy: 2, eyes: 'closed', mouth: 'frown', hands: [[0, 1], [0, 1]], bounce: 2 });
  return P({ special: 'lying', eyes: f === 3 ? 'closed' : 'dizzy', mouth: 'frown', lift: f === 3 ? -1 : 0, fx: f === 4 ? [{ kind: 'stars' }] : null });
}

// ---------------- NPC work & talk ----------------
function work(dir, f, spec) {
  const w = spec.work || 'write';
  const p = P({});
  if (w === 'hammer') {
    const T = { s: [[3, -14, -110], [2, -17, -150], [7, -8, 10], [5, -10, -20]], d: [[-7, -12, -115], [-7, -15, -135], [-4, -5, 95], [-6, -9, -80]], u: [[5, -14, -80], [5, -17, -60], [3, -12, -90], [5, -11, -70]] }[dir][f];
    p.tool = tool('hammer', T[0], T[1], T[2], 5, dir === 'u' && f === 2 ? 'back' : 'front', { flat: dir !== 's' && f === 2 });
    grip(p, p.tool, false); p.eyes = f === 2 ? 'focus' : 'open'; p.mouth = f === 2 ? 'grit' : 'none';
    if (f === 2) { p.by = 1; p.sq = -1; const a = T[2] * D2R; p.fx = [dir === 'u' ? { kind: 'spark', x: 10, y: -13 } : { kind: 'spark', x: Math.round(T[0] + Math.cos(a) * 6), y: Math.round(T[1] + Math.sin(a) * 6) + 1 }]; }
    if (f === 1) p.sq = 1;
  } else if (w === 'sweep') {
    const A = [100, 82, 62, 84][f];
    if (dir === 's') p.tool = tool('broom', 3, -10, A - 20, 9, 'front');
    else if (dir === 'd') p.tool = tool('broom', -4, -10, [115, 100, 75, 98][f], 8, 'front');
    else p.tool = tool('broom', 4, -10, [-95, -80, -60, -82][f], 8, 'back');
    grip(p, p.tool, true); p.bx = dir === 's' ? [0, 0, 1, 0][f] : 0; p.by = f === 2 ? 1 : 0;
    if (f === 2) { const a = p.tool.a * D2R; p.fx = [{ kind: 'dust', x: Math.round(p.tool.x + Math.cos(a) * 13), y: dir === 'u' ? -12 : 0 }]; }
    p.eyes = 'half';
  } else if (w === 'map') {
    const up = [0, -1, 0, 0][f];
    if (dir === 's') { p.item = { kind: 'map', x: 3, y: -12 + up, w: 4, h: 5 }; p.abs = [[4, -10 + up], [2, -11 + up]]; }
    else if (dir === 'd') { p.item = { kind: 'map', x: -5, y: -11 + up, w: 10, h: 5 }; p.abs = [[-6, -10 + up], [3, -10 + up]]; }
    else { p.abs = [[3, -10 + up], [-5, -10 + up]]; p.armBack = null; }
    p.hy = f === 2 ? 1 : 0; p.eyes = f === 2 ? 'wide' : f === 3 ? 'happy' : 'half'; p.mouth = f === 2 ? 'o' : f === 3 ? 'smile' : 'none';
  } else if (w === 'tend') {
    p.by = 3; const dig = [0, 1, 2, 1][f];
    if (dir === 's') { p.tool = tool('trowel', 5, -5 + dig, 70 + dig * 10, 3, 'front'); p.bx = 1; p.hx = 1; p.hy = 1; }
    else if (dir === 'd') p.tool = tool('trowel', -3, -4 + dig, 90, 3, 'front');
    else p.tool = tool('trowel', 4, -6 + dig, -90, 3, 'back');
    grip(p, p.tool, false); p.eyes = f === 2 ? 'happy' : 'half'; p.mouth = 'smile';
    if (f === 2 && dir !== 'u') p.fx = [{ kind: 'dust', x: dir === 's' ? 9 : -3, y: 0 }];
  } else if (w === 'polish') {
    const c = [0, 1, 0, -1][f];
    if (dir === 's') { p.item = { kind: 'gem', x: 5, y: -11 }; p.abs = [[3 + c, -11], [4, -10]]; p.itemBack = null; }
    else if (dir === 'd') { p.item = { kind: 'gem', x: 0, y: -10 }; p.abs = [[-2 + c, -10], [0, -9]]; }
    else { p.abs = [[2 + c, -11], [-2, -10]]; }
    p.eyes = f === 2 ? 'happy' : 'half'; p.mouth = f === 2 ? 'smile' : 'none';
    if (f === 2 && dir !== 'u') p.fx = [{ kind: 'glint', x: dir === 's' ? 6 : 1, y: dir === 's' ? -13 : -12 }];
  } else if (w === 'write') {
    const c = [0, 1, 2, 1][f];
    if (dir === 's') { p.item = { kind: 'book', x: 1, y: -11 }; p.abs = [[3 + (c > 1 ? 1 : 0), -12 - (f === 2 ? 1 : 0)], [1, -9]]; p.tool = tool('quill', 4 + (c > 1 ? 1 : 0), -12 - (f === 2 ? 1 : 0), -60, 4, 'front'); }
    else if (dir === 'd') { p.item = { kind: 'book', x: -3, y: -10 }; p.abs = [[-3 + c, -11 - (f === 2 ? 1 : 0)], [2, -9]]; p.tool = tool('quill', -2 + c, -11 - (f === 2 ? 1 : 0), -70, 4, 'front'); }
    else { p.abs = [[2 + (c & 1), -11], [-4, -10]]; }
    p.hy = 1; p.eyes = 'half'; p.mouth = f === 2 ? 'smile' : 'none';
  } else if (w === 'survey') {
    const up = [0, 1, 1, 0][f];
    if (dir === 's') { if (up) { p.tool = tool('spyglass', 4, -17, -8, 6, 'front'); p.abs = [[4, -17], [2, -15]]; } else { p.tool = tool('spyglass', 3, -11, -20, 6, 'front'); p.abs = [[2, -11], [1, -10]]; } }
    else if (dir === 'd') { if (up) { p.tool = tool('spyglass', 2, -18, 90, 2, 'front'); p.abs = [[1, -16], [3, -16]]; } else { p.tool = tool('spyglass', -5, -10, -60, 6, 'front'); p.abs = [[-6, -9], null]; } }
    else { p.abs = up ? [[3, -16], [-4, -16]] : [[5, -10], null]; }
    p.eyes = up ? (dir === 's' ? 'closed' : 'open') : 'open'; p.mouth = f === 2 ? 'smile' : 'none';
    if (f === 2 && dir === 's') p.fx = [{ kind: 'glint', x: 11, y: -18 }];
  }
  return p;
}
function talk(dir, f) {
  const p = P({ mouth: ['smile', 'open', 'smile', 'open'][f] });
  if (f === 2) { p.hands = [[dir === 's' ? 2 : dir === 'd' ? 1 : -1, -3], [0, 0]]; p.eyes = 'happy'; p.blush = 2; }
  if (f === 3) { p.hands = [[dir === 's' ? 1 : 0, -2], [0, 0]]; }
  if (f === 1) p.hy = -0;
  return p;
}

// ---------------- entry ----------------
const TOOL_ANIMS = { mine: [MINE, 'pickaxe'], hoe: [HOE, 'hoe'], attack: [ATTACK, 'sword'], heavy: [HEAVY, 'sword'], water: [WATER, 'can'] };
export const ANIM_TOOL = { mine: 'pickaxe', hoe: 'hoe', attack: 'sword', heavy: 'sword', water: 'can' };
// toolKind/tier: the held tool to paint (null = hands only)
export function pose(anim, dir, f, spec, toolKind = null, tier = 0) {
  switch (anim) {
    case 'idle': return P(IDLE[dir][f] || {});
    case 'walk': return walk(dir, f, false);
    case 'run': return walk(dir, f, true);
    case 'plant': return plant(dir, f);
    case 'interact': return interact(dir, f);
    case 'eat': return eat(dir, f);
    case 'hurt': return hurt(dir, f);
    case 'dodge': return dodge(dir, f);
    case 'victory': return victory(dir, f);
    case 'defeat': return defeat(dir, f);
    case 'work': return work(dir, f, spec);
    case 'talk': return talk(dir, f);
  }
  const ta = TOOL_ANIMS[anim];
  if (ta) {
    const p = toolPose(ta[0], dir, f, toolKind || ta[1], tier);
    if (!toolKind) { p.tool = null; p.fx = p.fx && p.fx.filter(x => x.kind !== 'pour' && x.kind !== 'smear'); }
    return p;
  }
  return P({});
}
