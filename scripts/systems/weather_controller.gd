class_name WeatherController
extends Node2D

## Controlador de clima reutilizable. Costa usa lluvia, niebla, relámpagos y almas.
## Nieve y cenizas existen como modos configurables para otros infiernos.

enum Mode { CLEAR, RAIN, FOG, ASH, SNOW, STORM, MAGIC }

const PRESET_PATHS: Dictionary = {
	"costa_storm": "res://data/weather/costa_storm_provisional.tres",
	"costa_cinematic": "res://data/weather/costa_cinematic_v0110.tres",
}

@export var config: WeatherConfig
@export var follow_camera: bool = true
@export var canvas_modulate_path: NodePath

var rain_particles: GPUParticles2D
var ash_particles: GPUParticles2D
var snow_particles: GPUParticles2D
var magic_particles: GPUParticles2D
var soul_particles: GPUParticles2D
var fog_sprite: Sprite2D
var flash_rect: ColorRect

var _mode: Mode = Mode.STORM
var _flash: float = 0.0
var _lightning_timer: float = 2.4
var _wind_phase: float = 0.0
var _modulate: CanvasModulate
## La Costa V0.1.10 dibuja su propia niebla y sus relámpagos por plano.
var external_atmosphere: bool = false
var _target_tint: Color = Color(0.68, 0.6, 0.72, 1.0)


func _ready() -> void:
	add_to_group("weather_controller")
	_ensure_nodes()
	rain_particles = get_node_or_null("RainParticles") as GPUParticles2D
	ash_particles = get_node_or_null("AshParticles") as GPUParticles2D
	snow_particles = get_node_or_null("SnowParticles") as GPUParticles2D
	magic_particles = get_node_or_null("MagicParticles") as GPUParticles2D
	soul_particles = get_node_or_null("SoulParticles") as GPUParticles2D
	fog_sprite = get_node_or_null("FogBand") as Sprite2D
	flash_rect = get_node_or_null("LightningFlash") as ColorRect
	if config == null:
		config = load(str(PRESET_PATHS["costa_storm"])) as WeatherConfig
	if canvas_modulate_path != NodePath():
		_modulate = get_node_or_null(canvas_modulate_path) as CanvasModulate
	if _modulate == null:
		_modulate = get_tree().get_first_node_in_group("scene_canvas_modulate") as CanvasModulate
	_apply_config_immediate()
	EventBus.graphics_profile_changed.connect(_on_profile_changed)


func set_mode(mode: Mode) -> void:
	_mode = mode
	if config == null:
		config = WeatherConfig.new()
	match mode:
		Mode.CLEAR:
			_set_intensities(0, 0.1, 0, 0, 0.1, 0, 0, 0.2)
		Mode.RAIN:
			_set_intensities(0.9, 0.25, 0, 0, 0.3, 0.1, 0, 0.2)
		Mode.FOG:
			_set_intensities(0.1, 0.9, 0, 0, 0.15, 0, 0, 0.3)
		Mode.ASH:
			_set_intensities(0, 0.35, 0.9, 0, 0.4, 0, 0, 0.1)
		Mode.SNOW:
			_set_intensities(0, 0.4, 0, 0.95, 0.35, 0, 0, 0.1)
		Mode.STORM:
			_set_intensities(0.85, 0.55, 0.15, 0, 0.45, 0.7, 0, 0.8)
		Mode.MAGIC:
			_set_intensities(0, 0.3, 0, 0, 0.2, 0.1, 0.9, 0.7)
	_apply_config_immediate()
	EventBus.weather_preset_changed.emit(mode_name())


func mode_name() -> String:
	return Mode.keys()[_mode]


func available_modes() -> PackedStringArray:
	return PackedStringArray(["CLEAR", "RAIN", "FOG", "ASH", "SNOW", "STORM", "MAGIC"])


func apply_preset(preset_id: String) -> void:
	var path: String = str(PRESET_PATHS.get(preset_id, ""))
	if path != "" and ResourceLoader.exists(path):
		config = load(path) as WeatherConfig
		_apply_config_immediate()
		EventBus.weather_preset_changed.emit(preset_id)


