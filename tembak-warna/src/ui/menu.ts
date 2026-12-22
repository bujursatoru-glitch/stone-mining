import { WORLDS } from '../data/levels.ts';
import { dataAsText, dataCount } from '../platform/data.ts';
import { OUTFITS, type Outfit } from '../data/looks.ts';
import { decodeProgress, DROP, dropCount, dropsOf, encodeProgress, isDone, isOpen, MAX_WRONG, nextLevel, type Progress, type Settings } from '../platform/store.ts';
import type { Pig } from '../sim/colors.ts';
import { PIG_HEX } from '../sim/colors.ts';
import { WEAPONS } from '../sim/game.ts';
import { icon, symbols } from './icons.ts';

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
  /** The wardrobe opened or closed: the camera moves in on Rona. */
  closeUp(on: boolean): void;
  spin(d: number): void;
  wear(o: Outfit): void;
}
export interface Result { level: number; time: number; wrong: number; deaths: number; best: number | null; weapon: number | null; storageOk: boolean; /** Drops held before this run and after it, and an outfit they just unlocked. */ had: number; has: number; outfit: Outfit | null }

export const clock = (s: number): string => `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, '0')}`;
const DROP_NOTE: readonly [number, string][] = [[DROP.done, 'Level tamat'], [DROP.clean, 'Tanpa mengulang area'], [DROP.exact, `Paling banyak ${MAX_WRONG} warna salah`]];
const dropRow = (n: number): string => `<span class="baristetes" aria-label="${DROP_NOTE.filter(([b]) => n & b).length} dari 3 tetes">${DROP_NOTE.map(([b]) => `<i class="${n & b ? 'dapat' : ''}">${icon.drops}</i>`).join('')}</span>`;
const KEYS: readonly [string, string, string][] = [
  ['Bergerak', 'W A S D', 'Jempol kiri'], ['Lari cepat', 'Shift + maju', 'Dorong tongkat jauh ke depan'], ['Lompat', 'Spasi', 'Tombol panah atas'], ['Berguling, kebal sesaat', 'C atau klik kanan', 'Tombol panah melingkar'],
  ['Bidik dan tembak', 'Mouse, tahan klik kiri', 'Jempol kanan, tombol tetes'], ['Sapuan kuas jarak dekat', 'F', 'Tombol kuas'], ['Pilih cat, tekan dua untuk meracik', '1 2 3', 'Tombol simbol'], ['Ganti senjata', 'Q E atau roda mouse', 'Tombol senjata'], ['Jeda', 'Esc atau P', 'Tombol jeda'],
];
const FOES: readonly [string, string][] = [
  ['Kelabu', 'Mundur sebentar lalu menerkam. Berguling ke samping saat ia condong ke belakang.'], ['Pelompat', 'Lingkaran putih menandai tempat ia akan mendarat.'], ['Tameng', 'Merunduk di balik perisai lalu menyeruduk lurus. Setelah itu ia kelelahan.'], ['Bunglon', 'Resepnya berganti tiap 5 detik. Simbol berkedip sebelum berubah.'],
];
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
    this.el.hidden = false; this.el.className = `m-${name}`; this.el.innerHTML = html;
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
        <button class="tbl" data-do="level">Pilih level</button><button class="tbl" data-do="lemari">Lemari</button></div>
        <nav class="kecil"><button data-do="panduan">Cara main</button><button data-do="setelan">Pengaturan</button><button data-do="kredit">Kredit</button></nav></div></div>`, null, {
      lemari: () => this.wardrobe(), panduan: () => this.guide(() => this.title()), kredit: () => this.credits(),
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
        <span class="warna">${l.id}${l.boss ? icon.crown : ''}</span><span class="nama">${l.name}<small>${done ? `Terbaik ${clock(p.best[String(l.id)]!)}` : open ? 'Belum diwarnai' : 'Terkunci'}</small>${open ? dropRow(dropsOf(p, l.id)) : ''}</span></button>`;
    }).join('')}</div></section>`).join('');
    this.show('level', `<div class="layar kertas"><header class="kepala"><button class="bulat" data-do="kembali" aria-label="Kembali">${icon.back}</button><h1>Pilih level</h1><span class="jumlah">${icon.drops}${dropCount(p)}/36</span><button class="tbl" data-do="latihan" style="margin-left:auto">Tutorial</button></header><div class="dunia">${html}</div></div>`, () => this.title(), {
      main: b => this.on.play(Number(b.dataset.id)), latihan: () => this.on.play(0),
    });
  }

  pause(level: string): void {
    this.show('jeda', `<div class="layar gelap"><div class="panel"><h1>Jeda</h1><p>${level}</p><div class="aksi"><button class="tbl utama" data-do="lanjut">Lanjut main</button><button class="tbl" data-do="ulang">Ulangi level</button><button class="tbl" data-do="panduan">Cara main</button><button class="tbl" data-do="setelan">Pengaturan</button><button class="tbl" data-do="keluar">Ke menu utama</button></div></div></div>`, () => this.on.resume(), {
      panduan: () => this.guide(() => this.pause(level)),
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
      ${r.level ? `<ul class="tetesan">${DROP_NOTE.map(([b, t], i) => `<li class="${r.has & b ? 'dapat' : ''} ${r.has & b && !(r.had & b) ? 'baru' : ''}" style="--i:${i}">${icon.drops}<span>${t}</span></li>`).join('')}</ul>` : ''}
      ${r.outfit ? `<div class="hadiah">${icon.drops}<div><b>Pakaian baru: ${r.outfit.name}</b><br>${r.outfit.note} Ganti di Lemari.</div></div>` : ''}
      ${w ? `<div class="hadiah">${icon.guns[r.weapon!]}<div><b>Senjata baru: ${w.name}</b><br>${w.note} Ganti dengan Q, roda mouse, atau tombol senjata.</div></div>` : ''}
      ${last ? '<p>Taman, pasar, dan pabrik sudah hidup lagi. Terima kasih sudah bermain.</p>' : ''}
      ${r.storageOk ? '' : '<p><b>Browser ini menolak menyimpan data.</b> Salin kode cadangan di Pengaturan sebelum menutup tab.</p>'}
      <div class="aksi">${last ? '<button class="tbl utama" data-do="level">Pilih level</button>' : `<button class="tbl utama" data-do="lanjut">Level ${r.level + 1}</button>`}<button class="tbl" data-do="ulang">Ulangi</button><button class="tbl" data-do="keluar">Ke menu utama</button></div></div></div>`, null, {
      lanjut: () => this.on.play(r.level + 1), ulang: () => this.on.restart(), keluar: () => this.on.toTitle(), level: () => this.levels(),
    });
  }

  /** Character sheet and outfits; the figure beside it is the real one, and can be turned by dragging. */
  wardrobe(): void {
    const p = this.on.progress(), n = dropCount(p), done = Object.keys(p.best).length;
    this.on.closeUp(true);
    this.show('lemari', `<div class="layar lemari"><div class="putaran" aria-hidden="true"></div><div class="papan"><header class="kepala"><button class="bulat" data-do="kembali" aria-label="Kembali">${icon.back}</button><h1>Lemari Rona</h1><span class="jumlah">${icon.drops}${n}/36</span></header>
      <p>Rona, 17 tahun, juru warna termuda di kota. Topi dan sepatunya selalu ikut warna cat yang dipakai. ${done ? `Sudah menghidupkan ${done} dari 12 tempat.` : 'Tugas pertamanya menunggu di Gerbang Taman.'}</p>
      <div class="gantungan" role="radiogroup" aria-label="Pakaian">${OUTFITS.map(o => `<button role="radio" aria-checked="${o.id === p.look}" data-do="pakai" data-o="${o.id}" ${n >= o.need ? '' : 'disabled'} style="--a:${o.look.coat};--b2:${o.look.trim};--c:${o.look.pants}"><i></i><span><b>${o.name}</b><small>${n >= o.need ? o.note : `Terbuka dengan ${o.need} tetes`}</small></span></button>`).join('')}</div></div></div>`, () => { this.on.closeUp(false); this.title(); }, {
      pakai: b => { const o = OUTFITS.find(q => q.id === b.dataset.o)!; this.on.wear(o); this.el.querySelectorAll('[data-o]').forEach(x => x.setAttribute('aria-checked', String(x === b))); },
    });
    const z = this.el.querySelector<HTMLElement>('.putaran')!;
    let id = -1, x = 0;
    z.addEventListener('pointerdown', e => { id = e.pointerId; x = e.clientX; z.setPointerCapture(id); });
    z.addEventListener('pointermove', e => { if (e.pointerId === id) { this.on.spin((e.clientX - x) * 0.012); x = e.clientX; } });
    for (const t of ['pointerup', 'pointercancel']) z.addEventListener(t, () => { id = -1; });
    z.addEventListener('wheel', e => this.on.spin(e.deltaY * 0.003), { passive: true });
  }

  guide(back: () => void): void {
    const mix = ([3, 6, 5] as Pig[]).map(q => `<li><span class="rumus">${symbols(q)}</span><i style="background:${PIG_HEX[q]}"></i>${({ 3: 'Oranye', 6: 'Hijau', 5: 'Ungu' } as Record<number, string>)[q]}</li>`).join('');
    this.show('panduan', `<div class="layar kertas"><header class="kepala"><button class="bulat" data-do="kembali" aria-label="Kembali">${icon.back}</button><h1>Cara main</h1></header><div class="setelan panduan">
      <section><h2>Tujuan</h2><p>Warnai 80% lantai setiap area dan luluhkan musuh yang datang. Simbol di atas musuh adalah resepnya. Berdiri di atas cat mengisi ulang tangki.</p><h2>Racikan</h2><ul class="racikan">${mix}</ul><h2>Tetes</h2><p>Setiap level menyimpan tiga tetes: tamat, tanpa mengulang area, dan paling banyak ${MAX_WRONG} warna salah. Tetes membuka pakaian di Lemari.</p></section>
      <section><h2>Kontrol</h2><table><thead><tr><th>Gerak</th><th>Laptop dan PC</th><th>HP</th></tr></thead><tbody>${KEYS.map(k => `<tr><th scope="row">${k[0]}</th><td>${k[1]}</td><td>${k[2]}</td></tr>`).join('')}</tbody></table></section>
      <section class="lebar"><h2>Musuh</h2><dl>${FOES.map(f => `<div><dt>${f[0]}</dt><dd>${f[1]}</dd></div>`).join('')}</dl></section></div></div>`, back, {});
  }

  credits(): void {
    this.show('kredit', `<div class="layar kertas"><header class="kepala"><button class="bulat" data-do="kembali" aria-label="Kembali">${icon.back}</button><h1>Kredit</h1></header><div class="setelan">
      <section><h2>Tembak Warna</h2><p>Game ini memakai karakter, kota, animasi, musik, dan suara yang seluruhnya dibuat dengan kode. Tidak ada berkas gambar, model, atau rekaman dari pihak lain.</p></section>
      <section><h2>Perangkat lunak dan huruf</h2><dl><div><dt>three.js</dt><dd>Mesin 3D, lisensi MIT. © three.js authors</dd></div><div><dt>Dela Gothic One</dt><dd>Huruf judul, SIL Open Font License 1.1. © The Dela Gothic Project Authors</dd></div><div><dt>Atkinson Hyperlegible</dt><dd>Huruf isi, SIL Open Font License 1.1. © Braille Institute of America, Inc.</dd></div></dl><p><a href="./lisensi.txt" target="_blank" rel="noopener">Baca teks lisensi lengkap</a></p></section></div></div>`, () => this.title(), {});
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
