# Plan de pruebas — V0.1.14

## Objetivo

Validar el hotfix V0.1.14: traje ritual en pausa y en partida, arma dibujada en ALIA, Llama con silueta irregular, y los límites que siguen abiertos: carrera sin cruce y zona 2 planificada. La suite anterior, incluida V0.1.13, sigue siendo obligatoria.

## Entorno

- Godot 4.8.stable
- Linux: `./tools/qa_all.sh`

## Pruebas automatizadas

1. `./tools/detect_import_errors.sh`
2. `./tools/validate_gdscript.sh`
3. `./tools/run_headless_tests.sh` — usa un `user://` aislado para que una partida abierta no reescriba las derrotas a mitad del test
4. `SANDBOX_HEADLESS=1 ./tools/run_playable_scene.sh`
5. `SANDBOX_HEADLESS=1 ./tools/run_technical_sandbox.sh`
6. Laboratorio: `SANDBOX_HEADLESS=1 PLAYABLE_SCENE=res://scenes/technical/graphics_lab.tscn ./tools/run_playable_scene.sh`
7. CombatLab: `SANDBOX_HEADLESS=1 PLAYABLE_SCENE=res://scenes/technical/combat_lab.tscn ./tools/run_playable_scene.sh`
8. EnemyLab: `SANDBOX_HEADLESS=1 PLAYABLE_SCENE=res://scenes/technical/enemy_lab.tscn ./tools/run_playable_scene.sh`
9. `./tools/qa_all.sh`
10. FPS con display: `godot --path . --scene res://tools/measure_fps_runner.tscn`
11. Captura: `godot --path . --scene res://tools/capture_v014.tscn -- --out-dir=ruta --shot=idle`

12. Rendimiento aislado: `godot --path . res://tools/benchmark_v017.tscn -- --isolated-save`

13. Traza de cámara: `godot --headless --path . --fixed-fps 60 res://tools/camera_probe_v0110.tscn -- csv=/ruta.csv cross=20 at=285`

## Criterios de aceptación V0.1.14

Cubiertos por `tests/hotfix_v0114_tests.gd`.

- Hay un traje ritual además del atlas aprobado, y la pausa lo elige
- Cambiar a daga, aletazo o espada cadena cambia la textura del cuerpo
- El traje ritual cambia el dibujo en partida y queda guardado
- La Llama sigue midiendo 48×72, su vida no baja y la silueta no es un rectángulo lleno
- La carrera sigue con las cuatro poses aprobadas
- No existe una escena que finja el Santuario

## Criterios de aceptación V0.1.13

Cubiertos por `tests/hotfix_v0113_tests.gd`.

- Hay cuatro armas y la espada actual conserva daño y alcance
- La daga acorta el golpe ligero y la espada cadena llega más
- La Llama mide 48×72 y su vida no baja
- Cargan los efectos nuevos y las dos piezas de música
- El aviso del cristal usa una capa propia y no se finge una zona 2
- El cambio de arma queda guardado
- Un golpe ligero y la ejecución del Heraldo disparan `herald_hurt`

## Criterios de aceptación V0.1.12

Cubiertos por `tests/hotfix_v0112_tests.gd`.

- El ciclo de carrera recorre `run_0` a `run_3` sin saltar poses a 60 fps
- Durante el apoyo, el sprite no acompaña todo el avance del cuerpo
- La clave antigua de la oleada impide reaparecer al soldado y no se reescribe
- No existe una escena de Santuario fingida
- F8 queda detrás del filtro de desarrollo y no sustituye el F8 de CombatLab
- Al salir con F6, la sala de prueba no escribe su posición en la partida real

## Criterios de aceptación V0.1.11

Cubiertos por `tests/signature_v0111_tests.gd`.

- El atlas aprobado de ALIA y el idle aprobado del Heraldo no se sustituyen
- Aproximación progresiva, 20 cruces por sentido y reversa antes del bloqueo
- Tres plataformas de la arena alcanzables con doble salto
- Cristal único, recogida con E, persistencia y Llama en suelo y aire
- El sello se abre y deja un cierre seguro
- Un disparo desde la posición del cristal recogido y otro desde el suelo de la arena abren el sello
- 10 inicios del Heraldo con una sola instancia
- La Llama, el pergamino de la recompensa y el alma de Juicio son dibujos de píxeles
- El tramo de aproximación y el combate bloqueado no muestran soldados; el encuentro anterior no se borra
- La ventana de vulnerabilidad no usa un aro de depuración
- Reducir parallax no aplana los planos

