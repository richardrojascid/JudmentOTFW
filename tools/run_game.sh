#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-godot}"
if ! command -v "${GODOT}" >/dev/null 2>&1; then
  echo "Godot no encontrado. Instale Godot 4.x o defina GODOT=/ruta/godot"
  exit 1
fi
"${GODOT}" --version
cd "${ROOT}"
exec "${GODOT}" --path . "$@"