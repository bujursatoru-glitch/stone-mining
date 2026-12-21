// Ore nodes (atlas group 'nodes', boot):
//   rock bodies   n:<style>:<v>   (v 0..2) for every style in NODE_STYLES
//   ore overlays  no:<oreId>       (+ no:<oreId>.f0..f3 shimmer frames for rare+)
//   crack overlays nc:1, nc:2
// All node sprites share one canvas (18x22) and anchor (9,20 = feet), so overlays line up
// with every rock variant: ore art lives in the shared core area x 4..14, y 6..18.
import { registerBaker } from '../../render/atlas.js';
import { ORES, NODE_STYLES } from '../../data/ores.js';
import { ITEMS } from '../../data/items.js';
import { PixelCanvas, P, hash2, maskFn, outlineAuto, groundShadow, darkOf, halo, star, prism, mix, tone, rockPlanes } from './kit.js';

export const NODE_W = 18, NODE_H = 22, NODE_OX = 9, NODE_OY = 20;
const SHIMMER_RARITIES = new Set(['rare', 'epic', 'legendary', 'mythic']);

// ---- rock bodies ---------------------------------------------------------------------------
// Local hue-shifted ramps (dark -> light) per zone material.
const ROCK = {
  greenhaven: ['#29222c', '#3f3943', '#5a535b', '#7a7277', '#9d9492', '#c4bab0', '#e2d9c8'],
  mosslight:  ['#1a2224', '#2b3836', '#424f49', '#5d6a5f', '#7e8877', '#a3a990', '#c6c8ad'],
  emberdeep:  ['#140d14', '#231920', '#36282c', '#4b3a3a', '#655049', '#86695c', '#a8897a'],
  sunscar:    ['#2e1216', '#4e2320', '#77392a', '#a05238', '#c0714a', '#d99566', '#efbf8c'],
  frostglass: ['#141a32', '#212e4e', '#34466a', '#4a6488', '#6a86a8', '#91aecb', '#c2d8ea'],
  verdant:    ['#0e1b20', '#172d31', '#244448', '#335d5c', '#487b74', '#66a092', '#94c8b2'],
  starfall:   ['#120c22', '#1f1838', '#302652', '#45386e', '#5f5190', '#8174b2', '#aa9ed2'],
  veinbelow:  ['#150f1c', '#241a2e', '#372a44', '#4d3e5a', '#675674', '#857290', '#a896b0'],
  geode:      ['#271e26', '#40333a', '#5e4e52', '#7e6c6a', '#9e8a82', '#bea896', '#dccab2'],
};
const SHAPES = [
  (x, y) => { const a = ((x + .5 - 9) / 7.6) ** 2 + ((y + .5 - 12.6) / 7) ** 2, b = ((x + .5 - 6) / 3.8) ** 2 + ((y + .5 - 7.4) / 2.8) ** 2; return (a <= 1 || b <= 1) && !(x >= 15 && y <= 7); },
  (x, y) => inPoly(x + .5, y + .5, [[3, 19.6], [1.4, 14], [2.4, 8.5], [5.5, 4.4], [9.5, 2.6], [13.6, 4.2], [16.4, 9.5], [16.6, 15.5], [15, 19.6]]),
  (x, y) => { const a = ((x + .5 - 8.6) / 7.6) ** 2 + ((y + .5 - 13.6) / 6.2) ** 2, b = ((x + .5 - 13.8) / 3.4) ** 2 + ((y + .5 - 9.2) / 3.2) ** 2, c = ((x + .5 - 16.2) / 1.6) ** 2 + ((y + .5 - 18.6) / 1.3) ** 2; return a <= 1 || b <= 1 || c <= 1; },
];
function inPoly(x, y, pts) {
  let c = false;
  for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) {
    const [xi, yi] = pts[i], [xj, yj] = pts[j];
    if ((yi > y) !== (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) c = !c;
  }
  return c;
}

