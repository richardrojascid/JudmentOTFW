# GDD — Judgment of the Fallen Wings

## Identificación

- Nombre: Judgment of the Fallen Wings
- Estudio provisional: Nexora Games
- Versión documentada: V0.1.14 (pendiente de confirmación del propietario)
- Género previsto: metroidvania / hack and slash
- Tono: fantasía oscura

## Objetivo de producto

Juego comercial multiplataforma con identidad artística original. La referencia de calidad de combate es *Blasphemous*. La referencia de profundidad cinematográfica es *The Last Night*. No se copiarán assets, personajes, música ni diseños protegidos de esas obras ni de otros títulos.

## Decisiones confirmadas

- Protagonista: ALIA, ángel caído que desciende a través de nueve infiernos.
- Personajes centrales: ALIA, IRIA y Sariel.
- El juego incluye almas, reliquias, habilidades desbloqueables, exploración y backtracking.
- Existe un sistema moral llamado Juicio, basado en Expiación y Condena.
- Ambientación inicial: Costa del Apocalipsis.
- Prioridad de jugabilidad 2D con profundidad visual 2.5D.
- Idioma de implementación: GDScript tipado sobre Godot 4.x estable.

## Alcance de V0.1.14 (implementado)

- Traje ritual jugable, elegible en pausa y visible en partida, sobre el diseño aprobado de ALIA
- El dibujo de ALIA muestra la daga, el aletazo o la espada cadena
- La Llama se orienta al avance y tiene silueta irregular de fuego, sin bajar el alcance del sello
- La carrera sigue sin cruce de piernas y el Santuario sigue planificado

## Alcance de V0.1.13 (implementado)

- Cuatro armas jugables con cambio, alcance y daño distintos
- Llama del Abismo más detallada, sin bajar el combate
- Efectos de ALIA y criaturas, y música original de Costa y Heraldo
- Aviso del cristal fuera del rótulo de la arena
- La carrera sigue sin cruce de piernas, los trajes nuevos no están integrados y el Santuario sigue planificado

## Alcance de V0.1.12 (implementado)

- Apoyo visual de la carrera para que la bota no patine durante cada pose aprobada
- La oleada final guardada con la clave antigua no reaparece
- F8 de desarrollo abre una sesión de prueba aislada; el Santuario de las Cenizas sigue planificado
- El cruce de piernas no está terminado: faltan las poses de la zancada opuesta
- Detalle en `docs/hotfix-alia-run-zone2-report.md`

## Alcance de V0.1.11 (implementado)

- Arena del Heraldo con tres plataformas y cámara de aproximación
- Cristal de fuego y poder Llama del Abismo, sin sustituir el Juicio
- Parallax con partículas cercanas; las capas que no tienen fuente propia siguen pendientes
- Detalle en `docs/v0163-signature-pixel-art-report.md`

## Alcance de V0.1.10 (implementado)

- Exploración sin cortes de cámara entre sectores
- La Costa recorre entrada costera, pasarela, ruinas y arena del Heraldo
- Opción para reducir el movimiento de cámara
- Detalle en `docs/cinematic-coast-v0110.md`

## Alcance de V0.1.9 (implementado)

- Los enemigos golpean con su arma tras un aviso legible
- El Heraldo suma aliento de fuego y tentáculos
- Los golpes pesados derriban a ALIA y su retrato reacciona al combate
- Detalle en `docs/combat-expressive-v019.md`

## Alcance de V0.1.8 (implementado)

- Al girar, ALIA pasa la espada de una mano a otra y, en calma, se aparta el cabello con la mano libre. La lógica está lista; la representación espera arte
- El pecho responde al movimiento con un recorrido breve contenido por la armadura
- El cabello conserva un instante la inercia al girar y los pasos siguen la velocidad real
- Detalle en `docs/turn-physics-v018-alia.md`

## Alcance de V0.1.7 (implementado)

- Combo ligero de tres golpes distintos: horizontal, diagonal ascendente y remate con salto corto
- Ataque fuerte ascendente con regreso gradual a la guardia
- ALIA respira según su estado: tranquila, agitada tras combatir y cansada con poca vida
- Cabello, alas y faldones reaccionan al movimiento, al viento y al combate. El torso se mueve con sobriedad
- Tras 10–18 s sin actuar, ALIA se relaja, sacude el cabello y mira alrededor, o estira las alas y suelta plumas
- Opción para reducir o apagar el movimiento secundario
- La representación es provisional. Detalle en `docs/consolidation-v017-alia.md`

## Etapas siguientes previstas

Voz japonesa, poderes aéreos completos y deterioro visual definitivo.

## Alcance de V0.1.3 (implementado)

- Framework modular de enemigos e IA
- Soldado condenado, Devorador alado, Guardián de las ruinas, Alma errante
- Minijefe El Heraldo del Abismo
- Director de encuentros, bestiario y EnemyLab
- Se conservan ALIA, combate, Energía Celestial, Costa 2.5D, clima, parallax y CombatLab

## Alcance de V0.1.2 (implementado)

- Evolución de movimiento y combate de ALIA
- Energía Celestial provisional
- Transformación visual de prueba Neutral / Expiación / Condena
- CombatLab para validar habilidades
- Se conserva la Costa 2.5D de V0.1.1

## Alcance de V0.1.1 (implementado)

- Primera sección de la Costa con lectura visual de playa devastada, mar, pecios, columnas, ruinas góticas, vegetación oscura, almas, tormenta y entrada a fortaleza
- Presentación 2.5D provisional, clima y laboratorio gráfico
- Variantes de apariencia Expiación y Condena preparadas con tintes provisionales
- Se conserva el bucle jugable de V0.1.0

## Alcance de V0.1.0 (implementado)

- Costa del Apocalipsis sección 01 ampliada (exploración, combate, bloqueos)
- Movimiento avanzado y combate v1 de ALIA
- Enemigos provisionales, almas, reliquia de prueba, HUD
- Guardado versión 3 (vida, respawn, almas)

## Alcance de V0.0.1 (confirmado)

V0.0.1 valida la base técnica. Incluye estructura modular, `TechnicalSandbox`, marcador de ALIA, cámara, parallax e indicador de FPS.

## Propuestas pendientes de aprobación

Estas propuestas no son decisiones confirmadas:

- Resolución lógica 640×360 con escalado fraccionario a la resolución de la ventana (V0.1.7)
- Lista exacta de plataformas comerciales
- Moveset definitivo de combate de ALIA
- Identidad jugable de IRIA y Sariel
- Nombres y orden detallado de los nueve infiernos
- Valores, reglas y consecuencias de Expiación y Condena
- Catálogo de almas, reliquias y habilidades
- Mapa de la Costa del Apocalipsis
- Dirección de audio y banda sonora
- Monetización, distribución y clasificación por edades
- Textos narrativos del bestiario
- Diseño visual definitivo de criaturas y del Heraldo

## Pilares de diseño propuestos

Pendientes de aprobación:

1. Combate preciso y deliberado.
2. Exploración con retorno a zonas ya visitadas.
3. Atmósfera cinematográfica mediante capas, luz y composición.
4. Juicio como lectura moral de las acciones del jugador.

## Fuera de alcance actual

Cualquier mecánica, zona, enemigo o cinemática no listada en “Decisiones confirmadas” permanece fuera. El Documento Maestro de Preproducción V0.1 no está en el repositorio; no se reproduce aquí. No se incluye la Bestia del Mar Escarlata.
