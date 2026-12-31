# Requisitos de recursos de animación de ALIA

Versión del documento: V0.1.9 (paquete V0.1.5.5). Destinatario: dirección artística.
Plan general: [organic-character-evolution.md](organic-character-evolution.md).

Todo lo que se ve hoy procede del atlas provisional de V0.1.4. V0.1.7 añade cuatro poses derivadas y máscaras de movimiento, ambas provisionales. La clasificación de cada característica y el arte por capas están en el apartado 8. El giro, la transferencia de espada y las capas independientes de V0.1.8 están en el apartado 9. Las reacciones al daño, las proporciones y los retratos de V0.1.9 están en el apartado 10.

## 1. Auditoría del arte integrado

| Campo | Valor actual |
| --- | --- |
| Atlas original | `assets/visual_recovery_v014/sprites/alia_atlas_provisional.png`, 1261 × 1247, PNG RGBA |
| Atlas en uso | `assets/visual_recovery_v014/derived/alia_atlas_clean.png`, 1261 × 1247, PNG RGBA |
| Metadatos | `data/presentation/v014_sprite_regions.json` |
| Resolución lógica del juego | 640 × 360 |
| Altura lógica en reposo | 64 px |
| Escala aplicada | 0.23188, uniforme |
| Filtro | Lineal con mipmaps desde V0.1.7 (antes nearest) |
| Dirección nativa | Derecha. La izquierda se obtiene con `flip_h` |
| Pivote | Punto de apoyo en el suelo, distinto en cada pose. Se refleja al voltear |
| Contenido | 16 poses aplanadas: cuerpo, cabello, alas, ropa y espada en una sola imagen |
| Color | Unos 171 000 colores distintos. Es ilustración reducida, sin rejilla de píxel ni paleta limitada |
| Colisión del cuerpo | 10 × 28 px, centro en (0, -14). Hurtbox 12 × 30. Independientes del arte |
| Respaldo | `assets/provisional/v012/sprites/alia_sheet_provisional.png`, 24 celdas de 16 × 32, solo si falta el atlas |

Limitaciones observadas: regiones y pivotes irregulares, escala fraccionaria que produce píxeles desiguales al moverse, ninguna capa separable y ciclos de solo cuatro fotogramas. La colisión es bastante menor que la silueta dibujada; el arte nuevo debe conservar los 64 px para no alterar esa relación.

### Poses disponibles

| Pose | Región en el atlas (x, y, w, h) | Tamaño lógico aprox. (px) | Pivote dentro de la región |
| --- | --- | --- | --- |
| `idle_0` | 72, 7, 166, 282 | 37 × 64 | (96.6, 278.0) |
| `idle_1` | 377, 8, 166, 280 | 37 × 64 | (96.1, 276.0) |
| `idle_2` | 678, 8, 180, 280 | 40 × 64 | (108.7, 276.0) |
| `idle_3` | 985, 9, 179, 279 | 40 × 63 | (106.0, 275.0) |
| `run_0` | 49, 323, 216, 263 | 49 × 60 | (118.8, 259.0) |
| `run_1` | 351, 322, 231, 264 | 52 × 60 | (129.2, 260.0) |
| `run_2` | 666, 322, 239, 255 | 54 × 58 | (132.8, 251.0) |
| `run_3` | 981, 320, 237, 266 | 54 × 60 | (131.1, 262.0) |
| `jump` | 49, 649, 197, 260 | 44 × 59 | (108.0, 256.0) |
| `double_jump` | 346, 606, 219, 236 | 49 × 53 | (133.6, 232.0) |
| `fall` | 652, 627, 213, 247 | 48 × 56 | (127.6, 243.0) |
| `land` | 980, 684, 212, 224 | 48 × 51 | (121.1, 220.0) |
| `attack_1` | 36, 931, 229, 290 | 52 × 66 | (102.3, 286.0) |
| `attack_2` | 323, 947, 307, 273 | 70 × 62 | (157.4, 269.0) |
| `attack_heavy` | 647, 950, 298, 269 | 68 × 61 | (120.2, 265.0) |
| `attack_3` | 980, 953, 233, 266 | 53 × 60 | (95.0, 262.0) |

### Uso actual de cada clip

"Fotogramas propios" significa que el clip tiene al menos una pose dedicada. Los clips de una sola pose siguen siendo imágenes fijas. "Procedural provisional" reutiliza poses de otro clip y, en locomoción, añade traslaciones de 1 a 4 píxeles enteros. "Solo preparado" es un hueco reservado que únicamente se ve en AnimationLab.

| Clip | Nombre | Estado | Poses usadas | fps |
| --- | --- | --- | --- | --- |
| `idle` | Reposo | Fotogramas propios | idle_0 fijo con respiración procedural; los cuatro dibujos si se apaga la física secundaria | 5.5 |
| `idle_alt` | Reposo alterno | Procedural provisional | idle_1, idle_2, idle_3, idle_0 | 5.5 |
| `start` | Inicio de movimiento | Procedural provisional | run_0 | 10.0 |
| `walk` | Caminar | Procedural provisional | run_0, run_1, run_2, run_3 | 7.0 |
| `run` | Correr | Fotogramas propios | run_0, run_1, run_2, run_3 | 11.0 |
| `brake` | Frenado | Procedural provisional | run_3 | 10.0 |
| `turn` | Cambio de dirección | Procedural provisional | land | 10.0 |
| `jump_anticipation` | Anticipación del salto | Procedural provisional | land | 12.0 |
| `jump_impulse` | Impulso | Procedural provisional | jump | 12.0 |
| `jump_rise` | Ascenso | Fotogramas propios | jump | 10.0 |
| `jump_apex` | Punto máximo | Procedural provisional | double_jump | 8.0 |
| `fall` | Descenso | Fotogramas propios | fall | 10.0 |
| `land` | Aterrizaje | Fotogramas propios | land | 12.0 |
| `land_recover` | Recuperación | Procedural provisional | idle_0 | 10.0 |
| `double_jump` | Doble salto | Fotogramas propios | double_jump | 10.0 |
| `dash` | Dash | Procedural provisional | run_1, run_2 | 14.0 |
| `glide` | Planeo | Procedural provisional | fall | 6.0 |
| `light_1` | Ligero 1 | Procedural provisional | run_1, attack_2_clean ×3, idle_0 | 11.0 en laboratorio; en juego sigue las fases del ataque |
| `light_2` | Ligero 2 | Procedural provisional | attack_diag_low, attack_diag_mid, attack_diag_high ×2, idle_0 | 11.0 en laboratorio; en juego sigue las fases del ataque |
| `light_3` | Ligero 3 | Procedural provisional | attack_1, attack_heavy_clean, attack_slam ×2, idle_0 | 9.0 en laboratorio; en juego sigue las fases del ataque |
| `heavy` | Pesado | Procedural provisional | land, attack_rise_low, attack_2_clean, attack_rise_top ×2, attack_lower_high, attack_lower_mid, attack_lower_low, idle_0 | 10.0 en laboratorio; en juego sigue las fases del ataque |
| `air` | Ataque aéreo | Procedural provisional | attack_2 | 12.0 |
| `down` | Ataque descendente | Procedural provisional | attack_heavy | 12.0 |
| `block` | Bloqueo | Procedural provisional | idle_0 | 8.0 |
| `parry` | Parry | Procedural provisional | idle_1 | 12.0 |
| `counter` | Contraataque | Procedural provisional | attack_3 | 12.0 |
| `hurt` | Daño | Procedural provisional | idle_3 | 10.0 |
| `death` | Muerte | Procedural provisional | land | 8.0 |
| `execute` | Ejecución | Procedural provisional | attack_heavy | 10.0 |
| `transform` | Transformación | Procedural provisional | idle_2 | 8.0 |
| `idle_variation_1` | Inactividad A: relajarse | Procedural provisional | idle_0 | 4.0 s |
| `idle_variation_2` | Inactividad B: cabello y entorno | Procedural provisional | idle_0 | 4.0 s |
| `idle_variation_3` | Inactividad C: estirar alas | Procedural provisional | idle_0 y plumas | 3.6 s |
| `wing_flap` | Aleteo | Solo preparado | idle_0 | 12.0 |
| `air_power` | Poder aéreo | Solo preparado | double_jump | 12.0 |

