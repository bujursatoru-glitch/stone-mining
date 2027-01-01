// Uji menyeluruh versi web di Chromium: papan ketik, sentuh, simpan-muat, dan luring.
// node tools/e2e.mjs [folder-gambar] [nama-uji...]
import { createRequire } from 'node:module';
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
const { chromium } = createRequire(import.meta.url)('playwright');
const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const OUT = process.argv[2] || path.join(ROOT, 'qa');
const only = process.argv.slice(3);
fs.mkdirSync(OUT, { recursive: true });
const MIME = { html: 'text/html', js: 'text/javascript', json: 'application/json', png: 'image/png', gz: 'application/octet-stream', pck: 'application/octet-stream' };
let online = true;
const server = http.createServer((q, r) => {
	if (!online) return r.destroy();
	const f = path.join(ROOT, decodeURIComponent(q.url.split('?')[0]).replace(/\/$/, '/index.html'));
	if (!f.startsWith(ROOT) || !fs.existsSync(f)) { r.writeHead(404); return r.end(); }
	r.writeHead(200, { 'Content-Type': MIME[f.split('.').pop()] || 'application/octet-stream' });
	fs.createReadStream(f).pipe(r);
}).listen(0);
await new Promise((r) => server.once('listening', r));
const URL_ = `http://localhost:${server.address().port}/?uji`;
const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--autoplay-policy=no-user-gesture-required'] });

class Main {
	constructor(name, page) { this.name = name; this.page = page; this.errors = []; }
	st() { return this.page.evaluate(() => window.sawit); }
	async until(what, f, ms = 45000) {
		const t = Date.now();
		for (;;) {
			const s = await this.st();
			if (s && f(s)) return s;
			if (Date.now() - t > ms) { await this.shot('gagal'); throw new Error(`${this.name}: menunggu "${what}" terlalu lama. ${JSON.stringify({ ...s, daftar_pohon: 0 })}`); }
			await this.page.waitForTimeout(60);
		}
	}
	async press(text, touch) {
		const s = await this.until(`tombol ${text}`, (s) => !s.memuat && s.tombol.some((b) => b[0].startsWith(text)));      // layar masuk dunia menutupi tombolnya
		let b = s.tombol.find((b) => b[0].startsWith(text));
		for (let i = 0; i < 20; i++) {              // jendela sedang membuka: tunggu sampai tombolnya diam
			await this.page.waitForTimeout(220);
			const c = (await this.st()).tombol.find((b) => b[0].startsWith(text));
			if (c && c[1] === b[1] && c[2] === b[2]) break;
			b = c || b;
		}
		if (touch) await this.page.touchscreen.tap(b[1], b[2]); else await this.page.mouse.click(b[1], b[2]);
		await this.page.waitForTimeout(180);
	}
	async hold(key, f, what, ms = 25000) {
		await this.page.keyboard.down(key);
		try { return await this.until(what, f, ms); } finally { await this.page.keyboard.up(key); }
	}
	/** Berjalan dengan papan ketik ke satu titik: turun ke jalan dulu, menyamping, lalu mendekat sampai `done`. */
	async walk(x, y, lane, done, what) {
		const far = async (key, f) => { if (!f(await this.st())) await this.hold(key, f, what); };
		let s = await this.st();
		if (Math.abs(s.x - x) > 12) {
			await far('KeyS', (s) => s.y > lane);
			s = await this.st();
			await (s.x < x ? far('KeyD', (s) => s.x > x - 8) : far('KeyA', (s) => s.x < x + 8));
			for (let i = 0; i < 12; i++) {                 // peramban yang berat terlambat melepas tombol: mundur sedikit sampai pas
				s = await this.st();
				if (Math.abs(s.x - x) <= 12) break;
				await this.page.keyboard.press(s.x < x ? 'KeyD' : 'KeyA', { delay: Math.min(400, Math.abs(s.x - x) * 6) });
				await this.page.waitForTimeout(250);
			}
		}
		s = await this.st();
		return this.hold(s.y > y ? 'KeyW' : 'KeyS', done, what);
	}
	shot(n) { return this.page.screenshot({ path: path.join(OUT, `e2e_${this.name}_${n}.png`) }); }
}

