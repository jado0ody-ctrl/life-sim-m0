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
  # record what the zip really contains (file types and a few names) so problems are visible in the build summary
  echo "CONTENT $slug: $(unzip -Z1 "$zip" | grep -v '/$' | sed -E 's/.*\.([A-Za-z0-9]+)$/\1/' | tr 'A-Z' 'a-z' | sort | uniq -c | sort -rn | awk '{printf "%s=%s ", $2, $1}')" | tee -a "$SRC"
  echo "SAMPLE $slug: $(unzip -Z1 "$zip" | grep -v '/$' | head -8 | tr '\n' ';')" | tee -a "$SRC"
  # drop things the game never uses (sprites, previews, Unity packages, unsupported formats)
  find "$OUT/$slug" -type d \( -iname 'isometric' -o -iname 'topdown' -o -iname 'sprites*' -o -iname 'previews' \) -prune -exec rm -rf {} + 2>/dev/null || true
  find "$OUT/$slug" -type f \( -iname '*.stl' -o -iname '*.blend' -o -iname '*.unitypackage' -o -iname 'preview*' -o -iname 'isometric*' -o -iname 'sample*' \) -delete
done

# Build the model manifest. Older Kenney packs (e.g. Furniture Kit 1.0) ship OBJ/FBX/DAE instead of GLB,
# so every importable format is accepted; per model name the best format wins (glb > gltf > fbx > dae > obj)
# and the worse duplicates are deleted so they are not imported or exported.
python3 - "$OUT" "$SRC" <<'PY'
import collections, json, os, sys

root, src = sys.argv[1], sys.argv[2]
PREF = [".glb", ".gltf", ".fbx", ".dae", ".obj"]
found = collections.defaultdict(list)          # (pack, name) -> [paths]
seen_ext = collections.defaultdict(collections.Counter)
for dirpath, _, files in os.walk(root):
    pack = os.path.relpath(dirpath, root).split(os.sep)[0]
    for f in files:
        name, ext = os.path.splitext(f)
        ext = ext.lower()
        if ext in PREF:
            found[(pack, name.lower())].append(os.path.join(dirpath, f))
            seen_ext[pack][ext] += 1

manifest, used_ext, removed = [], collections.defaultdict(collections.Counter), 0
for (pack, name), paths in sorted(found.items()):
    best = min(PREF.index(os.path.splitext(p)[1].lower()) for p in paths)
    for p in sorted(paths):
        if PREF.index(os.path.splitext(p)[1].lower()) == best:
            manifest.append("res://" + p.replace(os.sep, "/"))
            used_ext[pack][os.path.splitext(p)[1].lower()] += 1
        else:
            os.remove(p)
            removed += 1

lines = []
packs = sorted(set(os.listdir(root)))
bad = []
for pack in packs:
    n = sum(used_ext[pack].values())
    lines.append("MODELS %s: found formats %s -> using %d models %s" % (pack, dict(seen_ext[pack]), n, dict(used_ext[pack])))
    if n == 0:
        bad.append(pack)
lines.append("Removed %d lower-priority duplicate-format files" % removed)
with open(src, "a") as fh:
    fh.write("\n".join(lines) + "\n")
print("\n".join(lines))
with open("assets/manifest.json", "w") as fh:
    json.dump(sorted(manifest), fh)
print("Models in manifest: %d" % len(manifest))
if bad:
    print("NO_MODELS_FOUND " + ", ".join(bad))
    sys.exit(1)
PY

echo "--- inventory (names only, first 200) ---"
python3 -c 'import json;print("\n".join(p.replace("res://assets/kenney/","") for p in json.load(open("assets/manifest.json"))[:200]))'