## 2. Especificación del arte nuevo

| Campo | Requisito |
| --- | --- |
| Técnica | Pixel art nativo. 1 píxel del archivo = 1 píxel lógico del juego |
| Escala en motor | 1.0 |
| Altura del personaje | 64 px de la planta del pie a la coronilla en reposo, sin contar alas elevadas |
| Ancho del torso | 12 a 16 px, centrado sobre la colisión de 10 px |
| Dirección | Mirando a la derecha. Diseñar con simetría suficiente para el volteo horizontal |
| Celda estándar | 128 × 128 px para locomoción |
| Celda amplia | 160 × 160 px para alas abiertas, dash y ataques |
| Celda máxima | 192 × 192 px para pesado, ejecución, transformación y poderes |
| Pivote | (ancho / 2, alto − 16), idéntico en todos los fotogramas y capas. En 128 × 128 es (64, 112) |
| Línea de suelo | El último píxel opaco del pie apoyado va en y = pivote − 1 |
| Poses aéreas | Mantener la cadera alineada con el eje x del pivote. No desplazar el cuerpo dentro de la celda: la trayectoria la da la física |
| Margen | 2 px transparentes como mínimo en cada borde de la celda |
| Formato | PNG RGBA de 8 bits por canal, sRGB, sin entrelazado |
| Alfa | Binario (0 o 255) en cuerpo, cabello, ropa y arma. Alas y efectos admiten hasta 3 niveles intermedios |
| Bordes | Sin antialiasing contra el fondo, sin halos ni píxeles sueltos |
| Hoja | Tira horizontal de una fila por clip y capa, sin separación entre celdas. Máximo 4096 px de ancho |
| Fuente editable | Archivo `.aseprite` con una capa por cada capa del apartado 4 y una etiqueta por clip |

## 3. Paleta

La paleta final sigue pendiente según `ART_BIBLE.md`. Identidad a preservar: cabello rubio platino, armadura oscura con detalles rojizos, alas de luz azul y espada celestial.

Referencia medida sobre el atlas actual, reducida a 16 tonos:

`#251C25` `#312B35` `#37323C` `#3C3E4B` `#595C6A` `#53434B` `#56343F` `#846566` `#A1817C` `#BBA7A1` `#EACBB7` `#F3EEE3` `#6288A4` `#8092A5` `#8CD5E7` `#C7E5E6`

Acentos medios medidos: rojizo `#78363F` y cian `#5FB5D5`.

Requisitos para la entrega:

- Máximo 32 colores para el personaje, más 8 reservados a alas y efectos.
- Rampas de 3 a 5 tonos por material: cabello, piel, armadura, tela roja, metal y luz.
- Entregar la paleta como `alia_palette.gpl` y `alia_palette.png` (1 px por color).
- Reservar índices fijos para tela y luz, de modo que Expiación y Condena puedan resolverse con intercambio de paleta.

## 4. Separación por capas

Orden de atrás hacia delante. Los anclajes son coordenadas lógicas respecto al pivote, mirando a la derecha.

| Capa | Contenido | Anclaje | Canal secundario | Recorrido máx. |
| --- | --- | --- | --- | --- |
| `vfx_back` | Efectos detrás del personaje | (0, -30) | — | — |
| `wings` | Ambas alas | (-2, -44) | `wings` | 3 px |
| `hair_back` | Melena posterior | (4, -52) | `hair` | 4 px |
| `cloth_back` | Faldones y cintas traseras | (2, -30) | `cloth` | 3.5 px |
| `body` | Torso, brazos, piernas y armadura | (0, 0) | — | — |
| `cloth_front` | Tela delantera | (4, -30) | `cloth` | 3.5 px |
| `head` | Cabeza y rostro | (6, -48) | `torso` | 1.5 px |
| `hair_front` | Flequillo y mechones delanteros | (6, -54) | `hair` | 4 px |
| `weapon` | Espada | (2, -32) | — | — |
| `vfx_front` | Tajos y destellos delanteros | (0, -30) | — | — |

Reglas de separación:

- Cada capa usa la misma celda, el mismo pivote y el mismo número de fotogramas que `body`.
- Pintar bajo cada unión un solape igual al recorrido máximo de la capa, para que no aparezcan huecos.
- Cabello: separar raíz fija y puntas móviles. Las puntas necesitan 3 variantes (reposo, arrastre atrás, elevación).
- Alas: raíz fija en la espalda. Entregar además una batida independiente de 6 fotogramas y 2 plumas sueltas de 6 × 6 px para el canal `feathers`.
- Vestimenta: faldones y cintas fuera del cuerpo, con 3 variantes de arrastre.
- Torso y pecho: la respiración se dibuja en los fotogramas de `body`, con 1 px de recorrido sobrio. El canal `breath` solo modula el ritmo.
- Arma: sin estela pintada. Si cruza por detrás del cuerpo, entregar `weapon_back` como capa adicional.
- Si una pose cambia mucho los anclajes, anotarlos por fotograma en `anchors.json`.

