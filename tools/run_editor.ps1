param([string]$GodotPath = $env:GODOT_PATH)
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
if (-not $GodotPath) { $GodotPath = "godot" }
Set-Location $Root
& $GodotPath --path $Root --editor @args