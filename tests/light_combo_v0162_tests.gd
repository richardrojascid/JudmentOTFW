class_name LightComboV0162Tests
extends HeavySlashV0161Tests

## Regresión de V0.1.6.2: ataque ligero completo y combo con eventos reales de tecla.

var _starts: Array[String] = []
var _ends: Array[String] = []
var _alia_ref: AliaMarker
var _view: AliaPresentation


func run(host: Node, assert_fn: Callable) -> void:
	runner = host
	check = assert_fn
	var previous_state: String = JudgmentSystem.state
	JudgmentSystem.state = JudgmentSystem.STATE_NEUTRAL
	_test_shapes()
	await _test_single()
	await _test_combos()
	await _test_rapid_and_hold()
	await _test_interruptions()
	for side: float in SIDES:
		await _test_damage(side)
		await _test_free_enemy(side)
	await _test_knockback()
	await _test_mixed()
	await _test_moving()
	JudgmentSystem.state = previous_state


func _ok(condition: bool, message: String) -> void:
	check.call(condition, "J: " + message)


func _tick(count: int = 1) -> void:
	for _i in count:
		await runner.get_tree().physics_frame
		await runner.get_tree().process_frame


func _key(code: Key, pressed: bool, echo: bool = false) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	event.echo = echo
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(code: Key = KEY_J, hold: int = 1) -> void:
	_key(code, true)
	if hold > 0:
		await _tick(hold)
	_key(code, false)
	await _tick(1)


func _until_phase(phase_name: String, limit: int = 120) -> void:
	for _i in limit:
		if _alia_ref.combat.get_phase_name() == phase_name:
			return
		await _tick()


func _until_idle() -> void:
	await _until_phase("IDLE", 200)
	await _tick(2)


func _setup(side: float = 1.0) -> Node2D:
	var world: Node2D = _world()
	_alia_ref = _alia(world, side)
	_view = _alia_ref.get_node("AliaPresentation") as AliaPresentation
	_starts.clear()
	_ends.clear()
	var combat: AliaCombat = _alia_ref.combat
	combat.attack_started.connect(func(kind: StringName) -> void:
		_starts.append("J%d" % combat.get_combo_index() if kind == &"light" else str(kind)))
	combat.attack_finished.connect(func(kind: StringName) -> void: _ends.append(str(kind)))
	await _tick(5)
	return world


func _done(world: Node) -> void:
	for code: Key in [KEY_J, KEY_K, KEY_D, KEY_A, KEY_L]:
		_key(code, false)
	await _free(world)


func _seq() -> String:
	return ",".join(_starts)


func _enemy(world: Node2D, side: float) -> EnemyBase:
	var enemy: EnemyBase = EnemyFactory.spawn("condemned_soldier", world, Vector2(1000 + side * 22.0, FLOOR_Y - 1.0))
	enemy.stats.block_chance = 0.0
	enemy.stats.chase_speed = 0.0
	enemy.stats.move_speed = 0.0
	enemy.combat.cooldown = 99.0
	enemy.health.max_health = 300
	enemy.health.current_health = 300
	return enemy


## Anula el empuje para que los tres golpes alcancen al mismo objetivo.
func _pin(enemy: EnemyBase, side: float) -> void:
	enemy.movement.knockback = Vector2.ZERO
	enemy.velocity = Vector2.ZERO
	enemy.global_position = Vector2(1000 + side * 22.0, FLOOR_Y - 1.0)


