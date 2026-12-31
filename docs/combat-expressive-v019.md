# V0.1.9 — Combate expresivo, Heraldo y HUD

Esta entrega implementa el paquete **V0.1.5.5** (`assets/combat_expressive_v0155/PROMPT_CURSOR.md`). Se numera V0.1.9 porque el juego ya estaba en V0.1.8. Donde el encargo dice "L" se entiende el combo de J; no se reasignó ninguna tecla.

**Pendiente de que el propietario la juegue. No se declara aprobada.**

## Estado por bloque

| Bloque | Estado | Detalle |
| --- | --- | --- |
| A. Recursos | Funcional (arte provisional) | Originales intactos, recortes con `AtlasTexture`, SHA-256 y procedencia en `data/presentation/v019_combat_assets.json` |
| B. Enemigos con armas | Funcional; animación provisional | Daño solo en la ventana activa. Soldado y guardián usan hojas de poses; devorador y alma conservan una pose |
| C. Heraldo disponible | Funcional; movimiento provisional | Un jefe por intento, reintento tras morir, derrota persistente. Tres poses con transiciones procedurales |
| D. Fuego y tentáculos | Funcional; efectos provisionales | Avisos visibles y sonoros, posiciones fijas, rutas de escape |
| E. Reacciones de ALIA | Lógica funcional; poses provisionales | Se inclina una pose existente. Especificación en `docs/ALIA_ANIMATION_ASSET_REQUIREMENTS.md`, apartado 10 |
| F. Feedback | Funcional; sonido provisional | 15 efectos sintetizados, sin voz |
| G. HUD expresivo | Funcional; retratos provisionales | Cinco recortes de la referencia. Sin risa audible |
| H. Proporciones de ALIA | Pendiente de arte | No hay capas; se conservan sprite, escala, colisiones y física secundaria |
| H. Iluminación | Funcional | Ambiente mínimo, borde de luz y filtrado con mipmaps |

## Enemigos

| Enemigo | Ataque | Distancia de inicio | Aviso | Daño | Reacción |
| --- | --- | --- | --- | --- | --- |
| Soldado | Tajo de espada | 35 px | 0.5 s | 10 | Ligera |
| Guardián | Golpe de ancla | 44 px | 0.62 s | 22 | Derribo |
| Devorador | Picada de rumbo fijo | 58 px | 0.5 s | 13 | Ligera |
| Alma | Proyectil que se detiene en muros | 120 px | 0.48 s | 11 | Ligera |

- `EnemyStats.weapon_rect` define la caja del arma y `min_spacing` la separación. Mientras esperan no entran en ALIA y se apartan si ella se mete dentro.
- El soldado de V0.1.7 atacaba a 25 px. Ahora ataca a 35 px, la distancia de su espada. Para que el combo siga conectando, la caja de J pasa de 18 × 14 a 38 × 26, acorde con la estela, y el alcance de ejecución de 28 a 44. Daño, tiempos y animaciones de J y K no cambian.
- `combo_hits` sigue sin usarse: cada ataque golpea una vez.

## Heraldo

Causa de la desaparición: al morir ALIA la arena recreaba al jefe y, al reaparecer, el director de encuentros lo borraba dejando la arena activa.

- Morir cierra el intento; la siguiente entrada repite la presentación con vida llena.
- El director no borra jefes y la arena repone un jefe perdido.
- Solo la arena persiste la derrota. Aturdirlo no basta para ejecutarlo.
- Los laboratorios guardan en memoria y la suite en `user://test_saves_<pid>`, en cualquier sistema.
- F3 muestra instancias, estado, motivo e intento.
- Desarrollo: **F10** o Esc → "repetir combate del Heraldo" borra solo su derrota y lleva a ALIA a la arena. Esc → "partida nueva", con confirmación, guarda `slot_0.backup_<fecha>.json` y empieza de cero.

| Patrón | Aviso (fase 1) | Daño | Escape |
| --- | --- | --- | --- |
| Golpe | 0.55 s | 16, derribo | Alejarse o cruzar |
| Área | 0.85 s | 16, derribo | Salir del radio de 72 px |
| Onda | 0.55 s | 16, una vez | Saltar |
| Fuego | 1.0 s | 8 cada 0.5 s durante 0.9 s | Acercarse bajo el chorro o cruzar |
| Tentáculos | 1.6 s | 14, derribo | Caminar al hueco entre marcas |

Todo se ajusta en `data/bosses/abyss_herald_fight.tres`. Fase 2: tres tentáculos y fuego algo más largo. Los golpes ligeros no cortan fuego ni tentáculos; K y el parry sí.

## Reacciones de ALIA

`AliaHitReaction` fija la velocidad del empuje y la amortigua. Ligero: 0.22 s. Pesado: impacto, aire, caída, 0.4 s en el suelo y 0.35 s para levantarse. Hay 1.5 s de espera entre derribos y, sin suelo en 1 s, vuelve el control. La invulnerabilidad sobrevive a `reset_combat()`. Bloquear y hacer parry evitan el derribo.

## Feedback

`EventBus.combat_impact` nace del daño aplicado. `CombatFeedback.hitstop_scale` regula la congelación. Los números de daño se apagan en el menú de pausa; la opción dura la sesión. Destellos y sacudida respetan las opciones de accesibilidad. Sonidos: `tools/generate_v019_sfx.py` → `assets/provisional/v019_sfx/`.

## HUD

`AliaExpressionController` con prioridad muerte > daño > victoria > ataque > amenaza > neutral. Tiempos en `data/presentation/alia_expression_config.tres`. Con 25 % de vida o menos el marco queda rojo y el enojo dura más. El texto de depuración pasa abajo a la derecha.

## Iluminación

`assets/characters/enemies/shaders/enemy_light.gdshader` eleva el ambiente de los enemigos a cerca de 0.9, añade un borde suave y reduce la luz de ALIA sobre ellos. El escenario conserva su oscuridad.

## Límites conocidos

- Si el Heraldo está acorralado y ALIA pegada a él, sustituye el fuego por otro ataque.
- Fuera de la arena, salir del mapa con doble salto desde la plataforma derecha no recupera a ALIA, y hay un hueco bajo la puerta derecha. Ambos vienen de versiones anteriores. Corregidos en V0.1.10.

## Arte pendiente

Ciclos completos de soldado y guardián, poses de devorador y alma, ciclos del Heraldo, reacciones de ALIA, capas del torso, retratos finales y efectos de sonido definitivos.
