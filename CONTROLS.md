# Controles — Judgment of the Fallen Wings V0.1.3

Todas las acciones pasan por `InputMap` y se registran en `App._ensure_input_map()`. Preparado para reasignación: cambiar las teclas de una acción no exige tocar el controlador.

## Acciones conservadas

| Acción | InputMap | Teclado | Mando |
| --- | --- | --- | --- |
| Mover izquierda / derecha | `move_left` / `move_right` | A / D o flechas | Stick izquierdo X |
| Salto | `jump` | Espacio, W, flecha arriba | A |
| Ataque ligero / combo | `attack_light` | J | X |
| Ataque pesado | `attack_heavy` | K | Y |
| Dash / esquiva | `dash` | L o Shift | B |
| Bloqueo | `block` | U | LB |
| Interactuar | `interact` | E o Enter | — |
| Pausa | `pause` | Esc | — |
| Diagnóstico | `debug_toggle` | F3 | — |

## Acciones nuevas

| Acción | InputMap | Teclado | Mando | Uso |
| --- | --- | --- | --- | --- |
| Bajar | `move_down` | S o flecha abajo | Stick izquierdo Y+ | Ataque descendente: mantener bajar + K en el aire |
| Planeo | `glide` | Espacio / W / arriba (sostener al caer) | A (sostener al caer) | Planeo controlado con alas |
| Ejecución | `execute` | F | RB | Ejecuta a un enemigo vulnerable o aturdido |
| Reinicio de laboratorio | `lab_restart` | R | — | Solo CombatLab |
| Hitboxes de laboratorio | `lab_hitboxes` | H | — | Solo CombatLab |
| Transformación de prueba | `lab_transform` | F7 | — | Solo CombatLab / desarrollo |
| Bestiario | `bestiary_toggle` | B | — | Abre o cierra el bestiario en la Costa |
| EnemyLab enemigo anterior / siguiente | `lab_enemy_prev` / `lab_enemy_next` | , / . | — | Solo EnemyLab |
| Habilidad de Juicio | `judgment_ability` | Q | — | Sanación de Expiación o ataque especial de Condena |
| EnemyLab encuentro | `lab_spawn_encounter` | G | — | Solo EnemyLab |
| EnemyLab desde CombatLab | — | F8 | — | Cambia a EnemyLab |


## Parry

El parry **usa la misma tecla de bloqueo (U / LB)**. Al pulsar bloqueo se abre una ventana configurable (`parry_window_sec`, 0.12 s por defecto). Si el golpe llega en esa ventana, el daño es 0 y se abre el contraataque. Si se mantiene U después de la ventana, el bloqueo solo reduce daño.

Contraataque: J / X durante la ventana posterior a un parry perfecto.

## Combos y precisión

El combo ligero son tres golpes con J. Pulsar demasiado rápido aplica penalización de daño (`mash_damage_scale`). El buffer de entrada guarda un ataque pulsado un poco antes de poder ejecutarlo.

Dash ofensivo: L + J a la vez, si hay energía.

## Desarrollo

En builds de depuración, `judgment/dev_unlock_all_abilities=true` y `App.DEV_UNLOCK_ALL_ABILITIES` dejan todas las habilidades disponibles para probar. En una exportación comercial hay que desactivar ese flag para respetar el desbloqueo progresivo.
