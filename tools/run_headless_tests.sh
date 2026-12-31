#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-godot}"
OUT_DIR="${ROOT}/tools/qa_output"
mkdir -p "${OUT_DIR}"
LOG="${OUT_DIR}/headless_tests.log"
# SaveManager desvía el guardado de la suite a una carpeta temporal en todos los sistemas.
# XDG_DATA_HOME y APPDATA aíslan además el resto de user:// en Linux y Windows.
TEST_DATA="${OUT_DIR}/headless_userdata"
rm -rf "${TEST_DATA}"
mkdir -p "${TEST_DATA}"
echo "Ejecutando tests headless" | tee "${LOG}"
set +e
APPDATA="${TEST_DATA}" XDG_DATA_HOME="${TEST_DATA}" "${GODOT_BIN}" --headless --path "${ROOT}" --scene res://tests/test_runner.tscn >> "${LOG}" 2>&1
code=$?
set -e
cat "${LOG}"
exit "${code}"
