// ─────────────────────────────────────────────────────────────
//  SAM — pengaturan yang paling sering diubah
//  Kosongkan ('') kalau alamatnya belum ada: situs menampilkan "Segera ditambahkan", bukan tautan palsu.
// ─────────────────────────────────────────────────────────────

export const CONTACT = {
  email: '',                                         // contoh: 'halo@domainkamu.com'
  github: 'https://github.com/bujursatoru-glitch',
  whatsapp: '',                                      // format internasional tanpa tanda +, contoh: '6281234567890'
  instagram: '',                                     // contoh: 'https://instagram.com/namakamu'
  tiktok: '',
  youtube: '',
};

// Alamat tiap proyek. Kuncinya sama dengan data-project di index.html.
export const PROJECTS = {
  'dragon-slayer': 'https://bujursatoru-glitch.github.io/dragon-slayer/',
  'stone-mining': 'https://bujursatoru-glitch.github.io/stone-mining/',
  'penanam-sawit': '',
  'guru-honorer': '',
};

// Isi angka 0–100 hanya kalau kamu punya data yang jelas (misalnya nilai kursus). null = bar tidak ditampilkan.
export const SKILL_LEVEL = {
  python: null, javascript: null, html: null, css: null, c: null, godot: null, ai: null, game: null,
};
