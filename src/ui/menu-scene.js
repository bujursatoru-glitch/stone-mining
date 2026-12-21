// Main-menu title scene: its own low-res canvas (integer scaled, crisp pixels).
// Layers (baked once per size/phase into canvases, drawn with parallax each frame):
//   sky (dithered bands, sun/moon, clouds) -> far peaks -> mid hills with pines and the old
//   mine headframe -> Greenhaven-style valley village with warm windows -> foreground ridge
//   with a blossom tree and an outcrop crossed by the glowing lost vein.
// Animated: slow camera sway + pointer parallax, twinkling stars, flickering windows and
// lantern, chimney smoke, drifting petals / fireflies, pulsing vein, rare shooting star.
// Phase (day / dusk / night) follows the player's local clock. No per-frame allocations.
import { PixelCanvas, makeCanvas } from '../art/pixel.js';
import { P } from '../art/palette.js';
import { hash2 } from '../core/rng.js';
import { fbm, bayer } from '../art/noise.js';
import { mix } from '../art/color.js';
import { G } from '../G.js';

const PHASES = {
  day: {
    sky: ['#3b63a8', '#4f82c4', '#77a9da', '#a9cfe6', '#d6ecef'], body: '#fff4c0', bodyGlow: 'rgba(255,240,180,0.18)', bodyY: .2, stars: 0,
    cloud: ['#f4f8fa', '#cfe0ec', '#a9c2d8'],
    far: ['#7d93bb', '#93a9cb', '#b3c6de'], snow: ['#e3f0f7', '#ffffff'], haze: '#c5d9e8',
    mid: ['#2f5a3c', '#3f7d4a', '#5aa05a'], pine: ['#1d3a2e', '#2b5a3c', '#3f7d4a'],
    wall: ['#b9845a', '#d9ad7c', '#946140'], roof: ['#962436', '#c83a44', '#5a1626'], roof2: ['#2c4c98', '#4271c4', '#1c2f66'],
    win: '#5a6f8a', winLit: 0, smoke: '#e8eef2', wood: ['#5c3420', '#7d4a2b', '#3d2217'],
    fg: ['#1f3d2b', '#2f5a30', '#467a36', '#66983f', '#8fb64f'], rock: ['#47444f', '#635f69', '#837d85', '#a7a0a3'],
    blossom: P.blossom, trunk: ['#3d2217', '#5c3420', '#7d4a2b'], vein: P.biolum, petals: 1, flies: 0, light: .15,
  },
  dusk: {
    sky: ['#221838', '#3d2a5e', '#6a3f78', '#b4587a', '#ec9a6a', '#f6c47e'], body: '#ffd877', bodyGlow: 'rgba(255,190,120,0.28)', bodyY: .5, stars: .5,
    cloud: ['#f6b48a', '#c47a86', '#7a4a74'],
    far: ['#4a3864', '#5e4678', '#8a5f8e'], snow: ['#d9a6b8', '#f6d0c8'], haze: '#b4708a',
    mid: ['#2a2040', '#352a4e', '#4a3a60'], pine: ['#1c1630', '#261e3c', '#3a2e52'],
    wall: ['#4a3448', '#5e4258', '#352438'], roof: ['#3a1c34', '#5a2a44', '#26121f'], roof2: ['#24203e', '#332c54', '#18142a'],
    win: '#ffc65a', winLit: .85, smoke: '#8a7090', wood: ['#2a1a26', '#3a2432', '#1c1018'],
    fg: ['#16101f', '#1f1830', '#2a2240', '#3a2f52', '#5a4870'], rock: ['#1e1828', '#2e2638', '#40364c', '#5a4e66'],
    blossom: ['#3a1a34', '#5a2848', '#8a3c62', '#b45a7e', '#d9809a', '#f0aebe'], trunk: ['#1a0f18', '#2a1824', '#3a2230'], vein: P.biolum, petals: 1, flies: .6, light: .8,
  },
  night: {
    sky: ['#0b0a1c', '#120f2c', '#1d1640', '#2a2050', '#35286a'], body: '#f2ecd0', bodyGlow: 'rgba(200,210,255,0.14)', bodyY: .2, stars: 1,
    cloud: ['#3a3466', '#2a2450', '#1d1840'],
    far: ['#1f1a3a', '#28224a', '#3a3264'], snow: ['#6a6a9a', '#9a9ac8'], haze: '#2a2450',
    mid: ['#141024', '#1a152e', '#241d3c'], pine: ['#0e0b1a', '#151126', '#1f1a34'],
    wall: ['#221a30', '#2c2240', '#18121f'], roof: ['#1a1024', '#24162e', '#100a16'], roof2: ['#141228', '#1c1a38', '#0e0c1c'],
    win: '#ffb84a', winLit: 1, smoke: '#4a4466', wood: ['#18101a', '#221626', '#100a12'],
    fg: ['#0c0a14', '#120f1e', '#1a1628', '#241e36', '#352c4c'], rock: ['#141020', '#1e182c', '#2a2238', '#3a3048'],
    blossom: ['#221428', '#341e3a', '#4a2a50', '#663a68', '#8a5082', '#a8689a'], trunk: ['#100a12', '#18101a', '#221626'], vein: P.biolum, petals: .3, flies: 1, light: 1,
  },
};
export function phaseNow(d = new Date()) {
  const h = d.getHours() + d.getMinutes() / 60;
  if (h >= 6.5 && h < 16.5) return 'day';
  if ((h >= 16.5 && h < 19.5) || (h >= 5 && h < 6.5)) return 'dusk';
  return 'night';
}

