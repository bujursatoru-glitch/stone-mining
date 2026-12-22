import type { LevelDef, WorldId } from '../sim/level.ts';

export const LEVEL_COUNT = 12;
export const worldOf = (level: number): WorldId => (level <= 4 ? 1 : level <= 8 ? 2 : 3);

export interface WorldMeta { id: WorldId; name: string; levels: { id: number; name: string; boss: boolean }[]; note: string }
/** Enough to draw the level menu without loading the worlds themselves. */
export const WORLDS: readonly WorldMeta[] = [
  { id: 1, name: 'Taman Kota', note: 'Merah, kuning, biru, oranye', levels: [{ id: 1, name: 'Gerbang Taman', boss: false }, { id: 2, name: 'Air Mancur', boss: false }, { id: 3, name: 'Taman Bermain', boss: false }, { id: 4, name: 'Sarang Merpati', boss: true }] },
  { id: 2, name: 'Pasar Malam', note: 'Ditambah hijau', levels: [{ id: 5, name: 'Lorong Lampu', boss: false }, { id: 6, name: 'Kios Kaki Lima', boss: false }, { id: 7, name: 'Bianglala', boss: false }, { id: 8, name: 'Panggung Lampion', boss: true }] },
  { id: 3, name: 'Pabrik Abu', note: 'Ditambah ungu', levels: [{ id: 9, name: 'Gudang Peti', boss: false }, { id: 10, name: 'Jalur Pipa', boss: false }, { id: 11, name: 'Ruang Tungku', boss: false }, { id: 12, name: 'Kantor Mandor', boss: true }] },
];

const loaders: Record<WorldId, () => Promise<{ LEVELS: LevelDef[] }>> = {
  1: () => import('./world1.ts'),
  2: () => import('./world2.ts'),
  3: () => import('./world3.ts'),
};

export async function loadLevel(id: number): Promise<LevelDef> {
  if (id === 0) return (await import('./tutorial.ts')).TUTORIAL;
  const { LEVELS } = await loaders[worldOf(id)]();
  const def = LEVELS.find(l => l.id === id);
  if (!def) throw new Error(`Level ${id} tidak ada`);
  return def;
}
