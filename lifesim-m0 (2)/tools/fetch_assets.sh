#!/usr/bin/env bash
# Downloads CC0 low-poly packs (Kenney) at build time, checks their licence text, writes a manifest.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=assets/kenney
rm -rf "$OUT" dl
mkdir -p "$OUT" dl assets
SRC=assets/asset_sources.txt
: > "$SRC"
UA="Mozilla/5.0 (X11; Linux x86_64) lifesim-m0-ci"

# slug -> fallback OpenGameArt page (Kenney also posts his packs there)
declare -A OGA=(
  [city-kit-suburban]="https://opengameart.org/content/city-kit-suburban"
  [furniture-kit]="https://opengameart.org/content/furniture-kit"
  [blocky-characters]="https://opengameart.org/content/blocky-characters"
)

find_link() { # $1 = html file, $2 = base url
  grep -oE 'https?://[^"'"'"' <>]+\.zip|/(media|sites)/[^"'"'"' <>]+\.zip' "$1" | head -1 | while read -r l; do
    case "$l" in
      http*) echo "$l" ;;
      *) echo "$2$l" ;;
    esac
  done
}

for slug in city-kit-suburban furniture-kit blocky-characters; do
  echo "== $slug"
  zip="dl/$slug.zip"
  got=""
  for attempt in "kenney|https://kenney.nl/assets/$slug|https://kenney.nl" "oga|${OGA[$slug]}|https://opengameart.org"; do
    IFS='|' read -r label page base <<< "$attempt"
    if curl -fsSL -A "$UA" -o "dl/$slug.$label.html" "$page"; then
      link=$(find_link "dl/$slug.$label.html" "$base" || true)
      if [ -n "$link" ] && curl -fsSL -A "$UA" -o "$zip" "$link" && unzip -tq "$zip" >/dev/null 2>&1; then
        got="$label $link"
        break
      fi
      echo "  $label: no usable zip link on $page"
    else
      echo "  $label: page fetch failed ($page)"
    fi
  done
  if [ -z "$got" ]; then
    echo "ASSET_FETCH_FAILED $slug"
    for f in dl/$slug.*.html; do [ -f "$f" ] && { echo "--- zip-ish lines in $f"; grep -oiE '[^"]{0,80}(zip|download)[^"]{0,80}' "$f" | head -15; }; done
    exit 1
  fi
  unzip -q -o "$zip" -d "$OUT/$slug"
  if ! grep -rliE "creative commons zero|CC0" "$OUT/$slug" --include='*icense*' --include='*.txt' >/dev/null 2>&1; then
    echo "LICENSE_NOT_CC0 $slug (no CC0 licence text found in the pack)"; exit 1
  fi
  echo "$slug | $got | sha256=$(sha256sum "$zip" | cut -d' ' -f1) | licence text: CC0 (found in pack)" | tee -a "$SRC"
  find "$OUT/$slug" -type f \( -iname '*.fbx' -o -iname '*.obj' -o -iname '*.dae' -o -iname '*.stl' -o -iname '*.blend' -o -iname 'preview*' -o -iname 'isometric*' -o -iname 'sample*' \) -delete
done

find "$OUT" -type f -name '*.glb' | sort | sed 's#^#res://#' | python3 -c 'import sys,json; print(json.dumps([l.strip() for l in sys.stdin]))' > assets/manifest.json
echo "GLB files in manifest: $(python3 -c 'import json;print(len(json.load(open("assets/manifest.json"))))')"
echo "--- inventory (first 150) ---"
sed 's#^res://assets/kenney/##' <(python3 -c 'import json;print("\n".join(json.load(open("assets/manifest.json"))))') | head -150
