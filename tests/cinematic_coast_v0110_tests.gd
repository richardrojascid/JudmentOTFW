class_name CinematicCoastV0110Tests
extends CombatExpressiveV019Tests

## Aceptación de V0.1.10 (paquete V0.1.6): cámara continua, límites del mapa,
## Costa en cinco planos y alcance de J y de la ejecución.

## Puntos donde la cámara de V0.1.9 saltaba más de 100 px en un cuadro.
const CUT_POINTS: Array[float] = [285.0, 1505.0, 1625.0]
const MAX_STEP: float = 7.5
const MAX_ZOOM_STEP: float = 0.0015
const PLATFORMS_V019: Array = [[4, 17, 6], [14, 14, 5], [22, 16, 6], [32, 13, 5], [40, 15, 4], [48, 12, 7], [58, 15, 5], [66, 11, 6], [74, 14, 8], [84, 16, 5], [28, 10, 3], [52, 9, 3], [70, 8, 4], [96, 15, 6], [111, 16, 5], [115, 15, 6], [118, 16, 4]]

var _cam: FollowCamera
var _stage: CinematicCoastStage
var _prev: Vector2
var _prev_zoom: float
var _prev_mid: float
var _worst: float
var _worst_zoom: float
var _worst_parallax: float
var _same_camera: bool
var _states: Dictionary = {}
var _sector_changes: int = 0


func run(host: Node, assert_fn: Callable) -> void:
	runner = host
	check = assert_fn
	CombatFeedback.hitstop_scale = 0.0
	var shake_before: bool = CombatFeedback.shake_enabled
	CombatFeedback.shake_enabled = false
	_test_coast_assets()
	await _test_crossings()
	await _test_camera_model()
	await _test_map_bounds()
	await _test_stage()
	await _test_reach()
	CombatFeedback.shake_enabled = shake_before
	CombatFeedback.hitstop_scale = 1.0
	SettingsManager.reduce_camera_motion = false
	SaveManager.end_isolation()
	SaveManager.delete_save(0)
	Bestiary.reload_from_save()
	JudgmentSystem.load_from_save()


func _ok(condition: bool, message: String) -> void:
	check.call(condition, "V0.1.10: " + message)


func _open_empty() -> void:
	await _open()
	_keep_only(null)
	_cam = _room.follow_camera
	_stage = _room.depth_stage as CinematicCoastStage
	_room.herald_arena.set_physics_process(false)
	_alia_ref.scripted_input_enabled = true


func _place(x: float, y: float = 318.0) -> void:
	_put(x, y)
	_alia_ref.scripted_axis = 0.0
	await _wait(4)
	_cam.snap_to_target()
	_stage.sync_planes()
	_reset_track()


func _reset_track() -> void:
	_prev = _cam.get_screen_center_position()
	_prev_zoom = _cam.zoom.x
	_prev_mid = _stage.mid_layer.position.x
	_worst = 0.0
	_worst_zoom = 0.0
	_worst_parallax = 0.0
	_same_camera = true
	_states.clear()


func _track() -> void:
	await runner.get_tree().physics_frame
	_stage.sync_planes()
	var now: Vector2 = _cam.get_screen_center_position()
	_worst = maxf(_worst, now.distance_to(_prev))
	_worst_zoom = maxf(_worst_zoom, absf(_cam.zoom.x - _prev_zoom))
	var expected: float = (now.x - _prev.x) * (1.0 - CinematicCoastStage.MID_FACTOR)
	_worst_parallax = maxf(_worst_parallax, absf(_stage.mid_layer.position.x - _prev_mid - expected))
	_same_camera = _same_camera and runner.get_viewport().get_camera_2d() == _cam
	_prev = now
	_prev_zoom = _cam.zoom.x
	_prev_mid = _stage.mid_layer.position.x
	_states[_alia_ref.get_move_state_name()] = true


func _track_for(frames: int) -> void:
	for _i in frames:
		await _track()


