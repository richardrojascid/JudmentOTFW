# Changelog

## V0.1.14 — 2026-12-31

Hotfix de traje, armas dibujadas y Llama. **Pendiente de que el propietario la juegue.** No se declara aprobada.

### Añadido

- Traje ritual jugable, elegible en pausa, guardado y visible en partida. Conserva el rostro, el pelo, las alas y las botas del atlas aprobado
- Daga, aletazo y espada cadena dibujados en la mano de ALIA. Tab y la pausa cambian el dibujo, no solo el nombre
- Llama del Abismo con silueta irregular, orientada al avance. El alcance que abre el sello no baja

### Conservado

- Las cuatro poses aprobadas de carrera. La zancada opuesta no entró al juego porque los dibujos de prueba no pasaron la revisión
- F8 de prueba aislada y el cierre `Zone2Guard`. El Santuario de las Cenizas sigue planificado

### Pendiente

- Poses aprobadas de la zancada opuesta, con contacto derecho, cruce y contacto izquierdo
- Entrada jugable del Santuario cuando exista arte original a la nitidez de la Costa

## V0.1.13 — 2026-12-31

Hotfix de armas, Llama, audio y acceso. **Pendiente de que el propietario la juegue.** No se declara aprobada.

### Añadido

- Daga Rápida, Aletazo Cortante y Espada Cadena, además de la espada celestial. Tab o pausa cambian el arma, el alcance y el daño, y el guardado lo conserva
- Llama del Abismo de 48×72, con núcleo, lenguas, brasas y estela. El combate y el alcance que abre el sello no bajan
- Efectos de pasos, ataque, esfuerzo, daño y aterrizaje de ALIA, y sonidos propios de soldados, guardianes, devoradores y del Heraldo
- Música original de la Costa y música de peligro del Heraldo. La de jefe entra al empezar el combate y sale al terminar

### Corregido

- El aviso al recoger el cristal ya no tapa el rótulo de la arena ni «Punto de respawn»
- La música de la Costa y del Heraldo vuelve a avanzar: el bucle tenía el final en la muestra 0 y la pieza no se oía
- F8 coloca a ALIA junto al sello. Antes, el guardado de la sala anterior pisaba esa posición
- El menú de pausa muestra el arma y el aviso del traje sin tapar Salir
- El golpe que derrota a un enemigo, incluida la ejecución del Heraldo, vuelve a disparar su sonido de daño
- La prueba del apoyo de la carrera deja de fallar por el balanceo de unos píxeles al empezar la pose

### Conservado

- El atlas aprobado de ALIA y las cuatro poses de carrera. El cruce de piernas sigue pendiente
- F8 de prueba aislada y el cierre `Zone2Guard`. El Santuario de las Cenizas sigue planificado
- La clave antigua `limited_wave_condemned_soldier_1540`

### Pendiente

- Poses aprobadas de la zancada opuesta
- Trajes alternativos con sprites de la misma nitidez
- Entrada jugable del Santuario cuando exista arte original suficiente

## V0.1.12 — 2026-12-31

Hotfix de carrera de ALIA, reaparición de la oleada final y acceso de prueba a la zona 2. **Pendiente de que el propietario la juegue.** No se declara aprobada.

### Corregido

- La bota de apoyo deja de acompañar todo el avance del cuerpo mientras dura una pose de caminar o correr. El ciclo sigue gobernado por la distancia real y no se reinicia cada fotograma
- Una partida que derrotó al soldado de la oleada final cuando nacía en x=1540 ya no lo reaparece en x=1460. La clave antigua permanece en el guardado
- Al salir de la sesión F8 con F6, la sala de prueba ya no escribe su posición en la partida real

### Añadido

- F8, solo en desarrollo, abre una sesión de prueba aislada junto al sello. El Santuario sigue planificado: el aviso lo dice y F6 vuelve a la Costa. CombatLab conserva F8 para EnemyLab

### Conservado

