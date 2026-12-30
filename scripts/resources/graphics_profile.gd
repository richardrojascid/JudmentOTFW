class_name GraphicsProfile
extends Resource

## Perfil gráfico preparado para máquinas de distinta capacidad.
## V0.1.1 añade niebla, sombras, postproceso y complejidad ambiental.

@export var profile_id: String = "medium"
@export var display_name_key: String = "graphics.medium"
@export var rendering_method: String = "gl_compatibility"
@export var max_fps: int = 60
@export var enable_particles: bool = true
@export var enable_lights: bool = true
@export var enable_shaders: bool = true
@export var light_energy_scale: float = 1.0
@export var particle_amount_scale: float = 1.0
@export var enable_fog: bool = true
@export var enable_shadows: bool = true
@export var enable_postprocess: bool = false
@export var enable_weather: bool = true
@export var fog_density: float = 0.35
@export var weather_intensity: float = 1.0
@export var shadow_scale: float = 1.0
@export var vfx_scale: float = 1.0
@export var ambient_complexity: int = 1
@export var max_point_lights: int = 3
## V0.1.7: escala del movimiento secundario de ALIA (0 = apagado).
@export_range(0.0, 1.0, 0.05) var secondary_motion_scale: float = 1.0
## Dibuja a la resolución de la ventana con escalado fraccionario.
@export var high_res_render: bool = true
