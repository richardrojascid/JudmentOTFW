class_name EnemyPatrolV017Tests
extends LightComboV0162Tests

## Comportamiento de los enemigos terrestres en la Costa real tras corregir la detección de bordes.

const SPEEDUP: int = 8

var _room: CostaApocalipsisSala01
var _sped_up: bool = false
var _fps_before: int = 60


func run(host: Node, assert_fn: Callable) -> void:
	runner = host
	check = assert_fn
	await _test_safe_spawn()
	await _test_ground_roaming()
	await _test_herald_arena()
	await _test_combo_on_chaser()
	await _test_combo_standing()
	SaveManager.end_isolation()
	JudgmentSystem.load_from_save()


func _ok(condition: bool, message: String) -> void:
	check.call(condition, "Patrulla: " + message)


## Acelera la espera conservando el mismo paso de simulación.
func _fast(on: bool) -> void:
	if on and not _sped_up:
		_fps_before = Engine.max_fps
	_sped_up = on
	var k: int = SPEEDUP if on else 1
	Engine.physics_ticks_per_second = 60 * k
	Engine.max_physics_steps_per_frame = 8 if not on else 16
	CombatFeedback.base_time_scale = float(k)
	Engine.time_scale = float(k)
	Engine.max_fps = 0 if on else _fps_before


func _wait(count: int) -> void:
	for _i in count:
		await runner.get_tree().physics_frame


func _open() -> void:
	SaveManager.isolate()
	JudgmentSystem.load_from_save()
	_room = (load(CostaApocalipsisSala01.SCENE_PATH) as PackedScene).instantiate() as CostaApocalipsisSala01
	runner.add_child(_room)
	_alia_ref = _room.get_node("World/AliaMarker") as AliaMarker
	_view = _alia_ref.get_node("AliaPresentation") as AliaPresentation
	_starts.clear()
	await _tick(5)


func _close() -> void:
	if _sped_up:
		_fast(false)
	await _done(_room)


func _put(x: float, y: float = 318.0) -> void:
	_alia_ref.global_position = Vector2(x, y)
	_alia_ref.velocity = Vector2.ZERO


## Espera a que el encuadre de la arena permita cerrar el combate.
func _wait_arena(arena: HeraldArena, limit: int = 240) -> void:
	for _i in limit:
		if arena != null and arena.active and arena.has_herald():
			return
		await runner.get_tree().physics_frame


func _tough() -> void:
	_alia_ref.health.max_health = 100000
	_alia_ref.health.current_health = 100000


func _enemies() -> Array[EnemyBase]:
	var list: Array[EnemyBase] = []
	for node: Node in runner.get_tree().get_nodes_in_group("enemies"):
		if node is EnemyBase and not node.is_queued_for_deletion():
			list.append(node as EnemyBase)
	return list


func _enemy_at(x: float) -> EnemyBase:
	for enemy: EnemyBase in _enemies():
		if is_equal_approx(enemy.home_position.x, x):
			return enemy
	return null


func _keep_only(kept: EnemyBase) -> void:
	_room.director.process_mode = Node.PROCESS_MODE_DISABLED
	for enemy: EnemyBase in _enemies():
		if enemy != kept:
			enemy.free()
	if kept != null:
		kept.set_physics_process(true)


func _test_safe_spawn() -> void:
	await _open()
	var points: Array[Vector2] = [_alia_ref.global_position]
	for node: Node in runner.get_tree().get_nodes_in_group("respawn_point"):
		points.append((node as Node2D).global_position)
	_ok(points.size() >= 2, "la Costa tiene punto de aparición y punto de control")
	for i in points.size():
		if i > 0:
			EventBus.player_respawn_requested.emit(points[i])
			await _tick(10)
		_fast(true)
		var soldier: EnemyBase = _enemy_at(260.0)
		var hp: int = _alia_ref.health.current_health
		var calm: bool = soldier != null and absf(_alia_ref.global_position.x - points[i].x) < 4.0
		var idle_seen: bool = false
		for _f in 30 * 60:
			await runner.get_tree().physics_frame
			for enemy: EnemyBase in _enemies():
				if not enemy.stats.is_dummy and enemy.get_ai_state_name() != "PATROL":
					calm = false
			idle_seen = idle_seen or _view.idle_controller.is_playing()
		_fast(false)
		_ok(calm and _alia_ref.health.current_health == hp and idle_seen, "30 s sin tocar nada en x=%.0f: nadie ataca y aparece una inactividad" % points[i].x)
	# Provocar al primer soldado y volver al punto de control.
	var first: EnemyBase = _enemy_at(260.0)
	first.global_position.x = 260.0
	_put(170.0)
	_fast(true)
	await _wait(40)
	var provoked: bool = first.get_ai_state_name() == "CHASE"
	# El último punto puede ser el control previo a la arena; el regreso se mide en el control inicial.
	var home_checkpoint: float = points[0].x
	for p: Vector2 in points:
		if p.x < 400.0:
			home_checkpoint = p.x
	_put(home_checkpoint)
	await _wait(180)
	_ok(provoked and first.get_ai_state_name() == "PATROL", "el primer soldado deja de perseguir si ALIA vuelve al punto de control")
	await _close()