- Las cuatro poses aprobadas de carrera. No hay cruce real de piernas porque el atlas no tiene la zancada opuesta
- Cámara continua, parallax, aleteo, ataques J/L/K, Heraldo, cristal, Llama del Abismo y perfiles de calidad
- El muro invisible Zone2Guard detrás del sello abierto

### Pendiente

- Ciclo de dos zancadas con 12 a 16 poses distintas: contacto, absorción, cruce e impulso de cada pierna
- Santuario de las Cenizas: sin escena, kit, enemigos ni jefe

Detalle en `docs/hotfix-alia-run-zone2-report.md`.

## V0.1.11 — 2026-12-31

Firma pixel art y cierre jugable de la Costa. Corresponde al paquete **V0.1.6.3**. **Pendiente de que el propietario la juegue.** No se declara aprobada.

### Añadido

- Cámara de aproximación, combate, victoria y retorno sobre la cámara continua de V0.1.10
- Arena con tres plataformas de piedra y panorama único de fondo
- Punto de control antes de la arena
- Salto, aterrizaje y reaparición avisada del Heraldo
- Cristal de fuego, Llama del Abismo con silueta de llama y sello de la puerta derecha
- Partículas cercanas y opción para reducir el parallax

### Corregido

- La Llama del Abismo se lee como fuego en la vista normal: lenguas, núcleo claro y cola, sin rombo ni bloque
- La recompensa «Sello del Abismo» es un pergamino enrollado de píxeles; el alma de Juicio es una llama cian. El id, el Juicio y la persistencia de la reliquia no cambian
- Tramo breve sin soldados antes de la arena. El combate bloqueado del Heraldo no mezcla esas amenazas. El encuentro anterior de la Costa sigue en la sala
- La ventana de vulnerabilidad del Heraldo se lee como fisuras y brasas sobre la armadura, no como un aro de editor
- La captura y el video del giro muestran a ALIA entera
- La Llama atraviesa los acentos de DecorLayer, dura lo bastante para llegar al sello desde el cristal y desde el suelo de la arena, y el aviso del sello cabe entero en el encuadre
- El video del poder muestra el disparo, el impacto y el sello abierto

### Conservado

- Atlas aprobado de ALIA y Heraldo aprobado. Los atlas candidatos no los sustituyen
- J, L, K, fuego y tentáculos del Heraldo, y el sistema de Juicio

### Pendiente

- Capas de parallax sin fuente original separada
- Poses dibujadas que el arte aprobado todavía no tiene
- Zona 2, solo planificada

Detalle en `docs/v0163-signature-pixel-art-report.md`.

## V0.1.10 — 2026-12-31

Costa cinematográfica y cámara continua. Corresponde al paquete **V0.1.6**. **Pendiente de que el propietario la juegue.** No se declara aprobada.

### Corregido

- La cámara saltaba entre 107 y 187 px al cruzar x≈285, x≈1505 y x≈1625, porque cada zona imponía sus límites de golpe
- El clima seguía una posición distinta de la vista real
- Salir del mapa no devolvía a ALIA a un punto seguro
- Había un hueco bajo la puerta derecha

### Añadido

- Cámara única con suavizado independiente de los FPS, anticipación amortiguada y sectores mezclados
- Opción "Reducir movimiento de cámara" en el menú de pausa
- Costa en cinco planos con la panorámica y los dos atlas del paquete V0.1.6
- Niebla por profundidad, oleaje, faroles cálidos y primer plano que se desvanece sobre ALIA y los enemigos
- Sonda de cámara `tools/camera_probe_v0110.tscn`

### Cambiado

- El zoom de juego es fijo; solo se abre suavemente durante el combate con el Heraldo
- Luz ambiental fría y lluvia más tenue en la Costa

Detalle en `docs/cinematic-coast-v0110.md`.

## V0.1.9 — 2026-12-31

Combate expresivo, Heraldo y HUD. Corresponde al paquete **V0.1.5.5**. **Pendiente de que el propietario la juegue.** No se declara aprobada.

### Añadido