func _test_shapes() -> void:
	var a: Vector2 = AliaLightSlashVfx.curve_point(1, 1.0) - AliaLightSlashVfx.curve_point(1, 0.0)
	var b: Vector2 = AliaLightSlashVfx.curve_point(2, 1.0) - AliaLightSlashVfx.curve_point(2, 0.0)
	_ok(absf(a.x) > absf(a.y) * 3.0, "el golpe 1 es horizontal")
	_ok(b.x > 15.0 and absf(b.y) > 30.0, "el golpe 2 es diagonal")
	var tip: Vector2 = AliaLightSlashVfx.DIAGONAL_TIP + AliaLightSlashVfx.light_offset(2, "ACTIVE", 1.0)
	_ok(AliaLightSlashVfx.curve_point(2, 1.0).distance_to(tip) < 3.0, "la estela del golpe 2 termina en la punta de la hoja")
	var atlas: Texture2D = VisualRecoveryCatalog.alia_atlas()
	var fx: AliaLightSlashVfx = AliaLightSlashVfx.new()
	runner.add_child(fx)
	var counts: Array[int] = []
	var overlap: int = 0
	for index: int in [1, 2, 3]:
		var clip: String = AliaLightSlashVfx.clip_for(index)
		var pose: String = AliaAnimationLibrary.pose_at(clip, 2)
		fx.begin_hit(index, 1.0)
		fx.set_occluder(pose, atlas, Vector2.ZERO, 1.0)
		fx.sync("ACTIVE", 0.8, 1.0)
		var st: Dictionary = _stats(fx.trail_image())
		counts.append(int(st["count"]))
		_ok(int(st["count"]) > 50 and float(st["white"]) / float(st["count"]) < 0.35 and int(st["levels"]) >= 4, "golpe %d: estela fina con transparencia gradual" % index)
		_ok(AliaAnimationLibrary.source(clip) == AliaAnimationLibrary.Source.PROCEDURAL, "golpe %d marcado como provisional" % index)
		var mask: PackedByteArray = AliaHeavySlashVfx.silhouette(pose, atlas)
		var image: Image = fx.trail_image()
		for i in mask.size():
			if mask[i] == 1 and image.get_pixel(i % image.get_width(), floori(float(i) / image.get_width())).a > 0.0:
				overlap += 1
	_ok(counts[2] > counts[0] and counts[2] > counts[1], "el golpe final tiene la estela más amplia")
	_ok(fx.is_masked() and overlap == 0, "las estelas no cubren la silueta de ALIA")
	fx.free()
	var cfg: CombatConfig = load("res://data/player/alia_combat_default.tres") as CombatConfig
	_ok(cfg.light_damage == 8 and cfg.light_damage_2 == 9 and cfg.light_damage_3 == 13 and is_equal_approx(cfg.knockback_light, 120.0), "conserva daño y empuje")
	_ok(is_equal_approx(cfg.recovery_light, 0.12) and is_equal_approx(cfg.cancel_window_start, 0.04), "aéreo, contraataque y cancelación en dash conservan sus tiempos")


func _test_single() -> void:
	var world: Node2D = await _setup()
	for hold: int in [0, 1]:
		_starts.clear()
		_ends.clear()
		_key(KEY_J, true)
		if hold > 0:
			await runner.get_tree().physics_frame
		_key(KEY_J, false)
		var phases: PackedStringArray = PackedStringArray()
		var poses: PackedStringArray = PackedStringArray()
		var hitbox_on: bool = false
		var trail: bool = false
		var moved: bool = false
		var line_clean: bool = true
		await _tick()
		for _i in 90:
			var c: AliaCombat = _alia_ref.combat
			if not c.is_attacking():
				break
			if not phases.has(c.get_phase_name()):
				phases.append(c.get_phase_name())
			if _view.current_clip() == "light_1" and not poses.has(_view.current_pose()):
				poses.append(_view.current_pose())
			hitbox_on = hitbox_on or c.light_hitbox.active
			trail = trail or _view.light_slash.is_trail_visible()
			moved = moved or _view.body_sprite.position.x >= 2.0
			line_clean = line_clean and _view.weapon_trail.get_point_count() == 0
			await _tick()
		var label: String = "toque instantáneo" if hold == 0 else "toque breve"
		_ok(_seq() == "J1" and _ends.size() == 1, "%s: un solo ataque que termina solo" % label)
		_ok(phases.has("WINDUP") and phases.has("ACTIVE") and phases.has("RECOVERY") and hitbox_on, "%s: recorre anticipación, golpe y recuperación" % label)
		_ok(",".join(poses) == "run_1,attack_2_clean,idle_0", "%s: poses completas (%s)" % [label, ",".join(poses)])
		_ok(trail and moved and line_clean, "%s: estela y avance corporal" % label)
		_ok(_view.light_slash.impact_count == 0, "%s: sin destello de impacto al aire" % label)
		await _tick(2)
		_ok(not _view.light_slash.is_trail_visible() and _view.current_clip().begins_with("idle"), "%s: vuelve al reposo" % label)
		await _tick(30)
	await _done(world)


