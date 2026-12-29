#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
chmod +x "${ROOT}/tools/"*.sh 2>/dev/null || true
exec "${ROOT}/tools/qa_all.sh" "$@"