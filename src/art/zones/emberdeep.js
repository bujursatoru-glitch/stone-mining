// Emberdeep props (atlas group 'zone:emberdeep'): the volcanic mine camp below Greenhaven.
// Old timber scaffolds and rusted machinery against charcoal basalt, glowing lava rocks and red
// crystals, steam vents, Mara's abandoned camp. Every sprite is baked from the defs in
// src/data/props/emberdeep.js (variants x frames), anchored at the feet (bottom-centre).
//
// Look: top-left light, coloured outlines (darkest tone of the material, lit side one step
// lighter), 4-6 tone hue-shifted ramps, warm rim light from the lava (lower-right edges catch an
// orange glint), violet contact shadows under every grounded object.
import { registerBaker } from '../../render/atlas.js';
import { P } from '../palette.js';
import { mix } from '../color.js';
import { hash2, mulberry32 } from '../../core/rng.js';
import DEFS from '../../data/props/emberdeep.js';
import { TAU, outline, groundShadow, eachEllipse, layer, boulder, shard, flame, twinkle, registerSplit, opq } from './deep-kit.js';
import { BAS, ASH, EMB } from '../tiles/emberdeep.js';

// --- ramps ([0] = outline ... light) ------------------------------------------------------
const WD = P.wood;                                   // ['#24140f','#3d2217','#5c3420','#7d4a2b','#a0663a','#c4894f','#e0b073']
const WDS = ['#1e110e', '#33201a', '#4c3024', '#66412c', '#80563a', '#9c6e4a', '#bc8c5e'];   // sooty old timber
const ROCK = [BAS.ink, BAS.dk, BAS.sh, BAS.base, BAS.hi, BAS.li];
const ROCK2 = [BAS.ink, BAS.sh, BAS.lo, BAS.hi, BAS.li, BAS.warm];
const CR = ['#3a0a18', '#6a1424', '#a01e30', '#d03440', '#f0605a', '#ff9a8a', '#fff0e8'];   // red crystal
const IRON = ['#16121a', '#2a2228', '#40353a', '#58494c', '#74625e', '#958078', '#b8a294'];   // dark warm iron
const RUST = ['#2e140c', '#5a2a16', '#8f4524', '#c0673a', '#e08f5c', '#f5b98c'];
const OLDCU = ['#24100c', '#442016', '#663222', '#84462c', '#a05c38', '#bc7c50'];   // weathered copper boiler
const BRASS = ['#3a2508', '#6b4510', '#a8701a', '#d9a12a', '#f2cd4c', '#fff09a'];
const ORE = ['#2a1010', '#4a1e18', '#6e3024', '#94442c', '#b8623a', '#d8865a'];
const SULF = ['#4a3a0c', '#8a7418', '#c8b028', '#ecd850', '#fff4a0'];
const CANVAS = ['#2e1c14', '#4e3020', '#74492c', '#9a683c', '#bc8a52', '#d8ac72', '#eed0a0'];
const CLOTH_R = ['#2c0e16', '#5a1626', '#8a2232', '#b4383e', '#d85a50'];
const ROPE = ['#3a2a18', '#6a5432', '#9a8050', '#c4a874'];
const STEAM = ['#f0e8e8', '#d8ccd0', '#b8acb8'];
const FIRE = [EMB.dk, EMB.red, EMB.or, EMB.yel, EMB.wh];

// --- timber helpers ---------------------------------------------------------------------------
/** Vertical timber post x..x+w-1, y0..y1: lit left face, shaded right, grain flecks. */
function post(p, x, y0, y1, w, R = WDS) {
  for (let y = y0; y <= y1; y++) for (let i = 0; i < w; i++) {
    let c = i === 0 ? R[5] : i === w - 1 ? R[2] : i === 1 ? R[4] : R[3];
    if (i > 0 && i < w - 1 && hash2(x + i, y >> 1, 11) < 0.14) c = R[2];
    p.set(x + i, y, c);
  }
}
/** Horizontal beam x0..x1 at rows y..y+h-1: lit top edge, shaded underside. */
function beam(p, x0, x1, y, h, R = WDS) {
  for (let x = x0; x <= x1; x++) for (let j = 0; j < h; j++) {
    let c = j === 0 ? R[5] : j === h - 1 ? R[2] : R[4];
    if (j > 0 && j < h - 1 && hash2(x >> 1, y + j, 13) < 0.16) c = R[3];
    p.set(x, y + j, c);
  }
}
/** Thick diagonal brace. */
function brace(p, x0, y0, x1, y1, R = WDS) {
  for (const [x, y] of p.line(x0, y0, x1, y1, null)) { p.set(x, y, R[4]); p.set(x, y + 1, R[3]); p.set(x, y + 2, R[2]); }
}
const nail = (p, x, y) => { p.set(x, y, IRON[1]); p.set(x - 1, y - 1, IRON[4]); };
/** Glowing crack polyline inside mask m: yellow core, orange body, red edges. */
function glowCrack(p, m, x, y, n, seed, dir = 1) {
  const rnd = mulberry32(seed);
  for (let k = 0; k < n; k++) {
    if (!m(x, y)) break;
    const hot = k > 1 && k < n - 2;
    p.set(x, y, hot && rnd() < 0.5 ? EMB.yel : EMB.or);
    if (m(x + 1, y) && rnd() < 0.5) p.set(x + 1, y, EMB.red);
    if (rnd() < 0.55) y++; else x += dir; if (rnd() < 0.25) x -= dir;
  }
}

