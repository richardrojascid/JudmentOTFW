# Estado del proyecto — Judgment of the Fallen Wings

## Versión

- Versión en desarrollo: **V0.1.4**
- Estado: **recuperación visual implementada, pendiente de confirmación del propietario**
- V0.1.3: implementada; pendiente de confirmación. **No se declara aprobada en este documento.**
- V0.1.2: implementada; pendiente de confirmación. **No se declara aprobada en este documento.**
- V0.1.1: implementada; pendiente de confirmación. **No se declara aprobada en este documento.**
- V0.1.0: implementada; el propietario la abrió en su PC. **No se declara aprobada en este documento.**
- V0.0.1: aprobada (2026-12-29)
- V0.0.2: sustituida por V0.1.0 en `develop`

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

- Confirmación del propietario de V0.1.4, V0.1.3, V0.1.2, V0.1.1 y V0.1.0
- Referencias de la hermana de ALIA: ausentes del paquete V0.1.4
- Sprite del Heraldo, maniquí y retratos de bestiario
- Arte y animación finales (los atlas V0.1.4 son provisionales)
- Bestia del Mar Escarlata: fuera de esta versión
- Sistema moral completo de Juicio
- Confirmación de 60 FPS en el PC del propietario (RTX 3050)

## Riesgos

- FPS de esta VM (llvmpipe) no representa el PC del propietario
- Presentación de ALIA usa atlas provisional sustituible
- Balance de combate, energía y criaturas no es definitivo

## Publicación

Push directo a `origin/develop` autorizado por el propietario. Sin merge a `main`.
