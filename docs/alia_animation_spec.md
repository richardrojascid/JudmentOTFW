# Especificación de animación de ALIA — V0.1.2

> Especificación histórica. La vigente es [ALIA_ANIMATION_ASSET_REQUIREMENTS.md](ALIA_ANIMATION_ASSET_REQUIREMENTS.md).

Recursos actuales: **provisionales**. No son arte final.

## Hoja

| Campo | Valor |
| --- | --- |
| Archivo | `assets/provisional/v012/sprites/alia_sheet_provisional.png` |
| Tamaño de frame | 16 × 32 px |
| Columnas | 24 (una fila) |
| Tamaño de hoja | 384 × 32 px |
| Filtro | nearest |
| Pivote de arte | (8, 32) — centro inferior, pies |
| Nodo Sprite2D | `centered = true`, posición `(0, -16)` respecto al cuerpo |
| Manifiesto | `data/player/alia_animation_manifest.json` |

Sustituir la hoja no debe cambiar hitboxes ni el controlador. Mantener el mismo orden de frames o actualizar `AliaPresentation.FRAME_INDEX`.

## Frames

| Índice | Nombre | Uso |
| --- | --- | --- |
| 0 | idle | Reposo |
| 1 | idle_alt | Reposo alternativo tras ~2.4 s |
| 2 | walk | Caminar |
| 3 | run | Correr |
| 4 | jump | Salto |
| 5 | double_jump | Doble salto |
| 6 | fall | Caída |
| 7 | land | Aterrizaje |
| 8 | dash | Dash terrestre o aéreo |
| 9 | glide | Planeo |
| 10 | light_1 | Ataque ligero 1 |
| 11 | light_2 | Ataque ligero 2 |
| 12 | light_3 | Ataque ligero 3 |
| 13 | heavy | Ataque pesado |
| 14 | air | Ataque aéreo |
| 15 | down | Ataque descendente |
| 16 | block | Bloqueo |
| 17 | parry | Parry |
| 18 | counter | Contraataque |
| 19 | hurt | Daño |
| 20 | death | Muerte |
| 21 | execute | Ejecución |
| 22 | transform | Transformación |
| 23 | wings | Capa de alas |

Nombres de archivo previstos al sustituir: `alia_<nombre>.png` o una hoja con el mismo orden.

## Anclajes de movimiento secundario

La hoja provisional no separa cabello, vestimenta y alas en capas propias. Los anclajes ya existen en `AliaPresentation`:

- `HairAnchor` en `(0, -28)`
- `ClothAnchor` en `(0, -12)`
- `WingAnchor` en `(0, -18)`
- `WingSprite` reutiliza el frame `wings`

Cuando exista arte definitivo, colgar sprites hijos de esos anclajes.

## Tintes de forma

- Neutral: sin capa
- Expiación: `alia_expiacion_tint_provisional.png`
- Condena: `alia_condena_tint_provisional.png`

## V0.1.7

La especificación vigente y la clasificación de cada característica están en [ALIA_ANIMATION_ASSET_REQUIREMENTS.md](ALIA_ANIMATION_ASSET_REQUIREMENTS.md).