// --- scaffold ---------------------------------------------------------------------------------------
function scaffold(p) {
  const L = layer(p);
  post(L, 4, 6, 53, 4); post(L, 28, 6, 53, 4);
  brace(L, 7, 30, 28, 50); brace(L, 28, 30, 7, 50);
  beam(L, 1, 34, 6, 4);                                     // head beam
  beam(L, 2, 33, 26, 3);                                    // platform deck front
  for (let x = 2; x <= 33; x++) { L.set(x, 24, WDS[6]); L.set(x, 25, x % 6 === 0 ? WDS[3] : WDS[5]); }   // deck boards (top)
  beam(L, 7, 28, 44, 2);                                    // lower tie
  for (const [x, y] of [[5, 8], [30, 8], [5, 27], [30, 27], [5, 45], [30, 45]]) nail(L, x, y);
  // pulley + rope + bucket
  eachEllipse(18, 12.5, 3, 3, (x, y, dx, dy) => L.set(x, y, dx + dy < -0.4 ? IRON[5] : dx + dy > 0.6 ? IRON[2] : IRON[3]));
  L.set(18, 12, IRON[1]); L.set(17, 11, IRON[6]);
  for (let y = 15; y < 19; y++) L.set(18, y, ROPE[y % 2 ? 2 : 1]);
  for (let y = 19; y < 24; y++) for (let x = 15; x <= 21; x++) L.set(x, y, x === 15 ? WDS[5] : x === 21 ? WDS[2] : y === 20 ? IRON[3] : WDS[4]);
  for (let x = 15; x <= 21; x++) L.set(x, 19, WDS[6]);
  L.set(16, 18, ROPE[2]); L.set(20, 18, ROPE[2]); L.set(17, 17, ROPE[1]); L.set(19, 17, ROPE[1]);
  L.set(18, 18, ROPE[3]);
  // coiled rope on the right post
  eachEllipse(32.5, 36, 2.5, 3, (x, y, dx, dy, d) => { if (d > 0.3) L.set(x, y, dy < 0 ? ROPE[3] : ROPE[1]); });
  // hanging lantern on the left post
  L.set(9, 13, IRON[2]); L.set(9, 14, IRON[2]);
  for (let y = 15; y < 20; y++) for (let x = 8; x <= 11; x++) L.set(x, y, x === 8 || x === 11 || y === 15 || y === 19 ? IRON[2] : y < 17 ? '#fff0b0' : '#ffc050');
  L.set(9, 20, IRON[1]); L.set(10, 20, IRON[1]);
  // stone footings
  for (const fx of [3, 27]) for (let y = 50; y <= 54; y++) for (let x = fx; x < fx + 6; x++) L.set(x, y, y === 50 ? ASH.hi : x === fx ? ASH.base : x === fx + 5 ? BAS.lo : y > 52 ? BAS.base : ASH.lo);
  outline(L, WDS[0], WDS[1]);
  groundShadow(p, 18, 54, 17, 2.5);
  p.draw(L);
  // lantern glow halo + soot on the head beam
  for (const [x, y] of [[7, 16], [12, 17], [9, 21], [10, 12]]) p.blend(x, y, '#ffb050', 0.35);
}

