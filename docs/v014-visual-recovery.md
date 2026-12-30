# Recuperación visual V0.1.4

**Estado:** implementada en `develop`. Pendiente de confirmación del propietario. **No se declara aprobada.**

V0.1.4 es solo recuperación visual. No añade mecánicas nuevas ni la Bestia del Mar Escarlata.

## Paquete

Origen: `JudgmentOfTheFallenWings_Visual_Assets_V0.1.4.zip`.

Copiado sin sobrescribir assets anteriores:

- `assets/visual_recovery_v014/PROMPT_CURSOR.md`
- `assets/visual_recovery_v014/sprite_manifest.json`
- `assets/visual_recovery_v014/sprites/alia_atlas_provisional.png` (1261×1247 RGBA)
- `assets/visual_recovery_v014/sprites/enemies_atlas_provisional.png` (1254×1254 RGBA)
- Referencias de ALIA en `assets/visual_recovery_v014/references/alia/` y copia de preservación en `assets/references/alia/`

Los PNG de `sprites/` son los originales del paquete y no se modifican.

## Referencias

Suministradas por el propietario. Tienen fondo y paneles. **No se usan como sprites de gameplay.**

| Archivo | Estado |
| --- | --- |
| `ALIA.png` | presente |
| `ALIA - mixboard-image.png` | presente |
| `ALIA - mixboard-image (3).png` | presente |
| `ALIA - mixboard-image (4).png` | presente |
| `hermana de ALIA.png` | **ausente del zip** |
| `Hermana de ALIA foto .png` | **ausente del zip** |

Identidad observada en el atlas y en las referencias: cabello rubio platino, armadura oscura con detalles rojizos, alas de luz azul y espada celestial. No se rediseñó.

## Alfa sucio y limpieza

El atlas original de ALIA no tiene recorte limpio: 159884 píxeles con alfa 0 y solo 27 con alfa 255. Casi todo el lienzo tiene alfa parcial.

Se inspeccionó pose por pose con componentes conexos. No se cortó en cuadrícula ciega.

Como el halo impedía leer la figura, se generaron copias derivadas:

- `assets/visual_recovery_v014/derived/alia_atlas_clean.png`
- `assets/visual_recovery_v014/derived/enemies_atlas_clean.png`

Limpieza (`tools/clean_v014_visual_recovery.py`):

1. ALIA: alfa < 72 pasa a 0. Enemigos: alfa < 40 pasa a 0.
2. Se conserva el núcleo (ALIA ≥ 150, enemigos ≥ 120) dilatado 2 px.
3. Alfa ≥ 220 pasa a 255.
4. El RGB no se redibuja.

Los originales permanecen intactos.

## Poses de ALIA usadas

Escala de idle: 0.23188 para ~64 px de alto en 640×360. Filtro nearest. Pies anclados al origen. Colisión de ALIA sigue en 10×28.

| Pose | Región `[x, y, w, h]` | Uso |
| --- | --- | --- |
| `idle_0` | 72, 7, 166, 282 | idle |
| `idle_1` | 377, 8, 166, 280 | idle |
| `idle_2` | 678, 8, 180, 280 | idle / transform |
| `idle_3` | 985, 9, 179, 279 | idle / hurt provisional |
| `run_0` | 49, 323, 216, 263 | carrera / caminar |
| `run_1` | 351, 322, 231, 264 | carrera / dash provisional |
| `run_2` | 666, 322, 239, 255 | carrera / dash provisional |
| `run_3` | 981, 320, 237, 266 | carrera |
| `jump` | 49, 649, 197, 260 | salto |
| `double_jump` | 346, 606, 219, 236 | doble salto |
| `fall` | 652, 627, 213, 247 | caída / planeo |
| `land` | 980, 684, 212, 224 | aterrizaje / muerte provisional |
| `attack_1` | 36, 931, 229, 290 | ataque ligero 1 |
| `attack_2` | 323, 947, 307, 273 | ataque ligero 2 / aéreo |
| `attack_heavy` | 647, 950, 298, 269 | pesado / descendente / ejecución |
| `attack_3` | 980, 953, 233, 266 | ataque ligero 3 / counter |

Las 16 poses candidatas resultaron legibles tras la limpieza y se usan. El ciclo idle/carrera es provisional: no es animación final aprobada.

Estados sin pose propia (`hurt`, `death`, `block`, `parry`, `dash`, `glide`) reutilizan una pose válida. No se inventaron frames.

## Regiones descartadas

Motas desconectadas del atlas de ALIA, no usadas:

- área 14 en 429,146–433,150
- área 1 en 131,147
- área 7 en 130,255–132,257
- área 10 en 1044,458–1047,460
- área 12 en 1028,766–1030,771
- área 10 en 325,1156–326,1161

Las referencias con fondo no se recortaron para gameplay.

## Enemigos

Una pose individual por criatura. No hay hoja animada. El movimiento en juego es volteo, balanceo y tinte de estado, no animación cuadro a cuadro.

| Enemigo | Atlas | Región | Alto objetivo |
| --- | --- | --- | --- |
| Soldado condenado | arriba izquierda | 54, 56, 487, 491 | 50 px |
| Devorador alado | arriba derecha | 684, 12, 558, 543 | 46 px |
| Guardián de las ruinas | abajo izquierda | 33, 596, 591, 625 | 62 px |
| Alma errante | abajo derecha | 781, 591, 399, 636 | 52 px |

Colisiones, daño, velocidad, cámara e IA no se modificaron para acomodar el sprite.

## Sigue pendiente / marcador

Estos actores no reciben el atlas V0.1.4 y conservan su marcador provisional:

- El Heraldo del Abismo
- Maniquí de entrenamiento
- Retratos de bestiario V0.1.3
- Proyectil `magic_bolt`
- Recogibles de alma y reliquia

## Licencia

Referencias: suministradas por el propietario. El README del paquete pide confirmar derechos de uso comercial antes de publicar.

Atlas de ALIA y enemigos: propuestas generadas provisionales, no arte final. No se copió arte de otros juegos.
