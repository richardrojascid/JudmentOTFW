#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-godot}"
OUT_DIR="${ROOT}/tools/qa_output"
mkdir -p "${OUT_DIR}"
LOG="${OUT_DIR}/headless_tests.log"
echo "Ejecutando tests headless" | tee "${LOG}"
set +e
"${GODOT_BIN}" --headless --path "${ROOT}" --scene res://tests/test_runner.tscn >> "${LOG}" 2>&1
code=$?
set -e
cat "${LOG}"
exit "${code}"
