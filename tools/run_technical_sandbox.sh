#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-godot}"
OUT_DIR="${ROOT}/tools/qa_output"
mkdir -p "${OUT_DIR}"
LOG="${OUT_DIR}/technical_sandbox.log"
HEADLESS_FLAG=()
if [[ "${SANDBOX_HEADLESS:-0}" == "1" ]]; then
  HEADLESS_FLAG=(--headless)
fi
echo "Ejecutando TechnicalSandbox" | tee "${LOG}"
set +e
"${GODOT_BIN}" "${HEADLESS_FLAG[@]}" --path "${ROOT}" --scene res://scenes/technical/technical_sandbox.tscn --quit-after "${SANDBOX_FRAMES:-90}" >> "${LOG}" 2>&1
code=$?
set -e
cat "${LOG}"
if grep -E -n "ERROR:|Parse Error|Failed to load|Cannot open file" "${LOG}" | grep -v "ERROR: Condition"; then
  echo "TechnicalSandbox reportó errores" | tee -a "${LOG}"
  exit 1
fi
exit "${code}"