## Criterios de aceptación V0.1.10

Cubiertos por `tests/cinematic_coast_v0110_tests.gd`.

- 20 cruces por sentido en x=285 y 5 en x=1505 y x=1625, caminando, corriendo, saltando y con dash; como máximo 7.5 px por cuadro
- Una sola cámara, sin reinicio de suavizado ni redisparo al oscilar en la frontera
- Misma trayectoria a 30, 60 y 144 fps; anticipación, zona muerta, sacudida y encuadre de jefe separados
- Opción de accesibilidad de la cámara
- Recuperación al salir del mapa y puerta derecha cerrada
- Originales intactos, doce piezas en uso, cinco planos y fondo que cubre toda la vista
- Colisiones iguales a V0.1.9 y superficies alineadas
- Primer plano que se desvanece y perfiles Bajo, Medio y Alto
- Alcance de J y de la ejecución en la Costa

Manual: F5, ir y volver varias veces alrededor del primer soldado y antes de la arena, combatir y pulsar F10.

## Criterios de aceptación V0.1.9

Cubiertos por `tests/combat_expressive_v019_tests.gd`. La suite escribe en una carpeta temporal propia.

- Originales del paquete V0.1.5.5 intactos
- Cada ataque enemigo causa daño real en ambos sentidos; el contacto no daña
- El combo de J conecta desde la distancia de ataque del soldado
- 12 ciclos de aparición y reintento del Heraldo, derrota persistente y partida nueva
- Los cinco ataques del Heraldo dañan en ambas fases; fuego y tentáculos se pueden esquivar
- Reacción ligera, derribo completo, retorno del control, defensas y golpe letal
- Vida antes y después de J1, J2, J3 y K; sin efectos al fallar
- Cinco expresiones, prioridad y depuración fuera del HUD
- Luz de enemigos lejos de ALIA

Manual: F5, combatir a soldados y guardián, F10 para ir al Heraldo, dejarse golpear, morir y volver a entrar.

## Criterios de aceptación V0.1.8

Cubiertos por `tests/turn_physics_v018_tests.gd`.

- Giro a ambos lados con respuesta inmediata y paso lógico por tres cuartos y frente
- Transferencia con una sola espada, gesto de la mano libre, giros rápidos e interrupciones
- El pecho responde a cada evento, se extingue y se mueve sin arrastrar el resto del torso
- Inercia escalonada del cabello; cadencia y pisadas proporcionales a la velocidad
- Combo de J y ataque K intactos; coste de CPU menor de 1 ms
- Medición sobre píxeles: `godot --path . res://tools/measure_chest_v018.tscn`

## Criterios de aceptación V0.1.7

Cubiertos por `tests/consolidation_v017_tests.gd`.

- J, combo y K desde la escena principal, con teclado y mando, en ambos lados y en los tres estados de Juicio
- Golpes 2 y 3 sin poses compartidas; K sin estela pintada y con regreso gradual
- Resortes estables, acotados e independientes de los FPS
- Respuesta a carrera, frenado, giro, salto, caída, aterrizaje, dash, ataque y daño
- Tres ritmos de respiración sin mover el cuerpo físico
- Inactividades entre 10 y 18 s, sin repetición, interrumpidas por entrada, daño y amenaza
- Mipmaps, escalado fraccionario, perfiles y preferencia
- Panel de AnimationLab y guardado aislado
- La orientación de enemigos sigue cubierta por `tests/organic_v016_tests.gd`

## Criterios de aceptación V0.1.6.2

Cubiertos por `tests/light_combo_v0162_tests.gd` con eventos `InputEventKey`.

- Un toque de J, incluso instantáneo, recorre todas las fases y vuelve al reposo
- Dos y tres pulsaciones encadenan; tras el tercero se reinicia
- Pulsaciones rápidas se guardan en el buffer; mantener J con eco da un solo golpe
- Esperar, hacer dash o recibir daño interrumpe el combo
- Daño real y orientación correcta hacia ambos lados
- Los tres golpes conectan con un enemigo libre hacia ambos lados, sin perseguirlo
- El empuje no acumula velocidad y la estela del golpe 2 termina en la punta de la hoja
- Alternar J y K, atacar en movimiento, al aterrizar y en el aire

## Criterios de aceptación V0.1.6.1

