#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "${ROOT}"
if [[ -d .git ]]; then
  if git diff --quiet && git diff --cached --quiet; then
  echo "Git limpio; omitiendo pull (evita conflictos con cambios locales)."
  else
  echo "ADVERTENCIA: hay cambios locales sin commit; no se hace pull."
  fi
fi
"${ROOT}/tools/detect_import_errors.sh"
"${ROOT}/tools/run_headless_tests.sh"
exec "${ROOT}/tools/run_game.sh"