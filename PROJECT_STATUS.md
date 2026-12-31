# Estado del proyecto — Judgment of the Fallen Wings

## Versión

- Versión en desarrollo: **V0.1.14** (traje ritual, armas dibujadas y Llama; la carrera sigue sin cruce aprobado)
- Estado: **traje ritual, armas dibujadas y Llama irregular implementados. El cruce de piernas y el Santuario siguen pendientes de arte. No se declara aprobada.**
- V0.1.12: apoyo de la carrera y reaparición de la oleada corregidos. **No se declara aprobada.**
- V0.1.11: cierre jugable de la Costa y la arena implementado. **No se declara aprobada.**
- V0.1.10: cámara continua y Costa cinematográfica implementadas. **No se declara aprobada.**
- V0.1.9: combate expresivo, Heraldo y HUD implementados, con arte y sonido provisionales. **No se declara aprobada.**
- V0.1.8: giro y física secundaria de ALIA implementados, con representación provisional y partes pendientes de arte. **No se declara aprobada.**
- V0.1.7: consolidación de combate y animación implementada. **No se declara aprobada.**
- V0.1.6.2: corrección del ataque ligero J implementada. **No se declara aprobada.**
- V0.1.6.1: corrección de la estela del ataque K implementada. **No se declara aprobada.**
- V0.1.6: primera etapa de Organic Character Evolution implementada. **No se declara aprobada.**
- V0.1.5: sistema de Juicio implementado; el propietario aceptó ese avance.
- V0.1.4.2: combate de jefe implementado. **No se declara aprobado.**
- V0.1.4.1: hotfix de combate implementado; el bloque A tiene criterios técnicos de captura y pruebas. **No se declara aprobado.** El propietario todavía tiene que jugarlo.
- V0.1.4: recuperación visual implementada; pendiente de confirmación. **No se declara aprobada en este documento.**
- V0.1.3: implementada; pendiente de confirmación. **No se declara aprobada en este documento.**
- V0.1.2: implementada; pendiente de confirmación. **No se declara aprobada en este documento.**
- V0.1.1: implementada; pendiente de confirmación. **No se declara aprobada en este documento.**
- V0.1.0: implementada; el propietario la abrió en su PC. **No se declara aprobada en este documento.**
- V0.0.1: aprobada (2026-12-29)
- V0.0.2: sustituida por V0.1.0 en `develop`

## Completado en V0.1.14

- Traje ritual elegible en pausa y visible en partida, derivado del atlas aprobado
- El cuerpo de ALIA muestra la daga, el aletazo o la espada cadena
- La Llama se lee como fuego irregular y conserva el alcance que abre el sello
- La carrera y la zona 2 no se declaran terminadas
- Detalle en `docs/v0114-hotfix-report.md`

## Completado en V0.1.13

- Cuatro armas jugables, con cambio en pausa o con Tab, guardado y HUD
- Llama del Abismo más detallada, sin bajar el combate ni la apertura del sello
- Efectos de ALIA y de las criaturas, y música original de Costa y Heraldo
- El bucle de música fija el final en el largo real, para que la pieza avance y se oiga
- El aviso del cristal deja de tapar el rótulo de la arena
- El golpe final y la ejecución del Heraldo disparan `herald_hurt`
- F8 conserva la posición junto al sello y la pausa muestra el arma sin tapar Salir
- La carrera, los trajes nuevos y la zona 2 no se declaran terminados
- Detalle en `docs/v0113-hotfix-report.md`

## Completado en V0.1.12

- Diagnóstico de la carrera: `run_0` a `run_3` son fases de una sola zancada, con la misma pierna adelantada
- Compensación de apoyo para que la bota no patine durante cada pose
- La clave guardada `limited_wave_condemned_soldier_1540` cuenta como derrota del soldado que ahora nace en x=1460
- F8 de desarrollo abre una sesión aislada y avisa que el Santuario sigue planificado
- F6 vuelve a la partida real sin escribir la posición de la sesión de prueba
- Commit de implementación: `9412173`
- Detalle en `docs/hotfix-alia-run-zone2-report.md`

