// The Vein Below props (atlas group 'zone:veinbelow'): monumental ruins of an ancient city carved
// into violet bedrock. Fluted columns with glowing vein inlays, hooded guardian statues, the
// sealed Ancient Gate (pulsing heart sigil) and its sunken open form, magenta vein crystals, the
// Heart Altar with its floating core, teal spirit-fire braziers, rune floor decals, urns.
// Baked from the defs in src/data/props/veinbelow.js (variants x frames), anchored at the feet.
//
// Look: violet stone lit from the top-left (lit side one step lighter outline), magenta veins as
// the warm accent, teal runes/spirit fire as the cool accent; violet contact shadows.
import { registerBaker } from '../../render/atlas.js';
import { mix } from '../color.js';
import { hash2 } from '../../core/rng.js';
import DEFS from '../../data/props/veinbelow.js';
import { outline, groundShadow, eachEllipse, layer, boulder, shard, flame, twinkle, registerSplit, opq, field } from './deep-kit.js';
import { STN, SLAB, TEAL, VEIN } from '../tiles/veinbelow.js';

// --- ramps ([0] = outline ... light) ---------------------------------------------------------
const S = [STN.ink, STN.dk, STN.sh, STN.lo, STN.base, STN.hi, STN.li, STN.pale];
const SW = ['#1a1220', '#2a2034', '#3a2e46', '#4c3e58', '#5e4e6a', '#74627e', '#8e7c96', '#aa98ae'];   // weathered statue stone
const VC = ['#3a0a2a', '#6a1444', '#a82060', '#e03a80', '#ff6aa8', '#ffb0d0', '#fff0f6'];             // vein crystal
const HEART = ['#3a0614', '#6e0c24', '#a81834', '#e0304a', '#ff6a6a', '#ffb0a0', '#fff0e8'];
const SPIRIT = ['#0e3a40', '#1e7070', '#2ec0b0', '#7ef0d8', '#e8fff8'];
const BRONZE = ['#2a1a10', '#4a3018', '#6e4a22', '#987030', '#c09848', '#e0c070'];
const LICHEN = ['#24382e', '#365444', '#4c7058'];
const PULSE = [0, 1, 2, 1];                     // 4-frame glow pulse level

/** Cylinder shade across width w at column i (lit left). */
const cyl = (i, w, R, o = 0) => { const u = (i + 0.5) / w; return R[u < 0.15 ? 6 + o : u < 0.4 ? 5 + o : u < 0.7 ? 4 + o : u < 0.88 ? 3 + o : 2 + o]; };
/** Stepped plinth (x0..x1, rows y0..y1): lit top row, shaded front, dark foot. */
function plinth(L, x0, x1, y0, y1, R = S) {
  for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) L.set(x, y, y === y0 ? R[6] : x === x0 ? R[5] : x === x1 ? R[2] : y === y1 ? R[2] : y === y0 + 1 ? R[5] : R[4]);
}

