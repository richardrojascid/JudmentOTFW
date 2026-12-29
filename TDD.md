# TDD — Judgment of the Fallen Wings

## Motor y lenguaje

- Motor objetivo: Godot 4.x estable
- Motor usado para preparar V0.0.1: Godot 4.8.stable.official.6b1d9928d
- Lenguaje: GDScript tipado
- Física de personaje: CharacterBody2D

## Principios

- Proyecto independiente, modular y escalable
- Separación de responsabilidades
- Comunicación por Signals
- Datos en Resources personalizados
- Compatibilidad multiplataforma
- Sin dependencias innecesarias
- Preparado para desarrollo asistido por IA

## Estructura

```
assets/provisional/     marcadores técnicos originales
data/graphics/          perfiles gráficos
data/localization/      CSV de localización
scenes/technical/       escena de validación (regresión)
scenes/world/           salas jugables (V0.1.0: Costa sección 01)
scenes/enemies/         enemigos provisionales
scenes/ui/              HUD y overlays
data/player/            recursos de movimiento y combate
scenes/interactables/   reliquia de prueba
scenes/player/          marcador provisional de ALIA
scenes/ui/              overlay de depuración
scripts/autoload/       servicios globales
scripts/components/     hitbox, hurtbox, salud, estados
scripts/player/         marcador ALIA
scripts/camera/         cámara de seguimiento
scripts/systems/        stubs de Juicio y exploración
scripts/debug/          FPS
scripts/resources/      Resources tipados
tests/                  runner headless
tools/                  scripts de QA
.cursor/rules/          reglas persistentes
```

## Autoloads

- `App`: versión, título e InputMap de respaldo
- `EventBus`: señales globales
- `SettingsManager`: perfiles gráficos de runtime
- `SaveManager`: guardado local versionado en `user://saves`
- `LocalizationService`: locale y fallback CSV
- `SceneRouter`: cambio de escenas

## Componentes

- `State` / `StateMachine`
- `HitboxComponent` / `HurtboxComponent`
- `HealthComponent` / `Damageable`
- `AliaCombat` / `CombatFeedback` (autoload)
- `EnemyBase`
- `FollowCamera`
- `FpsOverlay`
- `JuicioSystem` stub
- `ExplorationStub`

## Presentación

- TileMapLayer para suelo y plataformas
- Parallax2D para capas de fondo
- CanvasModulate, DirectionalLight2D y PointLight2D
- Shader provisional de haze
- GPUParticles2D de ceniza
- Nodo `DepthAnchor3D` reservado para elementos 3D selectivos; permanece oculto en V0.0.1
- AnimationPlayer y AnimationTree quedan previstos para el controlador final; V0.0.1 no anima combate

## Resolución y rendimiento

Propuesta aplicada en V0.0.1, pendiente de confirmación:

- Viewport lógico: 640×360
- Ventana preparada: 1920×1080
- Stretch mode: viewport
- Scale mode: integer
- Filtro de textura: nearest
- Snap 2D a píxel
- Objetivo: 60 FPS
- Physics ticks: 60

## Perfiles gráficos

- `low`: Compatibility, sin partículas ni shaders
- `medium`: Compatibility, luces, partículas y shader de haze
- `high`: declara Forward+ como objetivo; el cambio de renderer requiere reinicio y no se aplica en caliente

El renderer por defecto de V0.0.1 es `gl_compatibility` para cubrir máquinas sin Vulkan y el entorno de validación actual.

## Guardado

Formato JSON local. V0.1.0 usa `version = 3` con vida, respawn, almas y posición. Migración desde v1/v2. Sin cifrado ni nube.

## Localización

CSV `data/localization/strings.csv` con columnas `en` y `es`. El servicio usa TranslationServer y un fallback CSV.

## InputMap

Acciones: movimiento, `jump`, `interact`, `pause`, `debug_toggle`, `attack_light`, `attack_heavy`, `dash`, `block`. `App` registra teclado y mando básico si faltan.

## Límites de V0.0.1

No hay combate completo, enemigos finales, cinemáticas, IA, inventario ni progresión jugable.
