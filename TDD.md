# TDD — Judgment of the Fallen Wings

## Motor y lenguaje

- Motor objetivo: Godot 4.x estable
- Motor usado para preparar V0.1.3: Godot 4.8.stable.official.6b1d9928d
- Lenguaje: GDScript tipado
- Física de personaje: CharacterBody2D

## Principios

- Proyecto independiente, modular y escalable
- Separación de responsabilidades
- Comunicación por Signals
- Datos en Resources personalizados
- Presentación sustituible sin cambiar controladores de gameplay
- Compatibilidad multiplataforma

## Estructura

```
assets/provisional/          marcadores V0.0.1–V0.1.0
assets/provisional/v011/     marcadores provisionales V0.1.1
assets/provisional/v012/     marcadores provisionales V0.1.2
assets/provisional/v013/     marcadores provisionales V0.1.3
assets/references/           manifiesto de referencias ALIA/IRIA (originales ausentes)
assets/characters/alia/      carpetas de producción, derivados provisionales y shader de V0.1.7–V0.1.8
assets/combat_expressive_v0155/ paquete V0.1.5.5 integrado en V0.1.9
assets/provisional/v019_sfx/ sonidos sintetizados provisionales
data/player/                 movimiento, combate, energía, habilidades, manifiesto
data/enemies/                EnemyStats por arquetipo
data/encounters/             catálogo de encuentros de la Costa
data/graphics/               perfiles gráficos
data/weather/                presets de clima
scenes/presentation/         DepthStage y WeatherRig
scenes/world/                Costa jugable
scenes/technical/            TechnicalSandbox, GraphicsLab, CombatLab, EnemyLab y AnimationLab
scripts/enemies/             framework de criaturas e IA
scripts/presentation/        ALIA visual, profundidad, VFX
scripts/systems/             clima, combate, bestiario, stubs
```

## Autoloads

- `App`, `AbilityUnlock`, `BuildIdentity`, `EventBus`, `SettingsManager`, `SaveManager`
- `LocalizationService`, `SceneRouter`, `CombatFeedback`, `CombatVfx`, `Bestiary`

## Combate y movimiento V0.1.2 (conservado)

- `PlayerMovementConfig` y `CombatConfig`: valores editables
- `AliaMarker`: estados GROUND, AIR, DASH, GLIDE, LAND, HURT, DEAD
- `AliaCombat`: fases WINDUP, ACTIVE, RECOVERY; buffer, cancelación, parry
- `HitboxComponent`: un daño por hurtbox y activación
- `CelestialEnergy`: recurso provisional con costes
- `AliaTransformation`: Neutral, Expiación, Condena
- `AbilityUnlock`: desbloqueo progresivo; flag `judgment/dev_unlock_all_abilities`

## Enemigos V0.1.3

- `EnemyBase` actúa como controlador y conserva hitboxes, hurtboxes y `HealthComponent`
- `EnemyStats` configura vida, daño, velocidad, detección, rango, resistencia, recuperación, aturdimiento, almas, patrones, VFX y SFX
- `EnemyBrain`: Idle, Patrol, Alert, Chase, Telegraph, Attack, Recovery, Stagger, Retreat, Death
- Sensores: detección, línea de visión, bordes, límite de zona
- `EnemyFactory`: un arquetipo nuevo es configuración y gráficos
- `EncounterDirector`: zonas, grupos, oleadas limitadas, sueño por distancia y reaparición
- `EnemyProjectilePool`: proyectiles mágicos reutilizables
- `HeraldArena`: activación, barra, fases, reinicio y desactivación

## Presentación

- `DepthStage`: cinco planos, parallax, mar, luces
- `WeatherController`: modos CLEAR, RAIN, FOG, ASH, SNOW, STORM, MAGIC
- `AliaPresentation`: lee estados; no mueve hitboxes
- `CombatVfx`: impactos, parry, ejecución, onda descendente; tope de ráfagas activas
- Manifiesto de ALIA: `data/player/alia_animation_manifest.json`
- Manifiesto de referencias: `assets/references/alia_iria_manifest.json`

## Traje, armas dibujadas y Llama V0.1.14

- `AliaLoadout` guarda también `equipped_outfit`. El guardado sube a la versión 9
- Las poses de `assets/v0114/alia/<traje>/<arma>/` sustituyen el atlas cuando el traje o el arma no son los de defecto. El pivote y el tamaño de cada pose no cambian
- `AbyssFlameBolt` gira la textura de 48×72 hacia el avance. Vida, velocidad y hitbox no cambian
- La zona 2 sigue sin escena. F8 sigue siendo una sesión aislada

## Armas, Llama, audio y aviso V0.1.13