## 5. Fotogramas requeridos

Total solicitado en la tabla base: 222 fotogramas en 35 clips. El apartado 8 revisa las inactividades y añade clips. Las duraciones son orientativas y se ajustarán en AnimationLab.

| Clip | Fotogramas | fps | Bucle | Celda | Pivote | Intención |
| --- | --- | --- | --- | --- | --- | --- |
| `idle` | 8 | 8 | sí | 128 × 128 | (64, 112) | Ciclo de respiración tranquila, 1 px de recorrido en hombros |
| `idle_alt` | 8 | 8 | sí | 128 × 128 | (64, 112) | Variante del ciclo con cambio de peso |
| `start` | 2 | 16 | no | 128 × 128 | (64, 112) | Inclinación del torso y primer empuje |
| `walk` | 8 | 10 | sí | 128 × 128 | (64, 112) | Ciclo completo: contacto, apoyo, paso y elevación por pierna |
| `run` | 8 | 14 | sí | 128 × 128 | (64, 112) | Ciclo completo con fase de vuelo; zancada acorde a 148 px/s |
| `brake` | 3 | 15 | no | 128 × 128 | (64, 112) | Talón adelantado, torso atrás, asentamiento |
| `turn` | 3 | 20 | no | 128 × 128 | (64, 112) | Freno, giro de cadera y salida en la nueva dirección |
| `jump_anticipation` | 1 | 20 | no | 128 × 128 | (64, 112) | Flexión breve de rodillas; se muestra unos 50 ms |
| `jump_impulse` | 2 | 20 | no | 128 × 128 | (64, 112) | Extensión completa del cuerpo |
| `jump_rise` | 3 | 12 | sí | 128 × 128 | (64, 112) | Recogida progresiva de piernas |
| `jump_apex` | 2 | 10 | no | 128 × 128 | (64, 112) | Suspensión, cabello y tela flotando |
| `fall` | 3 | 12 | sí | 128 × 128 | (64, 112) | Piernas preparadas para el contacto |
| `land` | 2 | 20 | no | 128 × 128 | (64, 112) | Contacto y compresión máxima |
| `land_recover` | 2 | 16 | no | 128 × 128 | (64, 112) | Extensión hasta reposo; cancelable |
| `double_jump` | 5 | 16 | no | 160 × 160 | (80, 144) | Recogida, batida de alas y salida |
| `dash` | 4 | 18 | sí | 160 × 160 | (80, 144) | Entrada, estiramiento sostenido y salida |
| `glide` | 6 | 8 | sí | 160 × 160 | (80, 144) | Alas extendidas con ondulación suave |
| `light_1` | 6 | 16 | no | 160 × 160 | (80, 144) | Anticipación, golpe activo y recuperación |
| `light_2` | 6 | 16 | no | 160 × 160 | (80, 144) | Continuación enlazable desde light_1 |
| `light_3` | 8 | 16 | no | 160 × 160 | (80, 144) | Remate con mayor compromiso |
| `heavy` | 10 | 14 | no | 192 × 192 | (96, 176) | Carga legible y tajo ascendente |
| `air` | 6 | 16 | no | 160 × 160 | (80, 144) | Tajo en el aire |
| `down` | 6 | 16 | no | 160 × 160 | (80, 144) | Preparación, caída en bucle e impacto |
| `block` | 4 | 8 | sí | 128 × 128 | (64, 112) | Guardia sostenida |
| `parry` | 4 | 18 | no | 160 × 160 | (80, 144) | Desvío seco |
| `counter` | 7 | 16 | no | 160 × 160 | (80, 144) | Respuesta rápida tras parry |
| `hurt` | 3 | 14 | no | 128 × 128 | (64, 112) | Retroceso |
| `death` | 10 | 10 | no | 160 × 160 | (80, 144) | Caída y reposo final |
| `execute` | 12 | 12 | no | 192 × 192 | (96, 176) | Ejecución completa |
| `transform` | 12 | 12 | no | 192 × 192 | (96, 176) | Transición de forma |
| `idle_variation_1` | 12 | 10 | no | 160 × 160 | (80, 144) | A: relajar la postura y apoyar la espada (ver apartado 8) |
| `idle_variation_2` | 14 | 10 | no | 160 × 160 | (80, 144) | B: acomodar el cabello y observar el entorno (ver apartado 8) |
| `idle_variation_3` | 16 | 10 | no | 160 × 160 | (80, 144) | C: estirar las alas y soltar plumas (ver apartado 8) |
| `wing_flap` | 6 | 12 | sí | 160 × 160 | (80, 144) | Batida completa de alas |
| `air_power` | 10 | 14 | no | 192 × 192 | (96, 176) | Canalización y liberación en el aire |

Prioridad de producción:

1. Locomoción y salto: `idle`, `start`, `walk`, `run`, `brake`, `turn`, las siete fases del salto, `double_jump`, `dash`.
2. Capas separadas de reposo y carrera para activar el movimiento secundario.
3. Combate básico, `hurt` y `death`.
4. Inactividades, alas y resto.

En los ataques, marcar en los metadatos qué fotogramas son anticipación, activos y recuperación. La hitbox la define el código.

### Ataque pesado ascendente (`heavy`), añadido en V0.1.6.1

La animación actual es **provisional**. Encadena poses prestadas y un desplazamiento corporal de hasta 3 px. Desde V0.1.7 no usa poses con estela pintada. No existen fotogramas dibujados para el tajo ascendente.

| Fase | Duración | Pose usada hoy | Carencia |
| --- | --- | --- | --- |
| Anticipación | 0.18 s | `land` | Es una pose de aterrizaje; falta una carga propia con la espada baja y atrás |
| Arranque | 0–30 % de 0.24 s | `attack_rise_low` | Solo gira el brazo; el cuerpo es el de `attack_2` |
| Recorrido medio | 30–60 % de 0.24 s | `attack_2_clean` | Pose prestada de un tajo horizontal |
| Culminación | 60–100 % de 0.24 s | `attack_rise_top` | Hoja arriba y al frente; falta la extensión del torso |
| Sostén | 0–45 % de 0.28 s | `attack_rise_top` | Pose fija |
| Recuperación | 45–100 % de 0.28 s | `attack_lower_high`, `attack_lower_mid`, `attack_lower_low`, `idle_0` | Falta el paso del cuerpo desde la estocada a la guardia |