- Hojas de poses provisionales para soldado y guardián, dos poses del Heraldo, tentáculo y llamarada
- Aliento de fuego y tentáculos del Heraldo con aviso visible y sonoro
- Reacciones de ALIA: golpe ligero, derribo, caída y levantarse (poses provisionales)
- Impacto visual y sonoro solo con daño real, números de daño opcionales y 15 sonidos sintetizados provisionales
- Retrato de ALIA con cinco expresiones en el HUD
- Iluminación mínima y borde de luz para enemigos
- F10 y opciones de desarrollo en pausa para repetir el combate del Heraldo o empezar de nuevo

### Corregido

- El Heraldo desaparecía tras morir ALIA en la arena
- Un parry permitía ejecutar al Heraldo; los laboratorios y la suite podían escribir en el guardado
- Los enemigos se metían dentro de ALIA mientras esperaban
- La invulnerabilidad tras un golpe se anulaba y el empuje se acumulaba

### Cambiado

- El soldado ataca a 35 px con 0.5 s de aviso; la caja de J y el alcance de ejecución se amplían para acompañarlo
- Las marcas del Heraldo coinciden con su daño; el texto de depuración pasa abajo a la derecha

Detalle en `docs/combat-expressive-v019.md`.

## V0.1.8 — 2026-12-30

Giro corporal y física secundaria de ALIA. **Pendiente de que el propietario la juegue.** No se declara aprobada.

### Añadido

- `AliaTurnController`: fases del giro, vistas lógicas, anclajes de ambas manos, transferencia de espada, gesto de la mano libre e interrupciones
- Resorte del pecho independiente del torso, con región por pose y controles de intensidad y amortiguación
- Retención escalonada de la inercia del cabello al girar y resorte de flequillo
- `AliaGait`: cadencia proporcional a la velocidad real y pisadas sincronizadas
- Nodos de pecho, cabello delantero y trasero, brazos y anclajes de mano
- `tools/measure_chest_v018.tscn` y opción `--turns` en la medición de rendimiento

### Cambiado

- Realce suave de nitidez en ALIA
- `WingVisual` y `HairVisual` pasan a `WingsVisual` y `HairBackVisual`

Las vistas frontal y de tres cuartos, la transferencia visible y el gesto visible quedan pendientes de arte. Detalle en `docs/turn-physics-v018-alia.md`.

## V0.1.7 — 2026-12-30

Consolidación de combate y animación de ALIA. **Pendiente de que el propietario la juegue.** No se declara aprobada.

### Añadido

- Sistema modular de física secundaria con 13 componentes
- Movimiento provisional de cabello, alas, faldones y torso mediante máscaras derivadas
- Respiración normal, tras combatir y de cansancio
- Tres animaciones de inactividad provisionales, interrumpibles
- Nodos de arquitectura por capas y ganchos de alas
- Panel de ajuste con comparación antes/después en AnimationLab (Y, Z, 7/8/9/0)
- Opción de movimiento secundario en el menú de pausa
- Medición de rendimiento aislada (`tools/benchmark_v017.tscn`)
- Pruebas en `tests/consolidation_v017_tests.gd`

### Cambiado

- El golpe 2 de J es diagonal ascendente y el golpe 3 salta y remata contra el suelo
- K usa poses sin estela pintada y baja la espada en varios pasos
- Render a la resolución de la ventana con escalado fraccionario en los perfiles medio y alto
- ALIA con mipmaps y menos luz directa
- Aura de Juicio detrás de ALIA
- Detalle en `docs/consolidation-v017-alia.md`

## V0.1.6.2 — 2026-12-30

Corrección del ataque ligero (J). **Pendiente de que el propietario lo juegue.** No se declara aprobado.

### Corregido

- Cada golpe ligero mostraba una sola pose fija y un estallido al pulsar
- El buffer descartaba pulsaciones tempranas y las hechas durante el hitstop
- La ventana de combo dejaba solo unos 0.1 s tras el golpe
- Una cuarta pulsación repetía el golpe final
- La pose de aterrizaje ocultaba un ataque iniciado al tocar el suelo
- El empuje acumulaba velocidad y sacaba al enemigo del combo. K pasa de unos 505 a 41 px

