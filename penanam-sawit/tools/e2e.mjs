// Uji menyeluruh versi web di Chromium: papan ketik, sentuh, simpan-muat, dan luring.
// node tools/e2e.mjs [folder-gambar] [nama-uji...]
import { createRequire } from 'node:module';
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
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
		const s = await this.until(`tombol ${text}`, (s) => s.tombol.some((b) => b[0].startsWith(text)));
		const b = s.tombol.find((b) => b[0].startsWith(text));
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
		}
		s = await this.st();
		return this.hold(s.y > y ? 'KeyW' : 'KeyS', done, what);
	}
	shot(n) { return this.page.screenshot({ path: path.join(OUT, `e2e_${this.name}_${n}.png`) }); }
}

async function open(name, opts, url = URL_) {
	const ctx = await browser.newContext(opts);
	const page = await ctx.newPage();
	const g = new Main(name, page);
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
		// klik tanah di samping pohon matang, lalu tekan E sampai panen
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
		await g.until('rumah terbuka', (s) => s.layar.length === 1);
		await g.press('Tidur');
		const s = await g.until('laporan pagi', (s) => s.hari === 2 && s.layar.length === 1);
		ok(s.jam >= 6 && s.jam < 6.5, 'bangun pukul ' + s.jam);
		await g.page.waitForTimeout(700);
		await g.shot('laporan');
		await g.press('Mulai hari');
		// klik tanah: berjalan sendiri ke jalan desa
		const p = await g.until('kebun', (s) => !s.layar.length);
		await g.page.mouse.click(860, 420);
		await g.until('berjalan dengan klik', (s) => Math.hypot(s.x - p.x, s.y - p.y) > 60);
		return g;
	},
	async sentuh_mendatar() {
		const g = await open('sentuh_mendatar', { viewport: { width: 844, height: 390 }, deviceScaleFactor: 3, hasTouch: true, isMobile: true, userAgent: 'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 Chrome/140 Mobile Safari/537.36' });
		const a = await newGame(g, true);
		await g.shot('mulai');
		const cdp = await g.ctx.newCDPSession(g.page);
		const send = (type, pts) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: pts });
		await send('touchStart', [{ x: 90, y: 300, id: 1 }]);
		await send('touchMove', [{ x: 60, y: 300, id: 1 }]);
		await send('touchMove', [{ x: 30, y: 300, id: 1 }]);
		await g.until('joystick ke kiri', (s) => s.x < a.x - 50);
		await g.shot('joystick');
		await send('touchEnd', []);
		await g.page.waitForTimeout(400);
		const b = await g.st(); await g.page.waitForTimeout(400); const c = await g.st();
		ok(Math.abs(b.x - c.x) < 2, 'karakter tetap berjalan setelah joystick dilepas');
		await g.press('Tas', true);
		await g.until('tas terbuka', (s) => s.layar.length === 1);
		await g.shot('tas');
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
	} catch (e) { bad++; console.log(`GAGAL ${n}: ${e.message}`); }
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
