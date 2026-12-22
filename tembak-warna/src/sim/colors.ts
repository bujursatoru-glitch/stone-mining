// Paint colours as pigment bitmasks: a mix is the union of its two base paints.
export const MERAH = 1;
export const KUNING = 2;
export const BIRU = 4;
export type Base = 1 | 2 | 4;
export type Pig = 1 | 2 | 3 | 4 | 5 | 6;
export type Shape = 'segitiga' | 'lingkaran' | 'persegi';

export const BASES: readonly Base[] = [MERAH, KUNING, BIRU];
export const ALL_PIGS: readonly Pig[] = [1, 2, 4, 3, 6, 5];

export const PIG_NAME: Record<Pig, string> = {
  1: 'Merah', 2: 'Kuning', 4: 'Biru', 3: 'Oranye', 6: 'Hijau', 5: 'Ungu',
};
export const PIG_HEX: Record<Pig, string> = {
  1: '#ff2b45', 2: '#ffd60a', 4: '#1d6bff', 3: '#ff7a00', 6: '#12c25b', 5: '#9b3dff',
};
export const BASE_SHAPE: Record<Base, Shape> = { 1: 'segitiga', 2: 'lingkaran', 4: 'persegi' };

/** Base paints in a colour, in button order. */
export const recipe = (p: Pig): Base[] => BASES.filter(b => (p & b) !== 0);
export const shapesOf = (p: Pig): Shape[] => recipe(p).map(b => BASE_SHAPE[b]);
export const isMix = (p: Pig): boolean => recipe(p).length === 2;

const LETTER: Record<string, Pig> = { m: 1, k: 2, b: 4, o: 3, h: 6, u: 5 };
export const pigFromLetter = (c: string): Pig | null => LETTER[c] ?? null;
