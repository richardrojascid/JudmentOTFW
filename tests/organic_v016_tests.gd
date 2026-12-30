class_name OrganicV016Tests
extends RefCounted

## Pruebas de V0.1.6: orientación de enemigos, locomoción de ALIA y AnimationLab.

const ENEMIES: PackedStringArray = ["condemned_soldier", "winged_devourer", "ruin_guardian", "wandering_soul", "abyss_herald"]
const SIDES: Array[float] = [-1.0, 1.0]
const FLOOR_Y: float = 320.0

var runner: Node
var check: Callable
var _seen: PackedStringArray = PackedStringArray()


func run(host: Node, assert_fn: Callable) -> void:
	runner = host
	check = assert_fn
	_test_facing_unit()
	_test_library()
	_test_animator_unit()
	_test_secondary_unit()
	await _test_enemy_facing()
	await _test_enemy_attacks()
	await _test_facing_lock()
	await _test_locomotion()
	await _test_jump_assists()
	await _test_lab()


func _ok(condition: bool, message: String) -> void:
	check.call(condition, message)


func _frames(count: int) -> void:
	for _i in count:
		await runner.get_tree().physics_frame


func _world() -> Node2D:
	var world: Node2D = Node2D.new()
	runner.add_child(world)
	var body: StaticBody2D = StaticBody2D.new()
	body.name = "Floor"
	body.collision_layer = 1
	body.position = Vector2(1000, FLOOR_Y + 20)
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(2000, 40)
	shape.shape = rect
	body.add_child(shape)
	world.add_child(body)
	var pool: EnemyProjectilePool = EnemyProjectilePool.new()
	world.add_child(pool)
	return world


func _alia(world: Node2D, x: float) -> AliaMarker:
	var packed: PackedScene = load("res://scenes/player/alia_marker.tscn") as PackedScene
	var alia: AliaMarker = packed.instantiate() as AliaMarker
	alia.position = Vector2(x, FLOOR_Y)
	world.add_child(alia)
	alia.health.max_health = 1000
	alia.health.current_health = 1000
	return alia


func _free(world: Node) -> void:
	Input.action_release("jump")
	world.queue_free()
	await runner.get_tree().process_frame
	await runner.get_tree().process_frame


func _test_facing_unit() -> void:
	var facing: EnemyFacing = EnemyFacing.new()
	var sprite: Sprite2D = Sprite2D.new()
	sprite.offset = Vector2(10, -5)
	var anchor: Node2D = Node2D.new()
	facing.configure(-1.0, 8.0, 1.0)
	facing.bind_sprite(sprite)
	facing.bind_anchor(anchor, 12.0)
	_ok(sprite.flip_h and facing.visual_direction() == 1.0, "arte nativo a la izquierda se voltea para mirar a la derecha")
	_ok(sprite.offset.x == -10.0 and anchor.position.x == 12.0, "el pivote y el arma se reflejan al voltear")
	_ok(not facing.face_delta(-5.0) and facing.direction == 1.0, "dentro de la tolerancia no hay giro")
	_ok(facing.face_delta(-20.0) and not sprite.flip_h and sprite.offset.x == 10.0 and anchor.position.x == -12.0, "fuera de la tolerancia gira a la izquierda")
	facing.lock()
	_ok(not facing.face_delta(50.0) and facing.direction == -1.0, "el bloqueo conserva la dirección")
	facing.unlock()
	_ok(facing.face_delta(50.0), "al desbloquear vuelve a girar")
	facing.configure(1.0, 8.0, -1.0)
	_ok(sprite.flip_h, "arte nativo a la derecha se voltea para mirar a la izquierda")
	facing.configure(0.0, 8.0, -1.0)
	_ok(not sprite.flip_h, "arte simétrico no se voltea")
	facing.free()
	sprite.free()
	anchor.free()
	var bosses: int = 0
	for key: int in EnemyFactory.ARCHETYPE_TO_ID.keys():
		if EnemyStats.for_id(EnemyFactory.id_from_archetype(key)).is_miniboss:
			bosses += 1
	_ok(bosses == 1 and EnemyStats.for_id("abyss_herald").is_miniboss, "el único jefe existente es el Heraldo del Abismo")