func _cross(at: float, dir: float, mode: String) -> bool:
	var goal: float = at + dir * 70.0
	_alia_ref.scripted_axis = dir * (0.8 if mode == "walk" else 1.0)
	var acted: bool = false
	var hold: int = 0
	for _i in 240:
		if (_alia_ref.global_position.x - goal) * dir >= 0.0:
			break
		if hold == 0 and not acted and absf(_alia_ref.global_position.x - at) < 30.0:
			acted = true
			if mode == "jump":
				Input.action_press("jump")
				hold = 14
			elif mode == "dash":
				_alia_ref.set("_dash_cooldown_timer", 0.0)
				Input.action_press("dash")
				hold = 2
		elif hold == 0 and _alia_ref.is_on_wall() and _alia_ref.is_on_floor():
			Input.action_press("jump")
			hold = 14
		if hold > 0:
			hold -= 1
			if hold == 0:
				Input.action_release("jump")
				Input.action_release("dash")
		await _track()
	Input.action_release("jump")
	Input.action_release("dash")
	return (_alia_ref.global_position.x - at) * dir > 0.0


func _test_crossings() -> void:
	await _open_empty()
	_fast(true)
	_cam.sector_changed.connect(func(_s: StringName) -> void: _sector_changes += 1)
	for at: float in CUT_POINTS:
		var times: int = 20 if at == CUT_POINTS[0] else 5
		await _place(at - 40.0)
		var snaps: int = _cam.snap_count
		for mode: String in ["walk", "run", "jump", "dash"]:
			_reset_track()
			var crossed: int = 0
			for i in times * 2:
				if await _cross(at, 1.0 if i % 2 == 0 else -1.0, mode):
					crossed += 1
			var acted: bool = (mode != "jump" or _states.has("AIR")) and (mode != "dash" or _states.has("DASH"))
			_ok(crossed == times * 2 and acted and _worst <= MAX_STEP and _worst_zoom <= MAX_ZOOM_STEP and _same_camera, "x=%.0f %s: %d cruces por sentido, paso máximo %.2f px" % [at, mode, times, _worst])
			_ok(_worst_parallax < 0.05, "x=%.0f %s: el parallax acompaña a la cámara" % [at, mode])
		_ok(_cam.snap_count == snaps, "x=%.0f: el suavizado no se reinicia" % at)
	# Oscilar sobre la frontera del sector y detenerse.
	await _place(290.0)
	_sector_changes = 0
	for i in 16:
		_alia_ref.scripted_axis = 1.0 if i % 2 == 0 else -1.0
		await _track_for(10)
	_alia_ref.scripted_axis = 0.0
	await _track_for(150)
	_ok(_sector_changes <= 1 and _worst <= MAX_STEP and _cam.current_framing() == &"follow", "oscilar en la frontera no redispara el sector (%d cambios)" % _sector_changes)
	_ok(_cam.shown_velocity.length() < 1.0 and is_equal_approx(_cam.zoom.x, 1.0), "al detenerse la cámara reposa con zoom 1")
	# Recorrido completo.
	await _place(100.0)
	_alia_ref.scripted_axis = 1.0
	var hold: int = 0
	for _i in 1100:
		if hold == 0 and _alia_ref.is_on_wall():
			Input.action_press("jump")
			hold = 16
		elif hold > 0:
			hold -= 1
			if hold == 0:
				Input.action_release("jump")
		await _track()
		if _alia_ref.global_position.x > 1950.0:
			break
	Input.action_release("jump")
	_ok(_alia_ref.global_position.x > 1950.0 and _worst <= MAX_STEP and _worst_zoom == 0.0, "recorrido completo sin saltos ni cambios de zoom (%.2f px)" % _worst)
	await _close()