Reparto de los 10 fotogramas pedidos para `heavy`:

| Fotogramas | Fase | Contenido |
| --- | --- | --- |
| 1–3 | Anticipación | Flexión de rodillas, peso atrás, espada baja detrás de la cadera, alas recogidas |
| 4 | Activo, arranque | Empuje de la pierna trasera; punta de la espada cerca de (24, -11) |
| 5 | Activo, medio | Torso en giro; punta cerca de (35, -29) |
| 6 | Activo, alto | Brazo extendido; punta cerca de (32, -52) |
| 7 | Activo, culminación | Extensión completa y alas abiertas; punta cerca de (22, -63), arriba y delante de la cabeza |
| 8–10 | Recuperación | Sostén breve, descenso controlado de la espada y vuelta a la guardia |

Coordenadas en píxeles lógicos respecto al pivote, mirando a la derecha. Siguen el arco actual (centro (10, -36), radios 26 × 31, de 90° a -62.5°). Si el arte final cambia el arco, anotar la punta de la espada por fotograma en `clip.json` (`sword_tip`) para reajustar `AliaHeavySlashVfx`.

Requisitos específicos:

- Cuerpo y espada sin estela pintada.
- Entregar la estela definitiva en la capa `vfx_front` o `vfx_back`, con la misma celda y pivote: media luna fina de 4 a 9 px, azul celestial y cian, blanco solo en el filo cercano a la punta, y 2 o 3 fotogramas de disipación.
- La estela no cruza rostro, torso ni alas.
- Efecto de impacto aparte: 4 fotogramas en celda de 32 × 32, unos 0.14 s en total.
- La hitbox activa va de (18, -8) a (24, -40), con 26 px de ancho y de 22 a 30 px de alto.

### Combo ligero (`light_1`, `light_2`, `light_3`), añadido en V0.1.6.2

Los tres clips son **provisionales**. Combinan poses prestadas o derivadas y un desplazamiento corporal de 2 a 7 px. `attack_2_clean` y `attack_heavy_clean` son copias de `attack_2` y `attack_heavy` sin la estela pintada y con la hoja repuesta. Faltan todos los fotogramas intermedios del barrido y del regreso a la guardia.

| Clip | Hoy (anticipación → golpe → regreso) | Carencia principal |
| --- | --- | --- |
| `light_1` | `run_1` → `attack_2_clean` → `idle_0` | La anticipación es un paso de carrera; no hay barrido horizontal intermedio |
| `light_2` | `attack_diag_low` → `attack_diag_mid` → `attack_diag_high` → `idle_0` | Solo gira el brazo; el cuerpo es el de `attack_2` |
| `light_3` | `attack_1` → `attack_heavy_clean` → `attack_slam` → `idle_0` | Faltan la carga por encima de la cabeza y el paso intermedio de la caída |

Reparto de los fotogramas ya pedidos, en celda de 160 × 160 con pivote (80, 144):

| Clip | Anticipación | Activo | Recuperación | Movimiento |
| --- | --- | --- | --- | --- |
| `light_1` (0.06 / 0.14 / 0.24 s) | 1 | 2–3 | 4–6 | Giro de cadera y tajo horizontal a la altura del pecho. Punta de (2, -24) a (51, -32), pasando por (31, -22) |
| `light_2` (0.05 / 0.13 / 0.24 s) | 1 | 2–3 | 4–6 | Enlaza desde el fotograma 4 de `light_1`. Tajo diagonal ascendente de (14, -8) a (36, -51) |
| `light_3` (0.08 / 0.18 / 0.30 s) | 1–2 | 3–5 | 6–8 | Enlaza desde el fotograma 4 de `light_2`. Carga alta con salto corto y remate hasta el suelo de (-4, -73) a (40, -3) |

Recursos adicionales:

| Recurso | Fotogramas | Celda | Notas |
| --- | --- | --- | --- |
| `vfx_front` de `light_1` | 4 | 160 × 160 | Media luna horizontal aplanada, hasta 8 px |
| `vfx_front` de `light_2` | 4 | 160 × 160 | Media luna diagonal, hasta 8 px, que termina en la punta de la hoja |
| `vfx_front` de `light_3` | 6 | 160 × 160 | Arco amplio, hasta 12 px, con onda breve en el suelo |
| Impacto ligero | 3 | 24 × 24 | Unos 0.12 s |
| Impacto final | 4 | 32 × 32 | Unos 0.14 s |
| Capas `hair_back`, `hair_front`, `wings` y `cloth_*` | Los de cada clip | 160 × 160 | Arrastre de 1 a 2 fotogramas respecto al torso |

Mismas reglas que el ataque pesado: sin estela pintada en cuerpo ni espada, sin cubrir rostro, torso ni alas, y `sword_tip` y `active_frames` en `clip.json`. El último fotograma de cada clip debe coincidir con la guardia de `idle`.

## 6. Nombres y entrega

- Tiras: `assets/characters/alia/animations/<clip>/alia_<clip>_<capa>.png`
- Composición aplanada de control: `assets/characters/alia/animations/<clip>/alia_<clip>_flat.png`
- Metadatos: `assets/characters/alia/animations/<clip>/clip.json` con `frames`, `fps`, `loop`, `cell`, `pivot` y `active_frames`.
- Fuentes: `assets/characters/alia/source/`, fuera de la importación con `.gdignore`.

Estado de integración en V0.1.6: `AliaRig` solo carga automáticamente una imagen fija de prueba en `assets/characters/alia/layers/<capa>/idle.png`, centrada en el anclaje de la capa. La reproducción de tiras por capa se implementará cuando llegue el primer lote. No colocar arte de producción en esa ruta de prueba. V0.1.7 añade los nodos del apartado 8, con la misma limitación: `assets/characters/alia/layers/<Nodo>/idle.png` o `AliaRig.attach_visual()`.

## 7. Criterios de aceptación

- Altura y pivote constantes; sin temblor de los pies entre fotogramas.
- Ningún color fuera de la paleta entregada.
- La suma de capas coincide con la composición aplanada.
- Los bucles cierran sin salto visible.
- Silueta legible a 1× sobre el fondo oscuro de la Costa.
- Animación original, sin calcar ni reproducir fotogramas de otros juegos.
- Autoría y licencia registradas en `ASSET_LICENSES.md`.

## 8. V0.1.7: estado y arte por capas

Detalle técnico en [consolidation-v017-alia.md](consolidation-v017-alia.md).

### Clasificación de cada característica