func _test_library() -> void:
	var valid: bool = true
	for clip: String in AliaAnimationLibrary.clip_ids():
		for pose: String in AliaAnimationLibrary.poses(clip):
			if AliaAnimationLibrary.pose_data(pose).is_empty():
				valid = false
	_ok(valid, "todos los clips usan poses existentes del atlas")
	_ok(AliaAnimationLibrary.source("run") == AliaAnimationLibrary.Source.FRAMES, "correr usa fotogramas propios")
	_ok(AliaAnimationLibrary.source("dash") == AliaAnimationLibrary.Source.PROCEDURAL, "dash se marca como procedural")
	_ok(AliaAnimationLibrary.source("idle_variation_1") == AliaAnimationLibrary.Source.PROCEDURAL and AliaAnimationLibrary.source("air_power") == AliaAnimationLibrary.Source.PREPARED, "las inactividades son provisionales y los poderes aéreos quedan preparados")


func _test_animator_unit() -> void:
	var anim: AliaLocomotionAnimator = AliaLocomotionAnimator.new()
	var dt: float = 1.0 / 60.0
	anim.notify_jump(false)
	_ok(anim.phase == "jump_anticipation", "fase de anticipación al saltar")
	for _i in 4:
		anim.update(dt, Vector2(0, -200), false, 0.0, "AIR", 0.0)
	_ok(anim.phase == "jump_impulse", "fase de impulso")
	for _i in 6:
		anim.update(dt, Vector2(0, -150), false, 0.0, "AIR", 0.0)
	_ok(anim.phase == "jump_rise", "fase de ascenso")
	anim.update(dt, Vector2(0, -10), false, 0.0, "AIR", 0.0)
	_ok(anim.phase == "jump_apex", "fase de punto máximo")
	anim.update(dt, Vector2(0, 150), false, 0.0, "AIR", 0.0)
	_ok(anim.phase == "fall", "fase de descenso")
	anim.notify_land(250.0)
	_ok(anim.phase == "land", "fase de aterrizaje")
	for _i in 8:
		anim.update(dt, Vector2.ZERO, true, 0.0, "GROUND", 0.0)
	_ok(anim.phase == "land_recover", "fase de recuperación")
	for _i in 12:
		anim.update(dt, Vector2.ZERO, true, 0.0, "GROUND", 0.0)
	_ok(anim.phase == "idle", "el aterrizaje no deja una pose congelada")
	anim.notify_land(250.0)
	for _i in 8:
		anim.update(dt, Vector2(60, 0), true, 1.0, "GROUND", 0.0)
	_ok(anim.phase != "land" and anim.phase != "land_recover", "moverse cancela la recuperación del aterrizaje")
	var integer_only: bool = true
	for clip: String in AliaAnimationLibrary.clip_ids():
		var offset: Vector2 = AliaLocomotionAnimator.sample_offset(clip, 0.07, 0.6)
		if offset != offset.round():
			integer_only = false
	_ok(integer_only, "el movimiento procedural usa píxeles enteros")


func _test_secondary_unit() -> void:
	var motion: AliaSecondaryMotion = AliaSecondaryMotion.new()
	for _i in 60:
		motion.update(1.0 / 60.0, Vector2(148, 0), "run")
	_ok(motion.offset("hair").x < 0.0, "el cabello se arrastra en contra de la velocidad")
	_ok(motion.offset("hair").length() <= 4.01 and motion.offset("torso").length() <= 1.51, "el movimiento secundario es moderado")
	motion.reset()
	motion.wind = Vector2(1, 0)
	for _i in 60:
		motion.update(1.0 / 60.0, Vector2.ZERO, "idle")
	_ok(motion.offset("cloth").x > 0.5, "la vestimenta responde al viento")
	_ok(motion.offset("breath").y != 0.0, "el canal de respiración oscila")


