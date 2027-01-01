#!/bin/bash
# Semua uji tanpa layar. tools/uji.sh [nama...]   Contoh: tools/uji.sh uji alur:awal
# Yang berjalan bersamaan dibatasi sebanyak inti prosesor (SERENTAK=n mengubahnya); BATAS=detik untuk satu uji; BARIS=n baris hasil.
cd "$(dirname "$0")/../game" || exit 1
GODOT=${GODOT:-godot}
ALL=(uji:1/4 uji:2/4 uji:3/4 uji:4/4 badan setelan toktok paham bicara sawit nyaman drama:data,anak_menangis,menenangkan,diganggu_pemain,ditinggal drama:menolong,tertabrak,menabrak_dengan_motor,sakit drama:sopir,rute_berganti drama:muncul_sendiri duo:naskah,jauh,pancing,ingatan,simpan,gangguan,galon,hening,rahasia,misi,ringan duo:adegan_1,adegan_2 duo:adegan_3,adegan_4 duo:mandiri,sehari duo:dramok,tanpa_video kampung:naskah,sendiri kampung:adegan_1 kampung:adegan_2,adegan_3 kampung:adegan_4,gangguan,hubungan kampung:bahasa,mutu,suara meme:naskah,jadwal,reaksi,boneka,laju meme:sendiri meme:spadermen meme:hewan meme:buah latihan peristiwa:data,empat,keadaan,ekonomi,cekcok peristiwa:bantu_semua,gagasan,ulang,cuaca,simpan batin hp aset dunia penduduk lalin kerja desa acara besar gawat:data,penyebab,semua,damkar,barisan gawat:memadamkan,mengajak,mencegah,bantu,menjenguk,halangan gawat:tidur,dari_sungai,jendela,bulan_a gawat:bulan_b gawat:bulan_c siaga cerita kisah permintaan:1/3 permintaan:2/3 permintaan:3/3 kontrol gim:sentuh gim:ketik bahasa muat:1 muat:2 muat:inggris1 muat:inggris2 muat:tempat tahan alur:awal alur:usaha alur:kendaraan alur:akhir tamat:1 tamat:2 tamat:3 laju)
[ $# -gt 0 ] && ALL=("$@")
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
"$GODOT" --headless --path . --import > "$T/impor" 2>&1
if grep -q "Parse Error\|SCRIPT ERROR" "$T/impor"; then grep -A1 "Parse Error\|SCRIPT ERROR" "$T/impor" | head; exit 1; fi
N=${SERENTAK:-$(nproc)}
bad=0; siap=()
if [ $# -eq 0 ] || [[ " $* " == *" bahasa"* ]]; then	# teks yang belum punya terjemahan
	if ! python3 ../tools/teks.py > "$T/teks"; then bad=1; echo "GAGAL terjemahan: $(wc -l < "$T/teks") teks belum ada di en.json"; head -5 "$T/teks"; fi
fi
for t in "${ALL[@]}"; do
	n=${t%%:*}
	if "$GODOT" --headless --path . --check-only --script "tests/$n.gd" > "$T/cek" 2>&1; grep -q "Parse Error" "$T/cek"; then grep -A1 "Parse Error" "$T/cek"; echo "GAGAL $t"; bad=1; else siap+=("$t"); fi
done

lapor() {	# lapor <uji> <kode>
	local f="$T/${1//\//_}"
	err=$(grep -c "SCRIPT ERROR" "$f")
	if [ "$2" -ne 0 ] || [ "$err" -gt 0 ]; then touch "$T/gagal"; echo "GAGAL $1 (kode $2, $err galat skrip)"; else echo "lulus $1"; fi
	grep -E "SALAH|benar|GAGAL|MUAT|TUMPUK|TERPOTONG|TERTINGGAL|Hasil|pemeriksaan|rata-rata|tamat hari|SCRIPT ERROR|  at: .*res://" "$f" | cut -c1-320 | awk '!lihat[$0]++' | head -${BARIS:-16} | sed 's/^/    /'
}

for t in "${siap[@]}"; do
	# yang mengukur kecepatan berjalan sendirian supaya angkanya jujur
	if [ "$t" = laju ]; then wait; fi
	while [ "$(jobs -rp | wc -l)" -ge "$N" ]; do wait -n; done
	f=${t//\//_}		# "nama:1/3" berarti sepertiga pertama; garis miringnya tidak boleh ikut ke nama berkas
	mkdir -p "$T/data_$f"	# tiap uji punya folder simpanan dan pengaturan sendiri
	a=${t#*:}; [ "$a" = "$t" ] && a=""
	(	# hasilnya langsung dilaporkan begitu selesai
		m=$SECONDS
		XDG_DATA_HOME="$T/data_$f" timeout ${BATAS:-290} "$GODOT" --headless --path . "res://tests/${t%%:*}.tscn" -- $a > "$T/$f" 2>&1; k=$?
		flock "$T/kunci" bash -c "$(declare -f lapor); T='$T' BARIS='${BARIS:-16}'; lapor '$t' $k; echo '    $((SECONDS - m)) detik'"
	) &
done
wait
[ -e "$T/gagal" ] && bad=1
exit $bad
