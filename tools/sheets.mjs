// Render sprite contact sheets to PNG for visual review.
// Usage: node tools/sheets.mjs <out.png> --group=zone:greenhaven [--prefix=p:] [--zoom=3] [--dark] [--w=1600]
import { createRequire } from 'node:module';
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const args = Object.fromEntries(process.argv.slice(2).filter(a => a.startsWith('--')).map(a => { const i = a.indexOf('='); const k = i < 0 ? a.slice(2) : a.slice(2, i); const v = i < 0 ? undefined : a.slice(i + 1); return [k, v ?? '1']; }));
const out = process.argv.slice(2).find(a => !a.startsWith('--')) || 'qa/sheet.png';
const port = args.port || 8080;
const qs = new URLSearchParams({ group: args.group || 'props:common', prefix: args.prefix || '', zoom: args.zoom || '3', dark: args.dark ? '1' : '0', limit: args.limit || '400' });
const browser = await chromium.launch();
const page = await browser.newPage({ viewport: { width: +(args.w || 1600), height: 900 } });
const errors = []; page.on('console', m => { if (m.type() === 'error' || m.type() === 'warning') errors.push(m.text()); }); page.on('pageerror', e => errors.push(e.message));
await page.goto(`http://localhost:${port}/tools/sheets.html?${qs}`);
await page.waitForFunction(() => window.__done, null, { timeout: 30000 }).catch(() => errors.push('timeout'));
await page.screenshot({ path: out, fullPage: true });
console.log('saved', out); if (errors.length) console.log('ERRORS:\n' + [...new Set(errors)].join('\n'));
await browser.close();