func _hold(alia: AliaMarker, pos: Vector2, frames: int) -> void:
	for _i in frames:
		alia.global_position = pos
		alia.velocity = Vector2.ZERO
		await _frames(1)


func _spawn(world: Node2D, id: String) -> EnemyBase:
	var enemy: EnemyBase = EnemyFactory.spawn(id, world, Vector2(1000, FLOOR_Y - 1.0))
	enemy.stats.block_chance = 0.0
	return enemy


func _test_enemy_facing() -> void:
	var world: Node2D = _world()
	var alia: AliaMarker = _alia(world, 900)
	alia.set_physics_process(false)
	for id: String in ENEMIES:
		var enemy: EnemyBase = _spawn(world, id)
		enemy.combat.cooldown = 99.0
		var base_offset: float = -enemy.sprite.offset.x if enemy.sprite.flip_h else enemy.sprite.offset.x
		for side: float in SIDES:
			var label: String = "izquierda" if side < 0.0 else "derecha"
			var y: float = enemy.global_position.y
			await _hold(alia, Vector2(enemy.global_position.x + side * 90.0, y), 12)
			_ok(enemy.get_facing_sign() == side, "%s: lógica hacia ALIA a la %s" % [id, label])
			# Las cinco artes principales miran a la izquierda: solo se voltean hacia la derecha.
			_ok(enemy.sprite.flip_h == (side > 0.0) and enemy.facing_controller.visual_direction() == side, "%s: sprite mira a ALIA a la %s" % [id, label])
			_ok(is_equal_approx(enemy.sprite.offset.x, -base_offset if side > 0.0 else base_offset), "%s: pivote estable a la %s" % [id, label])
			_ok(signf(enemy.weapon_anchor.position.x) == side and signf(enemy.attack_hitbox.position.x) == side, "%s: arma y hitbox a la %s" % [id, label])
			var name_label: Label = enemy.get_node("NameLabel") as Label
			_ok(enemy.scale == Vector2.ONE and name_label.scale == Vector2.ONE and enemy.sprite.scale.x > 0.0, "%s: cuerpo y texto sin invertir" % id)
		enemy.free()
	var dummy: EnemyBase = _spawn(world, "training_dummy")
	await _hold(alia, Vector2(960, FLOOR_Y), 5)
	_ok(not dummy.sprite.flip_h and dummy.facing_controller.native_facing == 0.0, "el maniquí simétrico no se voltea")
	await _free(world)


func _test_enemy_attacks() -> void:
	var world: Node2D = _world()
	var alia: AliaMarker = _alia(world, 900)
	alia.set_physics_process(false)
	for id: String in ENEMIES:
		for side: float in SIDES:
			var label: String = "izquierda" if side < 0.0 else "derecha"
			var enemy: EnemyBase = _spawn(world, id)
			enemy.brain.state = EnemyBrain.BrainState.CHASE
			var dist: float = 80.0 if enemy.stats.ranged else 24.0
			var stand: Vector2 = Vector2(1000 + side * dist, FLOOR_Y - 1.0)
			alia.health.current_health = 1000
			alia.hurtbox.set_invulnerable(false)
			var aligned: bool = false
			var telegraphed: bool = false
			for _i in 150:
				alia.global_position = stand
				await _frames(1)
				if enemy.get_ai_state_name() == "TELEGRAPH":
					telegraphed = enemy.combat.facing == side and enemy.facing_controller.visual_direction() == side
					if enemy.combat.telegraph_view != null:
						telegraphed = telegraphed and enemy.combat.telegraph_view.facing == side
				if enemy.attack_hitbox.active and signf(enemy.attack_hitbox.position.x) == side and signf(enemy.attack_hitbox.knockback_x) == side:
					aligned = true
				if enemy.stats.ranged and enemy.combat.facing == side and enemy.combat.cooldown > 0.0:
					aligned = true
				if alia.health.current_health < 1000 and aligned:
					break
			_ok(telegraphed, "%s: anticipación hacia la %s" % [id, label])
			_ok(aligned, "%s: ataque alineado hacia la %s" % [id, label])
			_ok(alia.health.current_health < 1000, "%s: daña a ALIA hacia la %s" % [id, label])
			enemy.free()
			await _frames(2)
	var herald: EnemyBase = _spawn(world, "abyss_herald")
	herald.set_physics_process(false)
	for pattern: String in ["area", "shockwave"]:
		for side: float in SIDES:
			alia.global_position = herald.global_position + Vector2(side * 30.0, 0)
			alia.health.current_health = 1000
			alia.hurtbox.set_invulnerable(false)
			await _frames(2)
			herald.combat.start_attack(pattern, side)
			for _i in 60:
				await _frames(1)
				if alia.health.current_health < 1000:
					break
			herald.combat.end_attack()
			_ok(alia.health.current_health < 1000, "Heraldo: %s alcanza el lado %d" % [pattern, int(side)])
	await _free(world)


