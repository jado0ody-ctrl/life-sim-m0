#!/usr/bin/env bash
# Import once, probe the real downloaded models, then run the Linux checks.
# Works from wherever the project folder is (it changes into its own folder first).
set -uo pipefail
cd "$(dirname "$0")/.."
mkdir -p logs

fail_import() {
  echo "IMPORT_FAILED: $1"
  echo "--- last lines of logs/import.log ---"
  tail -n 60 logs/import.log
  exit 1
}

echo "== Godot import"
godot --headless --path . --import > logs/import.log 2>&1
rc=$?
[ "$rc" -eq 0 ] || fail_import "godot exited with code $rc"

# Godot can need a second pass before new class_name scripts are registered.
# Repeat the import only when the class cache really lacks our classes.
if ! grep -q "AssetLib" .godot/global_script_class_cache.cfg 2>/dev/null; then
  echo "== class cache incomplete after the first import; importing once more"
  godot --headless --path . --import >> logs/import.log 2>&1
  rc=$?
  [ "$rc" -eq 0 ] || fail_import "second import exited with code $rc"
  grep -q "AssetLib" .godot/global_script_class_cache.cfg 2>/dev/null || fail_import "script classes are still not registered"
fi

# Errors that must never be ignored (broken scripts, models that failed to import)
if grep -nE "SCRIPT ERROR|Parse Error|Error importing|Failed to import|Error loading|Failed loading resource" logs/import.log > logs/import_errors.txt; then
  head -n 40 logs/import_errors.txt
  fail_import "Godot reported import or script errors (listed above)"
fi
echo "other ERROR lines in the import log (informational; the asset probe below is the real gate): $(grep -c '^ERROR' logs/import.log || true)"

echo "== Asset import probe"
godot --headless --path . --script res://tests/asset_probe.gd 2>&1 | tee logs/probe.log
probe_rc=${PIPESTATUS[0]}

echo "== Linux checks"
godot --headless --path . --script res://tests/run_tests.gd 2>&1 | tee logs/tests.log
tests_rc=${PIPESTATUS[0]}

echo "probe exit code: $probe_rc | tests exit code: $tests_rc"
if [ "$probe_rc" -ne 0 ] || [ "$tests_rc" -ne 0 ]; then
  exit 1
fi