| Característica | Clasificación | Qué hay hoy |
| --- | --- | --- |
| J con una pulsación: fases, hitbox, impacto y regreso | Implementada y probada | Lógica completa con teclado y mando, en ambos lados y en los tres estados de Juicio |
| Combo de dos y tres, buffer y ventana de continuación | Implementada y probada | Sin cambios de lógica respecto a V0.1.6.2 |
| Animación corporal y estelas de los tres golpes | Implementada provisionalmente | Poses prestadas y derivadas por código; estelas generadas por código |
| K: lógica, sincronía y ausencia del rectángulo blanco | Implementada y probada | Verificado en ambos lados y en los tres estados de Juicio |
| Animación corporal y estela de K | Implementada provisionalmente | Nueve pasos con poses prestadas y derivadas, sin estela pintada |
| Sistema de resortes (`SecondaryMotionController`) | Implementada y probada | 13 componentes con parámetros propios, paso fijo de 120 Hz y límites |
| Torso | Implementada provisionalmente | La parte superior del cuerpo se desplaza hasta 1.2 px desde la cadera; las piernas quedan fijas |
| Pecho independiente | Preparada técnicamente | Resorte propio de hasta 0.5 px, limitado por la armadura. Solo se suma al torso; no hay movimiento localizado |
| Cabello (raíz, medio y puntas) | Implementada provisionalmente | Desplazamiento continuo de la región de cabello, hasta 4.5 px |
| Alas: flexión, apertura parcial y reacción | Implementada provisionalmente | Giro de hasta 0.18 rad y extensión de hasta 12 % de la región de alas |
| Plumas de las alas | Implementada provisionalmente | Ondulación leve sobre la región de alas |
| Ganchos de aleteo, planeo y poder aéreo | Preparada técnicamente | `flap()`, `set_glide()`, `air_power()` y la señal `wing_event` |
| Faldones | Implementada provisionalmente | Una sola región de tela roja, hasta 3.5 px |
| Capa, cintas, correas y accesorios | Preparada técnicamente | Resortes independientes sin arte propio |
| Armadura rígida separada | Preparada técnicamente | Canal rígido sin oscilación. En el sprite actual la armadura superior acompaña al torso |
| Ritmo de respiración (normal, tras combatir, cansancio) | Implementada y probada | Automático según combate, esfuerzo y vida |
| Respiración visible | Implementada provisionalmente | Sube y baja el torso con hombros y cabeza, y mueve cabello y alas |
| Selector, temporizador e interrupciones de inactividad | Implementada y probada | 10–18 s, sin repetir seguidas, corte inmediato |
| Inactividad A: relajar la postura | Implementada provisionalmente | Baja hombros y cabeza y recoge las alas |
| Inactividad A: apoyar la espada | Pendiente de recursos artísticos | La espada va pintada en la mano |
| Inactividad B: sacudir el cabello y mirar atrás | Implementada provisionalmente | Latigazo de cabello y volteo visual del cuerpo |
| Inactividad B: acomodar el cabello con la mano | Pendiente de recursos artísticos | No hay pose de brazo levantado |
| Inactividad C: estirar las alas y soltar plumas | Implementada provisionalmente | Apertura parcial, dos batidas y siete plumas luminosas dibujadas por código |
| Render nítido y escalado fraccionario | Implementada y probada | Aprovecha la resolución que ya tenía el atlas |
| Arte definitivo de alta definición | Pendiente de recursos artísticos | No existe una fuente de mayor resolución en el repositorio |
| Arquitectura por capas | Preparada técnicamente | Ocho nodos visuales vacíos y tres controladores |
| Panel de AnimationLab y preferencia completo/reducido/apagado | Implementada y probada | La preferencia dura solo la sesión, igual que el resto de ajustes |
| Orientación de enemigos y jefe | Implementada y probada | Cubierta por las pruebas de V0.1.6 y por la corrección de patrulla y persecución |
| Modo de medición de rendimiento | Implementada y probada | Guardado en memoria y sin eventos de entrada |
| Voz japonesa, poderes aéreos completos y deterioro visual | Pendiente de recursos artísticos | Etapas siguientes |

### Recursos derivados provisionales

Generados con `tools/build_v017_alia_layers.py` en `assets/characters/alia/derived_v017/`. Los PNG originales se conservan intactos.

| Recurso | Dimensiones | Origen |
| --- | --- | --- |
| `poses/attack_2_clean.png`, `attack_heavy_clean.png` | 307 × 273, 298 × 269 | Copias sin estela con destellos suavizados en la pierna |
| `poses/attack_diag_low.png`, `attack_diag_mid.png`, `attack_diag_high.png` | 307 × 273 | `attack_2` sin estela, con brazo y espada girados |
| `poses/attack_rise_low.png`, `attack_rise_top.png`, `attack_lower_high.png`, `attack_lower_mid.png`, `attack_lower_low.png` | 307 × 273 | `attack_2` sin estela, con el brazo girado en el hombro y la espada en el puño |
| `poses/attack_slam.png` | 298 × 269 | `attack_heavy` sin estela, con la espada hacia el suelo |
| `masks/<pose>.png` (27) | Región de la pose + 32 px por lado | Máscaras de peso: R cabello, G alas, B faldones |
| `rig.json` | — | Anclajes de cabeza, raíz del ala y cadera por pose. `grip` guarda hombro, puño, guarda y punta de la espada en las poses de J y K |

### Resolución para alta definición

El apartado 2 describe pixel art nativo a 1×. Para conservar una definición parecida a la que muestra V0.1.7 en una pantalla de 1080p, se propone entregar a 3×. La decisión entre 1× y 3× corresponde a dirección artística y al propietario. En ambos casos ALIA mide 64 unidades lógicas y las colisiones no cambian.

| Campo | 1× | 3× (propuesta) |
| --- | --- | --- |
| Altura del personaje en el archivo | 64 px | 192 px |
| Escala en motor | 1.0 | 1/3 |
| Celda estándar / pivote | 128 × 128 / (64, 112) | 384 × 384 / (192, 336) |
| Celda amplia / pivote | 160 × 160 / (80, 144) | 480 × 480 / (240, 432) |
| Celda máxima / pivote | 192 × 192 / (96, 176) | 576 × 576 / (288, 528) |
| Hoja | Tira de una fila | Rejilla de hasta 4096 px por lado, con `columns` en `clip.json` |

### Capas por nodo

De atrás hacia delante. Anclajes y recorridos en unidades lógicas respecto al pivote, mirando a la derecha. Multiplicar por 3 si se entrega a 3×.

