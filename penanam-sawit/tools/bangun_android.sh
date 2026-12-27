#!/usr/bin/env bash
# Bangun APK rilis. Pemakaian: tools/bangun_android.sh keluaran.apk
# Kunci dibaca dari GODOT_ANDROID_KEYSTORE_RELEASE_PATH, _USER, dan _PASSWORD. Kunci tidak pernah disimpan di repositori.
# Kunci uji ("Android Debug") ditolak: pemindai keamanan HP mencurigai APK yang ditandatangani dengannya.
set -euo pipefail
: "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:?isi letak kunci rilis}" "${GODOT_ANDROID_KEYSTORE_RELEASE_USER:?isi nama kunci}" "${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:?isi kata sandi kunci}"
keluar=$(realpath -m "${1:?sebutkan nama berkas APK}")
export JAVA_TOOL_OPTIONS= _JAVA_OPTIONS=
pemilik=$(keytool -list -v -keystore "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH" -alias "$GODOT_ANDROID_KEYSTORE_RELEASE_USER" -storepass:env GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD | grep -m1 -E '^(Owner|Pemilik):')
if grep -qi "android debug" <<<"$pemilik"; then echo "DITOLAK: ini kunci uji, bukan kunci rilis ($pemilik)" >&2; exit 1; fi
cd "$(dirname "$0")/../game"
rm -f "$keluar" "$keluar.idsig"
godot --headless --path . --export-release Android "$keluar" 2>&1 | grep -E "ERROR|error" || true
rm -f "$keluar.idsig"
apksigner verify --print-certs "$keluar" | grep -E "certificate (DN|SHA-256)"
sha256sum "$keluar"