// --- ancient pillar (2 variants) --------------------------------------------------------------
function pillar(p, v) {
  const L = layer(p), cx = 10, top = 6, by = 63;
  plinth(L, 2, 17, by - 5, by - 3); plinth(L, 1, 18, by - 2, by);
  // fluted shaft
  const x0 = 5, w = 10;
  for (let y = top + 6; y < by - 5; y++) for (let i = 0; i < w; i++) {
    let c = cyl(i, w, S); if (i % 3 === 2) c = S[Math.max(2, S.indexOf(c) - 2)];
    if (i % 3 === 0 && i > 0) c = S[Math.min(7, S.indexOf(c) + 1)];
    L.set(x0 + i, y, c);
  }
  // capital: abacus + echinus with a teal glyph band
  plinth(L, 2, 17, top, top + 2); for (let x = 3; x <= 16; x++) { L.set(x, top + 3, x % 3 === 0 ? TEAL[3] : S[3]); L.set(x, top + 4, S[4]); L.set(x, top + 5, S[2]); }
  L.set(4, top + 3, TEAL[5]); L.set(10, top + 3, TEAL[4]);
  // vein inlay running down one flute (glows)
  for (let y = top + 7; y < by - 6; y++) { const x = x0 + 4 + (Math.floor(y / 9) % 2); L.set(x, y, y % 7 === 0 ? VC[6] : VC[4]); L.set(x + 1, y, VC[2]); }
  if (v === 1) {
    // broken chunk out of the shaft + crack + lichen
    for (let y = 24; y < 31; y++) for (let x = 12; x < 16; x++) if (x - 12 > (y - 24) * 0.6) L.set(x, y, null);
    for (let y = 24; y < 31; y++) for (let x = 11; x < 16; x++) if (!opq(L, x + 1, y) && opq(L, x, y)) L.set(x, y, S[1]);
    let x = 7; for (let y = 34; y < 50; y++) { L.set(x, y, S[1]); if (hash2(y, 3, 501) < 0.4) x += hash2(x, y, 502) < 0.5 ? 1 : -1; }
    for (const [lx, ly] of [[5, 44], [6, 45], [5, 46], [14, 50], [13, 51]]) L.set(lx, ly, LICHEN[(lx + ly) % 3]);
  }
  outline(L, S[0], S[1]);
  groundShadow(p, cx, by, 10, 2.2);
  p.draw(L);
  if (v === 1) for (const [rx, ry] of [[1, by - 1], [18, by]]) { p.set(rx, ry, S[5]); p.set(rx + 1, ry, S[3]); }
}

// --- ancient statue (hooded guardian with crystal staff) ----------------------------------------
function statue(p) {
  const L = layer(p), by = 54;
  plinth(L, 2, 23, by - 7, by - 4, SW); plinth(L, 1, 24, by - 3, by, SW);
  for (let x = 4; x <= 21; x += 4) L.set(x, by - 5, TEAL[3]);
  // robe: widening trapezoid with folds
  for (let y = 19; y < by - 7; y++) {
    const t = (y - 19) / (by - 26), hw = 5.5 + t * 4.5, xl = Math.round(12.5 - hw), xr = Math.round(12.5 + hw);
    for (let x = xl; x <= xr; x++) {
      const u = (x - xl) / (xr - xl);
      let c = SW[u < 0.18 ? 6 : u < 0.45 ? 5 : u < 0.75 ? 4 : 3];
      if ((x - xl) % 4 === 3 && y > 24) c = SW[2];                          // folds
      if (y > by - 10 && hash2(x, y, 511) < 0.3) c = SW[3];
      L.set(x, y, c);
    }
  }
  // arms + clasped hands holding the staff
  for (let y = 23; y < 29; y++) for (let x = 8; x <= 19; x++) if (Math.abs(x - 13.5) < 6 - (y - 23) * 0.3) L.set(x, y, y === 23 ? SW[6] : x < 12 ? SW[5] : SW[4]);
  for (let x = 13; x <= 18; x++) { L.set(x, 27, SW[2]); }
  // hood + shadowed face with glowing teal eyes
  eachEllipse(12.5, 13, 5.5, 6.5, (x, y, dx, dy) => L.set(x, y, dx + dy < -0.4 ? SW[6] : dx + dy < 0.3 ? SW[5] : SW[3]));
  eachEllipse(12.5, 15, 3.2, 3.6, (x, y) => L.set(x, y, SW[1]));
  L.set(11, 15, TEAL[5]); L.set(14, 15, TEAL[5]); L.set(11, 16, TEAL[3]); L.set(14, 16, TEAL[3]);
  for (let x = 9; x <= 16; x++) L.set(x, 19, SW[2]);                       // hood shadow on shoulders
  // staff + crystal
  for (let y = 7; y < by - 7; y++) { L.set(20, y, BRONZE[4]); L.set(21, y, BRONZE[2]); }
  for (const [x, y] of [[19, 7], [22, 7], [19, 8], [22, 8]]) L.set(x, y, BRONZE[3]);
  shard(L, 20, 7, 7, 2, 0, VC);
  // weathering: lichen, crack
  for (const [x, y] of [[6, 40], [7, 41], [6, 42], [18, 38], [17, 44]]) L.set(x, y, LICHEN[(x + y) % 3]);
  let cx = 15; for (let y = 30; y < 40; y++) { L.set(cx, y, SW[1]); if (hash2(y, 9, 513) < 0.4) cx++; }
  outline(L, SW[0], SW[1]);
  groundShadow(p, 13, by, 12, 2.4);
  p.draw(L);
  twinkle(p, 20, 1, VC[5], 1, VC[6]);
}

