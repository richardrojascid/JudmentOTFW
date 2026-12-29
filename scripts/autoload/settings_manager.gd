extends Node

## Aplica perfiles gráficos de runtime. El cambio de renderer requiere reinicio y queda pendiente.

const PROFILE_PATHS: Dictionary = {
	"low": "res://data/graphics/profile_low.tres",
	"medium": "res://data/graphics/profile_medium.tres",
	"high": "res://data/graphics/profile_high.tres",
}

var current_profile: GraphicsProfile
var current_profile_id: String = "medium"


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


func is_particles_enabled() -> bool:
	return current_profile != null and current_profile.enable_particles


func is_lights_enabled() -> bool:
	return current_profile != null and current_profile.enable_lights


func is_shaders_enabled() -> bool:
	return current_profile != null and current_profile.enable_shaders
