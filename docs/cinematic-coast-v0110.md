# V0.1.10 — Costa cinematográfica y cámara continua

Esta entrega implementa el paquete **V0.1.6** (`assets/cinematic_coast_v016/PROMPT_CURSOR.md`). Se numera V0.1.10 porque el juego ya estaba en V0.1.9. Donde el encargo dice "L" se entiende el combo de J.

**Pendiente de que el propietario la juegue. No se declara aprobada.**

## Estado por bloque

| Bloque | Estado | Detalle |
| --- | --- | --- |
| A. Cámara | Funcional | Causa reproducida y medida; cámara única continua |
| B. Límites del mapa | Funcional | Recuperación al salir del mapa y cierre bajo la puerta derecha |
| C. Recursos | Funcional (arte provisional) | Originales intactos y catálogo en `data/presentation/v0110_coast_assets.json` |
| D. Costa | Funcional (arte provisional) | Cinco planos en `scenes/world/costa_apocalipsis_sala01.tscn` |
| E. Pruebas | Funcional | `tests/cinematic_coast_v0110_tests.gd` |

## Causa del corte de cámara

Todo ocurre en `scenes/world/costa_apocalipsis_sala01.tscn`, bajo `World/CameraZones`. Cada `CameraZone` escribía sus límites directamente en `Camera2D` al entrar ALIA, y Godot los aplicaba en el mismo cuadro, sin suavizado.

- `SpawnZone` (x 0–280) limitaba la vista a x 0–360. Ese rango es más estrecho que la vista de 640 px, así que Godot centraba la cámara en x=180 y mostraba vacío a la izquierda del mapa.
- `WideZone` (x 300–1500) limitaba a x 0–1680 y `BossZoneCam` (x 1630–2050) a x 1480–2048.
- Entre zonas había huecos (x 280–300 y 1500–1630). Al entrar en ellos se restauraban de golpe los límites del mundo.
- Cada reentrada en `SpawnZone` o `BossZoneCam` repetía su encuadre con zoom. Además el zoom cambiaba con la velocidad.
- El fondo repetido de `Parallax2D` cambiaba de copia al cruzar el primer corte.

Se descartaron otras causas: la cámara activa era siempre `FollowCamera`, la Costa es una sola escena sin carga de habitaciones y no había reinicio de suavizado ni cambio de coordenadas.

### Valores medidos en V0.1.9, corriendo

| Sentido | ALIA x | Cámara x antes → después | Salto | Límites | Cámara x en V0.1.10 |
| --- | --- | --- | --- | --- | --- |
| Avance | 290.3 → 292.8 | 180.0 → 329.8 | +149.8 | 0–360 → 0–2048 | 321.8 → 322.5 |
| Retroceso | 282.2 → 279.7 | 329.9 → 180.0 | −149.9 | 0–2048 → 0–360 | 320.9 → 320.8 |
| Avance | 1508.4 → 1510.4 | 1353.1 → 1539.8 | +186.8 | 0–1680 → 0–2048 | 1533.6 → 1535.7 |
| Retroceso | 1501.6 → 1499.1 | 1477.9 → 1350.1 | −127.8 | 0–2048 → 0–1680 | 1523.5 → 1519.9 |
| Avance | 1628.7 → 1631.2 | 1652.7 → 1764.0 | +111.3 | 0–2048 → 1480–2048 | 1668.4 → 1670.8 |
| Retroceso | 1620.0 → 1617.5 | 1764.0 → 1610.0 | −154.0 | 1480–2048 → 0–2048 | 1661.4 → 1659.4 |

En el primer corte la capa de cielo pasaba de x=−2176.8 a 9.2 y la intermedia de −2123.6 a 5.4. Ahora se mueven 0.5 y 0.2 px en ese cuadro. El zoom anterior variaba entre 0.93 y 1.0; ahora es 1.0 en toda la exploración.

## Cámara continua

`scripts/camera/follow_camera.gd` mantiene separados el objetivo, la posición mostrada, la anticipación, la zona muerta, los límites y la sacudida.

