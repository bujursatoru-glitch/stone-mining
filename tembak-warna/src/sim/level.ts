import type { Pig } from './colors.ts';

export type EnemyKind = 'kelabu' | 'pelompat' | 'tameng' | 'bunglon' | 'papan';
export type BossKind = 'merpati' | 'lampion' | 'mandor';
export type WorldId = 1 | 2 | 3;

/**
 * Area map, one character per 2 m cell, top row = north:
 *  . floor   # building   b crate (1.1 m)   B stall/container (2.4 m)   O landmark (1.6 m)
 *  1 raised deck (1.05 m)   s stairs up to a deck   t tree   l lamp
 *  x enemy spawn   I entrance   G exit (on an edge)
 * Waves: "Km Pk Tó": kind letter K/P/T/B + colour letter m k b o h u, or ? for any level colour.
 */
export interface AreaDef { map: string; waves: string[]; boss?: BossKind }

export interface LevelDef {
  id: number;
  world: WorldId;
  name: string;
  colors: Pig[];
  areas: AreaDef[];
  /** One line shown at the start of the level. */
  hint: string;
}