// --- lava rocks -------------------------------------------------------------------------------------
function lavaRock(p, v) {
  const L = layer(p);
  let m;
  if (v === 0) m = boulder(L, 10, 10, 8.5, 6.5, ROCK, { seed: 3, facets: 8, outlined: false, floor: 16 });
  else {
    m = boulder(L, 9, 8, 6.5, 8, ROCK2, { seed: 7, facets: 7, outlined: false, floor: 16 });
    const m2 = boulder(L, 15, 12, 4, 3.5, ROCK, { seed: 9, facets: 4, outlined: false, floor: 16 });
    const m0 = m; m = (x, y) => m0(x, y) || m2(x, y);
  }
  // glowing fissures + heat on the lower rim
  glowCrack(L, m, v ? 8 : 7, v ? 3 : 5, v ? 11 : 9, 31 + v, 1);
  glowCrack(L, m, v ? 12 : 13, v ? 7 : 6, 6, 37 + v, -1);
  for (let x = 0; x < L.w; x++) for (let y = L.h - 1; y > 0; y--) if (opq(L, x, y)) { if (hash2(x, v, 41) < 0.55) L.set(x, y, EMB.red); if (hash2(x, v, 42) < 0.25) L.set(x, y - 1, EMB.dk); break; }
  outline(L, ROCK[0], ROCK[1]);
  for (let x = 0; x < L.w; x++) for (let y = L.h - 1; y > 0; y--) if (opq(L, x, y)) { if (L.get(x, y) !== 0 && hash2(x, 3, 43 + v) < 0.5) L.set(x, y, EMB.dk); break; }
  groundShadow(p, 10, 16, 9, 2);
  p.draw(L);
}

// --- steam vent (6 frames) -------------------------------------------------------------------------
function steamVent(p, v, f) {
  const L = layer(p), cx = 11, by = 31;
  // crusted cone
  eachEllipse(cx, by - 3, 8, 3.6, (x, y, dx, dy, d) => {
    const lit = dx + dy * 1.4 < -0.3;
    L.set(x, y, d < 0.34 ? (d < 0.12 ? (f % 2 ? EMB.yel : EMB.hot) : d < 0.22 ? EMB.or : EMB.red) : d < 0.5 ? BAS.dk : lit ? BAS.hi : dy > 0.4 ? BAS.lo : BAS.base);
  });
  for (const [x, y] of [[cx - 5, by - 4], [cx + 4, by - 2], [cx - 2, by - 1]]) { L.set(x, y, ASH.hi); L.set(x + 1, y, ASH.base); }
  for (const [x, y] of [[cx + 3, by - 5], [cx - 4, by - 2]]) L.set(x, y, SULF[3]);
  outline(L, BAS.ink, BAS.dk);
  groundShadow(p, cx, by - 1, 9, 2.2);
  p.draw(L);
  // steam puffs rising and fading
  for (let k = 0; k < 3; k++) {
    const age = (f + k * 2) % 6, y = by - 6 - age * 4.2, r = 1.6 + age * 0.75, x = cx + Math.sin(age * 1.3 + k) * 1.4;
    const a = [0.85, 0.75, 0.6, 0.45, 0.3, 0.16][age];
    eachEllipse(x, y, r, r * 0.85, (px, py, dx, dy) => {
      const c = dx + dy < -0.5 ? STEAM[0] : dx + dy > 0.6 ? STEAM[2] : STEAM[1];
      if (hash2(px, py, 51 + age) < 0.92) p.blend(px, py, c, a);
    });
  }
}

// --- red crystals (4 frames) ----------------------------------------------------------------------
const CR_LAYOUT = [
  [[8, 20, 15, 2, 0], [4, 21, 9, 2, -2], [12, 21, 10, 2, 2], [6, 22, 5, 1, -1]],
  [[7, 20, 12, 2, -1], [11, 21, 14, 2, 1], [3, 22, 6, 1, -2], [14, 22, 6, 1, 2]],
];
function crystalRed(p, v, f) {
  const L = layer(p);
  boulder(L, 8, 21, 6.5, 2.6, ROCK, { seed: 61 + v, facets: 4, outlined: false, floor: 23 });
  const S = CR_LAYOUT[v];
  for (const [x, by, h, w, lean] of S) shard(L, x, by, h, w, lean, CR);
  // inner glow pulse (frames 1-2) and a glint climbing the tallest shard
  if (f === 1 || f === 2) L.recolor({ [CR[2]]: CR[3] });
  outline(L, CR[0], CR[1]);
  const big = S.reduce((a, b) => (b[2] > a[2] ? b : a));
  const gy = big[1] - 3 - f * Math.floor(big[2] / 4), gx = Math.round(big[0] + big[4] * (1 - (big[1] - gy) / big[2]));
  if (opq(L, gx, gy)) { L.set(gx, gy, CR[6]); if (opq(L, gx, gy + 1)) L.set(gx, gy + 1, CR[5]); }
  if (f === 3) twinkle(L, Math.round(big[0] + big[4]), big[1] - big[2] - 1, '#ffd0c8', 1, '#ffffff');
  groundShadow(p, 8, 23, 7.5, 1.6);
  p.draw(L);
}

