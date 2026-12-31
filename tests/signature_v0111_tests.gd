class_name SignatureV0111Tests
extends CinematicCoastV0110Tests

## Aceptación de V0.1.11 (paquete V0.1.6.3): cámara, arena, cristal y Llama.


func run(host: Node, assert_fn: Callable) -> void:
	runner = host
	check = assert_fn
	CombatFeedback.hitstop_scale = 0.0
	await _test_assets_kept()
	_test_save_migration()
	await _test_camera_approach()
	await _test_twenty_crossings()
	await _test_platforms_reachable()
	await _test_crystal_and_flame()
	await _test_seal()
	await _test_ten_starts()
	await _test_arena_keeps_soldiers_out()
	await _test_death_retry()
	_test_parallax_access()
	SettingsManager.reduce_parallax = false
	SaveManager.end_isolation()
	SaveManager.delete_save(0)
	Bestiary.reload_from_save()
	JudgmentSystem.load_from_save()


func _ok(condition: bool, message: String) -> void:
	check.call(condition, "V0.1.11: " + message)


func _row_span(image: Image, y: int) -> int:
	var left: int = -1
	var right: int = -1
	for x in image.get_width():
		if image.get_pixel(x, y).a > 0.5:
			if left < 0:
				left = x
			right = x
	return 0 if left < 0 else right - left + 1


func _column_top(image: Image, x: int) -> int:
	for y in image.get_height():
		if image.get_pixel(x, y).a > 0.5:
			return y
	return -1