func _test_camera_model() -> void:
	await _open_empty()
	_ok(not _cam.position_smoothing_enabled and _room.find_children("*", "Camera2D", true, false).size() == 1, "una sola cámara y un solo suavizado")
	await _place(700.0)
	_alia_ref.set_physics_process(false)
	_cam.set_physics_process(false)
	# Independencia de FPS.
	var results: Array[float] = []
	for fps: int in [30, 60, 144]:
		_alia_ref.global_position = Vector2(700, 320)
		_alia_ref.velocity = Vector2.ZERO
		_alia_ref.set("_facing", 1.0)
		_cam.snap_to_target()
		_alia_ref.velocity = Vector2(140, 0)
		for _i in fps:
			_alia_ref.global_position.x += 140.0 / fps
			_cam.step(1.0 / fps)
		results.append(_cam.shown_position.x)
	_ok(absf(results[0] - results[2]) < 3.0 and absf(results[1] - results[2]) < 2.0, "misma trayectoria a 30, 60 y 144 fps (%.1f, %.1f, %.1f)" % results)
	_ok(_cam.shown_position.x > _alia_ref.global_position.x, "al correr la cámara mira por delante de ALIA")
	# Giro.
	var before: float = _cam.debug_snapshot()["look_ahead"]
	_alia_ref.set("_facing", -1.0)
	_alia_ref.velocity = Vector2(-140, 0)
	_cam.step(1.0 / 60.0)
	var after: float = _cam.debug_snapshot()["look_ahead"]
	_ok(before > 20.0 and after > 0.0 and absf(after - before) < 1.5, "girar no invierte la anticipación de golpe")
	_alia_ref.velocity = Vector2.ZERO
	# Límites bruscos pedidos desde fuera.
	_cam.snap_to_target()
	var start: Vector2 = _cam.shown_position
	_cam.apply_zone_limits(0, 0, 900, 360)
	_cam.step(1.0 / 60.0)
	_ok(_cam.shown_position.distance_to(start) < 1.0, "un cambio brusco de límites se recorre suavemente")
	_cam.apply_zone_limits(0, 0, 360, 360)
	for _i in 240:
		_cam.step(1.0 / 60.0)
	_ok(absf(_cam.shown_position.x - _alia_ref.global_position.x) <= 241.0, "límites más estrechos que la vista no sacan a ALIA del encuadre")
	_cam.reset_zone_tuning()
	# Mezcla de sectores.
	var zones: Array[Node] = runner.get_tree().get_nodes_in_group("camera_zone")
	var covered: bool = true
	var jump: float = 0.0
	var last: float = -1.0
	for x in range(0, 2048, 2):
		var total: float = 0.0
		for z: Node in zones:
			total += (z as CameraZone).weight_at(x)
		covered = covered and total > 0.98
		var w: float = (zones[0] as CameraZone).weight_at(x)
		if last >= 0.0:
			jump = maxf(jump, absf(w - last))
		last = w
	_ok(covered and jump < 0.03, "los sectores cubren todo el mapa y se mezclan sin saltos")
	# Zona muerta vertical en un mundo alto.
	_cam.set_world_limits(0, -1000, 2048, 1000)
	# El cuerpo congelado conservaba el contacto con el suelo; la zona muerta actúa en el aire.
	_alia_ref.global_position.y -= 8.0
	_alia_ref.velocity = Vector2(0, -10)
	_alia_ref.move_and_slide()
	_alia_ref.velocity = Vector2.ZERO
	_cam.snap_to_target()
	var y0: float = _cam.target_position.y
	_alia_ref.global_position.y -= 40.0
	_cam.step(1.0 / 60.0)
	var held: bool = is_equal_approx(_cam.target_position.y, y0)
	_alia_ref.global_position.y -= 60.0
	_cam.step(1.0 / 60.0)
	_ok(held and _cam.target_position.y < y0, "la zona muerta vertical absorbe saltos cortos y sigue los largos")
	_cam.set_world_limits(0, 0, 2048, 360)
	# Sacudida separada.
	_alia_ref.global_position = Vector2(700, 320)
	_cam.snap_to_target()
	start = _cam.shown_position
	_cam.offset = Vector2(3, 1)
	_cam.step(1.0 / 60.0)
	_ok(_cam.shown_position.distance_to(start) < 0.5 and _cam.offset == Vector2(3, 1), "la sacudida no altera el seguimiento")
	_cam.offset = Vector2.ZERO
	# Encuadre de jefe.
	_cam.play_boss_framing()
	var worst: float = 0.0
	for _i in 240:
		var z0: float = _cam.zoom.x
		_cam.step(1.0 / 60.0)
		worst = maxf(worst, absf(_cam.zoom.x - z0))
	_ok(is_equal_approx(_cam.zoom.x, _cam.arena_fit_zoom()) and worst <= MAX_ZOOM_STEP, "el encuadre de jefe entra suave y se mantiene")
	_cam.exit_framing()
	for _i in 240:
		_cam.step(1.0 / 60.0)
	_ok(is_equal_approx(_cam.zoom.x, 1.0), "el encuadre de jefe sale de forma explícita")
	# Accesibilidad.
	var menu: PauseMenu = (_room.get_node("UI/GameHud") as GameHud).pause_menu as PauseMenu
	menu.motion_toggle.button_pressed = true
	_cam.play_boss_framing()
	_alia_ref.velocity = Vector2(140, 0)
	for _i in 120:
		_cam.step(1.0 / 60.0)
	_ok(SettingsManager.reduce_camera_motion and is_equal_approx(_cam.zoom.x, 1.0) and absf(float(_cam.debug_snapshot()["look_ahead"])) < 0.5, "la opción de accesibilidad quita anticipación y zoom")
	menu.motion_toggle.button_pressed = false
	_cam.exit_framing()
	_alia_ref.set_physics_process(true)
	_cam.set_physics_process(true)
	# Reaparición y arena.
	EventBus.player_respawn_requested.emit(Vector2(600, 318))
	_ok(absf(_cam.shown_position.x - 600.0) < 1.0, "reaparecer recoloca la cámara de inmediato")
	_room.herald_arena.set_physics_process(true)
	_room.herald_arena.dev_replay()
	_ok(_cam.shown_position.x > 1600.0 and _cam.current_framing() == &"boss" and _room.herald_arena.herald_count() == 1, "entrar a la arena activa el encuadre de jefe con un solo Heraldo")
	_room.herald_arena.deactivate()
	_ok(_cam.current_framing() == &"follow", "cerrar la arena devuelve el encuadre normal")
	await _close()


