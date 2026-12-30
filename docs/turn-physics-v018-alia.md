# V0.1.8 — Giro corporal y física secundaria de ALIA

Estado: pendiente de que el propietario la juegue. No se declara aprobada.

ALIA sigue dibujándose con un único sprite fusionado. Todo lo visible en esta versión es provisional; la física independiente por capas queda preparada hasta que exista arte separado (apartado 9 de [ALIA_ANIMATION_ASSET_REQUIREMENTS.md](ALIA_ANIMATION_ASSET_REQUIREMENTS.md)).

## Controles de combate

El encargo menciona el combo con "L". En el InputMap el combo está en **J**, el ataque fuerte en **K** y el dash en **L** o Mayús. No se reasignó ninguna tecla. Combate, IA y enemigos no cambian.

## Clasificación

| Comportamiento | Clasificación | Qué hay en V0.1.8 |
| --- | --- | --- |
| Respuesta inmediata al girar | Implementado | La dirección lógica y el movimiento cambian en el mismo cuadro |
| Máquina de estados del giro | Implementado | `lead`, `transfer`, `release`, `settle`, `gesture`; 0.32 s en reposo y 0.2 s en carrera |
| Coordinación lógica de cabeza, hombros, brazos, cintura y piernas | Implementado | Cada parte tiene su ángulo y su retraso; la cabeza guía y las piernas cierran |
| Asentamiento visible del giro | Provisional | El sprite sigue volteándose al instante. Después cabeza y hombros se asientan hasta 1.2 px y las alas se recogen un momento |
| Vista frontal y de tres cuartos | Pendiente de recursos gráficos | La lógica elige la vista. `AliaRig.attach_turn_view()` la mostrará cuando existan ambas |
| Transferencia lógica de la espada | Implementado | Dos anclajes independientes y una sola espada, que cambia de mano en el punto de encuentro |
| Transferencia visible de la espada | Pendiente de recursos gráficos | Solo se ve como depuración en AnimationLab (F2) |
| Gesto lógico de la mano libre | Implementado | Tras un giro en calma, con 6 s de espera; mueve el anclaje libre y el resorte del flequillo |
| Gesto visible de apartar el cabello | Pendiente de recursos gráficos | No hay pose con la mano en el cabello |
| Interrupciones del giro | Implementado | Ataque, salto, daño, dash y nuevo giro |
| Resorte del pecho y sus controles | Implementado | Masa, elasticidad, inercia, amortiguación y límite propios |
| Movimiento visible del pecho | Provisional | Región elíptica por pose sobre el sprite fusionado, hasta 1.2 px (tope 1.6 px) |
| Capa de pecho realmente separada | Pendiente de recursos gráficos | `ChestVisual` espera arte propio |
| Cabello por segmentos e inercia al girar | Provisional | Tres tramos sobre la región enmascarada; las puntas retienen la inercia hasta 0.32 s |
| Flequillo independiente | Pendiente de recursos gráficos | Resorte `hair_front` y nodo `HairFrontVisual` sin región visible |
| Cadencia y pisadas según la velocidad real | Implementado | Ciclo de 54 px con dos pisadas, señal `footstep` |
| Ausencia de deslizamiento de pies | Provisional | La cadencia coincide con la distancia, pero el ciclo tiene solo cuatro dibujos |
| Balanceo de hombros y cabeza al andar | Provisional | Desplazamiento de hasta 0.5 px ligado al paso |
| Balanceo de brazos y flexión de piernas | Pendiente de recursos gráficos | Solo los que traen los cuatro dibujos de carrera |
| Alas, plumas y faldones | Provisional | Se conservan de V0.1.7 y reaccionan al giro y a las pisadas |
| Capa, cintas y accesorios | Pendiente de recursos gráficos | Resortes activos sin arte propio |
| Armadura rígida | Provisional | Canal rígido sin oscilación; fuera de la región del pecho el tronco no se deforma |
| Arquitectura por nodos | Implementado | 14 nodos visuales, incluidos los dos anclajes de mano, sin colisiones |
| Nitidez | Implementado | Realce suave del detalle interior sobre el filtrado de V0.1.7 |

## Giro y transferencia de espada

`AliaTurnController` (`scripts/presentation/animation/alia_turn_controller.gd`), accesible desde `AliaPresentation/AnimationController`.

| Fase | Tramo del giro | Qué ocurre |
| --- | --- | --- |
| `lead` | 0–25 % | La cabeza inicia el giro y las manos se acercan |
| `transfer` | 25–55 % | Las manos se encuentran delante del cuerpo. Al 40 % la espada cambia de mano |
| `release` | 55–80 % | Cada mano vuelve a su sitio y la hoja se recoloca pasando por abajo |
| `settle` | 80–100 % | Las piernas terminan el giro |
| `gesture` | 0.7 s | La mano libre sube al cabello y lo aparta |

