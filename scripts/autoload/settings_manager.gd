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


func _ready() -> void:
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
	EventBus.graphics_profile_changed.emit(current_profile_id)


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
