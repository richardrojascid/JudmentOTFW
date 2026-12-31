class_name FpsOverlay
extends CanvasLayer

## Indicador de FPS para depuración. F3 lo muestra u oculta.

@onready var fps_label: Label = $Margin/FpsLabel

var _visible_debug: bool = true


func _ready() -> void:
	layer = 100
	_refresh_label()


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("debug_toggle"):
		_visible_debug = not _visible_debug
		visible = _visible_debug
		EventBus.debug_overlay_toggled.emit(_visible_debug)
	if _visible_debug:
		_refresh_label()


func _refresh_label() -> void:
	if fps_label == null:
		return
	var enemy_count := get_tree().get_nodes_in_group("enemies").size()
	var particle_count := 0
	for node in get_tree().root.find_children("*", "GPUParticles2D", true, false):
		var particles := node as GPUParticles2D
		if particles != null and particles.emitting:
			particle_count += particles.amount
	var renderer := str(ProjectSettings.get_setting("rendering/renderer/rendering_method"))
	var profile := SettingsManager.current_profile_id
	var frame_ms := 1000.0 / maxf(Engine.get_frames_per_second(), 1)
	fps_label.text = "%s: %d\n%s | %s\n%.1f ms | En:%d P:%d" % [
		LocalizationService.t("debug.fps"),
		Engine.get_frames_per_second(),
		renderer,
		profile,
		frame_ms,
		enemy_count,
		particle_count,
	]
	var arena: HeraldArena = get_tree().get_first_node_in_group("herald_arena") as HeraldArena
	if arena != null:
		fps_label.text += "\n" + arena.debug_status()
