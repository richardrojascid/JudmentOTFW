class_name AnimationLab
extends Node2D

## Laboratorio de animación de ALIA. Controles en CONTROLS.md.

enum Mode { PREVIEW, LIVE }

const SCENE_PATH: String = "res://scenes/technical/animation_lab.tscn"
const FPS_LOG_PATH: String = "user://animation_lab_fps.csv"
const FLOOR_Y: float = 284.0
const HOME: Vector2 = Vector2(320, 284)
const SPEEDS: Array[float] = [0.1, 0.25, 0.5, 1.0, 1.5, 2.0]
const WINDS: Array[float] = [0.0, 0.5, 1.0, -1.0]
const CLIP_HITBOX: Dictionary = {
	"light_1": "LightHitbox", "light_2": "LightHitbox", "light_3": "LightHitbox", "counter": "LightHitbox",
	"heavy": "HeavyHitbox", "air": "AirHitbox", "down": "DownHitbox", "dash": "DashHitbox", "execute": "ExecuteHitbox",
}

@onready var world: Node2D = $World
@onready var alia: AliaMarker = $World/AliaMarker
@onready var status_label: Label = $UI/StatusLabel
@onready var detail_label: Label = $UI/DetailLabel
@onready var help_label: Label = $UI/HelpLabel

var presentation: AliaPresentation
var compare_alia: AliaMarker
var compare_presentation: AliaPresentation
var overlay: AnimationLabOverlay
var mode: Mode = Mode.PREVIEW
var clips: PackedStringArray = PackedStringArray()
var clip_index: int = 0
var compare_index: int = 0
var comparing: bool = false
var speed_index: int = 3
var paused: bool = false
var facing: float = 1.0
var wind_index: int = 0
var fps_samples: PackedFloat32Array = PackedFloat32Array()
var recording_fps: bool = false
var last_fps_report: String = ""
var phase_log: PackedStringArray = PackedStringArray()
var demo_name: String = ""

var _demo_steps: Array[Dictionary] = []
var _demo_time: float = 0.0
var _fps_timer: float = 0.0
var _held_actions: Array[String] = []


func _ready() -> void:
	# El texto se actualiza después de que la presentación elige el clip del fotograma.
	process_priority = 10
	clips = AliaAnimationLibrary.clip_ids()
	clip_index = maxi(clips.find("run"), 0)
	compare_index = maxi(clips.find("walk"), 0)
	_build_stage()
	presentation = alia.get_node("AliaPresentation") as AliaPresentation
	presentation.locomotion_phase_changed.connect(_on_phase_changed)
	presentation.wind_override = true
	alia.respawn_position = HOME
	alia.set("_respawn_pos", HOME)
	alia.marker_label.visible = false
	var packed: PackedScene = load("res://scenes/player/alia_marker.tscn") as PackedScene
	compare_alia = packed.instantiate() as AliaMarker
	compare_alia.name = "CompareAlia"
	world.add_child(compare_alia)
	compare_alia.remove_from_group("alia_marker")
	compare_alia.remove_from_group("player")
	compare_alia.marker_label.visible = false
	compare_alia.collision_layer = 0
	compare_alia.collision_mask = 0
	compare_alia.set_physics_process(false)
	compare_alia.set_process_unhandled_input(false)
	compare_alia.visible = false
	compare_presentation = compare_alia.get_node("AliaPresentation") as AliaPresentation
	compare_presentation.wind_override = true
	compare_presentation.paused = true
	overlay = AnimationLabOverlay.new()
	overlay.name = "Overlay"
	world.add_child(overlay)
	set_mode(Mode.PREVIEW)
	print("[AnimationLab] , . clip  P pausa  N/M fotograma  -/+ velocidad  O pivotes  H hitboxes  C comparar  Tab modo")


func _exit_tree() -> void:
	_release_actions()
	_set_time_scale(1.0)


