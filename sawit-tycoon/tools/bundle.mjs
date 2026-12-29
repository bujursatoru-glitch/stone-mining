// Mengemas src/ menjadi dist/bundle.json: daftar script beserta lokasinya di place.
// Dipakai oleh dist/pasang.luau untuk memasang game dari Command Bar (termasuk di HP).
import { readdirSync, readFileSync, statSync, writeFileSync, mkdirSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const targets = [
  ['src/shared', 'ReplicatedStorage/Sawit'],
  ['src/server', 'ServerScriptService/SawitServer'],
  ['src/client', 'StarterPlayer/StarterPlayerScripts/SawitClient'],
];
const items = [];

function walk(dir, place) {
  for (const name of readdirSync(dir).sort()) {
    const file = join(dir, name);
    if (statSync(file).isDirectory()) {
      walk(file, `${place}/${name}`);
      continue;
    }
    const match = name.match(/^(.*?)(\.server|\.client)?\.luau$/);
    if (!match) continue;
    const className = { '.server': 'Script', '.client': 'LocalScript' }[match[2]] ?? 'ModuleScript';
    items.push({ path: `${place}/${match[1]}`, class: className, source: readFileSync(file, 'utf8') });
  }
}
for (const [dir, place] of targets) walk(join(root, dir), place);
mkdirSync(join(root, 'dist'), { recursive: true });
writeFileSync(join(root, 'dist/bundle.json'), JSON.stringify({ roots: targets.map((t) => t[1]), items }));
console.log(`${items.length} script, ${items.reduce((n, i) => n + i.source.length, 0)} karakter`);