// --- the Ancient Gate (closed: 4-frame pulse; open: sunk into the floor) -----------------------------
function gateFrame(L, by) {
  // side pillars
  for (const x0 of [2, 54]) {
    plinth(L, x0 - 1, x0 + 12, by - 4, by);
    for (let y = 12; y < by - 4; y++) for (let i = 0; i < 12; i++) { let c = cyl(i, 12, S); if (y % 11 === 0) c = S[2]; else if (y % 11 === 1) c = S[6]; L.set(x0 + i, y, c); }
    for (let y = 16; y < by - 8; y += 6) { L.set(x0 + 5, y, TEAL[3]); L.set(x0 + 6, y, TEAL[4]); L.set(x0 + 5, y + 1, TEAL[2]); }
  }
  // lintel with a raised arch and a heart keystone
  for (let y = 4; y <= 12; y++) for (let x = 0; x < 68; x++) {
    const archTop = 4 + Math.round(Math.abs(x - 33.5) * 0.12);
    if (y < archTop) continue;
    L.set(x, y, y === archTop ? S[7] : y === archTop + 1 ? S[6] : y === 12 ? S[2] : y === 11 ? S[3] : S[5]);
  }
  for (let x = 6; x < 62; x += 7) { L.set(x, 8, TEAL[3]); L.set(x + 1, 8, TEAL[2]); L.set(x, 9, S[3]); }   // frieze glyphs
  // keystone
  for (let y = 0; y <= 13; y++) for (let x = 28; x <= 39; x++) if (Math.abs(x - 33.5) < 6 - y * 0.15) L.set(x, y, y === 0 ? S[7] : x < 32 ? S[6] : x > 36 ? S[3] : S[5]);
}
function heartShape(cx, cy, s, fn) {             // heart of half-width s
  for (let y = Math.floor(cy - s); y <= Math.ceil(cy + s * 1.2); y++) for (let x = Math.floor(cx - s * 1.2); x <= Math.ceil(cx + s * 1.2); x++) {
    const dx = (x + 0.5 - cx) / s, dy = (y + 0.5 - cy) / s;
    const a = dx * dx + dy * dy - 1, inside = a * a * a - dx * dx * dy * dy * dy * 1.0 <= 0;
    const yy = -dy + 0.25;
    const h = (dx * dx + (yy * 1.2 - Math.sqrt(Math.abs(dx)) * 0.85) ** 2) <= 0.95;
    if (h) fn(x, y, dx, dy);
  }
}
function gate(p, v, f) {
  const L = layer(p), by = 72, lv = PULSE[f];
  // door slab
  for (let y = 13; y < by - 4; y++) for (let x = 14; x < 54; x++) {
    const n = field(x, y, 521, 4, 2) + (hash2(x, y, 522) - 0.5) * 0.12;
    let c = n < 0.34 ? SLAB.sh : n > 0.7 ? SLAB.hi : SLAB.base;
    if (x === 14) c = SLAB.dk; if (x === 53) c = STN.ink; if (x === 33 || x === 34) c = x === 33 ? STN.ink : SLAB.hi;   // centre seam
    L.set(x, y, c);
  }
  // carved panels: bevelled insets above and below the sigil
  for (const [y0, y1] of [[16, 26], [54, 64]]) for (const [x0, x1] of [[18, 30], [37, 49]]) {
    for (let x = x0; x <= x1; x++) { L.set(x, y0, SLAB.dk); L.set(x, y1, SLAB.li); }
    for (let y = y0; y <= y1; y++) { L.set(x0, y, SLAB.dk); L.set(x1, y, SLAB.li); }
    for (let y = y0 + 1; y < y1; y++) for (let x = x0 + 1; x < x1; x++) if (hash2(x, y, 524) < 0.08) L.set(x, y, SLAB.sh);
  }
  // radiating rune channels (teal) from the heart
  const runeC = [TEAL[2], TEAL[3], TEAL[4]][lv], runeH = [TEAL[3], TEAL[4], TEAL[5]][lv];
  for (const [dx, dy] of [[-1, -1], [1, -1], [-1, 1], [1, 1], [-1, 0], [1, 0]]) {
    for (let k = 9; k < 19; k++) { const x = Math.round(33.5 + dx * k), y = Math.round(40 + dy * k * 0.95); if (x > 15 && x < 52 && y > 14 && y < by - 5) L.set(x, y, k % 4 === 0 ? runeH : runeC); }
  }
  // heart sigil
  heartShape(33.5, 39, 6.5, (x, y, dx, dy) => L.set(x, y, dx + dy < -0.7 ? HEART[5] : dx + dy < 0 ? HEART[4] : dx + dy < 0.6 ? HEART[3] : HEART[2]));
  heartShape(33.5, 39, 3.2, (x, y) => L.set(x, y, [HEART[4], HEART[5], HEART[6]][lv]));
  gateFrame(L, by);
  // steps
  for (let y = by - 4; y <= by; y++) for (let x = 12; x < 56; x++) L.set(x, y, y === by - 4 ? S[6] : y === by - 2 ? S[5] : y === by ? S[2] : S[4]);
  outline(L, S[0], S[1]);
  groundShadow(p, 34, by, 33, 2.6);
  p.draw(L);
  // glow bleeding from the sigil
  heartShape(33.5, 39, 9, (x, y) => { if (!opq(L, x, y) || hash2(x, y, 523) < 0.6) return; p.blend(x, y, HEART[4], 0.12 + lv * 0.06); });
}
function gateOpen(p) {
  const L = layer(p), by = 72;
  // the opening: deep passage lit by veins
  for (let y = 13; y < by - 4; y++) for (let x = 14; x < 54; x++) {
    const t = (y - 13) / (by - 17);
    L.set(x, y, t < 0.3 ? '#08040e' : t < 0.6 ? '#120a1c' : '#1c1028');
  }
  for (let y = by - 18; y < by - 4; y += 3) for (let x = 18; x < 50; x++) L.set(x, y, y % 2 ? '#2e2040' : '#3a2a4e');   // descending steps
  for (let x = 16; x < 52; x++) if (hash2(x, 1, 531) < 0.4) L.set(x, by - 6 - Math.floor(hash2(x, 2, 532) * 3), VC[3]);
  for (let y = by - 22; y < by - 4; y++) { L.set(16, y, VC[2]); L.set(51, y, VC[2]); }
  // the sunk door's top edge at floor level
  for (let x = 14; x < 54; x++) { L.set(x, by - 5, SLAB.li); L.set(x, by - 4, SLAB.base); }
  heartShape(33.5, by - 5, 2.4, (x, y) => L.set(x, y, HEART[4]));
  gateFrame(L, by);
  for (let y = by - 3; y <= by; y++) for (let x = 12; x < 56; x++) L.set(x, y, y === by - 3 ? S[6] : y === by ? S[2] : S[4]);
  outline(L, S[0], S[1]);
  groundShadow(p, 34, by, 33, 2.6);
  p.draw(L);
}

