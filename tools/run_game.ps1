param(
  [string]$GodotPath = $env:GODOT_PATH
)
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
if (-not $GodotPath) {
  $candidates = @(
    "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.8-stable_win64.exe",
    "C:\Program Files\Godot\Godot_v4.8-stable_win64.exe",
    "godot"
  )
  foreach ($c in $candidates) {
    if (Get-Command $c -ErrorAction SilentlyContinue) { $GodotPath = $c; break }
  }
}
if (-not $GodotPath) { throw "Godot no encontrado. Defina GODOT_PATH." }
& $GodotPath --version
Set-Location $Root
& $GodotPath --path $Root @args