func _build_stage() -> void:
	_add_block("Floor", Rect2(-40, FLOOR_Y, 720, 40))
	_add_block("WallLeft", Rect2(-20, -200, 20, 500))
	_add_block("WallRight", Rect2(640, -200, 20, 500))


func _add_block(block_name: String, rect: Rect2) -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.name = block_name
	body.collision_layer = 1
	body.position = rect.get_center()
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)
	world.add_child(body)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color(0.13, 0.11, 0.17))
	for x in range(0, 640, 32):
		draw_line(Vector2(x, 96), Vector2(x, FLOOR_Y), Color(1, 1, 1, 0.05))
	for y in range(int(FLOOR_Y), 96, -32):
		draw_line(Vector2(0, y), Vector2(640, y), Color(1, 1, 1, 0.05))
	draw_rect(Rect2(0, FLOOR_Y, 640, 76), Color(0.22, 0.18, 0.22))
	draw_line(Vector2(0, FLOOR_Y), Vector2(640, FLOOR_Y), Color(0.75, 0.6, 0.5), 1.0)


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	handle_key(key.physical_keycode)


func handle_key(code: Key) -> void:
	match code:
		KEY_PERIOD:
			select_clip(clip_index + 1)
		KEY_COMMA:
			select_clip(clip_index - 1)
		KEY_P:
			set_paused(not paused)
		KEY_N:
			step_frame(1)
		KEY_M:
			step_frame(-1)
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
			set_speed_index(speed_index + 1)
		KEY_MINUS, KEY_KP_SUBTRACT:
			set_speed_index(speed_index - 1)
		KEY_O:
			overlay.show_pivots = not overlay.show_pivots
		KEY_H:
			overlay.show_hitboxes = not overlay.show_hitboxes
		KEY_T:
			flip_facing()
		KEY_C:
			set_comparing(not comparing)
		KEY_V:
			select_compare(compare_index + 1)
		KEY_X:
			select_compare(compare_index - 1)
		KEY_TAB:
			set_mode(Mode.LIVE if mode == Mode.PREVIEW else Mode.PREVIEW)
		KEY_1:
			run_demo("jump")
		KEY_2:
			run_demo("double_jump")
		KEY_3:
			run_demo("land")
		KEY_4:
			run_demo("turn")
		KEY_5:
			run_demo("run")
		KEY_6:
			run_demo("dash")
		KEY_G:
			cycle_wind()
		KEY_I:
			toggle_fps_recording()
		KEY_R:
			reset_lab()
		KEY_F6:
			SceneRouter.change_scene("res://scenes/world/costa_apocalipsis_sala01.tscn")
	_refresh()


func current_clip() -> String:
	return clips[clip_index] if mode == Mode.PREVIEW else presentation.current_clip()


func speed() -> float:
	return SPEEDS[speed_index]


func set_mode(next: Mode) -> void:
	_stop_demo()
	mode = next
	paused = false
	alia.global_position = HOME
	alia.velocity = Vector2.ZERO
	if mode == Mode.PREVIEW:
		alia.set_physics_process(false)
		presentation.play_manual(clips[clip_index], facing)
	else:
		set_comparing(false)
		presentation.stop_manual()
		# Asienta el cuerpo en el suelo antes de que la presentación lea el estado.
		alia.velocity = Vector2(0, 60)
		alia.move_and_slide()
		alia.velocity = Vector2.ZERO
		presentation.reset_locomotion()
		alia.set_physics_process(true)
	_layout()
	_apply_playback()


func select_clip(index: int) -> void:
	clip_index = posmod(index, clips.size())
	if mode != Mode.PREVIEW:
		set_mode(Mode.PREVIEW)
	presentation.play_manual(clips[clip_index], facing)


func select_clip_id(id: String) -> void:
	var index: int = clips.find(id)
	if index >= 0:
		select_clip(index)


func select_compare(index: int) -> void:
	compare_index = posmod(index, clips.size())
	if not comparing:
		set_comparing(true)
	compare_presentation.play_manual(clips[compare_index], facing)