Cubiertos por `tests/heavy_slash_v0161_tests.gd` dentro de la suite headless.

- `WeaponTrail` no dibuja nada durante K
- La estela es curva, ascendente, fina y con transparencia gradual
- Ningún píxel de la estela cubre la silueta de ALIA
- La estela aparece en la fase activa y se desvanece en la recuperación, hacia ambos lados
- El destello de impacto y el hitstop solo ocurren al conectar
- Las hitboxes solo se ven con la depuración encendida
- Daño, coste, tiempos y alcance de K se mantienen
- Revisión manual: K en la Costa hacia ambos lados, al aire y contra un enemigo

## Criterios de aceptación V0.1.6

Cubiertos por `tests/organic_v016_tests.gd` dentro de la suite headless.

- Cada enemigo y el Heraldo miran a ALIA desde ambos lados, con sprite, arma y hitbox alineados
- Los ataques dañan hacia ambos lados; los direccionales bloquean el giro y lo recuperan al terminar
- Cuerpo físico y textos no se invierten
- Locomoción, salto, doble salto y dash funcionan en ambas direcciones sin estados bloqueados
- Las siete fases del salto ocurren en orden
- Coyote time, jump buffer y planeo siguen activos
- AnimationLab reproduce, pausa, avanza, compara y registra FPS
- Revisión manual: `godot --path . --scene res://scenes/technical/animation_lab.tscn`

## Criterios de aceptación V0.1.5

- El medidor va de -100 a +100 y distingue Neutral, Expiación y Condena
- Liberar, condenar, absorber o seguir son decisiones de un alma especial
- La misma alma no vuelve a acumular Juicio
- El HUD muestra el medidor y el cambio de estado
- JudgmentLab permite probar ambos estados
- Indicador `V0.1.5 | rama | commit`
- **No se declara aprobada** hasta que el propietario la juegue

## Criterios de aceptación V0.1.4.2

- Antes del cambio de combate, la arena en `b2c719a` muestra a ALIA y al Heraldo sin un plano que los tape
- Cada ataque del Heraldo muestra anticipación visible
- Cuerpo a cuerpo, área y onda de choque causan daño real a ALIA
- La segunda fase y la ventana de vulnerabilidad se pueden comprobar
- La barra, la entrada, la derrota y el Sello del Abismo aparecen
- El PNG del Heraldo y los sprites de ALIA no se sustituyen
- Indicador `V0.1.4.2 | rama | commit`
- Informe: `docs/boss-combat-v0142.md`
- **No se declara aprobada** hasta que el propietario la juegue

## Criterios de aceptación V0.1.4.1

- F5 abre la Costa y el Heraldo no aparece como cuadrado
- Soldado, devorador, guardián, alma y Heraldo causan daño real a ALIA quieta
- El soldado también daña a ALIA en movimiento
- Tras más de 4 s un enemigo herido no recupera HP
- Matar y reentrar o reactivar encuentros no revive ni duplica
- K barre de abajo a arriba, pega una vez y sale del estado en ambas direcciones
- Indicador `V0.1.4.1 | rama | commit`
- Informe: `docs/hotfix-v0141.md`

## Criterios de aceptación V0.1.4

- ALIA y los cuatro enemigos muestran figuras reconocibles, no cuadrados
- Filtro nearest, pies alineados, giro lateral
- Colisiones independientes de la textura
- Indicador `V0.1.4 | rama | commit`
- Heraldo y maniquí documentados como pendientes

## Criterios de aceptación V0.1.3

- Escena principal Costa carga
- Compatibilidad con movimiento y combate de V0.1.2
- Cada criatura aparece, se mueve, persigue o se posiciona, ataca con anticipación, recibe daño y suelta recompensa
- Parry aturde al soldado en ataque
- Proyectiles del alma se reciclan
- Heraldo: arena, segunda fase, muerte y reinicio
- Guardado de bestiario y migración v3→v4
- Reaparición de encuentros
- Indicador `V0.1.3 | rama | commit`
- Tests headless: `RESULT=OK` sin bajar de la cobertura previa (152)

## Qué no se prueba automáticamente

Balance fino, mando real, Forward+ en Vulkan, 60 FPS en RTX 3050, arte final.

## Registro

`docs/consolidation-v017-alia.md`  
`docs/hotfix-v0141.md`  
`docs/v014-visual-recovery.md`  
`docs/v013-closing-report.md`
