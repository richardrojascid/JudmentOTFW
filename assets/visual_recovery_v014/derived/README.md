# Copias derivadas V0.1.4

Los PNG de `sprites/` son los originales del paquete y no se modifican.

`alia_atlas_clean.png` y `enemies_atlas_clean.png` son copias derivadas para gameplay:

1. Se anula el alfa de fondo (`alia < 72`, `enemigos < 40`).
2. Se conserva el núcleo de cada figura y un borde dilatado de 2 px.
3. El alfa casi opaco se lleva a 255.
4. El RGB no se redibuja ni se rediseña.

Herramienta: `tools/clean_v014_visual_recovery.py`.
Regiones: `data/presentation/v014_sprite_regions.json`.

Siguen siendo propuestas generadas provisionales, no animación final.