func _test_facing_lock() -> void:
	var world: Node2D = _world()
	var alia: AliaMarker = _alia(world, 976)
	alia.set_physics_process(false)
	alia.hurtbox.set_invulnerable(true)
	for id: String in ["condemned_soldier", "ruin_guardian", "winged_devourer", "abyss_herald"]:
		var enemy: EnemyBase = _spawn(world, id)
		enemy.brain.state = EnemyBrain.BrainState.CHASE
		var stand: Vector2 = Vector2(976, FLOOR_Y - 1.0)
		for _i in 60:
			await _hold(alia, stand, 1)
			if enemy.get_ai_state_name() == "TELEGRAPH":
				break
		_ok(enemy.facing_controller.locked and enemy.get_facing_sign() == -1.0, "%s: bloquea la dirección al atacar" % id)
		var kept: bool = true
		for _i in 120:
			await _hold(alia, Vector2(enemy.global_position.x + 40.0, FLOOR_Y - 1.0), 1)
			if enemy.get_ai_state_name() in ["TELEGRAPH", "ATTACK"]:
				kept = kept and enemy.get_facing_sign() == -1.0
			else:
				break
		_ok(kept, "%s: mantiene la dirección durante el ataque" % id)
		_ok(not enemy.facing_controller.locked and enemy.get_facing_sign() == 1.0 and enemy.facing_controller.visual_direction() == 1.0, "%s: se reorienta al terminar el ataque" % id)
		enemy.free()
	var herald: EnemyBase = _spawn(world, "abyss_herald")
	herald.brain.state = EnemyBrain.BrainState.CHASE
	herald.brain.pattern_index = 1
	for _i in 30:
		await _hold(alia, Vector2(976, FLOOR_Y - 1.0), 1)
		if herald.get_ai_state_name() == "TELEGRAPH":
			break
	_ok(herald.brain.announced_pattern == "area" and not herald.facing_controller.locked, "Heraldo: el ataque de área no bloquea la dirección")
	await _free(world)


func _record(_previous: String, current: String) -> void:
	_seen.append(current)


func _settle(alia: AliaMarker, x: float, dir: float) -> void:
	Input.action_release("jump")
	alia.scripted_input_enabled = true
	alia.scripted_axis = 0.0
	alia.global_position = Vector2(x, FLOOR_Y - 1.0)
	alia.velocity = Vector2.ZERO
	alia.set("_facing", dir)
	await _frames(30)
	_seen.clear()


func _press_jump() -> void:
	Input.action_press("jump")
	await _frames(2)


