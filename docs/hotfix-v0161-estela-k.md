# Hotfix V0.1.6.1 — Estela del ataque pesado (K)

Estado: implementado, pendiente de que el propietario lo juegue. No se declara aprobado.

## Causa

El rectángulo blanco inclinado era el nodo `Line2D` `AliaMarker/AliaPresentation/WeaponTrail`. Desde el hotfix V0.1.4.1, `AliaPresentation._update_trail()` lo rellenaba con diez puntos interpolados en línea recta de (10, -2) a (34, -62), con 12 px de ancho, color cian claro totalmente opaco y `z_index` 8, por delante del cuerpo (`z_index` 2). Seguía visible durante toda la recuperación.

Se revisaron y descartaron `JudgmentVisual` (no dibuja nada en estado neutral y solo traza líneas de 2 px), `CombatVfx` (partículas pequeñas; sus rectángulos se usan en parry, bloqueo, contraataque, ejecución y ataque descendente) y las vistas de hitboxes de los laboratorios (apagadas por defecto).

## Solución

- `WeaponTrail` queda vacío durante K. Los demás ataques lo conservan.
- `AliaHeavySlashVfx` (`scripts/presentation/animation/alia_heavy_slash_vfx.gd`) rasteriza una media luna en píxeles enteros sobre una elipse que pasa por las puntas de espada de las poses. Grosor máximo de 9 px, cola fina y punta afilada.
- Paleta: blanco solo en el filo cercano a la punta, cian, azul celestial y azul profundo, con alfa escalonado.
- La estela se dibuja sobre los enemigos y recorta la silueta de la pose actual, dilatada 1 px. Con la hoja heredada de respaldo se dibuja detrás del cuerpo.
- Sincronía con `AliaCombat.phase_progress()`: sin estela en la anticipación, avance durante la fase activa y desvanecimiento en el primer 60 % de la recuperación. La estela arranca con un 28 % de adelanto porque la hitbox puede golpear en el primer cuadro activo.
- Efectos: un destello mínimo en la punta al final de la anticipación, unas pocas motas durante el recorrido y, solo al conectar, estrella, corte y chispas en el punto de contacto. Respetan los ajustes de partículas y de reducción de destellos.
- Secuencia corporal: `land`, `attack_heavy`, `attack_2`, `attack_1`, `idle_0`, con desplazamiento de hasta 3 px.

## Ajustes

En `data/player/alia_combat_default.tres`:

- `hitstop_heavy_sec`: 0.07 s, rango de 0 a 0.2. `Damageable` mantiene un mínimo de 0.03 s cuando hay daño.
- `heavy_impact_shake_scale`: 0.8 × `camera_shake_strength` al conectar. 0 la desactiva.

Daño (18), coste (8), tiempos (0.18 / 0.24 / 0.28 s), recorrido de la hitbox, empuje y aturdimiento no cambian. En V0.1.6.2 se corrigió la acumulación del empuje (ver `docs/hotfix-v0162-ataque-j.md`).

## Depuración

F4 muestra u oculta el contorno de la hitbox activa de ALIA en builds de desarrollo. Está apagado al iniciar. No se vinculó a F3 porque ese indicador arranca visible.

## Provisional

La estela, las chispas y el destello se generan por código. La animación corporal reutiliza poses existentes, dos de ellas con estela pintada. Los fotogramas que faltan están en `docs/ALIA_ANIMATION_ASSET_REQUIREMENTS.md`.