function rockBody(style, v) {
  const R = ROCK[style], W = NODE_W, H = NODE_H, seed = 17 + v * 13 + style.length * 7;
  const o = new PixelCanvas(W, H);
  const mask = maskFn(W, H, SHAPES[v]);
  const inR = (x, y) => x >= 0 && y >= 0 && x < W && y < H && mask[y * W + x];
  paintRock(o, mask, R, seed, v);
  const decorate = DECOR[style]; decorate && decorate(o, inR, R, v, seed);
  outlineAuto(o, { color: R[0] });
  // softer outline on the lit top-left silhouette so rocks don't look cut out
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) if (!inR(x, y) && (o.data[y * W + x] >>> 24) && (inR(x + 1, y) || inR(x, y + 1)) && y < 11 && x < 10) o.set(x, y, R[1]);
  const out = new PixelCanvas(W, H);
  groundShadow(out, 9, 19.6, 8.6, 2.7, 0.42);
  out.draw(o);
  if (style === 'emberdeep') lavaRim(out, mask, W, H, v);
  return out;
}
function paintRock(o, mask, R, seed) { rockPlanes(o, mask, NODE_W, NODE_H, R, seed, { creaseEvery: 6.5 }); }
// Zone-specific dressing painted on the shaded rock (before outline).
const DECOR = {
  geode(o, inR, R, v, s) {
    for (let k = 0; k < 9; k++) {
      const x = 3 + Math.floor(hash2(k, s, 5) * 12), y = 6 + Math.floor(hash2(s, k, 6) * 11);
      if (!inR(x - 1, y - 1) || !inR(x + 1, y + 1)) continue;
      o.set(x, y, R[2]); o.set(x - 1, y - 1, R[5]); o.set(x, y - 1, R[4]); o.set(x + 1, y, R[2]);
    }
  },
  greenhaven(o, inR, R, v, s) {
    const lich = ['#a8b46a', '#c8cc86'];
    for (let k = 0; k < 4; k++) { const x = 3 + Math.floor(hash2(k, s, 1) * 11), y = 4 + Math.floor(hash2(s, k, 2) * 5); if (inR(x, y) && inR(x, y - 1)) { o.set(x, y, lich[0]); if (k & 1) o.set(x + 1, y, lich[1]); } }
    tufts(o, inR, [P.grass[2], P.grass[3], P.grass[4], P.grass[5]], s, 3);
  },
  mosslight(o, inR, R, v, s) {
    const M = P.moss;
    for (let x = 0; x < NODE_W; x++) {
      let top = -1; for (let y = 0; y < NODE_H; y++) if (inR(x, y)) { top = y; break; } if (top < 0 || !inR(x - 1, top + 1) || !inR(x + 1, top + 1)) continue;
      const depth = 2 + Math.round(hash2(x, s, 4) * 1.6 + Math.sin(x * 0.9 + s) * 0.7);
      for (let d = 0; d < depth; d++) { const y = top + d; if (!inR(x, y)) break; o.set(x, y, d === 0 ? M[5] : d === depth - 1 ? M[2] : (hash2(x, y, s) < .3 ? M[5] : M[4])); }
      if (hash2(x, s, 9) < 0.18 && inR(x, top + depth + 1)) { o.set(x, top + depth, M[2]); o.set(x, top + depth + 1, M[1]); }
    }
    if (v !== 1) { o.set(4, 17, '#d8c8a0'); o.set(4, 18, '#8a6a4a'); o.set(3, 17, '#f0e0b8'); o.set(5, 17, '#c8b088'); }
    tufts(o, inR, [M[1], M[2], M[3], M[4]], s, 2);
  },
  emberdeep(o, inR, R, v, s) {
    for (let k = 0; k < 7; k++) { const x = 2 + Math.floor(hash2(k, s, 5) * 14), y = 3 + Math.floor(hash2(s, k, 6) * 6); if (inR(x, y) && !inR(x, y - 2)) o.set(x, y, '#b8a8a0'); }
  },
  sunscar(o, inR, R, v, s) {
    for (let y = 0; y < NODE_H; y++) {
      const band = Math.floor((y + v) / 3) % 2; if (!band) continue;
      for (let x = 0; x < NODE_W; x++) if (inR(x, y) && inR(x, y - 1) && hash2(x, y, s) < .8) { const c = o.get(x, y); if (c) o.set(x, y, mix(hexOfp(c), R[2], 0.35)); }
    }
    for (let y = 0; y < NODE_H; y++) if ((y + v) % 6 === 5) for (let x = 0; x < NODE_W; x++) if (inR(x, y) && inR(x - 1, y) && inR(x + 1, y) && hash2(x, y, s + 1) < .7) o.set(x, y, R[2]);
    const S = P.sand; for (let x = 1; x < NODE_W - 1; x++) for (let y = 16; y < 20; y++) if (inR(x, y) && !inR(x, y + 1 + (hash2(x, s, 3) < .5 ? 1 : 0))) { o.set(x, y, S[3]); if (inR(x, y - 1) && hash2(x, y, 7) < .5) o.set(x, y - 1, S[4]); }
  },
  frostglass(o, inR, R, v, s) {
    const S = P.snow;
    for (let x = 0; x < NODE_W; x++) {
      let top = -1; for (let y = 0; y < NODE_H; y++) if (inR(x, y)) { top = y; break; } if (top < 0) continue;
      const depth = 2 + Math.round(hash2(x, s, 4) * 1.8 + Math.cos(x * 0.7 + s) * 0.7);
      for (let d = 0; d < depth; d++) { const y = top + d; if (!inR(x, y)) break; o.set(x, y, d === 0 ? S[6] : d === depth - 1 ? S[4] : S[5]); }
      if (hash2(x, s, 11) < 0.22 && x > 2 && x < 15) { const y = top + depth; if (inR(x, y + 1)) { o.set(x, y, P.ice[4]); o.set(x, y + 1, P.ice[3]); } }
    }
    for (let x = 1; x < NODE_W - 1; x++) for (let y = 14; y < 21; y++) if (inR(x, y) && !inR(x, y + 1) && (x < 5 || x > 13) && hash2(x, s, 2) < .6) { o.set(x, y, S[4]); if (inR(x, y - 1)) o.set(x, y - 1, S[5]); }
  },
  verdant(o, inR, R, v, s) {
    const B = P.biolum;
    for (let k = 0; k < 9; k++) { const x = 2 + Math.floor(hash2(k, s, 5) * 14), y = 3 + Math.floor(hash2(s, k, 6) * 15); if (inR(x, y) && inR(x + 1, y)) { o.set(x, y, B[3]); if (k % 3 === 0) o.set(x, y, B[5]); else o.set(x + 1, y, B[2]); } }
    tufts(o, inR, [B[1], B[2], B[3], B[4]], s, 2);
  },
  starfall(o, inR, R, v, s) {
    for (let k = 0; k < 6; k++) { const x = 2 + Math.floor(hash2(k, s, 5) * 14), y = 3 + Math.floor(hash2(s, k, 6) * 14); if (inR(x, y)) o.set(x, y, k % 2 ? '#f4e8ff' : '#c9a6f2'); }
    for (let k = 0; k < 2; k++) { const x = 4 + Math.floor(hash2(k, s, 8) * 6), y = 5 + k * 3; for (let i = 0; i < 3; i++) if (inR(x + i, y + i)) o.set(x + i, y + i, R[6]); }
  },
  veinbelow(o, inR, R, v, s) {
    const g = '#d86aa8', g2 = '#7a2f62';
    const y0 = 6 + v; for (let x = 3; x < 15; x++) if (inR(x, y0) && inR(x, y0 - 1)) o.set(x, y0, (x % 4 === 1) ? g : g2);
    for (let y = y0; y < y0 + 3; y++) { if (inR(5, y)) o.set(5, y, g2); if (inR(13, y)) o.set(13, y, g2); }
    if (inR(5, y0 + 3)) o.set(5, y0 + 3, g);
  },
};
function hexOfp(v) { return '#' + [(v) & 255, (v >>> 8) & 255, (v >>> 16) & 255].map(c => c.toString(16).padStart(2, '0')).join(''); }
function tufts(o, inR, G, s, n) {
  for (let k = 0; k < n; k++) {
    const left = k % 2 === 0; let x = left ? 2 + Math.floor(hash2(k, s, 31) * 3) : 12 + Math.floor(hash2(k, s, 32) * 3);
    let y = -1; for (let yy = NODE_H - 1; yy >= 0; yy--) if (inR(x, yy)) { y = yy; break; } if (y < 0) continue;
    o.set(x, y + 1, G[1]); o.set(x, y, G[2]); o.set(x, y - 1, G[3]); o.set(x - 1, y + 1, G[1]); o.set(x - 1, y, G[3]); o.set(x + 1, y + 1, G[2]); o.set(x + 1, y, G[3]); o.set(x + 1, y - 1, G[3]); o.set(x, y - 2, G[3]); o.set(x - 1, y - 1, G[2]);
  }
}
// Emberdeep rocks catch orange lava bounce light on their lower-right rims.
function lavaRim(p, mask, W, H, v) {
  // emissive magma seam along the lower-right silhouette + one glowing fissure up the front face,
  // so basalt nodes still read as shapes in unlit corners of the ember mines
  for (let y = 10; y < H; y++) for (let x = 8; x < W; x++) {
    const i = y * W + x; if (!mask[i]) continue;
    const edge = (x + 1 >= W || !mask[i + 1]) || (y + 1 >= H || !mask[i + W]);
    if (edge && hash2(x, y, 3) < .85) p.set(x, y, (y + x) % 3 ? '#c0562a' : '#f08a34');
  }
  let x = [7, 8, 6][v % 3], y = 18;
  for (let k = 0; k < 5; k++) {
    if (!mask[y * W + x] || !mask[(y - 1) * W + x]) break;
    p.set(x, y, k < 2 ? '#ffc060' : '#f08a34'); if (k < 3) p.set(x + 1, y, '#8a2e1a');
    y--; if (k % 2) x += (hash2(k, v, 9) < .5 ? 1 : -1);
  }
}

