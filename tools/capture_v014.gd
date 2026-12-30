extends Node

## Captura Costa V0.1.4. Uso:
## godot --path . --scene res://tools/capture_v014.tscn -- --out-dir=/ruta --shot=idle|run|jump|attack|face|soldier|winged|guardian|soul|herald|damage

const FRAMES_TO_WAIT := 90

var _out_dir: String = "/tmp"
var _shot: String = "idle"
var _frames_left: int = FRAMES_TO_WAIT
var _armed: bool = false
var _scene: Node
var _log: PackedStringArray = PackedStringArray()


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_args()
	args.append_array(OS.get_cmdline_user_args())
	for arg in args:
		if arg.begins_with("--out-dir="):
			_out_dir = arg.substr("--out-dir=".length())
		elif arg.begins_with("--shot="):
			_shot = arg.substr("--shot=".length())
	var packed: PackedScene = load("res://scenes/world/costa_apocalipsis_sala01.tscn")
	if packed == null:
		push_error("No se pudo cargar la Costa")
		get_tree().quit(1)
		return
	_scene = packed.instantiate()
	add_child(_scene)
	call_deferred("_place_shot")


func _place_shot() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().physics_frame
	var alia := _scene.get_node_or_null("World/AliaMarker") as AliaMarker
	var camera := _scene.get_node_or_null("World/FollowCamera") as Camera2D
	var target := Vector2(120, 304)
	match _shot:
		"soldier":
			target = Vector2(248, 304)
		"winged":
			target = Vector2(520, 304)
		"guardian":
			target = Vector2(1340, 304)
		"soul":
			target = Vector2(900, 304)
		"herald":
			target = Vector2(1788, 304)
			var arena := _scene.get_node_or_null("World/HeraldArena") as HeraldArena
			if arena != null:
				arena.activate()
				await get_tree().process_frame
				await get_tree().process_frame
				if arena.herald != null:
					arena.herald.global_position = Vector2(1888, 304)
					arena.herald.z_index = 8
		"run", "jump", "fall", "attack", "face", "damage":
			target = Vector2(140, 304)
		_:
			target = Vector2(120, 304)
	if alia != null:
		alia.global_position = target
		alia.velocity = Vector2.ZERO
	if camera != null:
		var cam_y := target.y - 28.0
		if _shot == "winged":
			cam_y = 210.0
		elif _shot == "soul":
			cam_y = 220.0
		camera.global_position = Vector2(target.x + 36.0, cam_y)
		if camera.has_method("reset_smoothing"):
			camera.reset_smoothing()
		camera.position_smoothing_enabled = false
		camera.zoom = Vector2(1.7, 1.7) if _shot != "herald" else Vector2(1.85, 1.85)
	await _drive_shot(alia)
	_armed = true


