// Character-creation helpers: look options + a live preview canvas.
// Prefers the character art module (rig.js `LOOK_OPTIONS` / `previewCanvas`, or looks.js
// `LOOK_OPTIONS`); falls back to a small built-in chibi painter so the creator always works.
import { PixelCanvas } from '../art/pixel.js';
import { P } from '../art/palette.js';
import { shade } from '../art/color.js';

const nm = (id, en) => ({ id, en });
const FALLBACK = {
  hair: [nm('Pendek Acak', 'Messy Short'), nm('Jabrik', 'Spiky'), nm('Bob Poni', 'Bob with Bangs'), nm('Kuncir Kuda', 'Ponytail'), nm('Panjang', 'Long')].map((name, id) => ({ id, name })),
  hairColor: [['#3d2217', nm('Cokelat Gelap', 'Dark Brown')], ['#1e1a2a', nm('Hitam', 'Black')], ['#a0663a', nm('Kastanye', 'Chestnut')], ['#e0b073', nm('Pirang Madu', 'Honey Blonde')], ['#c83a44', nm('Merah Bata', 'Brick Red')], ['#4a6aa8', nm('Biru Senja', 'Dusk Blue')], ['#cfc7c4', nm('Perak', 'Silver')]].map(([color, name], id) => ({ id, color, name })),
  outfit: [['#4a6aa8', nm('Penambang Klasik', 'Classic Miner')], ['#5f7a3a', nm('Penjelajah Lumut', 'Moss Explorer')], ['#8a5232', nm('Celemek Tempa', 'Forge Apron')], ['#2f7f86', nm('Penjaga Kristal', 'Crystal Warden')]].map(([color, name], id) => ({ id, color, name })),
  skin: P.skin.slice(1).reverse().map((c, i) => ({ id: i, color: c, name: [nm('Pualam', 'Porcelain'), nm('Langsat', 'Fair'), nm('Sawo Muda', 'Warm Tan'), nm('Sawo Matang', 'Brown'), nm('Cokelat Tua', 'Deep')][i] })),
};
let mods = null;
async function loadMods() {
  if (mods) return mods;
  const rig = await import('../art/characters/rig.js').catch(() => null);
  const looks = await import('../art/characters/looks.js').catch(() => null);
  mods = { rig, looks }; return mods;
}
// -> { hair:[{id,name,color?}], hairColor:[...], outfit:[...], skin:[...] }
export async function getLookOptions() {
  const { rig, looks } = await loadMods();
  const src = rig?.LOOK_OPTIONS || looks?.LOOK_OPTIONS;
  const out = {};
  for (const k of ['hair', 'hairColor', 'outfit', 'skin']) {
    const v = src?.[k];
    if (Array.isArray(v) && v.length) out[k] = v.map((o, i) => (o && typeof o === 'object') ? { id: o.id ?? i, name: o.name || nm(String(i + 1), String(i + 1)), color: o.color || o.swatch || null } : { id: i, name: nm(String(o), String(o)), color: null });
    else if (typeof v === 'number' && v > 0) out[k] = Array.from({ length: v }, (_, i) => ({ id: i, name: nm(String(i + 1), String(i + 1)), color: FALLBACK[k][i]?.color || null }));
    else out[k] = FALLBACK[k];
  }
  out.fromArt = !!src;
  return out;
}
export function normalizeLook(look, opts) {
  const l = { hair: 0, hairColor: 0, outfit: 0, skin: 2, ...(look || {}) };
  for (const k of ['hair', 'hairColor', 'outfit', 'skin']) { const n = opts[k].length; l[k] = ((l[k] | 0) % n + n) % n; }
  return l;
}
// Preview canvas for a look (dir: 'down'|'right'|'up'|'left'). Returns an HTMLCanvasElement (1x) or null.
export async function lookPreview(look, dir = 'down', frame = 0, opts = null) {
  const { rig } = await loadMods();
  if (typeof rig?.previewCanvas === 'function') {
    // rig signature: previewCanvas(look, anim, dir, frame, scale) -> cached canvas (do not mutate)
    try { const c = await rig.previewCanvas(look, 'idle', dir, frame, 1); if (c && c.width) return c.toCanvas ? c.toCanvas() : c; } catch (_) { /* fall back */ }
  }
  return paintChibi(look, dir, frame, opts || await getLookOptions()).toCanvas();
}

