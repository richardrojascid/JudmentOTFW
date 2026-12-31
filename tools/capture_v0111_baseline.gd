extends Node

## Captura de baseline y de después V0.1.11.
## Uso:
## godot --path . --scene res://tools/capture_v0111_baseline.tscn -- --isolated-save --out-dir=/ruta --shot=costa|alia_idle|alia_turn|combat|arena|approach|crystal|flame --prefix=v0111-baseline

const SETTLE_FRAMES := 48

var _out_dir: String = "/tmp"
var _shot: String = "costa"
var _prefix: String = "v0111-baseline"
var _frames_left: int = SETTLE_FRAMES
var _armed: bool = false
var _scene: Node
var _log: PackedStringArray = PackedStringArray()
var _turning: bool = false
var _arena_wait: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args: PackedStringArray = OS.get_cmdline_args()
	args.append_array(OS.get_cmdline_user_args())
	for arg: String in args:
		if arg.begins_with("--out-dir="):
			_out_dir = arg.substr("--out-dir=".length())
		elif arg.begins_with("--shot="):
			_shot = arg.substr("--shot=".length())
		elif arg.begins_with("--prefix="):
			_prefix = arg.substr("--prefix=".length())
	if _shot == "crystal" or _shot == "flame":
		var save := SaveManager.read_save(0)
		save.herald_defeated = true
		save.boss_defeated = true
		save.crystal_pending = _shot == "crystal"
		save.crystal_collected = _shot == "flame"
		save.ability_unlocked = _shot == "flame"
		SaveManager.write_save(save)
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
	var camera := _scene.get_node_or_null("World/FollowCamera") as FollowCamera
	var target := Vector2(200, 304)
	match _shot:
		"alia_idle":
			target = Vector2(140, 304)
		"alia_turn":
			# Centro de la vista: el giro entero queda dentro del encuadre.
			target = Vector2(520, 304)
		"combat":
			target = Vector2(248, 304)
		"arena":
			target = Vector2(1788, 304)
		"approach":
			target = Vector2(1680, 304)
		"crystal":
			target = Vector2(1840, 304)
		"flame":
			# Mira a la izquierda: el proyectil cruza suelo libre y no tapa el alma.
			target = Vector2(1868, 304)
		_:
			target = Vector2(200, 304)
	if alia != null:
		alia.global_position = target
		alia.velocity = Vector2.ZERO
		for _settle in 24:
			await get_tree().physics_frame
			if alia.is_on_floor():
				break
		alia.velocity = Vector2.ZERO
	if camera != null:
		camera.snap_to_target()
	if _shot == "alia_turn":
		_hide_normal_enemies()
	if _shot == "arena":
		var arena := _scene.get_node_or_null("World/HeraldArena") as HeraldArena
		if alia != null and alia.hurtbox != null:
			alia.hurtbox.set_invulnerable(true)
		if arena != null:
			arena.activate()
			for _wait in 90:
				await get_tree().physics_frame
				if camera != null:
					camera.step(1.0 / 60.0)
			if arena.herald != null:
				_log.append("herald_pos=%s" % str(arena.herald.global_position))
				if arena.herald.combat != null and arena.herald.combat.telegraph_view != null:
					arena.herald.combat.vulnerable = true
					arena.herald.combat.telegraph_view.show_vulnerability()
					await get_tree().physics_frame
					_log.append("vulnerability_open=%s" % str(arena.herald.combat.telegraph_view.vulnerability_open))
	if _shot == "approach":
		var approach_cam := _scene.get_node_or_null("World/FollowCamera") as FollowCamera
		if approach_cam != null:
			approach_cam.begin_approach()
			for _wait in 80:
				approach_cam.step(1.0 / 60.0)
				await get_tree().physics_frame
			_log.append("approach_mode=%s zoom=%s" % [approach_cam.camera_mode_name(), str(approach_cam.zoom)])
	if _shot == "crystal" or _shot == "flame":
		var arena_reward := _scene.get_node_or_null("World/HeraldArena") as HeraldArena
		if arena_reward != null:
			arena_reward.call("_restore_unclaimed_reward")
		for _wait in 12:
			await get_tree().physics_frame
		var crystal := _scene.get_node_or_null("World/AbyssFireCrystal") as Node2D
		if crystal != null:
			_log.append("crystal_pos=%s" % str(crystal.global_position))
		if _shot == "flame" and alia != null:
			alia.set("_facing", -1.0)
			var flame := alia.get_node_or_null("AbyssFlame") as AbyssFlame
			if flame != null:
				if alia.energy != null:
					alia.energy.current_energy = alia.energy.max_energy
				flame.try_fire(alia)
			# Captura inmediata: el proyectil tiene que verse entero junto a ALIA.
			_frames_left = 1
			_log.append("flame_armed=true")
	if _shot == "flame":
		_frames_left = 1
	elif _shot == "alia_turn" and alia != null:
		alia.set("_facing", 1.0)
		# El rasterizador puede saltarse el giro de 160 ms en un solo fotograma.
		# Se ralentiza el tiempo solo para esta captura y se pausa a mitad del giro.
		Engine.time_scale = 0.15
		Input.action_press("move_left")
		_turning = true
		var turn_presentation := alia.get_node_or_null("AliaPresentation") as AliaPresentation
		var caught_turn := false
		for _wait_turn in 120:
			await get_tree().process_frame
			# El giro dura poco: se congela en cuanto pasa de la mitad y ALIA sigue centrada.
			if alia.global_position.x < 480.0:
				alia.global_position.x = 480.0
				alia.velocity.x = 0.0
			_follow_turn_camera()
			if turn_presentation != null and turn_presentation.turn != null and turn_presentation.turn.is_turning() and turn_presentation.turn.progress >= 0.42:
				caught_turn = true
				break
		Input.action_release("move_left")
		alia.velocity = Vector2.ZERO
		if alia.global_position.x < 480.0:
			alia.global_position.x = 520.0
		get_tree().paused = true
		_follow_turn_camera()
		_log.append("alia_turn_caught=%s" % str(caught_turn))
		_frames_left = 1
	elif _shot == "combat" and alia != null and alia.combat != null:
		alia.combat.try_light_attack()
		_frames_left = 8
	else:
		_frames_left = SETTLE_FRAMES
	_collect_runtime_notes()
	if _prefix.begins_with("v0111-after") or _prefix.begins_with("v0111-clean"):
		var overlay := _scene.get_node_or_null("UI/FpsOverlay") as CanvasLayer
		if overlay != null:
			overlay.visible = false
	_armed = true