- Ángulo lógico: +90° perfil derecho, 0° frente, −90° perfil izquierdo. Vista frontal por debajo de 22.5°, tres cuartos hasta 67.5° y lateral por encima.
- Mirando a la derecha la espada va en `RightHandWeaponSocket`; a la izquierda, en `LeftHandWeaponSocket`. `WeaponVisual` cuelga siempre de un único anclaje.
- Un giro nuevo continúa desde el ángulo en curso. Si llega antes de 0.45 s se considera rápido y dura un 30 % menos.
- Ataque, salto, daño y dash cortan el giro y dejan la espada en la mano de la dirección pedida. En el aire no se inicia giro.
- El gesto solo aparece por debajo de 110 px/s, fuera de combate y con 6 s entre gestos. Su empuje actúa sobre el resorte del flequillo, que hoy no tiene representación visible.

## Pecho

Resorte `chest` en su propio grupo, separado del torso.

| Parámetro | Valor |
| --- | --- |
| Masa / rigidez / amortiguación | 1.0 / 200 / 12.5 (≈ 44 % de la crítica, mínimo 30 %) |
| Recorrido | 1.2 px con intensidad 1; tope absoluto 1.6 px |
| Contención horizontal | 60 % del desplazamiento |
| Respiración | ≈ 0.34 px |
| Extinción | Menos de 0.02 px un segundo después del impulso |

Responde a respiración, arranque, caminata, carrera (una sacudida por pisada), frenado, giro, salto, doble salto, caída, aterrizaje, dash, ataques y daño. Los parámetros se cambian con `secondary.spring("chest").configure({...})`, `secondary.group_gain["chest"]` y `secondary.chest_damping`.

En pantalla, el shader desplaza una elipse definida para cada una de las 27 poses en `assets/characters/alia/derived_v018/rig_v018.json`. El núcleo se traslada entero y el borde se funde hasta cero. En las poses donde un brazo cruza el pecho el recorrido se reduce al 60–90 %.

## Cabello

Tramos `hair`, `hair_mid` y `hair_tip`, más `hair_front`. Al girar, cada tramo recuerda su desplazamiento en el mundo y lo retiene 0.12, 0.22 y 0.32 s. Desde el reposo se mantiene el latigazo de V0.1.7.

## Pasos

`AliaGait` avanza el ciclo según la distancia: 54 px por ciclo de cuatro fotogramas, equivalente a 11 fps a 148 px/s. Las pisadas caen en `run_1` y `run_3`, impulsan pecho, cabello y ropa, levantan un poco de polvo al correr y emiten `AliaPresentation.footstep`.

## Arquitectura

Bajo `AliaPresentation/RigLayers`: `WingsVisual`, `HairBackVisual`, `LeftArmVisual`, `BodyVisual`, `TorsoVisual`, `ChestVisual`, `ClothingVisual`, `ArmorVisual`, `HeadVisual`, `HairFrontVisual`, `RightArmVisual`, `RightHandWeaponSocket`, `LeftHandWeaponSocket` y `WeaponVisual`. `SecondaryMotionController` y `AnimationController` cuelgan de `AliaPresentation`. Los nombres `WingVisual` y `HairVisual` siguen aceptándose.

## Controles en AnimationLab

- Panel (Y): "Pecho: intens." (0–1.5), "Pecho: amort." (0.5–2.5) y "Torso" por separado. Botones Girar, Gesto y Anclajes.
- T gira, 4 prueba un giro en carrera, F2 muestra los anclajes de manos y la región del pecho, F5 lanza el gesto.
- El texto superior indica desplazamiento del pecho, fase del giro, vista lógica, mano armada y número de pasos.

## Nitidez

Se añade un realce suave (`SHARPEN` 0.5) solo en el interior opaco, con una corrección máxima de 8 % por canal. Se mantiene el filtrado lineal con mipmaps y el escalado fraccionario.

## Pruebas y medición

- `tests/turn_physics_v018_tests.gd`, dentro de la suite.
- Medición sobre píxeles reales (requiere ventana): `godot --path . res://tools/measure_chest_v018.tscn -- --out=chest.json`
- Rendimiento con giros: `godot --path . res://tools/benchmark_v017.tscn -- --isolated-save --turns`
- Regenerar anotaciones: `python3 tools/build_v018_alia_rig.py`. No se modificó ningún PNG.
