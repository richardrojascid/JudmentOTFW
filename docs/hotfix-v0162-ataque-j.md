# Hotfix V0.1.6.2 — Ataque ligero (J)

Estado: implementado, pendiente de que el propietario lo juegue. No se declara aprobado.

## Diagnóstico sobre `e6727e6`

Reproducido en la Costa con eventos `InputEventKey` reales a 60 fps.

- Una sola pulsación, incluso soltada en el mismo cuadro, ejecutaba el estado completo: `WINDUP`, `ACTIVE` con hitbox, `RECOVERY` y `attack_finished` a los 20 cuadros (0.33 s). Ningún código escucha la liberación de J.
- Mantener J con eco de teclado producía un solo ataque.
- No hay `AnimationPlayer` ni `AnimatedSprite2D`. `AliaPresentation` elige la pose según la fase de `AliaCombat`.

Causa principal, de legibilidad: las tres fases mostraban la misma pose fija (`attack_1`, con la espada sobre el hombro) durante 0.33 s y sin desplazamiento corporal. Al pulsar se lanzaba un estallido de impacto aunque no hubiera objetivo. `WeaponTrail` acumulaba el mismo punto, así que no dibujaba nada. Solo al encadenar cambiaba la pose y parecía un movimiento.

Fallos reales encontrados además:

1. El buffer de 0.14 s caducaba si la segunda pulsación llegaba en los primeros 0.1 s del golpe.
2. `combo_window_sec` (0.42 s) contaba desde el inicio del golpe. Tras terminar quedaban unos 0.1 s para continuar.
3. Una cuarta pulsación dentro de la ventana repetía el golpe 3.
4. En estado `LAND`, la pose de aterrizaje ocultaba el inicio del ataque.
5. Las pulsaciones durante el hitstop se descartaban.
6. La penalización por machaque medía tiempo real, de modo que se activaba en cámara lenta o con fps fijo.

## Cambios

- Cada golpe recorre anticipación, tajo, sostén y regreso a la guardia, gobernado por la fase real del combate.
- Golpe 1 horizontal, golpe 2 diagonal descendente y golpe 3 amplio hasta el suelo. `AliaLightSlashVfx` hereda el rasterizado, la paleta y el recorte de silueta de la estela de K.
- Se retira el estallido al pulsar. Destello y chispas solo al conectar.
- Impulso en los canales de cabello, ropa y alas al golpear, y polvo en el golpe final.
- Una pulsación en cualquier momento de los golpes 1 y 2, también durante el hitstop, se guarda hasta el encadenado. Se guarda una sola.
- Tras el golpe 3 el combo vuelve al 1.
- La pose de ataque tiene prioridad sobre la de aterrizaje.
- El intervalo de machaque se mide en tiempo de juego.

## Valores

| Valor | Antes | Después |
| --- | --- | --- |
| Recuperación golpes 1 y 2 | 0.12 s (`recovery_light`) | 0.24 s (`recovery_light_combo`) |
| Recuperación golpe 3 | 0.20 s | 0.30 s |
| Duración total 1 / 2 / 3 | 0.32 / 0.30 / 0.46 s | 0.44 / 0.42 / 0.56 s |
| Encadenado desde el inicio de la recuperación | 0.04 s | 0.08 s (`combo_chain_delay_sec`) |
| Ventana de combo | 0.42 s desde el inicio | 0.30 s desde el final |
| Buffer durante golpes 1 y 2 | 0.14 s | hasta el encadenado |

Sin cambios: daño 8 / 9 / 13, anticipación, fase activa, hitbox, empuje, aturdimiento, hitstop, cancelación en dash (0.04 s), buffer de 0.14 s en el resto de casos y `recovery_light` de 0.12 s para aéreo, dash ofensivo y contraataque.

## Provisional

Estelas y efectos generados por código. El cuerpo usa poses prestadas. Para `attack_2` y `attack_heavy` se derivaron copias sin la estela pintada (`tools/clean_v0162_slash_poses.py`); el ataque K conserva las originales. Cabello y alas solo se moverán por separado cuando exista arte por capas.

## Límite conocido

El empuje acumula velocidad en cada cuadro y lanza a los enemigos ligeros fuera del alcance del segundo golpe. No se modificó en este hotfix.
