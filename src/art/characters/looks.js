// Character looks: player customization options + NPC art specs.
// resolveLook(look) / npcSpec(id) produce the "spec" consumed by the painters.
import { SKINS, BLUSH, HAIR_COLORS, hairRamp, ramp, eyeRamp, M } from './palettes.js';
import { NPCS } from '../../data/npcs.js';

const nm = (id, en) => ({ id, en });

// Player hair styles (sprite + portrait painters implement every key).
export const HAIR_STYLES = [
  { key: 'short',     name: nm('Pendek Acak', 'Messy Short') },
  { key: 'spiky',     name: nm('Jabrik', 'Spiky') },
  { key: 'bob',       name: nm('Bob Poni', 'Bob with Bangs') },
  { key: 'ponytail',  name: nm('Kuncir Kuda', 'Ponytail') },
  { key: 'long',      name: nm('Panjang Terurai', 'Long & Loose') },
  { key: 'twintails', name: nm('Kuncir Dua', 'Twin Tails') },
  { key: 'braid',     name: nm('Kepang Samping', 'Side Braid') },
  { key: 'bun',       name: nm('Sanggul', 'Top Bun') },
];

// Miner outfits. Colours are base tones; ramps are generated (hue-shifted).
export const OUTFITS = [
  { key: 'classic', name: nm('Penambang Klasik', 'Classic Miner'), swatch: '#4a6aa8',
    shirt: '#4a6aa8', pants: '#7a5a46', accent: '#e8a83c', shoes: '#5e3a2a', belt: '#8a5432',
    sleeves: 'rolled', scarf: true, collar: 'round', strap: null, coat: null, apron: null, vest: null, hood: false, trim: null },
  { key: 'explorer', name: nm('Penjelajah Lumut', 'Moss Explorer'), swatch: '#5f7a3a',
    shirt: '#e2cfa0', pants: '#7a6448', accent: '#c83a44', shoes: '#3d2a20', belt: '#5c3420',
    sleeves: 'long', scarf: true, collar: 'v', strap: '#7d4a2b', coat: '#5f7a3a', apron: null, vest: null, hood: false, trim: null },
  { key: 'forge', name: nm('Celemek Tempa', 'Forge Apron'), swatch: '#8a5232',
    shirt: '#e6dcc6', pants: '#3e3a4e', accent: '#c0673a', shoes: '#2e2228', belt: '#5c3420',
    sleeves: 'rolled', scarf: false, collar: 'v', strap: null, coat: null, apron: '#8a5232', vest: null, hood: false, trim: null },
  { key: 'warden', name: nm('Penjaga Kristal', 'Crystal Warden'), swatch: '#2f7f86',
    shirt: '#2f7f86', pants: '#28304e', accent: '#e8c45c', shoes: '#22202c', belt: '#3d2a20',
    sleeves: 'long', scarf: false, collar: 'high', strap: null, coat: '#2f7f86', apron: null, vest: null, hood: false, trim: '#e8c45c' },
  { key: 'dusk', name: nm('Penyelam Senja', 'Dusk Delver'), swatch: '#6a3c78',
    shirt: '#6a3c78', pants: '#2c2c40', accent: '#f08aa0', shoes: '#26202e', belt: '#3a2a3a',
    sleeves: 'long', scarf: false, collar: 'round', strap: '#3a2a3a', coat: null, apron: null, vest: null, hood: true, trim: null },
];

export const SKIN_OPTIONS = SKINS.map((r, i) => ({ id: i, color: r.b, name: [nm('Pualam', 'Porcelain'), nm('Langsat', 'Fair'), nm('Sawo Muda', 'Warm Tan'), nm('Zaitun', 'Olive'), nm('Sawo Matang', 'Brown'), nm('Cokelat Tua', 'Deep')][i] }));

// Public options for the character-creation UI. Look values are indices.
export const LOOK_OPTIONS = {
  hair: HAIR_STYLES.map((h, i) => ({ id: i, key: h.key, name: h.name })),
  hairColor: HAIR_COLORS.map((h, i) => ({ id: i, key: h.key, name: h.name, color: h.base })),
  outfit: OUTFITS.map((o, i) => ({ id: i, key: o.key, name: o.name, color: o.swatch })),
  skin: SKIN_OPTIONS,
};
export const DEFAULT_LOOK = { hair: 0, hairColor: 0, outfit: 0, skin: 2 };

const BUILDS = {
  average:    { tw: 10, th: 7, leg: 3, waist: 0, hunch: 0, arm: 2 },
  sturdy:     { tw: 12, th: 7, leg: 3, waist: 0, hunch: 0, arm: 2 },
  slim:       { tw: 10, th: 7, leg: 3, waist: 1, hunch: 0, arm: 2 },
  slim_young: { tw: 10, th: 6, leg: 2, waist: 0, hunch: 0, arm: 2 },
  slim_tall:  { tw: 10, th: 8, leg: 4, waist: 1, hunch: 0, arm: 2 },
  old_broad:  { tw: 12, th: 7, leg: 2, waist: 0, hunch: 1, arm: 2 },
};

const clampI = (v, n, d) => (Number.isInteger(v) && v >= 0 && v < n) ? v : d;
export function normLook(look) {
  const l = look || {};
  return {
    hair: clampI(l.hair, HAIR_STYLES.length, 0), hairColor: clampI(l.hairColor, HAIR_COLORS.length, 0),
    outfit: clampI(l.outfit, OUTFITS.length, 0), skin: clampI(l.skin, SKINS.length, 2),
  };
}
export const lookKey = l => { const n = normLook(l); return `${n.hair}.${n.hairColor}.${n.outfit}.${n.skin}`; };