func _test_assets_kept() -> void:
	var alia_hash: String = FileAccess.get_sha256("res://assets/visual_recovery_v014/derived/alia_atlas_clean.png")
	var herald_hash: String = FileAccess.get_sha256("res://assets/combat_hotfix_v0141/herald_of_the_abyss_idle.png")
	_ok(alia_hash.begins_with("a9092582"), "el atlas aprobado de ALIA sigue en juego")
	_ok(herald_hash.begins_with("06682589"), "el idle aprobado del Heraldo sigue en juego")
	_ok(FileAccess.file_exists("res://assets/herald_arena_v0161/derived/abyss_fire_crystal.png"), "el cristal sale de la celda del atlas")
	var crystal_tex := load("res://assets/herald_arena_v0161/derived/abyss_fire_crystal.png") as Texture2D
	_ok(crystal_tex != null and crystal_tex.get_width() > 32 and crystal_tex.get_height() > 32, "el cristal derivado conserva tamaño legible")
	var move := load("res://data/player/alia_movement_default.tres") as PlayerMovementConfig
	_ok(move != null and move.glide_max_duration >= 0.6 and move.glide_max_duration <= 1.0, "el planeo breve dura entre 0.6 y 1.0 s")
	_ok(FileAccess.get_sha256("res://assets/herald_arena_v0161/sprites/alia_turn_wings_atlas.png") == "61bdf152657a6f11d4c3336722dca5ad015dc53a925814b8343901700869d5bf", "el atlas candidato de ALIA no se reescribe")
	_ok(not FileAccess.get_file_as_string("res://scripts/presentation/animation/alia_animation_library.gd").contains("alia_turn_wings_atlas"), "las poses con halo no sustituyen el atlas aprobado")
	var flame_tex: ImageTexture = AbyssFlameBolt.flame_texture()
	var flame_img: Image = flame_tex.get_image() if flame_tex != null else null
	var flame_ok: bool = flame_img != null and flame_img.get_width() == AbyssFlameBolt.TEX_W and flame_img.get_height() == AbyssFlameBolt.TEX_H
	if flame_ok:
		var corners_clear: bool = flame_img.get_pixel(0, 0).a < 0.01 and flame_img.get_pixel(AbyssFlameBolt.TEX_W - 1, 0).a < 0.01 and flame_img.get_pixel(0, AbyssFlameBolt.TEX_H - 1).a < 0.01 and flame_img.get_pixel(AbyssFlameBolt.TEX_W - 1, AbyssFlameBolt.TEX_H - 1).a < 0.01
		var opaque: int = 0
		for y in flame_img.get_height():
			for x in flame_img.get_width():
				if flame_img.get_pixel(x, y).a > 0.5:
					opaque += 1
		var fill: float = float(opaque) / float(flame_img.get_width() * flame_img.get_height())
		var left_tongue: bool = flame_img.get_pixel(3, 6).a > 0.5
		var mid_tongue: bool = flame_img.get_pixel(10, 2).a > 0.5
		var right_tongue: bool = flame_img.get_pixel(16, 6).a > 0.5
		var tongue_gap: bool = flame_img.get_pixel(6, 5).a < 0.01 and flame_img.get_pixel(14, 4).a < 0.01
		var body_span: int = _row_span(flame_img, 13)
		var base_span: int = _row_span(flame_img, 17)
		var tail_span: int = _row_span(flame_img, 25)
		var core_px: Color = flame_img.get_pixel(11, 13)
		var core: bool = core_px.a > 0.5 and core_px.r > 0.9 and core_px.g > 0.9
		var edge_px: Color = flame_img.get_pixel(4, 9)
		# El cuerpo es fuego naranja, no un relleno amarillo de rombo o escudo.
		var orange_body: bool = edge_px.a > 0.5 and edge_px.r > 0.7 and edge_px.g < 0.5
		var taller_than_wide: bool = flame_img.get_height() > flame_img.get_width() + 8
		# Un rombo cierra en punta. La llama deja la base ancha y una cola más fina debajo.
		var rounded_base: bool = base_span >= 6 and tail_span > 0 and tail_span < base_span
		var forked: bool = left_tongue and mid_tongue and right_tongue and tongue_gap and body_span >= 10
		flame_ok = corners_clear and fill > 0.12 and fill < 0.55 and forked and core and orange_body and taller_than_wide and rounded_base
	_ok(flame_ok, "la Llama se dibuja como llama de píxeles y no como un bloque")
	var seal_img: Image = BossRewardPickup.seal_texture().get_image()
	var soul_img: Image = JudgmentSoulEncounter.soul_texture().get_image()
	_ok(seal_img != null and seal_img.get_width() == BossRewardPickup.TEX_W and seal_img.get_height() == BossRewardPickup.TEX_H and seal_img.get_pixel(0, 0).a < 0.01 and seal_img.get_pixel(4, 3).a > 0.5 and seal_img.get_pixel(11, 10).r > 0.5 and seal_img.get_pixel(10, 21).a > 0.5 and seal_img.get_pixel(1, 9).a < 0.01 and _row_span(seal_img, 3) >= _row_span(seal_img, 9), "el sello de la recompensa es un pergamino enrollado de píxeles")
	_ok(soul_img != null and soul_img.get_pixel(0, 0).a < 0.01 and soul_img.get_pixel(7, 5).a > 0.5 and soul_img.get_pixel(6, 9).a > 0.5 and soul_img.get_pixel(1, 5).a < 0.01 and soul_img.get_pixel(13, 5).a < 0.01 and soul_img.get_width() < soul_img.get_height(), "el alma de Juicio es una llama de píxeles")
	var tell_src: String = FileAccess.get_file_as_string("res://scripts/enemies/boss/boss_telegraph_view.gd")
	_ok(tell_src.contains("_draw_open_guard") and not tell_src.contains("draw_arc(Vector2(0, -70)"), "la ventana de vulnerabilidad no usa un aro de depuración")


func _test_save_migration() -> void:
	var legacy := SaveGameData.from_dictionary({"version": 6, "slot": 0, "herald_defeated": true})
	var migrated := SaveManager.migrate(legacy)
	_ok(migrated.version == 7 and migrated.boss_defeated and migrated.crystal_pending and not migrated.crystal_collected, "un guardado previo con el Heraldo derrotado deja el cristal pendiente")
	var kept := SaveGameData.from_dictionary({"version": 6, "slot": 0, "herald_defeated": true, "crystal_collected": true})
	kept = SaveManager.migrate(kept)
	_ok(kept.crystal_collected and not kept.crystal_pending, "un cristal ya recogido no vuelve a quedar pendiente")