- `AliaLoadout` guarda el arma y escala daño, alcance del golpe ligero y recuperación. La espada celestial deja los valores en 1
- `AbyssFlameBolt` carga `assets/v0113/vfx/abyss_flame.png` de 48×72 sin cambiar vida, velocidad ni hitbox
- `CombatFeedback` reproduce los efectos de `assets/v0113/sfx` cuando falta el provisional, y registra cada disparo
- `MusicDirector` pone la pieza de la Costa y cambia a la del Heraldo mientras la arena está activa. El bucle fija `loop_end` al largo real; si queda en 0 la pieza no avanza
- El aviso del cristal es una capa de pantalla y oculta `arena_world_labels` mientras dura
- La zona 2 sigue sin escena. F8 no cambia de destino

## Carrera, oleada y F8 V0.1.12

- `AliaPresentation` retrasa el sprite durante el apoyo de caminar y correr, sin mover la física
- `EncounterDirector` reconoce las claves antiguas de la oleada final sin reescribir el guardado
- `App` abre F8 solo si `dev_unlock_all_abilities()` y deja CombatLab con su propio F8. Al volver con F6, la sala de prueba no guarda su posición en el archivo real
- La zona 2 no tiene escena. `Zone2Guard` sigue cerrando el sello abierto
- Detalle en `docs/hotfix-alia-run-zone2-report.md`

## Cámara, arena y Llama V0.1.11

- `FollowCamera` añade exploración, aproximación, combate, victoria y retorno sin sustituir el seguimiento continuo
- `HeraldArena` espera el encuadre antes de cerrar el combate y deja el cristal si la derrota ya ocurrió
- `HeraldMobility` añade giro, salto y reaparición avisada sin reemplazar fuego ni tentáculos
- `AbyssFireCrystal`, `AbyssFlame` y `BlockedEntrance` guardan la progresión del cristal y del sello
- Detalle en `docs/v0163-signature-pixel-art-report.md`

## Cámara y Costa V0.1.10

- `FollowCamera`: estado separado y resorte crítico en subpasos de 1/240 s, en el paso de física posterior a ALIA
- `CameraZone`: sectores mezclados por posición global, con histéresis para el nombre del sector
- `CinematicCoastStage` extiende `DepthStage`; los laboratorios conservan el escenario anterior
- `CoastAssetCatalog`: regiones de `data/presentation/v0110_coast_assets.json`
- Detalle en `docs/cinematic-coast-v0110.md`

## Combate V0.1.9

- `CombatAssetCatalog`: regiones de `data/presentation/v019_combat_assets.json`
- `BossFireBreath`, `BossTentacle` y parámetros en `BossFightProfile`
- `AliaHitReaction`, `EventBus.combat_impact` e `ImpactFeedback`
- `AliaExpressionController`, `AliaPortrait` y `EnemyLighting`
- Detalle en `docs/combat-expressive-v019.md`

## Animación de ALIA V0.1.8

- `AliaTurnController`: giro, anclajes de mano y transferencia de espada
- `AliaGait`: ciclo de pasos por distancia
- `AliaSecondaryMotion`: grupo `chest`, `chest_damping`, `hair_front` y retención de inercia
- `assets/characters/alia/derived_v018/rig_v018.json`: región del pecho y manos por pose
- Detalle en `docs/turn-physics-v018-alia.md`

## Animación de ALIA V0.1.7

- `SecondarySpring` y `AliaSecondaryMotion`: resortes amortiguados por componente con paso fijo de 120 Hz
- `AliaBreathing`: ritmo normal, tras combatir y cansancio
- `AliaIdleController`: temporizador, selección e interrupción de inactividades
- `AliaBodyRenderer` y `alia_body.gdshader`: dibujo con mipmaps y desplazamiento por regiones enmascaradas
- `AliaRig`: nodos `*Visual` para arte separado; `CombatEffects`, `SecondaryMotionController` y `AnimationController` bajo `AliaPresentation`
- `AnimationLabPanel`: ajuste y comparación antes/después
- `SaveManager.isolate()`: guardado solo en memoria para `tools/benchmark_v017.tscn`
- Detalle en `docs/consolidation-v017-alia.md`

## Perfiles gráficos

- `low`: sin partículas, shaders, niebla, sombras ni postproceso; clima reducido
- `medium`: partículas, shaders, niebla y sombras moderadas
- `high`: más partículas, luces, niebla y postproceso de tinte; declara Forward+ como objetivo

El renderer por defecto sigue siendo `gl_compatibility`. Desde V0.1.7 `low` usa movimiento secundario al 50 % y escalado clásico; `medium` y `high` usan movimiento completo y render a resolución de ventana.

## Guardado

JSON local versión 4. Añade bestiario descubierto, derrotas y `herald_defeated`. Migra v3.

## Resolución y rendimiento

- Espacio lógico 640×360, stretch `canvas_items` fraccionario (`viewport` entero en `low`), nearest en el escenario, lineal con mipmaps en ALIA, snap 2D
- Medición: `godot --path . res://tools/benchmark_v017.tscn -- --isolated-save`
- Enemigos lejanos desactivan física; proyectiles en pool; partículas con tope
- Objetivo: 60 FPS en el equipo de referencia del propietario
- Las mediciones de la VM llvmpipe no sustituyen esa validación