func _test_locomotion() -> void:
	var world: Node2D = _world()
	var alia: AliaMarker = _alia(world, 1000)
	var view: AliaPresentation = alia.get_node("AliaPresentation") as AliaPresentation
	view.locomotion_phase_changed.connect(_record)
	var body_shape: CollisionShape2D = alia.get_node("CollisionShape2D") as CollisionShape2D
	_ok(view.rig.layer_node("wings") != null and view.rig.layer_node("hair_back") != null and view.rig.layer_node("weapon") != null, "capas de alas, cabello y arma preparadas")
	_ok(view.find_children("*", "CollisionObject2D", true, false).is_empty(), "las capas gráficas no contienen colisiones")
	for dir: float in SIDES:
		var label: String = "izquierda" if dir < 0.0 else "derecha"
		await _settle(alia, 1000, dir)
		alia.scripted_axis = 0.7 * dir
		await _frames(2)
		_ok(alia.velocity.x * dir > 10.0, "%s: respuesta inmediata al moverse" % label)
		await _frames(25)
		_ok(_seen.has("start") and view.locomotion_phase() == "walk", "%s: inicio y caminar" % label)
		alia.scripted_axis = dir
		await _frames(20)
		_ok(view.locomotion_phase() == "run" and view.body_sprite.flip_h == (dir < 0.0), "%s: correr con el sprite orientado" % label)
		_ok(is_equal_approx(absf(view.body_sprite.scale.x), view.body_sprite.scale.y) and view.body_sprite.rotation == 0.0, "%s: sin deformar píxeles" % label)
		alia.scripted_axis = -dir
		await _frames(3)
		_ok(_seen.has("turn") and alia.get_facing_sign() == -dir, "%s: cambio de dirección" % label)
		await _frames(25)
		alia.scripted_axis = 0.0
		await _frames(30)
		_ok(_seen.has("brake") and view.locomotion_phase() == "idle" and alia.velocity.x == 0.0, "%s: frenado y vuelta a reposo" % label)

		await _settle(alia, 1000, dir)
		alia.scripted_axis = dir
		await _press_jump()
		_ok(alia.velocity.y < 0.0 and not alia.is_on_floor(), "%s: el salto despega sin esperar la anticipación" % label)
		await _frames(16)
		Input.action_release("jump")
		await _frames(6)
		alia.scripted_axis = 0.0
		await _frames(60)
		var ordered: bool = true
		var last: int = -1
		for phase: String in ["jump_anticipation", "jump_impulse", "jump_rise", "jump_apex", "fall", "land", "land_recover"]:
			var at: int = _seen.find(phase)
			ordered = ordered and at > last
			last = at
		_ok(ordered, "%s: fases del salto en orden (%s)" % [label, ",".join(_seen)])
		_ok(alia.get_move_state_name() == "GROUND" and view.locomotion_phase() == "idle", "%s: sin estado bloqueado tras saltar" % label)

		await _settle(alia, 1000, dir)
		await _press_jump()
		await _frames(10)
		Input.action_release("jump")
		await _frames(3)
		await _press_jump()
		_ok(alia.used_double_jump() and _seen.has("double_jump"), "%s: doble salto" % label)
		Input.action_release("jump")
		await _frames(90)
		_ok(alia.get_move_state_name() == "GROUND" and view.locomotion_phase() == "idle", "%s: sin estado bloqueado tras doble salto" % label)

		await _settle(alia, 1000, dir)
		var x0: float = alia.global_position.x
		alia.combat.try_dodge()
		await _frames(4)
		_ok(view.locomotion_phase() == "dash" and alia.velocity.x * dir > 150.0, "%s: dash" % label)
		await _frames(50)
		_ok((alia.global_position.x - x0) * dir > 30.0, "%s: el dash avanza en su dirección" % label)
		_ok(alia.get_move_state_name() == "GROUND" and not alia.combat.is_dodging() and view.locomotion_phase() == "idle", "%s: sin estado bloqueado tras dash" % label)
		_ok(body_shape.position == Vector2(0, -14) and body_shape.scale == Vector2.ONE, "%s: colisión independiente de la animación" % label)
	await _free(world)


