// The built game in a real Chromium, driven through real keyboard, mouse, and touch events.
//   npm run build && npm run e2e            all checks
//   npm run e2e -- sentuh offline           only checks whose name contains one of these words
// Needs Playwright (globally installed or in node_modules). Rendering here is software, so frame rate is not judged.
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { createServer } from 'node:http';
import { createRequire } from 'node:module';
import { extname, normalize } from 'node:path';
import { fileURLToPath } from 'node:url';
import { build, preview } from 'vite';

const root = fileURLToPath(new URL('..', import.meta.url));
const { chromium } = createRequire(import.meta.url)('playwright');
const only = process.argv.slice(2).filter(a => !a.startsWith('-'));

// the bot from the unit tests, bundled so it can run inside the page
const lib = await build({ root, configFile: false, logLevel: 'error', build: { write: false, minify: false, lib: { entry: `${root}tests/bot.ts`, name: 'TWBot', formats: ['iife'] } } });
const botCode = [lib].flat()[0].output[0].code;
const server = await preview({ root: `${root}src`, configFile: `${root}vite.config.ts`, logLevel: 'error', preview: { port: 0, host: '127.0.0.1' } });
const url = `http://127.0.0.1:${server.httpServer.address().port}/`;
const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=user-gesture-required'] });

const done = (...ids) => JSON.stringify({ v: 1, tutorial: true, best: Object.fromEntries(ids.map(i => [i, 200])), weaponsSeen: 1 });
const LOW = '{"quality":"rendah"}';
async function open({ progress, settings = LOW, phone = false, allow = /^$/, size = { width: 640, height: 400 } } = {}) {
  const ctx = await browser.newContext(phone ? { viewport: { width: 844, height: 390 }, hasTouch: true, isMobile: true } : { viewport: size });
  const page = await ctx.newPage(), errors = [];
  page.on('console', m => { if (m.type() === 'error' && !allow.test(m.text())) errors.push(m.text().slice(0, 300)); });
  page.on('pageerror', e => errors.push(`pageerror ${e.message}`));
  // only before the first load, so a later reload shows what the game itself saved
  await ctx.addInitScript(([p, s]) => { if (localStorage.getItem('uji')) return; localStorage.setItem('uji', '1'); if (p) localStorage.setItem('tw.progres', p); if (s) localStorage.setItem('tw.setelan', s); }, [progress, settings]);
  await page.goto(url);
  await page.waitForFunction(() => window.__TW?.sim && document.querySelector('#muat.keluar'), null, { timeout: 30000 });
  await page.evaluate(botCode + ';window.TWBot = TWBot');
  return { ctx, page, errors };
}
const playing = page => page.waitForFunction(() => window.__TW.mode === 'main', null, { timeout: 30000 });
const until = (page, fn, arg, timeout = 15000) => page.waitForFunction(fn, arg, { timeout });
/** Fast-forward the running level with the bot; the page keeps drawing and reacting between bursts. */
async function botWins(page, limit = 700) {
  await page.evaluate(() => { const T = window.__TW; T.input.read = () => ({ mx: 0, mz: 0, yaw: T.sim.player.yaw, pitch: 0, fire: false }); window.bot = new window.TWBot.Bot(T.sim); });
  for (let t = 0; t < limit; t += 10) {
    const st = await page.evaluate(() => {
      const s = window.__TW.sim;
      for (let i = 0; i < 600 && s.state === 'play'; i++) s.step(1 / 60, window.bot.think(1 / 60));
      if (s.state === 'lost') { s.retry(); s.events = s.events.filter(e => e.t !== 'lose'); }
      return s.state;
    });
    if (st === 'won') return;
    await page.waitForTimeout(20);
  }
  assert.fail('bot tidak menamatkan level');
}