func _test_map_bounds() -> void:
	await _open_empty()
	_fast(true)
	await _place(1992.0, 286.0)
	var space: PhysicsDirectSpaceState2D = _alia_ref.get_world_2d().direct_space_state
	var sealed: bool = true
	for y in range(204, 320, 4):
		var ray_hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(2001, y), Vector2(2060, y), 1))
		sealed = sealed and not ray_hit.is_empty()
	_alia_ref.scripted_axis = 1.0
	await _wait(120)
	_ok(sealed and _alia_ref.global_position.x < 2010.0 and _alia_ref.is_on_floor(), "el hueco bajo la puerta derecha está cerrado (x=%.1f)" % _alia_ref.global_position.x)
	# Doble salto desde la plataforma derecha hacia fuera del mapa.
	var save: SaveGameData = SaveManager.read_save(0)
	save.collected_souls = 5
	SaveManager.write_save(save)
	var hp: int = _alia_ref.health.current_health
	await _place(1990.0, 206.0)
	_alia_ref.scripted_axis = 1.0
	Input.action_press("jump")
	await _wait(18)
	Input.action_release("jump")
	await _wait(2)
	Input.action_press("jump")
	await _wait(18)
	Input.action_release("jump")
	var left_map: bool = false
	for _i in 240:
		await runner.get_tree().physics_frame
		left_map = left_map or _alia_ref.global_position.x > 2048.0
		if _alia_ref.global_position.x < 400.0:
			break
	_alia_ref.scripted_axis = 0.0
	await _wait(20)
	_ok(left_map and _alia_ref.global_position.x < 200.0 and _alia_ref.is_on_floor(), "salir del mapa con doble salto devuelve a ALIA al punto seguro")
	_ok(_alia_ref.health.current_health == hp and SaveManager.read_save(0).collected_souls == 5 and _cam.shown_position.x < 400.0, "la recuperación conserva vida y progreso y recoloca la cámara")
	_put(-40.0, 300.0)
	await _wait(3)
	_ok(_alia_ref.global_position.x > 0.0, "también recupera por el borde izquierdo")
	_put(800.0, 450.0)
	await _wait(3)
	_ok(_alia_ref.global_position.y < 330.0, "también recupera por debajo del suelo")
	await _close()