// --- fallback chibi (24 x 32, feet at the bottom) ---------------------------------------
function paintChibi(look, dir, frame, opts) {
  const flip = dir === 'left'; if (flip) dir = 'right';
  const p = new PixelCanvas(24, 32);
  const l = normalizeLook(look, opts);
  const skin = opts.skin[l.skin]?.color || P.skin[4];
  const hairC = opts.hairColor[l.hairColor]?.color || '#3d2217';
  const cloth = opts.outfit[l.outfit]?.color || '#4a6aa8';
  const sk = [shade(skin, -.35), skin, shade(skin, .18)];
  const hr = [shade(hairC, -.45), shade(hairC, -.15), hairC, shade(hairC, .3)];
  const cl = [shade(cloth, -.4), cloth, shade(cloth, .25)];
  const side = dir === 'right' || dir === 'left', back = dir === 'up';
  const bob = frame % 2;
  const cx = 12, top = 3 + bob;
  // legs + boots
  p.rect(9, 26, 2, 4, '#5a3a2e'); p.rect(13, 26, 2, 4, '#5a3a2e'); p.rect(8, 29, 3, 2, '#3d2217'); p.rect(13, 29, 3, 2, '#3d2217');
  // body
  p.rect(7, 18 + bob, 10, 9 - bob, cl[1]); p.rect(7, 18 + bob, 2, 9 - bob, cl[2]); p.rect(15, 18 + bob, 2, 9 - bob, cl[0]);
  p.rect(7, 24, 10, 1, '#7d4a2b'); p.set(12, 24, P.gold[4]);
  // arms
  if (!side) { p.rect(5, 19 + bob, 2, 6, cl[1]); p.rect(17, 19 + bob, 2, 6, cl[0]); p.rect(5, 25 + bob, 2, 1, sk[1]); p.rect(17, 25 + bob, 2, 1, sk[0]); }
  else { p.rect(11, 19 + bob, 3, 6, cl[0]); p.rect(11, 25 + bob, 3, 1, sk[1]); }
  // head
  p.ellipse(cx - .5, top + 7, 7, 7, sk[1]); p.rect(6, top + 9, 12, 4, sk[1]);
  p.set(6, top + 10, sk[0]); p.set(17, top + 10, sk[0]);
  // hair back / top
  p.ellipse(cx - .5, top + 5, 7.5, 5.5, hr[2]);
  const style = l.hair % 5;
  if (style === 4 || style === 2) { p.rect(4, top + 6, 3, style === 4 ? 12 : 7, hr[1]); p.rect(17, top + 6, 3, style === 4 ? 12 : 7, hr[1]); }
  if (style === 3 && !side) { p.rect(17, top + 4, 3, 9, hr[1]); p.set(18, top + 13, hr[0]); }
  if (style === 3 && side) { p.rect(4, top + 4, 3, 10, hr[1]); }
  if (style === 1) for (const x of [6, 9, 12, 15]) { p.set(x, top - 1, hr[2]); p.set(x + 1, top, hr[2]); }
  if (back) { p.ellipse(cx - .5, top + 8, 7, 6, hr[2]); p.line(9, top + 3, 10, top + 9, hr[1]); p.line(14, top + 3, 13, top + 9, hr[1]); }
  else {
    // face: bangs + eyes
    const bang = style === 2 ? 4 : 3;
    p.rect(5, top + 1, 14, bang, hr[2]); for (let x = 6; x < 18; x += 3) p.set(x, top + 1 + bang, hr[1]);
    p.set(8, top + 1, hr[3]); p.set(9, top + 1, hr[3]); p.set(10, top + 2, hr[3]);
    const ex = side ? [14] : [8, 14];
    for (const x of ex) { p.rect(x, top + 8, 2, 3, '#2c2440'); p.set(x, top + 8, '#fff8ee'); p.set(x + 1, top + 10, '#4271c4'); }
    if (!side) { p.set(7, top + 11, '#e8a0a0'); p.set(16, top + 11, '#e8a0a0'); p.set(11, top + 12, sk[0]); p.set(12, top + 12, sk[0]); }
    else p.set(17, top + 11, sk[0]);
  }
  // scarf
  p.rect(7, 17 + bob, 10, 2, P.gold[3]); p.set(8, 17 + bob, P.gold[5]);
  const out = p.outline(P.ink);
  return flip ? out.flipX() : out;
}
