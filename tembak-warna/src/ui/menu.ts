import { WORLDS } from '../data/levels.ts';
import { dataAsText, dataCount } from '../platform/data.ts';
import { decodeProgress, encodeProgress, isDone, isOpen, nextLevel, type Progress, type Settings } from '../platform/store.ts';
import type { Pig } from '../sim/colors.ts';
import { PIG_HEX } from '../sim/colors.ts';
import { WEAPONS } from '../sim/game.ts';
import { icon } from './icons.ts';

export interface MenuHooks {
  play(level: number): void;
  resume(): void;
  retryArea(): void;
  restart(): void;
  toTitle(): void;
  settings(): Settings;
  progress(): Progress;
  setSettings(s: Settings): void;
  setProgress(p: Progress): void;
  sound(k: 'tap' | 'back' | 'ok'): void;
}
export interface Result { level: number; time: number; wrong: number; deaths: number; best: number | null; weapon: number | null; storageOk: boolean }

export const clock = (s: number): string => `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, '0')}`;
const CHIP: Pig[] = [1, 2, 4, 3, 6, 2, 3, 1, 5, 4, 6, 5];

export class Menu {
  readonly el: HTMLElement;
  private readonly on: MenuHooks;
  private back: (() => void) | null = null;
  open: string | null = null;

  constructor(parent: HTMLElement, on: MenuHooks) {
    this.on = on;
    this.el = document.createElement('div');
    this.el.id = 'menu'; this.el.hidden = true;
    parent.append(this.el);
    addEventListener('keydown', e => { if (e.code === 'Escape' && this.back && !e.repeat) { e.preventDefault(); e.stopImmediatePropagation(); this.on.sound('back'); this.back(); } }, true);
  }

  private show(name: string, html: string, back: (() => void) | null, acts: Record<string, (b: HTMLElement) => void>): void {
    this.open = name; this.back = back;
    this.el.hidden = false; this.el.innerHTML = html;
    this.el.querySelectorAll<HTMLElement>('[data-do]').forEach(b => b.addEventListener('click', () => { const k = b.dataset.do!; this.on.sound(k === 'kembali' ? 'back' : 'tap'); if (k === 'kembali') back?.(); else acts[k]?.(b); }));
    this.el.querySelector<HTMLElement>('.utama, .kini')?.focus({ preventScroll: true });
  }
  close(): void { this.open = null; this.back = null; this.el.hidden = true; this.el.innerHTML = ''; }

  title(): void {
    const p = this.on.progress(), n = nextLevel(p), fresh = !p.tutorial && !isDone(p, 1), all = isDone(p, 12);
    const letters = ([['W', 1], ['A', 3], ['R', 2], ['N', 6], ['A', 4]] as [string, Pig][]).map(([c, q]) => `<i style="--c:${PIG_HEX[q]}">${c}</i>`).join('');
    this.show('judul', `<div class="layar judul"><h1 class="logo" aria-label="Tembak Warna"><span>TEMBAK</span><span>${letters}</span></h1>
      <div><p>Kota ini jadi abu-abu. Racik catmu, cocokkan simbolnya, dan kembalikan warnanya.</p><div class="bawah">
        <button class="tbl utama" data-do="main">${fresh ? 'Mulai main' : all ? 'Main lagi' : `Lanjut level ${n}`}</button>
        <button class="tbl" data-do="level">Pilih level</button><button class="tbl" data-do="setelan">Pengaturan</button></div></div></div>`, null, {
      main: () => (all ? this.levels() : this.on.play(fresh ? 0 : n)),
      level: () => this.levels(),
      setelan: () => this.settings(() => this.title()),
    });
  }

  levels(): void {
    const p = this.on.progress(), kini = nextLevel(p);
    const html = WORLDS.map(w => `<section><h2>${w.name}</h2><p>${w.note}</p><div class="kisi">${w.levels.map(l => {
      const open = isOpen(p, l.id), done = isDone(p, l.id);
      return `<button class="kartulevel ${l.id === kini && !done ? 'kini' : ''}" data-do="main" data-id="${l.id}" ${open ? '' : 'disabled'} ${done ? `style="--c:${PIG_HEX[CHIP[l.id - 1]!]}"` : ''}>
        <span class="warna">${l.id}${l.boss ? icon.crown : ''}</span><span class="nama">${l.name}<small>${done ? `Terbaik ${clock(p.best[String(l.id)]!)}` : open ? 'Belum diwarnai' : 'Terkunci'}</small></span></button>`;
    }).join('')}</div></section>`).join('');
    this.show('level', `<div class="layar kertas"><header class="kepala"><button class="bulat" data-do="kembali" aria-label="Kembali">${icon.back}</button><h1>Pilih level</h1><button class="tbl" data-do="latihan" style="margin-left:auto">Tutorial</button></header><div class="dunia">${html}</div></div>`, () => this.title(), {
      main: b => this.on.play(Number(b.dataset.id)), latihan: () => this.on.play(0),
    });
  }

