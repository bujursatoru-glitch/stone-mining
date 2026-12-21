// Greenhaven nature + village decoration props (atlas group 'zone:greenhaven').
// Buildings are painted in src/art/objects/buildings.js; terrain in ../tiles/greenhaven.js.
// Every sprite is baked from the prop defs in src/data/props/greenhaven.js (variants x frames),
// anchored at the feet (bottom-centre of the placement tile).
//
// Look: warm mountain-valley village. Top-left light, coloured outlines (darkest tone of the
// material, lit side one step lighter), 4-6 tone hue-shifted shading, contact shadows baked
// under every grounded object, foliage built from shaded "puff" clusters that sway per frame.
import { registerBaker } from '../../render/atlas.js';
import { PixelCanvas } from '../pixel.js';
import { P } from '../palette.js';
import { mix } from '../color.js';
import { hash2, mulberry32 } from '../../core/rng.js';
import { GRS, stonePaint } from '../tiles/greenhaven.js';
import DEFS from '../../data/props/greenhaven.js';

const TAU = Math.PI * 2;
const SWAY = [0, 1, 0, -1];

// --- ramps (dark -> light; [0] = outline) ---------------------------------------------
const LEAF = ['#0f2420', '#1a3a2e', '#275436', '#3b7040', '#57904a', '#80b456', '#b4d878'];
const LEAF_FRUIT = ['#0e2124', '#173632', '#22503c', '#326a44', '#4c884c', '#74a858', '#a6ca70'];
const BLOSSOM = ['#4a1c34', '#7a3052', '#a84c72', '#d27896', '#eca2b8', '#f9cdd6', '#fff0ec'];
const MAPLE_RED = ['#3a0f1a', '#661a26', '#962a2c', '#be442e', '#de6c38', '#f29c4e', '#fccc78'];
const MAPLE_GOLD = ['#3a1e10', '#683812', '#9c561a', '#c67e26', '#e4a438', '#f2c858', '#fcea98'];
const PINE = ['#0a181c', '#11302c', '#1a4436', '#245a3e', '#347246', '#4c8c50', '#74aa62'];
const HYDRANGEA = ['#1c1c48', '#2e3478', '#4a56a8', '#6c80cc', '#94a8e4', '#c0d0f4', '#eef0ff'];
const BARK = ['#211512', '#38241e', '#52372a', '#6c4c38', '#88664a', '#a48262'];
const BARK_CHERRY = ['#21131a', '#382028', '#523236', '#6c4644', '#886058', '#a47c6c'];
const WD = P.wood;              // ['#24140f','#3d2217','#5c3420','#7d4a2b','#a0663a','#c4894f','#e0b073']
const STN = ['#262224', '#3a3536', '#534c4a', '#6d6560', '#888076', '#a49b8e', '#c6bdae'];
const ROPE = ['#4a3a24', '#7a6440', '#a88e5c', '#cdb484'];
const STRAW = P.thatch;         // ['#3b2a14','#5e4320','#87632e','#ae8840','#cfae5e','#ead08a']
const SHADOW = '#1a10284c', SHADOW_IN = '#1a102870';

// --- core helpers ---------------------------------------------------------------------
const opq = (p, x, y) => x >= 0 && y >= 0 && x < p.w && y < p.h && (p.data[y * p.w + x] >>> 24) === 255;
/** Coloured outline around fully opaque pixels: lit (top-left) side gets `lit`, the rest `dark`. */
function outline(p, dark, lit = dark) {
  const src = p.clone();
  for (let y = 0; y < p.h; y++) for (let x = 0; x < p.w; x++) {
    if (opq(src, x, y)) continue;
    const r = opq(src, x + 1, y), b = opq(src, x, y + 1), l = opq(src, x - 1, y), t = opq(src, x, y - 1);
    if (!(r || b || l || t)) continue;
    p.set(x, y, (r || b) && !(l || t) ? lit : dark);
  }
  return p;
}
/** Hard-edged two-step contact shadow (violet, translucent). */
function groundShadow(p, cx, cy, rx, ry) {
  for (let y = Math.floor(cy - ry); y <= Math.ceil(cy + ry); y++) for (let x = Math.floor(cx - rx); x <= Math.ceil(cx + rx); x++) {
    const d = ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2;
    if (d <= 1 && !opq(p, x, y)) p.set(x, y, d < 0.45 ? SHADOW_IN : SHADOW);
  }
}
const layer = p => new PixelCanvas(p.w, p.h);
/** Iterate pixels of a filled ellipse. */
function eachEllipse(cx, cy, rx, ry, fn) {
  for (let y = Math.floor(cy - ry - 1); y <= Math.ceil(cy + ry + 1); y++) for (let x = Math.floor(cx - rx - 1); x <= Math.ceil(cx + rx + 1); x++) {
    const dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry; const d = dx * dx + dy * dy;
    if (d <= 1) fn(x, y, dx, dy, d);
  }
}

// --- foliage: shaded puff clusters ----------------------------------------------------
// Light from top-left, slightly toward the viewer. Each puff is a bumpy disc shaded as a
// sphere; a dark crescent on its lower-right separates it from the puff below.
const LX = -0.52, LY = -0.7, LZ = 0.5;
function paintPuffs(p, puffs, R, { top = 0, bottom = p.h, bump = 0.12, flecks = 0.06, seed = 1 } = {}) {
  for (const c of puffs) {
    const r = c.r, s = c.s ?? (c.x * 7.3 + c.y * 3.1);
    for (let y = Math.floor(c.y - r - 2); y <= Math.ceil(c.y + r + 2); y++) for (let x = Math.floor(c.x - r - 2); x <= Math.ceil(c.x + r + 2); x++) {
      const dx = (x + 0.5 - c.x) / r, dy = (y + 0.5 - c.y) / r, d = Math.hypot(dx, dy), a = Math.atan2(dy, dx);
      const er = 1 + bump * (Math.sin(a * 6 + s) * 0.6 + Math.sin(a * 11 + s * 1.7) * 0.4);
      if (d > er) continue;
      const q = d / er, nz = Math.sqrt(Math.max(0, 1 - q * q));
      const L = (dx / er) * LX + (dy / er) * LY + nz * LZ - ((y - top) / (bottom - top) - 0.35) * 0.5 + (c.lift || 0) + (hash2(x, y, seed) - 0.5) * flecks * 2;
      let i = q > 0.76 && dx + dy > 0.28 ? 1 : L < -0.1 ? 2 : L < 0.24 ? 3 : L < 0.56 ? 4 : 5;
      if (i >= 3 && hash2(x, y, seed + 2) < 0.06) i--;                       // tiny leaf gaps
      if (i === 5 && q > 0.58 && dx + dy < -0.75 && hash2(x, y, seed + 1) < 0.5) i = 6;   // sun-catching rim
      p.set(x, y, R[i]);
    }
  }
}
/** Procedural canopy: body ring + core + lit surface clumps; seeded so variants differ.
 *  The bottom-centre is left open so the trunk fork and dark interior show through. */
function canopyPuffs(seed, cx, cy, rx, ry, { nb = 7, ns = 12, nl = 4, rs = [2.5, 5], gap = true } = {}) {
  const rnd = mulberry32(seed), out = [];
  for (let i = 0; i < nb; i++) {
    const a = (i / nb) * TAU + rnd() * 0.7 - 0.3;
    if (gap && Math.abs(((a % TAU) + TAU) % TAU - Math.PI / 2) < 0.42) continue;
    out.push({ x: cx + Math.cos(a) * rx * 0.48, y: cy + Math.sin(a) * ry * 0.46, r: (rx + ry) * 0.5 * (0.46 + rnd() * 0.12), lift: -0.04 });
  }
  out.push({ x: cx - 1, y: cy - ry * 0.2, r: Math.min(rx, ry) * 0.64 });
  const surf = [];
  for (let i = 0; i < ns; i++) {
    const a = -Math.PI * (0.02 + rnd() * 0.96) - 0.25 * rnd(), k = 0.5 + rnd() * 0.42;
    surf.push({ x: cx + Math.cos(a) * rx * k, y: cy + Math.sin(a) * ry * k, r: rs[0] + rnd() * (rs[1] - rs[0]), lift: 0.12 });
  }
  for (let i = 0; i < nl; i++) {       // a few clumps on the shaded lower rim (left/right of the fork)
    const side = i % 2 ? 1 : -1, a = Math.PI / 2 - side * (0.6 + rnd() * 0.75), k = 0.7 + rnd() * 0.2;
    surf.push({ x: cx + Math.cos(a) * rx * k, y: cy + Math.sin(a) * ry * k, r: rs[0] + rnd() * (rs[1] - rs[0]) * 0.8, lift: -0.06 });
  }
  surf.sort((a, b) => a.y - b.y);
  return out.concat(surf);
}
/** Offset puffs for sway frame f: top of the canopy moves 1px, the base stays put. */
const swayPuffs = (puffs, f, cy, ry, amp = 1) => puffs.map(c => ({ ...c, x: c.x + Math.round(SWAY[f] * amp * Math.max(0, Math.min(1, (cy + ry * 0.35 - c.y) / (ry * 1.1)))) }));