func _test_coast_assets() -> void:
	var data: Dictionary = CoastAssetCatalog.data()
	_ok(data.get("version") == "0.1.10" and data.get("package") == "V0.1.6" and bool(data.get("provisional", false)) and str(data.get("license", "")) != "", "el catálogo registra paquete, procedencia y licencia")
	var hashes: Dictionary = data.get("sha256", {})
	var intact: bool = hashes.size() == 5
	for file: String in hashes:
		intact = intact and FileAccess.get_sha256("res://assets/cinematic_coast_v016/" + file) == hashes[file]
	_ok(intact, "los originales del paquete siguen intactos")
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/cinematic_coast_v016/asset_manifest.json"))
	var sizes: bool = true
	for file: String in manifest:
		var tex: Texture2D = load("res://assets/cinematic_coast_v016/" + file) as Texture2D
		var dims: Array = manifest[file]["dimensions"]
		sizes = sizes and tex != null and tex.get_size() == Vector2(dims[0], dims[1])
	_ok(sizes, "las texturas coinciden con el manifiesto")
	var main: Array = []
	var valid: bool = true
	var pieces: Dictionary = data.get("pieces", {})
	for id: String in pieces:
		var info: Dictionary = pieces[id]
		var r: Rect2 = CoastAssetCatalog.region(id)
		var tex: Texture2D = CoastAssetCatalog.atlas(info["atlas"])
		valid = valid and Rect2(Vector2.ZERO, tex.get_size()).encloses(r) and r.grow(1).has_point(CombatAssetCatalog.point(info["pivot"]))
		if not info.get("part", false):
			for other: Array in main:
				valid = valid and not (other[0] == info["atlas"] and (other[1] as Rect2).intersects(r))
			main.append([info["atlas"], r])
	_ok(valid and main.size() == 12, "doce piezas recortadas por sus límites reales, sin solaparse")
	_ok(CoastAssetCatalog.texture("arch") == CoastAssetCatalog.texture("arch") and CoastAssetCatalog.panorama() == CoastAssetCatalog.panorama(), "texturas y recortes se comparten")


