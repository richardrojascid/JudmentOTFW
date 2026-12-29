#!/usr/bin/env bash
# QA completo para agentes en Linux (V0.1.0).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export DISPLAY="${DISPLAY:-:1}"
cd "${ROOT}"
chmod +x tools/*.sh
./tools/qa_all.sh