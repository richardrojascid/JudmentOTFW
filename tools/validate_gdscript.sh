#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-godot}"
OUT_DIR="${ROOT}/tools/qa_output"
mkdir -p "${OUT_DIR}"
LOG="${OUT_DIR}/validate_gdscript.log"
echo "Validando GDScript con ${GODOT_BIN}" | tee "${LOG}"
set +e
"${GODOT_BIN}" --headless --path "${ROOT}" --scene res://tests/validate_scripts.tscn >> "${LOG}" 2>&1
code=$?
set -e
cat "${LOG}"
if grep -E -n "SCRIPT ERROR|Parse Error|Compile Error" "${LOG}"; then
  echo "GDScript validation: FAIL" | tee -a "${LOG}"
  exit 1
fi
exit "${code}"