const cases = {
  async 'muat pertama ringan dan tanpa galat'() {
    const ctx = await browser.newContext({ viewport: { width: 960, height: 540 } }), page = await ctx.newPage(), errors = [];
    const loads = [];
    page.on('response', r => { if (r.url().startsWith('http')) loads.push(r.body().then(b => b.length)); });
    page.on('request', r => { if (/^https?:/.test(r.url()) && !r.url().startsWith(url)) errors.push(`permintaan ke luar: ${r.url()}`); });
    page.on('console', m => { if (m.type() === 'error') errors.push(m.text()); });
    await page.goto(url);
    await page.getByRole('button', { name: 'Mulai main' }).click();
    await playing(page);
    await page.waitForTimeout(300);
    const bytes = (await Promise.all(loads)).reduce((a, b) => a + b, 0);
    assert.ok(bytes > 0.4e6, `hanya ${bytes} byte terbaca, ukurannya tidak lengkap`); assert.ok(bytes < 1.5e6, `${bytes} byte sampai bisa dimainkan`);
    assert.equal(await page.evaluate(() => window.__TW.sim.def.id), 0, 'pemain baru masuk tutorial');
    assert.deepEqual(errors, []);
    await ctx.close();
    return `${(bytes / 1e6).toFixed(2)} MB sampai bisa dimainkan`;
  },

  async 'papan ketik dan mouse'() {
    const { ctx, page, errors } = await open({ progress: done(1) });
    assert.equal(await page.evaluate(() => window.__TW.audio.status().state), 'mati', 'suara menunggu klik pertama');
    await page.getByRole('button', { name: 'Lanjut level 2' }).click();
    await playing(page);
    await until(page, () => window.__TW.audio.status().state === 'running');
    const at = () => page.evaluate(() => { const s = window.__TW.sim; return { x: s.player.x, z: s.player.z, yaw: window.__TW.input.yaw, shots: s.stats.shots, color: s.mixer.color }; });
    const a = await at();
    await page.keyboard.down('KeyW'); await until(page, a => Math.hypot(window.__TW.sim.player.x - a.x, window.__TW.sim.player.z - a.z) > 0.5, a); await page.keyboard.up('KeyW');
    const b = await at();
    // both presses inside the mixing window, whatever the frame rate here
    await page.keyboard.down('Digit1'); await page.keyboard.press('Digit2'); await page.keyboard.up('Digit1');
    assert.equal((await at()).color, 3, '1 lalu 2 = oranye');
    // the window closes in game time, which runs slower than the clock when this machine cannot keep up
    await until(page, t => window.__TW.sim.time > t, await page.evaluate(() => window.__TW.sim.time + 1));
    await page.keyboard.press('Digit3');
    assert.equal((await at()).color, 4, '3 saja = biru');
    await page.mouse.move(320, 150); await page.mouse.down(); await page.mouse.up(); // captures the pointer where allowed
    await page.mouse.move(400, 160, { steps: 6 });
    await until(page, y => window.__TW.input.yaw !== y, b.yaw);
    await page.mouse.down(); await until(page, n => window.__TW.sim.stats.shots > n, b.shots); await page.mouse.up();
    // new moves, each through its own key
    await page.evaluate(() => { const s = window.__TW.sim; s.enemies = []; s.player.inv = 1e9; s.opts.demo = true; window.seen = {}; const h = window.__TW.stage.handle.bind(window.__TW.stage); window.__TW.stage.handle = ev => { for (const e of ev) window.seen[e.t] = 1; h(ev); }; });
    for (const [key, ev] of [['Space', 'jump'], ['KeyF', 'swipe'], ['KeyC', 'roll']]) { await page.keyboard.press(key); await until(page, e => window.seen[e], ev); await page.waitForTimeout(900); }
    await page.keyboard.down('ShiftLeft'); await page.keyboard.down('KeyW');
    await until(page, () => window.__TW.sim.player.run || window.__TW.stage.hero.body === 'sprint');
    await page.keyboard.up('KeyW'); await page.keyboard.up('ShiftLeft');
    await page.keyboard.press('KeyP');
    await page.getByRole('heading', { name: 'Jeda' }).waitFor();
    await page.getByRole('button', { name: 'Cara main' }).click(); await page.getByRole('heading', { name: 'Kontrol' }).waitFor();
    await page.keyboard.press('Escape'); await page.getByRole('heading', { name: 'Jeda' }).waitFor();
    const t = await page.evaluate(() => window.__TW.sim.time);
    await page.waitForTimeout(400);
    assert.equal(await page.evaluate(() => window.__TW.sim.time), t, 'waktu berhenti saat jeda');
    await page.getByRole('button', { name: 'Lanjut main' }).click();
    await until(page, v => window.__TW.sim.time > v, t);
    assert.deepEqual(errors, []); await ctx.close();
  },

  async 'layar sentuh: dua jempol sekaligus'() {
    const { ctx, page, errors } = await open({ progress: done(1), phone: true });
    await page.getByRole('button', { name: 'Lanjut level 2' }).tap();
    await playing(page);
    const box = s => page.locator(s).boundingBox(), mid = b => ({ x: b.x + b.width / 2, y: b.y + b.height / 2 });
    for (const s of ['.kaleng >> nth=0', '.kaleng >> nth=1', '.kaleng >> nth=2', '#tembak', '#jeda', '#gerak button >> nth=0', '#gerak button >> nth=1', '#gerak button >> nth=2']) { const b = await box(s); assert.ok(b.width >= 44 && b.height >= 44 && b.x >= 0 && b.x + b.width <= 844 && b.y + b.height <= 390, `${s} ${JSON.stringify(b)}`); }
    const all = await page.evaluate(() => [...document.querySelectorAll('.kaleng, #tembak, #gerak button, #jeda, #senjata')].filter(e => e.offsetWidth).map(e => { const b = e.getBoundingClientRect(); return { n: e.id || e.dataset.g || e.className, x: b.x + b.width / 2, y: b.y + b.height / 2, r: Math.min(b.width, b.height) / 2 }; }));
    for (const a of all) for (const b of all) if (a !== b) assert.ok(Math.hypot(a.x - b.x, a.y - b.y) >= (a.r + b.r) * 0.98, `${a.n} menimpa ${b.n}`);
    await page.evaluate(() => { const s = window.__TW.sim; s.enemies = []; s.player.inv = 1e9; window.seen = {}; const st = window.__TW.stage, h = st.handle.bind(st); st.handle = ev => { for (const e of ev) window.seen[e.t] = 1; h(ev); }; });
    for (const [g, ev] of [['jump', 'jump'], ['melee', 'swipe'], ['dodge', 'roll']]) { await page.locator(`#gerak [data-g=${g}]`).tap(); await until(page, e => window.seen[e], ev); await page.waitForTimeout(900); }
    const cdp = await ctx.newCDPSession(page), send = (type, pts) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: pts.map((p, id) => ({ ...p, id })) });
    const s0 = await page.evaluate(() => { const T = window.__TW; return { x: T.sim.player.x, z: T.sim.player.z, yaw: T.input.yaw, shots: T.sim.stats.shots }; });
    const L = { x: 140, y: 290 }, F = mid(await box('#tembak'));
    await send('touchStart', [L]); await send('touchMove', [{ x: 140, y: 235 }]);
    await send('touchStart', [{ x: 140, y: 235 }, F]); await send('touchMove', [{ x: 140, y: 235 }, { x: F.x - 40, y: F.y }]);
    await until(page, s => { const T = window.__TW, p = T.sim.player; return Math.hypot(p.x - s.x, p.z - s.z) > 0.5 && T.input.yaw > s.yaw + 0.1 && T.sim.stats.shots > s.shots; }, s0);
    await send('touchEnd', []);
    const K = mid(await box('.kaleng >> nth=1')), B = mid(await box('.kaleng >> nth=2'));
    await until(page, t => window.__TW.sim.time > t, await page.evaluate(() => window.__TW.sim.time + 1));
    await send('touchStart', [K]); await send('touchStart', [K, B]); await send('touchEnd', []);
    assert.equal(await page.evaluate(() => window.__TW.sim.mixer.color), 6, 'kuning + biru = hijau');
    await page.evaluate(() => document.fullscreenElement && document.exitFullscreen()); await page.waitForTimeout(300);
    await page.setViewportSize({ width: 390, height: 844 });
    assert.ok(await page.getByText('Putar HP ke posisi mendatar').isVisible());
    assert.deepEqual(errors, []); await ctx.close();
  },

  async 'offline: level yang sudah dimuat bisa ditamatkan, progres tersimpan'() {
    const { ctx, page, errors } = await open({ allow: /ERR_INTERNET_DISCONNECTED/ });
    await page.evaluate(() => window.__TW.play(1)); await playing(page);
    await ctx.setOffline(true);
    await botWins(page);
    await page.getByRole('heading', { name: 'Level 1 tamat' }).waitFor({ timeout: 25000 });
    const saved = await page.evaluate(() => JSON.parse(localStorage.getItem('tw.progres')));
    assert.ok(saved.best[1] > 0 && (saved.drops[1] & 1), JSON.stringify(saved));
    assert.equal(await page.locator('.tetesan .dapat').count(), [1, 2, 4].filter(b => saved.drops[1] & b).length, 'tetes di panel sama dengan yang tersimpan');
    await page.getByRole('button', { name: 'Level 2' }).click();
    await until(page, () => window.__TW.mode === 'main' && window.__TW.sim.def.id === 2);
    await page.keyboard.press('KeyP'); await page.getByRole('button', { name: 'Ke menu utama' }).click();
    await ctx.setOffline(false); await page.reload();
    await page.getByRole('button', { name: 'Lanjut level 2' }).waitFor();
    assert.deepEqual(errors, []); await ctx.close();
  },

  async 'offline: dunia yang belum terunduh memberi pesan, bukan macet'() {
    const { ctx, page } = await open({ progress: done(1, 2) });
    await ctx.setOffline(true);
    await page.evaluate(() => window.__TW.play(9));
    await page.getByText('Dunia ini belum terunduh').waitFor();
    await page.getByRole('button', { name: 'Lanjut level 3' }).click();
    await playing(page); await ctx.close();
  },

  async 'persen di layar sama dengan cat yang terlihat, juga setelah kartu grafis direset'() {
    const { ctx, page, errors } = await open({ progress: done(1, 2, 3), settings: '{"quality":"tinggi"}', allow: /context|WebGL/i });
    await page.evaluate(() => window.__TW.play(3)); await playing(page);
    await page.evaluate(() => { const T = window.__TW; T.input.read = () => ({ mx: 0, mz: 0, yaw: T.sim.player.yaw, pitch: 0, fire: false }); const b = new window.TWBot.Bot(T.sim); for (let i = 0; i < 1500; i++) { T.sim.player.inv = 1e9; T.sim.step(1 / 60, b.think(1 / 60)); } });
    await until(page, () => !window.__TW.sim.paint.queue.length, null, 30000); // drawn in portions, one per picture
    await page.waitForTimeout(500);
    const read = () => page.evaluate(() => { const T = window.__TW; return { cpu: T.sim.paint.coverage(0), gpu: T.stage.paint.measure(T.stage.renderer, 0), hud: document.querySelector('.persen').textContent }; });
    const a = await read();
    assert.ok(a.cpu > 0.2, `baru ${a.cpu}`); assert.ok(Math.abs(a.cpu - a.gpu) < 0.015, JSON.stringify(a));
    assert.ok(Math.abs(parseFloat(a.hud) / 100 - a.cpu) < 0.02, JSON.stringify(a));
    await page.evaluate(() => { const T = window.__TW; T.sim.step = () => {}; const x = T.stage.renderer.getContext().getExtension('WEBGL_lose_context'); x.loseContext(); setTimeout(() => x.restoreContext(), 300); });
    await page.waitForTimeout(2500); await until(page, () => !window.__TW.sim.paint.queue.length, null, 30000);
    const b = await read();
    assert.ok(Math.abs(b.gpu - a.gpu) < 0.015, `cat hilang setelah reset: ${JSON.stringify([a, b])}`);
    assert.deepEqual(errors, []); await ctx.close();
    return `hitungan ${(a.cpu * 100).toFixed(1)}%, gambar ${(a.gpu * 100).toFixed(1)}%`;
  },

  async 'kalah lalu mengulang dari area yang sama'() {
    const { ctx, page, errors } = await open({ progress: done(1) });
    await page.evaluate(() => window.__TW.play(1)); await playing(page);
    await page.evaluate(() => { const s = window.__TW.sim; for (let i = 0; i < 3; i++) { s.player.inv = 0; s.hurt(0, 0); } });
    await page.getByRole('button', { name: 'Ulangi area 1' }).click();
    await until(page, () => window.__TW.mode === 'main' && window.__TW.sim.hearts === 3);
    assert.deepEqual(errors, []); await ctx.close();
  },

  async 'pengaturan dan kode cadangan'() {
    const { ctx, page, errors } = await open({ progress: done(1, 2, 3, 4) });
    await page.getByRole('button', { name: 'Pengaturan' }).click();
    for (const id of ['pattern', 'mono', 'lefty', 'slowmix']) await page.locator(`#s-${id}`).check();
    await page.getByRole('button', { name: 'Buka' }).click();
    const code = await page.locator('#keluar').inputValue();
    await page.locator('#masuk').fill('TW1.rusak.1'); await page.getByRole('button', { name: 'Pakai kode' }).click();
    await page.getByText('Kode tidak dikenali').waitFor();
    await page.reload(); await page.getByRole('button', { name: 'Lanjut level 5' }).waitFor();
    const set = await page.evaluate(() => window.__TW.settings);
    assert.ok(set.pattern && set.mono && set.lefty && set.slowmix, 'pengaturan tidak tersimpan');
    const other = await open();
    await other.page.getByRole('button', { name: 'Pengaturan' }).click(); await other.page.getByRole('button', { name: 'Buka' }).click();
    await other.page.locator('#masuk').fill(code); await other.page.getByRole('button', { name: 'Pakai kode' }).click();
    await other.page.getByText('4 level tamat').waitFor();
    await other.page.reload(); await other.page.getByRole('button', { name: 'Lanjut level 5' }).waitFor();
    assert.deepEqual([...errors, ...other.errors], []); await ctx.close(); await other.ctx.close();
  },

  async 'lemari, cara main, dan kredit dari layar judul'() {
    const progress = JSON.stringify({ v: 1, tutorial: true, best: { 1: 90, 2: 90 }, drops: { 1: 7, 2: 3 } });
    const { ctx, page, errors } = await open({ progress });
    await page.getByRole('button', { name: 'Lemari' }).click();
    assert.equal(await page.locator('.gantungan button:not([disabled])').count(), 2, '5 tetes membuka dua pakaian');
    await page.getByRole('radio', { name: /Tukang Kebun/ }).click();
    const spin = () => page.evaluate(() => window.__TW.sim.player.yaw), a = await spin();
    await page.mouse.move(520, 200); await page.mouse.down(); await page.mouse.move(600, 200, { steps: 4 }); await page.mouse.up();
    await until(page, y => Math.abs(window.__TW.sim.player.yaw - y) > 0.3, a);
    await page.getByRole('button', { name: 'Kembali' }).click();
    await page.getByRole('button', { name: 'Cara main' }).click(); await page.getByRole('rowheader', { name: 'Lompat' }).waitFor();
    await page.keyboard.press('Escape');
    await page.getByRole('button', { name: 'Kredit' }).click();
    const text = await page.evaluate(async () => (await fetch(document.querySelector('.m-kredit a').href)).text());
    assert.ok(/three\.js authors/.test(text) && /SIL OPEN FONT LICENSE/i.test(text) && text.length > 5000);
    await page.reload(); await page.getByRole('button', { name: 'Lanjut level 3' }).waitFor();
    assert.equal(await page.evaluate(() => JSON.parse(localStorage.getItem('tw.progres')).look), 'kebun', 'pakaian tersimpan');
    assert.deepEqual(errors, []); await ctx.close();
  },

  async 'Rona terlihat utuh di semua ukuran layar: judul, lemari, dan menang'() {
    // where head and feet land on the screen, and what covers them there
    const where = page => page.evaluate(() => {
      const T = window.__TW, p = T.sim.player, V = T.stage.camera.position.constructor, at = y => { const v = new V(p.x, p.y + y, p.z).project(T.stage.camera); return { x: (v.x + 1) / 2 * innerWidth, y: (1 - v.y) / 2 * innerHeight }; };
      const pts = [at(1.55), at(0.9), at(0.1)], cover = pts.map(q => document.elementsFromPoint(q.x, q.y).find(e => e.closest('.papan, .panel, .logo span, .judul p, button'))?.className ?? null);
      return { pts, cover, tall: pts[2].y - pts[0].y, ok: pts.every(q => q.x > 0 && q.x < innerWidth && q.y > 0 && q.y < innerHeight) };
    });
    const sizes = [[1366, 768], [844, 390], [740, 310], [640, 360], [390, 844], [360, 640]], bad = [];
    for (const [width, height] of sizes) {
      const { ctx, page, errors } = await open({ progress: done(1, 2), size: { width, height } });
      const look = async what => { const r = await where(page); if (!r.ok || r.cover.some(Boolean) || r.tall < height * 0.15) bad.push(`${what} ${width}x${height} ${JSON.stringify(r)}`); };
      await page.waitForTimeout(600); await look('judul');
      await page.getByRole('button', { name: 'Lemari' }).click(); await until(page, () => window.__TW.sim.time > 0 && document.querySelector('.m-lemari')); await page.waitForTimeout(2500); await look('lemari');
      if (height > width) {
        // the picture really has to reach the screen, not only the canvas
        const shot = (await page.screenshot({ clip: { x: 0, y: 0, width, height: Math.floor(height * 0.45) } })).toString('base64');
        const shades = await page.evaluate(async b64 => { const im = await createImageBitmap(await (await fetch(`data:image/png;base64,${b64}`)).blob()), c = new OffscreenCanvas(im.width, im.height).getContext('2d'); c.drawImage(im, 0, 0); const d = c.getImageData(0, 0, im.width, im.height).data, set = new Set(); for (let i = 0; i < d.length; i += 52) set.add((d[i] >> 3) << 10 | (d[i + 1] >> 3) << 5 | d[i + 2] >> 3); return set.size; }, shot);
        if (shades < 40) bad.push(`lemari ${width}x${height}: kanvas kosong, ${shades} warna`);
      } else {
        await page.evaluate(() => window.__TW.play(3)); await playing(page);
        await page.evaluate(() => { const s = window.__TW.sim; s.opts.demo = true; s.enemies = []; s.state = 'won'; s.events.push({ t: 'win' }); });
        await page.locator('.m-tamat').waitFor({ timeout: 40000 }); await page.waitForTimeout(1500); await look('menang');
      }
      assert.deepEqual(errors, []); await ctx.close();
    }
    assert.deepEqual(bad, []);
  },

  async 'menang: selebrasi bisa dilewati, pakaian baru diumumkan'() {
    const { ctx, page, errors } = await open({ progress: JSON.stringify({ v: 1, tutorial: true, best: { 1: 90 }, drops: { 1: 7 } }) });
    await page.evaluate(() => window.__TW.play(2)); await playing(page);
    await page.evaluate(() => { const s = window.__TW.sim; s.opts.demo = true; s.enemies = []; s.state = 'won'; s.events.push({ t: 'win' }); });
    await until(page, () => window.__TW.stage.hero.body === 'cheer');
    assert.ok(await page.locator('#hud.usai').isVisible());
    await page.waitForTimeout(1200); await page.keyboard.press('Enter');
    await page.getByRole('heading', { name: 'Level 2 tamat' }).waitFor({ timeout: 6000 });
    await page.getByText('Pakaian baru: Tukang Kebun').waitFor();
    await page.getByRole('button', { name: 'Ulangi' }).click(); await until(page, () => window.__TW.mode === 'main' && window.__TW.stage.hero.body !== 'cheer');
    assert.deepEqual(errors, []); await ctx.close();
  },

  async 'berpindah level berulang tidak menumpuk memori'() {
    const { ctx, page, errors } = await open({ progress: done(1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11) });
    const lap = async () => {
      for (const id of [2, 6, 10]) {
        await page.evaluate(i => window.__TW.play(i), id); await until(page, i => window.__TW.mode === 'main' && window.__TW.sim.def.id === i, id);
        await page.evaluate(() => { const T = window.__TW, s = T.sim; for (const k of ['kelabu', 'pelompat', 'tameng', 'bunglon']) s.spawn(k, 1); });
        await page.waitForTimeout(350);
      }
      return page.evaluate(() => { const T = window.__TW, m = T.stage.renderer.info.memory; return { geo: m.geometries, tex: m.textures, prog: T.stage.renderer.info.programs.length, dom: document.querySelectorAll('*').length }; });
    };
    const laps = [await lap(), await lap(), await lap(), await lap()];
    for (const k of ['geo', 'tex', 'prog', 'dom']) assert.ok(laps[3][k] <= laps[1][k] + 2, `${k} bertambah: ${laps.map(l => l[k])}`);
    assert.deepEqual(errors, []); await ctx.close();
    return `geometri ${laps.map(l => l.geo)}, tekstur ${laps.map(l => l.tex)}`;
  },

  async 'salinan GitHub Pages: sub-folder, CSP, dan sama dengan build'() {
    const repo = root, TYPE = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.woff2': 'font/woff2', '.txt': 'text/plain' };
    const pages = createServer(async (q, a) => {
      let f = normalize(decodeURIComponent(new URL(q.url, 'http://x').pathname)).replace(/^\/tembak-warna\//, ''); if (!f || f.endsWith('/')) f += 'index.html';
      try { const d = await readFile(repo + f); a.writeHead(200, { 'content-type': TYPE[extname(f)] ?? 'application/octet-stream' }); a.end(d); } catch { a.writeHead(404); a.end(); }
    });
    await new Promise(ok => pages.listen(0, '127.0.0.1', ok));
    const base = `http://127.0.0.1:${pages.address().port}/tembak-warna/`, ctx = await browser.newContext({ viewport: { width: 640, height: 400 } }), page = await ctx.newPage(), bad = [];
    page.on('response', r => { if (r.status() >= 400) bad.push(`${r.status()} ${r.url()}`); });
    page.on('console', m => { if (m.type() === 'error') bad.push(m.text().slice(0, 200)); }); page.on('pageerror', e => bad.push(e.message));
    await page.goto(base); assert.ok(await page.locator('meta[http-equiv="Content-Security-Policy"]').count(), 'CSP terpasang');
    await page.getByRole('button', { name: 'Mulai main' }).click(); await playing(page);
    for (const id of [5, 9]) { await page.evaluate(i => window.__TW.play(i), id); await until(page, i => window.__TW.mode === 'main' && window.__TW.sim.def.id === i, id); }
    assert.equal(await page.evaluate(async () => (await fetch('./lisensi.txt')).status), 200);
    const pick = t => [...t.matchAll(/assets\/[^"]+/g)].map(m => m[0]).join();
    assert.equal(pick(await readFile(`${root}index.html`, 'utf8')), pick(await readFile(`${root}dist/index.html`, 'utf8')), 'jalankan npm run pasang: salinan Pages tertinggal dari build');
    assert.deepEqual(bad, []); await ctx.close(); pages.close();
  },

  async 'data simpanan rusak tidak menggagalkan game'() {
    const { ctx, page, errors } = await open({ progress: '{rusak', settings: '[1,2' });
    await page.getByRole('button', { name: 'Mulai main' }).waitFor();
    assert.deepEqual(errors, []); await ctx.close();
  },

  async 'mode simbol: cat bermotif dan layar tanpa warna'() {
    const { ctx, page, errors } = await open({ progress: done(1), settings: '{"quality":"rendah","mono":true}' });
    await page.evaluate(() => window.__TW.play(2)); await playing(page);
    const r = await page.evaluate(() => ({ f: getComputedStyle(document.querySelector('#layar')).filter, body: document.body.className, pat: window.__TW.stage.opts.pattern }));
    assert.ok(/grayscale/.test(r.f) || /mono/.test(r.body)); assert.equal(r.pat, true);
    const shot = (await page.screenshot()).toString('base64');
    const hue = await page.evaluate(async b64 => {
      const im = await createImageBitmap(await (await fetch(`data:image/png;base64,${b64}`)).blob()), c = new OffscreenCanvas(im.width, im.height).getContext('2d');
      c.drawImage(im, 0, 0); const d = c.getImageData(0, 0, im.width, im.height).data; let m = 0;
      for (let i = 0; i < d.length; i += 4) m = Math.max(m, Math.abs(d[i] - d[i + 1]), Math.abs(d[i + 1] - d[i + 2]));
      return m;
    }, shot);
    assert.ok(hue <= 3, `masih ada warna di layar: selisih ${hue}`);
    assert.deepEqual(errors, []); await ctx.close();
  },

  async 'ketiga dunia dan ketiga bos tampil tanpa galat'() {
    const { ctx, page, errors } = await open({ progress: done(1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11) });
    for (const id of [4, 8, 12]) {
      await page.evaluate(i => window.__TW.play(i), id); await until(page, i => window.__TW.mode === 'main' && window.__TW.sim.def.id === i, id);
      const boss = await page.evaluate(() => {
        const T = window.__TW, s = T.sim, b = new window.TWBot.Bot(s);
        T.input.read = () => ({ mx: 0, mz: 0, yaw: s.player.yaw, pitch: 0, fire: false });
        for (let i = 0, k = 0; i < 40000 && k < 240; i++) { s.player.inv = 1e9; s.step(1 / 60, b.think(1 / 60)); if (s.boss) k++; }
        return s.boss?.kind;
      });
      assert.ok(boss, `bos level ${id} tidak muncul`);
      await page.waitForTimeout(500);
      assert.ok(await page.evaluate(() => window.__TW.stage.renderer.info.render.triangles > 5000));
    }
    assert.deepEqual(errors, []); await ctx.close();
  },

  async 'musik bertambah lapis seiring area berwarna'() {
    const { ctx, page, errors } = await open({ progress: done(1) });
    await page.getByRole('button', { name: 'Lanjut level 2' }).click(); await playing(page);
    await page.waitForTimeout(2500);
    const few = await page.evaluate(() => window.__TW.audio.status().layers);
    await page.evaluate(() => { const s = window.__TW.sim; for (let x = 1; x < 60; x += 2) for (let z = 1; z < 60; z += 2) if (s.coverage() < 0.7) s.paint.splat(0, x, 0, z, 1.6, 2); });
    await until(page, n => window.__TW.audio.status().layers > n + 1, few);
    // both volume sliders reach the mixer, down to silence and back
    const level = () => page.evaluate(() => { const a = window.__TW.audio; return [a.music.gain.value, a.sfx.gain.value]; });
    await page.keyboard.press('KeyP'); await page.getByRole('button', { name: 'Pengaturan' }).click();
    const [m0, f0] = await level(); assert.ok(m0 > 0.05 && f0 > 0.05);
    for (const id of ['music', 'sfx']) await page.locator(`#s-${id}`).fill('0');
    await until(page, () => window.__TW.audio.music.gain.value < 0.001 && window.__TW.audio.sfx.gain.value < 0.001);
    assert.deepEqual(errors, []); await ctx.close();
  },
};

const list = Object.entries(cases).filter(([n]) => !only.length || only.some(o => n.includes(o)));
let bad = 0;
const worker = async () => {
  for (let c = list.shift(); c; c = list.shift()) {
    const t = Date.now();
    try { const note = await c[1](); console.log(`ok    ${c[0]}${note ? ` (${note})` : ''} ${((Date.now() - t) / 1000).toFixed(1)}s`); }
    catch (e) { bad++; console.log(`GAGAL ${c[0]}\n      ${String(e?.stack ?? e).split('\n').slice(0, 6).join('\n      ')}`); }
  }
};
await Promise.all([worker(), worker(), worker()]);
await browser.close();
await server.close();
console.log(bad ? `${bad} gagal` : 'semua lulus');
process.exit(bad ? 1 : 0);
