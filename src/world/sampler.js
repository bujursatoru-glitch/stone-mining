// Dev-only sampler map: ?dev=sampler:<style>[:common]
// Lays out every terrain of a style as overlapping patches (to show edges/transitions/walls/liquids)
// and every prop of the style's atlas group (optionally also props:common) on a grid.
import { TERRAIN_LIST } from './terrain.js';
import { PROPS } from '../data/props.js';

export function samplerDef(style, withCommon = false) {
  const names = TERRAIN_LIST.filter(t => t && t.id && t.id.startsWith(style + '.')).map(t => t.id.slice(style.length + 1));
  const base = names.find(n => !/wall|cliff|water|lava|abyss|starwater|quicksand|oasis/.test(n)) || names[0] || 'floor';
  const props = Object.keys(PROPS).filter(id => PROPS[id].group === 'zone:' + style || (withCommon && PROPS[id].group === 'props:common'));
  const cols = 8, cellW = 7, cellH = 6;
  const propRows = Math.ceil(props.length / cols);
  const patchW = 12, patchH = 10, patchCols = 4;
  const patchRows = Math.ceil(names.length / patchCols);
  const w = Math.max(cols * cellW + 4, patchCols * patchW + 4);
  const h = patchRows * patchH + propRows * cellH + 8;
  const grid = Array.from({ length: h }, () => Array(w).fill(base));
  // terrain patches: blob of terrain n in each cell, plus a thin strip of the next terrain to show 3-way joins
  names.forEach((n, i) => {
    const cx = 2 + (i % patchCols) * patchW, cy = 2 + Math.floor(i / patchCols) * patchH;
    for (let y = 1; y < patchH - 1; y++) for (let x = 1; x < patchW - 1; x++) {
      const dx = (x - patchW / 2) / (patchW / 2 - 1), dy = (y - patchH / 2) / (patchH / 2 - 1);
      if (dx * dx + dy * dy < 0.9 || (y === 2 && x > 2 && x < 6)) grid[cy + y][cx + x] = n;
    }
    const m = names[(i + 1) % names.length];
    for (let y = 3; y < 6; y++) for (let x = patchW - 5; x < patchW - 2; x++) grid[cy + y][cx + x] = m;
  });
  const rows = grid.map(r => r.map(n => String.fromCharCode(48 + Math.max(0, names.indexOf(n)) + (names.indexOf(n) > 9 ? 7 : 0))).join(''));
  const key = {}; names.forEach((n, i) => { key[String.fromCharCode(48 + i + (i > 9 ? 7 : 0))] = n; });
  const top = 2 + patchRows * patchH + 2;
  const placed = props.map((id, i) => [id, 3 + (i % cols) * cellW, top + 3 + Math.floor(i / cols) * cellH]);
  return { id: 'sampler:' + style, style, w, h, rows, key, props: placed, spawns: { default: [Math.floor(w / 2), top - 1] }, weather: false, sampler: true };
}
