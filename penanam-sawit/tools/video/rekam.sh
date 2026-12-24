#!/bin/bash
# Merekam satu adegan dari game asli. tools/video/rekam.sh <adegan> <detik> <folder> [ukuran]   Contoh: tools/video/rekam.sh panen 6 /tmp/film 1920x1080
# Hasil: <folder>/<adegan>/g00000000.png ... dan g.wav, dengan bingkai pertama yang dipakai di <folder>/<adegan>/awal.
set -e
cd "$(dirname "$0")/../../game"
n=$1; d="$3/$n"; ukuran=${4:-1920x1080}
rm -rf "$d"; mkdir -p "$d/data"
XDG_DATA_HOME="$d/data" timeout "${BATAS:-1500}" xvfb-run -a -s "-screen 0 ${ukuran}x24" \
	godot --path . res://tests/film.tscn --write-movie "$d/g.png" --fixed-fps 30 --resolution "$ukuran" --position 0,0 -- "$n" "$2" "${@:5}" > "$d/log" 2>&1 || { tail -5 "$d/log"; exit 1; }
grep -m1 MULAI "$d/log" | cut -d' ' -f2 > "$d/awal"
grep -A2 "SCRIPT ERROR" "$d/log" | head -6 || true
echo "$n: mulai $(cat "$d/awal"), $(ls "$d" | grep -c 'png$') bingkai"