const buka = {};
async function open(name, opts, url = URL_, simpanan = '') {
	const ctx = await browser.newContext(opts);
	const page = await ctx.newPage();
	if (simpanan) await page.addInitScript((t) => { if (!localStorage.getItem('sawit_slot_1')) localStorage.setItem('sawit_slot_1', t); }, simpanan);
	const g = buka[name] = new Main(name, page);
	page.on('pageerror', (e) => g.errors.push('pageerror ' + e.message));
	page.on('console', (m) => { if (m.type() === 'error' || /SCRIPT ERROR|ERROR:/.test(m.text())) g.errors.push(m.text().slice(0, 300)); });
	await page.goto(url);
	await g.until('layar judul', (s) => s.judul, 60000);
	g.ctx = ctx;
	return g;
}
const ok = (c, m) => { if (!c) throw new Error(m); };

async function newGame(g, touch) {
	await g.press('Permainan baru', touch);
	await g.press('Mulai', touch);
	await g.press('Mulai bertani', touch);
	// permainan pertama membuka panduan kontrol sesuai perangkat
	await g.until('panduan kontrol', (s) => s.layar[0] === 'Layar' && s.tombol.some((b) => b[0] === 'Mengerti'));
	await g.shot('panduan');
	await g.press('Mengerti', touch);
	await g.until('dialog pembuka', (s) => s.layar[0] === 'Dialog');
	for (let i = 0; i < 60; i++) {                 // perangkat lunak lambat: tunggu tiap baris selesai mengetik
		const s = await g.st();
		if (!s.layar.length) break;
		const b = s.tombol.find((b) => /Lanjut|Selesai/.test(b[0]));
		if (b) { if (touch) await g.page.touchscreen.tap(b[1], b[2]); else await g.page.mouse.click(b[1], b[2]); }
		await g.page.waitForTimeout(350);
	}
	return g.until('kebun', (s) => !s.layar.length && s.pohon === 5);
}

