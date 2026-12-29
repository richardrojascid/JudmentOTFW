# Plan de pruebas — V0.0.2

## Objetivo

Comprobar que el proyecto abre, que la sala Costa del Apocalipsis — Sala 01 corre, que TechnicalSandbox sigue siendo válido para regresión y que no hay errores de sintaxis ni referencias rotas.

## Entorno

- Godot 4.x estable (preparado con 4.8.stable)
- Terminal
- Git

## Pruebas

1. Importación de recursos: `./tools/detect_import_errors.sh`
2. Validación GDScript: `./tools/validate_gdscript.sh`
3. Tests headless: `./tools/run_headless_tests.sh`
4. Escena jugable principal: `SANDBOX_HEADLESS=1 ./tools/run_playable_scene.sh`
5. TechnicalSandbox (regresión): `SANDBOX_HEADLESS=1 ./tools/run_technical_sandbox.sh`
6. QA completo: `./tools/qa_all.sh`
7. Apertura del editor: `godot --path . --editor`
8. Ejecución visible de la sala principal y captura si hay display (`tools/capture_playable_screenshot.gd`)
9. Exportación de desarrollo solo si hay plantillas: `./tools/export_dev.sh` (código de salida 2 = omitida)

## Criterios de aceptación V0.0.2

- La escena principal carga y genera tiles, ALIA, cámara y reliquia de prueba
- Coyote time y jump buffer no rompen el movimiento en headless
- El guardado versión 2 persiste posición y reliquias en slot de prueba
- TechnicalSandbox sigue ejecutándose sin errores fatales
- Documentación y CHANGELOG reflejan el alcance real
- No se inventan resultados de pruebas

## Qué no se prueba en V0.0.2

Combate, enemigos, cinemáticas, progresión narrativa, audio final, exportación comercial obligatoria.

## Registro

Los resultados reales se anotan en `docs/v002-closing-report.md` del Agent Store del proyecto.