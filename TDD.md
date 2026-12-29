# TDD — Judgment of the Fallen Wings

## Motor y lenguaje

- Motor objetivo: Godot 4.x estable
- Motor usado para preparar V0.1.2: Godot 4.8.stable.official.6b1d9928d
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
data/player/                 movimiento, combate, energía, habilidades, manifiesto
data/graphics/               perfiles gráficos
data/weather/                presets de clima
scenes/presentation/         DepthStage y WeatherRig
scenes/world/                Costa jugable
scenes/technical/            TechnicalSandbox, GraphicsLab y CombatLab
scripts/presentation/        ALIA visual, profundidad, VFX
scripts/systems/             clima, combate, stubs
```

## Autoloads

- `App`, `AbilityUnlock`, `BuildIdentity`, `EventBus`, `SettingsManager`, `SaveManager`
- `LocalizationService`, `SceneRouter`, `CombatFeedback`, `CombatVfx`

## Combate y movimiento V0.1.2

- `PlayerMovementConfig` y `CombatConfig`: valores editables
- `AliaMarker`: estados GROUND, AIR, DASH, GLIDE, LAND, HURT, DEAD
- `AliaCombat`: fases WINDUP, ACTIVE, RECOVERY; buffer, cancelación, parry
- `HitboxComponent`: un daño por hurtbox y activación
- `CelestialEnergy`: recurso provisional con costes
- `AliaTransformation`: Neutral, Expiación, Condena
- `AbilityUnlock`: desbloqueo progresivo; flag `judgment/dev_unlock_all_abilities`

## Presentación

- `DepthStage`: cinco planos, parallax, mar, luces
- `WeatherController`: modos CLEAR, RAIN, FOG, ASH, SNOW, STORM, MAGIC
- `AliaPresentation`: lee estados; no mueve hitboxes
- `CombatVfx`: impactos, parry, ejecución, onda descendente
- Manifiesto: `data/player/alia_animation_manifest.json`

## Perfiles gráficos

- `low`: sin partículas, shaders, niebla, sombras ni postproceso; clima reducido
- `medium`: partículas, shaders, niebla y sombras moderadas
- `high`: más partículas, luces, niebla y postproceso de tinte; declara Forward+ como objetivo

El renderer por defecto sigue siendo `gl_compatibility`.

## Guardado

JSON local versión 3. Sin cambios de formato en V0.1.2.

## Resolución y rendimiento

- Viewport lógico 640×360, stretch viewport, nearest, snap 2D
- Objetivo: 60 FPS en el equipo de referencia del propietario
- Las mediciones de la VM llvmpipe no sustituyen esa validación
