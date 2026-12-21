// Per-zone visual profiles: darkness colour for caves/mines, colour grade (High only),
// vignette tint and the ambient motes each place breathes (Brief §2/§6, PRD zone list).
// Rates are particles per second at High quality; the particle system scales them.
//
// ambient entries: { type, rate, when?: 'day'|'night'|'any', seasons?: [0..3], opts? }
export const ZONE_FX = {
  greenhaven: {
    dark: '#3a3452', grade: { color: '#ffd9a0', a: 0.11 }, vignette: '#160e22', glint: '#fff4c0', beams: 0.8,
    ambient: [
      { type: 'petal', rate: 0.9, when: 'day', seasons: [0] },
      { type: 'mote', rate: 0.7, when: 'day', seasons: [0, 1], opts: { color: '#fff0a8' } },
      { type: 'leaf', rate: 1.1, when: 'any', seasons: [2], opts: { palette: 'autumn' } },
      { type: 'leaf', rate: 0.25, when: 'day', seasons: [1] },
      { type: 'firefly', rate: 0.55, when: 'night', seasons: [1, 2] },
    ],
    mine: [{ type: 'mote', rate: 0.6, opts: { color: '#d8c8a8' } }],
  },
  home: {
    dark: '#3e3040', grade: { color: '#ffcf90', a: 0.1 }, vignette: '#1a0e16',
    ambient: [{ type: 'mote', rate: 0.35, when: 'any', opts: { color: '#f6e2b8' } }],
  },
  mosslight: {
    dark: '#2a3e40', grade: { color: '#a8f0c0', a: 0.12 }, vignette: '#08140f', glint: '#c8ffe0', beams: 1.2,
    ambient: [
      { type: 'leaf', rate: 0.7, when: 'any' },
      { type: 'mote', rate: 0.8, when: 'day', opts: { color: '#e4f8a0' } },
      { type: 'firefly', rate: 1.6, when: 'night' },
      { type: 'firefly', rate: 0.25, when: 'day' },
      { type: 'spore', rate: 0.3, when: 'any', opts: { color: '#9af0c8' } },
    ],
    mine: [{ type: 'mote', rate: 0.5, opts: { color: '#c8e8b0' } }, { type: 'spore', rate: 0.35, opts: { color: '#7ef0c8' } }],
  },
  emberdeep: {
    dark: '#4c2c24', grade: { color: '#ffa070', a: 0.14 }, vignette: '#1e0806', glint: '#ffd890',
    ambient: [
      { type: 'ember', rate: 2.6, when: 'any' },
      { type: 'ash', rate: 1.4, when: 'any' },
    ],
    mine: [{ type: 'ember', rate: 1.4 }, { type: 'ash', rate: 0.8 }],
  },
  sunscar: {
    dark: '#48302e', grade: { color: '#ffc480', a: 0.13 }, vignette: '#1e0e0a', glint: '#fff0b0',
    ambient: [
      { type: 'mote', rate: 0.6, when: 'day', opts: { color: '#f0d8a0' } },
      { type: 'firefly', rate: 0.2, when: 'night', opts: { color: '#ffd890' } },
    ],
    mine: [{ type: 'mote', rate: 0.7, opts: { color: '#e8c890' } }],
    sand: 0.25,
  },
  frostglass: {
    dark: '#2e3c5c', grade: { color: '#b4dcff', a: 0.13 }, vignette: '#0a1020', glint: '#e8f8ff',
    ambient: [{ type: 'sparkle', rate: 0.5, when: 'any', opts: { color: '#d8f4ff', ground: true } }],
    mine: [{ type: 'sparkle', rate: 0.5, opts: { color: '#bfe8ff', ground: true } }, { type: 'mote', rate: 0.3, opts: { color: '#d0e8ff' } }],
    snow: 0.35,
  },
  verdant: {
    dark: '#1e3c46', grade: { color: '#80f0d8', a: 0.14 }, vignette: '#04141a', glint: '#b0fff0',
    ambient: [
      { type: 'spore', rate: 2.4, when: 'any' },
      { type: 'firefly', rate: 0.7, when: 'any', opts: { color: '#60e0ff' } },
    ],
    mine: [{ type: 'spore', rate: 1.2 }],
  },
  starfall: {
    dark: '#302652', grade: { color: '#c8a8ff', a: 0.14 }, vignette: '#0a0618', glint: '#f0e0ff',
    ambient: [
      { type: 'star', rate: 1.8, when: 'any' },
      { type: 'mote', rate: 0.5, when: 'any', opts: { color: '#c9a6f2' } },
    ],
    mine: [{ type: 'star', rate: 0.9 }],
    shootingStars: true,
  },
  veinbelow: {
    dark: '#3c1c32', grade: { color: '#ff90b0', a: 0.14 }, vignette: '#160410', glint: '#ffc0d8',
    ambient: [
      { type: 'mote', rate: 1.4, when: 'any', opts: { color: '#ff6aa8', glow: true } },
      { type: 'ash', rate: 0.6, when: 'any', opts: { color: '#5a3048' } },
    ],
    mine: [{ type: 'mote', rate: 0.9, opts: { color: '#ff5a8a', glow: true } }],
  },
};
export const DEFAULT_FX = { dark: '#322a3e', grade: null, vignette: '#120a1a', glint: '#ffffff', ambient: [], mine: [{ type: 'mote', rate: 0.5 }] };
export function zoneFx(zone) {
  if (!zone) return DEFAULT_FX;
  const id = typeof zone.id === 'string' ? zone.id : '';
  if (id === 'home' || zone.def?.interior) return ZONE_FX.home;
  const style = zone.style || zone.def?.style || id;
  return ZONE_FX[style] || ZONE_FX[id.split(':')[1]] || DEFAULT_FX;
}

// Fallback lights for emissive terrain when the art module did not declare `light` on it.
export const TERRAIN_LIGHT_FALLBACK = {
  lava: { r: 44, color: '#ff6a24', intensity: 0.85, flicker: 0.12 },
  starwater: { r: 34, color: '#b890ff', intensity: 0.5, flicker: 0.05 },
  vein: { r: 30, color: '#ff4a8a', intensity: 0.45, flicker: 0.08 },
  crystal_floor: { r: 26, color: '#40ffb0', intensity: 0.25, flicker: 0 },
};

// Lantern tint by level (Basic -> Bright -> Deepglow -> Starfinder).
export const LANTERN_COLORS = ['#ffc888', '#ffe0a8', '#d4f0ff', '#e8dcff'];