- Una sola `Camera2D`. Su suavizado interno y sus límites están desactivados. Se actualiza en el paso de física, justo después de ALIA.
- Resorte críticamente amortiguado en subpasos de 1/240 s, con un máximo de 420 px/s y 1400 px/s².
- Anticipación de 32 px según dirección y velocidad, a 70 px/s como máximo. Espera 0.22 s antes de cambiar de lado.
- Zona muerta de 6 px en horizontal, 64 px hacia arriba y 28 px hacia abajo. En esta sala, de 360 px de alto, la vista vertical queda fija.
- La sacudida sigue solo en `offset`.
- Zoom de juego fijo en 1.0. El encuadre de jefe abre a 0.95, a 0.06 por segundo como máximo, mientras la arena está activa, y se cierra al terminar. `enter_framing()` y `exit_framing()` controlan cualquier encuadre.
- La cámara se recoloca de golpe solo al aparecer, reaparecer, cargar, usar F10, recuperarse fuera del mapa o ante un teletransporte de más de 320 px.
- "Reducir movimiento de cámara", en el menú de pausa, quita la anticipación y el zoom. Dura la sesión, igual que las demás opciones. "Reducir sacudida" se mantiene.
- F3 muestra posición, zoom, sector y encuadre.

### Sectores

`scripts/camera/camera_zone.gd` define sectores contiguos: `SpawnZone` hasta x=290, `WideZone` hasta x=1560 y `BossZoneCam` desde ahí. La cámara mezcla sus valores según la posición global en una franja de 240 px. El nombre del sector cambia con 24 px de histéresis y un encuadre de sector se reproduce una sola vez por visita. Los tres sectores usan los límites del mundo; el de la arena atrae suavemente el encuadre hacia x=1760. Si un sector futuro pide límites propios, solo mueven el objetivo y nunca dejan a ALIA fuera de cuadro.

## Resultado medido

`tools/camera_probe_v0110.tscn` recorre la sala y guarda un CSV por cuadro. Para estas medidas se retiraron los enemigos y se desactivaron la arena y la sacudida. Se cuenta como corte cualquier salto de más de 10 px en 1/60 s.

```bash
godot --headless --path . --fixed-fps 60 res://tools/camera_probe_v0110.tscn -- csv=/ruta/traza.csv cross=20 at=285
```

| Prueba | Cortes V0.1.9 | Paso máximo V0.1.9 | Cortes V0.1.10 | Paso máximo V0.1.10 |
| --- | --- | --- | --- | --- |
| Ida y vuelta corriendo | 6 | 186.8 px | 0 | 3.7 px |
| Ida y vuelta caminando | 6 | 185.5 px | 0 | 2.2 px |
| x≈285, 20 cruces por sentido y modo | 161 | 150.6 px | 0 | 3.8 px |
| x≈1505, 20 cruces por sentido y modo | 172 | 186.7 px | 0 | 5.4 px |
| x≈1625, 20 cruces por sentido y modo | 161 | 158.6 px | 0 | 4.1 px |

Cada prueba de cruces incluye caminar, correr, saltar y dash, seguidos de cambios de dirección y una parada en la frontera. En total son 480 cruces. Antes se dispararon 161 encuadres repetidos; ahora ninguno. La suite repite 20 cruces por sentido y modo en x=285 y 5 en los otros dos puntos, y comprueba que la trayectoria coincide a 30, 60 y 144 fps.

## Límites del mapa

- **Recuperación.** `_room_scene_path()` devolvía la ruta de la propia escena de ALIA, así que nunca se aplicaban los límites de la Costa. Ahora busca desde el nodo padre. Fuera de x −16…2064 o y −160…400, ALIA vuelve al último punto de reaparición, sin perder vida ni progreso, y la cámara la acompaña.
- **Puerta derecha.** La colisión de la puerta terminaba en y=280, 40 px sobre el suelo. `LowerSeal` cierra x 2010–2048, y 280–320. Una partida guardada más allá de ese cierre se carga en x=2000.

## Costa en cinco planos

`scripts/presentation/cinematic_coast_stage.gd` extiende `DepthStage`. Los laboratorios conservan el escenario anterior.

| Plano | Factor | Contenido |
| --- | --- | --- |
| Cielo y horizonte | 0.10 | Panorámica con luna, nubes y mar |
| Arquitectura distante | 0.32 | Torres, arcos y naufragio con bruma; niebla |
| Plano intermedio | 0.62 | Arco, vitral, torres, naufragio y escalera; niebla |
| Plano jugable | 1.0 | Suelo, plataformas, faroles y pilares; mar cercano a 0.8 |
| Primer plano | 1.12 y 1.25 | Rocas bajas; cadenas, estandartes y rocas delante |