### Añadido

- Secuencia completa por golpe: horizontal, diagonal y golpe final
- Estelas e impactos provisionales con la misma técnica que K (`AliaLightSlashVfx`)
- Pruebas con eventos reales de tecla en `tests/light_combo_v0162_tests.gd`

### Cambiado

- Recuperación de 0.12 a 0.24 s (golpes 1 y 2) y de 0.20 a 0.30 s (golpe 3)
- Empuje de los golpes 1 y 2 de 120 a 16; el remate conserva 120
- Encadenado a los 0.08 s de recuperación y ventana de 0.30 s tras el golpe
- Detalle en `docs/hotfix-v0162-ataque-j.md`

## V0.1.6.1 — 2026-12-30

Corrección del ataque pesado (K). **Pendiente de que el propietario lo juegue.** No se declara aprobado.

### Corregido

- El rectángulo blanco inclinado que tapaba a ALIA durante el ataque K. Lo dibujaba el `Line2D` `WeaponTrail`, ampliado en V0.1.4.1 a 12 px, opaco, recto y delante del cuerpo
- La secuencia de poses de K terminaba con la espada abajo; ahora sube de forma continua
- K ya no lanza un estallido de impacto al pulsar la tecla

### Añadido

- Estela curva ascendente en pixel art, azul celestial y cian con filo blanco breve y desvanecimiento gradual (`AliaHeavySlashVfx`)
- Recorte de la silueta de ALIA para que la estela no la cubra
- Destello, chispas y sacudida corta solo al conectar el golpe
- Hitstop pesado con rango en el inspector y `heavy_impact_shake_scale`
- Contorno de hitboxes de ALIA con F4, apagado por defecto
- Pruebas de regresión en `tests/heavy_slash_v0161_tests.gd`

### Conservado

- Daño, alcance, coste de energía, tiempos, empuje y aturdimiento de K

## V0.1.6 — 2026-12-30

Inicio de Organic Character Evolution. **Pendiente de que el propietario lo juegue.** No se declara aprobado.

### Corregido

- Los enemigos y el Heraldo daban la espalda a ALIA porque su arte mira a la izquierda y el código suponía lo contrario
- El pivote de los sprites se refleja al voltear
- El planeo ya no anula el coyote time

### Añadido

- Componente `EnemyFacing` con tolerancia y bloqueo durante ataques direccionales
- Curvas de arranque, giro, frenado, salto y dash para ALIA
- Siete fases de salto y fases de locomoción con movimiento provisional
- Catálogo de clips, capas preparadas y canales de movimiento secundario
- Efectos provisionales de polvo, doble salto y dash
- AnimationLab (F9)
- Plan de Organic Character Evolution y requisitos de arte de ALIA

### Conservado

- Combate, IA, reaparición, Juicio, coyote time y jump buffer

## V0.1.5 — 2026-12-30

Sistema de Juicio. **Pendiente de que el propietario lo juegue.** No se declara aprobado. V0.1.4.2 y V0.1.4.1 tampoco se declaran aprobadas.

### Añadido

- Medidor de Juicio de -100 a +100 y estados Neutral, Expiación y Condena
- Decisión moral después del Heraldo
- Efectos provisionales de ruta y HUD de Juicio
- Persistencia de decisiones y almas usadas
- JudgmentLab
- Alma especial con el orbe provisional; el interior negro de la puerta de la fortaleza ya no tapa ese punto

### Conservado

- Combate de jefe, sprite del Heraldo, derrotas persistidas, tajo de K y daño enemigo

## V0.1.4.2 — 2026-12-30

Combate de jefe. **Pendiente de que el propietario lo juegue.** No se declara aprobado. No incluye V0.1.5.

### Añadido

- Anticipación visible de cada ataque del Heraldo
- Ataque cuerpo a cuerpo, ataque de área y onda de choque
- Segunda fase y ventanas de vulnerabilidad
- Presentación de entrada y de derrota
- Recompensa especial Sello del Abismo
- Perfil reutilizable para los jefes siguientes
- Registro de animaciones gráficas definitivas pendientes

