# Plan de pruebas — V0.1.1

## Objetivo

Validar que V0.1.1 abre, la Costa sigue jugable, TechnicalSandbox no regresiona, el laboratorio carga, y la presentación 2.5D no rompe combate ni HUD.

## Entorno

- Godot 4.8.stable
- Linux: `./tools/qa_all.sh`

## Pruebas automatizadas

1. `./tools/detect_import_errors.sh`
2. `./tools/validate_gdscript.sh`
3. `./tools/run_headless_tests.sh`
4. `SANDBOX_HEADLESS=1 ./tools/run_playable_scene.sh`
5. `SANDBOX_HEADLESS=1 ./tools/run_technical_sandbox.sh`
6. Laboratorio: `SANDBOX_HEADLESS=1 PLAYABLE_SCENE=res://scenes/technical/graphics_lab.tscn ./tools/run_playable_scene.sh`
7. `./tools/qa_all.sh`
8. FPS con display: `godot --path . --scene res://tools/measure_fps_runner.tscn`
9. Captura: `godot --path . --scene res://tools/capture_screenshot_runner.tscn -- --screenshot-output=ruta.png`

## Criterios de aceptación V0.1.1

- Escena principal Costa carga
- ALIA: mover, saltar, dash, atacar, recibir daño, morir y reaparecer
- Reliquia, almas, enemigos, HUD e indicador `V0.1.1 | rama | commit`
- Cinco planos de profundidad, clima y laboratorio presentes
- Tests headless: `RESULT=OK` sin bajar de la cobertura previa (50)

## Qué no se prueba automáticamente

Balance fino, mando real, Forward+ en Vulkan, 60 FPS en RTX 3050, arte final.

## Registro

`docs/consolidated-v011-report.md`