func _test_camera_approach() -> void:
	await _open_empty()
	_room.herald_arena.set_physics_process(true)
	_put(1500.0)
	_cam.snap_to_target()
	var start_zoom: float = _cam.zoom.x
	_put(1680.0)
	var worst: float = 0.0
	var prev: float = _cam.zoom.x
	for _i in 90:
		_cam.step(1.0 / 60.0)
		worst = maxf(worst, absf(_cam.zoom.x - prev))
		prev = _cam.zoom.x
		await runner.get_tree().physics_frame
	_ok(_cam.camera_mode == FollowCamera.MODE_APPROACH or _cam.camera_mode == FollowCamera.MODE_COMBAT, "acercarse a la arena entra en aproximación")
	_ok(worst <= 0.01 and _cam.zoom.x <= start_zoom + 0.001, "el alejamiento es progresivo y no salta el zoom")
	_put(1500.0)
	for _i in 80:
		_cam.step(1.0 / 60.0)
		await runner.get_tree().physics_frame
	_ok(_cam.camera_mode != FollowCamera.MODE_COMBAT, "retroceder antes del umbral no bloquea el combate")
	await _close()


func _test_twenty_crossings() -> void:
	await _open()
	_keep_only(null)
	_cam = _room.follow_camera
	_room.herald_arena.set_physics_process(true)
	_alia_ref.scripted_input_enabled = true
	_put(1600.0)
	await _tick(8)
	_cam.snap_to_target()
	var snaps: int = _cam.snap_count
	var worst: float = 0.0
	var worst_zoom: float = 0.0
	var prev: Vector2 = _cam.get_screen_center_position()
	var prev_zoom: float = _cam.zoom.x
	var crossed: int = 0
	# Primero se invierte a mitad del alejamiento; después se cuentan 20 cruces por sentido.
	_alia_ref.scripted_axis = 1.0
	var reversed_mid: bool = false
	for _f in 90:
		await runner.get_tree().physics_frame
		_cam.step(1.0 / 60.0)
		if _cam.camera_mode == FollowCamera.MODE_APPROACH:
			_alia_ref.scripted_axis = -1.0
			reversed_mid = true
			break
	for _f in 40:
		await runner.get_tree().physics_frame
		_cam.step(1.0 / 60.0)
	_alia_ref.scripted_axis = 0.0
	_put(1600.0)
	await _tick(6)
	for i in 40:
		var dir: float = 1.0 if i % 2 == 0 else -1.0
		_alia_ref.scripted_axis = dir
		var start_x: float = _alia_ref.global_position.x
		for _f in 120:
			await runner.get_tree().physics_frame
			_cam.step(1.0 / 60.0)
			var now: Vector2 = _cam.get_screen_center_position()
			worst = maxf(worst, now.distance_to(prev))
			worst_zoom = maxf(worst_zoom, absf(_cam.zoom.x - prev_zoom))
			prev = now
			prev_zoom = _cam.zoom.x
			var past: bool = (_alia_ref.global_position.x - 1648.0) * dir > 8.0
			if past and absf(_alia_ref.global_position.x - start_x) > 20.0:
				crossed += 1
				break
		_alia_ref.scripted_axis = 0.0
		# No entrar en la arena: el umbral de combate empieza en 1760.
		_alia_ref.global_position.x = clampf(_alia_ref.global_position.x, 1560.0, 1748.0)
	_alia_ref.scripted_axis = 0.0
	_ok(crossed >= 40, "20 cruces de la aproximación en ambos sentidos (%d)" % crossed)
	_ok(worst <= 12.0 and worst_zoom <= 0.02, "los cruces no saltan la cámara (paso %.2f, zoom %.4f)" % [worst, worst_zoom])
	_ok(_cam.snap_count == snaps, "los cruces no reinician el suavizado")
	_ok(reversed_mid and _room.herald_arena.active == false, "invertir a mitad del alejamiento no bloquea el combate")
	_put(1500.0)
	_cam.snap_to_target()
	await _tick(2)
	_put(1788.0)
	await _tick(8)
	_ok(_room.herald_arena.has_herald() and not _room.herald_arena.active, "el Heraldo puede asomar antes de que el encuadre cierre la arena")
	_put(1700.0)
	await _tick(6)
	_ok(not _room.herald_arena.has_herald() and not _room.herald_arena.active, "retroceder antes del bloqueo retira al Heraldo")
	await _close()