// --- trunks -----------------------------------------------------------------------
function trunk(p, cx, y0, y1, w, B, { flare = 3, lean = 0, seed = 3, roots = true } = {}) {
  y0 = Math.round(y0);
  for (let y = y0; y <= y1; y++) {
    const t = (y - y0) / Math.max(1, y1 - y0), fl = Math.max(0, y - (y1 - flare));
    const hw = w / 2 + fl * fl * 0.45, xc = cx + lean * (1 - t) * (1 - t);
    const xl = Math.round(xc - hw), xr = Math.round(xc + hw) - 1;
    for (let x = xl; x <= xr; x++) {
      const u = (x - xl + 0.5) / (xr - xl + 1);
      let i = u < 0.24 ? 4 : u < 0.5 ? 3 : u < 0.8 ? 2 : 1;
      if (i > 1 && hash2(x, y >> 1, seed) < 0.16) i--;                      // bark furrows
      if (y - y0 < 4) i = Math.max(1, i - 1);                                // canopy shade
      p.set(x, y, B[i]);
    }
  }
  if (roots) {                                                       // splayed roots
    const hw = w / 2 + flare * flare * 0.45, l = Math.round(cx - hw), r = Math.round(cx + hw) - 1;
    p.set(l - 1, y1, B[3]); p.set(l - 2, y1, B[2]); p.set(l - 1, y1 - 1, B[4]);
    p.set(r + 1, y1, B[1]); p.set(r + 2, y1, B[1]); p.set(r + 1, y1 - 1, B[2]);
    p.set(Math.round(cx), y1, B[1]); p.set(Math.round(cx) - 1, y1 - 1, B[2]);
  }
}
function branch(p, x0, y0, x1, y1, B) {
  for (const [x, y] of p.line(x0, y0, x1, y1, null)) { p.set(x, y, B[3]); p.set(x + 1, y, B[2]); p.set(x, y + 1, B[1]); }
}

// --- tree assembly -----------------------------------------------------------------
// layers: contact shadow -> dark canopy interior -> trunk + fork -> front clumps (open at the
// bottom-centre so the fork reads) -> per-tree decoration (blossoms, fruit, petals)
function tree(p, f, o) {
  const { cx, base, cy, rx, ry, R, B, seed } = o;
  groundShadow(p, cx + 3, base - 1, rx * 0.8, 4.4);
  const back = layer(p);
  eachEllipse(cx, cy + ry * 0.28, rx * 0.62, ry * 0.5, (x, y) => back.set(x, y, hash2(x, y, seed + 9) < 0.12 ? R[2] : R[1]));
  outline(back, R[0]); p.draw(back);
  const tl = layer(p), fork = cy + ry * 0.3, lean = o.lean ?? 0;
  trunk(tl, cx, fork, base - 1, o.tw ?? 5, B, { seed, lean });
  branch(tl, cx + lean - 1, fork + 3, cx - rx * 0.32, cy + 1, B); branch(tl, cx + lean + 1, fork + 2, cx + rx * 0.3, cy, B);
  branch(tl, cx + lean, fork + 1, cx + 1, cy - ry * 0.2, B);
  outline(tl, B[0], B[1]); p.draw(tl);
  const cl = layer(p);
  const puffs = swayPuffs(o.puffs || canopyPuffs(seed, cx, cy, rx, ry, o.opts), f, cy, ry, o.amp ?? 1);
  paintPuffs(cl, puffs, R, { top: cy - ry, bottom: cy + ry, seed, flecks: o.flecks ?? 0.06 });
  if (o.decorate) o.decorate(cl, f, puffs);
  outline(cl, R[0], R[1]);
  p.draw(cl);
  if (o.after) o.after(p, f);
}
const TREE_W = 52, TREE_H = 70, TREE_OX = 26, TREE_OY = 66;

function oak(p, v, f) {
  tree(p, f, v === 0
    ? { cx: 26, base: 66, cy: 33, rx: 21, ry: 18, R: LEAF, B: BARK, seed: 11, tw: 6, opts: { nb: 9, ns: 15 } }
    : { cx: 26, base: 66, cy: 31, rx: 18, ry: 20, R: LEAF, B: BARK, seed: 23, tw: 6, lean: 1, opts: { nb: 8, ns: 14, rs: [2.5, 4.5] } });
}
function cherry(p, v, f) {
  const o = v === 0
    ? { cx: 26, base: 66, cy: 35, rx: 22, ry: 16, R: BLOSSOM, B: BARK_CHERRY, seed: 31, tw: 5, lean: -3, opts: { nb: 9, ns: 16, rs: [2.5, 4.5] } }
    : { cx: 26, base: 66, cy: 34, rx: 19, ry: 17, R: BLOSSOM, B: BARK_CHERRY, seed: 37, tw: 5, lean: 3, opts: { nb: 8, ns: 15, rs: [2.5, 4.5] } };
  o.flecks = 0.1;
  o.decorate = (cl) => {                     // a few fresh green leaves peeking through
    for (let i = 0; i < 6; i++) {
      const x = Math.round(o.cx - o.rx * 0.7 + hash2(i, v, 41) * o.rx * 1.4), y = Math.round(o.cy + hash2(v, i, 42) * o.ry * 0.7);
      if (opq(cl, x, y) && opq(cl, x + 1, y)) { cl.set(x, y, LEAF[3]); cl.set(x + 1, y, LEAF[2]); }
    }
  };
  o.after = (p2, fr) => {
    // fallen petals on the ground (inside the shadow) + petals drifting down (per frame)
    for (let i = 0; i < 14; i++) {
      const x = Math.round(o.cx - 16 + hash2(i, v, 43) * 34), y = Math.round(o.base - 4 + hash2(v, i, 44) * 6);
      if (!opq(p2, x, y)) p2.set(x, y, i % 3 ? BLOSSOM[4] : BLOSSOM[5]);
    }
    for (let k = 0; k < 4; k++) {
      const st = (fr + k) % 4, x0 = o.cx - 14 + k * 9 + Math.round(hash2(k, v, 45) * 3);
      const x = x0 - st, y = o.cy + o.ry - 4 + st * 4 + (k % 2) * 3;
      if (y < o.base - 6 && !opq(p2, x, y)) { p2.set(x, y, BLOSSOM[5]); if (st % 2 === 0) p2.set(x + 1, y, BLOSSOM[4]); }
    }
  };
  tree(p, f, o);
}
function maple(p, v, f) {
  const R = v === 0 ? MAPLE_RED : MAPLE_GOLD;
  tree(p, f, v === 0
    ? { cx: 26, base: 66, cy: 34, rx: 20, ry: 16, R, B: BARK, seed: 51, tw: 5, lean: 2, flecks: 0.12, opts: { nb: 8, ns: 17, rs: [2, 4] } }
    : { cx: 26, base: 66, cy: 33, rx: 18, ry: 17, R, B: BARK, seed: 57, tw: 5, lean: -2, flecks: 0.12, opts: { nb: 8, ns: 16, rs: [2, 4] },
      after: (p2) => { for (let i = 0; i < 8; i++) { const x = Math.round(10 + hash2(i, 5, 58) * 32), y = Math.round(61 + hash2(5, i, 59) * 5); if (!opq(p2, x, y)) p2.set(x, y, i % 2 ? R[4] : R[3]); } } });
}
function fruitTree(p, v, f) {
  const fruits = [[-6, -4], [5, -6], [-1, 2], [8, 1], [-9, 3], [2, -9], [-4, -10], [10, -3]];
  tree(p, f, { cx: 18, base: 46, cy: 23, rx: 14, ry: 12, R: LEAF_FRUIT, B: BARK, seed: 61, tw: 4, lean: 1, opts: { nb: 7, ns: 11, rs: [2, 3.5] },
    decorate: (cl, fr) => {
      const sx = 0;
      for (const [dx, dy] of fruits) {                      // persimmons: orange with a lit cheek
        const x = 18 + dx + (dy < -2 ? Math.round(SWAY[fr] * 1) : 0) + sx, y = 22 + dy;
        cl.set(x, y, P.autumn[3]); cl.set(x + 1, y, P.autumn[2]); cl.set(x, y + 1, P.autumn[2]); cl.set(x + 1, y + 1, P.autumn[1]);
        cl.set(x, y - 1, P.autumn[4]); cl.set(x - 1, y, P.autumn[4]); cl.set(x - 1, y - 1, P.autumn[5]); cl.set(x + 1, y - 2, LEAF_FRUIT[2]);
      }
    },
    after: (p2) => { p2.set(9, 43, P.autumn[3]); p2.set(10, 43, P.autumn[2]); p2.set(9, 42, P.autumn[4]); } });
}
function pine(p, v) {
  const cx = 16, base = 66, tiers = v ? 6 : 5, topY = v ? 4 : 8, th = v ? 12 : 13, w = v ? 26 : 30;
  groundShadow(p, cx + 3, base - 1, 11, 3.6);
  const tl = layer(p); trunk(tl, cx, base - 10, base - 1, 4, BARK, { seed: 71, flare: 2 }); outline(tl, BARK[0], BARK[1]); p.draw(tl);
  const cl = layer(p), step = (base - 12 - topY - th) / (tiers - 1);
  for (let t = tiers - 1; t >= 0; t--) {
    const ty = Math.round(topY + t * step), hw = (w / 2) * (0.32 + 0.68 * (t + 1) / tiers), bot = ty + th;
    for (let y = ty; y <= bot + 1; y++) for (let x = Math.floor(cx - hw - 1); x <= Math.ceil(cx + hw + 1); x++) {
      const dx = x + 0.5 - cx, ady = Math.abs(dx);
      const edge = bot - (Math.abs(((x % 4) + 4) % 4 - 1.5) > 1 ? 0 : 1) - (ady > hw * 0.8 ? 1 : 0);
      if (y < ty + ady * (th / hw) * 0.95 || y > edge || ady > hw) continue;
      const u = dx / hw, vy = (y - ty) / th;
      let L = -u * 0.55 - vy * 0.35 + 0.25 + (hash2(x, y, 72 + t) - 0.5) * 0.3;
      let i = y >= edge - 1 ? 1 : L < -0.2 ? 2 : L < 0.12 ? 3 : L < 0.38 ? 4 : 5;
      if (i >= 4 && (x + y * 2) % 5 === 0) i = 3;                     // needle strokes
      if (i === 5 && u < -0.5 && hash2(x, y, 73) < 0.4) i = 6;
      cl.set(x, y, PINE[i]);
    }
  }
  outline(cl, PINE[0], PINE[1]); p.draw(cl);
  p.set(cx, topY - 1, PINE[5]);
}
function bamboo(p, v, f) {
  const cx = 12, base = 46;
  groundShadow(p, cx + 2, base - 1, 9, 3);
  const culms = v ? [[-5, 34, 2], [-1, 40, 3], [3, 36, 2], [6, 28, 2]] : [[-4, 38, 3], [0, 42, 2], [4, 33, 3]];
  const cl = layer(p), lv = layer(p), C = ['#1e3a24', '#2e5430', '#46723c', '#62904a', '#86b05a', '#b0d07a'];
  culms.forEach(([dx, h, w], k) => {
    for (let y = base - 1; y > base - h; y--) {
      const t = (base - y) / h, sx = Math.round(SWAY[(f + k) % 4] * t * t * 1.4);
      for (let i = 0; i < w; i++) cl.set(cx + dx + sx + i, y, i === 0 ? C[4] : i === w - 1 ? C[2] : C[3]);
      if ((base - y + k * 3) % 7 === 0) for (let i = 0; i < w; i++) cl.set(cx + dx + sx + i, y, C[5]);   // nodes
      if ((base - y + k * 3) % 7 === 1) for (let i = 0; i < w; i++) cl.set(cx + dx + sx + i, y, C[2]);
    }
    // leaf sprays near the top: slender leaves fanning out
    const tx = cx + dx + Math.round(SWAY[(f + k) % 4] * 1.4), ty = base - h;
    for (let j = 0; j < 5; j++) {
      const side = j % 2 ? 1 : -1, len = 4 + (j % 3), y0 = ty + 2 + j * 3;
      for (let s = 0; s < len; s++) {
        const x = tx + side * (1 + s), y = y0 + Math.floor(s / 2) - (s < 2 ? 1 : 0);
        lv.set(x, y, s === 0 ? LEAF[3] : s < len - 1 ? LEAF[4 + (side < 0 ? 1 : 0)] : LEAF[3]);
        if (s > 0 && s < len - 1) lv.set(x, y + 1, LEAF[2]);
      }
    }
  });
  outline(cl, C[0], C[1]); p.draw(cl); outline(lv, LEAF[0], LEAF[1]); p.draw(lv);
}