func _test_jump_assists() -> void:
	var world: Node2D = _world()
	var alia: AliaMarker = _alia(world, 1990)
	await _settle(alia, 1990, 1.0)
	alia.scripted_axis = 1.0
	for _i in 60:
		await _frames(1)
		if not alia.is_on_floor():
			break
	await _frames(2)
	await _press_jump()
	_ok(alia.velocity.y < 0.0 and not alia.used_double_jump(), "coyote time conservado")
	await _settle(alia, 1000, 1.0)
	alia.set("_air_jumps_left", 0)
	alia.global_position = Vector2(1000, FLOOR_Y - 60.0)
	await _frames(2)
	alia.set("_air_jumps_left", 0)
	alia.set("_coyote_timer", 0.0)
	for _i in 60:
		await _frames(1)
		if alia.global_position.y > FLOOR_Y - 12.0:
			break
	await _press_jump()
	await _frames(6)
	_ok(alia.velocity.y < 0.0 and not alia.used_double_jump(), "jump buffer conservado")
	await _settle(alia, 1000, 1.0)
	await _press_jump()
	await _frames(35)
	_ok(alia.is_gliding(), "mantener salto tras el punto máximo sigue activando el planeo")
	await _free(world)


func _test_lab() -> void:
	var packed: PackedScene = load(AnimationLab.SCENE_PATH) as PackedScene
	var lab: AnimationLab = packed.instantiate() as AnimationLab
	runner.add_child(lab)
	await _frames(2)
	lab.select_clip_id("run")
	var before: int = lab.clip_index
	lab.handle_key(KEY_PERIOD)
	_ok(lab.clip_index == before + 1 and lab.presentation.current_clip() == lab.clips[lab.clip_index], "AnimationLab cambia de clip")
	lab.select_clip_id("run")
	lab.handle_key(KEY_P)
	_ok(lab.paused and lab.presentation.paused, "AnimationLab pausa")
	lab.handle_key(KEY_N)
	_ok(lab.presentation.current_frame() == 1 and lab.presentation.current_pose() == "run_1", "AnimationLab avanza un fotograma")
	lab.handle_key(KEY_M)
	_ok(lab.presentation.current_frame() == 0, "AnimationLab retrocede un fotograma")
	lab.handle_key(KEY_P)
	lab.handle_key(KEY_MINUS)
	_ok(lab.presentation.playback_speed == 0.5, "AnimationLab ajusta la velocidad")
	lab.handle_key(KEY_EQUAL)
	lab.handle_key(KEY_O)
	_ok(not lab.overlay.show_pivots, "AnimationLab oculta pivotes")
	lab.handle_key(KEY_O)
	lab.select_clip_id("light_1")
	lab.handle_key(KEY_H)
	_ok(lab.overlay.show_pivots and lab.overlay.boxes.size() == 3, "AnimationLab muestra pivotes y hitboxes")
	lab.handle_key(KEY_C)
	lab.handle_key(KEY_V)
	_ok(lab.comparing and lab.compare_alia.visible and lab.compare_presentation.current_clip() == lab.clips[lab.compare_index], "AnimationLab compara dos animaciones")
	lab.toggle_fps_recording()
	lab.sample_fps(60.0)
	lab.sample_fps(50.0)
	var report: String = lab.stop_fps_recording("user://test_fps.csv")
	_ok(report.contains("55.0") and FileAccess.file_exists("user://test_fps.csv"), "AnimationLab registra FPS")
	lab.run_demo("jump")
	await _frames(100)
	_ok(lab.phase_log.has("jump_rise") and lab.phase_log.has("land"), "AnimationLab prueba el salto")
	_ok(lab.phase_log.find("land") > lab.phase_log.find("jump_rise"), "AnimationLab no simula un aterrizaje al entrar en vivo")
	lab.run_demo("turn")
	await _frames(80)
	_ok(lab.phase_log.has("turn"), "AnimationLab prueba el giro")
	lab.run_demo("land")
	await _frames(60)
	_ok(lab.phase_log.has("land"), "AnimationLab prueba el aterrizaje")
	lab.set_speed_index(1)
	await _frames(2)
	_ok(is_equal_approx(Engine.time_scale, 0.25), "AnimationLab mantiene la cámara lenta en vivo")
	await _free(lab)
	_ok(Engine.time_scale == 1.0, "AnimationLab restaura la escala de tiempo")