const MARGIN = 28;   // extra baked width for sway/parallax
function band(p, y0, y1, colors, x0 = 0, x1 = p.w) {
  const n = colors.length - 1;
  for (let y = y0; y < y1; y++) {
    const t = (y - y0) / Math.max(1, y1 - y0 - 1) * n; const i = Math.min(n - 1, Math.floor(t)); const f = t - i;
    for (let x = x0; x < x1; x++) p.set(x, y, bayer(x, y) < f ? colors[i + 1] : colors[i]);
  }
}
function glowSprite(r, color, steps = 4) {
  const s = r * 2 + 1; const c = makeCanvas(s, s); const x = c.getContext('2d');
  for (let i = steps; i >= 1; i--) { const rr = r * i / steps; x.globalAlpha = 0.18 + 0.12 * (steps - i); x.fillStyle = color; x.beginPath(); x.arc(r + .5, r + .5, rr, 0, Math.PI * 2); x.fill(); }
  // pixelate: snap alpha by drawing through an ImageData pass
  const d = x.getImageData(0, 0, s, s); for (let i = 3; i < d.data.length; i += 4) d.data[i] = Math.round(d.data[i] / 48) * 48; x.putImageData(d, 0, 0);
  return c;
}

export function createMenuScene(canvas) {
  const ctx = canvas.getContext('2d', { alpha: false });
  let W = 320, H = 200, scale = 3, phase = phaseNow(), pal = PHASES[phase];
  let layers = null, t = 0, camX = 0, ptrX = 0, ptrY = 0, ptrTX = 0, ptrTY = 0, alive = true;
  // pre-allocated particle pools
  const stars = [], windows = [], chimneys = [], smoke = [], petals = [], flies = [];
  for (let i = 0; i < 24; i++) smoke.push({ on: false, x: 0, y: 0, vx: 0, vy: 0, life: 0, max: 1 });
  for (let i = 0; i < 40; i++) petals.push({ x: 0, y: 0, vx: 0, vy: 0, ph: 0 });
  for (let i = 0; i < 26; i++) flies.push({ x: 0, y: 0, bx: 0, by: 0, ph: 0, sp: 0 });
  let shoot = { on: false, x: 0, y: 0, vx: 0, vy: 0, life: 0 }, shootT = 6;
  const geo = { vein: [], lantern: { x: 0, y: 0 }, tree: { x: 0, y: 0, r: 0 } };
  let glowWin = null, glowLant = null, glowFly = null, glowVein = null;
  const quality = () => (G.settings?.graphics || 'medium');
  const still = () => !!G.settings?.reduceMotion || (typeof matchMedia !== 'undefined' && matchMedia('(prefers-reduced-motion: reduce)').matches);

  function bake() {
    pal = PHASES[phase];
    const BW = W + MARGIN * 2;
    const seed = 7;
    // ---- sky ----
    const sky = new PixelCanvas(BW, H);
    const horizon = Math.round(H * .66);
    band(sky, 0, horizon, pal.sky);
    sky.rect(0, horizon, BW, H - horizon, pal.sky[pal.sky.length - 1]);
    // sun / moon
    const bx = Math.round(BW * .7), by = Math.round(H * pal.bodyY + (phase === 'dusk' ? H * .03 : 0)), br = phase === 'dusk' ? 13 : 7;
    sky.circle(bx, by, br, pal.body);
    if (phase === 'night') { sky.circle(bx + 3, by - 2, br - 1, pal.sky[1]); sky.set(bx - 4, by + 1, '#d9d2b8'); sky.set(bx - 2, by + 4, '#d9d2b8'); }
    if (phase === 'dusk') for (let y = by + 3; y <= by + br; y += 3) sky.hline(bx - br, bx + br, y, pal.sky[4]);
    // clouds (layered puffs)
    for (let i = 0; i < 7; i++) {
      const cx = Math.round(hash2(i, 3, seed) * BW), cy = Math.round(H * (.12 + hash2(i, 4, seed) * .3)), cw = 18 + Math.round(hash2(i, 5, seed) * 30);
      for (let k = 0; k < 5; k++) { const ex = cx + (k - 2) * cw / 5, ey = cy - (k === 2 ? 3 : k % 2 ? 2 : 0); sky.ellipse(ex, ey + 1, cw / 4, 3, pal.cloud[2]); }
      for (let k = 0; k < 5; k++) { const ex = cx + (k - 2) * cw / 5, ey = cy - (k === 2 ? 3 : k % 2 ? 2 : 0); sky.ellipse(ex, ey, cw / 4.6, 2.6, pal.cloud[1]); }
      for (let k = 1; k < 4; k++) { const ex = cx + (k - 2) * cw / 5, ey = cy - (k === 2 ? 4 : 3); sky.ellipse(ex, ey, cw / 6, 1.6, pal.cloud[0]); }
    }
    // stars
    stars.length = 0;
    if (pal.stars) for (let i = 0; i < 90 * pal.stars; i++) {
      const x = Math.floor(hash2(i, 11, seed) * BW), y = Math.floor(Math.pow(hash2(i, 12, seed), 1.6) * horizon * .8);
      if (Math.hypot(x - bx, y - by) < br + 4) continue;
      stars.push({ x, y, ph: hash2(i, 13, seed) * 6.28, b: hash2(i, 14, seed) > .85 });
    }
    // ---- far peaks: a pale distant range, then sharp snow-capped peaks lit from the sun side ----
    const far = new PixelCanvas(BW, H);
    const farBase = Math.round(H * .64);
    const ridge = new Int16Array(BW), owner = new Int16Array(BW);
    const back = mix(pal.far[2], pal.haze, .55);
    for (let x = 0; x < BW; x++) {
      const n = fbm(x, 20, { seed: 33, scale: 46, octaves: 3 });
      const top = Math.round(farBase - H * (.14 + n * .2));
      for (let y = top; y < farBase + 4; y++) far.set(x, y, y - top < 2 && n > .55 ? mix(pal.snow[0], back, .4) : back);
    }
    const NP = Math.max(4, Math.round(BW / 64)), peaks = [];
    for (let i = 0; i < NP; i++) {
      const px = Math.round((i + .15 + hash2(i, 61, seed) * .7) * BW / NP);
      const ph = H * (.2 + hash2(i, 62, seed) * .17), pw = BW / NP * (.62 + hash2(i, 63, seed) * .5);
      peaks.push({ x: px, h: ph, w: pw, top: 0 });
    }
    for (let x = 0; x < BW; x++) {
      let best = -1e9, who = 0;
      for (let i = 0; i < NP; i++) { const pk = peaks[i]; const v = pk.h * (1 - Math.abs(x - pk.x) / pk.w); if (v > best) { best = v; who = i; } }
      const jag = fbm(x, 9, { seed: 32, scale: 9, octaves: 2 }) * 5;
      ridge[x] = Math.round(farBase - Math.max(H * .05, best) - jag); owner[x] = who;
    }
    for (let i = 0; i < NP; i++) { const pk = peaks[i]; pk.top = ridge[Math.max(0, Math.min(BW - 1, pk.x))]; }
    const snowLine = farBase - H * .25;
    for (let x = 0; x < BW; x++) {
      const top = ridge[x], pk = peaks[owner[x]];
      const sunSide = bx >= pk.x ? 1 : -1;
      const snowD = top < snowLine ? Math.round((snowLine - top) * .45 + hash2(x, 1, 3) * 3) : 0;
      for (let y = top; y < farBase + 8; y++) {
        const d = y - top;
        // crease under the summit drifts sideways with depth -> faceted faces instead of columns
        const crease = pk.x + (y - pk.top) * .22 * (hash2(owner[x], 64, seed) < .5 ? 1 : -1);
        const lit = (x - crease) * sunSide > 0;
        let c = lit ? pal.far[2] : pal.far[1];
        if (!lit && bayer(x, y) < .35 && d > 3) c = pal.far[0];
        if (d > 30) c = bayer(x, y) < Math.min(1, (d - 30) / 24) ? pal.far[0] : c;
        if (d < snowD) c = lit ? pal.snow[1] : pal.snow[0];
        else if (d < snowD + 2 && snowD && bayer(x, y) < .5) c = lit ? pal.snow[0] : pal.far[2];
        far.set(x, y, c);
      }
    }
    // valley haze line
    for (let y = farBase - 6; y < farBase + 8; y++) for (let x = 0; x < BW; x++) if (bayer(x, y) < (y - farBase + 6) / 18 && far.opaque(x, y)) far.set(x, y, pal.haze);
    // ---- mid hills + pines + mine headframe ----
    const mid = new PixelCanvas(BW, H);
    const midBase = Math.round(H * .76);
    const hill = new Int16Array(BW);
    for (let x = 0; x < BW; x++) hill[x] = Math.round(midBase - H * (.06 + fbm(x, 3, { seed: 41, scale: 54, octaves: 3 }) * .16));
    // a raised shoulder for the headframe on the right
    // keep the headframe clear of the blossom tree on the right edge (tree x mirrors the fg layer)
    const hfX = Math.min(Math.round(BW * .86), Math.round(BW - MARGIN - W * .06) - 52);
    for (let x = 0; x < BW; x++) { const k = Math.max(0, 1 - Math.abs(x - hfX) / 46); hill[x] -= Math.round(k * k * H * .07); }
    for (let x = 0; x < BW; x++) for (let y = hill[x]; y < H; y++) mid.set(x, y, y - hill[x] < 2 ? pal.mid[2] : bayer(x, y) < .2 ? pal.mid[0] : pal.mid[1]);
    // pines
    for (let i = 0; i < BW / 5; i++) {
      const x = Math.floor(hash2(i, 21, seed) * BW); if (Math.abs(x - hfX) < 14) continue;
      const hgt = 7 + Math.floor(hash2(i, 22, seed) * 9); const base = hill[x] + 2 + Math.floor(hash2(i, 23, seed) * 6);
      for (let k = 0; k < hgt; k++) { const w = Math.floor((k + 2) / 2.2); const y = base - hgt + k; mid.hline(x - w, x + w, y, pal.pine[1]); if (w > 0) mid.set(x - w, y, pal.pine[2]); mid.set(x + w, y, pal.pine[0]); }
      mid.set(x, base, pal.wood[2]); mid.set(x, base - hgt - 1, pal.pine[2]);
    }
    // headframe (wooden A-frame tower + wheel) at the shoulder
    const hy = hill[hfX] + 1; const fw = pal.wood;
    mid.line(hfX - 7, hy, hfX - 1, hy - 22, fw[1]); mid.line(hfX + 7, hy, hfX + 1, hy - 22, fw[1]);
    mid.line(hfX - 6, hy, hfX, hy - 22, fw[0]); mid.line(hfX + 6, hy, hfX, hy - 22, fw[0]);
    for (let k = 1; k < 4; k++) mid.hline(hfX - 7 + k * 2, hfX + 7 - k * 2, hy - k * 6, fw[1]);
    mid.ring(hfX, hy - 24, 4, fw[1]); mid.set(hfX, hy - 24, fw[2]); mid.line(hfX + 4, hy - 24, hfX + 12, hy, fw[2]);
    mid.rect(hfX - 12, hy - 5, 8, 6, fw[2]); mid.poly([[hfX - 13, hy - 5], [hfX - 8, hy - 9], [hfX - 3, hy - 5]], pal.roof[2]);
    geo.lantern.x = hfX - 3; geo.lantern.y = hy - 3; mid.set(geo.lantern.x, geo.lantern.y, pal.win); mid.set(geo.lantern.x, geo.lantern.y - 1, pal.wood[2]);
    // ---- village ----
    const vil = new PixelCanvas(BW, H);
    const vBase = Math.round(H * .815);
    windows.length = 0; chimneys.length = 0;
    const vx0 = Math.round(BW * .46), vx1 = Math.round(BW * .84);
    // ground strip under houses
    for (let x = vx0 - 30; x < vx1 + 30; x++) { const k = Math.min(1, Math.min(x - vx0 + 30, vx1 + 30 - x) / 30); const top = vBase - Math.round(k * 3); for (let y = top; y < vBase + 6; y++) vil.set(x, y, y === top ? pal.fg[3] : pal.fg[2]); }
    // back row: smaller, darker houses on the slope behind -> depth instead of a single line
    {
      const bw0 = mix(pal.wall[0], pal.mid[1], .45), bw1 = mix(pal.wall[2], pal.mid[0], .45), bBase = vBase - 7;
      let bx2 = vx0 + 8, j = 0;
      while (bx2 < vx1 - 10) {
        const w = 10 + Math.floor(hash2(j, 71, seed) * 6), hh = 6 + Math.floor(hash2(j, 72, seed) * 4), top = bBase - hh, rh = 4 + (w >> 2);
        const rc = hash2(j, 73, seed) < .5 ? pal.roof : pal.roof2; const r0 = mix(rc[1], pal.mid[1], .4), r1 = mix(rc[2], pal.mid[0], .4);
        vil.rect(bx2, top, w, hh + 2, bw0); vil.vline(bx2 + w - 1, top, bBase + 1, bw1);
        if (hash2(j, 74, seed) < .5) vil.poly([[bx2 - 1, top + 1], [bx2 + w / 2, top - rh], [bx2 + w + 1, top + 1]], r0);
        else vil.poly([[bx2 - 1, top + 1], [bx2 + 2, top - rh + 2], [bx2 + w - 2, top - rh + 2], [bx2 + w + 1, top + 1]], r0);
        vil.hline(bx2 - 1, bx2 + w, top + 1, r1);
        const wx = bx2 + 2 + Math.floor(hash2(j, 75, seed) * (w - 5));
        vil.rect(wx, top + 3, 2, 2, pal.win); windows.push({ x: wx, y: top + 3, w: 2, h: 2, ph: hash2(j, 76, seed) * 6.28 });
        bx2 += w + 6 + Math.floor(hash2(j, 77, seed) * 14); j++;
      }
    }
    let x = vx0; let i = 0;
    while (x < vx1) {
      const tower = i === 3; const w = tower ? 9 : 13 + Math.floor(hash2(i, 31, seed) * 9); const hh = tower ? 26 : 8 + Math.floor(hash2(i, 32, seed) * 9);
      const roofH = tower ? 8 : 5 + Math.floor(w / 4); const top = vBase - hh; const roofC = hash2(i, 33, seed) < .5 ? pal.roof : pal.roof2;
      // walls
      for (let yy = top; yy < vBase; yy++) for (let xx = x; xx < x + w; xx++) vil.set(xx, yy, xx === x ? pal.wall[1] : xx === x + w - 1 ? pal.wall[2] : (yy - top) % 4 === 3 && !tower ? pal.wall[2] : pal.wall[0]);
      // timber frame
      if (!tower) { vil.hline(x, x + w - 1, top + 1, pal.wood[0]); vil.vline(x + Math.floor(w / 2), top + 1, vBase - 1, pal.wood[0]); }
      // roof
      const hip = !tower && w > 16 && hash2(i, 38, seed) < .6;
      if (hip) {
        // long side-facing roof: trapezoid with a lit ridge line and dark eaves
        vil.poly([[x - 2, top + 1], [x + 3, top - roofH + 3], [x + w - 3, top - roofH + 3], [x + w + 2, top + 1]], roofC[1]);
        vil.hline(x + 3, x + w - 3, top - roofH + 3, roofC[0]); vil.hline(x - 2, x + w + 1, top + 1, roofC[2]);
        for (let rx2 = x + 1; rx2 < x + w; rx2 += 3) vil.vline(rx2, top - roofH + 5, top, roofC[2]);
      } else {
        vil.poly([[x - 2, top + 1], [x + w / 2, top - roofH], [x + w + 2, top + 1]], roofC[1]);
        vil.line(x - 2, top, x + Math.floor(w / 2), top - roofH + 1, roofC[0]);
        vil.line(x + Math.ceil(w / 2), top - roofH + 1, x + w + 1, top, roofC[2]);
      }
      if (tower) { vil.rect(x + 3, top - 4, 3, 3, pal.win); windows.push({ x: x + 3, y: top - 4, w: 3, h: 3, ph: 2.1 }); }
      // chimney
      if (!tower && hash2(i, 34, seed) < .7) { const cx = x + w - 4, cy0 = top - roofH + (hip ? 0 : 2); vil.rect(cx, cy0, 2, 4, pal.wall[2]); chimneys.push({ x: cx + 1, y: cy0 - 1, ph: hash2(i, 35, seed) * 3 }); }
      // windows + door
      const nwin = tower ? 2 : 1 + Math.floor(w / 8);
      for (let k = 0; k < nwin; k++) {
        const wx = tower ? x + 3 : x + 2 + Math.floor((w - 4) * (k + .5) / nwin) - 1, wy = tower ? top + 4 + k * 8 : top + 3;
        vil.rect(wx, wy, 2, tower ? 3 : 2, pal.win); vil.set(wx, wy - 1, pal.wood[0]); vil.set(wx + 1, wy - 1, pal.wood[0]);
        windows.push({ x: wx, y: wy, w: 2, h: tower ? 3 : 2, ph: hash2(i * 7 + k, 36, seed) * 6.28 });
      }
      if (!tower) { const dx = x + 2 + (i % 2 ? w - 7 : 0); vil.rect(dx, vBase - 5, 3, 5, pal.wood[2]); vil.set(dx + 2, vBase - 3, pal.win); }
      // tree between some houses
      const gap = 3 + Math.floor(hash2(i, 37, seed) * 7);
      if (gap > 6) { const tx = x + w + Math.floor(gap / 2) + 1; vil.ellipse(tx, vBase - 9, 4, 6, pal.pine[1]); vil.ellipse(tx - 1, vBase - 11, 2, 3, pal.pine[2]); vil.vline(tx, vBase - 4, vBase, pal.wood[2]); }
      x += w + gap; i++;
    }
    // fences
    for (let fx = vx0 - 24; fx < vx0 - 4; fx += 3) { vil.vline(fx, vBase - 3, vBase, pal.wood[1]); } vil.hline(vx0 - 24, vx0 - 4, vBase - 2, pal.wood[1]);
    // ---- foreground ----
    const fg = new PixelCanvas(BW, H);
    const fgTop = new Int16Array(BW);
    for (let x2 = 0; x2 < BW; x2++) fgTop[x2] = Math.round(H * .885 - fbm(x2, 7, { seed: 51, scale: 40, octaves: 3 }) * H * .06 + Math.max(0, (BW * .3 - x2)) * .02);
    for (let x2 = 0; x2 < BW; x2++) for (let y = fgTop[x2]; y < H; y++) {
      const d = y - fgTop[x2]; let c = d < 1 ? pal.fg[4] : d < 3 ? pal.fg[3] : d < 7 ? pal.fg[2] : pal.fg[1];
      if (d > 7 && bayer(x2, y) < Math.min(1, (d - 7) / 16)) c = pal.fg[0];
      fg.set(x2, y, c);
    }
    // grass tufts + flowers
    for (let k = 0; k < BW / 3; k++) {
      const gx = Math.floor(hash2(k, 41, seed) * BW), gy = fgTop[gx];
      fg.set(gx, gy - 1, pal.fg[3]); if (hash2(k, 42, seed) < .5) { fg.set(gx - 1, gy - 2, pal.fg[4]); fg.set(gx + 1, gy - 1, pal.fg[3]); }
      if (hash2(k, 43, seed) < .18) { const fc = [P.blossom[4], P.yellow[4], '#c2ecff', P.white][k % 4]; fg.set(gx, gy - 3, phase === 'night' ? pal.fg[4] : fc); fg.set(gx, gy - 2, pal.fg[2]); }
    }
    // rock outcrop with the vein
    const rx = Math.round(BW * .56), ry = fgTop[rx] + 2;
    fg.poly([[rx - 22, ry + 6], [rx - 16, ry - 8], [rx - 6, ry - 14], [rx + 6, ry - 12], [rx + 16, ry - 4], [rx + 22, ry + 6]], pal.rock[1]);
    fg.poly([[rx - 16, ry - 8], [rx - 6, ry - 14], [rx + 6, ry - 12], [rx - 2, ry - 6], [rx - 12, ry - 3]], pal.rock[2]);
    fg.line(rx - 6, ry - 14, rx + 6, ry - 12, pal.rock[3]); fg.line(rx - 16, ry - 8, rx - 6, ry - 14, pal.rock[3]);
    fg.poly([[rx + 6, ry - 12], [rx + 16, ry - 4], [rx + 22, ry + 6], [rx + 8, ry + 6]], pal.rock[0]);
    geo.vein.length = 0;
    { let vy = ry - 9; for (let vx = rx - 15; vx < rx + 18; vx++) { const r = hash2(vx, 5, 77); if (r < .3) vy++; else if (r > .75) vy--; vy = Math.max(ry - 12, Math.min(ry + 3, vy)); if (fg.opaque(vx, vy) && fg.opaque(vx, vy + 1)) { fg.set(vx, vy, pal.vein[3]); fg.set(vx, vy + 1, pal.vein[1]); geo.vein.push(vx, vy); } } }
    // blossom tree on the right edge
    const tx = Math.round(BW - MARGIN - W * .06), ty = fgTop[Math.min(BW - 1, tx)];
    geo.tree.x = tx; geo.tree.y = ty - 52; geo.tree.r = 34;
    fg.poly([[tx - 4, ty + 2], [tx - 2, ty - 30], [tx + 3, ty - 30], [tx + 6, ty + 2]], pal.trunk[1]);
    fg.line(tx - 2, ty - 28, tx - 14, ty - 44, pal.trunk[1]); fg.line(tx - 1, ty - 28, tx - 13, ty - 44, pal.trunk[1]);
    fg.line(tx + 2, ty - 26, tx + 14, ty - 40, pal.trunk[0]); fg.vline(tx - 3, ty - 28, ty, pal.trunk[2]);
    const bl = pal.blossom;
    for (let k = 0; k < 26; k++) {
      const a = hash2(k, 51, seed) * 6.28, rr = hash2(k, 52, seed) * 30;
      const cx2 = tx + Math.cos(a) * rr * 1.25, cy2 = ty - 50 + Math.sin(a) * rr * .7, rad = 6 + hash2(k, 53, seed) * 7;
      fg.ellipse(cx2, cy2 + 1, rad, rad * .8, bl[2]);
    }
    for (let k = 0; k < 26; k++) {
      const a = hash2(k, 51, seed) * 6.28, rr = hash2(k, 52, seed) * 30;
      const cx2 = tx + Math.cos(a) * rr * 1.25, cy2 = ty - 50 + Math.sin(a) * rr * .7, rad = 6 + hash2(k, 53, seed) * 7;
      fg.ellipse(cx2 - 1, cy2 - 1, rad * .8, rad * .6, bl[3]);
      fg.ellipse(cx2 - 2, cy2 - 3, rad * .45, rad * .3, bl[4]);
    }
    fg.dither(tx - 50, ty - 90, 100, 62, bl[5], .06, true);
    fg.outline((x3, y3) => y3 < ty - 20 ? bl[1] : null);
    // ---- bake into canvases ----
    layers = { sky: sky.toCanvas(), far: far.toCanvas(), mid: mid.toCanvas(), vil: vil.toCanvas(), fg: fg.toCanvas(), BW };
    glowWin = glowSprite(5, pal.win); glowLant = glowSprite(9, '#ffb84a'); glowFly = glowSprite(3, '#d8ff8a'); glowVein = glowSprite(6, pal.vein[4]);
    // seed particles
    for (const s of smoke) s.on = false;
    for (const pt of petals) resetPetal(pt, true);
    for (const f of flies) { f.bx = MARGIN + Math.random() * W; f.by = H * (.7 + Math.random() * .25); f.ph = Math.random() * 6.28; f.sp = .6 + Math.random() * .8; f.x = f.bx; f.y = f.by; }
  }
  function resetPetal(pt, anywhere) {
    const tr = geo.tree;
    if (anywhere) { pt.x = Math.random() * (W + MARGIN * 2); pt.y = Math.random() * H; }
    else { pt.x = tr.x + (Math.random() - .5) * tr.r * 2.4; pt.y = tr.y + (Math.random() - .5) * tr.r; }
    pt.vx = -6 - Math.random() * 10; pt.vy = 5 + Math.random() * 7; pt.ph = Math.random() * 6.28;
  }

  function resize(cssW, cssH, dpr = 1) {
    const bh = Math.round(cssH * dpr), bw = Math.round(cssW * dpr);
    scale = Math.max(1, Math.floor(bh / 210)); while (scale > 1 && bw / scale < 300) scale--;
    const nw = Math.ceil(bw / scale), nh = Math.ceil(bh / scale);
    canvas.width = nw; canvas.height = nh;
    canvas.style.width = (nw * scale / dpr) + 'px'; canvas.style.height = (nh * scale / dpr) + 'px';
    if (nw !== W || nh !== H || !layers) { W = nw; H = nh; bake(); }
    ctx.imageSmoothingEnabled = false;
  }
  function pointer(nx, ny) { ptrTX = nx; ptrTY = ny; }

  function update(dt) {
    if (!alive || !layers) return;
    const calm = still(); const q = quality();
    t += dt;
    camX = calm ? 0 : Math.sin(t * 0.05) * 10;
    ptrX += (ptrTX - ptrX) * Math.min(1, dt * 2); ptrY += (ptrTY - ptrY) * Math.min(1, dt * 2);
    if (calm) return;
    // smoke
    for (let ci = 0; ci < chimneys.length; ci++) {
      const c = chimneys[ci]; c.ph += dt;
      if (c.ph > 0.9) { c.ph = Math.random() * .3; for (const s of smoke) if (!s.on) { s.on = true; s.x = c.x; s.y = c.y; s.vx = 1.5 + Math.random() * 2; s.vy = -3 - Math.random() * 2; s.life = 0; s.max = 3 + Math.random() * 2; break; } }
    }
    for (const s of smoke) if (s.on) { s.life += dt; s.x += s.vx * dt; s.y += s.vy * dt; if (s.life > s.max) s.on = false; }
    // petals
    const np = Math.round(petals.length * pal.petals * (q === 'low' ? .4 : q === 'medium' ? .7 : 1));
    for (let i = 0; i < np; i++) { const pt = petals[i]; pt.ph += dt * 2; pt.x += (pt.vx + Math.sin(pt.ph) * 6) * dt; pt.y += (pt.vy + Math.cos(pt.ph * .7) * 3) * dt; if (pt.y > H + 4 || pt.x < -4) resetPetal(pt, false); }
    // fireflies
    for (const f of flies) { f.ph += dt * f.sp; f.x = f.bx + Math.sin(f.ph * 1.3) * 10 + Math.sin(f.ph * .37) * 18; f.y = f.by + Math.cos(f.ph) * 5; }
    // shooting star
    if (phase !== 'day') {
      if (shoot.on) { shoot.life += dt; shoot.x += shoot.vx * dt; shoot.y += shoot.vy * dt; if (shoot.life > .9) shoot.on = false; }
      else if ((shootT -= dt) <= 0) { shootT = 9 + Math.random() * 14; shoot.on = true; shoot.life = 0; shoot.x = MARGIN + W * (.3 + Math.random() * .6); shoot.y = H * (.05 + Math.random() * .2); shoot.vx = -90 - Math.random() * 40; shoot.vy = 35 + Math.random() * 15; }
    }
  }

  function draw() {
    if (!alive || !layers) return;
    const L = layers; const calm = still(); const q = quality();
    const base = -MARGIN, cx = camX + ptrX * 10, cy = ptrY * 3;
    const off = k => Math.round(base - cx * k);
    ctx.globalAlpha = 1; ctx.globalCompositeOperation = 'source-over';
    ctx.drawImage(L.sky, off(0.05), Math.round(-cy * .1));
    // stars
    if (stars.length) {
      ctx.fillStyle = '#fff8ee';
      for (let i = 0; i < stars.length; i++) {
        const s = stars[i]; const a = calm ? .8 : .45 + .55 * Math.max(0, Math.sin(t * 1.7 + s.ph));
        ctx.globalAlpha = a * (phase === 'dusk' ? .7 : 1);
        const sx = s.x + off(0.05), sy = s.y + Math.round(-cy * .1);
        ctx.fillRect(sx, sy, 1, 1);
        if (s.b && a > .85) { ctx.fillRect(sx - 1, sy, 1, 1); ctx.fillRect(sx + 1, sy, 1, 1); ctx.fillRect(sx, sy - 1, 1, 1); ctx.fillRect(sx, sy + 1, 1, 1); }
      }
      ctx.globalAlpha = 1;
    }
    if (shoot.on) {
      ctx.fillStyle = '#fff8ee';
      for (let k = 0; k < 8; k++) { ctx.globalAlpha = (1 - k / 8) * (1 - shoot.life / .9); ctx.fillRect(Math.round(shoot.x - shoot.vx * k * .012 + off(0.05)), Math.round(shoot.y - shoot.vy * k * .012), 1, 1); }
      ctx.globalAlpha = 1;
    }
    ctx.drawImage(L.far, off(0.15), Math.round(-cy * .25));
    ctx.drawImage(L.mid, off(0.35), Math.round(-cy * .45));
    // headframe lantern glow
    const lo = off(0.35), lyo = Math.round(-cy * .45);
    ctx.globalCompositeOperation = 'lighter';
    ctx.globalAlpha = (pal.light * .7 + .1) * (calm ? 1 : .85 + .15 * Math.sin(t * 9) * Math.sin(t * 3.1));
    ctx.drawImage(glowLant, geo.lantern.x + lo - 9, geo.lantern.y + lyo - 9);
    ctx.globalCompositeOperation = 'source-over'; ctx.globalAlpha = 1;
    // smoke (behind village roofs is fine — drawn between mid and village)
    const vo = off(0.6), vyo = Math.round(-cy * .7);
    ctx.fillStyle = pal.smoke;
    for (const s of smoke) if (s.on) { const k = s.life / s.max; ctx.globalAlpha = (1 - k) * .55; const sz = 1 + Math.floor(k * 3); ctx.fillRect(Math.round(s.x + vo - sz / 2), Math.round(s.y + vyo), sz, sz); }
    ctx.globalAlpha = 1;
    ctx.drawImage(L.vil, vo, vyo);
    // window light
    if (pal.winLit > 0) {
      ctx.globalCompositeOperation = 'lighter';
      for (let i = 0; i < windows.length; i++) {
        const w = windows[i]; const f = calm ? 1 : .8 + .2 * Math.sin(t * 2.3 + w.ph) * Math.sin(t * 5.1 + w.ph * 2);
        ctx.globalAlpha = pal.winLit * .55 * f; ctx.drawImage(glowWin, w.x + vo - 5 + (w.w >> 1), w.y + vyo - 5 + (w.h >> 1));
      }
      ctx.globalCompositeOperation = 'source-over'; ctx.globalAlpha = 1;
    }
    const fo = off(1);
    ctx.drawImage(L.fg, fo, 0);
    // vein pulse
    const vp = calm ? .6 : .5 + .5 * Math.sin(t * 1.6);
    ctx.globalCompositeOperation = 'lighter';
    const vn = geo.vein.length;
    if (vn) {
      ctx.globalAlpha = .25 + .35 * vp; ctx.drawImage(glowVein, geo.vein[vn >> 1 & ~1] + fo - 6, geo.vein[(vn >> 1 & ~1) + 1] - 6);
      ctx.fillStyle = P.biolum[5];
      for (let i = 0; i < vn; i += 2) { const k = (i / vn * 6.28 - t * 2) % 6.28; const a = Math.max(0, Math.cos(k)); if (a < .7) continue; ctx.globalAlpha = (a - .7) * 3 * (.4 + .6 * vp); ctx.fillRect(geo.vein[i] + fo, geo.vein[i + 1], 1, 1); }
    }
    // fireflies
    if (pal.flies > 0) {
      const nf = Math.round(flies.length * pal.flies * (q === 'low' ? .4 : 1));
      for (let i = 0; i < nf; i++) {
        const f = flies[i]; const a = calm ? .7 : Math.max(0, Math.sin(f.ph * 2.1)) ;
        if (a < .05) continue;
        const x = Math.round(f.x + off(0.9)), y = Math.round(f.y);
        ctx.globalAlpha = a * .5; ctx.drawImage(glowFly, x - 3, y - 3);
        ctx.globalAlpha = a; ctx.fillStyle = '#f4ffb0'; ctx.fillRect(x, y, 1, 1);
      }
    }
    ctx.globalCompositeOperation = 'source-over';
    // petals
    if (pal.petals > 0) {
      const np = Math.round(petals.length * pal.petals * (q === 'low' ? .4 : q === 'medium' ? .7 : 1));
      for (let i = 0; i < np; i++) {
        const pt = petals[i]; const x = Math.round(pt.x + fo), y = Math.round(pt.y);
        ctx.globalAlpha = phase === 'night' ? .55 : .95; ctx.fillStyle = (i & 1) ? pal.blossom[5] : pal.blossom[4];
        if ((pt.ph | 0) & 1) ctx.fillRect(x, y, 2, 1); else { ctx.fillRect(x, y, 1, 1); ctx.fillRect(x + 1, y + 1, 1, 1); }
      }
    }
    ctx.globalAlpha = 1;
  }
  return {
    resize, update, draw, pointer,
    get phase() { return phase; },
    setPhase(p) { if (PHASES[p] && p !== phase) { phase = p; if (layers) bake(); } },
    dispose() { alive = false; layers = null; canvas.width = canvas.height = 1; },
  };
}