func _next(index: int) -> void:
	await _tap()
	for _i in 60:
		if _alia_ref.combat.get_combo_index() == index and _alia_ref.combat.is_attacking():
			return
		await _tick()


func _chain(count: int) -> void:
	for i in count:
		await _next(i + 1)
		if i < count - 1:
			await _until_phase("RECOVERY")
			await _tick(1)


func _test_combos() -> void:
	var world: Node2D = await _setup()
	await _chain(2)
	await _until_idle()
	_ok(_seq() == "J1,J2" and _ends.size() == 1, "dos pulsaciones dan dos golpes y terminan")
	await _tick(30)
	_starts.clear()
	await _chain(3)
	await _until_idle()
	_ok(_seq() == "J1,J2,J3", "tres pulsaciones dan el combo completo")
	await _tap()
	_ok(_seq() == "J1,J2,J3,J1", "tras el golpe final el combo vuelve a empezar")
	await _until_idle()
	await _tick(30)
	_starts.clear()
	await _tap()
	await _until_idle()
	await _tick(8)
	await _tap()
	_ok(_seq() == "J1,J2", "la ventana de combo sigue abierta tras terminar el golpe")
	await _until_idle()
	await _done(world)


func _test_rapid_and_hold() -> void:
	var world: Node2D = await _setup()
	await _tap()
	await _tap()
	_ok(_seq() == "J1", "una segunda pulsación temprana espera en el buffer")
	await _until_idle()
	_ok(_seq() == "J1,J2", "el buffer ejecuta el segundo golpe")
	await _tick(30)
	_starts.clear()
	for _i in 12:
		await _tap(KEY_J, 1)
		await _tick(3)
	await _until_idle()
	_ok(_seq().begins_with("J1,J2,J3") and not _alia_ref.combat.is_attacking(), "pulsaciones rápidas encadenan en orden y no bloquean (%s)" % _seq())
	_ok(_alia_ref.combat.light_hitbox.damage >= 8, "el buffer no aplica penalización por machaque")
	await _tick(30)
	_starts.clear()
	_key(KEY_J, true)
	for i in 90:
		if i > 20 and i % 3 == 0:
			_key(KEY_J, true, true)
		await _tick()
	_key(KEY_J, false)
	await _tick(10)
	_ok(_seq() == "J1" and not _alia_ref.combat.is_attacking(), "mantener J con eco de teclado da un solo golpe")
	await _done(world)


func _test_interruptions() -> void:
	var world: Node2D = await _setup()
	await _tap()
	await _until_idle()
	await _tick(30)
	await _tap()
	_ok(_seq() == "J1,J1", "esperar más que la ventana reinicia el combo")
	await _until_phase("RECOVERY")
	await _tick(4)
	await _tap(KEY_L)
	_ok(_alia_ref.combat.is_dodging() and not _view.light_slash.is_trail_visible(), "el dash cancela la recuperación y limpia la estela")
	await _tick(60)
	_starts.clear()
	await _tap()
	await _tap()
	_alia_ref.call("_on_damaged", 1, &"enemy")
	await _tick(40)
	_ok(_seq() == "J1" and not _alia_ref.combat.is_attacking() and not _view.light_slash.is_trail_visible(), "recibir daño corta el combo y descarta el buffer")
	await _done(world)