func _test_platforms_reachable() -> void:
	await _open_empty()
	# Sólidas por debajo y solapadas en planta: se sube por el costado y se encadena el salto.
	_alia_ref.global_position = Vector2(1748.0, 318.0)
	_alia_ref.velocity = Vector2.ZERO
	await _tick(6)
	var left_ok: bool = await _jump_onto(1.0, 256.0)
	var mid_ok: bool = left_ok and await _jump_onto(1.0, 240.0)
	var right_ok: bool = mid_ok and await _jump_onto(1.0, 256.0)
	var reached: int = int(left_ok) + int(mid_ok) + int(right_ok)
	_ok(reached == 3, "las tres plataformas de la arena se alcanzan con doble salto (%d)" % reached)
	await _close()


func _jump_onto(dir: float, top: float) -> bool:
	await _tap(KEY_SPACE, 12)
	_alia_ref.scripted_axis = dir
	await _tick(6)
	await _tap(KEY_SPACE, 10)
	await _tick(8)
	_alia_ref.scripted_axis = 0.0
	for _f in 50:
		await _tick()
		if _alia_ref.is_on_floor() and _alia_ref.global_position.y <= top + 4.0 and _alia_ref.global_position.y < 300.0:
			return true
	return false


func _test_crystal_and_flame() -> void:
	SaveManager.delete_save(0)
	await _open()
	_tough()
	_keep_only(null)
	_put(1790.0)
	await _wait_arena(_room.herald_arena)
	_ok(_room.get_node_or_null("World/AbyssFireCrystal") == null, "el cristal no aparece antes de la derrota")
	var flame := _alia_ref.get_node_or_null("AbyssFlame") as AbyssFlame
	_ok(flame != null and not flame.try_fire(_alia_ref), "la Llama no dispara antes del cristal")
	_room.herald_arena.herald.receive_execute(9999)
	await _tick(8)
	var save := SaveManager.read_save(0)
	_ok(save.herald_defeated and save.boss_defeated and save.crystal_pending and not save.crystal_collected, "la derrota deja el cristal pendiente")
	var crystal := _room.get_node_or_null("World/AbyssFireCrystal") as AbyssFireCrystal
	_ok(crystal != null and crystal.get_node_or_null("CrystalSprite") != null, "aparece un solo cristal con sprite extraído")
	_put(crystal.global_position.x, 318.0)
	await _tick(8)
	await _tap(KEY_E, 2)
	await _tick(4)
	save = SaveManager.read_save(0)
	_ok(save.crystal_collected and save.ability_unlocked and not save.crystal_pending, "E recoge el cristal y desbloquea la Llama")
	_ok(_room.get_node_or_null("World/AbyssFireCrystal") == null, "el cristal recogido no se duplica")
	if JudgmentSystem != null:
		JudgmentSystem.state = JudgmentSystem.STATE_NEUTRAL
	var fired: bool = flame.try_fire(_alia_ref)
	var spawned: int = _room.get_tree().get_nodes_in_group("abyss_flame").size()
	var aimed: bool = false
	for node: Node in _room.get_tree().get_nodes_in_group("abyss_flame"):
		var bolt := node as AbyssFlameBolt
		var sprite := bolt.get_node_or_null("FlameSprite") as Sprite2D if bolt != null else null
		if bolt != null and sprite != null and sprite.flip_h == (bolt.direction < 0.0):
			aimed = true
	await _tick(2)
	_ok(fired and spawned >= 1 and aimed, "la Llama dispara en horizontal tras el desbloqueo")
	_alia_ref.global_position = Vector2(1700.0, 250.0)
	_alia_ref.velocity = Vector2(0, -40)
	flame.cooldown_left = 0.0
	if _alia_ref.energy != null:
		_alia_ref.energy.current_energy = _alia_ref.energy.max_energy
	var air_fired: bool = flame.try_fire(_alia_ref)
	await _tick(2)
	var bolts: Array[Node] = _room.get_tree().get_nodes_in_group("abyss_flame")
	var horizontal: bool = false
	for node: Node in bolts:
		var bolt := node as AbyssFlameBolt
		if bolt != null and absf(bolt.global_position.y - (_alia_ref.global_position.y - 22.0)) <= 2.0:
			horizontal = true
	_ok(air_fired and horizontal, "la Llama también dispara en horizontal en el aire")
	await _close()
	# Recarga: derrota sin recoger conserva el cristal.
	await _open()
	var pending := SaveManager.read_save(0)
	pending.herald_defeated = true
	pending.boss_defeated = true
	pending.crystal_pending = true
	pending.crystal_collected = false
	SaveManager.write_save(pending)
	_room.herald_arena.call("_restore_unclaimed_reward")
	await _tick(4)
	_ok(_room.get_node_or_null("World/AbyssFireCrystal") != null, "si ALIA cae antes de recoger, el cristal sigue accesible")
	await _close()


