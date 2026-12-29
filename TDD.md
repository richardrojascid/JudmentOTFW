# TDD — Judgment of the Fallen Wings

## Motor y lenguaje

- Motor objetivo: Godot 4.x estable
- Motor usado para preparar V0.1.1: Godot 4.8.stable.official.6b1d9928d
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
data/graphics/               perfiles gráficos
data/weather/                presets de clima
scenes/presentation/         DepthStage y WeatherRig
scenes/world/                Costa jugable
scenes/technical/            TechnicalSandbox y GraphicsLab
scripts/presentation/        ALIA visual, profundidad, VFX
scripts/systems/             clima, combate, stubs
```

## Autoloads

- `App`, `BuildIdentity`, `EventBus`, `SettingsManager`, `SaveManager`
- `LocalizationService`, `SceneRouter`, `CombatFeedback`, `CombatVfx`

## Presentación V0.1.1

- `DepthStage`: cinco planos, parallax independiente, mar con shader de oleaje, luces de acento
- `WeatherController`: modos CLEAR, RAIN, FOG, ASH, SNOW, STORM, MAGIC
- `AliaPresentation`: estados visuales leídos del controlador; no mueve hitboxes
- `CombatVfx`: impactos, bloqueo, contraataque, daño, desaparición y almas
- `FollowCamera`: look-ahead, zoom moderado, límites, encuadres de entrada y jefe
- 3D: `DepthAnchor3D` sigue oculto; la profundidad se resuelve en 2D

## Perfiles gráficos

- `low`: sin partículas, shaders, niebla, sombras ni postproceso; clima reducido
- `medium`: partículas, shaders, niebla y sombras moderadas
- `high`: más partículas, luces, niebla y postproceso de tinte; declara Forward+ como objetivo

El renderer por defecto sigue siendo `gl_compatibility`.

## Guardado

JSON local versión 3. Sin cambios de formato en V0.1.1.

## Resolución y rendimiento

- Viewport lógico 640×360, stretch viewport, nearest, snap 2D
- Objetivo: 60 FPS en el equipo de referencia del propietario
- Las mediciones de la VM llvmpipe no sustituyen esa validación