### Conservado

- PNG del Heraldo y sprites de ALIA
- Daño real a ALIA, persistencia de derrotas, tajo de K y rechazo de posiciones fuera del mapa

## V0.1.4.1 — 2026-12-29

Hotfix de combate. **Pendiente de confirmación del propietario.** No se declara aprobado. No incluye V0.1.5.

### Corregido

- El Heraldo del Abismo deja el marcador cuadrado y usa el PNG provisional del hotfix
- Devorador alado y alma errante detectan y dañan a ALIA en el suelo
- Las derrotas persisten por ID; reactivar encuentros no duplica ni revive
- Una escritura posterior del guardado ya no borra `defeated_spawn_keys`; la suite headless usa un guardado aislado
- El Heraldo derrotado no revive por recarga ni por reactivar la arena
- El ataque fuerte K completa un tajo ascendente y sale del estado
- Matar enemigos y reiniciar la arena del Heraldo ya no cambia shapes durante el flush de física
- La barra del Heraldo solo se muestra dentro de la arena
- El plano de primer plano de la Costa queda detrás de los actores
- La puerta de la fortaleza deja de tapar la parte baja del Heraldo

### Cambiado

- Versión `0.1.4.1` e indicador `V0.1.4.1 | rama | commit`
- Guardado versión 5 con `defeated_spawn_keys`
- El checkpoint guarda el punto de reaparición y no reinicia encuentros

### Conservado

- Sprites de ALIA y de los cuatro enemigos, clima, combate previo y controles

## V0.1.4 — 2026-12-29

Recuperación visual. **Pendiente de confirmación del propietario.** No se declara aprobada. Sin mecánicas nuevas ni Bestia del Mar Escarlata.

### Añadido

- Paquete `assets/visual_recovery_v014/` con atlas provisionales y referencias de ALIA
- Copias derivadas con alfa limpiado; originales intactos
- ALIA visible con regiones AtlasTexture para idle, carrera, salto/caída/aterrizaje y ataque
- Soldado, devorador, guardián y alma errante con una pose cada uno
- Documentación de poses, regiones descartadas y pendientes en `docs/v014-visual-recovery.md`

### Cambiado

- Versión `0.1.4` en `project.godot` y `App.GAME_VERSION`
- Indicador `V0.1.4 | rama | commit`

### Conservado

- Colisiones, daño, velocidad, cámara e IA
- Heraldo y maniquí con marcador provisional

### Ausente

- `hermana de ALIA.png` y `Hermana de ALIA foto .png` no estaban en el zip

## V0.1.3 — 2026-12-29

Infernal Creatures & AI. **Pendiente de confirmación del propietario.** No se declara aprobada.

### Añadido

- Framework modular: stats, brain, movimiento, combate, sensores, recompensas, factory y spawner
- Soldado condenado, Devorador alado, Guardián de las ruinas, Alma errante
- Minijefe El Heraldo del Abismo con arena, barra de vida, tres patrones y segunda fase
- Director de encuentros, pool de proyectiles, bestiario y EnemyLab
- Guardado versión 4
- Manifiesto de referencias ALIA/IRIA con originales ausentes
- Recursos provisionales en `assets/provisional/v013/`
- Informe `docs/v013-closing-report.md`

### Cambiado

- Versión `0.1.3` en `project.godot` y `App.GAME_VERSION`
- Costa: encuentros de aprendizaje, terrestre, aéreo, mixto, pesado y arena del Heraldo
- CombatLab usa la factory y enlaza EnemyLab

### Conservado

- ALIA, combate, Energía Celestial, Costa 2.5D, clima, parallax, luces, TechnicalSandbox, GraphicsLab y CombatLab
- Sprite jugable provisional de ALIA

### No incluido

- Arte final, Bestia del Mar Escarlata, Juicio completo, balance definitivo
- Originales `ALIA.png`, mixboards e imágenes de la hermana de ALIA (no encontrados)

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