// --- old drill (lore) -------------------------------------------------------------------------------
function oldDrill(p) {
  const L = layer(p);
  // tracked chassis
  for (let y = 38; y <= 46; y++) for (let x = 3; x <= 34; x++) {
    const edge = x === 3 || x === 34 || y === 38 || y === 46;
    L.set(x, y, y === 38 ? IRON[5] : edge ? IRON[2] : y < 42 ? IRON[4] : IRON[3]);
  }
  for (let x = 5; x <= 32; x += 3) { L.set(x, 44, IRON[1]); L.set(x + 1, 44, IRON[1]); L.set(x, 43, IRON[5]); }   // track links
  for (const wx of [8, 18.5, 29]) eachEllipse(wx, 42, 3, 3, (x, y, dx, dy, d) => L.set(x, y, d < 0.25 ? IRON[1] : dx + dy < -0.3 ? IRON[5] : IRON[3]));
  // boiler: vertical riveted cylinder
  for (let y = 12; y <= 38; y++) for (let x = 7; x <= 24; x++) {
    const u = (x - 7) / 17; let c = u < 0.12 ? OLDCU[5] : u < 0.35 ? OLDCU[4] : u < 0.72 ? OLDCU[3] : u < 0.92 ? OLDCU[2] : OLDCU[1];
    if (hash2(x, y >> 1, 77) < 0.08) c = '#5e6a5a';
    L.set(x, y, c);
  }
  for (const by of [15, 25, 35]) for (let x = 7; x <= 24; x++) { L.set(x, by, x < 12 ? IRON[5] : x < 19 ? IRON[4] : IRON[2]); L.set(x, by + 1, IRON[1]); if (x % 3 === 0) L.set(x, by, IRON[6]); }
  eachEllipse(15.5, 12, 8.5, 2.4, (x, y, dx, dy) => L.set(x, y, dy < -0.2 ? OLDCU[5] : OLDCU[3]));   // domed top
  // rust streaks + patina
  for (const [x, y0, n] of [[10, 17, 6], [20, 27, 7], [13, 28, 5]]) for (let k = 0; k < n; k++) L.set(x, y0 + k, k % 3 ? RUST[1] : '#5e6a5a');
  // smokestack
  for (let y = 1; y <= 11; y++) for (let x = 11; x <= 15; x++) L.set(x, y, x === 11 ? IRON[5] : x === 15 ? IRON[1] : IRON[3]);
  for (let x = 10; x <= 16; x++) { L.set(x, 1, IRON[6]); L.set(x, 2, IRON[2]); }
  L.set(12, 0, IRON[1]); L.set(13, 0, IRON[1]);
  // pressure gauge
  eachEllipse(19, 20, 2.5, 2.5, (x, y, dx, dy, d) => L.set(x, y, d > 0.55 ? BRASS[2] : '#f0e6cc'));
  L.set(19, 20, '#2a1a1a'); L.set(20, 19, CR[3]);
  // drill arm + conical bit (pointing down-right into the ground)
  for (let x = 24; x <= 37; x++) for (let y = 27; y <= 31; y++) L.set(x, y, y === 27 ? IRON[6] : y === 31 ? IRON[1] : y < 29 ? IRON[4] : IRON[3]);
  for (const x of [27, 31, 35]) { L.set(x, 28, IRON[1]); L.set(x, 29, IRON[2]); }
  for (let y = 31; y <= 47; y++) {                              // conical bit with spiral flutes
    const hw = 6.5 * (1 - (y - 31) / 17), x0 = Math.round(39.5 - hw), x1 = Math.round(39.5 + hw) - 1;
    for (let x = x0; x <= x1; x++) {
      const u = (x - x0 + 0.5) / Math.max(1, x1 - x0 + 1), fl = ((x - 33) * 2 + y * 3) % 9;
      let c = u < 0.25 ? IRON[5] : u < 0.55 ? IRON[4] : u < 0.8 ? IRON[3] : IRON[2];
      if (fl === 0) c = IRON[1]; else if (fl === 1 && u < 0.7) c = IRON[6];
      L.set(x, y, c);
    }
  }
  L.set(39, 47, IRON[6]); L.set(39, 46, IRON[5]);
  // valve wheel on the side
  eachEllipse(9.5, 31, 2.5, 2.5, (x, y, dx, dy, d) => { if (d > 0.4) L.set(x, y, CR[2]); });
  L.set(9, 31, CR[4]); L.set(10, 31, CR[2]);
  outline(L, IRON[0], IRON[1]);
  groundShadow(p, 22, 47, 21, 3);
  p.draw(L);
  // warm rim light from the lava on the lower-right edges
  for (let y = 30; y < 47; y++) for (let x = L.w - 1; x > 0; x--) if (opq(L, x, y)) { if (L.get(x, y) !== 0 && x > 30 && y % 2) p.set(x - 1, y, mix('#d06a30', '#8a3a20', (y & 3) / 4)); break; }
}

