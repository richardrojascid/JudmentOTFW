# Informe consolidado V0.1.2 — Judgment of the Fallen Wings

**Rama:** `develop`  
**Estado:** Implementada en repositorio. **No aprobada** hasta confirmación del propietario.  
**Documento Maestro de Preproducción V0.1:** no encontrado; no se inventó su contenido.

## Resumen

V0.1.2 evoluciona el movimiento y el combate de ALIA. Se conservan la Costa, el motor 2.5D, el clima, el parallax, la iluminación, TechnicalSandbox y el laboratorio gráfico. La escena principal sigue siendo la Costa.

## Implementado

1. Movimiento configurable: aceleración/desaceleración, salto variable de un solo corte, doble salto, dash terrestre y aéreo, coyote, jump buffer, planeo, recuperación al aterrizar y estados GROUND/AIR/DASH/GLIDE/LAND/HURT/DEAD.
2. Combate: combo ligero de 3, pesado, aéreo, descendente (bajar + K), dash ofensivo (L+J), bloqueo, parry con la misma tecla de bloqueo, contraataque tras parry perfecto, ejecución, aturdimiento, knockback, hitstop, i-frames, buffer y cancelación.
3. Precisión: machacar el ataque ligero aplica `mash_damage_scale`. El parry exige pulsar bloqueo en ventana.
4. Energía Celestial provisional, visible en el HUD, con ganchos `juicio_hook` para Expiación y Condena. Sin sistema moral completo.
5. Presentación separada, 24 estados, anclajes de cabello, alas y vestimenta. Hoja provisional, no arte final.
6. Transformación Neutral / Expiación / Condena y tecla F7 en CombatLab.
7. CombatLab en `scenes/technical/combat_lab.tscn`.
8. Costa con encuentros de prueba. Sin jefe definitivo.
9. Versión `0.1.2`. Indicador `V0.1.2 | develop | commit`.
10. Flag de desarrollo: `judgment/dev_unlock_all_abilities=true` y `App.DEV_UNLOCK_ALL_ABILITIES`.

## Controles nuevos

- `move_down` (S / abajo): ataque descendente junto con K en el aire
- `glide` (mantener salto al caer)
- `execute` (F / RB)
- Parry: misma tecla de bloqueo (U / LB) con ventana configurable

Detalle en `CONTROLS.md`.

## Pruebas reales (VM cloud, 2026-12-29)

Godot: `4.8.stable.official.6b1d9928d`  
Display: `DISPLAY=:1`, OpenGL Compatibility, Mesa llvmpipe.

| Paso | Resultado real |
|------|----------------|
| Importación | OK |
| Validación GDScript | `checked=54 failed=0 RESULT=OK` |
| Tests headless | `passed=152 failed=0 RESULT=OK` |
| Costa headless | exit 0 |
| TechnicalSandbox headless | exit 0 |
| Laboratorio gráfico headless | exit 0 |
| CombatLab headless | exit 0 |

La cobertura anterior era 85. Esta corrida amplía a 152 aserciones, todas en verde.

Durante la verificación se corrigió que `AliaCombat` era un `Node` y las hitboxes no seguían al cuerpo: un golpe ligero no aplicaba daño. Tras pasar el nodo a `Node2D`, el maniquí recibió 8 de daño y el test exige ese resultado.

## FPS medidos en esta VM

No son el FPS del PC del propietario. Hardware: Mesa llvmpipe. Renderer: `gl_compatibility`. Escena: Costa. Muestra: 180 fotogramas. En el momento de la medición había varias ventanas Godot abiertas en el mismo display.

| Perfil | FPS medido en esta VM |
|--------|------------------------|
| low | 27 |
| medium | 18 (otra muestra previa de esta sesión: 26) |
| high | 17 |

CombatLab visible mostró alrededor de 38–60 FPS según el overlay. Objetivo 60 FPS: PC del propietario (RTX 3050).

## Capturas y video

Capturas reales, no negras, con ventana visible:

- Costa V0.1.2
- CombatLab V0.1.2
- Video corto de CombatLab: acercamiento, combo y daño 18 en el contador

El indicador visible muestra `V0.1.2`, `develop` y el commit de HEAD en el momento de cada captura.

## Recursos provisionales

Todo `assets/provisional/v012/` es original y provisional: hoja de ALIA de 24 frames, maniquí, partículas y tintes. Especificación en `docs/alia_animation_spec.md`. No son arte final.

## Pendiente

- Confirmación del propietario
- Arte y animación finales
- Jefe jugable
- Juicio completo
- Balance definitivo
- 60 FPS en el PC del propietario