func _test_stage() -> void:
	var profile_before: String = SettingsManager.current_profile_id
	SettingsManager.apply_profile("medium")
	await _open_empty()
	_ok(_stage != null and _stage.plane_count() == 5, "cinco planos de profundidad")
	var f: Array[float] = [CinematicCoastStage.SKY_FACTOR, CinematicCoastStage.DISTANT_FACTOR, CinematicCoastStage.MID_FACTOR, 1.0, CinematicCoastStage.FRONT_FACTOR]
	_ok(f[0] < f[1] and f[1] < f[2] and f[2] < f[3] and f[3] < f[4], "cada plano se desplaza más rápido que el anterior")
	var used: Dictionary = {}
	var uniform: bool = true
	var pano: bool = false
	for node: Node in _room.find_children("*", "Sprite2D", true, false):
		var s: Sprite2D = node as Sprite2D
		if s.texture == CoastAssetCatalog.panorama():
			pano = true
			uniform = uniform and is_equal_approx(s.scale.x, s.scale.y)
		if s.has_meta("piece"):
			used[s.get_meta("piece")] = true
			if s.get_meta("piece") != "block":
				uniform = uniform and is_equal_approx(s.scale.x, s.scale.y)
	var all_used: bool = true
	for id: String in ["arch", "stained_wall", "tower", "wreck", "stairs", "lantern", "walkway", "ledge", "dock", "pillar", "rocks", "banner"]:
		all_used = all_used and used.has(id)
	_ok(pano and all_used, "la panorámica y las doce piezas se usan en la Costa")
	_ok(uniform, "ninguna pieza ni la panorámica se estira")
	_ok(_stage.sky_layer.repeat_size == Vector2.ZERO and _stage.mid_layer.repeat_size == Vector2.ZERO, "la panorámica no se repite en bucle")
	# Cobertura y origen estable.
	var covered: bool = true
	for x: float in [100.0, 1000.0, 1990.0]:
		for boss: bool in [false, true]:
			if boss:
				_cam.play_boss_framing()
			else:
				_cam.exit_framing()
			await _place(x)
			var half: float = 320.0 / _cam.zoom.x
			var cx: float = clampf(x, half, 2048.0 - half)
			var left: float = cx - half - _stage.plane_offset(CinematicCoastStage.SKY_FACTOR, cx)
			var span: Vector2 = _stage.sky_span()
			covered = covered and span.x <= left and span.y >= left + half * 2.0
	_cam.exit_framing()
	_ok(covered, "el fondo cubre la vista en ambos extremos y con zoom de jefe")
	await _place(900.0)
	var mid_a: float = _stage.mid_layer.position.x
	await _place(1700.0)
	await _place(200.0)
	await _place(900.0)
	_ok(absf(_stage.mid_layer.position.x - mid_a) < 0.01, "volver al mismo punto devuelve el mismo fondo")
	# Colisiones y alineación.
	var floor_layer: TileMapLayer = _room.floor_layer
	var plat_layer: TileMapLayer = _room.platform_layer
	var same: bool = floor_layer.get_used_cells().size() == 256 and _room.decor_layer.get_used_cells().size() == 8
	var count: int = 0
	for p: Array in PLATFORMS_V019:
		for i in int(p[2]):
			same = same and plat_layer.get_cell_source_id(Vector2i(int(p[0]) + i, int(p[1]))) == 0
			count += 1
	_ok(same and plat_layer.get_used_cells().size() == count and floor_layer.collision_enabled and plat_layer.collision_enabled, "el suelo conserva su colisión y la arena usa las tres plataformas nuevas")
	var aligned: bool = _stage.platform_art.size() >= PLATFORMS_V019.size()
	for item: Dictionary in _stage.platform_art:
		var r: Rect2 = item["collision"]
		var s: Sprite2D = item["sprite"]
		if item["piece"] == "block":
			aligned = aligned and _stage.world_rect(s).is_equal_approx(r)
		else:
			aligned = aligned and s.global_position.distance_to(r.position) < 0.01 and absf(CoastAssetCatalog.surface_width(item["piece"]) * s.scale.x - r.size.x) < 0.01
	_ok(aligned, "la superficie dibujada coincide con cada colisión")
	var space: PhysicsDirectSpaceState2D = _alia_ref.get_world_2d().direct_space_state
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(800, 150), Vector2(800, 400), 1))
	_ok(not hit.is_empty() and absf((hit["position"] as Vector2).y - 192.0) < 0.5, "las plataformas siguen siendo sólidas")
	# Primer plano que se desvanece.
	await _place(800.0)
	var fader: Sprite2D = _stage.faders[0]
	var area: Rect2 = _stage.world_rect(fader)
	_alia_ref.set_physics_process(false)
	_cam.set_physics_process(false)
	_alia_ref.global_position = area.get_center() + Vector2(0, 30)
	for _i in 10:
		_stage._update_faders(0.05)
	var faded: bool = fader.modulate.a < 0.3
	_alia_ref.global_position = Vector2(area.get_center().x + 600.0, 320)
	for _i in 10:
		_stage._update_faders(0.05)
	var restored: bool = fader.modulate.a > 0.95
	var enemy: EnemyBase = _spawn(_room.world_root, "winged_devourer", area.get_center() + Vector2(0, 30))
	for _i in 10:
		_stage._update_faders(0.05)
	_ok(faded and restored and fader.modulate.a < 0.3, "el primer plano se desvanece sobre ALIA y sobre enemigos")
	enemy.free()
	_alia_ref.set_physics_process(true)
	_cam.set_physics_process(true)
	# Perfiles.
	var lights: Dictionary = {}
	for id: String in ["low", "medium", "high"]:
		SettingsManager.apply_profile(id)
		await _wait(2)
		lights[id] = _stage.active_light_count()
		_ok(_stage.sky_layer.is_visible_in_tree() and _stage.mid_layer.is_visible_in_tree() and _stage.distant_layer.is_visible_in_tree() and _stage.ground_plane.is_visible_in_tree() and int(lights[id]) <= SettingsManager.current_profile.max_point_lights, "perfil %s conserva el aspecto básico y su límite de luces" % id)
		_ok(_stage.vignette.visible == (id == "high") and _stage._fogs[0].visible == (id != "low"), "perfil %s ajusta niebla y posproceso" % id)
	_ok(lights["low"] == 0 and lights["medium"] > 0 and lights["high"] >= lights["medium"], "las luces crecen con el perfil")
	SettingsManager.apply_profile(profile_before)
	await _close()
	# Sin enemigos duplicados al cruzar sectores.
	await _open()
	var initial: int = _enemies().size()
	for x: float in [250.0, 330.0, 250.0, 330.0]:
		_put(x)
		await _wait(3)
	var keys: Dictionary = {}
	var unique: bool = true
	for e: EnemyBase in _enemies():
		unique = unique and not keys.has(e.spawn_key)
		keys[e.spawn_key] = true
	_ok(unique and _enemies().size() == initial, "cruzar sectores no duplica enemigos")
	await _close()


