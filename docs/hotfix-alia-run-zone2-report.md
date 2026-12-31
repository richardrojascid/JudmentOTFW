# Hotfix V0.1.12 — carrera de ALIA y acceso a la zona 2

La revisión de V0.1.13 está en `docs/v0113-hotfix-report.md`. Este documento conserva el resultado de V0.1.12.

Fecha: 2026-12-31. Base: `develop` en `34a6cfc` (V0.1.11). Commit de implementación: `9412173`. Versión **0.1.12 / V0.1.12**. **No se declara aprobada.**

## Causa real de la carrera

Se reprodujo el ciclo en Godot sobre V0.1.11 antes de cambiar el código. El clip `run` recorre `run_0`, `run_1`, `run_2` y `run_3` en orden, a 60 fps, sin reiniciarse cada fotograma y sin saltar poses. `AliaGait` sigue con `FRAMES=4` y `STRIDE=54`, gobernado por la distancia real.

Las cuatro poses aprobadas son una sola zancada. En las cuatro, la bota adelantada es la misma y la otra queda atrás. No hay dibujo con la pierna contraria adelantada, ni fase de cruce. Por eso ALIA parece dar saltitos con la misma pierna. El giro por espejo horizontal no crea esa alternancia.

También se midió patinaje de código: mientras una pose seguía en pantalla, el sprite acompañaba todo el avance del cuerpo. Eso se corrigió. El cruce de piernas no se puede corregir sin poses nuevas.

Descartes comprobados:

- El recorte del atlas no intercambia las piernas entre fotogramas.
- El orden y la duración no reinician el clip en cada `play`.
- El pivote de cada pose está documentado en la hoja de contacto.
- La cadencia ya seguía la velocidad real; el defecto visible era de arte, más el patinaje del apoyo.

## Qué se corrigió

- Durante caminar y correr, el sprite se retrasa contra el avance mientras dura la pose de apoyo, con tope de 28 px. La física, las hitboxes y la cámara no se mueven con ese desfase.
- Una partida con la clave antigua `limited_wave_condemned_soldier_1540` ya no reaparece al soldado que ahora nace en x=1460. También se reconocen `limited_wave_condemned_soldier_1580` y `limited_wave_wandering_soul_1620`. El guardado no se reescribe.
- F8, solo si `dev_unlock_all_abilities()`, abre una sesión aislada junto al sello (x=1888). El aviso dice que el Santuario sigue planificado. F8 reinicia la sesión. F6 vuelve a la Costa. Al salir, la sala de prueba no escribe su posición en la partida real. CombatLab conserva F8 para EnemyLab.

## Límite de arte

No se crearon poses nuevas. Inventarlas por espejo, copia, estirado o un atlas con halo habría roto la regla de oro. El ciclo de dos zancadas sigue pendiente.

Poses que faltan, además de las cuatro aprobadas, para un ciclo de 12 a 16 dibujos:

1. Contacto con el pie izquierdo adelantado y el derecho retrasado.
2. Absorción y transferencia de peso sobre el izquierdo.
3. Paso y cruce del derecho hacia delante, con el izquierdo en apoyo.
4. Impulso izquierdo y breve fase aérea de carrera.
5. Intermedios entre contacto, absorción, cruce e impulso de cada pierna, hasta 12–16 poses distintas.
6. Un ciclo propio de caminar, si se quiere separar de la carrera. Hoy caminar reutiliza las mismas cuatro poses, a menor cadencia.

No se declara arte de carrera terminado. El video no demuestra cruce de piernas.

## Flujo de la primera pantalla

En Godot se comprobó:

- Derrota del Heraldo y aparición del cristal.
- Recogida y desbloqueo de la Llama del Abismo.
- Apertura del sello con la Llama.
- Al avanzar, ALIA se detiene en el cierre. El aviso dice que el sello está abierto y que el Santuario de las Cenizas sigue planificado.

La zona 2 no se carga porque no existe.

## Estado de la zona 2

Estado exacto: **planificada**. No hay escena, kit, parallax propio, enemigos, jefe, punto de control ni salida. El plan sigue en `docs/v017-ash-sanctuary-plan.md`. Detrás del sello abierto permanece `Zone2Guard`.

| Componente | Estado |
| --- | --- |
| Escena jugable | No existe |
| Suelo, plataformas, puente | No existen |
| Parallax e iluminación propios | No existen |
| Enemigos del santuario | No existen |
| Jefe | No existe |
| Punto de control | No existe |
| Salida | No existe |
| Cierre seguro tras el sello | `Zone2Guard` en la Costa |
| Acceso de prueba | F8, solo desarrollo, sesión aislada |

No se construyó una entrada mínima: no hay arte original del santuario con la nitidez aprobada.

## F8

- Activo solo en desarrollo, detrás de `dev_unlock_all_abilities()`. Una exportación comercial (`release` y no debug) apaga ese filtro.
- No choca con F3, F4, F7, F9 ni F10.
- En CombatLab, F8 sigue abriendo EnemyLab.
- La sesión aísla el guardado. No marca Heraldo derrotado ni cristal en la partida real.
- Permite la Llama, reiniciar con F8 y volver con F6.
- En esta máquina no hay plantillas de exportación, así que no se ejecutó un binario comercial. El filtro de release está en código y en la suite.

Comprobación en vivo, con guardado de sandbox: F8 deja a ALIA en x=1888 con el aviso; F8 otra vez reinicia en x=1888; F6 vuelve a x=420. El archivo de esa partida conserva Heraldo no derrotado, cristal no recogido y la clave antigua de la oleada.

## Suite

`./tools/qa_all.sh` terminó con código 0.

- Importación: OK
- GDScript: 129 archivos, 0 fallos
- Tests headless: 1350 pass, 0 fallos
- Costa, TechnicalSandbox, GraphicsLab, CombatLab y EnemyLab: OK
- Exportación de desarrollo: omitida, faltan plantillas oficiales

## Videos y capturas

Grabados desde Godot, 1920×1080, 60 fps. La hoja de contacto es referencia de atlas; el juego ejecutado está en los videos.

- Carrera antes, V0.1.11: derecha, izquierda, y ambas en cámara lenta
- Carrera después, V0.1.12: derecha, izquierda, y ambas en cámara lenta, más de tres ciclos
- Transición caminar, correr, girar y saltar
- Derrota del Heraldo y aparición del cristal
- Recogida del cristal
- Apertura del sello y tope en el cierre
- F8: sesión de prueba y uso de la Llama en esa sesión

Las copias de entrega están en el almacén del proyecto, carpeta `media/`, con prefijo `v0112-`.