func _set_intensities(rain: float, fog: float, ash: float, snow: float, wind: float, lightning: float, magic: float, souls: float) -> void:
	config.rain = rain
	config.fog = fog
	config.ash = ash
	config.snow = snow
	config.wind = wind
	config.lightning = lightning
	config.magic = magic
	config.souls = souls


func _process(delta: float) -> void:
	_follow_view()
	_wind_phase += delta * (0.6 + (config.wind if config != null else 0.0))
	if config != null:
		for particles in [rain_particles, ash_particles, snow_particles, magic_particles, soul_particles]:
			if particles != null:
				particles.position.x = sin(_wind_phase) * 12.0 * config.wind
	_update_lightning(delta)
	_blend_lighting(delta)


func _follow_view() -> void:
	if not follow_camera:
		return
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	global_position = cam.get_screen_center_position()


func _update_lightning(delta: float) -> void:
	if config == null or config.lightning <= 0.01 or not SettingsManager.is_weather_enabled():
		_flash = 0.0
		_set_flash_visual()
		return
	_lightning_timer -= delta
	if _lightning_timer <= 0.0:
		_flash = 0.55 + randf() * 0.45 * config.lightning
		_lightning_timer = 2.8 + randf() * 4.5
		EventBus.camera_shake_requested.emit(1.1 * config.lightning, 0.08)
	_flash = maxf(_flash - delta * 3.4, 0.0)
	_set_flash_visual()


func _set_flash_visual() -> void:
	if flash_rect == null:
		return
	var mat := flash_rect.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("flash", _flash)
	flash_rect.visible = _flash > 0.01 and SettingsManager.is_shaders_enabled() and not external_atmosphere
	flash_rect.color = Color(0.78, 0.82, 0.95, _flash * 0.22)


func _blend_lighting(delta: float) -> void:
	if _modulate == null or config == null:
		return
	if not SettingsManager.is_lights_enabled():
		_modulate.color = Color.WHITE
		return
	var speed := 1.0 / maxf(config.transition_sec, 0.2)
	var flash_add := Color(_flash * 0.35, _flash * 0.38, _flash * 0.5, 0.0)
	var desired := _target_tint + flash_add
	_modulate.color = _modulate.color.lerp(desired, clampf(delta * speed * 4.0, 0.0, 1.0))


func _apply_config_immediate() -> void:
	if config == null:
		return
	_target_tint = config.lighting_tint
	var weather_on := SettingsManager.is_weather_enabled()
	var particles_on := SettingsManager.is_particles_enabled()
	var scale := SettingsManager.weather_scale() * SettingsManager.particle_scale()
	_set_particles(rain_particles, weather_on and particles_on and config.rain > 0.05, int(70 * config.rain * maxf(scale, 0.2)))
	_set_particles(ash_particles, weather_on and particles_on and config.ash > 0.05, int(36 * config.ash * maxf(scale, 0.2)))
	_set_particles(snow_particles, weather_on and particles_on and config.snow > 0.05, int(48 * config.snow * maxf(scale, 0.2)))
	_set_particles(magic_particles, weather_on and particles_on and config.magic > 0.05, int(24 * config.magic * maxf(scale, 0.2)))
	_set_particles(soul_particles, weather_on and particles_on and config.souls > 0.05, int(18 * config.souls * maxf(scale, 0.2)))
	if fog_sprite != null:
		var fog_on := weather_on and SettingsManager.is_fog_enabled() and config.fog > 0.05
		fog_sprite.visible = fog_on and not external_atmosphere
		var mat := fog_sprite.material as ShaderMaterial
		if mat != null:
			var density := config.fog * SettingsManager.current_profile.fog_density if SettingsManager.current_profile != null else config.fog
			mat.set_shader_parameter("fog_density", density)
			if not SettingsManager.is_shaders_enabled():
				fog_sprite.modulate.a = density * 0.35
			else:
				fog_sprite.modulate.a = 1.0
	if rain_particles != null:
		rain_particles.process_material = rain_particles.process_material
		var rain_mat := rain_particles.process_material as ParticleProcessMaterial
		if rain_mat != null and config != null:
			rain_mat.direction = Vector3(config.wind * 0.8, 1.0, 0.0)