function outfitSpec(o) {
  return {
    shirt: ramp(o.shirt), pants: ramp(o.pants), accent: ramp(o.accent), shoes: ramp(o.shoes), belt: ramp(o.belt),
    sleeves: o.sleeves, scarf: !!o.scarf, collar: o.collar, strap: o.strap ? ramp(o.strap) : null,
    coat: o.coat ? ramp(o.coat) : null, apron: o.apron ? ramp(o.apron) : null, vest: o.vest ? ramp(o.vest) : null,
    hood: !!o.hood, trim: o.trim ? ramp(o.trim) : null, skirt: o.skirt ? ramp(o.skirt) : null, dress: !!o.dress,
  };
}

// Player spec from a save look.
export function resolveLook(look) {
  const l = normLook(look); const o = OUTFITS[l.outfit];
  const eyeBase = ['#5a3420', '#3a3a7a', '#7a2a2a', '#6a4a10', '#4a4a6a', '#8a2a5a', '#1f6a5a', '#4a2a8a'][l.hairColor];
  return {
    id: 'player', skin: SKINS[l.skin], blush: BLUSH[l.skin], hair: hairRamp(HAIR_COLORS[l.hairColor].base),
    hairStyle: HAIR_STYLES[l.hair].key, eye: eyeRamp(eyeBase), lash: ['bob', 'ponytail', 'long', 'twintails', 'braid', 'bun'].includes(HAIR_STYLES[l.hair].key),
    build: BUILDS.average, acc: {}, work: 'write', ...outfitSpec(o),
  };
}

// NPC art specs (personality -> silhouette). Base data lives in src/data/npcs.js.
const NPC_ART = {
  edda: { hairStyle: 'braid', lash: true, build: 'sturdy', work: 'hammer', hairColor: '#8a2c22',
    outfit: { shirt: '#d2ad80', pants: '#4a4048', accent: '#c0673a', shoes: '#3a2420', belt: '#3d2217', sleeves: 'rolled', apron: '#5a3422', collar: 'v' },
    acc: { goggles: true, gloves: '#5c3420' } },
  niko: { hairStyle: 'spiky', lash: false, build: 'slim_young', work: 'map',
    outfit: { shirt: '#4271c4', pants: '#c9a870', accent: '#e8665a', shoes: '#5a3420', belt: '#7d4a2b', sleeves: 'long', scarf: true, strap: '#8f5a2e', collar: 'round', shorts: true },
    acc: { satchel: '#a0663a' } },
  sera: { hairStyle: 'bob', lash: true, build: 'slim', work: 'tend',
    outfit: { shirt: '#ecdcb4', pants: '#4f8a3e', accent: '#f0aebe', shoes: '#5a3a26', belt: '#3e6a30', sleeves: 'short', dress: true, skirt: '#58a052', collar: 'round' },
    acc: { sunhat: true, flower: '#f0aebe' } },
  bram: { hairStyle: 'bald', lash: false, build: 'old_broad', work: 'sweep',
    outfit: { shirt: '#5e5870', pants: '#6a4630', accent: '#c4894f', shoes: '#2a1e1e', belt: '#3d2217', sleeves: 'long', collar: 'round', vest: '#7d5236' },
    acc: { helmet: true, beard: true } },
  wira: { hairStyle: 'tied', lash: false, build: 'average', work: 'polish',
    outfit: { shirt: '#7a2234', pants: '#3a3040', accent: '#f2cd4c', shoes: '#2a1e1a', belt: '#5c3420', sleeves: 'rolled', vest: '#c08a24', collar: 'v', sash: '#7a2234' },
    acc: { pouch: true, earring: true } },
  ilse: { hairStyle: 'bun', lash: true, build: 'slim_tall', work: 'write',
    outfit: { shirt: '#e8e0ec', pants: '#2c2a3a', accent: '#c8a0e8', shoes: '#2a2232', belt: '#2a2638', sleeves: 'long', coat: '#4c4670', collar: 'high', dress: true, skirt: '#3e3860', trim: '#d4b0f0' },
    acc: { glasses: true, hairpin: true } },
  mara: { hairStyle: 'ponytail', lash: true, build: 'average', work: 'survey',
    outfit: { shirt: '#e2cfa0', pants: '#6a5038', accent: '#d9603a', shoes: '#3a2418', belt: '#5c3420', sleeves: 'long', coat: '#3a7a48', strap: '#7d4a2b', collar: 'v', scarf: false },
    acc: { bandana: '#d9a43a', satchel: '#8f5a2e' } },
};
const specCache = new Map();
export function npcSpec(id) {
  let s = specCache.get(id); if (s) return s;
  const data = NPCS[id]; const art = NPC_ART[id];
  if (!data || !art) return resolveLook(DEFAULT_LOOK);
  const lk = data.look || {};
  const o = art.outfit;
  s = {
    id, skin: SKINS[Math.min(SKINS.length - 1, lk.skin ?? 2)], blush: BLUSH[Math.min(BLUSH.length - 1, lk.skin ?? 2)],
    hair: hairRamp(art.hairColor || lk.hair || '#3a2a20'), hairStyle: art.hairStyle, eye: eyeRamp(lk.eyes || '#3a2a20'), lash: art.lash,
    build: BUILDS[art.build] || BUILDS.average, work: art.work,
    acc: { ...art.acc, gloves: art.acc.gloves ? ramp(art.acc.gloves) : null, satchel: art.acc.satchel ? ramp(art.acc.satchel) : null,
      bandana: art.acc.bandana ? ramp(art.acc.bandana) : null, flower: art.acc.flower || null },
    ...outfitSpec(o), shorts: !!o.shorts, sash: o.sash ? ramp(o.sash) : null,
  };
  specCache.set(id, s); return s;
}
export const NPC_ART_IDS = Object.keys(NPC_ART);
export { M };