func _press_action(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	Input.action_press(action)


func _drive_shot(alia: AliaMarker) -> void:
	if alia == null:
		return
	match _shot:
		"run":
			_press_action("move_right")
			_frames_left = 50
		"face":
			_press_action("move_left")
			_frames_left = 40
		"jump":
			# El input sintético no dispara just_pressed. Se abre el buffer y se sostiene solo el ascenso.
			alia.set("_jump_buffer_timer", 0.12)
			Input.action_press("jump")
			for _i in 6:
				await get_tree().physics_frame
				if not alia.is_on_floor():
					break
			_log.append("jump_ready floor=%s vel=%s state=%s" % [str(alia.is_on_floor()), str(alia.velocity), alia.get_move_state_name()])
			_frames_left = 2
		"fall":
			alia.global_position = Vector2(alia.global_position.x, 250.0)
			alia.velocity = Vector2(0.0, 140.0)
			await get_tree().physics_frame
			await get_tree().physics_frame
			_log.append("fall_ready floor=%s vel=%s state=%s" % [str(alia.is_on_floor()), str(alia.velocity), alia.get_move_state_name()])
			_frames_left = 3
		"attack":
			if alia.combat != null:
				var started := alia.combat.try_light_attack()
				_log.append("attack_started=%s attacking=%s" % [str(started), str(alia.combat.is_attacking())])
			_frames_left = 3
		"damage":
			_frames_left = 10
		_:
			_frames_left = FRAMES_TO_WAIT


func _process(_delta: float) -> void:
	if not _armed:
		return
	if _shot == "damage" and _frames_left == 6:
		var alia := _scene.get_node_or_null("World/AliaMarker") as AliaMarker
		if alia != null and alia.health != null:
			var before := alia.health.current_health
			alia.health.apply_damage(8)
			alia.call("_on_damaged", 8, &"enemy")
			_log.append("damage before=%d after=%d state=%s" % [before, alia.health.current_health, alia.get_move_state_name()])
	if _shot == "jump" and _frames_left == 4:
		var jumper := _scene.get_node_or_null("World/AliaMarker") as AliaMarker
		if jumper != null:
			_log.append("jump_mid pos=%s floor=%s vel=%s" % [str(jumper.global_position), str(jumper.is_on_floor()), str(jumper.velocity)])
	_frames_left -= 1
	if _frames_left > 0:
		return
	_release_inputs()
	_collect_runtime_notes()
	var image: Image = get_viewport().get_texture().get_image()
	if image == null or _is_mostly_black(image):
		push_error("La captura está vacía o negra")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(_out_dir)
	var path := _out_dir.path_join("v014-%s.png" % _shot)
	var err := image.save_png(path)
	if err != OK:
		push_error("No se pudo guardar %s" % path)
		get_tree().quit(1)
		return
	var notes_path := _out_dir.path_join("v014-%s.txt" % _shot)
	var notes := FileAccess.open(notes_path, FileAccess.WRITE)
	if notes != null:
		notes.store_string("\n".join(_log))
	print("[screenshot] Guardado en ", path, " size=", image.get_width(), "x", image.get_height())
	for line in _log:
		print("[v014] ", line)
	get_tree().quit(0)


func _release_inputs() -> void:
	for action in ["move_right", "move_left", "jump", "attack_light"]:
		if Input.is_action_pressed(action):
			Input.action_release(action)


func _collect_runtime_notes() -> void:
	var alia := _scene.get_node_or_null("World/AliaMarker") as AliaMarker
	if alia != null:
		_log.append("alia_pos=%s on_floor=%s vel=%s facing=%s hp=%s" % [
			str(alia.global_position),
			str(alia.is_on_floor()),
			str(alia.velocity),
			str(alia.get_facing_sign()) if alia.has_method("get_facing_sign") else "?",
			str(alia.health.current_health) if alia.health != null else "?",
		])
		var presentation := alia.get_node_or_null("AliaPresentation") as AliaPresentation
		if presentation != null:
			_log.append("alia_recovery=%s state=%s pose=%s" % [
				str(presentation.uses_visual_recovery()),
				presentation.visual_state(),
				presentation.current_pose(),
			])
			var body := presentation.get_node_or_null("BodySprite") as Sprite2D
			if body != null and body.texture != null:
				_log.append("alia_tex=%s filter=%s flip=%s scale=%s" % [
					body.texture.get_class(),
					str(body.texture_filter),
					str(body.flip_h),
					str(body.scale),
				])
		var body_shape := alia.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if body_shape != null and body_shape.shape is RectangleShape2D:
			_log.append("alia_collision=%s" % str((body_shape.shape as RectangleShape2D).size))
	var seen: Dictionary = {}
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as EnemyBase
		if enemy == null or enemy.sprite == null:
			continue
		var tex := enemy.sprite.texture
		var region := ""
		if tex is AtlasTexture:
			region = str((tex as AtlasTexture).region)
		_log.append("enemy %s recovery=%s tex=%s region=%s body=%s" % [
			enemy.enemy_id,
			str(enemy.animation.uses_visual_recovery() if enemy.animation != null else false),
			tex.get_class() if tex != null else "none",
			region,
			str(enemy.stats.body_size) if enemy.stats != null else "?",
		])
		seen[enemy.enemy_id] = true
	_log.append("seen=%s" % str(seen.keys()))
	_log.append("version=%s stamp=%s" % [App.GAME_VERSION, BuildIdentity.display_text()])


func _is_mostly_black(image: Image) -> bool:
	var w := image.get_width()
	var h := image.get_height()
	if w <= 0 or h <= 0:
		return true
	var lit := 0
	var samples := 0
	for y in range(0, h, 8):
		for x in range(0, w, 8):
			var c := image.get_pixel(x, y)
			samples += 1
			if c.r + c.g + c.b > 0.08:
				lit += 1
	return lit < maxi(8, samples / 40)
