// Rules straight from the PRD: colours, mixing, weapons, tutorial copy, saving.
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { ALL_PIGS, BASES, PIG_NAME, recipe, shapesOf, type Base, type Pig } from '../src/sim/colors.ts';
import { MIX_WINDOW, Mixer } from '../src/sim/mixer.ts';
import { cleanProgress, decodeProgress, encodeProgress, freshProgress, isOpen, nextLevel, weaponCount } from '../src/platform/store.ts';

test('resep dan simbol sesuai tabel PRD', () => {
  const table: [string, string[]][] = ALL_PIGS.map(p => [PIG_NAME[p], shapesOf(p)]);
  assert.deepEqual(table, [
    ['Merah', ['segitiga']], ['Kuning', ['lingkaran']], ['Biru', ['persegi']],
    ['Oranye', ['segitiga', 'lingkaran']], ['Hijau', ['lingkaran', 'persegi']], ['Ungu', ['segitiga', 'persegi']],
  ]);
});

test('satu tombol = warna dasar, dua tombol berbeda = campuran', () => {
  const m = new Mixer();
  assert.equal(m.press(1, 10), 1);
  m.release(1);
  assert.equal(m.press(2, 10.3), 3);
  m.release(2);
  assert.equal(m.press(4, 20), 4, 'tekanan terpisah memulai warna baru');
});

test('menahan satu tombol juga mencampur, tanpa batas waktu', () => {
  const m = new Mixer();
  m.press(4, 0);
  assert.equal(m.press(2, 5), 6);
});

test('dari keadaan apa pun, warna apa pun siap dalam maksimal 2 tekanan', () => {
  const seqs: Base[][] = [[]];
  for (const a of BASES) { seqs.push([a]); for (const b of BASES) { seqs.push([a, b]); for (const c of BASES) seqs.push([a, b, c]); } }
  for (const before of seqs) for (const gap of [0.15, MIX_WINDOW + 0.1]) for (const want of ALL_PIGS) {
    const reach = (path: Base[]): Pig => {
      const m = new Mixer(); let t = 0;
      for (const b of before) { t += 0.2; m.press(b, t); m.release(b); }
      t += gap;
      for (const b of path) { m.press(b, t); m.release(b); t += 0.2; }
      return m.color;
    };
    const parts = recipe(want), paths: Base[][] = parts.length === 2 ? [parts] : [parts, [parts[0]!, parts[0]!]];
    assert.ok(paths.some(p => p.length <= 2 && reach(p) === want), `${before.join('')} → ${PIG_NAME[want]} (jeda ${gap})`);
  }
});

test('kode cadangan memulihkan progres dan menolak kode rusak', () => {
  const p = { ...freshProgress(), tutorial: true, best: { 1: 180.5, 2: 200 } };
  const code = encodeProgress(p);
  assert.deepEqual(decodeProgress(code), p);
  assert.deepEqual(decodeProgress(`  ${code.slice(0, 20)}\n${code.slice(20)} `), p, 'spasi dan baris baru diabaikan');
  assert.equal(decodeProgress(code.replace(/.$/, c => (c === 'a' ? 'b' : 'a'))), null);
  assert.equal(decodeProgress('halo'), null);
});

test('data simpanan yang aneh dibersihkan, bukan membuat game macet', () => {
  assert.equal(cleanProgress(null), null);
  assert.equal(cleanProgress({ v: 9 }), null);
  assert.deepEqual(cleanProgress({ v: 1, best: { 1: 'x', 99: 5, 3: -1, 4: 60 }, jahat: true })?.best, { 4: 60 });
});

test('level terbuka berurutan, senjata setelah level 4 dan 8', () => {
  const p = freshProgress();
  assert.deepEqual([isOpen(p, 1), isOpen(p, 2), nextLevel(p), weaponCount(p)], [true, false, 1, 1]);
  for (let i = 1; i <= 4; i++) p.best[i] = 100;
  assert.deepEqual([isOpen(p, 5), isOpen(p, 6), nextLevel(p), weaponCount(p)], [true, false, 5, 2]);
  for (let i = 5; i <= 8; i++) p.best[i] = 100;
  assert.equal(weaponCount(p), 3);
});