const tests = {
	async papan_ketik() {
		const g = await open('papan_ketik', { viewport: { width: 1280, height: 720 } });
		await g.shot('judul');
		const a = await newGame(g);
		ok(a.uang === 500000, 'uang awal ' + a.uang);
		await g.shot('mulai');
		await g.hold('KeyA', (s) => s.x < a.x - 40, 'berjalan ke kiri');
		// ketuk dua kali lalu tahan berarti lari, sekali tahan berarti jalan
		await g.page.keyboard.down('KeyD');
		await g.until('berjalan', (s) => s.gerak === 'jalan' && !s.lari);
		await g.page.keyboard.up('KeyD');
		await g.page.waitForTimeout(700);
		await g.page.keyboard.press('KeyA', { delay: 50 });
		await g.page.waitForTimeout(60);
		await g.page.keyboard.down('KeyA');
		await g.until('lari dengan ketuk dua kali', (s) => s.gerak === 'lari' && s.lari);
		await g.page.keyboard.up('KeyA');
		await g.until('berhenti lari', (s) => !s.lari && s.gerak === 'diam');
		for (const key of ['KeyI', 'KeyM', 'KeyJ', 'KeyK', 'Escape']) {
			await g.page.keyboard.press(key);
			await g.until('jendela ' + key, (s) => s.layar.length === 1);
			await g.page.keyboard.press('Escape');
			await g.until('jendela tertutup', (s) => !s.layar.length);
		}
		const ripe = a.daftar_pohon.filter((p) => p[1]).sort((p, q) => q[3] - p[3])[0];
		await g.walk(ripe[2], ripe[3], 1450, (s) => /Panen/.test(s.target), 'mendekati pohon matang');
		await g.shot('panen');
		await g.page.keyboard.press('KeyE');
		const h = await g.until('tandan masuk tas', (s) => s.panen >= 1 && s.tas > 0);
		await g.page.waitForTimeout(500);
		while ((await g.st()).layar.length) { await g.page.keyboard.press('Escape'); await g.page.waitForTimeout(250); }
		await g.page.keyboard.press('Escape');
		await g.press('Simpan sekarang');              // langsung ditutup, tanpa menunggu
		await g.page.reload();
		await g.until('judul lagi', (s) => s.judul, 60000);
		await g.press('Lanjutkan');
		const b = await g.until('kebun termuat', (s) => !s.judul && s.pohon === 5);
		ok(b.panen === h.panen && Math.abs(b.tas - h.tas) < 0.01, `isi simpanan berubah: panen ${h.panen} jadi ${b.panen}, tas ${h.tas} jadi ${b.tas}, jam ${h.jam} jadi ${b.jam}`);
		// tanpa menekan simpan: menutup halaman saja harus cukup
		await g.hold('KeyD', (s) => s.x > b.x + 60, 'berjalan ke kanan');
		const c = await g.st();
		await g.page.reload();
		await g.until('judul ketiga', (s) => s.judul, 60000);
		await g.press('Lanjutkan');
		const d = await g.until('kebun termuat lagi', (s) => !s.judul && s.pohon === 5);
		ok(Math.abs(d.x - c.x) < 40 && d.jam >= c.jam - 0.02, `posisi tidak tersimpan saat halaman ditutup: ${c.x} jadi ${d.x}`);
		return g;
	},
	async tidur_dan_jual() {
		const g = await open('tidur_dan_jual', { viewport: { width: 1100, height: 640 } });
		await newGame(g);
		if (!(await g.st()).target) await g.hold('KeyW', (s) => s.target !== '', 'mendekati pintu rumah');
		await g.page.keyboard.press('KeyE');
		const siang = await g.until('rumah terbuka', (s) => s.layar.length === 1);
		ok(!siang.tombol.some((b) => b[0] === 'Tidur'), 'pagi hari tombol Tidur tidak boleh aktif');
		await g.page.keyboard.press('Escape');
		await g.until('rumah tertutup', (s) => !s.layar.length);
		await g.page.evaluate(() => { window.sawit_jam = 20; });
		await g.until('malam', (s) => s.jam >= 20);
		await g.page.keyboard.press('KeyE');
		await g.until('rumah terbuka lagi', (s) => s.layar.length === 1);
		await g.press('Tidur');
		const s = await g.until('laporan pagi', (s) => s.hari === 2 && s.layar.length === 1);
		ok(s.jam >= 6 && s.jam < 6.5, 'bangun pukul ' + s.jam);
		await g.page.waitForTimeout(700);
		await g.shot('laporan');
		await g.press('Mulai hari');
		// klik tanah tidak boleh menggerakkan karakter
		const p = await g.until('kebun', (s) => !s.layar.length);
		await g.page.mouse.click(860, 420);
		await g.page.mouse.click(300, 520);
		await g.page.waitForTimeout(1500);
		const q = await g.st();
		ok(Math.hypot(q.x - p.x, q.y - p.y) < 2, 'karakter bergerak karena klik tetikus');
		return g;
	},
	async sentuh_mendatar() {
		const g = await open('sentuh_mendatar', { viewport: { width: 844, height: 390 }, deviceScaleFactor: 3, hasTouch: true, isMobile: true, userAgent: 'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 Chrome/140 Mobile Safari/537.36' });
		const a = await newGame(g, true);
		await g.shot('mulai');
		const cdp = await g.ctx.newCDPSession(g.page);
		const send = (type, pts) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: pts });
		const T = (await g.st()).sentuh;
		const at = (n, id) => ({ x: T[n][0], y: T[n][1], id });
		const A = at('analog', 1), L = { ...A, x: A.x - 60 };
		await send('touchStart', [A]);
		await send('touchMove', [{ ...A, x: A.x - 30 }]);
		await send('touchMove', [L]);
		await g.until('joystick ke kiri', (s) => s.x < a.x - 50);
		// jari kedua: tombol lari, lalu tas, sementara jari pertama tidak pernah diangkat
		await send('touchStart', [L, at('lari', 2)]);
		await g.page.waitForTimeout(80);
		await send('touchEnd', [at('lari', 2)]);    // titik yang disebut adalah jari yang diangkat
		await g.until('lari dengan dua jari', (s) => s.gerak === 'lari' && s.analog > 0.9);
		await g.shot('joystick');
		await send('touchStart', [L, at('tas', 3)]);
		await g.page.waitForTimeout(80);
		await send('touchEnd', [at('tas', 3)]);
		await g.until('tas terbuka oleh jari kedua', (s) => s.layar.length === 1);
		await g.page.waitForTimeout(300);
		const x = (await g.st()).tombol.find((b) => b[0] === 'Tutup');
		await send('touchStart', [L, { x: x[1], y: x[2], id: 4 }]);
		await g.page.waitForTimeout(80);
		await send('touchEnd', [{ x: x[1], y: x[2], id: 4 }]);
		await g.until('tas tertutup oleh jari kedua', (s) => !s.layar.length);
		const m = await g.st();
		await g.until('analog tetap hidup tanpa diangkat', (s) => s.analog > 0.9);
		await send('touchEnd', []);
		await g.page.waitForTimeout(400);
		const b = await g.st(); await g.page.waitForTimeout(400); const c = await g.st();
		ok(Math.abs(b.x - c.x) < 2, 'karakter tetap berjalan setelah joystick dilepas');
		await g.page.touchscreen.tap(T.tas[0], T.tas[1]);
		await g.until('tas terbuka', (s) => s.layar.length === 1);
		await g.shot('tas');
		return g;
	},
	async motor_sentuh() {
		// simpanan yang sudah punya motor: tidur lewat sentuhan, lalu naik, mengemudi, membunyikan klakson, dan turun
		const teks = execFileSync(process.env.GODOT || 'godot', ['--headless', '--path', path.join(ROOT, 'game'), 'res://tests/bekal.tscn'], { encoding: 'utf8', maxBuffer: 1 << 26, stdio: ['ignore', 'pipe', 'ignore'] })
			.split('\n').find((l) => l.startsWith('SIMPANAN ')).slice(9);
		const g = await open('motor_sentuh', { viewport: { width: 844, height: 390 }, deviceScaleFactor: 2, hasTouch: true, isMobile: true, userAgent: 'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 Chrome/140 Mobile Safari/537.36' }, URL_, teks);
		await g.press('Lanjutkan', true);
		await g.press('Mengerti', true);
		const a = await g.until('kebun termuat', (s) => !s.judul && !s.layar.length && s.nama === 'Sari' && s.sentuh);
		const T = a.sentuh;
		const tap = (n) => g.page.touchscreen.tap(T[n][0], T[n][1]);
		ok(a.jam >= 20, 'simpanan malam terbaca, pukul ' + a.jam);
		const cdp = await g.ctx.newCDPSession(g.page);
		const send = (type, pts) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: pts });
		const A = { x: T.analog[0], y: T.analog[1], id: 1 }, U = { ...A, y: A.y - 55 }, D = { ...A, y: A.y + 60 }, R = { ...A, x: A.x + 60 }, K = { x: T.aksi[0], y: T.aksi[1], id: 2 };
		await send('touchStart', [A]);
		await send('touchMove', [U]);
		await g.until('sampai di pintu', (s) => s.target === 'Masuk rumah');      // motornya parkir di samping, pintu tetap didahulukan
		await send('touchEnd', []);
		await tap('interaksi');
		await g.until('rumah terbuka', (s) => s.layar.length === 1);
		await g.press('Tidur', true);
		const pagi = await g.until('laporan pagi', (s) => s.hari === a.hari + 1 && s.layar.length === 1);
		ok(pagi.jam >= 6 && pagi.jam < 6.6 && pagi.energi > a.energi - 1, `bangun pukul ${pagi.jam}, tenaga ${pagi.energi}`);
		await g.page.waitForTimeout(700);
		await g.press('Mulai hari', true);
		await g.until('kebun pagi', (s) => !s.layar.length);
		await tap('kendaraan');
		const b = await g.until('naik motor, tombol lari hilang', (s) => s.kendaraan === 'motor' && !s.sentuh.lari);
		await send('touchStart', [A]);
		await send('touchMove', [D]);
		await g.until('motor turun ke jalan', (s) => s.y > 1440);
		await send('touchMove', [R]);
		await g.until('motor melaju ke kanan', (s) => s.x > b.x + 260);
		await send('touchStart', [R, K]);              // jari kedua membunyikan klakson, gas tidak terputus
		await g.page.waitForTimeout(90);
		await send('touchEnd', [K]);
		const c = await g.st();
		await g.until('motor tetap melaju', (s) => s.x > c.x + 120 && s.analog > 0.9);
		await g.shot('berkendara');
		await send('touchEnd', []);
		let d = await g.st(), henti = false;           // di perangkat lunak 2 fps pengeremannya butuh beberapa detik nyata
		for (let i = 0; i < 12 && !henti; i++) {
			await g.page.waitForTimeout(1200);
			const e = await g.st();
			henti = e.analog === 0 && Math.hypot(d.x - e.x, d.y - e.y) < 2;
			d = e;
		}
		ok(henti, 'motor berhenti setelah analog dilepas');
		await tap('kendaraan');
		await g.until('turun dari motor', (s) => s.kendaraan === '' && !!s.sentuh.lari);
		await g.shot('turun');
		return g;
	},
	async ketik_ponsel() {
		// papan ketik ponsel: layar menyusut, tulisan masuk, tombol Selesai dan Kembali tidak menutup formulir
		const g = await open('ketik_ponsel', { viewport: { width: 844, height: 390 }, deviceScaleFactor: 2, hasTouch: true, isMobile: true, userAgent: 'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 Chrome/140 Mobile Safari/537.36' });
		await g.press('Permainan baru', true);
		await g.press('Mulai', true);
		const f = await g.until('formulir', (s) => s.tombol.some((b) => b[0].startsWith('Mulai bertani')));
		let kolom = f.isian[0];
		for (let i = 0; i < 20; i++) {
			await g.page.waitForTimeout(250);
			const k = (await g.st()).isian[0];
			if (k[2] === kolom[2]) break;
			kolom = k;
		}
		await g.page.touchscreen.tap(kolom[1], kolom[2]);
		await g.until('papan ketik terbuka', (s) => s.ketik);
		await g.page.setViewportSize({ width: 844, height: 170 });
		await g.page.waitForTimeout(500);
		await g.page.keyboard.press('End');
		await g.page.keyboard.type('Sari');
		await g.until('huruf masuk', (s) => /Sari/.test(s.isian[0][0]));
		await g.shot('mengetik');
		const m = await g.st();
		ok(m.layar.length === f.layar.length && !m.putar && m.skala === f.skala, 'tampilan berubah saat papan ketik muncul');
		await g.page.setViewportSize({ width: 844, height: 390 });
		await g.page.keyboard.press('Enter');
		await g.page.keyboard.press('Enter');
		await g.page.waitForTimeout(500);
		ok((await g.st()).tombol.some((b) => b[0].startsWith('Mulai bertani')), 'formulir tertutup oleh tombol Selesai');
		await g.shot('selesai');
		return g;
	},
	async setelan_nama() {
		// nama tokoh menawarkan setelan bertema dengan pratinjau; setelan dari art/skin harus termuat, terpakai, dan tersimpan
		const g = await open('setelan_nama', { viewport: { width: 1100, height: 640 } });
		await g.press('Permainan baru');
		await g.press('Mulai');
		const f = await g.until('formulir', (s) => s.isian.length > 0 && s.tombol.some((b) => b[0].startsWith('Mulai bertani')));
		await g.page.waitForTimeout(600);
		const k = (await g.st()).isian[0];
		await g.page.mouse.click(k[1], k[2]);
		await g.page.waitForTimeout(400);
		await g.page.keyboard.press('Control+a');
		await g.page.keyboard.type('Prabowo');
		await g.until('nama tertulis', (s) => s.isian[0][0] === 'Prabowo');
		await g.press('Mulai bertani');
		const lewati = async (selesai) => {          // panduan dan dialog pembuka dilewati, urutannya tidak penting
			for (let i = 0; i < 90; i++) {
				const s = await g.st();
				if (selesai(s)) return;
				const b = !s.memuat && s.tombol.find((b) => /^(Mengerti|Lanjut|Selesai)/.test(b[0]));
				if (b) await g.page.mouse.click(b[1], b[2]);
				await g.page.waitForTimeout(350);
			}
		};
		await lewati((s) => s.tombol.some((b) => b[0].startsWith('Pakai setelan ini')));
		const t = await g.until('tawaran setelan', (s) => s.tombol.some((b) => b[0].startsWith('Pakai setelan ini')));
		ok(t.setelan === 'petani', 'setelan berubah sebelum disetujui: ' + t.setelan);
		await g.page.waitForTimeout(700);
		await g.shot('tawaran');
		await g.press('Pakai setelan ini');
		await g.until('setelan terpakai', (s) => s.setelan === 'prabowo');
		await lewati((s) => !s.memuat && !s.layar.length);
		await g.until('kebun', (s) => !s.layar.length);
		await g.shot('dipakai');
		await g.page.keyboard.press('Escape');
		await g.press('Simpan sekarang');
		await g.page.reload();
		await g.until('judul lagi', (s) => s.judul, 60000);
		await g.press('Lanjutkan');
		await g.until('setelan ikut tersimpan', (s) => !s.judul && s.setelan === 'prabowo');
		return g;
	},
	async putar_layar() {
		// ponsel tegak hanya melihat ajakan memutar; setelah diputar permainan langsung bisa dimainkan
		const g = await open('putar_layar', { viewport: { width: 390, height: 800 }, deviceScaleFactor: 3, hasTouch: true, isMobile: true, userAgent: 'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 Chrome/140 Mobile Safari/537.36' });
		await g.page.touchscreen.tap(195, 400);
		await g.until('ajakan memutar ponsel', (s) => s.putar);
		await g.page.waitForTimeout(300);
		await g.shot('tegak');
		await g.page.setViewportSize({ width: 800, height: 390 });
		await g.until('ajakan hilang setelah diputar', (s) => !s.putar);
		await newGame(g, true);
		await g.press('Misi', true);
		await g.until('misi terbuka', (s) => s.layar.length === 1);
		await g.shot('mendatar');
		return g;
	},
	async bahasa() {
		const g = await open('bahasa', { viewport: { width: 960, height: 540 } });
		await g.press('English');
		await g.until('judul berbahasa Inggris', (s) => s.judul && s.tombol.some((b) => b[0] === 'New game'));
		await g.page.reload();                        // pengaturan harus langsung tersimpan
		await g.until('tetap Inggris setelah dimuat ulang', (s) => s.judul && s.tombol.some((b) => b[0] === 'New game'), 60000);
		await g.shot('judul');
		await g.press('Bahasa Indonesia');
		await g.until('kembali ke Indonesia', (s) => s.judul && s.tombol.some((b) => b[0] === 'Permainan baru'));
		return g;
	},
};

