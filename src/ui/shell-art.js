// UI shell art: paints the pixel-art 9-slice frames, button plates and surface textures
// used by css/ui.css, and publishes them as CSS custom properties on <html>:
//   --sf-<kind>    url(...) at 3x     --sf-<kind>-2  url(...) at 2x     --sf-<kind>-n  slice (1x px)
//   --pat-<kind>   tiling surface texture (3x), --pat-<kind>-2 (2x)
// Frames come from the ART icons sprites `ui:frame_wood|parch|slate|gold` when present
// (contract: 3px corners at 1x); otherwise they are painted here. Idempotent.
import { G } from '../G.js';
import { PixelCanvas, makeCanvas } from '../art/pixel.js';
import { P } from '../art/palette.js';

let installed = false;

function scaledURL(src, s) {
  const c = makeCanvas(src.width * s, src.height * s); const x = c.getContext('2d');
  x.imageSmoothingEnabled = false; x.drawImage(src, 0, 0, c.width, c.height); return c.toDataURL();
}
// Ring painter: fn(d, side, x, y) -> colour|null, where d = distance to the outer edge and
// side = 't'|'l'|'b'|'r' (nearest edge). Pixels with d >= depth stay transparent (centre).
function ring(w, h, depth, fn) {
  const p = new PixelCanvas(w, h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const dt = y, dl = x, db = h - 1 - y, dr = w - 1 - x; const d = Math.min(dt, dl, db, dr);
    if (d >= depth) continue;
    const side = d === dt ? 't' : d === dl ? 'l' : d === db ? 'b' : 'r';
    const c = fn(d, side, x, y, { dt, dl, db, dr }); if (c) p.set(x, y, c);
  }
  return p;
}
const cornerCut = (x, y, w, h, k) => { const cx = Math.min(x, w - 1 - x), cy = Math.min(y, h - 1 - y); return cx + cy < k; };

function woodFrame(ramp = P.wood, rivet = P.gold) {
  const W = 12, p = ring(W, W, 5, (d, side, x, y) => {
    if (cornerCut(x, y, W, W, 1)) return null;
    const lit = side === 't' || side === 'l';
    if (d === 0) return P.ink;
    if (d === 1) return lit ? ramp[5] : ramp[2];
    if (d === 2) return lit ? ramp[4] : ramp[3];
    if (d === 3) return (x + y) % 5 === 0 ? ramp[2] : ramp[3];
    return lit ? P.ink : ramp[1];       // recessed inner edge
  });
  // rounded outer corners + brass rivets
  for (const [x, y] of [[1, 1], [W - 2, 1], [1, W - 2], [W - 2, W - 2]]) p.set(x, y, P.ink);
  for (const [x, y] of [[2, 2], [W - 4, 2], [2, W - 4], [W - 4, W - 4]]) { p.rect(x, y, 2, 2, rivet[3]); p.set(x, y, rivet[5]); p.set(x + 1, y + 1, rivet[1]); }
  return p;
}
function parchFrame() {
  const c = P.parchment, W = 12;
  const p = ring(W, W, 5, (d, side, x, y) => {
    if (cornerCut(x, y, W, W, 1)) return null;
    if (d === 0) return c[0];
    if (d === 1) return side === 'b' || side === 'r' ? c[1] : c[2];
    if (d === 2) return c[3];
    if (d === 3) return (x * 3 + y) % 7 === 0 ? c[3] : c[4];
    return c[4];
  });
  for (const [x, y] of [[1, 1], [W - 2, 1], [1, W - 2], [W - 2, W - 2]]) p.set(x, y, c[0]);
  // copper corner caps
  for (const [x, y, fx, fy] of [[1, 1, 1, 1], [W - 2, 1, -1, 1], [1, W - 2, 1, -1], [W - 2, W - 2, -1, -1]]) {
    p.set(x + fx, y, P.copper[3]); p.set(x, y + fy, P.copper[3]); p.set(x + fx, y + fy, P.copper[4]); p.set(x + 2 * fx, y, P.copper[2]); p.set(x, y + 2 * fy, P.copper[2]);
  }
  return p;
}
function slateFrame() {
  const W = 8;
  return ring(W, W, 3, (d, side, x, y) => {
    if (cornerCut(x, y, W, W, 1)) return null;
    if (d === 0) return P.ink;
    if (d === 1) return side === 't' ? '#5d5078' : side === 'l' ? '#4b4064' : side === 'b' ? '#191422' : '#221b2e';
    return side === 't' || side === 'l' ? '#191422' : '#3a3150';
  });
}
function goldFrame() { return woodFrame(P.gold, P.biolum); }
// Vein frame: slate with a glowing teal inner line (selected / focused cards).
function veinFrame() {
  const W = 8, v = P.biolum;
  return ring(W, W, 3, (d, side, x, y) => {
    if (cornerCut(x, y, W, W, 1)) return null;
    if (d === 0) return P.ink;
    if (d === 1) return side === 't' || side === 'l' ? v[5] : v[4];
    return v[2];
  });
}
// Button plates. Normal: 12x14 with a 2px plank lip (slice t2 r2 b4 l2).
// Pressed: 12x12, no lip, inverted bevel (slice 2). The CSS shifts the face down by the lip.
function plate(col, pressed) {
  const W = 12, H = pressed ? 12 : 14, p = new PixelCanvas(W, H);
  const faceB = pressed ? H - 1 : H - 3;        // last row of the face (before the lip)
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const cx = Math.min(x, W - 1 - x);
    if (cx === 0 && (y === 0 || y === H - 1)) continue;          // rounded corners
    let c = null;
    if (y === 0 || y === H - 1 || x === 0 || x === W - 1) c = P.ink;
    else if (y > faceB) c = y === H - 2 ? col.lip2 : col.lip;    // plank side
    else if (pressed) c = (y === 1 || x === 1) ? col.lip : (y === faceB - 0 || x === W - 2) ? col.hiSide : null;
    else if (y === 1) c = col.hi;
    else if (x === 1) c = col.hiSide;
    else if (x === W - 2 || y === faceB) c = col.lo;
    if (c) p.set(x, y, c);
  }
  if (!pressed) { p.set(1, 1, col.hiSide); p.set(W - 2, faceB, col.lip); }
  return p;
}
const PLATES = {
  wood:    { hi: P.wood[5], hiSide: P.wood[4], lo: P.wood[2], lip: P.wood[1], lip2: P.wood[0] },
  primary: { hi: '#fff0b0', hiSide: '#ffd877', lo: '#b87a22', lip: '#8a5a1a', lip2: '#5c3a10' },
  danger:  { hi: P.red[5], hiSide: P.red[4], lo: P.red[2], lip: P.red[1], lip2: P.red[0] },
  ghost:   { hi: '#6a5c8a', hiSide: '#54476e', lo: '#241d31', lip: '#1d1728', lip2: '#120e19' },
  vein:    { hi: P.biolum[5], hiSide: P.biolum[4], lo: P.biolum[1], lip: P.biolum[1], lip2: P.biolum[0] },
};
// Tiling textures (8x8 or 16x16): slate speckle, wood grain, parchment fibre.
function patSlate() {
  const p = new PixelCanvas(16, 16); p.rect(0, 0, 16, 16, '#211a2c');
  const pts = [[1, 2], [6, 1], [11, 4], [14, 9], [3, 11], [9, 13], [12, 14], [5, 6]];
  for (const [x, y] of pts) p.set(x, y, '#2a2238');
  for (const [x, y] of [[8, 8], [2, 14], [13, 1]]) p.set(x, y, '#1a1424');
  return p;
}
function patWood(base) {
  const p = new PixelCanvas(16, 8); p.rect(0, 0, 16, 8, base[3]);
  for (let x = 0; x < 16; x++) { if ((x * 7) % 11 < 3) p.set(x, 2, base[2]); if ((x * 5) % 13 < 2) p.set(x, 5, base[4]); }
  p.set(4, 3, base[2]); p.set(12, 6, base[2]);
  return p;
}
function patParch() {
  const c = P.parchment, p = new PixelCanvas(16, 16); p.rect(0, 0, 16, 16, c[4]);
  for (const [x, y] of [[2, 3], [9, 1], [13, 7], [5, 10], [11, 13], [1, 14], [7, 6]]) p.set(x, y, c[3]);
  for (const [x, y] of [[4, 5], [14, 12], [10, 9]]) p.set(x, y, c[5]);
  return p;
}

