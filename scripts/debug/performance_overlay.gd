class_name PerformanceOverlay
extends FpsOverlay

## Diagnóstico ampliado V0.1.0: renderer, enemigos activos y partículas.

var _enemy_count: int = 0
var _particle_count: int = 0


func _process(delta: float) -> void:
	super._process(delta)
	if _visible_debug:
		_refresh_extended()


func _refresh_extended() -> void:
	if fps_label == null:
		return
	_enemy_count = get_tree().get_nodes_in_group("enemies").size()
	_particle_count = 0
	for node in get_tree().root.find_children("*", "GPUParticles2D", true, false):
		var particles := node as GPUParticles2D
		if particles != null and particles.emitting:
			_particle_count += particles.amount
	var renderer := str(ProjectSettings.get_setting("rendering/renderer/rendering_method"))
	var profile := SettingsManager.current_profile_id
	var frame_ms := 1000.0 / maxf(Engine.get_frames_per_second(), 1)
	fps_label.text = "%s\n%s | %s\n%.1f ms | En:%d P:%d" % [
		LocalizationService.t("debug.fps") + ": %d" % Engine.get_frames_per_second(),
		renderer,
		profile,
		frame_ms,
		_enemy_count,
		_particle_count,
	]
	_append_arena_status()