// --- vein crystal (2 variants x 4 frames) -------------------------------------------------------------
const VC_LAYOUT = [
  [[8, 22, 17, 2, 1], [4, 23, 10, 2, -2], [12, 23, 11, 2, 2]],
  [[6, 22, 13, 2, -1], [10, 22, 18, 2, 1], [13, 23, 7, 1, 2], [3, 23, 6, 1, -1]],
];
function veinCrystal(p, v, f) {
  const L = layer(p), lv = PULSE[f];
  boulder(L, 8, 23, 7, 2.6, [S[0], S[1], S[2], S[4], S[5], S[6]], { seed: 541 + v, facets: 4, outlined: false, floor: 25 });
  const lay = VC_LAYOUT[v];
  for (const [x, by, h, w, lean] of lay) shard(L, x, by, h, w, lean, VC);
  if (lv === 2) L.recolor({ [VC[2]]: VC[3], [VC[4]]: VC[5] }); else if (lv === 1) L.recolor({ [VC[2]]: mix(VC[2], VC[3], 0.5) });
  outline(L, VC[0], VC[1]);
  const big = lay.reduce((a, b) => (b[2] > a[2] ? b : a));
  if (f === 2) twinkle(L, Math.round(big[0] + big[4]), big[1] - big[2] - 1, VC[5], 1, VC[6]);
  groundShadow(p, 8, 25, 7.5, 1.6);
  p.draw(L);
}

