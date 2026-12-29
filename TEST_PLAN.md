# Plan de pruebas — V0.1.2

## Objetivo

Validar que V0.1.2 abre, la Costa sigue jugable, TechnicalSandbox y el laboratorio gráfico no regresionan, CombatLab carga, y el combate evolucionado no deja estados bloqueados.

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
7. CombatLab: `SANDBOX_HEADLESS=1 PLAYABLE_SCENE=res://scenes/technical/combat_lab.tscn ./tools/run_playable_scene.sh`
8. `./tools/qa_all.sh`
9. FPS con display: `godot --path . --scene res://tools/measure_fps_runner.tscn`
10. Captura: `godot --path . --scene res://tools/capture_screenshot_runner.tscn -- --screenshot-output=ruta.png`

## Criterios de aceptación V0.1.2

- Escena principal Costa carga
- ALIA: mover, saltar, planear, dash, atacar, bloquear, parry, recibir daño, morir y reaparecer
- Combo, hitboxes y daño una vez por impacto
- Reliquia, almas, enemigos, HUD de energía e indicador `V0.1.2 | rama | commit`
- CombatLab, TechnicalSandbox y laboratorio gráfico cargan
- Tests headless: `RESULT=OK` sin bajar de la cobertura previa (85)

## Qué no se prueba automáticamente

Balance fino, mando real, Forward+ en Vulkan, 60 FPS en RTX 3050, arte final.

## Registro

`docs/consolidated-v012-report.md`