// --- shrubs -----------------------------------------------------------------------
function shrub(p, seed, cx, cy, rx, ry, R, f = 0, opts = {}) {
  groundShadow(p, cx + 2, cy + ry - 0.5, rx + 1, 3);
  const cl = layer(p);
  paintPuffs(cl, swayPuffs(canopyPuffs(seed, cx, cy, rx, ry, { nb: 6, ns: 7, nl: 2, rs: [2, 3.5], ...opts }), f, cy, ry, 0), R, { top: cy - ry, bottom: cy + ry, seed });
  return cl;
}
function bush(p, v) {
  if (v === 0) { const cl = shrub(p, 81, 11, 10, 9, 6.5, LEAF); outline(cl, LEAF[0], LEAF[1]); p.draw(cl); return; }
  if (v === 1) {                                  // blue-violet hydrangea mounds
    const cl = shrub(p, 83, 11, 10, 9, 6.5, LEAF);
    const heads = [[6, 7], [12, 5], [16, 9], [9, 11], [14, 12]];
    for (const [x, y] of heads) eachEllipse(x, y, 2.2, 2, (px, py, dx, dy) => cl.set(px, py, HYDRANGEA[dx + dy < -0.6 ? 5 : dx + dy > 0.7 ? 2 : (px + py) % 2 ? 4 : 3]));
    for (const [x, y] of heads) cl.set(x - 1, y - 1, HYDRANGEA[6]);
    outline(cl, LEAF[0], LEAF[1]); p.draw(cl); return;
  }
  const cl = shrub(p, 85, 11, 11, 8, 5.5, LEAF_FRUIT, 0, { ns: 9 });   // low boxwood with tiny white blooms
  for (let i = 0; i < 6; i++) { const x = 5 + Math.round(hash2(i, 2, 86) * 12), y = 7 + Math.round(hash2(2, i, 87) * 6); if (opq(cl, x, y)) cl.set(x, y, '#f4f0e4'); }
  outline(cl, LEAF_FRUIT[0], LEAF_FRUIT[1]); p.draw(cl);
}
function berryBush(p, picked) {
  const cl = shrub(p, 89, 11, 10, 9, 6.5, LEAF);
  if (!picked) for (const [x, y] of [[6, 8], [10, 6], [14, 9], [8, 12], [13, 13], [17, 11], [11, 10]]) {
    cl.set(x, y, P.red[3]); cl.set(x + 1, y, P.red[2]); cl.set(x, y + 1, P.red[2]); cl.set(x + 1, y + 1, P.red[1]); cl.set(x, y, P.red[5]);
  } else for (const [x, y] of [[9, 7], [14, 11]]) cl.set(x, y, LEAF[2]);
  outline(cl, LEAF[0], LEAF[1]); p.draw(cl);
}