## Completado en V0.1.11

- Arena del Heraldo, cámara de aproximación y cristal de fuego
- Llama del Abismo sin sustituir el Juicio, dibujada como fuego con lenguas, núcleo y cola
- Recompensa y alma de la Costa en píxeles, sin romper el Juicio ni la persistencia de la reliquia
- Tramo quieto antes de la arena y combate del Heraldo sin soldados de la Costa
- Ventana de vulnerabilidad con fisuras y brasas, sin aro de depuración
- La Llama abre el sello desde el cristal y desde el suelo de la arena; el aviso cabe en pantalla
- Arte aprobado de ALIA y del Heraldo conservado
- Detalle en `docs/v0163-signature-pixel-art-report.md`

## Completado en V0.1.10

- Causa del corte de cámara identificada y corregida
- Costa en cinco planos con los recursos del paquete V0.1.6
- Recuperación al salir del mapa y cierre del hueco bajo la puerta derecha
- Detalle en `docs/cinematic-coast-v0110.md`

## Completado en V0.1.9

- Enemigos que dañan con su arma o ataque anunciado
- Aparición y reintento fiables del Heraldo, fuego y tentáculos
- Reacciones de ALIA, feedback de impacto, HUD expresivo e iluminación de enemigos
- Estado por bloque en `docs/combat-expressive-v019.md`

## Completado en V0.1.8

- Lógica completa de giro y transferencia de espada
- Movimiento provisional del pecho independiente del torso
- Inercia del cabello por segmentos y pisadas sincronizadas
- Clasificación en `docs/turn-physics-v018-alia.md`

## Completado en V0.1.7

- J y K verificados con teclado y mando en los tres estados de Juicio; golpes 2 y 3 diferenciados y K suavizado
- Física secundaria, respiración, inactividades, render nítido, panel y medición de rendimiento
- Buena parte de la representación es provisional. Clasificación en `docs/consolidation-v017-alia.md`

## Completado en V0.1.6.2

- Ataque ligero completo con una pulsación y combo de tres golpes distinguibles
- Buffer, ventana de combo y empuje de enemigos corregidos
- Animación corporal y efectos provisionales. Detalle en `docs/hotfix-v0162-ataque-j.md`

## Completado en V0.1.6.1

- Retirado el rectángulo que tapaba a ALIA en el ataque K
- Estela curva ascendente y efectos de impacto, ambos provisionales y generados por código
- Animación corporal de K provisional, montada con poses existentes. Faltan fotogramas propios (`docs/ALIA_ANIMATION_ASSET_REQUIREMENTS.md`)
- Detalle en `docs/hotfix-v0161-estela-k.md`

## Completado en V0.1.6

- Enemigos y Heraldo del Abismo, único jefe existente, miran hacia ALIA
- Locomoción y fases de salto de ALIA, en su mayoría con movimiento procedural provisional
- Capas y movimiento secundario preparados a la espera de arte separado
- AnimationLab
- Sin fotogramas nuevos. Detalle en `docs/organic-character-evolution.md`

## Completado en V0.1.5

- Estados Neutral, Expiación y Condena con medidor de -100 a +100
- Decisión moral después del Heraldo: liberar, condenar, absorber o seguir
- HUD de Juicio, persistencia y JudgmentLab
- Sprites de ALIA conservados; efectos visuales provisionales
- El alma especial usa el orbe provisional. El rectángulo negro junto a ella era la masa opaca de la puerta de la fortaleza y ya no se dibuja.
- Indicador `V0.1.5 | rama | commit`
- Informe en `docs/judgment-v015.md`

## Completado en V0.1.4.2

