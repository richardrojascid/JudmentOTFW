# Hotfix V0.1.13 — carrera, zona 2, armas, Llama y audio

Fecha: 2026-12-31. Base: `develop` en `73b6687` (V0.1.12). Versión **0.1.13 / V0.1.13**. **No se declara aprobada.**

## Regla de oro

Se conserva el atlas limpio aprobado de ALIA, su rostro, proporciones y nitidez. Las láminas nuevas del propietario se usaron solo como referencia de poses, ropa y armas. No se pegaron como sprites. No se usó `alia_turn_wings_atlas.png` ni `herald_motion_crystal_atlas.png`. No hay blur, halo blanco ni fondo gris en el arte jugable.

## Carrera

En `73b6687` el clip `run` sigue en `run_0`..`run_3`. Las cuatro poses son la misma zancada, con la misma pierna adelantada. La causa ya estaba vista en video de V0.1.12; no se volvió a grabar el antes.

Se intentó dibujar la zancada opuesta y los intermedios con el diseño aprobado. Los intentos fallaron la revisión a tamaño real: cambiaban el traje, el fondo o las piernas, o no coincidían con el atlas. Esas poses no entraron al juego. No se espejó cada fotograma, no se estiró y no se copiaron las cuatro poses actuales para fingir el cruce.

El ciclo de dos zancadas **no está corregido**. El video lento de esta versión no muestra contacto derecho, cruce y contacto izquierdo. Caminar, correr, frenar, girar y saltar siguen diferenciados por clips y cadencia, y el apoyo de la bota de V0.1.12 se conserva. La sincronía con la velocidad y el movimiento secundario no se reescribieron.

Poses que siguen faltando, con el diseño aprobado:

1. Contacto con el pie izquierdo adelantado.
2. Absorción izquierda.
3. Cruce del pie derecho hacia delante.
4. Impulso izquierdo.
5. Intermedios hasta 12–16 poses distintas por ciclo.
6. Un ciclo propio de caminar, si se separa de la carrera.

## Zona 1 y zona 2

La suite volvió a comprobar la clave antigua `limited_wave_condemned_soldier_1540`, el cristal, la Llama y el sello. F8 sigue siendo una sesión de prueba aislada, solo en desarrollo. CombatLab conserva su F8. Fuera de desarrollo el filtro se apaga.

Estado exacto de la zona 2: **planificada**. No hay escena, kit, parallax propio, enemigos, jefe, punto de control ni salida. El plan sigue en `docs/v017-ash-sanctuary-plan.md`. Detrás del sello abierto permanece `Zone2Guard`.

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
| Acceso de prueba | F8, solo desarrollo, sesión aislada junto al sello |

No se construyó una entrada mínima. Un borrador geométrico de volcanes y plataformas no alcanza la nitidez de la Costa, y ese borrador no se integró. F8 no puede entrar a una zona que no existe: deja a ALIA junto al sello y el aviso dice que el Santuario sigue planificado.

## Ropa

El traje por defecto sigue siendo el atlas aprobado. La pausa muestra que los otros trajes no están integrados. Faltan juegos completos de sprites de ALIA, con la misma nitidez, para cada traje de la referencia. No se integró un traje roto.

## Armas

Hay cuatro armas jugables, con cambio por Tab o en pausa, guardado en `equipped_weapon` y lectura en el HUD:

| Arma | Daño | Alcance del golpe ligero | Recuperación |
| --- | --- | --- | --- |
| Espada celestial | 1.00 | 1.00 | 1.00 |
| Daga Rápida | 0.75 | 0.72 | 0.72 |
| Aletazo Cortante | 0.90 | 0.90 | 1.00 |
| Espada Cadena | 1.15 | 1.35 | 1.18 |

Cada una tiene un icono de píxeles propio. El dibujo de ALIA conserva la espada del atlas aprobado: no hay poses nuevas por arma. No se añadieron biblias ni estados de la lámina.

## Llama

La Llama pasa de 19×30 a 48×72, con núcleo, lenguas, brasas y estela, filtro nearest y fondo transparente. La vida, la velocidad, el daño y la hitbox no bajan. La suite comprueba que sigue abriendo el sello.

## Audio y música

En V0.1.12 ya existían 15 efectos provisionales, pero los pasos no se reproducían y el ataque de ALIA no disparaba un silbido propio. El comentario de esos archivos decía que no había voz.

El golpe ligero al Heraldo ya disparaba `herald_hurt`. La ejecución no pasaba por la hurtbox, y el golpe que mataba se silenciaba porque el enemigo ya estaba marcado como muerto. Ambos casos vuelven a sonar.