// --- heart altar (6 frames: the core bobs and pulses) -------------------------------------------------
function heartAltar(p, v, f) {
  const L = layer(p), by = 42, bob = [0, -1, -1, -2, -1, -1][f];
  plinth(L, 1, 38, by - 4, by); plinth(L, 4, 35, by - 8, by - 5);
  // altar block with carved front
  for (let y = 20; y < by - 8; y++) for (let x = 8; x <= 31; x++) L.set(x, y, y === 20 ? S[7] : y === 21 ? S[6] : x === 8 ? S[5] : x === 31 ? S[2] : y > by - 11 ? S[3] : S[4]);
  for (let x = 11; x <= 28; x++) { L.set(x, 24, S[2]); L.set(x, 31, S[2]); }
  for (const gx of [12, 17, 22, 26]) { L.set(gx, 27, TEAL[3]); L.set(gx + 1, 27, TEAL[4]); L.set(gx, 28, TEAL[2]); }
  // cradle prongs holding the core
  for (const [x0, dir] of [[11, 1], [28, -1]]) for (let k = 0; k < 6; k++) { L.set(x0 + dir * Math.floor(k / 2), 19 - k, BRONZE[k < 3 ? 3 : 4]); L.set(x0 + dir * Math.floor(k / 2) + dir, 19 - k, BRONZE[2]); }
  outline(L, S[0], S[1]);
  groundShadow(p, 20, by, 19, 2.4);
  p.draw(L);
  // floating heart core with faceted shading + halo
  const H = layer(p), cy = 9 + bob;
  heartShape(19.5, cy, 6, (x, y, dx, dy) => H.set(x, y, dx + dy < -0.8 ? HEART[6] : dx + dy < -0.2 ? HEART[5] : dx < 0 ? HEART[4] : dy > 0.3 ? HEART[2] : HEART[3]));
  for (let y = cy - 4; y < cy + 6; y++) H.setIn(19, y, HEART[5]);
  outline(H, HEART[0], HEART[1]);
  for (let y = 0; y < 20; y++) for (let x = 8; x < 32; x++) if (!opq(H, x, y) && Math.hypot(x - 19.5, (y - cy) * 1.1) < 9.5 && hash2(x, y + f, 551) < 0.22) p.blend(x, y, HEART[4], 0.35);
  p.draw(H);
  // orbiting sparks
  const a = f / 6 * Math.PI * 2;
  for (const k of [0, 2.1, 4.2]) { const sx = Math.round(19.5 + Math.cos(a + k) * 10), sy = Math.round(cy + 1 + Math.sin(a + k) * 3.5); p.set(sx, sy, k ? VC[5] : '#ffffff'); }
}

