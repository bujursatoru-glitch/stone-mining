#!/bin/bash
# Membuat APK uji: export/out/LAST-GREEN.apk
# Butuh: godot 4.7.2 di PATH, templat ekspor Android 4.7.2, Java 17+, dan Android SDK (diatur di Editor Settings > Export > Android).
# Tanpa variabel di bawah, APK ditandatangani kunci uji di repo ini. Untuk rilis, isi ketiganya dengan kunci milik sendiri.
set -e
cd "$(dirname "$0")/.."
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:-$PWD/export/uji.keystore}"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="${GODOT_ANDROID_KEYSTORE_RELEASE_USER:-uji}"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:-android}"
mkdir -p export/out
godot --headless --path . --import
godot --headless --path . --export-release Android export/out/LAST-GREEN.apk
ls -la export/out/LAST-GREEN.apk