// --- conveyor (4 frames, tiles in x) -----------------------------------------------------------------
function conveyor(p, v, f) {
  // rails
  for (let x = 0; x < 16; x++) {
    p.set(x, 3, IRON[5]); p.set(x, 4, IRON[3]); p.set(x, 5, IRON[1]);
    p.set(x, 12, IRON[4]); p.set(x, 13, IRON[2]); p.set(x, 14, IRON[0]);
  }
  // belt with slats sliding east 1px/frame (period 4 = exact loop)
  for (let x = 0; x < 16; x++) for (let y = 6; y <= 11; y++) {
    const s = ((x - f) % 4 + 4) % 4;
    p.set(x, y, s === 0 ? '#1e181c' : s === 1 ? '#4a3e40' : y === 6 ? '#3e3436' : '#342a2e');
  }
  // roller hubs on the front rail (spokes turn with the belt)
  for (const rx of [3, 11]) {
    p.set(rx, 13, IRON[5]); p.set(rx + 1, 13, IRON[3]); p.set(rx, 12, IRON[6]);
    p.set(rx + (f % 2), 14, IRON[2]);
  }
  for (const rx of [7, 15]) { p.set(rx, 4, IRON[1]); p.set(rx, 3, IRON[6]); }
  // contact shadow under the frame
  for (let x = 0; x < 16; x++) p.set(x, 15, '#1a10284c');
}

// --- ore pile -------------------------------------------------------------------------------------------
function orePile(p) {
  const L = layer(p);
  const lumps = [[6, 11, 4, 3, ORE, 81], [15, 11, 4.5, 3.4, ORE, 82], [10, 8, 5, 4, ORE, 83], [17, 13, 2.6, 2, ROCK, 84], [4, 13, 2.6, 2, ROCK, 85], [11, 13, 3, 2, ORE, 86]];
  for (const [x, y, rx, ry, R, s] of lumps) boulder(L, x, y, rx, ry, [R[0], R[1], R[2], R[3], R[4], R[5]], { seed: s, facets: 4, outlined: false, floor: 15 });
  for (const [x, y] of [[9, 6], [13, 9], [7, 10], [16, 10]]) { L.set(x, y, SULF[3]); L.set(x + 1, y, SULF[2]); L.set(x, y + 1, SULF[1]); }
  for (const [x, y] of [[11, 5], [5, 10], [15, 8]]) L.set(x, y, '#e8c0a0');
  outline(L, ORE[0], ORE[1]);
  groundShadow(p, 11, 15, 10, 1.8);
  p.draw(L);
}