  pause(level: string): void {
    this.show('jeda', `<div class="layar gelap"><div class="panel"><h1>Jeda</h1><p>${level}</p><div class="aksi"><button class="tbl utama" data-do="lanjut">Lanjut main</button><button class="tbl" data-do="ulang">Ulangi level</button><button class="tbl" data-do="setelan">Pengaturan</button><button class="tbl" data-do="keluar">Ke menu utama</button></div></div></div>`, () => this.on.resume(), {
      lanjut: () => this.on.resume(), ulang: () => this.on.restart(), keluar: () => this.on.toTitle(), setelan: () => this.settings(() => this.pause(level)),
    });
  }

  lose(area: number, tip: string): void {
    this.show('kalah', `<div class="layar gelap"><div class="panel"><h1>Hatimu habis</h1><p>${tip}</p><div class="aksi"><button class="tbl utama" data-do="ulang">Ulangi area ${area}</button><button class="tbl" data-do="keluar">Ke menu utama</button></div></div></div>`, null, {
      ulang: () => this.on.retryArea(), keluar: () => this.on.toTitle(),
    });
  }

  win(r: Result): void {
    const last = r.level === 12, w = r.weapon !== null ? WEAPONS[r.weapon]! : null, record = r.best !== null && r.time < r.best;
    this.show('tamat', `<div class="layar gelap"><div class="panel"><h1>${r.level === 0 ? 'Tutorial selesai' : last ? 'Seluruh kota berwarna' : `Level ${r.level} tamat`}</h1>
      ${r.level === 0 ? '<p>Gerbang Taman menunggu. Cocokkan simbol, warnai lantai, dan jaga hatimu.</p>' : `<div class="angka"><div style="--c:var(--biru)"><b>${clock(r.time)}</b><span>${record ? 'Waktu, rekor baru' : r.best !== null ? `Waktu, terbaik ${clock(r.best)}` : 'Waktu'}</span></div><div style="--c:var(--merah)"><b>${r.wrong}</b><span>Warna salah</span></div><div style="--c:var(--kuning)"><b>${r.deaths}</b><span>Ulang area</span></div></div>`}
      ${w ? `<div class="hadiah">${icon.guns[r.weapon!]}<div><b>Senjata baru: ${w.name}</b><br>${w.note} Ganti dengan Q, roda mouse, atau tombol senjata.</div></div>` : ''}
      ${last ? '<p>Taman, pasar, dan pabrik sudah hidup lagi. Terima kasih sudah bermain.</p>' : ''}
      ${r.storageOk ? '' : '<p><b>Browser ini menolak menyimpan data.</b> Salin kode cadangan di Pengaturan sebelum menutup tab.</p>'}
      <div class="aksi">${last ? '<button class="tbl utama" data-do="level">Pilih level</button>' : `<button class="tbl utama" data-do="lanjut">Level ${r.level + 1}</button>`}<button class="tbl" data-do="ulang">Ulangi</button><button class="tbl" data-do="keluar">Ke menu utama</button></div></div></div>`, null, {
      lanjut: () => this.on.play(r.level + 1), ulang: () => this.on.restart(), keluar: () => this.on.toTitle(), level: () => this.levels(),
    });
  }

  crash(): void {
    this.show('gangguan', `<div class="layar gelap"><div class="panel"><h1>Ada gangguan</h1><p>Game berhenti karena kesalahan. Level yang sudah tamat tetap tersimpan.</p><div class="aksi"><button class="tbl utama" data-do="muat">Muat ulang</button></div></div></div>`, null, { muat: () => location.reload() });
  }

