class_name GraphicsProfile
extends Resource

## Perfil gráfico preparado para máquinas de distinta capacidad.
## V0.0.1 solo aplica ajustes de runtime seguros; el renderer se documenta aparte.

@export var profile_id: String = "medium"
@export var display_name_key: String = "graphics.medium"
@export var rendering_method: String = "gl_compatibility"
@export var max_fps: int = 60
@export var enable_particles: bool = true
@export var enable_lights: bool = true
@export var enable_shaders: bool = true
@export var light_energy_scale: float = 1.0
@export var particle_amount_scale: float = 1.0