func _test_seal() -> void:
	SaveManager.delete_save(0)
	await _open()
	# isolate() borra la memoria: el cristal se marca después de abrir la sala.
	var save := SaveManager.read_save(0)
	save.herald_defeated = true
	save.boss_defeated = true
	save.crystal_collected = true
	save.ability_unlocked = true
	save.crystal_pending = false
	SaveManager.write_save(save)
	_tough()
	_keep_only(null)
	var seal := _room.get_node_or_null("World/BlockedEntrance") as BlockedEntrance
	_ok(seal != null and not seal.opened, "el sello sigue cerrado antes de la Llama")
	_put(seal.global_position.x - 48.0, 318.0)
	_alia_ref.set("_facing", 1.0)
	await _tick(4)
	var flame := _alia_ref.get_node_or_null("AbyssFlame") as AbyssFlame
	if _alia_ref.energy != null:
		_alia_ref.energy.current_energy = _alia_ref.energy.max_energy
	flame.cooldown_left = 0.0
	flame.try_fire(_alia_ref)
	for _i in 50:
		await _tick()
		if seal.opened:
			break
	save = SaveManager.read_save(0)
	_ok(seal.opened and save.seal_opened, "la Llama abre el sello y el progreso queda guardado")
	await _tick(2)
	_ok(_room.get_node_or_null("World/Zone2Guard") != null, "abrir el sello deja un cierre seguro porque la zona 2 sigue planificada")
	await _close()
	# El cristal aparece en x=1852. Un disparo desde ahí tiene que abrir el sello.
	await _assert_seal_opens_from(1852.0, "un disparo desde la posición del cristal recogido abre el sello")
	# Suelo izquierdo de la arena, el alcance más largo de un disparo a pie.
	await _assert_seal_opens_from(1760.0, "un disparo desde el suelo de la arena abre el sello")


func _assert_seal_opens_from(origin_x: float, message: String) -> void:
	SaveManager.delete_save(0)
	await _open()
	var save := SaveManager.read_save(0)
	save.herald_defeated = true
	save.boss_defeated = true
	save.crystal_collected = true
	save.ability_unlocked = true
	save.crystal_pending = false
	save.seal_opened = false
	SaveManager.write_save(save)
	_tough()
	_keep_only(null)
	var seal := _room.get_node_or_null("World/BlockedEntrance") as BlockedEntrance
	_ok(seal != null and not seal.opened, "el sello sigue cerrado antes del disparo desde x=%.0f" % origin_x)
	_put(origin_x, 318.0)
	_alia_ref.set("_facing", 1.0)
	await _tick(4)
	var flame := _alia_ref.get_node_or_null("AbyssFlame") as AbyssFlame
	if _alia_ref.energy != null:
		_alia_ref.energy.current_energy = _alia_ref.energy.max_energy
	flame.cooldown_left = 0.0
	flame.try_fire(_alia_ref)
	for _i in 90:
		await _tick()
		if seal.opened:
			break
	save = SaveManager.read_save(0)
	_ok(seal != null and seal.opened and save.seal_opened, message)
	await _close()


