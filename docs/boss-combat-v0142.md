# Combate de jefe V0.1.4.2

**Estado:** implementado en `develop`. Pendiente de que el propietario lo juegue. **No se declara aprobado.**

No incluye V0.1.5. El bloque A (V0.1.4.1) tiene criterios técnicos de captura y pruebas, y sigue pendiente de juego del propietario.

## Captura previa, en `b2c719a`

Antes de cambiar el combate se capturó la arena del Heraldo en `b2c719a`. Indicador: `V0.1.4.1 | develop | b2c719a`. ALIA se ve de la cabeza a los pies. El Heraldo se ve entero, con las patas sobre la plataforma. Las rocas del primer plano quedan en el borde inferior y no tapan a ninguno de los dos. No hizo falta corregir un plano antes de seguir.

Copia: `media/v0142-herald-arena-before-b2c719a.png` en el almacén del Project.

## Qué se añadió

- Anticipación visible y distinta para cada ataque: marca frontal de cuerpo a cuerpo, anillo de área y línea de onda en el suelo.
- Ataque cuerpo a cuerpo, ataque de área y onda de choque que viaja a ambos lados.
- Segunda fase al llegar a la mitad de la vida, con aviso, marca `II` y ondas más rápidas.
- Ventana de vulnerabilidad después de cada ataque: el jefe recibe más daño y muestra la marca `ABIERTA`.
- Barra de vida de la arena, conservada.
- Presentación de entrada y de derrota.
- Recompensa especial `herald_abyss_seal` (Sello del Abismo), persistida en `collected_relics`. Si el jefe ya cayó y el sello no se recogió, reaparece al cargar la Costa.
- Arquitectura reutilizable: `BossFightProfile`, catálogo de patrones, vista de anticipación, onda y recogida. Un jefe siguiente puede añadir `data/bosses/<id>_fight.tres`.
- El PNG `assets/combat_hotfix_v0141/herald_of_the_abyss_idle.png` y los sprites de ALIA no se sustituyeron.

## Conservado

- Daño real del Heraldo a ALIA.
- Persistencia de derrotas, incluido `herald_defeated`.
- Tajo ascendente de K.
- Rechazo de posiciones fuera del mapa.

## Animaciones definitivas

Siguen pendientes. El registro está en `docs/boss-pending-animations-v0142.md`. Las marcas de anticipación, la onda y el sello son dibujo provisional.

## Pruebas

La suite `./tools/run_headless_tests.sh` cubre anticipación, los tres ataques, segunda fase, vulnerabilidad, barra, entrada, derrota, recompensa y reutilización del perfil, además de la regresión anterior. Resultado: `passed=451 failed=0`.

Las capturas de combate se toman después del commit, para que el indicador muestre ese hash. La versión no se declara aprobada.
