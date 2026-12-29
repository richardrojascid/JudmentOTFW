$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
if (Test-Path "$Root\tools\qa_all.sh") {
  bash "$Root/tools/qa_all.sh"
  exit $LASTEXITCODE
}
Write-Host "Use Git Bash o WSL para qa_all.sh en Windows, o ejecute run_headless_tests desde el editor."
exit 1