func _set_particles(node: GPUParticles2D, enabled: bool, amount: int) -> void:
	if node == null:
		return
	node.amount = maxi(1, amount)
	node.emitting = enabled and amount > 0
	node.visible = enabled


func _on_profile_changed(_id: String) -> void:
	_apply_config_immediate()


func _ensure_nodes() -> void:
	_ensure_particles("RainParticles", "res://assets/provisional/v011/particles/rain_drop_provisional.png", Vector3(0.4, 1, 0), 90.0, 140.0, Color(0.62, 0.72, 0.82, 0.7))
	_ensure_particles("AshParticles", "res://assets/provisional/v011/particles/ash_provisional.png", Vector3(0.2, 1, 0), 10.0, 22.0, Color(0.72, 0.58, 0.42, 0.7))
	_ensure_particles("SnowParticles", "res://assets/provisional/v011/particles/snow_flake_provisional.png", Vector3(0.15, 1, 0), 12.0, 28.0, Color(0.9, 0.93, 0.98, 0.85))
	_ensure_particles("MagicParticles", "res://assets/provisional/v011/particles/magic_provisional.png", Vector3(0, -1, 0), 8.0, 18.0, Color(0.72, 0.48, 0.9, 0.8))
	_ensure_particles("SoulParticles", "res://assets/provisional/v011/sprites/soul_wisp_provisional.png", Vector3(0, -1, 0), 6.0, 14.0, Color(0.62, 0.86, 0.95, 0.75))
	if get_node_or_null("FogBand") == null:
		var fog := Sprite2D.new()
		fog.name = "FogBand"
		fog.centered = false
		fog.position = Vector2(-360, 86)
		fog.z_index = 5
		if ResourceLoader.exists("res://assets/provisional/v011/backgrounds/fog_provisional.png"):
			fog.texture = load("res://assets/provisional/v011/backgrounds/fog_provisional.png")
			fog.scale = Vector2(3.0, 1.15)
		var fog_mat := ShaderMaterial.new()
		fog_mat.shader = load("res://assets/provisional/v011/shaders/fog_band_provisional.gdshader")
		fog.material = fog_mat
		add_child(fog)
	if get_node_or_null("LightningFlash") == null:
		var flash := ColorRect.new()
		flash.name = "LightningFlash"
		flash.size = Vector2(720, 420)
		flash.position = Vector2(-360, -210)
		flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		flash.z_index = 30
		flash.color = Color(0.78, 0.82, 0.95, 0.0)
		var flash_mat := ShaderMaterial.new()
		flash_mat.shader = load("res://assets/provisional/v011/shaders/lightning_flash_provisional.gdshader")
		flash.material = flash_mat
		add_child(flash)


func _ensure_particles(node_name: String, texture_path: String, direction: Vector3, vel_min: float, vel_max: float, color: Color) -> void:
	if get_node_or_null(node_name) != null:
		return
	var particles := GPUParticles2D.new()
	particles.name = node_name
	particles.amount = 16
	particles.lifetime = 2.4
	particles.preprocess = 1.0
	particles.visibility_rect = Rect2(-400, -240, 800, 480)
	particles.z_index = 8
	if ResourceLoader.exists(texture_path):
		particles.texture = load(texture_path)
	var mat := ParticleProcessMaterial.new()
	mat.particle_flag_disable_z = true
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(340, 20, 1)
	mat.direction = direction
	mat.spread = 12.0
	mat.initial_velocity_min = vel_min
	mat.initial_velocity_max = vel_max
	mat.gravity = Vector3(0, 18 if vel_max < 40.0 else 80.0, 0)
	mat.scale_min = 1.0
	mat.scale_max = 1.6
	mat.color = color
	particles.process_material = mat
	particles.position = Vector2(0, -170)
	add_child(particles)