// ---- ore overlays ----------------------------------------------------------------------------
// Each painter draws onto an empty 18x22 canvas `o`, colours c = [dark, mid, light, highlight],
// and pushes shimmer hotspots [x,y] into hs.
function blob(o, cx, cy, rx, ry, c, { hi = true, lx = -.55, ly = -.75 } = {}) {
  for (let y = Math.floor(cy - ry - 1); y <= Math.ceil(cy + ry); y++) for (let x = Math.floor(cx - rx - 1); x <= Math.ceil(cx + rx); x++) {
    const nx = (x + .5 - cx) / rx, ny = (y + .5 - cy) / ry, d = nx * nx + ny * ny; if (d > 1) continue;
    const l = nx * lx + ny * ly;
    o.set(x, y, l > 0.35 ? c[2] : l > -0.45 ? c[1] : c[0]);
  }
  if (hi) o.set(Math.round(cx - rx * 0.45 - .5), Math.round(cy - ry * 0.45 - .5), c[3]);
}
function vein(o, pts, c, { thick = 1, hiEvery = 2 } = {}) {
  for (let k = 0; k + 1 < pts.length; k++) {
    const line = o.line(pts[k][0], pts[k][1], pts[k + 1][0], pts[k + 1][1], null);
    line.forEach(([x, y], i) => {
      o.set(x, y, c[1]); if (thick > 1) o.set(x, y + 1, c[1]);
      if ((i + k) % hiEvery === 0) o.set(x, y - 1 + 0, c[2]);
      o.set(x, y + thick, c[0]);
    });
  }
}
// Crystal cluster helper: specs [[bx,by,len,width,tilt]] -> tips list
function cluster(o, specs, c) { return specs.map(([bx, by, len, wd, tilt]) => prism(o, bx, by, len, wd, tilt, c)); }
// Flat-topped column (emerald cut / hex column)
function column(o, bx, by, len, wd, c) {
  const half = wd >> 1;
  for (let i = 0; i < len; i++) for (let dx = -half; dx <= half; dx++) o.set(bx + dx, by - i, dx < 0 ? c[2] : dx === 0 ? c[1] : c[0]);
  for (let dx = -half; dx <= half; dx++) { o.set(bx + dx, by - len, c[3]); o.set(bx + dx, by - len - 1, dx === half ? c[2] : c[3]); }
  for (let i = 2; i < len - 1; i += 3) o.set(bx - half, by - i, c[3]);
  return [bx - half, by - len];
}
// Rhombic faceted gem (garnet / diamond), radius r
function facetGem(o, cx, cy, r, c, { table = false } = {}) {
  for (let y = -r; y <= r; y++) for (let x = -r; x <= r; x++) {
    if (Math.abs(x) + Math.abs(y) * (table ? 0.8 : 1) > r + 0.2) continue;
    let col = (x < 0 && y < 0) ? c[3] : (x <= 0 && y <= 0) ? c[2] : (x >= 0 && y >= 0) ? c[0] : c[1];
    if (x === 0 || y === 0) col = (x <= 0 && y <= 0) ? c[3] : c[1];
    if (Math.abs(x) + Math.abs(y) <= 1 && r > 2) col = c[2];
    o.set(cx + x, cy + y, col);
  }
  o.set(cx - 1, cy - 1, c[3]);
  return [cx - 1, cy - 1];
}