// --- tent ----------------------------------------------------------------------------------------------------
function tent(p) {
  const L = layer(p);
  const apexX = 18, apexY = 4, by = 28;
  // back slope (shaded) + front panels
  L.poly([[apexX, apexY], [35, by], [1, by]], CANVAS[3]);
  for (let y = apexY; y <= by; y++) for (let x = 0; x < 38; x++) {
    if (!opq(L, x, y)) continue;
    const t = (y - apexY) / (by - apexY), u = (x - (apexX - t * 17)) / Math.max(1, t * 34);
    let c = u < 0.18 ? CANVAS[5] : u < 0.48 ? CANVAS[4] : u < 0.82 ? CANVAS[3] : CANVAS[2];
    if ((x + Math.round(y * 0.6)) % 7 === 0 && u < 0.5) c = CANVAS[3];      // seams
    if ((x - Math.round(y * 0.6)) % 7 === 0 && u >= 0.5) c = CANVAS[1];
    L.set(x, y, c);
  }
  // door opening (dark interior with a bedroll)
  L.poly([[apexX, apexY + 6], [apexX + 6, by], [apexX - 6, by]], '#1a1014');
  for (let y = by - 4; y <= by; y++) for (let x = apexX - 4; x <= apexX + 3; x++) if (opq(L, x, y)) L.set(x, y, y === by - 4 ? '#5a6a8a' : (x + y) % 3 ? '#3a4868' : '#2a3450');
  // tied-back flaps
  L.poly([[apexX, apexY + 6], [apexX - 7, by], [apexX - 9, by], [apexX - 2, apexY + 6]], CANVAS[5]);
  L.poly([[apexX + 1, apexY + 6], [apexX + 7, by], [apexX + 9, by], [apexX + 3, apexY + 6]], CANVAS[2]);
  for (const [x, y] of [[apexX - 6, 20], [apexX + 6, 20]]) { L.set(x, y, ROPE[2]); L.set(x + 1, y, ROPE[1]); }
  // patch on the left panel
  for (let y = 16; y <= 20; y++) for (let x = 5; x <= 9; x++) L.set(x, y, x === 5 || y === 16 ? CLOTH_R[4] : x === 9 || y === 20 ? CLOTH_R[1] : CLOTH_R[3]);
  for (const [x, y] of [[5, 18], [7, 16], [9, 18], [7, 20]]) L.set(x, y, CANVAS[6]);
  // ridge pole
  L.set(apexX, apexY - 1, WDS[5]); L.set(apexX, apexY - 2, WDS[4]); L.set(apexX + 1, apexY - 1, WDS[2]);
  outline(L, CANVAS[0], CANVAS[1]);
  // guy ropes + pegs
  for (const [x0, y0, x1, y1] of [[3, 24, 0, 30], [34, 24, 37, 30]]) for (const [x, y] of L.line(x0, y0, x1, y1, null)) if (!opq(L, x, y)) L.set(x, y, ROPE[2]);
  L.set(0, 30, WDS[3]); L.set(0, 31, WDS[1]); L.set(37, 30, WDS[3]); L.set(37, 31, WDS[1]);
  groundShadow(p, 18, 29, 18, 2.6);
  p.draw(L);
}

// --- gear wheel (4 frames, 22.5 deg per frame; 12 teeth + 4 spokes loop seamlessly) -----------------------
function gearWheel(p, v, f) {
  const L = layer(p), cx = 13.5, cy = 12.5, R = 9, rot = f * (Math.PI / 8);
  // A-frame stand behind the gear
  brace(L, 5, 26, 12, 13, WDS); brace(L, 22, 26, 15, 13, WDS);
  beam(L, 4, 23, 25, 2, WDS);
  for (let y = 0; y < 28; y++) for (let x = 0; x < 28; x++) {
    const dx = x + 0.5 - cx, dy = y + 0.5 - cy, r = Math.hypot(dx, dy); if (r > R + 2.2) continue;
    let a = Math.atan2(dy, dx) - rot; a = ((a % TAU) + TAU) % TAU;
    const tooth = (a / (TAU / 12)) % 1 < 0.45;
    const spoke = Math.abs(((a + Math.PI / 4) % (Math.PI / 2)) - Math.PI / 4) * r < 1.3;
    const lit = (-dx - dy) / Math.max(1, r);
    let c = null;
    if (r > R) { if (tooth) c = lit > 0.3 ? RUST[4] : lit < -0.3 ? RUST[1] : RUST[2]; }
    else if (r > R - 2.2) c = lit > 0.35 ? RUST[4] : lit < -0.35 ? RUST[1] : RUST[3];
    else if (r < 2.4) c = r < 1.2 ? IRON[1] : lit > 0 ? IRON[5] : IRON[3];
    else if (spoke) c = lit > 0 ? RUST[3] : RUST[2];
    if (c) L.set(x, y, c);
  }
  outline(L, RUST[0], WDS[1]);
  groundShadow(p, 13.5, 27, 11, 1.8);
  p.draw(L);
}