// --- rune floor decals (3 variants, 16x16) ----------------------------------------------------------------
function runeFloor(p, v) {
  const C = TEAL, cx = 7.5, cy = 7.5;
  if (v === 0) {
    for (let a = 0; a < 32; a++) { const t = a / 32 * Math.PI * 2, x = Math.round(cx + Math.cos(t) * 6.5), y = Math.round(cy + Math.sin(t) * 6.5); p.set(x, y, a % 8 === 0 ? C[5] : C[3]); }
    for (let a = 0; a < 4; a++) { const t = a / 4 * Math.PI * 2 + 0.4; for (let k = 2; k < 5; k++) p.set(Math.round(cx + Math.cos(t) * k), Math.round(cy + Math.sin(t) * k), C[2]); }
    p.set(7, 7, C[4]); p.set(8, 8, C[4]); p.set(7, 8, C[2]); p.set(8, 7, C[5]);
  } else if (v === 1) {
    for (let k = 0; k < 13; k++) { p.set(1 + k, 13 - Math.floor(k * 0.0), C[2]); }
    for (const [x, y] of [[3, 3], [3, 4], [3, 5], [4, 5], [5, 5], [8, 2], [9, 2], [10, 2], [9, 3], [9, 4], [9, 5], [8, 8], [9, 9], [10, 10], [10, 8], [8, 10], [12, 4], [13, 4], [12, 5], [12, 6], [13, 6]]) p.set(x, y, C[3]);
    for (const [x, y] of [[3, 3], [8, 2], [8, 8], [12, 4]]) p.set(x, y, C[5]);
    p.set(5, 10, VC[4]); p.set(5, 11, VC[2]);
  } else {
    p.poly([[7.5, 1], [14, 13], [1, 13]], null);
    for (const [x, y] of p.line(8, 1, 14, 13, null)) p.set(x, y, C[3]);
    for (const [x, y] of p.line(7, 1, 1, 13, null)) p.set(x, y, C[3]);
    for (let x = 1; x <= 14; x++) p.set(x, 13, C[2]);
    eachEllipse(7.5, 9, 2.2, 2.2, (x, y, dx, dy, d) => { if (d > 0.4) p.set(x, y, C[4]); });
    p.set(7, 9, VC[5]); p.set(8, 9, VC[3]); p.set(7, 1, C[5]); p.set(8, 1, C[5]);
  }
  // carved groove shadow under every glyph pixel (reads as inlay cut into the stone)
  const src = p.clone();
  for (let y = 0; y < 15; y++) for (let x = 0; x < 16; x++) if (opq(src, x, y) && !opq(src, x, y + 1)) p.set(x, y + 1, '#120a1880');
}

// --- spirit brazier (4 frames) ------------------------------------------------------------------------------
function brazier(p, v, f) {
  const L = layer(p), by = 27;
  // tripod pedestal
  for (let y = 15; y <= by; y++) { L.set(6, y, S[5]); L.set(7, y, S[3]); }
  for (const [x0, x1] of [[2, 5], [9, 12]]) for (const [x, y] of L.line(x0 < 6 ? 5 : 8, 18, x0 < 6 ? x0 : x1, by, null)) { L.set(x, y, S[4]); }
  plinth(L, 2, 11, by - 1, by);
  // bowl
  for (let y = 10; y <= 15; y++) { const hw = 6 - (y - 10) * 0.55; for (let x = Math.round(6.5 - hw); x <= Math.round(6.5 + hw); x++) L.set(x, y, y === 10 ? S[7] : x < 5 ? S[6] : x > 9 ? S[3] : y === 11 ? TEAL[3] : S[5]); }
  for (let x = 1; x <= 12; x++) L.set(x, 10, x === 1 || x === 12 ? S[4] : S[7]);
  outline(L, S[0], S[1]);
  groundShadow(p, 6.5, by, 6, 1.6);
  p.draw(L);
  // spirit flame (teal)
  const F = layer(p); flame(F, 6, 9, 9, 3.2, f, SPIRIT, 561);
  p.draw(F);
  if (f % 2) { p.set(4 + (f >> 1), 1, SPIRIT[3]); } else p.set(8 - (f >> 1), 2, SPIRIT[4]);
}

