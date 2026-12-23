#!/bin/bash
# Semua uji tanpa layar, berjalan bersamaan. tools/uji.sh [nama...]   Contoh: tools/uji.sh uji alur:awal
cd "$(dirname "$0")/../game" || exit 1
GODOT=${GODOT:-godot}
ALL=(uji dunia penduduk lalin kerja desa acara besar gawat siaga kontrol gim:sentuh gim:ketik bahasa muat:1 muat:2 muat:inggris1 muat:inggris2 muat:tempat laju tahan alur:awal alur:usaha alur:kendaraan alur:akhir tamat:1 tamat:2 tamat:3)
[ $# -gt 0 ] && ALL=("$@")
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
"$GODOT" --headless --path . --import > "$T/impor" 2>&1
if grep -q "Parse Error\|SCRIPT ERROR" "$T/impor"; then grep -A1 "Parse Error\|SCRIPT ERROR" "$T/impor" | head; exit 1; fi
bad=0; declare -A pid
for t in "${ALL[@]}"; do
	n=${t%%:*}; a=${t#*:}; [ "$a" = "$t" ] && a=""
	if "$GODOT" --headless --path . --check-only --script "tests/$n.gd" > "$T/cek" 2>&1; grep -q "Parse Error" "$T/cek"; then grep -A1 "Parse Error" "$T/cek"; echo "GAGAL $t"; bad=1; continue; fi
	mkdir -p "$T/data_$t"   # tiap uji punya folder simpanan dan pengaturan sendiri
	XDG_DATA_HOME="$T/data_$t" timeout ${BATAS:-90} "$GODOT" --headless --path . "res://tests/$n.tscn" -- $a > "$T/$t" 2>&1 & pid[$t]=$!
done
for t in "${ALL[@]}"; do
	[ -z "${pid[$t]}" ] && continue
	wait "${pid[$t]}"; c=$?
	err=$(grep -c "SCRIPT ERROR" "$T/$t")
	if [ $c -ne 0 ] || [ "$err" -gt 0 ]; then bad=1; echo "GAGAL $t (kode $c, $err galat skrip)"; else echo "lulus $t"; fi
	grep -E "SALAH|benar|GAGAL|MUAT|TUMPUK|TERTINGGAL|Hasil|pemeriksaan|rata-rata|tamat hari|SCRIPT ERROR|  at: .*res://" "$T/$t" | cut -c1-320 | awk '!lihat[$0]++' | head -${BARIS:-16} | sed 's/^/    /'
done
exit $bad
