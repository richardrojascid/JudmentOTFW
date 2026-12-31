class_name FpsOverlay
extends CanvasLayer

## Indicador de FPS para depuración. F3 lo muestra u oculta.

@onready var fps_label: Label = $Margin/FpsLabel

var _visible_debug: bool = true


func _ready() -> void:
	layer = 100
	_place_away_from_hud.call_deferred()
	_refresh_label()


## Abajo a la derecha, fuera del HUD y de la barra del jefe.
func _place_away_from_hud() -> void:
	if get_tree().get_first_node_in_group("game_hud") == null:
		return
	var margin: Control = $Margin
	margin.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	margin.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	margin.offset_left = -6.0
	margin.offset_right = -6.0
	margin.offset_top = -4.0
	margin.offset_bottom = -4.0
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_label.add_theme_font_size_override("font_size", 8)
	fps_label.add_theme_constant_override("line_spacing", 0)
	fps_label.add_theme_constant_override("outline_size", 3)


func _append_arena_status() -> void:
	var arena: HeraldArena = get_tree().get_first_node_in_group("herald_arena") as HeraldArena
	if arena != null:
		fps_label.text += "\n" + arena.debug_status()
		var cam: FollowCamera = get_viewport().get_camera_2d() as FollowCamera
		if cam != null:
			fps_label.text += "\nCám: %.0f,%.0f z%.2f %s %s" % [cam.shown_position.x, cam.shown_position.y, cam.zoom.x, cam.sector, cam.current_framing()]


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
	_append_arena_status()