V0.1.13 añade efectos originales para pasos, ataque, esfuerzo, daño y aterrizaje de ALIA, y ataques y daño de soldado, guardián, devorador, alma y Heraldo. Siguen los efectos provisionales anteriores. Hay dos piezas originales: `coast_apocalypse.wav` y `herald_danger.wav`. La música del Heraldo entra al activar la arena y vuelve la de la Costa al terminar o salir.

Esta máquina no tiene tarjeta de sonido (`/dev/snd` ausente). Godot puede escribir a un sumidero nulo de PulseAudio. Un video mudo no demuestra que se oiga. La prueba de disparo queda en el log `[Audio]` y `[Music]`, y en la captura del monitor cuando el sumidero recibe muestras.

## Texto del cristal

El aviso al recoger el cristal ya no es una etiqueta del mundo sobre la arena. Tanto «Recoge el cristal» como el desbloqueo van en una capa de pantalla, bajo el HUD. En el video, «Punto de respawn» y el sello siguen legibles mientras aparece el aviso.

## Suite

`./tools/qa_all.sh` terminó con código 0 después de los cambios de esta versión.

- Importación: OK
- GDScript: 132 archivos, 0 fallos
- Tests headless: 1388 pass, 0 fallos
- Costa, TechnicalSandbox, GraphicsLab, CombatLab y EnemyLab: OK
- Exportación de desarrollo: omitida, faltan plantillas oficiales

La medición del apoyo espera a que la carrera entre en régimen y solo compara cuando el cuerpo ya avanzó más de 10 px. Por debajo de eso el balanceo secundario movía el sprite unos píxeles y la prueba fallaba de forma intermitente. El patinaje real, con el sprite siguiendo casi todo el avance, sigue fallando la prueba.

## Videos

Grabados en Godot con el sello `V0.1.13 | rama=develop | commit=a2b572d`. No usan `73b6687` ni `34a6cfc`.

| Video | Qué se ve | Qué dispara el log |
| --- | --- | --- |
| Carrera derecha e izquierda, normal y lenta | ALIA corre a ambos lados. El video lento no muestra contacto derecho, cruce y contacto izquierdo: la misma pierna sigue adelantada | `alia_step` y música de la Costa |
| Caminar, correr, girar y saltar | Caminata, carrera, giro y salto en la Costa | `alia_step`, `alia_effort`, `alia_land`, `alia_swing` |
| Cambio de arma | Tab cambia el nombre del arma; la pausa muestra Espada celestial | `weapon_swap`, `alia_swing` |
| Cambio de ropa | La pausa dice que el traje aprobado es el único integrado | Música de la Costa. No hay cambio de traje |
| Llama | Proyectil de 48×72 con núcleo, lenguas y estela | `fire_breath` |
| Heraldo y cristal | Cae el Heraldo, aparece el cristal, E lo recoge, la Llama se desbloquea, el sello se abre y el aviso dice que el Santuario sigue planificado | `herald_hurt` 9 veces, `herald_attack`, música de jefe al entrar y de Costa al salir, `fire_breath` |
| F8 | Sesión de prueba junto al sello y vuelta a la Costa con F6 | El log dice que el guardado real queda intacto |
| Audio de enemigos | Combate en la Costa contra soldados, guardián, devorador y almas | `soldier_attack`, `soldier_hurt`, `guardian_attack`, `guardian_hurt`, `devourer_attack`, `devourer_hurt`, `soul_attack`, `alia_hurt` |

Un video con pista de audio no basta. Cada toma escribió `[Music] coast` y el WAV del monitor de PulseAudio tiene RMS mayor que 2900. Las tomas de combate, carrera, armas y Llama también escribieron `[Audio] sfx ... playing=true`. La toma de ropa solo dispara la música, porque no hay cambio de traje. Esta VM no tiene `/dev/snd`: no hay altavoz físico que escuchar. La suite se volvió a ejecutar después de las grabaciones: 1388 pass, 0 fallos.

Hoja de contacto: las cuatro poses aprobadas, numeradas, con región y pivote. No hay poses nuevas.

## Límites

- La carrera no tiene cruce de piernas.
- La zona 2 sigue planificada.
- No hay trajes alternativos jugables.
- El cuerpo de ALIA no cambia de arma dibujada.
- El audio es provisional y sintetizado. En esta VM no hay salida de altavoz física.
- No se sincronizó la MSI.
