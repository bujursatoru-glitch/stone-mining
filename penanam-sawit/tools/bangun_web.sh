#!/bin/bash
# Ekspor versi web ke folder penanam-sawit/. Butuh Godot 4.8 beserta templat ekspornya.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
"$GODOT" --headless --path game --import >/dev/null 2>&1
"$GODOT" --headless --path game --export-release Web "$T/index.html" 2>&1 | grep -E "ERROR|WARNING" || true
gzip -9 -n "$T/index.wasm"
cp tools/web/manifest.json "$T/"
V=$(cat "$T"/index.html "$T"/index.pck "$T"/index.wasm.gz | sha256sum | cut -c1-10)
sed "s/@VERSI@/$V/" tools/web/sw.js > "$T/sw.js"
rm -f index.*  sw.js manifest.json
cp "$T"/index.html "$T"/index.js "$T"/index.pck "$T"/index.wasm.gz "$T"/index.icon.png "$T"/index.apple-touch-icon.png "$T"/index*.worklet.js "$T"/sw.js "$T"/manifest.json .
echo "versi $V"; ls -la index.* sw.js