// --- grasses & flowers ---------------------------------------------------------------
function tallGrass(p, v, f) {
  const n = [8, 10, 7][v], cx = 8, base = 15;
  p.set(cx - 3, base, GRS.ink); for (let x = cx - 4; x <= cx + 4; x++) p.set(x, base, '#1c332880');
  for (let i = 0; i < n; i++) {
    const r = hash2(i, v, 91), x0 = cx - 4 + Math.round((i / (n - 1)) * 8 + (r - 0.5) * 2), h = 6 + Math.round(hash2(v, i, 92) * (v === 1 ? 8 : 6));
    const lean = (x0 - cx) * 0.35 + (r - 0.5) * 1.5;
    for (let k = 0; k < h; k++) {
      const t = k / h, x = Math.round(x0 + lean * t * t + SWAY[(f + (i & 1)) % 4] * t * t * 1.6), y = base - 1 - k;
      p.set(x, y, k < 2 ? GRS.dk : t > 0.8 ? (i % 3 === 0 ? GRS.tip : GRS.li) : i % 2 ? GRS.base : GRS.hi);
      if (k < h - 2 && i % 3 === 1) p.set(x + 1, y, GRS.sh);
    }
  }
  if (v === 2) { const x = cx + Math.round(SWAY[f] * 1.2); p.set(x, 4, P.yellow[4]); p.set(x + 1, 4, P.yellow[3]); p.set(x, 3, P.yellow[5]); }
}
const FLOWERS = [
  { pet: ['#fff6e8', '#e4d8d0', '#b8a8b0'], mid: P.yellow[4] },          // daisies
  { pet: [P.yellow[5], P.yellow[4], P.yellow[2]], mid: P.autumn[3] },     // buttercups
  { pet: [BLOSSOM[5], BLOSSOM[4], BLOSSOM[2]], mid: P.yellow[4] },        // cosmos
  { pet: [HYDRANGEA[5], HYDRANGEA[4], HYDRANGEA[2]], mid: '#fff6e8' },    // bellflowers
];
function bloom(p, x, y, c, big = true) {
  p.set(x, y - 1, c.pet[0]); p.set(x - 1, y, c.pet[0]); p.set(x + 1, y, c.pet[1]); p.set(x, y + 1, c.pet[2]); p.set(x, y, c.mid);
  if (big) { p.set(x - 1, y - 1, c.pet[1]); p.set(x + 1, y + 1, c.pet[2]); }
}
function leafDots(p, x, y) { p.set(x, y, GRS.hi); p.set(x + 1, y, GRS.base); p.set(x, y + 1, GRS.sh); p.set(x + 1, y + 1, GRS.dk); }
function flowers(p, v) {
  const c = FLOWERS[v], pts = [[4, 6], [10, 4], [7, 10], [12, 11], [3, 13], [13, 7]];
  for (const [x, y] of pts) { leafDots(p, x - 1, y + 1); leafDots(p, x + 1, y + 2); }
  pts.forEach(([x, y], i) => { if (i < 5) bloom(p, x, y, i === 4 && v === 3 ? FLOWERS[0] : c, i % 2 === 0); });
}
function wildflowers(p, v, f) {
  const base = 19, cols = [[0, 2], [1, 3], [2, 0]][v];
  p.set(7, base, '#1c332870'); p.set(8, base, '#1c332870'); p.set(9, base, '#1c332870');
  for (let i = 0; i < 6; i++) {
    const x0 = 3 + i * 2 + Math.round(hash2(i, v, 95)), h = 6 + Math.round(hash2(v, i, 96) * 8);
    let x = x0, y = base;
    for (let k = 0; k < h; k++) { const t = k / h; x = Math.round(x0 + (x0 - 8) * 0.3 * t + SWAY[(f + i) % 4] * t * t); y = base - 1 - k; p.set(x, y, k < 2 ? GRS.dk : GRS.sh); if (k === 3 && i % 2) { p.set(x - 1, y, GRS.base); p.set(x + 1, y - 1, GRS.hi); } }
    bloom(p, x, y - 1, FLOWERS[cols[i % 2]], i % 3 !== 1);
  }
}
function fern(p, v) {
  groundShadow(p, 9, 12.5, 6, 2);
  const fronds = v ? [[-6, -3], [-4, -6], [0, -7], [4, -6], [6, -3], [-2, -2], [3, -2]] : [[-5, -2], [-3, -6], [1, -7], [4, -4], [6, -1]];
  const L = layer(p);
  for (const [ex, ey] of fronds) {
    const pts = L.line(8, 13, 8 + ex, 13 + ey, null);
    pts.forEach(([x, y], k) => { L.set(x, y, k < 2 ? LEAF[2] : LEAF[3]); if (k > 0 && k % 2 === 0) { L.set(x - Math.sign(ex || 1), y - 1, LEAF[5]); L.set(x + Math.sign(ex || 1) * 0, y + 1, LEAF[2]); } if (k === pts.length - 1) L.set(x, y, LEAF[5]); });
  }
  outline(L, LEAF[0], LEAF[1]); p.draw(L);
}
function mushrooms(p, v) {
  const caps = v ? [[4, 8, P.autumn[3]], [8, 9, P.autumn[2]]] : [[5, 8, P.red[3]], [9, 9, P.red[2]], [7, 10, P.red[3]]];
  groundShadow(p, 7, 9.5, 4.5, 1.6);
  const L = layer(p);
  for (const [x, y, c] of caps) {
    L.set(x, y, '#efe2cc'); L.set(x, y - 1, '#d8c8b0');
    L.set(x - 1, y - 2, c); L.set(x, y - 2, c); L.set(x + 1, y - 2, mix(c, '#000000', 0.25)); L.set(x, y - 3, mix(c, '#ffffff', 0.25)); L.set(x - 1, y - 3, c);
    L.set(x, y - 2, '#fff4e4');
  }
  outline(L, '#2a1418', '#4a2a2a'); p.draw(L);
}
function petals(p, v) {
  for (let i = 0; i < 16; i++) {
    const x = 1 + Math.round(hash2(i, v, 101) * 13), y = 1 + Math.round(hash2(v, i, 102) * 13);
    p.set(x, y, i % 4 === 0 ? BLOSSOM[5] : BLOSSOM[4]); if (i % 3 === 0) p.set(x + 1, y, BLOSSOM[3]);
  }
}
const LEAVES = [[[0, 0, 4], [1, 0, 5], [0, 1, 3], [1, 1, 3], [2, 2, 1]], [[1, 0, 5], [0, 1, 4], [1, 1, 3], [2, 1, 3], [1, 2, 1]], [[0, 0, 4], [1, 0, 4], [1, 1, 2], [2, 1, 3]], [[0, 1, 5], [1, 0, 4], [1, 1, 3], [2, 0, 2]]];
function leafLitter(p, v) {
  for (let i = 0; i < 9; i++) {
    const R = (i + v) % 4 === 0 ? (v ? MAPLE_RED : MAPLE_GOLD) : v ? MAPLE_GOLD : MAPLE_RED;
    const x = 1 + Math.floor(hash2(i, v, 103) * 12), y = 1 + Math.floor(hash2(v, i, 104) * 12), sh = LEAVES[(i + v * 2) % 4];
    for (const [dx, dy] of sh) if (!opq(p, x + dx, y + dy + 1)) p.set(x + dx, y + dy + 1, '#1a102838');
    for (const [dx, dy, c] of sh) p.set(x + dx, y + dy, R[c]);
  }
}

// --- stones & wood ---------------------------------------------------------------------
function flatStone(p, cx, cy, rx, ry) {
  eachEllipse(cx, cy + 1, rx, ry, (x, y) => p.set(x, y, '#160c1c50'));
  eachEllipse(cx, cy, rx, ry, (x, y, dx, dy, d) => {
    const L = -dx * 0.5 - dy * 0.8 + (hash2(x, y, 111) - 0.5) * 0.4;
    p.set(x, y, d > 0.72 && dy > 0.2 ? STN[2] : L > 0.55 ? STN[6] : L > 0.05 ? STN[5] : STN[4]);
  });
  const o = layer(p); eachEllipse(cx, cy, rx, ry, (x, y) => o.set(x, y, '#ffffff'));
  for (let y = 0; y < p.h; y++) for (let x = 0; x < p.w; x++) if (!opq(o, x, y) && (opq(o, x + 1, y) || opq(o, x - 1, y) || opq(o, x, y + 1) || opq(o, x, y - 1))) p.set(x, y, y > cy ? STN[1] : STN[2]);
  p.set(Math.round(cx + rx * 0.3), Math.round(cy - ry * 0.2), GRS.sh);
}
function steppingStone(p, v) {
  if (v === 0) flatStone(p, 8, 8, 5, 3.5);
  else if (v === 1) { flatStone(p, 5, 6, 3.5, 2.5); flatStone(p, 11, 11, 4, 2.8); }
  else { flatStone(p, 4, 5, 2.6, 2); flatStone(p, 11, 6, 3, 2); flatStone(p, 7, 12, 3.2, 2.2); }
}
function mossyRock(p, v) {
  const cx = 9, base = 15, rx = v ? 8 : 6.5, ry = v ? 6 : 5.5, cy = base - ry - 1;
  groundShadow(p, cx + 2, base - 1, rx + 1.5, 2.6);
  const L = layer(p);
  eachEllipse(cx, cy, rx, ry, (x, y, dx, dy, d) => {
    if (dy > 0.75 && Math.abs(dx) > 0.7) return;
    const n = Math.sqrt(Math.max(0, 1 - d)), Lt = -dx * 0.55 - dy * 0.7 + n * 0.45 + (hash2(x, y, 113) - 0.5) * 0.25;
    L.set(x, y, Lt < -0.25 ? STN[2] : Lt < 0.15 ? STN[3] : Lt < 0.5 ? STN[4] : STN[5]);
  });
  // facet crack + moss cap on the lit top
  const fx = cx + (v ? 2 : 1); for (let y = cy - 1; y < cy + 3; y++) if (opq(L, fx, y)) L.set(fx, y, STN[2]);
  eachEllipse(cx - 1, cy - ry * 0.55, rx * 0.72, ry * 0.42, (x, y, dx, dy) => { if (opq(L, x, y) && hash2(x, y, 115) < 0.9) L.set(x, y, dx + dy < -0.5 ? LEAF[5] : dy > 0.3 ? LEAF[3] : LEAF[4]); });
  for (let x = Math.floor(cx - rx); x < cx + rx; x++) { const y = Math.round(cy - ry * 0.15 + hash2(x, 0, 117) * 2); if (opq(L, x, y) && hash2(x, 1, 118) < 0.5) L.set(x, y, LEAF[3]); }
  L.set(cx - 3, cy - 3, '#f4f0d8');
  outline(L, STN[0], STN[1]); p.draw(L);
}
function stump(p) {
  groundShadow(p, 11, 14, 8, 2.6);
  const L = layer(p), cx = 9.5;
  for (let y = 7; y <= 14; y++) { const hw = 5 + (y > 12 ? y - 12 : 0); for (let x = Math.round(cx - hw); x < Math.round(cx + hw); x++) { const u = (x - cx + hw) / (2 * hw); L.set(x, y, u < 0.25 ? BARK[4] : u < 0.55 ? BARK[3] : u < 0.8 ? BARK[2] : BARK[1]); if (hash2(x, y >> 1, 121) < 0.2) L.set(x, y, BARK[2]); } }
  L.set(3, 14, BARK[3]); L.set(15, 14, BARK[1]); L.set(16, 14, BARK[1]);
  eachEllipse(cx, 6.5, 5, 2.6, (x, y, dx, dy, d) => {             // sawn face with growth rings
    const r = Math.sqrt(d); L.set(x, y, r > 0.82 ? WD[4] : Math.round(r * 5) % 2 ? WD[5] : WD[6]);
  });
  L.set(Math.round(cx), 6, WD[4]); L.set(Math.round(cx) + 1, 7, WD[3]);
  L.set(14, 9, '#efe2cc'); L.set(14, 8, P.autumn[3]); L.set(15, 8, P.autumn[2]); L.set(13, 8, P.autumn[4]);   // little fungus
  outline(L, BARK[0], BARK[1]); p.draw(L);
}
function log(p) {
  groundShadow(p, 17, 13, 14, 2.6);
  const L = layer(p), x0 = 4, x1 = 28, cy = 8, ry = 4.5;
  for (let x = x0; x <= x1; x++) for (let y = Math.round(cy - ry); y <= Math.round(cy + ry); y++) {
    const t = (y - (cy - ry)) / (2 * ry);
    let i = t < 0.2 ? 4 : t < 0.45 ? 3 : t < 0.8 ? 2 : 1;
    if (hash2(x >> 1, y, 123) < 0.18) i = Math.max(1, i - 1);
    L.set(x, y, BARK[i]);
  }
  eachEllipse(x0, cy, 2.4, ry, (x, y, dx, dy, d) => L.set(x, y, Math.sqrt(d) > 0.75 ? WD[3] : Math.round(Math.sqrt(d) * 4) % 2 ? WD[5] : WD[4]));   // cut end
  for (let x = 12; x < 22; x++) if (hash2(x, 1, 125) < 0.8) { L.set(x, 4, LEAF[4]); if (hash2(x, 2, 126) < 0.6) L.set(x, 5, LEAF[3]); }   // moss
  L.set(15, 3, LEAF[5]); L.set(18, 3, LEAF[5]);
  for (let x = 22; x < 26; x++) { L.set(x, 11, '#d8c09a'); L.set(x, 12, '#a88a64'); }   // shelf fungus
  L.set(25, 3, BARK[3]); L.set(26, 2, BARK[4]); L.set(27, 2, LEAF[4]);   // twig
  outline(L, BARK[0], BARK[1]); p.draw(L);
}
function woodpile(p) {
  groundShadow(p, 14, 17, 12, 2.6);
  const L = layer(p);
  const ends = [[5, 14], [10, 14], [15, 14], [20, 14], [7.5, 9.5], [12.5, 9.5], [17.5, 9.5], [10, 5], [15, 5]];
  for (const [x, y] of ends) {
    eachEllipse(x, y, 2.6, 2.4, (px, py, dx, dy, d) => L.set(px, py, Math.sqrt(d) > 0.72 ? (dx + dy > 0 ? BARK[1] : BARK[3]) : Math.round(Math.sqrt(d) * 3) % 2 ? WD[5] : WD[6]));
    L.set(Math.round(x), Math.round(y), WD[4]);
  }
  L.rect(23, 6, 2, 11, WD[2]); L.set(23, 6, WD[4]);   // post to hold the stack
  outline(L, BARK[0], BARK[1]); p.draw(L);
}

