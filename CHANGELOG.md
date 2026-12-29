# Changelog

## V0.1.2 — 2026-12-29

ALIA Combat Evolution. **Pendiente de confirmación del propietario.** No se declara aprobada.

### Añadido

- Planeo, dash aéreo, recuperación al aterrizar y controlador de movimiento ampliado
- Combo terrestre de 3, ataque descendente, dash ofensivo, parry con ventana, contraataque tras parry y ejecución
- Energía Celestial provisional y HUD
- Arquitectura de transformación Neutral / Expiación / Condena
- CombatLab `scenes/technical/combat_lab.tscn`
- Manifiesto y especificación de animación
- Recursos provisionales en `assets/provisional/v012/`
- Controles documentados en `CONTROLS.md`
- Informe `docs/consolidated-v012-report.md`

### Cambiado

- Versión `0.1.2` en `project.godot` y `App.GAME_VERSION`
- Hitboxes aplican daño una vez por activación
- Parry reutiliza la tecla de bloqueo (U / LB) con ventana configurable
- Costa: encuentros de prueba de combate terrestre, aéreo, descendente, parry y ejecución

### Conservado

- Escena principal Costa, profundidad 2.5D, clima, parallax, luces, TechnicalSandbox y laboratorio gráfico

### No incluido

- Arte final, jefe jugable, Juicio completo, balance definitivo

## V0.1.1 — 2026-12-29

Presentación 2.5D de la primera sección de la Costa. **Pendiente de confirmación del propietario.** No se declara aprobada.

### Añadido

- `DepthStage` con planos cielo/horizonte, arquitectura distante, arquitectura intermedia, plano jugable y primer plano
- Clima reutilizable `WeatherController` y preset `costa_storm`
- Laboratorio gráfico
- Presentación de ALIA (`AliaPresentation`) y VFX de combate (`CombatVfx`)
- Recursos provisionales en `assets/provisional/v011/`
- Informe `docs/consolidated-v011-report.md`

### Cambiado

- Versión `0.1.1` en `project.godot` y `App.GAME_VERSION`
- Costa ampliada a 128 tiles; se conservan aparición, plataformas originales, reliquia, respawn y entrada bloqueada
- Perfiles gráficos con niebla, sombras, postproceso y complejidad ambiental
- Cámara: zoom dinámico moderado, encuadre de entrada y de zona de jefe

### Conservado

- TechnicalSandbox, movimiento, combate, enemigos, HUD, guardado e indicador de versión/rama/commit

### No incluido

- Arte final, jefe jugable, Juicio avanzado
- Documento Maestro de Preproducción V0.1 (no encontrado)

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