func _test_ground_roaming() -> void:
	await _open()
	_tough()
	_room.director._spawn_encounter(_room.director._encounters[-1], 1)
	await _tick(5)
	_room.director.process_mode = Node.PROCESS_MODE_DISABLED
	var walkers: Array[EnemyBase] = []
	for enemy: EnemyBase in _enemies():
		if enemy.stats.flying or enemy.stats.is_dummy:
			enemy.free()
		else:
			enemy.set_physics_process(false)
			walkers.append(enemy)
	_ok(walkers.size() == 6, "están todos los enemigos terrestres de la Costa")
	_alia_ref.set_physics_process(false)
	_room.herald_arena.set_physics_process(false)
	await runner.get_tree().physics_frame
	for enemy: EnemyBase in walkers:
		var home: float = enemy.home_position.x
		var inside: bool = true
		var lo: float = INF
		var hi: float = -INF
		var chased: bool = false
		# 20 s de provocación a ambos lados, 30 s de patrulla y 10 s de observación final.
		for f in 60 * 60:
			if f == 0:
				_put(home + 90.0)
			elif f == 400:
				_put(home - 90.0)
			elif f == 800:
				_put(home + (170.0 if home < 1500.0 else 200.0))
			elif f == 1200:
				_put(home + (300.0 if home < 1500.0 else -300.0))
			enemy._physics_process(1.0 / 60.0)
			var p: Vector2 = enemy.global_position
			inside = inside and p.y < 330.0 and p.x > 0.0 and p.x < 2004.0 and absf(p.x - home) < enemy.stats.chase_limit + 40.0
			chased = chased or enemy.brain.state == EnemyBrain.BrainState.CHASE
			if f >= 50 * 60:
				lo = minf(lo, p.x)
				hi = maxf(hi, p.x)
		_ok(inside and chased and hi - lo > 30.0 and enemy.get_ai_state_name() == "PATROL", "%s sigue en el mapa y patrullando tras un minuto" % enemy.spawn_key)
		await runner.get_tree().physics_frame
	# Con ALIA quieta sobre el bloque, el soldado la pierde de vista al acercarse.
	var soldier: EnemyBase = _enemy_at(1460.0)
	soldier.reset_enemy()
	soldier.set_physics_process(false)
	_put(1444.0, 287.0)
	# Con el alcance anterior pierde la visión antes de atacar: así se prueba la retirada.
	soldier.stats.engage_range = 25.0
	var retreats: int = 0
	var last: EnemyBrain.BrainState = soldier.brain.state
	for _f in 20 * 60:
		soldier._physics_process(1.0 / 60.0)
		if soldier.brain.state == EnemyBrain.BrainState.RETURN and last != EnemyBrain.BrainState.RETURN:
			retreats += 1
		last = soldier.brain.state
	_ok(retreats == 1 and last == EnemyBrain.BrainState.PATROL, "el soldado no alterna sin fin entre perseguir y regresar (retiradas: %d)" % retreats)
	soldier.stats.engage_range = EnemyStats.for_id("condemned_soldier").engage_range
	_put(soldier.global_position.x + 80.0)
	for _f in 30:
		soldier._physics_process(1.0 / 60.0)
	_ok(soldier.brain.state == EnemyBrain.BrainState.CHASE, "vuelve a perseguir cuando ALIA se mueve")
	await _close()