// --- water's edge -------------------------------------------------------------------
function pad(p, cx, cy, r, notch) {
  eachEllipse(cx, cy, r, r * 0.8, (x, y, dx, dy, d) => {
    const a = Math.atan2(dy, dx); if (Math.abs(((a - notch + Math.PI * 3) % TAU) - Math.PI) < 0.35 && d > 0.05) return;
    p.set(x, y, d > 0.65 && dx + dy > 0.3 ? LEAF[2] : -dx - dy > 0.6 ? LEAF[5] : d < 0.25 ? LEAF[3] : LEAF[4]);
  });
}
function lilyPad(p, v) {
  const L = layer(p);
  if (v === 0) { pad(L, 6, 7, 4, 0.6); pad(L, 11.5, 12, 3, 2.4); }
  else {
    pad(L, 8, 9, 5, -0.8); pad(L, 3.5, 13.5, 2.4, 1);
    L.set(8, 7, BLOSSOM[5]); L.set(7, 8, BLOSSOM[4]); L.set(9, 8, BLOSSOM[4]); L.set(8, 8, P.yellow[4]); L.set(7, 7, BLOSSOM[6]); L.set(9, 7, BLOSSOM[5]); L.set(8, 6, BLOSSOM[6]); L.set(8, 9, BLOSSOM[3]);
  }
  outline(L, LEAF[1], LEAF[2]);
  // soft ripple ring on the water around the pads
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) if (!opq(L, x, y) && (opq(L, x - 2, y) || opq(L, x, y - 2) || opq(L, x + 2, y)) && !opq(L, x - 1, y) && !opq(L, x, y - 1) && !opq(L, x + 1, y) && hash2(x, y, 131) < 0.5) p.set(x, y, '#c4ece05a');
  p.draw(L);
}
function cattail(p, v, f) {
  const base = 23, cx = 7, R = ['#16302a', '#244c38', '#386a44', '#50884c', '#6ea458', '#98c46c'];
  p.set(cx - 2, base, '#16283070'); p.set(cx - 1, base, '#16283070'); p.set(cx, base, '#16283070'); p.set(cx + 1, base, '#16283070'); p.set(cx + 2, base, '#16283070');
  const L = layer(p);
  const blades = v ? [[-4, 12], [-2, 17], [1, 20], [3, 14], [5, 10]] : [[-3, 14], [-1, 19], [2, 16], [4, 11]];
  blades.forEach(([dx, h], i) => {
    for (let k = 0; k < h; k++) { const t = k / h, x = Math.round(cx + dx * (0.3 + t * 0.7) + SWAY[(f + i) % 4] * t * t), y = base - 1 - k; L.set(x, y, k < 2 ? R[1] : t > 0.75 ? R[4] : i % 2 ? R[3] : R[2]); }
  });
  const stalks = v ? [[0, 20], [3, 17]] : [[-1, 21], [2, 18], [-3, 15]];
  stalks.forEach(([dx, h], i) => {
    let x = cx + dx;
    for (let k = 0; k < h; k++) { const t = k / h; x = Math.round(cx + dx + SWAY[(f + i + 1) % 4] * t * t * 1.3); L.set(x, base - 1 - k, R[2]); }
    const ty = base - h; for (let k = 0; k < 4; k++) { L.set(x, ty + k, k === 0 ? '#9a6640' : '#6a3e26'); L.set(x + 1, ty + k, k === 0 ? '#7a4a2e' : '#4a2a1a'); }
    L.set(x, ty - 1, R[3]); L.set(x, ty - 2, R[4]);
  });
  outline(L, R[0], R[1]); p.draw(L);
}

// --- bridges -------------------------------------------------------------------------
const DECK = [WD[2], mix(WD[3], WD[4], 0.4), WD[4], mix(WD[4], WD[5], 0.5)];
// dilapidated spans: boards gone (river shows through), dangling half boards, snapped rails
const BROKEN = [   // board indices (4px each) gone / snapped half-way, rail gaps [from, to, south?], stringer gaps [from, to, south?]
  { gone: [2, 3], half: [1], rail: [[9, 16, 1], [12, 16, 0]], beam: [[11, 16, 1]] },
  { gone: [0, 1, 2], half: [3], rail: [[0, 11, 0], [0, 16, 1]], beam: [[0, 6, 0]] },
  { gone: [1], half: [3], rail: [[3, 9, 1]], beam: [] },
];
// Decks are two tiles wide across the river (W = 32px): boards run across the walking
// direction at a 4px pitch, round-log rails line both outer edges. Broken spans show the two
// stringer beams under the missing boards so they still read as a bridge.
function deck(p, vertical, bv = -1) {
  const W = 32, B = BROKEN[bv], set = (a, b, c) => vertical ? p.set(b, a, c) : p.set(a, b, c);
  const gap = (list, i, south) => list.some(([a, b, s]) => !!s === south && i >= a && i < b);
  if (B) for (let i = 0; i < 16; i++) for (const [y, south] of [[8, false], [22, true]]) {
    if (gap(B.beam, i, south)) continue;
    const end = !gap(B.beam, i - 1, south) && !gap(B.beam, i + 1, south) ? 0 : 1;
    set(i, y, end ? WD[4] : WD[3]); set(i, y + 1, WD[2]); set(i, y + 2, WD[1]);
    set(i, y + 3, '#0e1a2a66');                                                  // beam shadow on water
  }
  for (let i = 0; i < 16; i++) for (let j = 2; j < W - 2; j++) {
    const k = i, along = j, u = k % 4, board = k >> 2;
    const cut = 13 + (k % 2) * 3 + (board % 2) * 2;
    if (B && (B.gone.includes(board) || (B.half.includes(board) && along > cut))) continue;
    let c = u === 3 ? WD[1] : u === 0 ? DECK[3] : hash2(board, along >> 3, 141 + (bv + 1) * 3) < 0.35 ? DECK[1] : DECK[2];
    if (along === 2 || along === W - 3) c = u === 3 ? WD[1] : DECK[0];             // shadow under the rails
    if ((along === 9 || along === 23) && u === 1) c = '#5a4a48';                    // nail heads on the stringers
    if (B && B.half.includes(board) && along === cut) c = DECK[3];                  // splintered end
    if (B && (hash2(i, j, 77 + bv) < 0.05) && u && u < 3) c = DECK[0];             // weathered, rotting boards
    set(i, along, c);
    if (B && along === W - 3 && !B.gone.includes(board) && !B.half.includes(board)) set(i, along + 1, '#0e1a2a55');
  }
  for (let i = 0; i < 16; i++) for (const r of [0, W - 2]) {
    if (B && gap(B.rail, i, r > 0)) continue;
    set(i, r, r === 0 ? BARK[4] : BARK[3]); set(i, r + 1, BARK[1]);
    if (i % 8 === 1) { set(i, r, WD[5]); set(i + 1, r, WD[4]); set(i, r + 1, WD[1]); set(i + 1, r + 1, WD[0]); }   // posts
  }
  if (!B) for (let i = 0; i < 16; i++) { set(i, W, '#0e142a66'); set(i, W + 1, '#0e142a2e'); }   // cast shadow on the water
  if (B) for (const [a, b, south] of B.rail) {                                   // splintered rail ends
    const r = south ? W - 2 : 0;
    if (a > 0) { set(a, r, WD[5]); set(a, r + 1, BARK[0]); }
    if (b < 16) { set(b - 1, r, WD[5]); set(b - 1, r + 1, BARK[0]); }
  }
}

