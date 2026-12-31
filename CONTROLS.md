# Controles — Judgment of the Fallen Wings V0.1.14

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
| Planeo | `glide` | Espacio / W / arriba (sostener al caer) | A (sostener al caer) | Planeo breve, 0.8 s, se recarga al aterrizar |
| Ejecución | `execute` | F | RB | Ejecuta a un enemigo vulnerable o aturdido |
| Reinicio de laboratorio | `lab_restart` | R | — | Solo CombatLab |
| Hitboxes de laboratorio | `lab_hitboxes` | H | — | Solo CombatLab |
| Transformación de prueba | `lab_transform` | F7 | — | Solo CombatLab / desarrollo |
| Bestiario | `bestiary_toggle` | B | — | Abre o cierra el bestiario en la Costa |
| EnemyLab enemigo anterior / siguiente | `lab_enemy_prev` / `lab_enemy_next` | , / . | — | Solo EnemyLab |
| Habilidad de Juicio | `judgment_ability` | Q | — | Sanación de Expiación o ataque especial de Condena. En Neutral, Q dispara la Llama del Abismo si ya se recogió el cristal |
| Cambiar arma | `weapon_cycle` | Tab | — | Recorre espada celestial, Daga Rápida, Aletazo Cortante y Espada Cadena. También se elige en pausa |
| EnemyLab encuentro | `lab_spawn_encounter` | G | — | Solo EnemyLab |
| Hitboxes de ALIA | — | F4 | — | Solo desarrollo. Apagado por defecto |
| Repetir combate del Heraldo | — | F10 | — | Solo desarrollo. Borra su derrota y lleva a ALIA a la arena |
| EnemyLab desde CombatLab | — | F8 | — | Cambia a EnemyLab |
| Sesión de prueba de la zona 2 | — | F8 | — | Solo desarrollo, fuera de los laboratorios. Aísla el guardado. F8 reinicia y F6 vuelve |
| Volver de la sesión de prueba | — | F6 | — | Solo mientras la sesión de prueba está activa |


## AnimationLab

Para abrirlo, pulsar **F9** durante el juego en una build de desarrollo, abrir `scenes/technical/animation_lab.tscn` en el editor y ejecutar la escena actual, o lanzar:

```bash
godot --path . --scene res://scenes/technical/animation_lab.tscn
```

| Tecla | Acción |
| --- | --- |
| , / . | Clip anterior / siguiente |
| P | Pausar o reanudar |
| N / M | Avanzar / retroceder un fotograma (en vivo solo avanza) |
| - / + | Bajar / subir la velocidad (0.1× a 2×). También la tecla a la derecha de - |
| T | Girar al otro lado |
| O | Mostrar pivotes y anclajes |
| H | Mostrar colisión, hurtbox y hitbox |
| C | Comparar dos animaciones |
| X / V | Clip B anterior / siguiente |
| Tab | Alternar vista previa y control en vivo |
| 1 / 2 / 3 | Probar salto / doble salto / aterrizaje |
| 4 / 5 / 6 | Probar giro / caminar y correr / dash |
| Y | Abrir o cerrar el panel de física secundaria |
| Z | Comparar antes y después |
| 7 / 8 / 9 | Inactividad A / B / C sin esperar |
| 0 | Inactividad al azar |
| F2 | Mostrar anclajes de manos, hoja lógica y región del pecho |
| F5 | Lanzar el gesto de la mano libre |
| G | Cambiar el viento |
| I | Iniciar o detener el registro de FPS (`user://animation_lab_fps.csv`) |
| R | Reiniciar |
| F6 | Volver a la Costa |

En modo en vivo se usan los controles normales de ALIA. Para abrir directamente el panel: `godot --path . res://scenes/technical/animation_lab.tscn -- --panel`.

## Parry

El parry **usa la misma tecla de bloqueo (U / LB)**. Al pulsar bloqueo se abre una ventana configurable (`parry_window_sec`, 0.12 s por defecto). Si el golpe llega en esa ventana, el daño es 0 y se abre el contraataque. Si se mantiene U después de la ventana, el bloqueo solo reduce daño.

Contraataque: J / X durante la ventana posterior a un parry perfecto.

## Combos y precisión

El combo ligero son tres golpes con J: horizontal, diagonal ascendente y final. Cada pulsación ejecuta un golpe completo aunque se suelte la tecla, y mantenerla no repite. Una pulsación durante los golpes 1 y 2 queda guardada para el siguiente. Tras terminar un golpe hay 0.3 s para continuar el combo. Los dos primeros golpes apenas empujan y el tercero aleja al enemigo. Pulsar demasiado rápido aplica penalización de daño (`mash_damage_scale`). El buffer de entrada guarda un ataque pulsado un poco antes de poder ejecutarlo.

Dash ofensivo: L + J a la vez, si hay energía.

## Desarrollo

En builds de depuración, `judgment/dev_unlock_all_abilities=true` y `App.DEV_UNLOCK_ALL_ABILITIES` dejan todas las habilidades disponibles para probar. En una exportación comercial hay que desactivar ese flag para respetar el desbloqueo progresivo.

En desarrollo, el menú de pausa ofrece repetir el combate del Heraldo (también F10) y empezar una partida nueva. La segunda opción pide confirmación y guarda una copia. F3 muestra el estado del Heraldo.

"Reducir movimiento de cámara", en el menú de pausa, quita la anticipación y el zoom del combate con el jefe. F3 muestra posición, zoom y sector de la cámara.

"Números de daño", en el menú de pausa, muestra u oculta las cifras de cada impacto.

## Movimiento secundario

En el panel de AnimationLab (Y), "Pecho: intens." y "Pecho: amort." ajustan solo el pecho.

En el menú de pausa (Esc) se elige completo, reducido o apagado. Las inactividades aparecen tras 10–18 s sin tocar nada y se cortan con cualquier entrada.