// --- Mara's camp (lore) ---------------------------------------------------------------------------------------
function maraCamp(p) {
  const L = layer(p);
  // bedroll on the left
  for (let y = 15; y <= 21; y++) for (let x = 1; x <= 11; x++) L.set(x, y, y === 15 ? '#6a7aa0' : x === 11 ? '#2a3450' : y > 19 ? '#34405e' : (x + y) % 4 ? '#4a5a80' : '#3e4c70');
  eachEllipse(3, 16.5, 2.5, 2, (x, y, dx, dy) => L.set(x, y, dy < 0 ? '#e8dcc8' : '#c8b8a0'));   // pillow
  // crate desk
  for (let y = 11; y <= 22; y++) for (let x = 13; x <= 26; x++) {
    let c = y === 11 ? WD[6] : y < 14 ? WD[5] : x === 13 ? WD[5] : x === 26 ? WD[2] : (y - 14) % 4 === 3 ? WD[2] : WD[4];
    if (x === 19 && y > 13) c = WD[3];
    L.set(x, y, c);
  }
  // open journal + quill
  for (let y = 9; y <= 12; y++) for (let x = 15; x <= 22; x++) L.set(x, y, x === 18 || x === 19 ? '#c8b494' : y === 9 ? '#fff6e4' : '#efe2c6');
  for (const x of [16, 17, 20, 21]) L.set(x, 10 + (x % 2), '#6a5a5a');
  L.set(23, 7, '#f0f0f0'); L.set(22, 8, '#d8d8e0'); L.set(21, 9, '#4a3a3a');
  // rolled map + small lantern
  for (let x = 14; x <= 18; x++) { L.set(x, 13, '#d9bf90'); L.set(x, 14, '#a88a60'); }
  L.set(14, 13, '#8a2a2a');
  for (let y = 4; y <= 10; y++) for (let x = 23; x <= 26; x++) L.set(x, y, x === 23 || x === 26 || y === 4 || y === 10 ? IRON[2] : y < 7 ? '#fff0b0' : '#ffc050');
  L.set(24, 3, IRON[3]); L.set(25, 3, IRON[3]); L.set(24, 2, IRON[2]);
  // pickaxe leaning on the crate
  for (const [x, y] of L.line(27, 21, 24, 13, null)) { L.set(x, y, WD[5]); L.set(x + 1, y, WD[2]); }
  for (let x = 21; x <= 27; x++) L.set(x, 13 + Math.abs(x - 24) * 0.4, x < 24 ? IRON[5] : IRON[3]);
  outline(L, WD[0], WD[1]);
  groundShadow(p, 14, 22, 14, 2);
  p.draw(L);
  for (const [x, y] of [[22, 6], [27, 7], [24, 11], [21, 5]]) p.blend(x, y, '#ffc060', 0.35);
}

