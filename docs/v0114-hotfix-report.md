# Hotfix V0.1.14 — traje, armas dibujadas y Llama

Fecha: 2026-12-31. Base: `develop` en `887fb1a` (V0.1.13). Versión **0.1.14 / V0.1.14**. **No se declara aprobada.**

## Regla de oro

Se conserva el atlas limpio aprobado de ALIA, su rostro, proporciones y nitidez. Las láminas del propietario se usaron solo como referencia. No se pegaron como sprites. No se usó `alia_turn_wings_atlas.png` ni `herald_motion_crystal_atlas.png`. No hay blur ni fondo gris en el arte jugable.

## Carrera

El clip `run` sigue en `run_0`..`run_3`. Las cuatro poses son la misma zancada, con la misma pierna adelantada.

Se intentó dibujar la zancada opuesta partiendo de esas poses: recolocar piernas con los píxeles aprobados, y dibujar muslo, media y bota con la paleta del atlas. Los intentos no pasaron la revisión a tamaño real. Al separar las piernas, el faldón se iba con ellas o las botas quedaban sueltas del cuerpo. Esas poses no entraron al juego. No se espejó cada fotograma y no se copiaron las cuatro poses actuales para fingir el cruce.

El ciclo de dos zancadas **no está corregido**. El video lento de esta versión no muestra contacto derecho, cruce y contacto izquierdo.

Poses que siguen faltando, con el diseño aprobado:

1. Contacto con el pie izquierdo adelantado.
2. Absorción izquierda.
3. Cruce del pie derecho hacia delante.
4. Impulso izquierdo.
5. Intermedios hasta 12–16 poses distintas por ciclo.
6. Un ciclo propio de caminar, si se separa de la carrera.

## Traje

Hay un traje alternativo jugable: **Gala ritual**. Recolorea el abrigo a plata oscura y el corpiño a vino, sobre las mismas poses. Conserva rostro, pelo, alas, mangas, medias, botas y el tamaño de cada pose. Se elige en pausa, se guarda y se ve en partida. Las láminas de daño y de poses del propietario no se pegaron.

## Armas

Al cambiar de arma, el cuerpo de ALIA muestra esa arma. La espada celestial sigue siendo la del atlas. La daga, el aletazo y la espada cadena están dibujados en las poses de `assets/v0114/alia/`. Tab y la pausa cambian el dibujo, no solo el nombre del HUD.

## Llama

La textura sigue midiendo 48×72. El dibujo es una gota irregular, con lenguas, núcleo claro, brasas y cola rota. En juego el sprite se gira hacia el avance, para que no se lea como una barra vertical. La vida sigue en 1,25 s y el sello se abre desde el cristal y desde el suelo de la arena.

## Zona 2

Estado exacto: **planificada**. No hay escena, kit, parallax propio, enemigos, jefe, punto de control ni salida. F8 sigue siendo una sesión de prueba aislada, solo en desarrollo. Detrás del sello abierto permanece `Zone2Guard`. No se fingió el Santuario.

## Suite

`./tools/qa_all.sh` terminó con código 0.

- Importación: OK
- GDScript: 133 archivos, 0 fallos
- Tests headless: 1426 pass, 0 fallos
- Costa, TechnicalSandbox, GraphicsLab, CombatLab y EnemyLab: OK
- Exportación de desarrollo: omitida, faltan plantillas oficiales

El log completo está en el store, `docs/v0114-qa-all.log`.

Una pasada anterior de la misma suite falló una vez la prueba de apoyo de la carrera, con 7 muestras. La repetición y esta pasada de `qa_all` la dieron por buena. No se cambió esa prueba.

## Videos

Pendiente de grabar con el commit de esta versión.

## Límites

- La carrera no tiene cruce de piernas.
- La zona 2 sigue planificada.
- El audio sigue siendo provisional y sintetizado.
- No se sincronizó la MSI.
