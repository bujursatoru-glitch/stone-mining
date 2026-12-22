// Puts the finished build where GitHub Pages serves it: this folder itself, as index.html + assets/ + lisensi.txt.
//   npm run pasang        builds, then copies; commit the result afterwards
// GitHub Pages serves the main branch as it is and runs no build, so the built files have to be in the repository.
import { cpSync, existsSync, readdirSync, readFileSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const home = fileURLToPath(new URL('..', import.meta.url)), dist = `${home}dist/`;
if (!existsSync(`${dist}index.html`)) throw new Error('dist/ belum ada. Jalankan npm run build dulu.');

// Everything the page may load comes from its own folder; style attributes carry the colours of the HUD.
const CSP = "default-src 'none'; script-src 'self'; style-src 'self' 'unsafe-inline'; font-src 'self'; img-src 'self' data:; connect-src 'self'; base-uri 'none'; form-action 'none'";
const html = readFileSync(`${dist}index.html`, 'utf8'), head = '<meta charset="utf-8">';
if (!html.includes(head)) throw new Error('index.html berubah bentuk: tempat CSP tidak ditemukan.');

rmSync(`${home}assets`, { recursive: true, force: true });
cpSync(`${dist}assets`, `${home}assets`, { recursive: true });
cpSync(`${dist}lisensi.txt`, `${home}lisensi.txt`);
writeFileSync(`${home}index.html`, html.replace(head, `${head}\n<meta http-equiv="Content-Security-Policy" content="${CSP}">`));
const files = readdirSync(`${home}assets`), size = files.reduce((n, f) => n + statSync(`${home}assets/${f}`).size, 0);
console.log(`Terpasang: index.html, lisensi.txt, assets/ (${files.length} berkas, ${(size / 1e6).toFixed(2)} MB)`);