func _process(_delta: float) -> void:
	if not _armed:
		return
	_frames_left -= 1
	if _frames_left > 0:
		if _shot == "arena":
			_keep_vulnerability_visible()
		if _shot == "alia_turn":
			_follow_turn_camera()
		return
	if _shot == "arena" and _arena_shot_blocked() and _arena_wait < 90:
		_arena_wait += 1
		_keep_vulnerability_visible()
		return
	if _turning:
		Input.action_release("move_left")
		_turning = false
		_follow_turn_camera()
		var turning_alia := _scene.get_node_or_null("World/AliaMarker") as AliaMarker
		if turning_alia != null:
			var presentation := turning_alia.get_node_or_null("AliaPresentation") as AliaPresentation
			var turn_state := ""
			var turn_progress := -1.0
			if presentation != null and presentation.turn != null:
				turn_state = presentation.turn.state
				turn_progress = presentation.turn.progress
			var turning_now := false
			if presentation != null and presentation.turn != null:
				turning_now = presentation.turn.is_turning()
			_log.append("alia_turn_facing=%s pos=%s turn=%s progress=%s turning=%s" % [str(turning_alia.get_facing_sign()), str(turning_alia.global_position), turn_state, str(turn_progress), str(turning_now)])
	if _shot == "flame":
		var bolts: Array[Node] = get_tree().get_nodes_in_group("abyss_flame")
		_log.append("flame_bolts=%d" % bolts.size())
		if not bolts.is_empty() and bolts[0] is AbyssFlameBolt:
			var bolt := bolts[0] as AbyssFlameBolt
			var flame_sprite := bolt.get_node_or_null("FlameSprite") as Sprite2D
			_log.append("flame_pos=%s dir=%s flip=%s" % [str(bolt.global_position), str(bolt.direction), str(flame_sprite.flip_h if flame_sprite != null else false)])
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	if image == null or _is_mostly_black(image):
		push_error("La captura está vacía o negra")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(_out_dir)
	var path := _out_dir.path_join("%s-%s.png" % [_prefix, _shot])
	var err := image.save_png(path)
	if err != OK:
		push_error("No se pudo guardar %s" % path)
		get_tree().quit(1)
		return
	_save_alia_crop(image)
	var notes_path := _out_dir.path_join("%s-%s.txt" % [_prefix, _shot])
	var notes := FileAccess.open(notes_path, FileAccess.WRITE)
	if notes != null:
		notes.store_string("\n".join(_log))
	print("[screenshot] Guardado en ", path, " size=", image.get_width(), "x", image.get_height())
	for line in _log:
		print("[v0111-baseline] ", line)
	get_tree().quit(0)


func _save_alia_crop(image: Image) -> void:
	var alia := _scene.get_node_or_null("World/AliaMarker") as AliaMarker
	var camera := _scene.get_node_or_null("World/FollowCamera") as Camera2D
	if alia == null or camera == null:
		return
	var view: Vector2 = get_viewport().get_visible_rect().size
	var zoom: float = camera.zoom.x
	var screen: Vector2 = (alia.global_position - camera.get_screen_center_position()) * zoom + view * 0.5
	var scale_x: float = float(image.get_width()) / maxf(view.x, 1.0)
	var scale_y: float = float(image.get_height()) / maxf(view.y, 1.0)
	screen = Vector2(screen.x * scale_x, screen.y * scale_y)
	var half_w: int = int(90.0 * scale_x)
	var half_h: int = int(120.0 * scale_y)
	var x0: int = clampi(int(screen.x) - half_w, 0, image.get_width() - 1)
	var y0: int = clampi(int(screen.y) - half_h, 0, image.get_height() - 1)
	var x1: int = clampi(int(screen.x) + half_w, 1, image.get_width())
	var y1: int = clampi(int(screen.y) + int(24.0 * scale_y), 1, image.get_height())
	var crop: Image = image.get_region(Rect2i(x0, y0, maxi(1, x1 - x0), maxi(1, y1 - y0)))
	var scaled: Image = crop.duplicate()
	scaled.resize(crop.get_width() * 3, crop.get_height() * 3, Image.INTERPOLATE_NEAREST)
	var crop_path := _out_dir.path_join("%s-%s-alia-x3.png" % [_prefix, _shot])
	scaled.save_png(crop_path)
	_log.append("alia_crop=%s screen=%s" % [crop_path, str(screen)])