func _test_damage(side: float) -> void:
	var label: String = "derecha" if side > 0.0 else "izquierda"
	var world: Node2D = await _setup(side)
	var enemy: EnemyBase = _enemy(world, side)
	await _tick(5)
	var losses: Array[int] = []
	var aligned: bool = true
	var before: int = 300
	for i in 3:
		await _next(i + 1)
		for _k in 60:
			_pin(enemy, side)
			await _tick()
			if _alia_ref.combat.light_hitbox.active:
				aligned = aligned and signf(_alia_ref.combat.light_hitbox.position.x) == side
			if _view.light_slash.is_trail_visible():
				aligned = aligned and _view.light_slash.facing == side and _view.light_slash.hit == i + 1
			if _alia_ref.combat.get_phase_name() == "RECOVERY":
				break
		losses.append(before - enemy.health.current_health)
		before = enemy.health.current_health
	# Un enemigo aturdido es vulnerable y recibe 1.3 veces el daño.
	var base: Array[int] = [8, 9, 13]
	var exact: bool = true
	for i in 3:
		exact = exact and (losses[i] == base[i] or losses[i] == int(round(float(base[i]) * 1.3)))
	_ok(exact, "%s: daño real de un impacto por golpe (%s)" % [label, str(losses)])
	_ok(aligned and _view.body_sprite.flip_h == (side < 0.0), "%s: cuerpo, hitbox y estela alineados" % label)
	_ok(_view.light_slash.impact_count == 3, "%s: un efecto de impacto por contacto" % label)
	await _until_idle()
	await _tick(30)
	_starts.clear()
	_pin(enemy, side)
	await _tap()
	for _k in 30:
		if CombatFeedback.is_hitstop_active():
			break
		await runner.get_tree().physics_frame
	var frozen: bool = CombatFeedback.is_hitstop_active()
	_key(KEY_J, true)
	await runner.get_tree().physics_frame
	await runner.get_tree().physics_frame
	_key(KEY_J, false)
	await _until_idle()
	_ok(frozen and _seq() == "J1,J2", "%s: una pulsación durante el hitstop se conserva" % label)
	await _done(world)


func _test_mixed() -> void:
	var world: Node2D = await _setup()
	await _tap()
	await _until_phase("RECOVERY")
	await _tick(9)
	await _tap(KEY_K)
	await _until_phase("ACTIVE", 60)
	await _until_idle()
	_ok(_seq() == "J1,heavy", "K guardado al final de J se ejecuta después (%s)" % _seq())
	_starts.clear()
	_alia_ref.energy.current_energy = 100.0
	await _tap(KEY_K)
	await _until_phase("RECOVERY")
	await _tick(12)
	await _tap()
	await _until_idle()
	_ok(_seq() == "heavy,J1", "J guardado al final de K inicia un combo nuevo (%s)" % _seq())
	_ok(not _view.heavy_slash.is_trail_visible() and not _view.light_slash.is_trail_visible(), "alternar J y K no deja estelas")
	await _done(world)


func _test_moving() -> void:
	var world: Node2D = await _setup()
	_key(KEY_D, true)
	await _tick(25)
	var running: float = _alia_ref.velocity.x
	await _tap()
	await _until_phase("ACTIVE")
	await _tick(2)
	_ok(running > 80.0 and _view.current_clip() == "light_1" and _alia_ref.velocity.x < running, "atacar corriendo frena y muestra el golpe")
	_key(KEY_D, false)
	_key(KEY_A, true)
	await _tick(3)
	_ok(_alia_ref.get_facing_sign() > 0.0, "no se gira a mitad del golpe")
	await _until_idle()
	await _tick(20)
	_ok(_alia_ref.velocity.x < -40.0 and _view.current_clip() in ["start", "walk", "run", "turn"], "al terminar se reanuda el movimiento")
	_key(KEY_A, false)
	await _tick(30)
	_alia_ref.set("_move_state", AliaMarker.MoveState.LAND)
	_alia_ref.set("_land_timer", 0.1)
	await _tap()
	await _tick()
	_ok(_view.current_clip() == "light_1", "atacar al aterrizar muestra el golpe")
	await _until_idle()
	await _tick(30)
	_starts.clear()
	await _tap(KEY_SPACE, 6)
	await _tap()
	_ok(_seq() == "air", "J en el aire sigue siendo ataque aéreo")
	await _done(world)