func set_comparing(value: bool) -> void:
	if value and mode != Mode.PREVIEW:
		set_mode(Mode.PREVIEW)
	comparing = value
	compare_alia.visible = value
	if value:
		compare_presentation.play_manual(clips[compare_index], facing)
		presentation.play_manual(clips[clip_index], facing)
	_layout()
	_apply_playback()


func _layout() -> void:
	if mode == Mode.PREVIEW:
		alia.global_position = HOME + Vector2(-80 if comparing else 0, 0)
	compare_alia.global_position = HOME + Vector2(80, 0)


func set_paused(value: bool) -> void:
	paused = value
	_apply_playback()


func set_speed_index(index: int) -> void:
	speed_index = clampi(index, 0, SPEEDS.size() - 1)
	_apply_playback()


func _apply_playback() -> void:
	if mode == Mode.PREVIEW:
		_set_time_scale(1.0)
		presentation.playback_speed = speed()
		presentation.paused = paused
	else:
		_set_time_scale(speed())
		presentation.playback_speed = 1.0
		presentation.paused = paused
		alia.set_physics_process(not paused)
	compare_presentation.playback_speed = speed()
	compare_presentation.paused = paused or not comparing


func _set_time_scale(value: float) -> void:
	CombatFeedback.base_time_scale = value
	Engine.time_scale = value


func step_frame(direction: int) -> void:
	set_paused(true)
	if mode == Mode.PREVIEW:
		presentation.step_frame(direction)
		if comparing:
			compare_presentation.step_frame(direction)
		return
	# En modo en vivo solo se avanza: un paso de física de 1/60 s.
	if direction > 0:
		alia._physics_process(1.0 / 60.0)
		presentation.paused = false
		presentation._process(1.0 / 60.0)
		presentation.paused = true


func flip_facing() -> void:
	facing = -facing
	if mode == Mode.PREVIEW:
		presentation.set_manual_facing(facing)
		if comparing:
			compare_presentation.set_manual_facing(facing)
	else:
		alia.set("_facing", facing)


func cycle_wind() -> void:
	wind_index = (wind_index + 1) % WINDS.size()
	presentation.secondary.wind = Vector2(WINDS[wind_index], 0.0)
	compare_presentation.secondary.wind = presentation.secondary.wind


func reset_lab() -> void:
	speed_index = 3
	facing = 1.0
	wind_index = WINDS.size() - 1
	cycle_wind()
	set_comparing(false)
	phase_log.clear()
	set_mode(mode)


# --- Pruebas guionadas sobre el controlador real ---

func run_demo(demo: String) -> void:
	var keep_speed: int = speed_index
	set_mode(Mode.LIVE)
	set_speed_index(keep_speed)
	phase_log.clear()
	demo_name = demo
	alia.scripted_input_enabled = true
	alia.scripted_axis = 0.0
	alia.set("_facing", facing)
	_demo_time = 0.0
	var f: float = facing
	match demo:
		"jump":
			_demo_steps = [_step(0.3, "jump", 0.32)]
		"double_jump":
			_demo_steps = [_step(0.3, "jump", 0.25), _step(0.62, "jump", 0.28)]
		"land":
			alia.global_position = HOME + Vector2(0, -150)
			_demo_steps = [_step(1.2, "end", 0.0)]
		"turn":
			alia.global_position = HOME + Vector2(-60 * f, 0)
			_demo_steps = [_step(0.3, "move", 0.7, f), _step(1.0, "move", 0.7, -f)]
		"run":
			alia.global_position = HOME + Vector2(-120 * f, 0)
			_demo_steps = [_step(0.3, "move", 0.8, 0.7 * f), _step(1.1, "move", 1.0, f)]
		"dash":
			alia.global_position = HOME + Vector2(-60 * f, 0)
			_demo_steps = [_step(0.3, "dash", 0.05)]
	_demo_steps.append(_step(_demo_end() + 1.2, "end", 0.0))


