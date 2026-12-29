# Plan de pruebas — V0.1.0

## Objetivo

Validar build integrada: Costa explorables, ALIA controlable, combate, daño, almas, reliquias, muerte/respawn, HUD, parallax, FPS y ausencia de errores bloqueantes en QA automatizado.

## Entorno

- Godot 4.8.stable (o 4.x estable)
- Linux: `./tools/qa_all.sh` o Windows con Godot + Git Bash para tests

## Pruebas automatizadas

1. `./tools/detect_import_errors.sh`
2. `./tools/validate_gdscript.sh`
3. `./tools/run_headless_tests.sh`
4. `SANDBOX_HEADLESS=1 ./tools/run_playable_scene.sh`
5. `SANDBOX_HEADLESS=1 ./tools/run_technical_sandbox.sh`
6. `./tools/qa_all.sh`
7. FPS (con display): `godot --path . --scene res://tools/measure_fps_runner.tscn`
8. Captura: `godot --path . --scene res://tools/capture_screenshot_runner.tscn --screenshot-output=ruta.png`
9. `./tools/export_dev.sh` (código 2 = omitida sin plantillas)

## Criterios de aceptación V0.1.0

- Proyecto abre; escena principal Costa carga
- ALIA: mover, saltar, dash, atacar (sin crash)
- Enemigos presentes; daño bidireccional
- Almas y reliquia de prueba; muerte y respawn
- HUD y F3 visibles en ejecución con display
- Tests headless: `RESULT=OK`

## Qué no se prueba automáticamente

Balance fino de combate, mando en hardware real, Forward+ en Vulkan, exportación sin plantillas.

## Registro

`docs/consolidated-v010-report.md` y Agent Store `docs/consolidated-v010-report.md`.