# Changelog

## V0.1.0 — 2026-12-29

Build jugable integrada de Costa del Apocalipsis con combate y progresión básica. **Pendiente de confirmación del propietario.**

### Añadido

- Movimiento avanzado de ALIA (`PlayerMovementConfig`, dash, doble salto, salto variable)
- Combate v1 (`AliaCombat`, `CombatConfig`, `CombatFeedback` autoload)
- Enemigos provisionales: soldado condenado, criatura alada, guardián corrupto
- Recogida de almas, HUD (vida, almas, reliquias), menú de pausa
- Guardado versión 3 (vida, respawn, almas)
- Sección Costa ampliada (~96 tiles), respawn, entrada bloqueada, marcador de jefe futuro
- Diagnóstico F3 ampliado (renderer, ms, enemigos, partículas)
- Indicador visible de versión, rama y commit (`BuildIdentity`)
- Scripts de automatización `.sh` / `.ps1`, `assets/art_pipeline/ESPECIFICACION_ARTE_ES.md`
- `docs/consolidated-v010-report.md`

### Cambiado

- Versión de aplicación y escena principal siguen en Costa Sala 01
- `SaveGameData.CURRENT_VERSION` = 3

### No incluido

- Arte final, cinemáticas, catálogo definitivo de reliquias, reglas avanzadas de Juicio
- Documento Maestro de Preproducción V0.1 (no encontrado)

## V0.0.2 — 2026-12-29

Primera sala jugable provisional (absorbida en V0.1.0).

## V0.0.1 — 2026-12-29

Base técnica inicial confirmada por el propietario.