| Nodo | Archivo de capa | Contenido | Anclaje | Canal | Recorrido / giro máx. |
| --- | --- | --- | --- | --- | --- |
| `WingVisual` | `wings` | Ambas alas, con la raíz oculta tras la espalda | (-2, -44) | `wings` | 3 / 8° |
| `WingVisual` | `feathers` | Plumas largas exteriores | (-2, -44) | `feathers` | 5 / 17° |
| `HairVisual` | `hair_back` | Melena posterior | (4, -52) | `hair` | 4 / 13° |
| `ClothingVisual` | `cape` | Capa, si el diseño final la incluye | (2, -44) | `cape` | 4 / 11° |
| `ClothingVisual` | `cloth_back` | Faldones traseros | (2, -30) | `cloth` | 3.5 / 11° |
| `BodyVisual` | `body` | Piernas y base del cuerpo | (0, 0) | — | 0 |
| `TorsoVisual` | `torso` | Tronco y brazos | (6, -38) | `torso` | 1.2 / 3° |
| `TorsoVisual` | `chest` | Zona del pecho, solo si el diseño la separa | (6, -40) | `chest` | 0.5 / 1° |
| `ClothingVisual` | `cloth_front` | Faldones delanteros | (4, -30) | `cloth` | 3.5 / 11° |
| `ClothingVisual` | `ribbons`, `straps`, `accessories` | Cintas, correas y colgantes | (4, -30) | el mismo nombre | 5 / 20°, 1.5 / 9°, 1.5 / 11° |
| `ArmorVisual` | `armor` | Peto, hombreras y piezas metálicas | (6, -36) | `armor` | Rígida, acompaña al torso |
| `HeadVisual` | `head` | Cabeza y rostro | (6, -50) | `torso` | 1.2 |
| `HairVisual` | `hair_front` | Flequillo y mechones | (6, -54) | `hair` | 4 / 13° |
| `WeaponVisual` | `weapon` | Espada sin estela | (2, -32) | — | 0 |

- Cada nodo admite hoy una imagen. Las subcapas de un mismo nodo se conectarán como hijos cuando llegue el primer lote.
- Para cabello segmentado, entregar `hair_back` en tres tramos (`hair`, `hair_mid`, `hair_tip`) con 2 unidades de solape.
- El movimiento del pecho será sobrio y quedará contenido por la armadura.
- `CombatEffects` recibe las estelas definitivas de `vfx_front` y `vfx_back`.

### Animaciones nuevas o revisadas

Mismas celdas y pivotes del apartado 5. Sustituyen las filas equivalentes.

| Clip | Fotogramas | fps | Bucle | Celda 1× | Contenido |
| --- | --- | --- | --- | --- | --- |
| `idle` | 8 | 8 | sí | 128 × 128 | Respiración normal. El motor ajusta el ritmo |
| `idle_combat` | 8 | 12 | sí | 128 × 128 | Respiración rápida tras combatir, guardia tensa |
| `idle_tired` | 10 | 10 | sí | 128 × 128 | Respiración profunda, hombros caídos |
| `idle_variation_1` | 24 | 8 | no | 160 × 160 | A: relaja la postura, clava o apoya la espada, descansa y la recupera |
| `idle_variation_2` | 24 | 8 | no | 160 × 160 | B: aparta el cabello con la mano libre, mira atrás y vuelve al frente |
| `idle_variation_3` | 22 | 8 | no | 192 × 192 | C: recoge, estira las alas, bate dos veces y las pliega. Marcar `feather_frame` |
| `wing_open` / `wing_close` | 4 cada uno | 14 | no | 192 × 192 | Solo capa `wings` |
| `wing_flap` | 6 | 12 | sí | 160 × 160 | Batida completa, capa `wings` |
| `feather_particle` | 4 | 8 | sí | 8 × 8 | Pluma luminosa suelta, pivote (4, 4) |

Las tres inactividades empiezan y terminan en el primer fotograma de `idle` y deben poder cortarse en cualquier fotograma.

## 9. V0.1.8: giro, transferencia de espada y capas independientes

Detalle técnico en [turn-physics-v018-alia.md](turn-physics-v018-alia.md). Este apartado prevalece sobre los anteriores cuando difieren.

### Auditoría de separación

| Parte | ¿Separable del atlas actual? | Motivo |
| --- | --- | --- |
| Cuerpo | No | Brazos, cabello, faldones y espada lo cubren en todas las poses |
| Pecho | Solo como región | Se puede desplazar localmente; no existe el dibujo que hay detrás |
| Brazo armado | Parcial | Visible, pero cruza el torso o el cabello. Ya se giró en las derivadas de ataque de V0.1.7 |
| Brazo libre | No | Oculto en reposo, salto, caída y aterrizaje; en carrera solo asoma el antebrazo |
| Cabello | Solo como región | Los mechones se mezclan con alas y espalda |
| Espada | No con calidad | En reposo cruza las dos piernas; en carrera la empuñadura se funde con cabello y faldones. Quitarla obliga a repintar lo tapado |
| Vestimenta | Solo como región | Faldones fundidos con las piernas |
| Alas | Solo como región | La raíz queda bajo el cabello |

Vistas frontales evaluadas:

- Las 16 poses del atlas son laterales. `idle_0` a `idle_3` tienen un leve tres cuartos, insuficiente para un giro.
- `assets/references/alia/` (y su copia en `assets/visual_recovery_v014/references/alia/`) contiene figuras frontales con fondo y paneles, alas grises opacas distintas de las alas de luz del sprite y sin espada. Su `README.md` excluye el uso en gameplay. Sirven como referencia de diseño.
- Las hojas `assets/provisional/v011` y `v012` son de 16 × 32 y de otro estilo.

No se generó arte con IA ni se inventaron vistas deformando el sprite.

### Clasificación

