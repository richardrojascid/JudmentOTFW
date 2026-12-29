param([string]$GodotPath = $env:GODOT_PATH)
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root
$dirty = git status --porcelain 2>$null
if ($dirty) { Write-Warning "Hay cambios locales; no se hace git pull." }
else { git pull origin develop 2>$null }
& "$PSScriptRoot\run_tests.ps1"
& "$PSScriptRoot\run_game.ps1" -GodotPath $GodotPath