let bad = 0;
const names = only.length ? only : Object.keys(tests);
await Promise.all(names.filter((n) => tests[n]).map(async (n) => {
	const t = Date.now();
	try {
		const g = await tests[n]();
		const s = await g.st();
		if (g.errors.length) throw new Error('galat konsol: ' + [...new Set(g.errors)].slice(0, 4).join(' | '));
		console.log(`lulus ${n} (${((Date.now() - t) / 1000).toFixed(0)} dtk, ${s.fps} fps perangkat lunak, proses ${s.proses_ms.toFixed(1)} ms, ${s.gambar} panggilan gambar)`);
		await g.ctx.close();
	} catch (e) { bad++; console.log(`GAGAL ${n}: ${e.message} ${[...new Set(buka[n]?.errors || [])].slice(0, 6).join(" | ")}`); }
}));
if (!only.length || only.includes('luring')) {
	try {
		const g = await open('luring', { viewport: { width: 800, height: 450 } });
		await g.page.evaluate(() => navigator.serviceWorker.ready);
		await g.page.waitForFunction(async () => { for (const k of await caches.keys()) if ((await (await caches.open(k)).keys()).length >= 10) return true; return false; }, null, { timeout: 30000 });
		online = false; server.closeAllConnections();
		await g.page.reload();
		await g.until('judul tanpa internet', (s) => s.judul, 60000);
		console.log('lulus luring');
	} catch (e) { bad++; console.log(`GAGAL luring: ${e.message}`); }
}
await browser.close(); server.close();
process.exit(bad ? 1 : 0);
