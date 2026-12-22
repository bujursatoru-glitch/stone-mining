// The built game in a real Chromium, driven through real keyboard, mouse, and touch events.
//   npm run build && npm run e2e            all checks
//   npm run e2e -- sentuh offline           only checks whose name contains one of these words
// Needs Playwright (globally installed or in node_modules). Rendering here is software, so frame rate is not judged.
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { build, preview } from 'vite';

const root = fileURLToPath(new URL('..', import.meta.url));
const { chromium } = createRequire(import.meta.url)('playwright');
const only = process.argv.slice(2).filter(a => !a.startsWith('-'));

// the bot from the unit tests, bundled so it can run inside the page
const lib = await build({ root, configFile: false, logLevel: 'error', build: { write: false, minify: false, lib: { entry: `${root}tests/bot.ts`, name: 'TWBot', formats: ['iife'] } } });
const botCode = [lib].flat()[0].output[0].code;
const server = await preview({ root, logLevel: 'error', preview: { port: 0, host: '127.0.0.1' } });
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
    let bytes = 0;
    page.on('response', async r => { if (r.url().startsWith('http')) bytes += (await r.body().catch(() => Buffer.alloc(0))).length; });
    page.on('request', r => { if (/^https?:/.test(r.url()) && !r.url().startsWith(url)) errors.push(`permintaan ke luar: ${r.url()}`); });
    page.on('console', m => { if (m.type() === 'error') errors.push(m.text()); });
    await page.goto(url);
    await page.getByRole('button', { name: 'Mulai main' }).click();
    await playing(page);
    await page.waitForTimeout(300);
    assert.ok(bytes < 1.5e6, `${bytes} byte sampai bisa dimainkan`);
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
    await page.keyboard.down('KeyW'); await page.waitForTimeout(700); await page.keyboard.up('KeyW');
    const b = await at();
    assert.ok(Math.hypot(b.x - a.x, b.z - a.z) > 0.5, 'W tidak menggerakkan pemain');
    // both presses inside the mixing window, whatever the frame rate here
    await page.keyboard.down('Digit1'); await page.keyboard.press('Digit2'); await page.keyboard.up('Digit1');
    assert.equal((await at()).color, 3, '1 lalu 2 = oranye');
    await page.waitForTimeout(1600);
    await page.keyboard.press('Digit3');
    assert.equal((await at()).color, 4, '3 saja = biru');
    await page.mouse.move(320, 150); await page.mouse.down(); await page.mouse.up(); // captures the pointer where allowed
    await page.mouse.move(400, 160, { steps: 6 });
    await until(page, y => window.__TW.input.yaw !== y, b.yaw);
    await page.mouse.down(); await until(page, n => window.__TW.sim.stats.shots > n, b.shots); await page.mouse.up();
    await page.keyboard.press('KeyP');
    await page.getByRole('heading', { name: 'Jeda' }).waitFor();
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
    for (const s of ['.kaleng >> nth=0', '.kaleng >> nth=1', '.kaleng >> nth=2', '#tembak', '#jeda']) { const b = await box(s); assert.ok(b.width >= 44 && b.height >= 44 && b.x >= 0 && b.x + b.width <= 844 && b.y + b.height <= 390, `${s} ${JSON.stringify(b)}`); }
    const cdp = await ctx.newCDPSession(page), send = (type, pts) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: pts.map((p, id) => ({ ...p, id })) });
    const s0 = await page.evaluate(() => { const T = window.__TW; return { x: T.sim.player.x, z: T.sim.player.z, yaw: T.input.yaw, shots: T.sim.stats.shots }; });
    const L = { x: 140, y: 290 }, F = mid(await box('#tembak'));
    await send('touchStart', [L]); await send('touchMove', [{ x: 140, y: 235 }]);
    await send('touchStart', [{ x: 140, y: 235 }, F]); await send('touchMove', [{ x: 140, y: 235 }, { x: F.x - 40, y: F.y }]);
    await until(page, s => { const T = window.__TW, p = T.sim.player; return Math.hypot(p.x - s.x, p.z - s.z) > 0.5 && T.input.yaw > s.yaw + 0.1 && T.sim.stats.shots > s.shots; }, s0);
    await send('touchEnd', []);
    const K = mid(await box('.kaleng >> nth=1')), B = mid(await box('.kaleng >> nth=2'));
    await page.waitForTimeout(1100);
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
    await page.getByRole('heading', { name: 'Level 1 tamat' }).waitFor({ timeout: 20000 });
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
    await page.waitForTimeout(1500);
    const read = () => page.evaluate(() => { const T = window.__TW; return { cpu: T.sim.paint.coverage(0), gpu: T.stage.paint.measure(T.stage.renderer, 0), hud: document.querySelector('.persen').textContent }; });
    const a = await read();
    assert.ok(a.cpu > 0.2, `baru ${a.cpu}`); assert.ok(Math.abs(a.cpu - a.gpu) < 0.015, JSON.stringify(a));
    assert.ok(Math.abs(parseFloat(a.hud) / 100 - a.cpu) < 0.02, JSON.stringify(a));
    await page.evaluate(() => { const T = window.__TW; T.sim.step = () => {}; const x = T.stage.renderer.getContext().getExtension('WEBGL_lose_context'); x.loseContext(); setTimeout(() => x.restoreContext(), 300); });
    await page.waitForTimeout(2500);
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