func _hide_normal_enemies() -> void:
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as EnemyBase
		if enemy == null or (enemy.stats != null and enemy.stats.is_miniboss):
			continue
		enemy.visible = false
		enemy.set_physics_process(false)


func _follow_turn_camera() -> void:
	var camera := _scene.get_node_or_null("World/FollowCamera") as FollowCamera
	if camera != null:
		camera.snap_to_target()


func _keep_vulnerability_visible() -> void:
	var arena := _scene.get_node_or_null("World/HeraldArena") as HeraldArena
	if arena == null or arena.herald == null or arena.herald.combat == null:
		return
	if arena.herald.combat.telegraph_view == null:
		return
	arena.herald.combat.vulnerable = true
	arena.herald.combat.telegraph_view.show_vulnerability()


func _arena_shot_blocked() -> bool:
	# Espera a que el golpe y sus partículas no tapen a ALIA ni la señal de la ventana.
	if get_tree().get_nodes_in_group("impact_feedback").size() > 0:
		return true
	var host := _scene.get_node_or_null("CombatVfxHost")
	if host != null and host.get_child_count() > 0:
		return true
	var alia := _scene.get_node_or_null("World/AliaMarker") as AliaMarker
	if alia != null:
		var presentation := alia.get_node_or_null("AliaPresentation") as AliaPresentation
		if presentation != null and presentation.visual_state() == "hurt":
			return true
	return false


func _collect_runtime_notes() -> void:
	var view := get_viewport()
	var window: Window = get_tree().root
	_log.append("commit=%s version=%s stamp=%s" % [BuildIdentity.commit, App.GAME_VERSION, BuildIdentity.display_text()])
	_log.append("renderer=%s method=%s" % [RenderingServer.get_current_rendering_driver_name(), str(ProjectSettings.get_setting("rendering/renderer/rendering_method"))])
	_log.append("viewport=%sx%s window=%sx%s" % [view.get_visible_rect().size.x, view.get_visible_rect().size.y, window.size.x, window.size.y])
	_log.append("stretch_mode=%s stretch_scale=%s" % [str(window.content_scale_mode), str(window.content_scale_stretch)])
	_log.append("profile=%s hd=%s" % [SettingsManager.current_profile_id, str(SettingsManager.is_high_res_render())])
	_log.append("snap_2d=%s/%s default_filter=%s" % [
		str(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_transforms_to_pixel")),
		str(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_vertices_to_pixel")),
		str(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter")),
	])
	var camera := _scene.get_node_or_null("World/FollowCamera") as FollowCamera
	if camera != null:
		_log.append("camera_pos=%s zoom=%s framing=%s sector=%s" % [str(camera.global_position), str(camera.zoom), str(camera.current_framing()), str(camera.sector)])
		var lights: Array[Node] = _scene.find_children("*", "PointLight2D", true, false)
		_log.append("point_lights=%d" % lights.size())
		var shaders: Array[Node] = _scene.find_children("*", "CanvasItem", true, false)
		var shader_count: int = 0
		for node: Node in shaders:
			var item: CanvasItem = node as CanvasItem
			if item != null and item.material is ShaderMaterial:
				shader_count += 1
		_log.append("shader_materials=%d" % shader_count)
	var alia := _scene.get_node_or_null("World/AliaMarker") as AliaMarker
	if alia != null:
		_log.append("alia_pos=%s facing=%s floor=%s" % [str(alia.global_position), str(alia.get_facing_sign()), str(alia.is_on_floor())])
		var presentation := alia.get_node_or_null("AliaPresentation") as AliaPresentation
		if presentation != null:
			_log.append("alia_pose=%s state=%s recovery=%s" % [presentation.current_pose(), presentation.visual_state(), str(presentation.uses_visual_recovery())])
			var body := presentation.get_node_or_null("BodySprite") as Sprite2D
			if body != null:
				_log.append("alia_filter=%s scale=%s flip=%s" % [str(body.texture_filter), str(body.scale), str(body.flip_h)])
	_log.append("alia_atlas=%s" % VisualRecoveryCatalog.data().get("alia", {}).get("atlas", ""))
	_log.append("herald_idle=res://assets/combat_hotfix_v0141/herald_of_the_abyss_idle.png")
	_log.append("shot=%s" % _shot)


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