- Anticipación visible de cuerpo a cuerpo, área y onda de choque
- Segunda fase, ventanas de vulnerabilidad, barra, entrada, derrota y Sello del Abismo
- Perfil reutilizable para jefes siguientes
- PNG del Heraldo y sprites de ALIA conservados
- Indicador `V0.1.4.2 | rama | commit`
- Informe en `docs/boss-combat-v0142.md`
- Animaciones definitivas pendientes en `docs/boss-pending-animations-v0142.md`

## Completado en V0.1.4.1

- Heraldo visible con el PNG provisional del hotfix, escala uniforme y pivote al suelo
- Los cuatro arquetipos y el Heraldo detectan y causan daño real
- Derrotas persistidas por ID de spawn; sin duplicar al reactivar encuentros
- La suite headless aísla el guardado; una escritura posterior no borra las derrotas
- Ataque fuerte K con tajo ascendente provisional
- Indicador `V0.1.4.1 | rama | commit`
- Informe en `docs/hotfix-v0141.md`

## Completado en V0.1.4

- Atlas provisionales de ALIA y de los cuatro enemigos integrados en gameplay
- Referencias de ALIA preservadas; no usadas como sprites
- Limpieza de alfa en copias derivadas
- Indicador `V0.1.4 | rama | commit`
- Heraldo y otros marcadores registrados como pendientes

## Completado en V0.1.3

- Framework modular de enemigos reutilizando `enemy_base`, hitboxes, hurtboxes y CombatLab
- IA con anticipación, zona limitada, bordes y retorno
- Soldado condenado, Devorador alado, Guardián de las ruinas, Alma errante
- Minijefe El Heraldo del Abismo con arena, barra, tres patrones y segunda fase
- Director de encuentros, pool de proyectiles, bestiario y EnemyLab
- Costa conservada con zonas de aprendizaje, terrestre, aérea, mixta, pesada y arena
- Indicador `V0.1.3 | rama | commit`

## Conservado de V0.1.2, V0.1.1 y V0.1.0

ALIA, combate, Energía Celestial, Costa 2.5D, clima, parallax, luces, laboratorio gráfico, TechnicalSandbox, CombatLab, HUD, guardado y respawn.

## Pendiente

- Arte por capas y fotogramas definitivos de ALIA
- Voz japonesa, poderes aéreos completos y deterioro visual definitivo
- Poses definitivas de reacción de ALIA, ciclos de enemigos y del Heraldo, y sonido final
- Fondos vecinos y más variedad de piezas para la Costa; medición de rendimiento en el equipo del propietario
- Capas de parallax 0.02, 0.12, 0.30 y 0.65, poses dibujadas que faltan y zona 2 planificada
- Confirmación del propietario de V0.1.14, V0.1.13, V0.1.12, V0.1.11, V0.1.10, V0.1.9, V0.1.8, V0.1.7, V0.1.6.2, V0.1.6.1, V0.1.6, V0.1.5, V0.1.4.2, V0.1.4.1, V0.1.4, V0.1.3, V0.1.2, V0.1.1 y V0.1.0
- Poses de la zancada opuesta de ALIA y ciclo de 12 a 16 fotogramas
- Referencias de la hermana de ALIA: ausentes del paquete V0.1.4
- Animación del Heraldo, maniquí y retratos de bestiario
- Arte y animación finales (los atlas V0.1.4 son provisionales)
- Bestia del Mar Escarlata: fuera de esta versión
- Sistema moral completo de Juicio
- Confirmación de 60 FPS en el PC del propietario (RTX 3050)

## Riesgos

- El render a resolución de ventana cuesta más; el perfil bajo conserva el escalado anterior
- FPS de esta VM (llvmpipe) no representa el PC del propietario
- Presentación de ALIA usa atlas provisional sustituible
- Balance de combate, energía y criaturas no es definitivo

## Publicación

Push directo a `origin/develop` autorizado por el propietario. Sin merge a `main`.
