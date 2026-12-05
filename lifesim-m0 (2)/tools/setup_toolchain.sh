#!/usr/bin/env bash
# Installs pinned Godot + Android export templates, verifying official SHA-512 sums.
set -euo pipefail
: "${RELEASE_URL:?}" "${SUMS_SHA256:?}" "${GODOT_DIR:?}" "${GODOT_FILE:?}" "${TPZ_FILE:?}"
mkdir -p "$HOME/godot-dl"
cd "$HOME/godot-dl"
curl -fsSL -o SHA512-SUMS.txt "$RELEASE_URL/SHA512-SUMS.txt"
# 1) the official checksum file must match the hash pinned from an independent mirror
echo "$SUMS_SHA256  SHA512-SUMS.txt" | sha256sum -c -
# 2) the downloads must match the official checksum file
for f in "$GODOT_FILE" "$TPZ_FILE"; do
  curl -fsSL -o "$f" "$RELEASE_URL/$f"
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

# Android SDK parts the Godot 4.7 docs ask for
export ANDROID_HOME="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-/usr/local/lib/android/sdk}}"
SDKM="$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager"
test -x "$SDKM" || { echo "sdkmanager not found at $SDKM"; exit 1; }
yes | "$SDKM" --licenses > /dev/null || true
"$SDKM" "platform-tools" "build-tools;35.0.1" "platforms;android-35" > /dev/null
echo "ANDROID_HOME=$ANDROID_HOME" >> "$GITHUB_ENV"

# tell Godot where the JDK/SDK are (both editor-settings file names, to be safe)
mkdir -p "$HOME/.config/godot"
for n in editor_settings-4.tres editor_settings-4.7.tres; do
  cat > "$HOME/.config/godot/$n" <<SETTINGS
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "$JAVA_HOME"
export/android/android_sdk_path = "$ANDROID_HOME"
SETTINGS
done