## Enemigo libre, con su IA y su empuje. Solo se amplía la vida y se apaga el bloqueo.
func _free_enemy(world: Node2D, side: float, distance: float) -> EnemyBase:
	var enemy: EnemyBase = EnemyFactory.spawn("condemned_soldier", world, Vector2(1000 + side * distance, FLOOR_Y - 1.0))
	enemy.stats.block_chance = 0.0
	enemy.health.max_health = 300
	enemy.health.current_health = 300
	return enemy


func _test_free_enemy(side: float) -> void:
	var label: String = "derecha" if side > 0.0 else "izquierda"
	var world: Node2D = await _setup(side)
	var enemy: EnemyBase = _free_enemy(world, side, 20.0)
	await _tick(5)
	var start: float = enemy.global_position.x
	var pushes: Array[float] = []
	var lift: float = 0.0
	var floor_y: float = enemy.global_position.y
	for i in 3:
		var from: float = enemy.global_position.x
		await _next(i + 1)
		await _until_phase("RECOVERY")
		if i < 2:
			lift = maxf(lift, floor_y - enemy.global_position.y)
			pushes.append((enemy.global_position.x - from) * side)
		else:
			var far: float = 0.0
			for _k in 40:
				await _tick()
				far = maxf(far, (enemy.global_position.x - from) * side)
			pushes.append(far)
	_ok(_seq() == "J1,J2,J3" and _view.light_slash.impact_count == 3, "%s: los tres golpes conectan con un enemigo libre" % label)
	_ok(absf(_alia_ref.global_position.x - 1000.0) < 1.0, "%s: ALIA no necesita perseguir" % label)
	_ok(pushes[0] > 0.5 and pushes[0] < 5.0 and pushes[1] < 5.0 and lift < 2.0, "%s: los golpes 1 y 2 empujan poco (%s)" % [label, str(pushes)])
	_ok(pushes[2] > 15.0 and pushes[2] < 40.0 and (enemy.global_position.x - start) * side > 10.0, "%s: el remate empuja con claridad" % label)
	await _done(world)


func _test_knockback() -> void:
	var world: Node2D = await _setup()
	var enemy: EnemyBase = _free_enemy(world, 1.0, 20.0)
	enemy.combat.cooldown = 99.0
	await _tick(5)
	var from: float = enemy.global_position.x
	await _tap(KEY_K)
	var far: float = 0.0
	var top_speed: float = 0.0
	for _k in 90:
		await _tick()
		far = maxf(far, enemy.global_position.x - from)
		top_speed = maxf(top_speed, absf(enemy.velocity.x))
	_ok(enemy.health.current_health < 300 and top_speed <= 200.5, "el empuje de K no acumula velocidad")
	_ok(far > 30.0 and far < 60.0, "K conserva un empuje razonable (%.1f px)" % far)
	_ok(enemy.movement.knockback == Vector2.ZERO, "el empuje se extingue")
	var flyer: EnemyBase = EnemyFactory.spawn("winged_devourer", world, Vector2(1100, FLOOR_Y - 80.0))
	flyer.combat.cooldown = 99.0
	await _tick(2)
	var from_y: float = flyer.global_position.y
	flyer.apply_knockback_from_hit(_alia_ref.combat.heavy_hitbox)
	flyer.apply_stun_from_hit(_alia_ref.combat.heavy_hitbox)
	var rise: float = 0.0
	for _k in 30:
		await _tick()
		rise = maxf(rise, from_y - flyer.global_position.y)
	_ok(rise > 5.0 and rise < 30.0, "el impulso vertical de un enemigo volador se amortigua (%.1f px)" % rise)
	await _done(world)