// --- broken column (2 variants) --------------------------------------------------------------------------------
function brokenColumn(p, v) {
  const L = layer(p), by = 21;
  if (v === 0) {
    plinth(L, 3, 16, by - 3, by);
    const x0 = 5, w = 10;
    for (let y = 6; y < by - 3; y++) for (let i = 0; i < w; i++) {
      const jag = 6 + Math.round(Math.abs(Math.sin(i * 1.7)) * 3 + (i > 5 ? 2 : 0)); if (y < jag) continue;
      let c = cyl(i, w, S); if (i % 3 === 2) c = S[Math.max(3, S.indexOf(c) - 1)]; if (y === jag || y === jag + 1 && i < 5) c = S[7];
      L.set(x0 + i, y, c);
    }
    for (let y = 11; y < by - 4; y++) { L.set(x0 + 5, y, VC[3]); if (y % 4 === 0) L.set(x0 + 5, y, VC[5]); }
    eachEllipse(18, by - 2.5, 3, 2.6, (x, y, dx, dy, d) => L.set(x, y, d < 0.35 ? S[5] : dx + dy < -0.2 ? S[7] : dx + dy < 0.4 ? S[6] : S[4]));   // fallen drum end
  } else {
    // toppled shaft segment lying east-west with an exposed fluted end
    for (let y = 12; y <= 19; y++) for (let x = 2; x <= 17; x++) { const u = (y - 12) / 7; L.set(x, y, u < 0.2 ? S[6] : u < 0.5 ? S[5] : u < 0.8 ? S[4] : S[3]); if ((y - 12) % 3 === 2 && x > 3) L.set(x, y, S[2]); }
    eachEllipse(18, 15.5, 2.5, 4, (x, y, dx, dy, d) => L.set(x, y, d < 0.3 ? S[4] : dx + dy < 0 ? S[6] : S[5]));
    for (let y = 12; y <= 19; y++) { const x = 6 + (y % 2); L.set(x, y, VC[3]); }
    L.set(6, 14, VC[5]);
    for (const [x, y] of [[1, 19], [20, 18], [19, 20], [9, 20]]) { L.set(x, y, S[5]); L.set(x + 1, y, S[3]); }
  }
  outline(L, S[0], S[1]);
  groundShadow(p, 11, by, 10, 1.8);
  p.draw(L);
}