func _step(at: float, action: String, hold: float, axis: float = 0.0) -> Dictionary:
	return {"at": at, "action": action, "hold": hold, "axis": axis, "started": false, "done": false}


func _demo_end() -> float:
	var end: float = 0.0
	for step: Dictionary in _demo_steps:
		end = maxf(end, float(step["at"]) + float(step["hold"]))
	return end


func _physics_process(delta: float) -> void:
	if demo_name == "" or paused:
		return
	_demo_time += delta
	var axis: float = 0.0
	for step: Dictionary in _demo_steps:
		if bool(step["done"]) or _demo_time < float(step["at"]):
			continue
		var action: String = step["action"]
		if action == "end":
			_stop_demo()
			return
		if not bool(step["started"]):
			step["started"] = true
			if action != "move":
				Input.action_press(action)
				_held_actions.append(action)
		if _demo_time >= float(step["at"]) + float(step["hold"]):
			step["done"] = true
			if action != "move":
				Input.action_release(action)
				_held_actions.erase(action)
		elif action == "move":
			axis = float(step["axis"])
	alia.scripted_axis = axis


func _release_actions() -> void:
	for action: String in _held_actions:
		Input.action_release(action)
	_held_actions.clear()


func _stop_demo() -> void:
	_release_actions()
	_demo_steps.clear()
	demo_name = ""
	if alia != null:
		alia.scripted_input_enabled = false
		alia.scripted_axis = 0.0


func _on_phase_changed(_previous: String, current: String) -> void:
	if mode != Mode.LIVE:
		return
	phase_log.append(current)
	if phase_log.size() > 8:
		phase_log.remove_at(0)


# --- Registro de FPS ---

func toggle_fps_recording() -> void:
	if recording_fps:
		stop_fps_recording()
	else:
		fps_samples.clear()
		_fps_timer = 0.0
		recording_fps = true


func sample_fps(value: float) -> void:
	fps_samples.append(value)


func stop_fps_recording(path: String = FPS_LOG_PATH) -> String:
	recording_fps = false
	if fps_samples.is_empty():
		sample_fps(Engine.get_frames_per_second())
	var low: float = fps_samples[0]
	var high: float = fps_samples[0]
	var total: float = 0.0
	var lines: PackedStringArray = PackedStringArray(["muestra,fps"])
	for i in fps_samples.size():
		var value: float = fps_samples[i]
		low = minf(low, value)
		high = maxf(high, value)
		total += value
		lines.append("%d,%.1f" % [i, value])
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string("\n".join(lines) + "\n")
		file.close()
	last_fps_report = "FPS media %.1f  min %.0f  max %.0f  (%d muestras)" % [total / fps_samples.size(), low, high, fps_samples.size()]
	print("[AnimationLab] %s -> %s" % [last_fps_report, ProjectSettings.globalize_path(path)])
	return last_fps_report


# --- Interfaz ---

func _process(delta: float) -> void:
	if recording_fps:
		_fps_timer += delta / maxf(Engine.time_scale, 0.01)
		if _fps_timer >= 0.5:
			_fps_timer = 0.0
			sample_fps(Engine.get_frames_per_second())
	_refresh()


