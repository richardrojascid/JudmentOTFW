#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-godot}"
OUT_DIR="${ROOT}/tools/qa_output"
EXPORT_DIR="${ROOT}/export"
mkdir -p "${OUT_DIR}" "${EXPORT_DIR}"
LOG="${OUT_DIR}/export_dev.log"
TEMPLATES_DIR="${HOME}/.local/share/godot/export_templates"
PRESET="${EXPORT_PRESET:-Linux Desktop}"
OUTPUT="${EXPORT_DIR}/judgment_v010_dev.x86_64"

if [[ ! -d "${TEMPLATES_DIR}" ]] || [[ -z "$(ls -A "${TEMPLATES_DIR}" 2>/dev/null || true)" ]]; then
  echo "Plantillas de exportación no disponibles en ${TEMPLATES_DIR}." | tee "${LOG}"
  echo "La exportación de desarrollo se omite hasta instalar plantillas oficiales de Godot." | tee -a "${LOG}"
  exit 2
fi

echo "Exportando preset '${PRESET}'" | tee "${LOG}"
set +e
"${GODOT_BIN}" --headless --path "${ROOT}" --export-debug "${PRESET}" "${OUTPUT}" >> "${LOG}" 2>&1
code=$?
set -e
cat "${LOG}"
exit "${code}"
