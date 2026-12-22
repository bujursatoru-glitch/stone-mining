import { DEFAULT_LOOK, type Look } from '../view/rona-shape.ts';

export interface Outfit { id: string; name: string; note: string; need: number; look: Look }
/** Outfits change nothing but the clothes. `need` = drops collected over all levels. */
export const OUTFITS: readonly Outfit[] = [
  { id: 'hujan', name: 'Jas Hujan', note: 'Seragam juru warna kota.', need: 0, look: DEFAULT_LOOK },
  { id: 'kebun', name: 'Tukang Kebun', note: 'Caping lebar dari Gerbang Taman.', need: 4, look: { ...DEFAULT_LOOK, coat: '#7fb35a', trim: '#4a3524', pants: '#5b4a3a', badge: '#f6dfa4', hat: 'caping' } },
  { id: 'pasar', name: 'Anak Pasar', note: 'Topi pet dan jaket malam.', need: 9, look: { ...DEFAULT_LOOK, coat: '#5b3f8c', trim: '#201a33', pants: '#2b2634', badge: '#ffcf73', hat: 'pet' } },
  { id: 'pabrik', name: 'Kru Pabrik', note: 'Helm dan rompi terang.', need: 16, look: { ...DEFAULT_LOOK, coat: '#f08a24', trim: '#3d3a3a', pants: '#40566b', badge: '#f4f1e8', hat: 'helm' } },
  { id: 'abu', name: 'Teman Kelabu', note: 'Dijahit dari abu yang sudah jinak.', need: 24, look: { ...DEFAULT_LOOK, coat: '#8b8e94', trim: '#4d5057', pants: '#5c5f66', badge: '#d5d7db', hat: 'ember' } },
  { id: 'emas', name: 'Juru Warna Emas', note: 'Untuk yang mengumpulkan semua tetes.', need: 36, look: { ...DEFAULT_LOOK, coat: '#e8b23c', trim: '#6e2f20', pants: '#4a2f3a', badge: '#fff6dc', hat: 'ember' } },
];
export const outfit = (id: string): Outfit => OUTFITS.find(o => o.id === id) ?? OUTFITS[0]!;