func _refresh() -> void:
	if overlay == null:
		return
	var clip: String = current_clip()
	var fps_text: String = "REC %d" % fps_samples.size() if recording_fps else last_fps_report
	status_label.text = "AnimationLab  [%s]  %s  x%.2f  %s  FPS %d  %s" % [
		"vista previa" if mode == Mode.PREVIEW else "en vivo",
		"pausa" if paused else "reproduciendo", speed(),
		"->" if _shown_facing() > 0.0 else "<-", Engine.get_frames_per_second(), fps_text]
	var lines: PackedStringArray = PackedStringArray()
	var prefix: String = "%d/%d " % [clip_index + 1, clips.size()] if mode == Mode.PREVIEW else ""
	lines.append("A: %s%s" % [prefix, _describe(presentation, clip)])
	if comparing:
		lines.append("B: %s" % _describe(compare_presentation, clips[compare_index]))
	if mode == Mode.LIVE:
		lines.append("vel (%.0f, %.0f)  estado %s  prueba %s" % [alia.velocity.x, alia.velocity.y, alia.get_move_state_name(), demo_name if demo_name != "" else "-"])
		lines.append("fases: " + " > ".join(phase_log))
	var hair: Vector2 = presentation.secondary.offset("hair")
	var cloth: Vector2 = presentation.secondary.offset("cloth")
	lines.append("secundario (preparado): resp %.1f  cabello (%.1f, %.1f)  ropa (%.1f, %.1f)  viento %.1f" % [
		presentation.secondary.offset("breath").y, hair.x, hair.y, cloth.x, cloth.y, WINDS[wind_index]])
	detail_label.text = "\n".join(lines)
	help_label.text = ", . clip   P pausa   N/M fotograma   -/+ velocidad   T girar   O pivotes   H hitboxes   C comparar   X/V clip B\nTab vista/en vivo   1 salto  2 doble  3 aterrizaje  4 giro  5 carrera  6 dash   G viento   I FPS   R reinicio   F6 Costa"
	_refresh_overlay()


func _shown_facing() -> float:
	return facing if mode == Mode.PREVIEW else alia.get_facing_sign()


func _describe(view: AliaPresentation, clip: String) -> String:
	return "%s (%s)  [%s]  fotograma %d/%d  pose %s" % [
		AliaAnimationLibrary.label(clip), clip, AliaAnimationLibrary.source_label(clip),
		view.current_frame() + 1, AliaAnimationLibrary.frame_count(clip), view.current_pose()]


func _refresh_overlay() -> void:
	overlay.clear()
	_collect(alia, presentation, current_clip(), _shown_facing())
	if comparing:
		_collect(compare_alia, compare_presentation, clips[compare_index], facing)
	overlay.queue_redraw()


func _collect(body: AliaMarker, view: AliaPresentation, clip: String, dir: float) -> void:
	var origin: Vector2 = body.global_position
	overlay.pivots.append(origin)
	var points: Dictionary = view.rig.anchor_points()
	for layer: String in ["wings", "hair_back", "cloth_front", "head", "weapon"]:
		var point: Vector2 = points.get(layer, Vector2.ZERO)
		overlay.anchors.append(origin + point)
	if not overlay.show_hitboxes:
		return
	overlay.add_box(_shape_rect(body.get_node("CollisionShape2D") as CollisionShape2D), Color(0.3, 0.7, 1.0))
	overlay.add_box(_shape_rect(body.get_node("HurtboxComponent/HurtboxShape") as CollisionShape2D), Color(0.3, 1.0, 0.4))
	var boxes: Node = body.get_node("AliaCombat/AttackHitboxes")
	for child: Node in boxes.get_children():
		var hitbox: HitboxComponent = child as HitboxComponent
		if hitbox == null:
			continue
		var rect: Rect2 = _shape_rect(hitbox.get_node("CollisionShape2D") as CollisionShape2D)
		if mode == Mode.PREVIEW:
			if str(CLIP_HITBOX.get(clip, "")) != str(hitbox.name):
				continue
			var center_x: float = origin.x + absf(hitbox.position.x) * dir
			rect.position.x = center_x - rect.size.x * 0.5
			overlay.add_box(rect, Color(1.0, 0.35, 0.3))
		elif hitbox.active:
			overlay.add_box(rect, Color(1.0, 0.35, 0.3))


func _shape_rect(shape: CollisionShape2D) -> Rect2:
	var size: Vector2 = (shape.shape as RectangleShape2D).size
	return Rect2(shape.global_position - size * 0.5, size)