// --- extra set pieces ---------------------------------------------------------------------------------------------
/** Hexagonal basalt column cluster (2 variants). */
function basaltColumns(p, v) {
  const L = layer(p);
  const cols = v ? [[3, 24, 5], [8, 34, 6], [14, 28, 5], [19, 18, 5]] : [[2, 20, 5], [7, 30, 6], [13, 36, 6], [19, 26, 5]];
  const by = 38;
  for (const [x0, h, w] of cols) {
    const top = by - h;
    for (let y = top; y <= by; y++) for (let i = 0; i < w; i++) {
      const u = i / (w - 1);
      let c = u < 0.2 ? BAS.li : u < 0.55 ? BAS.hi : u < 0.85 ? BAS.base : BAS.sh;
      if (y > top + 2 && (y - top) % 9 === 0) c = BAS.dk;
      else if (y > top + 2 && (y - top) % 9 === 8) c = mix(c, BAS.warm, 0.3);
      if (y > by - 4) c = mix(c, BAS.dk, 0.35);
      L.set(x0 + i, y, c);
    }
    for (let i = 0; i < w; i++) { L.set(x0 + i, top, i < w / 2 ? ASH.hi : ASH.base); L.set(x0 + i, top + 1, i < w / 2 ? mix(BAS.li, ASH.hi, 0.5) : BAS.hi); }   // hexagonal caps dusted with ash
    L.set(x0, top, null); L.set(x0 + w - 1, top, null);
  }
  outline(L, BAS.ink, BAS.dk);
  for (let x = 0; x < L.w; x++) if (hash2(x, v, 91) < 0.3 && opq(L, x, by)) L.set(x, by - 1, EMB.dk);
  groundShadow(p, 12, by, 12, 2.2);
  p.draw(L);
}
/** Lava seeping out of a rock lip into a tiny glowing pool (4 frames). */
function magmaSeep(p, v, f) {
  const L = layer(p);
  boulder(L, 8, 9, 7, 6, ROCK, { seed: 101, facets: 5, outlined: false, floor: 14 });
  eachEllipse(8, 20, 6, 2.6, (x, y, dx, dy, d) => L.set(x, y, d > 0.7 ? EMB.red : d > 0.35 ? EMB.or : EMB.yel));
  outline(L, BAS.ink, BAS.dk);
  // the trickle: bright beads sliding down the channel
  for (let y = 6; y <= 18; y++) { const x = 8 + (y > 12 ? 0 : y > 9 ? -1 : 0); L.set(x, y, EMB.or); L.set(x + 1, y, y % 2 ? EMB.red : EMB.dk); if (((y - f * 3) % 12 + 12) % 12 < 2) L.set(x, y, EMB.wh); }
  if (f % 2) { L.set(6, 19, EMB.wh); L.set(10, 20, EMB.yel); } else { L.set(9, 19, EMB.wh); L.set(5, 20, EMB.yel); }
  groundShadow(p, 8, 22, 8, 1.6);
  p.draw(L);
}
/** Yellow sulfur crust on the floor (decal, 2 variants). */
function sulfurCrust(p, v) {
  const pts = v ? [[4, 6], [9, 5], [11, 10], [6, 11]] : [[5, 8], [10, 7], [8, 12]];
  for (const [cx, cy] of pts) {
    eachEllipse(cx, cy, 2.4, 1.6, (x, y, dx, dy, d) => p.set(x, y, d > 0.6 ? SULF[1] : dx + dy < -0.3 ? SULF[4] : SULF[2]));
    p.set(cx - 1, cy - 1, SULF[4]); p.set(cx + 1, cy + 1, SULF[0]);
  }
  for (let i = 0; i < 6; i++) { const x = 2 + Math.floor(hash2(i, v, 111) * 12), y = 3 + Math.floor(hash2(v, i, 112) * 11); p.set(x, y, SULF[3]); }
}
/** Rusted steam pipe on two supports, valve wheel and gauge. */
function steamPipe(p) {
  const L = layer(p);
  for (const sx of [5, 25]) { post(L, sx, 12, 20, 3, WDS); }
  for (let x = 1; x <= 31; x++) for (let y = 7; y <= 12; y++) {
    const c = y === 7 ? RUST[5] : y === 8 ? RUST[4] : y < 11 ? RUST[3] : y === 11 ? RUST[2] : RUST[1];
    L.set(x, y, c);
  }
  for (const jx of [1, 2, 15, 16, 30, 31]) for (let y = 6; y <= 13; y++) L.set(jx, y, y === 6 ? IRON[6] : y < 10 ? IRON[5] : IRON[3]);   // flanges
  for (const [x, y] of [[1, 8], [16, 11], [30, 8]]) L.set(x, y, IRON[1]);
  // valve wheel on top
  for (let y = 3; y <= 6; y++) L.set(9, y, IRON[3]);
  for (let x = 6; x <= 12; x++) { L.set(x, 2, CR[3]); L.set(x, 3, CR[2]); }
  L.set(9, 1, CR[4]);
  // gauge
  eachEllipse(22, 4, 2.5, 2.5, (x, y, dx, dy, d) => L.set(x, y, d > 0.55 ? BRASS[2] : '#f0e6cc'));
  L.set(22, 4, '#2a1a1a'); L.set(23, 3, CR[3]); L.set(22, 7, BRASS[1]);
  // drips of rust
  for (const [x, n] of [[11, 3], [20, 2]]) for (let k = 0; k < n; k++) L.set(x, 13 + k, RUST[1]);
  outline(L, IRON[0], IRON[1]);
  groundShadow(p, 16, 20, 15, 1.8);
  p.draw(L);
  for (const [x, y] of [[13, 5], [14, 4], [15, 3]]) p.blend(x, y, STEAM[0], 0.5);
}

// --- registry: id -> [paint(p, v, f), w, h, ox, oy] ---------------------------------------------------------------
export const ART = {
  mine_scaffold: [p => scaffold(p), 36, 56, 18, 54],
  lava_rock: [(p, v) => lavaRock(p, v), 20, 18, 10, 17],
  steam_vent: [(p, v, f) => steamVent(p, v, f), 22, 34, 11, 32],
  crystal_red: [(p, v, f) => crystalRed(p, v, f), 16, 25, 8, 24],
  old_drill: [p => oldDrill(p), 46, 50, 22, 48],
  conveyor: [(p, v, f) => conveyor(p, v, f), 16, 16, 8, 16],
  ore_pile: [p => orePile(p), 22, 17, 11, 16],
  tent: [p => tent(p), 38, 32, 19, 30],
  gear_wheel: [(p, v, f) => gearWheel(p, v, f), 28, 28, 14, 27],
  mara_camp: [p => maraCamp(p), 30, 24, 15, 23],
  basalt_columns: [(p, v) => basaltColumns(p, v), 26, 41, 13, 39],
  magma_seep: [(p, v, f) => magmaSeep(p, v, f), 16, 24, 8, 23],
  sulfur_crust: [(p, v) => sulfurCrust(p, v), 16, 16, 8, 16],
  steam_pipe: [p => steamPipe(p), 33, 22, 16, 21],
};
registerSplit(registerBaker, 'zone:emberdeep', DEFS, ART, 3);
