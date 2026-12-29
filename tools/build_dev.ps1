$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
if (Test-Path "$Root\tools\export_dev.sh") {
  bash "$Root/tools/export_dev.sh"
  exit $LASTEXITCODE
}
Write-Host "Instale plantillas de exportación de Godot y use export_presets.cfg"
exit 2