- El desplazamiento de cada plano sale de un origen global fijo (320, 180) y se sincroniza con la vista antes de dibujar.
- La panorámica se usa una vez, a escala uniforme 0.43. Sus extremos se prolongan con tramos reflejados de sus propios bordes, en parte cubiertos por arquitectura.
- Las celdas de colisión siguen intactas y dejan de dibujarse. El borde superior de cada pieza coincide con su colisión. Los bloques sólidos pequeños usan un recorte de piedra ajustado a su tamaño.
- Recorrido: muelle de madera y naufragios, pasarela de piedra, ruinas góticas y arena bajo un gran arco con tinte rojizo gradual. Pilares y rocas marcan las transiciones. La escalera es decorativa.
- Las siluetas delanteras bajan al 22 % de opacidad sobre ALIA, enemigos y peligros del jefe. Las rocas bajas quedan bajo el nivel del suelo.
- Ambiente frío, faroles cálidos, niebla por profundidad, oleaje y relámpagos en el cielo. La lluvia es más tenue y sigue el centro real de la vista. Los enemigos conservan su iluminación mínima de V0.1.9.
- Filtrado lineal con mipmaps. En render de alta resolución se desactiva el ajuste a la rejilla de 640×360, que hacía vibrar el parallax.
- Texturas, recortes, shaders y materiales se comparten. Shaders en `assets/environment/coast/shaders/`.

### Recursos

`tools/build_v0110_coast_manifest.py` mide los límites reales de las doce piezas. El shader limpia el velo de alfa de los atlas. El paquete no declara autoría ni licencia; ver `ASSET_LICENSES.md`.

## Alcance de J y de la ejecución

V0.1.9 amplió la caja de J de 18×14 a 38×26 y el alcance de ejecución de 28 a 44 px. V0.1.10 no los cambia. Distancias medidas entre centros en la Costa nueva, con el enemigo inmóvil y pasos de 2 px. La suite cubre una parte de estos casos y mide J en pasos de 4 px, por lo que registra 48.

- J alcanza al soldado hasta 50 px, en ambos sentidos, en x=285, 700, 1250, 1560, 1850 y sobre una plataforma. Su espada llega a unos 50 px y empieza a atacar a 36.
- J alcanza al guardián hasta 52 px. Empieza a atacar a 52 y su ancla llega a unos 64.
- J no golpea a la espalda ni a través de la plataforma más baja, 48 px sobre el suelo, en ningún sentido.
- La ejecución funciona hasta 44 px en todos esos puntos, solo sobre enemigos aturdidos o con poca vida, y no atraviesa la plataforma más baja.

## Perfiles y rendimiento

| Perfil | Contenido |
| --- | --- |
| Bajo | Fondos, suelo, bruma y brillo de faroles. Sin niebla, luces de faroles, partículas, siluetas delanteras ni oleaje en la panorámica |
| Medio | Todo lo anterior más niebla, oleaje, partículas, siluetas delanteras y hasta 3 luces |
| Alto | Hasta 6 luces y viñeta |

Medido en la VM de desarrollo con `tools/benchmark_v017.tscn -- --isolated-save --seconds=8 --uncapped`. No hay GPU: Godot 4.8 usa GL Compatibility sobre llvmpipe (LLVM 20.1.2), un renderizador por software en 4 núcleos, con ventana de 1280×720. Otras instancias antiguas del juego ocupaban parte de un núcleo.

| Perfil | V0.1.9 FPS | V0.1.9 mediana | V0.1.10 FPS | V0.1.10 mediana | V0.1.10 p95 |
| --- | --- | --- | --- | --- | --- |
| Bajo | 104.4 | 9.4 ms | 51.2 | 19.4 ms | 22.0 ms |
| Medio | 41.6 | 23.5 ms | 14.4 | 69.5 ms | 74.3 ms |
| Alto | 41.3 | 23.7 ms | 13.7 | 72.4 ms | 79.4 ms |

El escenario nuevo cuesta entre dos y tres veces más por cuadro en este renderizador. Falta medirlo en el equipo del propietario, así que no se afirman 60 FPS.

## Límites conocidos

- Con doble salto desde la plataforma derecha ALIA todavía puede salir por encima de la puerta. Ahora vuelve al punto de reaparición.
- El paquete trae una sola panorámica y doce piezas, por lo que algunas se repiten. Los extremos reflejados del cielo muestran simetría si se miran de cerca.
- Las plataformas altas y estrechas se dibujan a menor escala para conservar la proporción.
- Los rótulos de encuentros y de ALIA siguen en el mundo.