func _test_arena_keeps_soldiers_out() -> void:
	SaveManager.delete_save(0)
	await _open()
	var arena: HeraldArena = _room.herald_arena
	var before: int = 0
	for node: Node in _room.get_tree().get_nodes_in_group("enemies"):
		var enemy := node as EnemyBase
		if enemy != null and (enemy.stats == null or not enemy.stats.is_miniboss):
			before += 1
	_put(1790.0)
	await _wait_arena(arena)
	await _tick(90)
	var mixed: int = 0
	var kept: int = 0
	for node: Node in _room.get_tree().get_nodes_in_group("enemies"):
		var enemy := node as EnemyBase
		if enemy == null or (enemy.stats != null and enemy.stats.is_miniboss):
			continue
		kept += 1
		if enemy.visible and enemy.global_position.x >= arena.arena_left - 4.0:
			mixed += 1
		if enemy.visible and _room.follow_camera != null:
			var cam: FollowCamera = _room.follow_camera
			var half: float = 320.0 / maxf(cam.zoom.x, 0.01)
			if enemy.global_position.x > cam.get_screen_center_position().x - half:
				mixed += 1
	_ok(before > 0 and kept == before, "el encuentro anterior de la Costa no se borra")
	_ok(arena.active and mixed == 0 and arena.held_normal_enemy_count() > 0, "el combate bloqueado no muestra soldados de la Costa")
	arena.deactivate()
	_put(1680.0)
	await _tick(6)
	var approach_mixed: int = 0
	for node: Node in _room.get_tree().get_nodes_in_group("enemies"):
		var enemy := node as EnemyBase
		if enemy != null and (enemy.stats == null or not enemy.stats.is_miniboss) and enemy.visible:
			approach_mixed += 1
	_ok(approach_mixed == 0 and arena.held_normal_enemy_count() > 0, "el tramo de aproximación queda sin enemigos normales")
	_put(1500.0)
	await _tick(4)
	var restored: bool = true
	for node: Node in _room.get_tree().get_nodes_in_group("enemies"):
		var enemy := node as EnemyBase
		if enemy != null and (enemy.stats == null or not enemy.stats.is_miniboss) and not enemy.visible:
			restored = false
	_ok(restored, "al salir del bloqueo los soldados vuelven a verse")
	await _close()


func _test_death_retry() -> void:
	SaveManager.delete_save(0)
	await _open()
	_tough()
	var arena: HeraldArena = _room.herald_arena
	_put(1790.0)
	await _wait_arena(arena)
	_ok(arena.active and arena.herald_count() == 1, "el reintento parte de un solo Heraldo")
	_alia_ref.health.reset_health()
	_alia_ref.health.apply_damage(9999)
	await _tick(8)
	_ok(arena.herald_count() <= 1, "morir no duplica al Heraldo")
	await _close()


func _test_parallax_access() -> void:
	_ok(is_equal_approx(SettingsManager.parallax_factor(0.32), 0.32), "sin la opción, el parallax conserva el factor")
	SettingsManager.set_reduce_parallax(true)
	_ok(SettingsManager.parallax_factor(0.32) > 0.32 and SettingsManager.parallax_factor(0.32) < 1.0, "reducir parallax acerca los planos sin aplanarlos del todo")
	SettingsManager.set_reduce_parallax(false)


func _test_ten_starts() -> void:
	SaveManager.delete_save(0)
	await _open()
	var arena: HeraldArena = _room.herald_arena
	var good: int = 0
	for i in 10:
		arena.dev_replay()
		await _tick(3)
		if arena.herald_count() == 1 and arena.has_herald():
			good += 1
		arena.herald.receive_execute(9999)
		await _tick(4)
	_ok(good == 10 and arena.herald_count() == 0, "10 inicios dejan un solo Heraldo y ninguno tras la derrota (%d)" % good)
	await _close()
