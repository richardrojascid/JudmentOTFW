#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-godot}"
OUT_DIR="${ROOT}/tools/qa_output"
mkdir -p "${OUT_DIR}"
LOG="${OUT_DIR}/import.log"
echo "Importando recursos del proyecto" | tee "${LOG}"
set +e
"${GODOT_BIN}" --headless --path "${ROOT}" --import >> "${LOG}" 2>&1
code=$?
set -e
# Godot puede devolver 0 aunque imprima errores de recursos. Se inspecciona el log.
if grep -E -n "ERROR:|Parse Error|Failed to load|Cannot open file|No loader found" "${LOG}" | grep -v "ERROR: Condition"; then
  echo "Se detectaron posibles errores de importación. Revisar ${LOG}" | tee -a "${LOG}"
  exit 1
fi
if [[ "${code}" -ne 0 ]]; then
  echo "La importación terminó con código ${code}" | tee -a "${LOG}"
  exit "${code}"
fi
echo "Importación: OK" | tee -a "${LOG}"
exit 0