// --- terraces & farm ---------------------------------------------------------------------
const WALL_PALS = [
  [STN[1], STN[3], STN[4], STN[5]],
  [mix(STN[1], P.earth[1], 0.3), mix(STN[3], P.earth[3], 0.3), mix(STN[4], P.earth[4], 0.3), mix(STN[5], P.earth[5], 0.3)],
  [STN[1], mix(STN[3], '#7a8a70', 0.25), mix(STN[4], '#9aaa88', 0.25), STN[5]],
];
function terraceWall(p, v) {
  // dry-stacked fieldstones (seamless left/right: only the middle stones move per variant),
  // grass lip hanging over the top, mossy joints, ambient occlusion at the foot
  const pts = [];
  for (let i = 0; i < 3; i++) for (let j = 0; j < 2; j++) {
    const s = i === 1 ? 151 + v * 7 : 151;
    pts.push([(i + 0.2 + 0.6 * hash2(i, j, s)) * (16 / 3) + (j ? 2.6 : 0), 1 + (j + 0.25 + 0.5 * hash2(j, i, s + 1)) * 4.6, 0.85 + 0.35 * hash2(i, j, s + 2)]);
  }
  stonePaint(p, pts, WALL_PALS, (x, y) => hash2(x, y, 154) < 0.22 ? LEAF[2] : '#2a2224', { h: 11, y0: 2, wrapY: false, gap: 0.42, seed: 155 + v });
  for (let x = 0; x < 16; x++) {
    p.set(x, 0, hash2(x, 1, 156) < 0.3 ? GRS.li : GRS.hi); p.set(x, 1, GRS.base);
    const h = hash2(x, 0, x > 1 && x < 14 ? 153 + v : 153) < 0.5 ? 1 : 2;
    for (let k = 0; k < h; k++) p.set(x, 2 + k, k === h - 1 ? GRS.ink : GRS.sh);
    if (hash2(x, 2, 157) < 0.5) p.set(x, 11, mix(STN[1], '#1a1420', 0.5));
    p.set(x, 12, '#1e1822'); p.set(x, 13, '#1a102860');
  }
}
function ricePaddy(p, v) {
  // flooded field mirroring the sky (calm diagonal sheen), seedlings in clear staggered rows
  const W0 = '#4a848e', W1 = '#558f98', W2 = '#7cb4ba', W3 = '#a6d4d2', MUD = '#355448';
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) {
    const n = Math.sin((x + y) * Math.PI / 8);
    p.set(x, y, n > 0.96 ? W2 : n > 0.2 ? W1 : W0);
  }
  p.set(11, 2, W3); p.set(12, 2, W2); p.set(3, 10, W3);
  for (let r = 0; r < 2; r++) for (let c = 0; c < 4; c++) {
    const x = 2 + c * 4 + (r ? 2 : 0) - (c === 3 && r ? 1 : 0), y = 6 + r * 8, tall = v === 1 ? (c + r) % 2 === 0 : c === 1 && r === 0;
    p.set(x - 1, y + 1, W2); p.set(x, y + 1, W3); p.set(x + 1, y + 1, W2);      // reflection ring
    p.set(x - 1, y, MUD); p.set(x, y, '#2a4636'); p.set(x + 1, y, MUD);
    p.set(x, y - 1, LEAF[3]); p.set(x - 1, y - 1, LEAF[4]); p.set(x + 1, y - 1, LEAF[3]);
    p.set(x - 1, y - 2, LEAF[5]); p.set(x + 1, y - 2, LEAF[4]); p.set(x, y - 2, LEAF[4]);
    p.set(x - 2, y - 3, LEAF[5]); p.set(x + 1, y - 3, LEAF[6]);
    if (tall) { p.set(x, y - 3, LEAF[5]); p.set(x - 1, y - 4, LEAF[6]); p.set(x + 2, y - 4, LEAF[5]); }
  }
}
function riceRack(p) {
  // drying rack: two crossed-leg posts, a pole, rice sheaves folded over it like a straw curtain
  groundShadow(p, 17, 25.5, 14, 1.8);
  const L = layer(p);
  for (const x of [3, 28]) { L.line(x - 2, 25, x + 1, 4, WD[3]); L.line(x + 2, 25, x - 1, 4, WD[2]); L.set(x - 2, 25, WD[1]); L.set(x + 2, 25, WD[1]); }
  L.hline(0, 31, 6, WD[4]); L.hline(0, 31, 7, WD[2]);
  const S = layer(p);
  for (let i = 0; i < 7; i++) {
    const x0 = 5 + i * 3.4, len = 11 + Math.round(hash2(i, 1, 171) * 4);
    for (let y = 4; y < 7 + len; y++) {
      const t = (y - 4) / len, w = y < 8 ? 3 : 2, split = y >= 9;
      for (let k = 0; k < w + (split ? 2 : 0); k++) {
        if (split && k === 2 && y > 10) continue;                      // two hanging halves
        const x = Math.round(x0 - (split ? 1 : 0) + k), lit = k === 0;
        S.set(x, y, t > 0.86 ? STRAW[2] : lit ? STRAW[5] : (x + y) % 3 === 0 ? STRAW[3] : STRAW[4]);
      }
    }
    S.set(Math.round(x0) + 1, 8, ROPE[1]); S.set(Math.round(x0), 8, ROPE[2]);   // tie
  }
  outline(S, STRAW[0], STRAW[1]);
  outline(L, WD[0], WD[1]); p.draw(L); p.draw(S);
}
function hayBale(p) {
  groundShadow(p, 12, 15, 10.5, 2.4);
  const L = layer(p);
  for (let y = 2; y <= 15; y++) for (let x = 2; x <= 19; x++) {
    const top = y < 7, h = hash2(x, y, 171);
    let c;
    if (top) c = (x * 2 + y * 5) % 7 === 0 ? STRAW[4] : h < 0.35 ? STRAW[5] : mix(STRAW[4], STRAW[5], 0.5);
    else c = x < 4 ? STRAW[4] : x > 17 ? STRAW[2] : (x + (y >> 1)) % 3 === 0 ? STRAW[2] : y > 13 ? STRAW[2] : STRAW[3];
    if (y === 7) c = h < 0.5 ? STRAW[5] : '#f6e4a6';                   // sunlit top edge
    if (y === 8) c = STRAW[4];
    L.set(x, y, c);
  }
  for (const bx of [7, 14]) for (let y = 2; y <= 15; y++) L.set(bx, y, y < 7 ? ROPE[3] : y === 7 ? ROPE[3] : y > 13 ? ROPE[0] : ROPE[1]);
  for (let i = 0; i < 7; i++) { const x = 3 + Math.round(hash2(i, 0, 173) * 15); L.set(x, 1, STRAW[4]); if (i % 2) L.set(x + 1, 1, STRAW[5]); }
  for (let i = 0; i < 4; i++) L.set(3 + Math.round(hash2(i, 1, 174) * 15), 16, STRAW[3]);
  outline(L, STRAW[0], STRAW[1]); p.draw(L);
}
function scarecrow(p) {
  groundShadow(p, 13, 32.5, 6, 1.8);
  const L = layer(p), cx = 12;
  L.rect(cx - 1, 14, 2, 19, WD[3]); L.vline(cx - 1, 14, 32, WD[4]);
  L.rect(2, 15, 20, 2, WD[3]); L.hline(2, 21, 15, WD[4]);
  const shirt = ['#3a2a4a', '#5a3c5a', '#7e5070', '#a46880'];      // faded plum shirt with a patch
  for (let y = 14; y <= 24; y++) for (let x = cx - 4; x <= cx + 3; x++) L.set(x, y, x < cx - 2 ? shirt[3] : x > cx + 1 ? shirt[1] : shirt[2]);
  for (let x = 4; x <= 19; x++) { if (x >= cx - 4 && x <= cx + 3) continue; L.set(x, 14, shirt[3]); L.set(x, 15, shirt[2]); L.set(x, 16, shirt[1]); }
  L.rect(cx, 19, 3, 3, '#8a9a5a'); L.set(cx, 19, '#a8b870'); L.set(cx + 2, 21, '#5a6a3a');
  for (const [x, y] of [[3, 14], [3, 17], [2, 16], [20, 14], [21, 17], [20, 16], [cx - 3, 25], [cx, 26], [cx + 2, 25], [cx - 1, 25]]) L.set(x, y, STRAW[4]);
  eachEllipse(cx, 10, 4, 4, (x, y, dx, dy) => L.set(x, y, dx + dy < -0.5 ? '#e0c89a' : dx + dy > 0.6 ? '#a08860' : '#c8ae80'));   // sack head
  L.set(cx - 2, 10, '#3a2a28'); L.set(cx + 1, 10, '#3a2a28'); L.hline(cx - 2, cx + 1, 12, '#6a5040'); L.set(cx - 1, 13, '#6a5040'); L.set(cx + 1, 13, '#6a5040');
  L.set(cx - 2, 11, '#e89a8a');
  L.hline(4, 20, 7, STRAW[3]); L.hline(3, 21, 8, STRAW[2]); L.hline(5, 19, 6, STRAW[4]);   // wide straw hat
  for (let y = 2; y <= 6; y++) L.hline(cx - 4 + (y < 3 ? 1 : 0), cx + 3 - (y < 3 ? 1 : 0), y, y < 4 ? STRAW[5] : STRAW[4]);
  L.hline(cx - 4, cx + 3, 5, P.red[3]); L.set(cx - 4, 5, P.red[4]);
  for (const x of [cx - 4, cx + 3, cx - 1]) L.set(x, 9, STRAW[5]);
  outline(L, '#24161a', '#3a2a28'); p.draw(L);
}