func _test_herald_arena() -> void:
	await _open()
	_tough()
	_keep_only(null)
	var arena: HeraldArena = _room.herald_arena
	_put(arena.arena_left - 20.0)
	await _tick(20)
	_ok(arena.herald == null, "el Heraldo no aparece antes de entrar en la arena")
	_put(arena.arena_left + 15.0)
	await _wait_arena(arena)
	var herald: EnemyBase = arena.herald
	var origin: float = herald.global_position.x
	await _tick(10)
	herald.apply_stun(0.2)
	await _tick(20)
	var held: bool = herald.get_ai_state_name() == "INTRO"
	for _f in 120:
		if herald.get_ai_state_name() != "INTRO":
			break
		held = held and absf(herald.global_position.x - origin) < 1.0
		await _tick()
	_ok(held and herald.brain.intro_done, "el Heraldo espera a que termine su presentación, aunque reciba un golpe")
	_fast(true)
	var inside: bool = true
	var moved: float = 0.0
	for f in 20 * 60:
		if f % 300 == 0:
			_put(arena.arena_left + 12.0 if f % 600 == 0 else arena.arena_right - 18.0)
		await runner.get_tree().physics_frame
		var x: float = herald.global_position.x
		inside = inside and x > arena.arena_left and x < arena.arena_right
		moved = maxf(moved, absf(x - origin))
	_fast(false)
	# Lo lleva al borde derecho y lo remata allí.
	herald.global_position.x = arena.arena_right - 24.0
	_put(arena.arena_right - 70.0)
	herald.apply_stun(1.0)
	herald.movement.start_knockback(Vector2(200, -100))
	await _tick(40)
	var death_x: float = herald.global_position.x
	inside = inside and death_x < arena.arena_right
	_ok(inside and moved > 20.0, "el Heraldo persigue sin salir de la arena")
	_put(arena.arena_left + 30.0)
	await _tick(3)
	herald.receive_execute(9999)
	await _tick(90)
	_ok(absf(death_x - origin) > 80.0 and SaveManager.read_save(0).herald_defeated and not arena.active, "la derrota lejos del origen queda registrada")
	var reward: Node2D = _room.get_node_or_null("World/BossRewardPickup") as Node2D
	var placed: bool = reward != null and reward.global_position.x > arena.arena_left and reward.global_position.x < arena.arena_right - 12.0
	if reward != null:
		_put(reward.global_position.x)
		await _tick(10)
	_ok(placed and SaveManager.read_save(0).collected_relics.has("herald_abyss_seal"), "la recompensa cae dentro de la arena y se recoge")
	var soul: Node2D = _room.get_node_or_null("World/JudgmentSoulEncounter") as Node2D
	var panel: JudgmentDecisionPanel = _room.get_node("JudgmentDecisionPanel") as JudgmentDecisionPanel
	if soul != null:
		_put(soul.global_position.x)
		await _tick(10)
		await _tap(KEY_E, 2)
		await _tick(2)
	var opened: bool = panel.visible
	await _tap(KEY_1)
	await _tick(3)
	_ok(opened and not JudgmentSystem.can_use_soul("costa_herald_soul"), "el encuentro del alma se abre y registra la decisión")
	await _close()


func _test_combo_on_chaser() -> void:
	for side: float in SIDES:
		await _open()
		var enemy: EnemyBase = _enemy_at(980.0)
		_keep_only(enemy)
		enemy.stats.block_chance = 0.0
		enemy.health.max_health = 300
		enemy.health.current_health = 300
		var combat: AliaCombat = _alia_ref.combat
		combat.attack_started.connect(func(_kind: StringName) -> void: _starts.append("J%d" % combat.get_combo_index()))
		_put(980.0 - side * 130.0)
		_alia_ref.set("_facing", side)
		await _tick(25)
		var chasing: bool = enemy.get_ai_state_name() == "CHASE"
		var move: Key = KEY_D if side > 0.0 else KEY_A
		_key(move, true)
		for _f in 120:
			await _tick()
			if absf(enemy.global_position.x - _alia_ref.global_position.x) < 42.0:
				break
		_key(move, false)
		await _chain(3)
		await _until_idle()
		_ok(chasing and _seq() == "J1,J2,J3" and _view.light_slash.impact_count == 3, "%s: el combo de tres conecta contra un soldado que persigue (%d impactos)" % ["derecha" if side > 0.0 else "izquierda", _view.light_slash.impact_count])
		await _close()


func _lone_chaser(side: float) -> EnemyBase:
	await _open()
	var enemy: EnemyBase = _enemy_at(980.0)
	_keep_only(enemy)
	enemy.stats.block_chance = 0.0
	enemy.health.max_health = 300
	enemy.health.current_health = 300
	_put(980.0 - side * 110.0)
	_alia_ref.set("_facing", side)
	return enemy


func _test_combo_standing() -> void:
	for side: float in SIDES:
		var label: String = "derecha" if side > 0.0 else "izquierda"
		var enemy: EnemyBase = await _lone_chaser(side)
		var combat: AliaCombat = _alia_ref.combat
		combat.attack_started.connect(func(_kind: StringName) -> void: _starts.append("J%d" % combat.get_combo_index()))
		var start_x: float = _alia_ref.global_position.x
		var hp: int = _alia_ref.health.current_health
		var chased: bool = false
		for _f in 200:
			await _tick()
			chased = chased or enemy.get_ai_state_name() == "CHASE"
			if enemy.get_ai_state_name() == "TELEGRAPH":
				break
		var gap: float = absf(enemy.global_position.x - _alia_ref.global_position.x)
		_ok(chased and gap >= 31.0 and gap <= 36.0, "%s: el soldado se detiene a distancia de su espada y dentro del alcance de J (%.1f px)" % [label, gap])
		await _chain(3)
		await _until_idle()
		_ok(_seq() == "J1,J2,J3" and _view.light_slash.impact_count == 3 and _alia_ref.health.current_health == hp and absf(_alia_ref.global_position.x - start_x) < 1.0, "%s: con ALIA quieta conectan los tres golpes (%d impactos)" % [label, _view.light_slash.impact_count])
		await _close()
		enemy = await _lone_chaser(side)
		hp = _alia_ref.health.current_health
		for _f in 240:
			await _tick()
			if _alia_ref.health.current_health < hp:
				break
		var shape: RectangleShape2D = (enemy.combat.hitbox.get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D
		_ok(hp - _alia_ref.health.current_health == 10 and is_equal_approx(shape.size.x, enemy.stats.weapon_rect.size.x), "%s: el soldado conserva el daño y usa la caja de su espada" % label)
		await _close()
