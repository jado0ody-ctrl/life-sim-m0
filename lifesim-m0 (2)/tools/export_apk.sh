#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build logs
cp tools/debug.keystore "$PWD/build/debug.keystore"
export GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$PWD/build/debug.keystore"
export GODOT_ANDROID_KEYSTORE_DEBUG_USER="androiddebugkey"
export GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD="android"
godot --headless --path . --export-debug "Android" build/lifesim-m0-debug.apk 2>&1 | tee logs/export.log || true
test -s build/lifesim-m0-debug.apk || { echo "APK_NOT_CREATED"; exit 1; }
BT="$ANDROID_HOME/build-tools/35.0.1"
"$BT/apksigner" verify --print-certs build/lifesim-m0-debug.apk | tee logs/apksigner.log
"$BT/aapt2" dump badging build/lifesim-m0-debug.apk | grep -E "^package|native-code|sdkVersion|targetSdk|application-label:" | tee logs/badging.log
grep -q "arm64-v8a" logs/badging.log || { echo "APK_NOT_ARM64"; exit 1; }
ls -l build/lifesim-m0-debug.apk
sha256sum build/lifesim-m0-debug.apk | tee logs/apk.sha256