| Comportamiento | Clasificación | Qué hay en V0.1.8 |
| --- | --- | --- |
| Respuesta inmediata al girar | Implementado | La dirección lógica y el movimiento cambian en el mismo cuadro |
| Máquina de estados del giro | Implementado | `lead`, `transfer`, `release`, `settle`, `gesture`; 0.32 s en reposo y 0.2 s en carrera |
| Coordinación lógica de cabeza, hombros, brazos, cintura y piernas | Implementado | Cada parte tiene su ángulo y su retraso; la cabeza guía y las piernas cierran |
| Asentamiento visible del giro | Provisional | El sprite sigue volteándose al instante. Después cabeza y hombros se asientan hasta 1.2 px y las alas se recogen un momento |
| Vista frontal y de tres cuartos | Pendiente de recursos gráficos | La lógica elige la vista. `AliaRig.attach_turn_view()` la mostrará cuando existan ambas |
| Transferencia lógica de la espada | Implementado | Dos anclajes independientes y una sola espada, que cambia de mano en el punto de encuentro |
| Transferencia visible de la espada | Pendiente de recursos gráficos | Solo se ve como depuración en AnimationLab (F2) |
| Gesto lógico de la mano libre | Implementado | Tras un giro en calma, con 6 s de espera; mueve el anclaje libre y el resorte del flequillo |
| Gesto visible de apartar el cabello | Pendiente de recursos gráficos | No hay pose con la mano en el cabello |
| Interrupciones del giro | Implementado | Ataque, salto, daño, dash y nuevo giro |
| Resorte del pecho y sus controles | Implementado | Masa, elasticidad, inercia, amortiguación y límite propios |
| Movimiento visible del pecho | Provisional | Región elíptica por pose sobre el sprite fusionado, hasta 1.2 px (tope 1.6 px) |
| Capa de pecho realmente separada | Pendiente de recursos gráficos | `ChestVisual` espera arte propio |
| Cabello por segmentos e inercia al girar | Provisional | Tres tramos sobre la región enmascarada; las puntas retienen la inercia hasta 0.32 s |
| Flequillo independiente | Pendiente de recursos gráficos | Resorte `hair_front` y nodo `HairFrontVisual` sin región visible |
| Cadencia y pisadas según la velocidad real | Implementado | Ciclo de 54 px con dos pisadas, señal `footstep` |
| Ausencia de deslizamiento de pies | Provisional | La cadencia coincide con la distancia, pero el ciclo tiene solo cuatro dibujos |
| Balanceo de hombros y cabeza al andar | Provisional | Desplazamiento de hasta 0.5 px ligado al paso |
| Balanceo de brazos y flexión de piernas | Pendiente de recursos gráficos | Solo los que traen los cuatro dibujos de carrera |
| Alas, plumas y faldones | Provisional | Se conservan de V0.1.7 y reaccionan al giro y a las pisadas |
| Capa, cintas y accesorios | Pendiente de recursos gráficos | Resortes activos sin arte propio |
| Armadura rígida | Provisional | Canal rígido sin oscilación; fuera de la región del pecho el tronco no se deforma |
| Arquitectura por nodos | Implementado | 14 nodos visuales, incluidos los dos anclajes de mano, sin colisiones |
| Nitidez | Implementado | Realce suave del detalle interior sobre el filtrado de V0.1.7 |

### Vistas requeridas

Medidas en unidades lógicas. Entregar a 3× (multiplicar por 3) salvo que dirección artística decida 1×. Altura 64 en las tres vistas, misma línea de ojos (y = −53), hombros (y = −47), cintura (y = −36) y rodillas (y = −16).

| Vista | Ángulo | Ancho de hombros | Ancho de cadera | Ojos visibles | Uso |
| --- | --- | --- | --- | --- | --- |
| Lateral | 90° | 8–10 | 8–10 | 1 | Locomoción y combate |
| Tres cuartos | 45° | 12–14 | 11–12 | 2, el lejano más estrecho | Entrada y salida del giro |
| Frontal | 0° | 15–17 | 13–14 | 2 | Centro del giro |

Hoja de modelo `alia_turnaround.png` con las tres vistas alineadas, a 3× y a 1×, más una versión con la espada en cada mano. Rostro: cada ojo con al menos 2 × 2 píxeles a 3× y contraste claro con la piel. Silueta legible a 1×.

### Capas por nodo

De atrás hacia delante. Anclajes en vista lateral mirando a la derecha, respecto al pivote.

| Nodo | Archivo | Contenido | Anclaje | Recorrido / giro máx. | Solape |
| --- | --- | --- | --- | --- | --- |
| `WingsVisual` | `wing_far`, `wing_near` | Cada ala por separado, raíz completa | (−2, −44) | 3 / 10° | 3 |
| `WingsVisual` | `feathers` | Plumas exteriores largas | (−2, −44) | 5 / 17° | 2 |
| `HairBackVisual` | `hair_root`, `hair_mid`, `hair_tip` | Melena en tres tramos encadenados | (4, −52), (−4, −46), (−12, −40) | 4, 4.5, 5 / 13°, 14°, 17° | 2 |
| `ClothingVisual` | `cape` | Capa, si el diseño la incluye | (2, −44) | 4 / 11° | 3 |
| `ClothingVisual` | `cloth_back` | Faldones traseros | (2, −30) | 3.5 / 11° | 3 |
| `LeftArmVisual` | `arm_far_upper`, `arm_far_fore`, `hand_far` | Brazo lejano completo en tres piezas | (8, −45) | Según clip | 2 |
| `BodyVisual` | `body` | Pelvis y piernas, sin brazos, cabello ni espada | (0, 0) | 0 | — |
| `TorsoVisual` | `torso` | Tronco completo bajo el pecho y los brazos | (6, −38) | 1.2 / 3° | 2 |
| `ChestVisual` | `chest` | Peto del pecho como una pieza, unos 7 × 7 | (10, −43) | 1.2, tope 1.6 / 2° | 2 |
| `ArmorVisual` | `armor` | Hombreras, cinturón y placas rígidas | (6, −36) | Rígida | 1 |
| `ClothingVisual` | `cloth_front`, `ribbons`, `accessories` | Faldón delantero, cintas y colgantes | (4, −30) | 3.5 / 11°, 5 / 20°, 1.5 / 11° | 2 |
| `HeadVisual` | `head` | Cabeza y rostro sin flequillo | (6, −50) | 1.2 | 2 |
| `HairFrontVisual` | `hair_front` | Flequillo y mechones junto al rostro | (6, −54) | 1.5 / 9° | 1 |
| `RightArmVisual` | `arm_near_upper`, `arm_near_fore`, `hand_near` | Brazo cercano en tres piezas | (4, −44) | Según clip | 2 |
| `WeaponVisual` | `weapon` | Espada sola, horizontal, punta hacia +x | Empuñadura en el origen | Rígida | — |

