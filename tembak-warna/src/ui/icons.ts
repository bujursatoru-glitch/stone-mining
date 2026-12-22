import { BASE_SHAPE, PIG_HEX, recipe, type Base, type Pig } from '../sim/colors.ts';

const PATH = {
  segitiga: '<path d="M12 3.2 21.4 20H2.6Z"/>',
  lingkaran: '<circle cx="12" cy="12" r="9"/>',
  persegi: '<rect x="3.6" y="3.6" width="16.8" height="16.8"/>',
} as const;

/** Paint symbol: the shape is the information, the fill repeats it. */
export const symbol = (b: Base, fill = PIG_HEX[b]): string =>
  `<svg class="sim" viewBox="0 0 24 24" aria-hidden="true" fill="${fill}" stroke="#fff" stroke-width="2.4" stroke-linejoin="round">${PATH[BASE_SHAPE[b]]}</svg>`;
export const symbols = (p: Pig): string => recipe(p).map(b => symbol(b)).join('');

const line = (d: string): string => `<svg class="ik" viewBox="0 0 24 24" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round">${d}</svg>`;
export const icon = {
  heart: '<svg class="hati" viewBox="0 0 24 24" aria-hidden="true"><path d="M12 21C5 15.4 2.4 12 2.4 8.3A5 5 0 0 1 12 6.4a5 5 0 0 1 9.6 1.9C21.6 12 19 15.4 12 21Z"/></svg>',
  pause: line('<path d="M8 5v14M16 5v14"/>'),
  lock: line('<rect x="5" y="11" width="14" height="9" rx="2"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>'),
  back: line('<path d="M15 5l-7 7 7 7"/>'),
  crown: line('<path d="M4 18h16M4 15l-1-8 5 4 4-6 4 6 5-4-1 8Z"/>'),
  drop: '<svg class="ik" viewBox="0 0 24 24" aria-hidden="true" fill="currentColor"><path d="M12 2.5c4 5.2 6.5 8.4 6.5 12a6.5 6.5 0 0 1-13 0c0-3.6 2.5-6.8 6.5-12Z"/></svg>',
  arrow: '<svg class="panah" viewBox="0 0 24 24" aria-hidden="true"><path d="M12 2 21 20 12 15.5 3 20Z"/></svg>',
  phone: line('<rect x="2.5" y="7" width="19" height="10" rx="2"/><path d="M18.5 12h.01"/>'),
  jump: line('<path d="M12 15V4M7 9l5-5 5 5M5 20h14"/>'),
  dodge: line('<path d="M19.5 12a7.5 7.5 0 1 1-2.4-5.5M19.5 3v4.5H15"/>'),
  brush: line('<path d="M20 4 11 13M11 13c-3-1-5.5.5-6 3.5-.2 1.500-1 2.500-2 3 4 .8 8 0 9-3 .4-1.300 0-2.500-1-3.500Z"/>'),
  drops: '<svg class="tetes" viewBox="0 0 24 24" aria-hidden="true"><path d="M12 2.500c4 5.200 6.500 8.400 6.500 12a6.500 6.500 0 0 1-13 0c0-3.600 2.500-6.800 6.500-12Z"/></svg>',
  run: line('<path d="M4 7l6 5-6 5M12 7l6 5-6 5"/>'),
  guns: [
    line('<path d="M3 8h13l5 2v3h-9l-1 6H6l1-6H3Z"/>'),
    line('<path d="M4 9h9v3H9l-1 7H5l1-7H4Z"/><path d="M16 8l5-3M16 10.5h5M16 13l5 3"/>'),
    line('<circle cx="16" cy="9" r="5"/><path d="M16 14l-1 2h2ZM12 12l-8 7"/>'),
  ],
};
