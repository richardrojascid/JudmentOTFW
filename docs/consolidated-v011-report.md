# Informe consolidado V0.1.1 — Judgment of the Fallen Wings

**Rama:** `develop`  
**Estado:** Implementada en repositorio. **No aprobada** hasta confirmación del propietario.  
**Documento Maestro de Preproducción V0.1:** no encontrado en repositorio, Project store ni user store (ausencia registrada; no se inventó contenido).

## Resumen

V0.1.1 deja jugable la primera sección de la Costa del Apocalipsis con presentación 2.5D provisional, clima de tormenta, cámara ampliada, VFX de combate y laboratorio gráfico. Se conservan movimiento, combate, enemigos, HUD, guardado, TechnicalSandbox y el indicador de versión/rama/commit.

## Implementado

1. `DepthStage` con planos: cielo/horizonte, arquitectura distante, arquitectura intermedia, plano jugable y primer plano. Parallax independiente, haze, luces de acento y mar con shader de oleaje.
2. Costa ampliada a 128 tiles. Siguen aparición de ALIA, plataformas originales, reliquia, respawn, entrada bloqueada y zona de jefe. Se añadieron pecios, columnas, vegetación, almas suspendidas, fortaleza y un soldado extra en el tramo nuevo.
3. `WeatherController` con modos lluvia, niebla, cenizas, nieve, viento, relámpagos, magia y almas. La Costa usa el preset `costa_storm`.
4. Cámara: seguimiento, look-ahead, zoom dinámico moderado, límites por zona, sacudida configurable, encuadre de entrada y de zona de jefe.
5. `AliaPresentation` separada del combate: idle, caminar, correr, salto, caída, aterrizaje, dash, ataque, bloqueo, daño, muerte y alas. Variantes Expiación y Condena por tinte provisional.
6. `CombatVfx` conectado a hitbox, bloqueo, contraataque, daño al jugador, recogida de almas y desaparición de enemigos.
7. Perfiles Bajo/Medio/Alto con diferencias en partículas, luces, sombras, niebla, postproceso y complejidad ambiental.
8. Laboratorio `scenes/technical/graphics_lab.tscn`.
9. Versión `0.1.1` en `project.godot` y `App.GAME_VERSION`.

## Pendiente / fuera de alcance

- Arte y animación finales
- Jefe jugable y apertura de la fortaleza
- Juicio avanzado con cambio real de apariencia
- Confirmación de 60 FPS en el PC del propietario
- Documento Maestro de Preproducción V0.1 (no localizado)

## Pruebas reales (VM cloud, 2026-12-29)

Godot: `4.8.stable.official.6b1d9928d`  
Display de medición: `DISPLAY=:1`, OpenGL Compatibility, Mesa llvmpipe.

| Paso | Resultado real |
|------|----------------|
| Importación | OK |
| Validación GDScript | `checked=48 failed=0 RESULT=OK` |
| Tests headless | `passed=85 failed=0 RESULT=OK` |
| Costa headless | exit 0, sin errores bloqueantes |
| TechnicalSandbox headless | exit 0 |
| Laboratorio headless | exit 0 |

La cobertura anterior era 50/50. Esta corrida amplía a 85 aserciones, todas en verde.

## FPS medidos en esta VM

No son el FPS del PC del propietario. Hardware de esta VM: Mesa llvmpipe. Renderer: `gl_compatibility`. Escena: Costa. Muestra: 180 fotogramas.

| Perfil | FPS medido en esta VM |
|--------|------------------------|
| low | 60 |
| medium | 46 (otra muestra previa: 44 y 47) |
| high | 44 |

Objetivo 60 FPS: equipo de referencia del propietario (RTX 3050), que ya midió 60 FPS en V0.1.0. No se apagó la estética 2.5D para inflar el número de esta VM.

## Capturas

Capturas de viewport 640×360 con la escena visible (no negras), tomadas con ventana Godot en `DISPLAY=:1`:

- Costa V0.1.1
- Laboratorio gráfico

Copias en el Project store: `media/v011-costa-playable.png`, `media/v011-graphics-lab.png`, `media/v011-costa-window.png`, `media/v011-lab-window.png`. El indicador visible muestra `V0.1.1`, la rama `develop` y el commit real de HEAD.

## Recursos provisionales

Todo `assets/provisional/v011/` es original y provisional: fondos, mar, pecios, columnas, vegetación, fortaleza, hoja de ALIA, tintes, partículas y shaders. Sustituibles sin cambiar controladores de gameplay.

## Problemas conocidos

- FPS de medium/high en esta VM por debajo de 60 por render software; no extrapolar al PC del propietario.
- Arte pixel provisional, no final. ALIA sigue identificada como marcador.
- El perfil `high` declara Forward+ pero el proyecto arranca en Compatibility.
- Jefe y fortaleza son zona preparada, no encuentro jugable.
- El commit del indicador se actualiza al commitear; las capturas finales deben mostrar el hash real de `develop`.
