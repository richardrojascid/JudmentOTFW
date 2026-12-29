# Changelog

## V0.0.2 — 2026-12-29

Primera sala jugable provisional y sistemas de soporte acordados en la propuesta aprobada. **Pendiente de confirmación del propietario.**

### Añadido

- Controlador provisional de ALIA con coyote time, jump buffer y colisiones revisadas
- Escena `CostaApocalipsisSala01` como escena principal jugable
- Cámara con look-ahead y zonas (`CameraZone`)
- Reliquia de prueba con interacción (tecla E) y persistencia en guardado
- Guardado de posición y escena en slot 0 (`SaveGameData` versión 2)
- Arte provisional mejorado en tileset y sprite de reliquia
- `docs/GRAPHICS_PROFILE_REVIEW.md` con notas para hardware real
- Script `tools/run_playable_scene.sh` y captura de pantalla opcional

### Mantenido

- TechnicalSandbox para regresión QA
- Perfiles gráficos, localización CSV, autoloads y arquitectura V0.0.1

### No incluido

- Combate completo, enemigos finales, cinemáticas, reglas avanzadas de Juicio, catálogo definitivo de reliquias, arte final

## V0.0.1 — 2026-12-29

Base técnica inicial. El propietario confirmó el 2026-12-29 que el proyecto funciona.

### Publicación

- El propietario autorizó commit y push. V0.0.1 quedó en `origin/develop`.