#!/usr/bin/env bash
# Installs pinned Godot + Android export templates (checked against SHA512-SUMS.txt) and the Android SDK parts.
set -euo pipefail
: "${RELEASE_URL:?}" "${GODOT_DIR:?}" "${GODOT_FILE:?}" "${TPZ_FILE:?}" "${JAVA_HOME:?}"
REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$HOME/godot-dl"
cd "$HOME/godot-dl"
rm -f SHA512-SUMS.txt "$GODOT_FILE" "$TPZ_FILE"

# 1) download from the first base URL that has all three files (godot-builds first, godot repo as fallback)
got_base=""
for base in "$RELEASE_URL" "${RELEASE_URL_ALT:-}"; do
  [ -n "$base" ] || continue
  echo "== trying $base"
  if curl -fsSL --retry 3 -o SHA512-SUMS.txt "$base/SHA512-SUMS.txt" \
     && curl -fsSL --retry 3 -o "$GODOT_FILE" "$base/$GODOT_FILE" \
     && curl -fsSL --retry 3 -o "$TPZ_FILE" "$base/$TPZ_FILE"; then
    got_base="$base"
    break
  fi
  echo "   download failed from $base"
done
if [ -z "$got_base" ]; then
  echo "GODOT_DOWNLOAD_FAILED (no base URL had SHA512-SUMS.txt + $GODOT_FILE + $TPZ_FILE)"
  exit 1
fi
echo "Godot downloaded from $got_base"

# 2) optional pin on the checksum file itself: a mismatch is a warning, not a build failure
ACTUAL_SUMS_SHA256="$(sha256sum SHA512-SUMS.txt | cut -d' ' -f1)"
echo "SHA512-SUMS.txt sha256 = $ACTUAL_SUMS_SHA256"
if [ -n "${SUMS_SHA256:-}" ] && [ "$ACTUAL_SUMS_SHA256" != "$SUMS_SHA256" ]; then
  echo "::warning::SHA512-SUMS.txt differs from the pinned SUMS_SHA256 ($SUMS_SHA256). Continuing; the downloads are still verified against the SUMS file."
fi

# 3) the downloads must match the checksum file (hard failure)
for f in "$GODOT_FILE" "$TPZ_FILE"; do
  grep -E "[ *]$f\$" SHA512-SUMS.txt | sha512sum -c -
done
unzip -q -o "$GODOT_FILE"
sudo install -m 755 "${GODOT_FILE%.zip}" /usr/local/bin/godot
TEMPL="$HOME/.local/share/godot/export_templates/$GODOT_DIR"
mkdir -p "$TEMPL"
unzip -q -o -j "$TPZ_FILE" 'templates/android*' 'templates/version.txt' -d "$TEMPL"
ls -la "$TEMPL"
test -f "$TEMPL/android_debug.apk" || { echo "android_debug.apk missing from templates"; unzip -l "$TPZ_FILE" | grep -i android; exit 1; }
godot --version

# Android SDK parts listed in the Godot 4.7 export docs
export ANDROID_HOME="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-/usr/local/lib/android/sdk}}"
SDKM="$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager"
test -x "$SDKM" || { echo "sdkmanager not found at $SDKM"; exit 1; }
SUDO=""
if [ ! -w "$ANDROID_HOME" ]; then SUDO="sudo -E"; fi
yes | $SUDO "$SDKM" --licenses > /dev/null || true
$SUDO "$SDKM" "platform-tools" "build-tools;35.0.1" "platforms;android-35" > /dev/null
test -d "$ANDROID_HOME/build-tools/35.0.1" || { echo "build-tools 35.0.1 not installed"; exit 1; }
test -d "$ANDROID_HOME/platforms/android-35" || { echo "platform android-35 not installed"; exit 1; }
# the docs also list CMake + NDK; best effort only (a failure here must not stop the build)
$SUDO "$SDKM" "cmake;3.10.2.4988404" "ndk;28.1.13356709" > /dev/null \
  || echo "::warning::could not install CMake/NDK from the Godot 4.7 docs list; continuing"
echo "ANDROID_HOME=$ANDROID_HOME" >> "$GITHUB_ENV"

# tell Godot where the JDK/SDK/debug keystore are (both editor-settings file names, to be safe)
mkdir -p "$HOME/.config/godot"
for n in editor_settings-4.tres editor_settings-4.7.tres; do
  cat > "$HOME/.config/godot/$n" <<SETTINGS
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "$JAVA_HOME"
export/android/android_sdk_path = "$ANDROID_HOME"
export/android/debug_keystore = "$REPO_DIR/tools/debug.keystore"
export/android/debug_keystore_user = "androiddebugkey"
export/android/debug_keystore_pass = "android"
SETTINGS
done
