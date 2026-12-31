extends Node

## Aplica perfiles gráficos de runtime. El cambio de renderer requiere reinicio y queda pendiente.

const PROFILE_PATHS: Dictionary = {
	"low": "res://data/graphics/profile_low.tres",
	"medium": "res://data/graphics/profile_medium.tres",
	"high": "res://data/graphics/profile_high.tres",
}

var current_profile: GraphicsProfile
var current_profile_id: String = "medium"
var reduce_flashes: bool = false
var reduce_camera_shake: bool = false
## Quita anticipación y zoom narrativo de la cámara.
var reduce_camera_motion: bool = false
## Acerca los planos al plano jugable sin cambiar el arte ni la resolución.
var reduce_parallax: bool = false
var show_damage_numbers: bool = true

## Preferencia del jugador para la física secundaria de ALIA.
const SECONDARY_LEVELS: Dictionary = {"full": 1.0, "reduced": 0.5, "off": 0.0}
var secondary_motion_level: String = "full"
## -1 sigue el perfil, 0 fuerza el modo clásico, 1 fuerza alta resolución.
var render_override: int = -1


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--classic-render":
			render_override = 0
		elif arg == "--hd-render":
			render_override = 1
	apply_profile("medium")


func apply_profile(profile_id: String) -> void:
	var path: String = str(PROFILE_PATHS.get(profile_id, PROFILE_PATHS["medium"]))
	var loaded: Resource = load(path)
	if loaded is GraphicsProfile:
		current_profile = loaded
	else:
		current_profile = GraphicsProfile.new()
		current_profile.profile_id = "medium"
	current_profile_id = current_profile.profile_id
	Engine.max_fps = current_profile.max_fps
	apply_render_mode()
	EventBus.graphics_profile_changed.emit(current_profile_id)


func is_high_res_render() -> bool:
	if render_override >= 0:
		return render_override == 1
	return current_profile == null or current_profile.high_res_render


## Mantiene el espacio lógico 640x360. En alta resolución se rasteriza a la resolución
## de la ventana y se aprovecha todo el alto disponible en tamaños no enteros.
func apply_render_mode() -> void:
	if not is_inside_tree():
		return
	var window: Window = get_tree().root
	var hd: bool = is_high_res_render()
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS if hd else Window.CONTENT_SCALE_MODE_VIEWPORT
	window.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL if hd else Window.CONTENT_SCALE_STRETCH_INTEGER


func set_render_override(value: int) -> void:
	render_override = clampi(value, -1, 1)
	apply_render_mode()
	EventBus.graphics_profile_changed.emit(current_profile_id)


func set_secondary_motion_level(level: String) -> void:
	secondary_motion_level = level if SECONDARY_LEVELS.has(level) else "full"
	EventBus.secondary_motion_changed.emit(secondary_motion_level)


func secondary_motion_scale() -> float:
	var profile_scale: float = current_profile.secondary_motion_scale if current_profile != null else 1.0
	return minf(profile_scale, float(SECONDARY_LEVELS[secondary_motion_level]))


func set_reduce_flashes(value: bool) -> void:
	reduce_flashes = value


func set_reduce_camera_shake(value: bool) -> void:
	reduce_camera_shake = value
	if CombatFeedback != null:
		CombatFeedback.shake_enabled = not value


func is_particles_enabled() -> bool:
	return current_profile != null and current_profile.enable_particles


func is_lights_enabled() -> bool:
	return current_profile != null and current_profile.enable_lights


func is_shaders_enabled() -> bool:
	return current_profile != null and current_profile.enable_shaders


func is_fog_enabled() -> bool:
	return current_profile != null and current_profile.enable_fog


func is_shadows_enabled() -> bool:
	return current_profile != null and current_profile.enable_shadows


func is_postprocess_enabled() -> bool:
	return current_profile != null and current_profile.enable_postprocess


func is_weather_enabled() -> bool:
	return current_profile != null and current_profile.enable_weather


func particle_scale() -> float:
	if current_profile == null:
		return 1.0
	return current_profile.particle_amount_scale


func weather_scale() -> float:
	if current_profile == null:
		return 1.0
	return current_profile.weather_intensity


func vfx_scale() -> float:
	if current_profile == null:
		return 1.0
	var scale := current_profile.vfx_scale
	if reduce_flashes:
		scale *= 0.4
	return scale


func flash_scale() -> float:
	return 0.25 if reduce_flashes else 1.0


func set_show_damage_numbers(value: bool) -> void:
	show_damage_numbers = value


func set_reduce_camera_motion(value: bool) -> void:
	reduce_camera_motion = value


func set_reduce_parallax(value: bool) -> void:
	reduce_parallax = value
	EventBus.graphics_profile_changed.emit(current_profile_id)


func parallax_factor(factor: float) -> float:
	if not reduce_parallax:
		return factor
	return lerpf(factor, 1.0, 0.72)
