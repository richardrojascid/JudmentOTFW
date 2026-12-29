# Plan de pruebas — V0.0.1

## Objetivo

Comprobar que el proyecto abre, que TechnicalSandbox corre y que no hay errores de sintaxis ni referencias rotas.

## Entorno

- Godot 4.x estable
- Terminal
- Git

## Pruebas

1. Importación de recursos: `./tools/detect_import_errors.sh`
2. Validación GDScript: `./tools/validate_gdscript.sh` (escena `tests/validate_scripts.tscn`)
3. Tests headless: `./tools/run_headless_tests.sh` (escena `tests/test_runner.tscn`)
4. Ejecución de TechnicalSandbox: `SANDBOX_HEADLESS=1 ./tools/run_technical_sandbox.sh`
5. Apertura del editor: `godot --path . --editor`
6. Ejecución visible del sandbox y captura si hay display
7. Exportación de desarrollo solo si hay plantillas: `./tools/export_dev.sh`

## Criterios de aceptación

- Godot puede abrir el proyecto
- TechnicalSandbox puede ejecutarse
- No hay errores de sintaxis
- No hay referencias de recursos faltantes
- Existe la estructura de carpetas
- La documentación está disponible
- Las reglas de Cursor están configuradas
- Las pruebas iniciales se ejecutaron de verdad
- No existe un proyecto Unity original que haya que preservar; si aparece, debe permanecer intacto

## Qué no se prueba en V0.0.1

Combate, enemigos, cinemáticas, progresión, audio final y exportación comercial.

## Registro

Los resultados reales se anotan en el informe de cierre. No se inventan resultados.
