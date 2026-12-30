#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
chmod +x "${ROOT}/tools/"*.sh
echo "== Importación =="
"${ROOT}/tools/detect_import_errors.sh"
echo "== GDScript =="
"${ROOT}/tools/validate_gdscript.sh"
echo "== Tests headless =="
"${ROOT}/tools/run_headless_tests.sh"
echo "== Costa sala 01 headless =="
SANDBOX_HEADLESS=1 "${ROOT}/tools/run_playable_scene.sh"
echo "== TechnicalSandbox headless =="
SANDBOX_HEADLESS=1 "${ROOT}/tools/run_technical_sandbox.sh"
echo "== Laboratorio gráfico headless =="
SANDBOX_HEADLESS=1 PLAYABLE_SCENE=res://scenes/technical/graphics_lab.tscn "${ROOT}/tools/run_playable_scene.sh"
echo "== CombatLab headless =="
SANDBOX_HEADLESS=1 PLAYABLE_SCENE=res://scenes/technical/combat_lab.tscn "${ROOT}/tools/run_playable_scene.sh"
echo "== EnemyLab headless =="
SANDBOX_HEADLESS=1 PLAYABLE_SCENE=res://scenes/technical/enemy_lab.tscn "${ROOT}/tools/run_playable_scene.sh"
echo "== Exportación de desarrollo =="
set +e
"${ROOT}/tools/export_dev.sh"
export_code=$?
set -e
if [[ "${export_code}" -eq 2 ]]; then
  echo "Exportación omitida: faltan plantillas."
elif [[ "${export_code}" -ne 0 ]]; then
  exit "${export_code}"
fi
echo "QA V0.1.4.1 completado."