// --- village life ----------------------------------------------------------------------
function stoneLantern(p, f) {
  groundShadow(p, 9, 28.5, 7, 2);
  const L = layer(p);
  const block = (x0, y0, w, h) => { for (let y = y0; y < y0 + h; y++) for (let x = x0; x < x0 + w; x++) { const u = (x - x0) / (w - 1 || 1); L.set(x, y, y === y0 ? STN[6] : u < 0.25 ? STN[5] : u > 0.75 ? STN[3] : STN[4]); } };
  block(3, 25, 10, 4); block(6, 18, 4, 7); block(3, 15, 10, 3); block(4, 9, 8, 6);
  for (let y = 5; y <= 8; y++) { const hw = 2 + (y - 5) * 2 - (y === 8 ? 1 : 0); for (let x = 8 - hw; x < 8 + hw; x++) L.set(x, y, y === 8 ? STN[3] : x < 8 - hw / 2 ? STN[6] : x < 8 ? STN[5] : STN[4]); }
  L.set(1, 7, STN[5]); L.set(14, 7, STN[4]); L.set(0, 6, STN[5]); L.set(15, 6, STN[4]);   // upturned eaves
  L.set(7, 3, STN[5]); L.set(8, 3, STN[4]); L.set(7, 4, STN[4]); L.set(8, 4, STN[3]); L.set(7, 2, STN[6]);   // finial
  for (const [x, y] of [[5, 6], [6, 5], [10, 7], [4, 26], [11, 25], [3, 15]]) L.set(x, y, LEAF[4]);       // moss
  const fl = ['#fff2b0', '#ffd66a', '#ff9a3c'], k = [0, 1, 0, 2][f];
  for (let y = 10; y <= 13; y++) for (let x = 6; x <= 9; x++) L.set(x, y, y === 10 ? '#ffcf70' : '#ffb04a');   // glowing window
  L.set(7, 12 - (k === 1 ? 1 : 0), fl[0]); L.set(8, 12, fl[k === 2 ? 0 : 1]); L.set(7, 13, fl[1]); L.set(8, 11, k === 2 ? fl[1] : '#ffcf70');
  L.vline(5, 10, 13, STN[2]); L.vline(10, 10, 13, STN[2]);
  outline(L, STN[0], STN[1]); p.draw(L);
}
function mineLantern(p, f) {
  groundShadow(p, 8, 30.5, 4, 1.4);
  const L = layer(p);
  L.rect(5, 6, 2, 25, WD[3]); L.vline(5, 6, 30, WD[4]); L.set(6, 30, WD[2]);
  L.hline(5, 12, 6, WD[4]); L.hline(5, 12, 7, WD[2]); L.set(7, 8, WD[3]); L.set(8, 9, WD[3]);   // bracket arm
  L.set(11, 8, P.metal[2]); L.set(11, 9, P.metal[3]);                                              // hook
  L.hline(9, 13, 10, P.metal[2]); L.hline(10, 12, 9, P.metal[3]);                                    // cap
  const glow = ['#ffe9a0', '#ffc860', '#ff9a40'], k = [0, 1, 2, 1][f];
  for (let y = 11; y <= 15; y++) for (let x = 9; x <= 13; x++) L.set(x, y, x === 9 || x === 13 ? P.metal[1] : y === 11 ? '#ffd27a' : '#ffb050');
  L.set(11, 13, glow[k]); L.set(11, 14, glow[(k + 1) % 3]); L.set(10, 12, '#fff2c0'); L.set(12, 14, glow[2]);
  L.hline(9, 13, 16, P.metal[2]); L.set(11, 17, P.metal[1]);
  for (let y = 20; y <= 27; y += 3) { L.set(4, y, ROPE[2]); L.set(7, y + 1, ROPE[1]); }            // rope wrapping
  outline(L, WD[0], WD[1]); p.draw(L);
}
function mailbox(p) {
  groundShadow(p, 7, 21, 4, 1.4);
  const L = layer(p), R = P.red;
  L.rect(5, 11, 2, 11, WD[3]); L.vline(5, 11, 21, WD[4]);
  for (let y = 4; y <= 11; y++) for (let x = 1; x <= 10; x++) {
    if (y === 4 && (x < 3 || x > 8)) continue; if (y === 5 && (x < 2 || x > 9)) continue;
    L.set(x, y, y < 6 ? R[4] : x < 3 ? R[4] : x > 8 ? R[2] : R[3]);
  }
  L.hline(3, 8, 8, R[1]); L.hline(3, 8, 9, '#2a1418'); L.set(3, 7, R[5]); L.set(2, 5, R[5]);   // slot + glint
  L.rect(11, 3, 1, 6, P.metal[3]); L.rect(12, 3, 3, 2, P.yellow[4]); L.set(12, 4, P.yellow[3]);    // flag
  L.set(5, 13, '#4a3020'); L.set(5, 16, '#4a3020');
  outline(L, '#2a1418', R[1]); p.draw(L);
}
const CLOTHS = [['#e8e4dc', '#c8c0bc', '#a8a0a4'], [P.blue[4], P.blue[3], P.blue[2]], ['#f0c0a0', '#d89a80', '#b07468'], [P.green[4], P.green[3], P.green[2]]];
function laundryLine(p, f) {
  groundShadow(p, 26, 29.5, 22, 1.6);
  const L = layer(p);
  for (const x of [3, 47]) { L.rect(x, 6, 2, 24, WD[3]); L.vline(x, 6, 29, WD[4]); L.hline(x - 1, x + 2, 6, WD[4]); }
  const sag = x => 8 + Math.round(Math.sin(((x - 4) / 44) * Math.PI) * 3);
  for (let x = 5; x < 47; x++) L.set(x, sag(x), ROPE[2]);
  [[9, 8, 9, 0], [20, 7, 11, 1], [30, 9, 7, 2], [38, 6, 8, 3]].forEach(([x0, w, h, ci], i) => {
    const C = CLOTHS[ci], ph = (f + i) % 4;
    for (let x = x0; x < x0 + w; x++) {
      const top = sag(x) + 1, t = (x - x0) / w, len = h + (ci === 1 && (x - x0 > 3 && x - x0 < 7) ? -3 : 0);
      for (let y = top; y < top + len; y++) {
        const bil = Math.round(Math.sin((y - top) / 3 + ph * 1.57) * 0.6 * ((y - top) / len));
        L.set(x + bil, y, t < 0.25 ? C[0] : t > 0.75 ? C[2] : ((y - top + ph) % 4 === 0 ? C[2] : C[1]));
      }
    }
    L.set(x0 + 1, sag(x0 + 1), WD[5]); L.set(x0 + w - 2, sag(x0 + w - 2), WD[5]);   // pegs
  });
  outline(L, '#2a1c1c', WD[1]); p.draw(L);
}
function flowerPot(p, v) {
  groundShadow(p, 6, 13.5, 4.5, 1.4);
  const L = layer(p), T = [P.canyon[2], P.canyon[3], P.canyon[4], P.canyon[5]];
  for (let y = 8; y <= 13; y++) { const hw = 3 + (y < 10 ? 1 : 0) - (y > 12 ? 1 : 0); for (let x = 5 - hw; x < 5 + hw; x++) L.set(x, y, y === 8 ? T[3] : x < 4 - hw / 2 ? T[2] : x > 5 + hw / 2 ? T[0] : T[1]); }
  const c = [FLOWERS[2], FLOWERS[1], FLOWERS[3]][v];
  if (v === 2) {                                    // little bonsai-pine
    eachEllipse(5, 4, 4, 2.4, (x, y, dx, dy) => L.set(x, y, dy < -0.2 ? PINE[5] : PINE[3])); L.set(5, 7, BARK[3]); L.set(4, 6, BARK[2]);
  } else { L.set(3, 7, LEAF[4]); L.set(6, 7, LEAF[3]); L.set(5, 6, LEAF[5]); L.set(2, 6, LEAF[3]); bloom(L, 3, 4, c); bloom(L, 7, 5, c, false); bloom(L, 5, 2, c, false); }
  outline(L, '#2e1410', T[0]); p.draw(L);
}
function bench(p) {
  groundShadow(p, 12, 13, 11, 1.8);
  const L = layer(p);
  for (const x of [3, 18]) { L.rect(x, 7, 2, 7, WD[2]); L.vline(x, 7, 13, WD[3]); }
  L.hline(1, 22, 4, WD[5]); L.hline(1, 22, 5, WD[4]); L.hline(1, 22, 6, WD[3]);   // seat boards
  L.hline(1, 22, 8, WD[5]); L.hline(1, 22, 9, WD[3]);
  L.set(4, 5, WD[1]); L.set(19, 5, WD[1]); L.set(4, 9, WD[1]); L.set(19, 9, WD[1]);
  outline(L, WD[0], WD[1]); p.draw(L);
}
const ORES = [
  [['#2a2830', '#3e3c46', '#5a5866', '#8a88a0'], ['#c0673a', '#e08f5c', '#f5b98c', '#8f4524']],   // coal + copper
  [['#4a4850', '#6a6672', '#8e8a96', '#c0bcc8'], ['#8a6a3a', '#c09a5a', '#f2cd4c', '#fff09a']],   // iron + gold glints
];
function oreCrate(p, v) {
  groundShadow(p, 10, 16.5, 9, 2);
  const L = layer(p);
  for (let y = 7; y <= 16; y++) for (let x = 2; x <= 16; x++) L.set(x, y, y === 7 ? WD[5] : (y - 7) % 3 === 0 ? WD[2] : x < 4 ? WD[5] : x > 14 ? WD[2] : WD[4]);
  L.vline(2, 7, 16, WD[3]); L.vline(16, 7, 16, WD[1]); for (let x = 3; x < 16; x++) L.set(x, 16, WD[1]);
  L.set(3, 9, P.metal[3]); L.set(15, 9, P.metal[2]); L.set(3, 14, P.metal[3]); L.set(15, 14, P.metal[2]);
  const [a, b] = ORES[v];
  for (let i = 0; i < 12; i++) {                                     // heaped ore chunks
    const x = 3 + Math.round(hash2(i, v, 181) * 11), y = 3 + Math.round(hash2(v, i, 182) * 4) - (Math.abs(x - 9) < 4 ? 1 : 0), O = i % 3 === 0 ? b : a;
    L.set(x, y, O[2]); L.set(x + 1, y, O[1]); L.set(x, y + 1, O[1]); L.set(x + 1, y + 1, O[0]); L.set(x, y - 1, O[3]);
  }
  outline(L, WD[0], WD[1]); p.draw(L);
}
function toolRack(p) {
  groundShadow(p, 12, 23.5, 10, 1.6);
  const L = layer(p);
  for (const x of [2, 19]) { L.rect(x, 6, 2, 18, WD[3]); L.vline(x, 6, 23, WD[4]); }
  L.hline(1, 21, 7, WD[5]); L.hline(1, 21, 8, WD[3]);
  // pickaxe, shovel, pick leaning on the rail
  const M = P.metal;
  for (let y = 5; y < 23; y++) L.set(7, y, WD[4]); L.hline(4, 10, 4, M[3]); L.hline(5, 9, 3, M[4]); L.set(3, 5, M[2]); L.set(11, 5, M[2]);
  for (let y = 4; y < 18; y++) L.set(12, y, WD[4]); L.rect(11, 17, 3, 5, M[3]); L.vline(11, 17, 21, M[4]); L.set(12, 22, M[2]);
  for (let y = 7; y < 23; y++) L.set(16, y, WD[3]); L.hline(14, 18, 6, M[3]); L.set(13, 7, M[2]); L.set(19, 7, M[2]); L.set(15, 6, M[5]);
  outline(L, WD[0], WD[1]); p.draw(L);
}
function railBumper(p) {
  groundShadow(p, 9, 14.5, 7, 1.6);
  const L = layer(p);
  L.rect(2, 9, 12, 5, WD[3]); L.hline(2, 13, 9, WD[5]); L.hline(2, 13, 10, WD[4]); L.hline(2, 13, 13, WD[1]);
  for (const x of [3, 12]) { L.rect(x, 6, 2, 8, WD[2]); L.set(x, 6, WD[4]); }
  L.rect(5, 10, 6, 2, P.red[3]); L.hline(5, 10, 10, P.red[4]); L.set(5, 11, '#f0e0c0'); L.set(10, 11, '#f0e0c0');   // warning stripe
  L.set(4, 12, P.metal[3]); L.set(11, 12, P.metal[3]);
  outline(L, WD[0], WD[1]); p.draw(L);
}