  settings(back: () => void): void {
    const s = this.on.settings();
    const sw = (k: keyof Settings, label: string, note = ''): string => `<label class="baris2"><span>${label}${note ? `<small>${note}</small>` : ''}</span><input type="checkbox" class="sakelar" id="s-${k}" data-k="${k}" ${s[k] ? 'checked' : ''}></label>`;
    const sl = (k: keyof Settings, label: string, min: number, max: number, step: number): string => `<label class="baris2"><span>${label}</span><input type="range" id="s-${k}" data-k="${k}" min="${min}" max="${max}" step="${step}" value="${s[k]}"></label>`;
    this.show('setelan', `<div class="layar kertas"><header class="kepala"><button class="bulat" data-do="kembali" aria-label="Kembali">${icon.back}</button><h1>Pengaturan</h1></header><div class="setelan">
      <section><h2>Kontrol</h2>${sl('sens', 'Kecepatan bidik', 0.3, 2.5, 0.05)}${sw('assist', 'Bantuan bidik')}${sw('autofire', 'Tembak otomatis di HP', 'Menembak saat bidikan mengenai musuh dan warnanya cocok.')}${sw('invertY', 'Balik arah atas-bawah')}${sw('lefty', 'Tata letak kidal', 'Menukar sisi tombol sentuh.')}${sl('btn', 'Ukuran tombol sentuh', 0.8, 1.35, 0.05)}</section>
      <section><h2>Aksesibilitas</h2>${sw('pattern', 'Mode simbol', 'Cat di lantai dan dinding bermotif simbol, tanda musuh lebih besar.')}${sw('mono', 'Tampilan hitam-putih')}${sw('slowmix', 'Racik santai', 'Musuh melambat selama kamu meracik.')}${sw('shake', 'Guncangan layar')}${sw('flash', 'Kilatan layar')}</section>
      <section><h2>Suara dan gambar</h2>${sl('music', 'Musik', 0, 1, 0.05)}${sl('sfx', 'Efek suara', 0, 1, 0.05)}<div class="baris2"><span>Kualitas gambar<small>Berlaku mulai level berikutnya.</small></span><div class="pilih">${(['auto', 'rendah', 'tinggi'] as const).map(q => `<button data-do="q" data-q="${q}" aria-pressed="${s.quality === q}">${q[0]!.toUpperCase() + q.slice(1)}</button>`).join('')}</div></div></section>
      <section><h2>Data</h2><div class="baris2"><span>Kode cadangan<small>Pindahkan progres ke browser lain.</small></span><button class="tbl" data-do="kode">Buka</button></div><div class="baris2"><span>Data permainan<small>${dataCount()} catatan di browser ini, tanpa data pribadi.</small></span><button class="tbl" data-do="data">Salin</button></div><p class="kabar" id="kabar" role="status"></p></section></div></div>`, back, {
      q: b => { this.on.setSettings({ ...this.on.settings(), quality: b.dataset.q as Settings['quality'] }); this.el.querySelectorAll('[data-q]').forEach(x => x.setAttribute('aria-pressed', String(x === b))); },
      kode: () => this.backup(() => this.settings(back)),
      data: () => { const k = this.el.querySelector('#kabar')!; void copy(dataAsText()).then(ok => { k.textContent = ok ? 'Data permainan tersalin.' : 'Browser menolak menyalin.'; }); },
    });
    this.el.querySelectorAll<HTMLInputElement>('[data-k]').forEach(i => i.addEventListener('input', () => {
      this.on.setSettings({ ...this.on.settings(), [i.dataset.k!]: i.type === 'checkbox' ? i.checked : Number(i.value) });
    }));
  }

  private backup(back: () => void): void {
    this.show('kode', `<div class="layar kertas"><header class="kepala"><button class="bulat" data-do="kembali" aria-label="Kembali">${icon.back}</button><h1>Kode cadangan</h1></header><div class="setelan">
      <section><h2>Simpan progres ini</h2><p>Salin kode ini dan simpan di tempat aman.</p><textarea id="keluar" readonly></textarea><p style="margin-top:12px"><button class="tbl" data-do="salin">Salin kode</button></p></section>
      <section><h2>Pakai kode lain</h2><p>Progres di browser ini akan diganti.</p><textarea id="masuk" placeholder="TW1.…" spellcheck="false" autocapitalize="off"></textarea><p style="margin-top:12px"><button class="tbl" data-do="pakai">Pakai kode</button></p></section><p class="kabar" id="kabar" role="status"></p></div></div>`, back, {
      salin: () => { void copy(out.value).then(ok => { if (!ok) out.select(); say(ok ? 'Kode tersalin.' : 'Tekan lama kode untuk menyalinnya.'); }); },
      pakai: () => { const p = decodeProgress(this.el.querySelector<HTMLTextAreaElement>('#masuk')!.value); if (!p) { say('Kode tidak dikenali. Periksa lagi, pastikan tersalin utuh.'); return; } this.on.setProgress(p); out.value = encodeProgress(p); this.on.sound('ok'); say(`Progres dipulihkan: ${Object.keys(p.best).length} level tamat.`); },
    });
    const out = this.el.querySelector<HTMLTextAreaElement>('#keluar')!, say = (t: string): void => { this.el.querySelector('#kabar')!.textContent = t; };
    out.value = encodeProgress(this.on.progress());
  }
}

async function copy(t: string): Promise<boolean> { try { await navigator.clipboard.writeText(t); return true; } catch { return false; } }