func _dummy(id: String, at: Vector2) -> EnemyBase:
	var e: EnemyBase = _spawn(_room.world_root, id, at)
	e.health.max_health = 500
	e.health.current_health = 500
	e.combat.cooldown = 99.0
	await _wait(3)
	e.set_physics_process(false)
	e.global_position = at
	return e


func _j_hits(e: EnemyBase, from: Vector2, facing: float) -> bool:
	_put(from.x, from.y)
	_alia_ref.set("_facing", facing)
	_alia_ref.combat.reset_combat()
	await _wait(6)
	_alia_ref.combat.set("_facing", facing)
	var hp: int = e.health.current_health
	_alia_ref.combat.try_light_attack()
	await _wait(30)
	return e.health.current_health < hp


func _test_reach() -> void:
	await _open_empty()
	_tough()
	var box: CollisionShape2D = _alia_ref.combat.light_hitbox.get_node("CollisionShape2D") as CollisionShape2D
	_ok((box.shape as RectangleShape2D).size == Vector2(38, 26) and is_equal_approx(_alia_ref.combat.combat_config.execute_reach, 44.0), "J conserva 38×26 y la ejecución 44 px")
	_fast(true)
	for side: float in [1.0, -1.0]:
		var e: EnemyBase = await _dummy("condemned_soldier", Vector2(700, 320))
		var reach: float = 0.0
		for d in range(20, 90, 4):
			e.global_position = Vector2(700, 320)
			if await _j_hits(e, Vector2(700 - side * d, 320), side):
				reach = d
		var sword: float = e.stats.weapon_rect.end.x + 6.0
		print("[v0110] alcance J lado %d: %.0f px; espada del soldado: %.0f px" % [side, reach, sword])
		_ok(reach >= e.stats.attack_range and reach <= sword + 8.0, "lado %d: J alcanza al soldado (%.0f px) sin superar mucho su espada (%.0f px)" % [side, reach, sword])
		e.global_position = Vector2(700, 320)
		_ok(not await _j_hits(e, Vector2(700 + side * 30.0, 320), side), "lado %d: J no golpea a la espalda" % side)
		e.free()
	# A través de la plataforma más baja.
	var up: EnemyBase = await _dummy("condemned_soldier", Vector2(130, 272))
	_ok(not await _j_hits(up, Vector2(100, 320), 1.0), "J no atraviesa la plataforma más baja")
	up.apply_stun(5.0)
	_put(130, 320)
	await _wait(4)
	_ok(_alia_ref.combat._find_executable() == null, "la ejecución no atraviesa la plataforma más baja")
	up.free()
	var t: EnemyBase = await _dummy("condemned_soldier", Vector2(700, 320))
	_put(660, 320)
	await _wait(4)
	_ok(_alia_ref.combat._find_executable() == null, "no se ejecuta a un enemigo sano")
	t.apply_stun(5.0)
	var near: bool = _alia_ref.combat._find_executable() == t
	_put(652, 320)
	await _wait(4)
	_ok(near and _alia_ref.combat._find_executable() == null, "la ejecución alcanza a 40 px y no a 48 px")
	_put(660, 320)
	await _wait(4)
	_alia_ref.energy.current_energy = _alia_ref.energy.max_energy
	_ok(_alia_ref.combat.try_execute() and t.is_dead(), "la ejecución funciona en la Costa nueva")
	await _close()