- Manos: tres variantes por mano (`grip`, `open`, `brush`). La mano que empuña lleva una subcapa `fingers` por delante de la empuñadura.
- Espada: 26–30 de largo, sin estela. El origen del archivo es el centro de la empuñadura.
- Pecho: pieza de armadura sobria que se traslada entera. No dibujar deformación ni rebote en los fotogramas; el movimiento lo aporta el motor.
- Cada fotograma anota en `anchors.json`: `right_hand`, `left_hand`, `blade_angle`, `weapon_hand`, `chest`, `head`, `hair_root`, `wing_root` y `weapon_behind` (si la hoja pasa detrás del cuerpo).
- Carga actual: `assets/characters/alia/layers/<Nodo>/idle.png` y `assets/characters/alia/layers/turn/three_quarter.png` y `front.png` (celda 128 × 128, pivote (64, 112)). La reproducción de tiras por capa se conectará con el primer lote.

### Clips de giro y locomoción

| Clip | Fotogramas | fps | Bucle | Celda 1× | Contenido y marcas |
| --- | --- | --- | --- | --- | --- |
| `turn_stand` | 6 | 20 | no | 128 × 128 | 0 lateral, 1 tres cuartos, 2–3 frente, 4 tres cuartos opuesto, 5 lateral opuesto. `swap_frame` = 2 |
| `turn_run` | 4 | 20 | no | 128 × 128 | Freno en tres cuartos, frente con cambio de mano, tres cuartos y salida al primer contacto de `run`. `swap_frame` = 1 |
| `turn_walk` | 5 | 18 | no | 128 × 128 | Igual, enlazando con `walk`. `swap_frame` = 2 |
| `hair_gesture` | 10 | 14 | no | 128 × 128 | Solo brazo libre, cabeza y `hair_front`. `touch_frame` = 3, `release_frame` = 7 |
| `hair_gesture_walk` | 10 | 14 | no | 128 × 128 | El mismo gesto sobre el ciclo de `walk` |
| `walk` | 8 | 10 | sí | 128 × 128 | Contactos en 0 y 4. Ciclo de 54 unidades; el pie apoyado retrocede 6.75 por fotograma |
| `run` | 8 | 22 | sí | 128 × 128 | Contactos en 0 y 4, vuelo en 3 y 7. Ciclo de 54 unidades a 148 por segundo. Si se prefiere un ciclo de dos pasos más largo, declarar `stride` en `clip.json` |

- Los clips de giro se dibujan de derecha a izquierda con la espada pasando de la mano derecha a la izquierda. El sentido contrario se obtiene reflejando, salvo que el diseño sea asimétrico; en ese caso entregar `turn_*_rl` y `turn_*_lr`.
- En `swap_frame` ambas manos tocan la empuñadura. Una sola espada visible en todos los fotogramas.
- Todos estos clips deben poder cortarse en cualquier fotograma hacia `light_1`, `heavy`, `jump_impulse` o `hurt`.
- Prioridad: hoja de modelo, `turn_stand`, `turn_run`, capas de `idle` y `run`, `hair_gesture`, `walk`.

## 10. V0.1.9: reacciones al daño, proporciones y retratos

V0.1.9 corresponde al paquete V0.1.5.5 (`assets/combat_expressive_v0155/`).

### Comparación con la referencia original

Se compararon `assets/visual_recovery_v014/references/alia/ALIA.png` y las poses `idle_0`, `run_0` y `jump` del atlas en uso.

| Rasgo | Referencia | Sprite en uso |
| --- | --- | --- |
| Cabello | Rubio platino, largo, flequillo | Coincide |
| Armadura | Oscura, estilizada, con detalles rojos y mangas blancas | Coincide; a 64 px se pierde el ornamento fino |
| Alas | Azules y oscuras | Más claras y uniformes |
| Espada | Hoja celestial azul | Coincide |
| Torso y pecho | Proporciones adultas voluptuosas, vista frontal | Conservadas en tres cuartos; el volumen varía algo entre reposo, carrera y salto |

Estado: **pendiente de arte**. No existen dibujos por capas del torso, la armadura ni el pecho. Se conserva el sprite funcional, su escala, sus colisiones y la física secundaria de V0.1.7–V0.1.8. No se agranda el sprite ni se deforma el torso.

Para corregir la coherencia entre vistas hace falta una hoja de modelo (frente, tres cuartos, perfil) con las mismas medidas de cabeza, torso y cadera, y las capas `torso`, `chest` y `armor` pedidas en el apartado 9, redibujadas en cada fotograma de `idle`, `walk`, `run` y salto.

### Reacciones al daño

Hoy la lógica es funcional y las poses son provisionales: se inclina y desplaza una pose existente. Se piden estos clips, dibujados mirando a la derecha y con el golpe llegando desde delante.

| Clip | Fase lógica | Fotogramas | Duración | Celda | Pivote | Poses |
| --- | --- | --- | --- | --- | --- | --- |
| `hurt` | `light` | 3 | 0.22 s | 128 × 128 | (64, 112) | Impacto con cabeza atrás, torso cedido, recuperación. Pies en el suelo |
| `block_hit` | `block` | 2 | 0.12 s | 128 × 128 | (64, 112) | Guardia comprimida y vuelta a `block` |
| `knockback` | `impact`, `air` | 4 | 0.08 s + unos 0.2 s | 160 × 160 | (80, 144) | 0 impacto seco; 1–3 espalda arqueada, piernas adelantadas, alas plegándose. Cadera sobre el eje del pivote |
| `knockdown_fall` | `fall` | 3 | unos 0.25 s, último en espera | 160 × 160 | (80, 144) | Cuerpo casi horizontal, cabello y tela hacia arriba |
| `knockdown` | `down` | 4 | 0.4 s | 160 × 160 | (80, 144) | 0 contacto de la espalda con el suelo, 1 rebote, 2–3 tendida. Espalda en y = 143 |
| `getup` | `getup` | 6 | 0.35 s | 160 × 160 | (80, 144) | Apoyo de mano, rodilla en tierra, impulso y guardia. El último enlaza con `idle` |
| `death` | muerte | 10 | 1.0 s | 160 × 160 | (80, 144) | Puede partir de `knockdown` |

El desplazamiento horizontal lo da la física. La secuencia pesada completa dura alrededor de 1.3 s en suelo llano.

### Retratos del HUD

El HUD usa cinco recortes de 120 × 120 px de la referencia original (`neutral`, `surprised`, `hurt_angry`, `attack_rage`, `victory_smile`), mostrados a 48 px lógicos. Estado provisional. Para la versión final: cinco retratos de 256 × 256 con el mismo encuadre, fondo transparente y sin marco ni texto, más uno de estado crítico y otro de derrota. Hoy la derrota reutiliza `hurt_angry` y el estado crítico se indica con un marco rojo y un enojo más largo. La risa audible queda para la fase de voz japonesa.