function atlasFrame(name) {
  const A = G.atlas; const s = A?.get?.(name); if (!s) return null;
  const c = makeCanvas(s.w, s.h); const x = c.getContext('2d'); x.imageSmoothingEnabled = false;
  x.drawImage(s.img, s.sx, s.sy, s.w, s.h, 0, 0, s.w, s.h); return c;
}

export function installShellArt() {
  if (installed || typeof document === 'undefined') return; installed = true;
  const root = document.documentElement.style;
  const put = (kind, canvas, slice) => {
    root.setProperty('--sf-' + kind, `url(${scaledURL(canvas, 3)})`);
    root.setProperty('--sf-' + kind + '-2', `url(${scaledURL(canvas, 2)})`);
    root.setProperty('--sf-' + kind + '-n', String(slice));
  };
  const frames = { wood: woodFrame, parch: parchFrame, slate: slateFrame, gold: goldFrame };
  for (const k in frames) {
    const art = atlasFrame('ui:frame_' + k);
    if (art && art.width >= 7 && art.height >= 7) put(k, art, 3);
    else put(k, frames[k]().toCanvas(), k === 'slate' ? 3 : 5);
  }
  put('vein', veinFrame().toCanvas(), 3);
  for (const k in PLATES) {
    root.setProperty('--bp-' + k, `url(${scaledURL(plate(PLATES[k], false).toCanvas(), 3)})`);
    root.setProperty('--bp-' + k + '-2', `url(${scaledURL(plate(PLATES[k], false).toCanvas(), 2)})`);
    root.setProperty('--bpp-' + k, `url(${scaledURL(plate(PLATES[k], true).toCanvas(), 3)})`);
    root.setProperty('--bpp-' + k + '-2', `url(${scaledURL(plate(PLATES[k], true).toCanvas(), 2)})`);
  }
  const pats = { slate: patSlate(), wood: patWood(P.wood), parch: patParch() };
  for (const k in pats) { const c = pats[k].toCanvas(); root.setProperty('--pat-' + k, `url(${scaledURL(c, 3)})`); root.setProperty('--pat-' + k + '-2', `url(${scaledURL(c, 2)})`); }
  document.documentElement.classList.add('shell-art');
}
