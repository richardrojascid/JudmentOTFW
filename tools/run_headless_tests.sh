#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-godot}"
OUT_DIR="${ROOT}/tools/qa_output"
mkdir -p "${OUT_DIR}"
LOG="${OUT_DIR}/headless_tests.log"
# user:// compartido con una partida abierta reescribe slot_0 y borra derrotas a mitad del test.
TEST_DATA="${OUT_DIR}/headless_userdata"
rm -rf "${TEST_DATA}"
mkdir -p "${TEST_DATA}"
echo "Ejecutando tests headless" | tee "${LOG}"
set +e
XDG_DATA_HOME="${TEST_DATA}" "${GODOT_BIN}" --headless --path "${ROOT}" --scene res://tests/test_runner.tscn >> "${LOG}" 2>&1
code=$?
set -e
cat "${LOG}"
exit "${code}"
