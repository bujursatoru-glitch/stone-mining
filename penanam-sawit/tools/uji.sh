#!/bin/bash
# Semua uji tanpa layar. tools/uji.sh [nama...]   Contoh: tools/uji.sh uji alur:awal
# Yang berjalan bersamaan dibatasi sebanyak inti prosesor (SERENTAK=n mengubahnya); BATAS=detik untuk satu uji; BARIS=n baris hasil.
cd "$(dirname "$0")/../game" || exit 1
GODOT=${GODOT:-godot}
ALL=(uji dunia penduduk lalin kerja desa acara besar gawat siaga cerita kisah kontrol gim:sentuh gim:ketik bahasa muat:1 muat:2 muat:inggris1 muat:inggris2 muat:tempat tahan alur:awal alur:usaha alur:kendaraan alur:akhir tamat:1 tamat:2 tamat:3 laju)
[ $# -gt 0 ] && ALL=("$@")
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
"$GODOT" --headless --path . --import > "$T/impor" 2>&1
if grep -q "Parse Error\|SCRIPT ERROR" "$T/impor"; then grep -A1 "Parse Error\|SCRIPT ERROR" "$T/impor" | head; exit 1; fi
N=${SERENTAK:-$(nproc)}
bad=0; siap=()
for t in "${ALL[@]}"; do
	n=${t%%:*}
	if "$GODOT" --headless --path . --check-only --script "tests/$n.gd" > "$T/cek" 2>&1; grep -q "Parse Error" "$T/cek"; then grep -A1 "Parse Error" "$T/cek"; echo "GAGAL $t"; bad=1; else siap+=("$t"); fi
done

lapor() {	# lapor <uji> <kode>
	err=$(grep -c "SCRIPT ERROR" "$T/$1")
	if [ "$2" -ne 0 ] || [ "$err" -gt 0 ]; then bad=1; echo "GAGAL $1 (kode $2, $err galat skrip)"; else echo "lulus $1"; fi
	grep -E "SALAH|benar|GAGAL|MUAT|TUMPUK|TERTINGGAL|Hasil|pemeriksaan|rata-rata|tamat hari|SCRIPT ERROR|  at: .*res://" "$T/$1" | cut -c1-320 | awk '!lihat[$0]++' | head -${BARIS:-16} | sed 's/^/    /'
}

declare -A pid
for t in "${siap[@]}"; do
	# yang mengukur kecepatan berjalan sendirian supaya angkanya jujur
	if [ "$t" = laju ]; then wait; fi
	while [ "$(jobs -rp | wc -l)" -ge "$N" ]; do wait -n; done
	mkdir -p "$T/data_$t"	# tiap uji punya folder simpanan dan pengaturan sendiri
	a=${t#*:}; [ "$a" = "$t" ] && a=""
	(XDG_DATA_HOME="$T/data_$t" timeout ${BATAS:-290} "$GODOT" --headless --path . "res://tests/${t%%:*}.tscn" -- $a > "$T/$t" 2>&1; echo $? > "$T/kode_$t") & pid[$t]=$!
done
wait
for t in "${siap[@]}"; do lapor "$t" "$(cat "$T/kode_$t")"; done
exit $bad
