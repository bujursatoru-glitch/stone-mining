// Quick visual check: boots the game, optionally starts a new game, screenshots.
// Usage: node tools/shot.mjs [out.png] [--w=1600 --h=720] [--new] [--wait=1500] [--eval="js"] [--url=...] [--at=tx,ty] [--dpr=2] [--touch --mobile]
// Art review: --url="http://localhost:8080/?dev=sampler:<style>[:common]" (all terrains + all props of a style), --at=tx,ty to look around.
import { createRequire } from 'node:module';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const args = Object.fromEntries(process.argv.slice(2).filter(a => a.startsWith('--')).map(a => { const i = a.indexOf('='); const k = i < 0 ? a.slice(2) : a.slice(2, i); const v = i < 0 ? undefined : a.slice(i + 1); return [k, v ?? true]; }));
const out = process.argv.slice(2).find(a => !a.startsWith('--')) || 'qa/shot.png';
const w = +(args.w || 1600), h = +(args.h || 720);
const url = args.url || 'http://localhost:8080/';
const browser = await chromium.launch();
const page = await browser.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: +(args.dpr || 1), hasTouch: !!args.touch, isMobile: !!args.mobile });
const errors = [];
page.on('console', m => { if (m.type() === 'error' || m.type() === 'warning') errors.push(m.type() + ': ' + m.text()); });
page.on('pageerror', e => errors.push('pageerror: ' + e.message));
await page.goto(url);
await page.waitForFunction(() => window.__SM && window.__SM.loop && window.__SM.loop.running, null, { timeout: 30000 });
if (url.includes('dev=')) await page.waitForFunction(() => window.__SM.mode === 'play' && window.__SM.zone, null, { timeout: 30000 });
if (args.new) { await page.evaluate(() => window.__SM.startGame(window.__SM.newGame({ slot: 3 }), { isNew: true })); await page.waitForFunction(() => window.__SM.mode === 'play', null, { timeout: 20000 }); }
if (args.at) await page.evaluate(at => { const [tx, ty] = at.split(',').map(Number); const P = window.__SM.player; P.x = P.px = tx * 16 + 8; P.y = P.py = ty * 16 + 14; window.__SM.camera.follow(P, true); }, String(args.at));
if (args.eval) await page.evaluate(args.eval);
await page.waitForTimeout(+(args.wait || 1500));
await page.screenshot({ path: out });
const fps = await page.evaluate(() => window.__SM.loop?.fps.value);
console.log('saved', out, 'fps', fps);
if (errors.length) console.log('CONSOLE:\n' + [...new Set(errors)].slice(0, 40).join('\n'));
await browser.close();