// --- registry ---------------------------------------------------------------------------
// [painter(p, v, f), w, h, ox, oy]
const ART = {
  tree_oak: [oak, TREE_W, TREE_H, TREE_OX, TREE_OY],
  tree_cherry: [cherry, TREE_W, TREE_H, TREE_OX, TREE_OY],
  tree_maple: [maple, TREE_W, TREE_H, TREE_OX, TREE_OY],
  tree_pine: [(p, v) => pine(p, v), 32, 70, 16, 66],
  tree_fruit: [(p, v, f) => fruitTree(p, v, f), 36, 50, 18, 46],
  bamboo: [bamboo, 24, 50, 12, 46],
  bush: [(p, v) => bush(p, v), 22, 18, 11, 17],
  bush_berry: [p => berryBush(p, false), 22, 18, 11, 17],
  bush_berry_picked: [p => berryBush(p, true), 22, 18, 11, 17],
  tall_grass: [tallGrass, 16, 16, 8, 16],
  wildflowers: [wildflowers, 16, 20, 8, 20],
  fern_clump: [(p, v) => fern(p, v), 18, 14, 9, 14],
  mushrooms: [(p, v) => mushrooms(p, v), 14, 11, 7, 11],
  flowers: [(p, v) => flowers(p, v), 16, 16, 8, 16],
  petals: [(p, v) => petals(p, v), 16, 16, 8, 16],
  leaf_litter: [(p, v) => leafLitter(p, v), 16, 16, 8, 16],
  stepping_stone: [(p, v) => steppingStone(p, v), 16, 16, 8, 16],
  mossy_rock: [(p, v) => mossyRock(p, v), 20, 16, 9, 16],
  stump: [p => stump(p), 20, 16, 10, 16],
  log: [p => log(p), 32, 16, 16, 16],
  woodpile: [p => woodpile(p), 28, 20, 14, 20],
  lily_pad: [(p, v) => lilyPad(p, v), 16, 16, 8, 16],
  cattail: [cattail, 14, 24, 7, 24],
  // decks: anchor tile + the tile below (E-W) / to the right (N-S); broken spans are centred on
  // the 2-tile deck (place on the north/west deck tile with dy: 8 / dx: 8)
  bridge: [p => deck(p, false), 16, 34, 8, 16],
  bridge_v: [p => deck(p, true), 34, 16, 8, 16],
  bridge_broken: [(p, v) => deck(p, false, v), 16, 32, 8, 24],
  bridge_broken_v: [(p, v) => deck(p, true, v), 32, 16, 16, 16],
  terrace_wall: [(p, v) => terraceWall(p, v), 16, 14, 8, 14],
  rice_paddy: [(p, v) => ricePaddy(p, v), 16, 16, 8, 16],
  rice_rack: [p => riceRack(p), 32, 27, 16, 27],
  hay_bale: [p => hayBale(p), 22, 18, 11, 17],
  scarecrow: [p => scarecrow(p), 24, 34, 12, 34],
  stone_lantern: [(p, v, f) => stoneLantern(p, f), 16, 30, 8, 30],
  mine_lantern: [(p, v, f) => mineLantern(p, f), 16, 32, 6, 32],
  mailbox: [p => mailbox(p), 16, 22, 6, 22],
  laundry_line: [(p, v, f) => laundryLine(p, f), 52, 31, 26, 31],
  flower_pot: [(p, v) => flowerPot(p, v), 10, 15, 5, 15],
  bench: [p => bench(p), 24, 15, 12, 15],
  ore_crate: [(p, v) => oreCrate(p, v), 20, 18, 10, 18],
  tool_rack: [p => toolRack(p), 24, 25, 12, 25],
  rail_bumper: [p => railBumper(p), 16, 16, 8, 16],
};

/** Bake the given prop ids (all of ART when omitted) as variants x frames from the defs. */
export function bakeGreenhavenProps(A, ids = Object.keys(ART)) {
  for (const id of ids) {
    const d = DEFS[id]; if (!d || !ART[id]) continue;
    const [paint, w, h, ox, oy] = ART[id], nv = d.variants || 1, nf = d.anim ? d.anim.frames : 0;
    for (let v = 0; v < nv; v++) {
      const name = 'p:' + id + (nv > 1 ? ':' + v : '');
      if (!nf) { const p = new PixelCanvas(w, h); paint(p, v, 0); A.add(name, p, { ox, oy }); }
      else for (let f = 0; f < nf; f++) { const p = new PixelCanvas(w, h); paint(p, v, f); A.add(name + '.f' + f, p, { ox, oy }); }
    }
  }
}
// several bakers so the atlas loader can yield between them (smooth loading on low-end phones)
const IDS = Object.keys(ART), TREES = IDS.filter(id => id.startsWith('tree_') || id === 'bamboo');
const REST = IDS.filter(id => !TREES.includes(id)), HALF = Math.ceil(REST.length / 2);
registerBaker('zone:greenhaven', A => bakeGreenhavenProps(A, TREES));
registerBaker('zone:greenhaven', A => bakeGreenhavenProps(A, REST.slice(0, HALF)));
registerBaker('zone:greenhaven', A => bakeGreenhavenProps(A, REST.slice(HALF)));
