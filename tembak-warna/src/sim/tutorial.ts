import type { Pig } from './colors.ts';
import type { Sim } from './game.ts';
import { TANK } from './game.ts';
import { TUTORIAL_POINTS } from '../data/tutorial.ts';
import type { Enemy } from './enemies.ts';

export type TutorKeys = 'gerak' | 'bidik' | 'lompat' | 'hindar' | 'cat1' | 'cat2' | 'cat3' | 'campur';
export interface TutorStep { id: string; title: string; desk: string; hp: string; keys: TutorKeys[] }

export const TUTOR_STEPS: readonly TutorStep[] = [
  { id: 'gerak', title: 'Jalan ke lingkaran', desk: 'Pakai W A S D untuk bergerak dan mouse untuk melihat.', hp: 'Geser jempol kiri untuk bergerak, jempol kanan untuk melihat.', keys: ['gerak'] },
  { id: 'tembak', title: 'Tembak papan segitiga', desk: 'Arahkan bidikan ke papan, lalu tahan klik kiri.', hp: 'Arahkan bidikan ke papan. Tembakan keluar sendiri.', keys: ['bidik'] },
  { id: 'lantai', title: 'Warnai lantai, lalu injak', desk: 'Tembak lantai di dekatmu. Berdiri di atas cat mengisi ulang tangki.', hp: 'Lihat ke lantai dan tahan tombol tembak. Berdiri di atas cat mengisi ulang tangki.', keys: ['bidik'] },
  { id: 'lincah', title: 'Lompat, lalu berguling', desk: 'Tekan Spasi untuk melompat. Tekan C atau klik kanan untuk berguling menghindar.', hp: 'Ketuk tombol panah atas untuk melompat, lalu tombol panah melingkar untuk berguling.', keys: ['lompat', 'hindar'] },
  { id: 'warna', title: 'Papan persegi butuh biru', desk: 'Simbol di atas papan menunjukkan catnya. Tekan 3, lalu tembak.', hp: 'Simbol di atas papan menunjukkan catnya. Ketuk tombol persegi.', keys: ['cat3'] },
  { id: 'campur', title: 'Dua simbol, dua cat', desk: 'Tekan 1 lalu 2 dengan cepat untuk meracik oranye.', hp: 'Ketuk segitiga lalu lingkaran dengan cepat untuk meracik oranye.', keys: ['campur'] },
  { id: 'lawan', title: 'Luluhkan 3 Kelabu', desk: 'Cocokkan simbolnya. Warna yang salah membuat mereka kebal dan lebih cepat 3 detik.', hp: 'Cocokkan simbolnya. Warna yang salah membuat mereka kebal dan lebih cepat 3 detik.', keys: [] },
];

/** Seven steps, each finished by actually doing the thing it teaches. */
export class Tutorial {
  index = -1;
  marker: { x: number; z: number } | null = null;
  private readonly sim: Sim;
  private t = 0;
  private wait = 0;
  private board: Enemy | null = null;
  private refilled = 0;
  private spawned = 0;
  jumped = false;
  rolled = false;

  constructor(sim: Sim) { this.sim = sim; }

  get step_(): TutorStep | null { return TUTOR_STEPS[this.index] ?? null; }

  private at(i: number): { x: number; z: number } { return TUTORIAL_POINTS[i]!; }

  private go(i: number): void {
    const sim = this.sim;
    this.index = i; this.t = 0; this.marker = null;
    sim.emit({ t: 'tutor', step: i });
    const put = (n: number, pig: Pig): void => { this.board = sim.spawn('papan', pig, this.at(n)); };
    switch (TUTOR_STEPS[i]?.id) {
      // the first board stands in plain sight from the start: eager players may shoot it right away
      case 'gerak': this.marker = this.at(0); put(1, 1); break;
      case 'tembak': break;
      case 'lantai': sim.tanks = [TANK * 0.45, TANK * 0.45, TANK * 0.45]; this.refilled = 0; break;
      case 'lincah': this.jumped = this.rolled = false; break;
      case 'warna': put(2, 4); break;
      case 'campur': put(3, 3); break;
      case 'lawan': this.spawned = 0; break;
      default: sim.finishArea();
    }
  }

  step(dt: number): void {
    const sim = this.sim, p = sim.player;
    sim.flow.target(p.x, p.z);
    if (this.index >= TUTOR_STEPS.length) return;
    if (this.index < 0) { this.wait += dt; if (this.wait > 0.5) this.go(0); return; }
    this.t += dt;
    let ok = false;
    switch (TUTOR_STEPS[this.index]!.id) {
      case 'gerak': ok = Math.hypot(p.x - this.marker!.x, p.z - this.marker!.z) < 1.5; break;
      case 'tembak': case 'warna': case 'campur': ok = !!this.board?.dead; break;
      case 'lantai':
        if (sim.refilling) this.refilled += dt;
        ok = this.refilled > 0.7;
        break;
      case 'lincah':
        if (!p.grounded && p.vy > 0) this.jumped = true;
        if (p.roll > 0) this.rolled = true;
        ok = this.jumped && this.rolled && p.grounded && p.roll <= 0;
        break;
      case 'lawan': {
        const order: Pig[] = [2, 1, 3];
        if (this.spawned < 3 && sim.enemies.length === 0) sim.spawn('kelabu', order[this.spawned++]!, this.at(4 + (this.spawned % 2)));
        ok = this.spawned === 3 && sim.enemies.length === 0;
        break;
      }
    }
    if (ok) this.go(this.index + 1);
  }
}