const SPECIAL_COLORS = {
  geode:        ['#2a2632', '#6a6470', '#a8a0a8', '#e0d8d8'],
  star_geode:   ['#101838', '#24346a', '#5a72b8', '#e8f0ff'],
  fossil_leaf:  ['#5a4a32', '#a89068', '#d8c49a', '#f4e8c8'],
  fossil_shell: ['#5c4430', '#b0906a', '#dcc29a', '#f8ecd0'],
  fossil_bone:  ['#5a4a3a', '#c8b494', '#e8dcc0', '#fffaf0'],
  relic_shard:  ['#2a2436', '#62587a', '#a49ab8', '#d8b8ff'],
  ancient_coin: ['#5a3a08', '#c08a1c', '#f0c84a', '#fff4b0'],
};

const OV = {
  stone(o) {
    const q = ['#47444f', '#837d85', '#b8b0b0', '#e8e0d8'];
    blob(o, 7, 14, 1.6, 1.2, q); blob(o, 11.5, 11.5, 1.2, 1, q);
    o.set(10, 15, q[3]); o.set(11, 15, q[2]); o.set(6, 11, q[2]);
  },
  coal(o) {
    // glossy black lumps with blue-violet sheen, rock showing between them
    const C = ['#0c0a12', '#1c1826', '#332c42', '#8a84a8', '#c8c4e0'];
    const lump = (x, y, w, h) => {
      o.rect(x, y, w, h, C[1]); o.set(x, y, null); o.set(x + w - 1, y + h - 1, null);
      o.hline(x + 1, x + w - 2, y, C[3]); o.vline(x, y + 1, y + h - 2, C[2]); o.set(x + 1, y + 1, C[4]);
      if (w > 3) o.set(x + 2, y + 1, C[3]);
      o.hline(x + 1, x + w - 1, y + h - 1, C[0]); o.vline(x + w - 1, y + 1, y + h - 2, C[0]);
    };
    lump(5, 10, 4, 4); lump(10, 8, 3, 3); lump(10, 13, 5, 4); lump(5, 15, 3, 3);
  },
  copper_ore(o, c) {
    // native copper: branching bright metal with green malachite crust
    vein(o, [[5, 10], [8, 12], [11, 11], [13, 13]], c, { hiEvery: 1 });
    vein(o, [[8, 12], [7, 15], [9, 16]], c, { hiEvery: 1 });
    blob(o, 8, 12, 1.6, 1.3, c); blob(o, 12, 13.5, 1.6, 1.4, c); blob(o, 6, 15.5, 1.3, 1.1, c);
    const g = ['#1f6a52', '#3aa07a', '#7ad8a8'];
    for (const [x, y, k] of [[5, 12, 1], [6, 12, 2], [10, 9, 1], [11, 9, 2], [10, 16, 1], [14, 11, 1], [13, 16, 2], [12, 16, 1]]) o.set(x, y, g[k]);
  },
  tin_ore(o, c) {
    // cassiterite: little blocky silver-grey crystals with hard white glints
    const d = [c[0], c[1], c[2], c[2]];
    facetGem(o, 7, 12, 2, d); facetGem(o, 11, 14, 2, d); facetGem(o, 12, 10, 1, d); facetGem(o, 7, 16, 1, d);
    o.set(9, 12, c[1]); o.set(9, 13, c[0]); o.set(6, 11, c[3]); o.set(10, 13, c[3]);
  },
  zinc_ore(o, c) {
    // sphalerite: banded resinous blue-teal patch
    for (let y = 9; y <= 17; y++) for (let x = 4; x <= 14; x++) {
      const d = ((x + .5 - 9) / 4.6) ** 2 + ((y + .5 - 13) / 3.9) ** 2 + (hash2(x, y, 4) - .5) * 0.25; if (d > 1) continue;
      const band = Math.floor((y + x * 0.4) / 1.6) % 3;
      o.set(x, y, band === 0 ? c[2] : band === 1 ? c[1] : c[0]);
    }
    for (const [x, y] of [[6, 11], [7, 11], [11, 12], [9, 15]]) o.set(x, y, c[3]);
  },
  sulfur(o, c) {
    const pts = [[6, 11], [8, 10], [7, 13], [9, 12], [11, 11], [12, 14], [10, 15], [13, 12], [8, 15], [6, 14]];
    for (const [x, y] of pts) { o.set(x, y, c[1]); o.set(x, y + 1, c[0]); o.set(x - 1, y, c[2]); }
    for (const [x, y] of [[8, 9], [11, 10], [7, 12], [12, 13], [9, 14]]) { o.set(x, y, c[3]); o.set(x, y - 1, c[2]); }
    blob(o, 9.5, 12.4, 1.6, 1.2, c);
  },
  iron_ore(o, c) {
    // kidney hematite: clustered rust bumps with dark metallic sheen
    const rust = ['#4a1a12', '#8a3a24', '#c0603a', '#f0a070'];
    blob(o, 7, 12, 1.8, 1.5, rust); blob(o, 10, 11, 1.5, 1.3, rust); blob(o, 11.5, 14, 2, 1.7, rust); blob(o, 7.5, 15.5, 1.5, 1.3, rust);
    const m = ['#1e2028', '#4a4e5c', '#a8b0c0', '#e8eef4'];
    blob(o, 9, 13.5, 1.3, 1.1, m); o.set(12, 13, m[2]); o.set(13, 15, m[1]); o.set(6, 11, rust[3]);
  },
  silver_ore(o, c, hs) {
    // native silver: thin wiry dendrites fanning out of a bright seam
    const wire = pts => { for (let k = 0; k + 1 < pts.length; k++) o.line(pts[k][0], pts[k][1], pts[k + 1][0], pts[k + 1][1], null).forEach(([x, y], i) => { o.set(x, y, i % 3 === 1 ? c[3] : c[2]); if (!(o.get(x, y + 1) >>> 24)) o.set(x, y + 1, c[0]); }); };
    wire([[4, 15], [7, 13], [9, 13], [12, 10], [14, 9]]);
    wire([[7, 13], [6, 10], [7, 8]]); wire([[9, 13], [11, 15], [13, 15]]); wire([[12, 10], [11, 8]]); wire([[11, 15], [10, 17]]);
    o.set(8, 13, c[3]); o.set(9, 12, c[3]); o.set(12, 9, c[3]);
    hs.push([9, 12], [12, 9], [6, 10]);
  },
  gold_ore(o, c, hs) {
    vein(o, [[4, 11], [7, 13], [10, 11], [14, 14]], c, { hiEvery: 1 });
    vein(o, [[9, 12], [9, 16]], c);
    blob(o, 7, 14.5, 1.9, 1.6, c); blob(o, 11.5, 12, 2.1, 1.8, c); blob(o, 12.5, 16, 1.3, 1.1, c);
    hs.push([10, 11], [6, 13], [12, 15]);
  },
  amber(o, c, hs) {
    const drop = (cx, cy, rx, ry) => { blob(o, cx, cy, rx, ry, [c[0], c[1], c[2], c[3]], { hi: false }); o.set(Math.round(cx - rx / 2), Math.round(cy - ry / 2), c[3]); o.set(Math.round(cx + rx / 3), Math.round(cy + ry / 3), c[2]); };
    drop(7.5, 12.5, 3, 3.4); drop(12.5, 14.5, 2.2, 2.4); drop(11.5, 9, 1.5, 1.6);
    o.set(8, 13, '#4a1e10'); o.set(9, 13, '#6a2c1a'); o.set(8, 14, '#6a2c1a');
    hs.push([6, 10], [12, 13], [11, 8]);
  },
  garnet(o, c, hs) {
    hs.push(facetGem(o, 7, 12, 3, c), facetGem(o, 12, 14, 2, c), facetGem(o, 11, 9, 2, c));
    facetGem(o, 5, 16, 1, c);
  },
  citrine(o, c, hs) {
    const t = cluster(o, [[9, 17, 9, 3, 0], [6, 17, 6, 3, -0.3], [12, 17, 7, 3, 0.3], [10, 17, 4, 3, 0.1]], [c[0], c[1], c[2], c[3]]);
    hs.push(t[0], t[2], t[1]);
  },
  ruby(o, c, hs) {
    const t = cluster(o, [[9, 18, 11, 5, -0.1], [5, 17, 7, 3, -0.45], [13, 17, 8, 3, 0.4]], [c[0], c[1], c[2], c[3]]);
    hs.push(t[0], t[2], t[1]);
  },
  sapphire(o, c, hs) {
    const t = cluster(o, [[8, 18, 12, 5, 0.12], [12, 17, 8, 3, 0.5], [5, 17, 6, 3, -0.5], [10, 18, 4, 3, 0.2]], [c[0], c[1], c[2], c[3]]);
    hs.push(t[0], t[1], t[2]);
  },
  emerald(o, c, hs) {
    hs.push(column(o, 8, 17, 8, 5, c), column(o, 12, 17, 5, 3, c), column(o, 5, 17, 4, 3, c));
  },
  jade(o, c, hs) {
    blob(o, 7, 12, 3.2, 2.6, c); blob(o, 12, 14.5, 2.8, 2.2, c); blob(o, 11, 9.5, 1.8, 1.4, c);
    o.set(6, 11, c[3]); o.set(5, 11, c[2]); o.set(11, 13, c[3]);
    hs.push([5, 10], [11, 13], [10, 8]);
  },
  opal(o, c, hs) {
    blob(o, 9, 12.5, 4, 3.2, c, { hi: false });
    const fl = ['#ff8ac0', '#7af0c8', '#7ab0ff', '#ffe07a', '#c08aff'];
    for (let k = 0; k < 9; k++) { const x = 6 + Math.floor(hash2(k, 3, 1) * 7), y = 10 + Math.floor(hash2(3, k, 2) * 5); if (((x - 9) / 3.8) ** 2 + ((y - 12.5) / 3) ** 2 < 0.8) o.set(x, y, fl[k % 5]); }
    blob(o, 13.5, 16, 1.6, 1.3, c); o.set(13, 16, fl[1]);
    o.set(7, 10, '#ffffff');
    hs.push([7, 10], [11, 14], [13, 15]);
  },
  diamond(o, c, hs) {
    hs.push(facetGem(o, 9, 12, 4, c), facetGem(o, 13, 16, 2, c), facetGem(o, 5, 15, 2, c));
    o.set(9, 12, '#ffffff');
  },
  mythril_ore(o, c, hs) {
    vein(o, [[3, 9], [6, 11], [8, 9], [11, 12], [15, 10]], c, { thick: 2, hiEvery: 1 });
    vein(o, [[5, 16], [8, 14], [10, 16], [14, 14]], c, { hiEvery: 1 });
    vein(o, [[8, 9], [9, 6]], c);
    const t = cluster(o, [[10, 15, 6, 3, 0.1], [7, 15, 4, 3, -0.4]], [c[0], c[1], c[2], c[3]]);
    hs.push(t[0], [9, 6], t[1]);
  },
  starstone(o, c, hs) {
    blob(o, 8.5, 13, 4, 3.4, c, { hi: false });
    blob(o, 13.5, 9.5, 1.8, 1.5, c);
    star(o, 8, 12, 2, c[3], c[2]); o.set(11, 15, c[3]); o.set(6, 15, c[2]); o.set(10, 10, c[3]);
    hs.push([8, 12], [13, 9], [11, 15]);
  },
  meteorite(o, c, hs) {
    blob(o, 9, 12.5, 4.4, 3.6, ['#1a1014', '#3a2a2a', '#5a4848', '#a89898'], { hi: false });
    for (const [x, y] of [[7, 11], [10, 10], [11, 13], [8, 14]]) { o.set(x, y, '#1a1014'); o.set(x - 1, y - 1, '#6a5858'); }
    const hot = [[5, 13], [6, 13], [7, 12], [8, 12], [9, 13], [10, 12], [11, 11], [12, 12], [8, 15], [9, 15], [12, 14], [13, 14]];
    hot.forEach(([x, y], i) => o.set(x, y, i % 3 === 0 ? c[3] : c[2]));
    o.set(7, 10, '#c8b8b8'); hs.push([8, 12], [12, 12], [9, 15]);
  },
  eclipse_ore(o, c, hs) {
    // a black orb wearing a pink corona, half sunk in the rock
    for (let y = 6; y <= 19; y++) for (let x = 2; x <= 16; x++) {
      const d = Math.hypot(x + .5 - 9, y + .5 - 12.5);
      if (d <= 4.6) o.set(x, y, d > 3.6 ? c[1] : c[0]);
      else if (d <= 5.6) o.set(x, y, (Math.atan2(y - 12, x - 9) + 4) % 1.2 < 0.6 ? c[2] : c[1]);
    }
    for (let y = 9; y <= 16; y++) for (let x = 5; x <= 13; x++) { const d = Math.hypot(x + .5 - 10.2, y + .5 - 11.6); if (d <= 4.6 && d > 3.7 && x < 9) o.set(x, y, c[3]); }
    o.set(7, 10, '#3a1a5a'); o.set(8, 10, '#2a1048');
    hs.push([5, 9], [13, 16], [9, 7]);
  },
  celestial_core(o, c, hs) {
    for (let y = 6; y <= 19; y++) for (let x = 2; x <= 16; x++) {
      const d = Math.hypot(x + .5 - 9, y + .5 - 12.5);
      if (d <= 3.4) o.set(x, y, d < 1.6 ? c[3] : d < 2.6 ? c[2] : c[1]);
    }
    // tilted orbit ring
    for (let a = 0; a < Math.PI * 2; a += 0.05) {
      const x = Math.round(9 + Math.cos(a) * 6.4 - .5), y = Math.round(12.5 + Math.sin(a) * 2.4 + Math.cos(a) * 1.2 - .5);
      if (Math.sin(a) < -0.1 && Math.hypot(x + .5 - 9, y + .5 - 12.5) < 3.4) continue;
      o.set(x, y, Math.sin(a) > 0 ? c[2] : c[1]);
    }
    o.set(8, 11, '#ffffff'); o.set(4, 9, c[3]); o.set(14, 16, c[2]);
    hs.push([8, 11], [3, 12], [15, 13]);
  },
  heartstone(o, c, hs) {
    // faceted heart crystal
    const heart = (x, y) => { const X = (x + .5 - 9) / 5, Y = -(y + .5 - 12.6) / 5; const q = X * X + Y * Y - 0.36; return q * q * q - X * X * Y * Y * Y <= 0.02; };
    for (let y = 6; y <= 19; y++) for (let x = 2; x <= 16; x++) if (heart(x, y)) {
      const lt = (x < 9 ? 1 : 0) + (y < 12 ? 1 : 0) + ((x + y) % 7 === 0 ? 1 : 0);
      o.set(x, y, lt >= 2 ? c[2] : lt === 1 ? c[1] : tone(c[1], -0.15));
    }
    o.line(9, 9, 9, 17, c[1]); o.line(6, 9, 9, 13, c[2]); o.line(12, 9, 9, 13, tone(c[1], -0.2));
    o.set(6, 9, c[3]); o.set(5, 10, c[3]); o.set(7, 9, c[3]);
    hs.push([6, 9], [11, 10], [9, 16]);
  },
  // --- special nodes (geodes, fossils, relics) ---
  geode(o, c, hs) {
    // cracked-open nodule: pale broken rim around an amethyst-lined hollow
    for (let y = 8; y <= 18; y++) for (let x = 4; x <= 14; x++) { const d = ((x + .5 - 9.5) / 4.2) ** 2 + ((y + .5 - 13) / 3.4) ** 2; if (d <= 1 && d > 0.55) o.set(x, y, y < 13 ? '#e8dcc8' : '#b8a898'); }
    blob(o, 9.5, 13, 3, 2.4, ['#2a1848', '#5a2c88', '#a86ad4', '#e8c8ff'], { hi: false });
    for (const [x, y] of [[8, 12], [10, 13], [9, 14], [11, 12]]) o.set(x, y, '#d4a6f0');
    o.set(8, 12, '#ffffff'); o.set(6, 10, c[3]);
    hs.push([8, 12], [11, 12]);
  },
  star_geode(o, c, hs) {
    for (let y = 8; y <= 18; y++) for (let x = 4; x <= 14; x++) { const d = ((x + .5 - 9.5) / 4.2) ** 2 + ((y + .5 - 13) / 3.4) ** 2; if (d <= 1 && d > 0.55) o.set(x, y, y < 13 ? '#c8d0f0' : '#7a84b8'); }
    blob(o, 9.5, 13, 3, 2.4, ['#06081a', '#141a3a', '#2a3a7a', '#e8f0ff'], { hi: false });
    o.set(9, 13, '#ffffff'); o.set(8, 13, '#9ab8ff'); o.set(10, 13, '#9ab8ff'); o.set(9, 12, '#9ab8ff'); o.set(9, 14, '#9ab8ff'); o.set(11, 12, '#ffe8a0'); o.set(7, 14, '#c8d8ff');
    o.set(6, 10, c[3]); hs.push([9, 13], [11, 12]);
  },
  fossil_leaf(o, c) {
    o.poly([[4, 10], [13, 8], [15, 13], [6, 16]], c[1]); o.line(4, 10, 13, 8, c[2]); o.line(6, 16, 15, 13, c[0]);
    o.line(6, 14, 13, 10, c[0]); for (let i = 0; i < 4; i++) { o.set(8 + i * 1.5 | 0, 12 - i, c[0]); o.set(8 + i * 1.5 | 0, 13 - i + 1, c[0]); }
    o.set(7, 11, c[3]); o.set(5, 11, c[2]);
  },
  fossil_shell(o, c) {
    blob(o, 9, 12.5, 4, 3.6, c, { hi: false });
    let a = 0; for (let r = 3.4; r > 0.4; r -= 0.06) { a += 0.16; o.set(Math.round(9 + Math.cos(a) * r - .5), Math.round(12.5 + Math.sin(a) * r * 0.9 - .5), c[0]); }
    o.set(7, 10, c[3]); o.set(6, 11, c[3]);
  },
  fossil_bone(o, c, hs) {
    o.line(5, 15, 13, 9, c[1]); o.line(5, 16, 13, 10, c[1]); o.line(6, 16, 14, 10, c[0]); o.line(5, 14, 12, 9, c[2]);
    blob(o, 13.5, 8.5, 1.6, 1.4, c); blob(o, 14.5, 10.5, 1.4, 1.3, c); blob(o, 4.5, 15.5, 1.5, 1.4, c); blob(o, 5, 17.5, 1.3, 1.1, c);
    hs.push([13, 8], [5, 14]);
  },
  relic_shard(o, c, hs) {
    o.poly([[5, 8], [13, 7], [14, 16], [9, 18], [4, 15]], c[1]); o.line(5, 8, 13, 7, c[2]); o.line(5, 8, 4, 15, c[2]); o.line(14, 16, 9, 18, c[0]);
    const g = c[3]; o.hline(7, 11, 10, g); o.vline(9, 10, 15, g); o.set(7, 13, g); o.set(11, 13, g); o.set(7, 12, g); o.set(11, 12, g); o.hline(8, 10, 15, g);
    hs.push([9, 10], [7, 13]);
  },
  ancient_coin(o, c, hs) {
    const coin = (cx, cy, r) => { blob(o, cx, cy, r, r * 0.8, c, { hi: false }); o.set(Math.round(cx - .5), Math.round(cy - .5), c[0]); o.set(Math.round(cx + .5), Math.round(cy - .5), c[0]); for (let a = 0; a < 6.3; a += .4) o.set(Math.round(cx + Math.cos(a) * (r - 1) - .5), Math.round(cy + Math.sin(a) * (r - 1) * 0.8 - .5), c[2]); o.set(Math.round(cx - r * 0.5), Math.round(cy - r * 0.5), c[3]); };
    coin(8, 13, 3.4); coin(13, 15.5, 2.2); hs.push([6, 11], [12, 14]);
  },
};

