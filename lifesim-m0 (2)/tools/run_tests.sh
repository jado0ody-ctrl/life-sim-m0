#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")/.."
mkdir -p logs
godot --headless --path . --import > logs/import.log 2>&1 || true
godot --headless --path . --import >> logs/import.log 2>&1 || true
godot --headless --path . --script res://tests/run_tests.gd 2>&1 | tee logs/tests.log
exit "${PIPESTATUS[0]}"