// --- extras ------------------------------------------------------------------------------------------------------
function obelisk(p, v, f) {
  const L = layer(p), by = 46, lv = PULSE[f];
  plinth(L, 2, 13, by - 4, by);
  for (let y = 6; y < by - 4; y++) { const hw = 3.2 + (y - 6) * 0.05; for (let x = Math.round(7.5 - hw); x <= Math.round(7.5 + hw); x++) { const u = (x - 7.5 + hw) / (2 * hw); L.set(x, y, u < 0.2 ? S[6] : u < 0.5 ? S[5] : u < 0.8 ? S[4] : S[3]); } }
  L.poly([[4, 6], [11, 6], [7.5, 1]], S[6]); for (let y = 2; y < 6; y++) L.set(8, y, S[4]);
  const rc = [TEAL[2], TEAL[3], TEAL[4]][lv];
  for (let y = 9; y < by - 7; y += 3) { L.set(7, y, rc); L.set(8, y, TEAL[2]); if (y % 6 === 0) L.set(6, y + 1, rc); else L.set(9, y + 1, rc); }
  shard(L, 7, 4, 4, 1, 0, VC);
  outline(L, S[0], S[1]);
  groundShadow(p, 8, by, 7, 1.8);
  p.draw(L);
}
function urn(p, v) {
  const L = layer(p), by = 17;
  for (let y = 3; y <= by; y++) {
    const t = (y - 3) / (by - 3), hw = y < 5 ? 3 : 2.5 + Math.sin(t * Math.PI) * 3.6 - (t > 0.85 ? 1 : 0);
    for (let x = Math.round(6.5 - hw); x <= Math.round(6.5 + hw); x++) { const u = (x - 6.5 + hw) / (2 * hw); L.set(x, y, u < 0.2 ? SW[6] : u < 0.5 ? SW[5] : u < 0.8 ? SW[4] : SW[2]); }
  }
  for (let x = 2; x <= 11; x++) if (opq(L, x, 9)) L.set(x, 9, x % 2 ? TEAL[3] : TEAL[2]);
  for (let x = 3; x <= 10; x++) L.set(x, 3, SW[7]);
  if (v === 1) {
    for (let y = 3; y < 9; y++) for (let x = 7; x < 12; x++) if (x - 7 > (8 - y)) L.set(x, y, null);
    for (const [x, y] of [[11, by], [12, by - 1], [1, by]]) { L.set(x, y, SW[5]); }
    L.set(9, 8, '#f2cd4c'); L.set(10, 9, '#d9a12a');                    // a glint of old coin inside
  }
  outline(L, SW[0], SW[1]);
  groundShadow(p, 6.5, by, 6, 1.4);
  p.draw(L);
}
function veinTendril(p, v) {
  const paths = v ? [[[1, 12], [4, 10], [7, 10], [9, 7], [13, 5]], [[7, 10], [8, 13], [11, 14]]] : [[[2, 3], [5, 6], [6, 9], [10, 11], [14, 12]], [[6, 9], [3, 12]]];
  for (const pts of paths) for (let i = 0; i < pts.length - 1; i++) for (const [x, y] of p.line(pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1], null)) { p.set(x, y, VC[4]); p.set(x + 1, y + 1, '#3a0a2a90'); }
  for (const pts of paths) { const [x, y] = pts[pts.length - 1]; p.set(x, y, VC[6]); }
}

// --- registry: id -> [paint(p, v, f), w, h, ox, oy] -------------------------------------------------------------------
export const ART = {
  ancient_pillar: [(p, v) => pillar(p, v), 20, 66, 10, 64],
  ancient_statue: [p => statue(p), 26, 56, 13, 54],
  ancient_gate: [(p, v, f) => gate(p, v, f), 68, 74, 34, 72],
  ancient_gate_open: [p => gateOpen(p), 68, 74, 34, 72],
  vein_crystal: [(p, v, f) => veinCrystal(p, v, f), 16, 26, 8, 25],
  heart_altar: [(p, v, f) => heartAltar(p, v, f), 40, 44, 20, 42],
  rune_floor: [(p, v) => runeFloor(p, v), 16, 16, 8, 16],
  brazier: [(p, v, f) => brazier(p, v, f), 14, 28, 7, 27],
  broken_column: [(p, v) => brokenColumn(p, v), 22, 23, 11, 21],
  ancient_obelisk: [(p, v, f) => obelisk(p, v, f), 16, 48, 8, 46],
  ancient_urn: [(p, v) => urn(p, v), 14, 19, 7, 18],
  vein_tendril: [(p, v) => veinTendril(p, v), 16, 16, 8, 16],
};
registerSplit(registerBaker, 'zone:veinbelow', DEFS, ART, 3);