// Builds the static overlay and its shimmer frames. Returns { base, frames|null }.
const BRIGHT = { copper_ore: ['#5a2a16', '#c0673a', '#f08c50', '#ffd8b0'], gold_ore: ['#6b4510', '#e0a428', '#f8d450', '#fffbd0'], silver_ore: ['#2c3240', '#8792a2', '#d0dae4', '#ffffff'] };
function overlay(id) {
  const ore = ORES[id], c = BRIGHT[id] || (ore ? ore.colors : SPECIAL_COLORS[id]);
  const rarity = ore ? ore.rarity : (ITEMS[id]?.rarity || 'uncommon');
  const glow = ore ? ore.glow : (rarity !== 'uncommon' && rarity !== 'common' ? c[2] : null);
  const o = new PixelCanvas(NODE_W, NODE_H); const hs = [];
  (OV[id] || OV.stone)(o, c, hs);
  const protrude = /geode|ruby|sapphire|emerald|citrine|garnet|diamond|mythril|celestial|heartstone|eclipse|geode|bone|gold|copper|tin|amber|jade|opal|star|meteor|coin|relic/.test(id);
  if (protrude) outlineAuto(o, { color: darkOf(packHex(c[0]), 0.6) });
  else {   // flush veins: only a dark seam under/right so they read as embedded, not stickers
    const src = o.data.slice(), W = NODE_W;
    for (let y = 0; y < NODE_H - 1; y++) for (let x = 0; x < W - 1; x++) {
      if (src[y * W + x] >>> 24) continue;
      if ((src[(y - 1) * W + x] >>> 24) || (src[y * W + x - 1] >>> 24 && hash2(x, y, 5) < .5)) o.set(x, y, darkOf(packHex(c[0]), 0.7));
    }
  }
  if (!SHIMMER_RARITIES.has(rarity)) return { base: o, frames: null };
  const pulse = rarity === 'legendary' || rarity === 'mythic';
  const haloA = rarity === 'mythic' ? 0.42 : rarity === 'legendary' ? 0.34 : rarity === 'epic' ? 0.22 : 0.14;
  const mk = f => {
    const p = new PixelCanvas(NODE_W, NODE_H);
    if (glow) p.draw(halo(o, glow, { r: rarity === 'mythic' ? 3 : 2, a: pulse ? haloA * (0.75 + 0.35 * Math.sin(f * Math.PI / 2)) : haloA }));
    p.draw(o);
    const h0 = hs[0] || [9, 12], h1 = hs[1] || h0, h2 = hs[2] || h1, hi = c[3], wh = '#fff8ee';
    if (f === 1) star(p, h0[0], h0[1], 1, wh, hi);
    if (f === 2) star(p, h0[0], h0[1], rarity === 'rare' ? 1 : 2, wh, hi, { diag: rarity !== 'rare' });
    if (f === 3) { star(p, h1[0], h1[1], 1, wh, hi); if (pulse) p.set(h2[0], h2[1], wh); }
    if (rarity === 'mythic') mythicFrame(p, id, f, c);
    return p;
  };
  const frames = [0, 1, 2, 3].map(mk);
  return { base: frames[0], frames };
}
// Mythic overlays get their own animated motif on top of the shimmer.
function mythicFrame(p, id, f, c) {
  if (id === 'eclipse_ore') {           // corona flare orbits the orb
    const a = f * Math.PI / 2 - 0.8; const x = Math.round(9 + Math.cos(a) * 5.6 - .5), y = Math.round(12.5 + Math.sin(a) * 5.6 - .5);
    p.set(x, y, c[3]); p.set(x + Math.sign(Math.cos(a)), y, c[2]); p.set(x, y + Math.sign(Math.sin(a)), c[2]);
  } else if (id === 'celestial_core') {  // a satellite spark rides the orbit ring
    const a = f * Math.PI / 2 + 0.4; const x = Math.round(9 + Math.cos(a) * 6.4 - .5), y = Math.round(12.5 + Math.sin(a) * 2.4 + Math.cos(a) * 1.2 - .5);
    star(p, x, y, 1, '#ffffff', c[2]);
  } else if (id === 'heartstone') {      // heartbeat: inner glow swells on frames 1 and 2
    if (f === 1 || f === 2) for (let y = 10; y <= 14; y++) for (let x = 7; x <= 11; x++) if (Math.abs(x - 9) + Math.abs(y - 12) <= (f === 1 ? 1 : 2)) p.set(x, y, f === 1 ? c[2] : c[3]);
  }
}
const packHex = h => { const v = parseInt(h.slice(1, 7), 16); return (0xff000000 | ((v & 255) << 16) | (v & 0xff00) | (v >> 16)) >>> 0; };

