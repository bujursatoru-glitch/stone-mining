#!/bin/bash
# Merekam semua adegan sepanjang yang dibutuhkan naskah. tools/video/semua.sh <folder> [folder suara]
cd "$(dirname "$0")"
F=$(realpath -m "$1"); mkdir -p "$F"
[ -f "$F/logo.png" ] || ./rekam.sh logo 1 "$F" 1920x1080 "$F/logo.png"
python3 - "$2" <<'PY' | xargs -P "${SERENTAK:-4}" -L 1 sh -c './rekam.sh $0 $1 '"$F"' $2'
import sys
sys.dont_write_bytecode = True
sys.path.insert(0, ".")
import naskah
for n, a, b, m, d in naskah.susun(sys.argv[1] or None)["adegan"]:
    print(n, round(b - a + d + 0.8, 2), "3840x2160" if n in ("sam", "penutup") else "1920x1080")
PY