// ---- cracks ---------------------------------------------------------------------------------
function cracks(level) {
  const o = new PixelCanvas(NODE_W, NODE_H);
  const dark = '#140c18e6', lite = '#fff4e05a';
  const crack = pts => { for (let k = 0; k + 1 < pts.length; k++) o.line(pts[k][0], pts[k][1], pts[k + 1][0], pts[k + 1][1], null).forEach(([x, y]) => { o.set(x, y, dark); if (!(o.get(x + 1, y - 1) >>> 24)) o.set(x + 1, y - 1, lite); }); };
  crack([[12, 6], [11, 9], [12, 11], [10, 14], [11, 16]]);
  crack([[11, 9], [8, 10]]);
  if (level >= 2) {
    crack([[4, 9], [6, 12], [5, 15], [7, 18]]); crack([[6, 12], [9, 13], [10, 14]]); crack([[14, 12], [12, 13]]);
    for (const [x, y] of [[3, 8], [15, 10], [8, 18], [14, 16]]) { o.set(x, y, dark); o.set(x + 1, y, '#140c18a0'); }
  }
  return o;
}

registerBaker('nodes', A => {
  const opt = { ox: NODE_OX, oy: NODE_OY };
  for (const style of new Set([...NODE_STYLES, 'geode'])) for (let v = 0; v < 3; v++) A.add(`n:${style}:${v}`, rockBody(ROCK[style] ? style : 'greenhaven', v), opt);
  const ids = [...Object.keys(ORES), ...Object.keys(SPECIAL_COLORS).filter(id => !ORES[id])];
  for (const id of ids) {
    const { base, frames } = overlay(id);
    A.add('no:' + id, base, opt);
    if (frames) frames.forEach((f, i) => A.add(`no:${id}.f${i}`, f, opt));
  }
  A.add('nc:1', cracks(1), opt); A.add('nc:2', cracks(2), opt);
});
