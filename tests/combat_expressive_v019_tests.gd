class_name CombatExpressiveV019Tests
extends EnemyPatrolV017Tests

## Aceptación de V0.1.9 (paquete V0.1.5.5): armas enemigas, Heraldo, fuego, tentáculos,
## reacciones de ALIA, feedback, HUD expresivo e iluminación.

const ENEMIES: Array[String] = ["condemned_soldier", "ruin_guardian", "winged_devourer", "wandering_soul"]
const BOSS_PATTERNS: Array[String] = ["melee", "area", "shockwave", "fire", "tentacles"]
const SFX: Array[String] = ["block", "boss_entrance", "boss_slam", "evade", "fire_breath", "fire_charge", "hit_heavy", "hit_light", "hurt", "kill", "knockdown", "parry", "swing", "tentacle_burst", "tentacle_warn"]

var _hits: Array[Dictionary] = []
var _phases: Array[String] = []


func run(host: Node, assert_fn: Callable) -> void:
	runner = host
	check = assert_fn
	var numbers_before: bool = SettingsManager.show_damage_numbers
	SettingsManager.show_damage_numbers = true
	EventBus.combat_impact.connect(_on_impact)
	_test_assets()
	_test_expression_logic()
	await _test_saves()
	CombatFeedback.hitstop_scale = 0.0
	for id: String in ENEMIES:
		for side: float in SIDES:
			await _test_enemy_attack(id, side)
	await _test_weapon_limits()
	await _test_combo_reliability()
	await _test_herald_cycles()
	await _test_herald_defeat()
	await _test_boss_attacks()
	await _test_boss_escape()
	await _test_boss_rotation()
	await _test_reactions()
	await _test_defenses()
	await _test_lethal()
	CombatFeedback.hitstop_scale = 1.0
	await _test_feedback()
	CombatFeedback.hitstop_scale = 0.0
	await _test_hud()
	await _test_lighting()
	CombatFeedback.hitstop_scale = 1.0
	EventBus.combat_impact.disconnect(_on_impact)
	SettingsManager.show_damage_numbers = numbers_before
	SaveManager.end_isolation()
	SaveManager.delete_save(0)
	Bestiary.reload_from_save()
	JudgmentSystem.load_from_save()


func _ok(condition: bool, message: String) -> void:
	check.call(condition, "V0.1.9: " + message)


func _on_impact(target: Node2D, hitbox: HitboxComponent, outcome: StringName, amount: int, _at: Vector2) -> void:
	_hits.append({"target": target, "kind": str(hitbox.attack_kind), "outcome": str(outcome), "amount": amount, "team": hitbox.team})


func _received() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for hit: Dictionary in _hits:
		if hit["team"] == &"enemy" and int(hit["amount"]) > 0:
			out.append(hit)
	return out


func _until(enemy: EnemyBase, state: String, limit: int = 300) -> bool:
	for _i in limit:
		if not is_instance_valid(enemy):
			return false
		if enemy.get_ai_state_name() == state:
			return true
		await runner.get_tree().physics_frame
	return false


func _arena_world(side: float = 1.0) -> Node2D:
	SaveManager.isolate()
	JudgmentSystem.load_from_save()
	var world: Node2D = await _setup(side)
	_tough()
	_hits.clear()
	_phases.clear()
	_alia_ref.reaction.phase_changed.connect(func(p: String) -> void: _phases.append(p))
	return world


func _spawn(world: Node, id: String, at: Vector2) -> EnemyBase:
	var enemy: EnemyBase = EnemyFactory.spawn(id, world, at)
	enemy.stats.block_chance = 0.0
	return enemy


func _strike(target: Node2D, heavy: bool = false, dir: float = -1.0, damage: int = 10, team: StringName = &"enemy") -> void:
	var box: HitboxComponent = HitboxComponent.new()
	box.team = team
	box.damage = damage
	box.knockback_x = 90.0 * dir
	box.knockdown = heavy
	box.attack_kind = &"test"
	target.get_parent().add_child(box)
	box.global_position = target.global_position + Vector2(-10.0 * dir, -12)
	var hurt: HurtboxComponent = target.get_node("HurtboxComponent") as HurtboxComponent
	hurt.receive_hit(box)
	box.queue_free()


func _settle() -> void:
	_alia_ref.clear_reaction()
	_alia_ref.combat.reset_combat()
	await _wait(3)


func _force(herald: EnemyBase, pattern: String, boss_x: float, alia_x: float) -> void:
	herald.combat.interrupt()
	var profile: BossFightProfile = BossFightProfile.for_id("abyss_herald").duplicate() as BossFightProfile
	profile.phase1_patterns = PackedStringArray([pattern])
	profile.phase2_patterns = PackedStringArray([pattern])
	herald.brain.boss_profile = profile
	herald.brain._boss_seek = 0.0
	herald.combat.cooldown = 0.0
	herald.combat.vulnerable = false
	herald.movement.knockback = Vector2.ZERO
	herald.velocity = Vector2.ZERO
	herald.global_position = Vector2(boss_x, 319)
	_put(alia_x)
	herald.brain._change_state(EnemyBrain.BrainState.CHASE)
	_hits.clear()


func _enter_arena() -> EnemyBase:
	await _open()
	_tough()
	_keep_only(null)
	_put(1790.0)
	await _wait_arena(_room.herald_arena)
	var herald: EnemyBase = _room.herald_arena.herald
	herald.combat.cooldown = 99.0
	_fast(true)
	await _until(herald, "CHASE", 200)
	return herald


# A -------------------------------------------------------------------

func _test_assets() -> void:
	var data: Dictionary = CombatAssetCatalog.data()
	_ok(data.get("version") == "0.1.9" and data.get("package") == "V0.1.5.5" and bool(data.get("provisional", false)), "el catálogo vincula V0.1.9 con el paquete V0.1.5.5 y lo marca provisional")
	var intact: bool = true
	var hashes: Dictionary = data.get("sha256", {})
	for file: String in hashes.keys():
		intact = intact and FileAccess.get_sha256("res://assets/combat_expressive_v0155/" + file) == str(hashes[file])
	_ok(intact and hashes.size() == 4, "los originales del paquete siguen intactos")
	for id: String in ["condemned_soldier", "ruin_guardian"]:
		var frames: SpriteFrames = CombatAssetCatalog.ground_frames(id)
		_ok(frames != null and frames.get_frame_count("walk") == 4 and frames.has_animation("windup") and frames.has_animation("strike") and frames.has_animation("recover"), "%s tiene caminata, anticipación, golpe y recuperación" % id)
		var tip: Vector2 = CombatAssetCatalog.weapon_tip(id)
		_ok(EnemyStats.for_id(id).weapon_rect.grow(6.0).has_point(tip), "%s: la punta del arma dibujada cae en su hitbox (%s)" % [id, str(tip)])
	for key: String in ["fire_prep", "offensive", "tentacle", "flame"]:
		_ok(CombatAssetCatalog.herald_texture(key) != null, "región del Heraldo: %s" % key)
	var regions: Array[Rect2] = []
	for expression: String in CombatAssetCatalog.EXPRESSIONS:
		var tex: AtlasTexture = CombatAssetCatalog.portrait(expression)
		if tex != null and tex.region.size.x <= 160.0 and not regions.has(tex.region):
			regions.append(tex.region)
	_ok(regions.size() == 5, "cinco retratos distintos recortados de la referencia")
	var sounds: bool = CombatFeedback.SFX_PROVISIONAL
	for id: String in SFX:
		var stream: AudioStream = CombatFeedback.sfx_stream(id)
		sounds = sounds and stream != null and stream.get_length() > 0.05
	_ok(sounds, "los 15 efectos de sonido cargan y están marcados como provisionales")


# B -------------------------------------------------------------------

func _test_enemy_attack(id: String, side: float) -> void:
	var label: String = "%s %s" % [id, "derecha" if side > 0.0 else "izquierda"]
	var world: Node2D = await _arena_world(side)
	var stats: EnemyStats = EnemyStats.for_id(id)
	var enemy: EnemyBase = _spawn(world, id, Vector2(1000 + side * 110.0, 270.0 if stats.flying else 319.0))
	# Contacto sin ataque.
	enemy.combat.cooldown = 99.0
	var home: Vector2 = enemy.global_position
	_fast(true)
	for _i in 40:
		enemy.global_position = _alia_ref.global_position + Vector2(side * 2.0, -6.0 if stats.flying else 0.0)
		await runner.get_tree().physics_frame
	_ok(_received().is_empty() and not enemy.combat.hitbox.active, "%s: el contacto no hace daño" % label)
	enemy.reset_enemy()
	enemy.global_position = home
	var walked: Dictionary = {}
	var early: bool = false
	for _i in 300:
		if enemy.get_ai_state_name() == "TELEGRAPH":
			break
		if enemy.animation.clip == "walk":
			walked[enemy.animation.frame] = true
		early = early or enemy.combat.hitbox.active
		await runner.get_tree().physics_frame
	await _wait(2)
	var warned: bool = enemy.get_ai_state_name() == "TELEGRAPH" and enemy.combat.telegraph_mark.is_warning()
	var gap: float = absf(enemy.global_position.x - _alia_ref.global_position.x)
	var windup: bool = enemy.animation.clip == "windup"
	while enemy.get_ai_state_name() == "TELEGRAPH":
		early = early or enemy.combat.hitbox.active or not _received().is_empty()
		await runner.get_tree().physics_frame
	var strike: bool = enemy.animation.clip == "strike"
	var front: bool = signf(enemy.combat.hitbox.position.x) == -side
	var pattern: String = stats.patterns[0]
	for _i in 150:
		if not _received().is_empty():
			break
		await runner.get_tree().physics_frame
	var hits: Array[Dictionary] = _received()
	enemy.combat.cooldown = 99.0
	_ok(warned and not early, "%s: avisa antes de activar el daño" % label)
	_ok(hits.size() == 1 and int(hits[0]["amount"]) == stats.damage and _alia_ref.health.current_health == 100000 - stats.damage, "%s: %s causa %d de daño real" % [label, pattern, stats.damage])
	if not stats.flying:
		var recovered: bool = await _until(enemy, "RECOVERY", 60)
		await _wait(2)
		_ok(walked.size() >= 3 and windup and strike and recovered and enemy.animation.clip == "recover", "%s: poses de caminar, anticipar, golpear y recuperar" % label)
		_ok(front and gap >= stats.min_spacing and enemy.combat.telegraph_mark.strikes_shown == 1, "%s: golpea de frente a distancia de arma (%.1f px)" % [label, gap])
		_ok(_alia_ref.reaction.is_knockdown() == (pattern == "slam"), "%s: reacción %s" % [label, _alia_ref.reaction.phase])
		await _wait(150)
		_ok(_received().size() == 1, "%s: un solo impacto por ataque" % label)
	_fast(false)
	await _done(world)


func _test_weapon_limits() -> void:
	var world: Node2D = await _arena_world()
	var enemy: EnemyBase = _spawn(world, "condemned_soldier", Vector2(1060, 319))
	_fast(true)
	await _until(enemy, "TELEGRAPH")
	_put(enemy.global_position.x + 26.0)
	await _until(enemy, "RECOVERY", 90)
	_ok(_received().is_empty(), "el tajo no alcanza a quien pasa a la espalda")
	enemy.combat.cooldown = 0.0
	_put(enemy.global_position.x - 34.0)
	await _until(enemy, "TELEGRAPH")
	_put(enemy.global_position.x - 70.0)
	await _until(enemy, "RECOVERY", 90)
	_ok(_received().is_empty(), "el tajo no alcanza fuera de su alcance")
	# Espera entre ataques sin meterse dentro de ALIA.
	enemy.combat.cooldown = 99.0
	_put(enemy.global_position.x - 80.0)
	var closest: float = INF
	var turns: int = 0
	var last: float = 0.0
	for _i in 180:
		await runner.get_tree().physics_frame
		closest = minf(closest, absf(enemy.global_position.x - _alia_ref.global_position.x))
		var v: float = signf(enemy.velocity.x)
		if v != 0.0:
			if last != 0.0 and v != last:
				turns += 1
			last = v
	_ok(closest >= enemy.stats.min_spacing and turns == 0, "mientras espera mantiene la distancia sin oscilar (%.1f px)" % closest)
	_put(enemy.global_position.x - 8.0)
	await _wait(120)
	_ok(absf(enemy.global_position.x - _alia_ref.global_position.x) >= enemy.stats.min_spacing - 1.0, "se aparta si ALIA se mete dentro")
	# Muerte y reaparición a mitad del aviso.
	enemy.combat.cooldown = 0.0
	await _until(enemy, "TELEGRAPH")
	_alia_ref.health.apply_damage(999999)
	await _wait(70)
	_tough()
	_put(enemy.global_position.x - 60.0)
	_hits.clear()
	for _i in 300:
		if not _received().is_empty():
			break
		await runner.get_tree().physics_frame
	_ok(_received().size() == 1, "vuelve a atacar después de que ALIA muere y reaparece")
	enemy.free()
	await _settle()
	_put(1000.0, 319.0)
	# Obstáculo entre ambos.
	var wall: StaticBody2D = StaticBody2D.new()
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(16, 120)
	shape.shape = rect
	wall.add_child(shape)
	wall.position = Vector2(1050, 260)
	world.add_child(wall)
	enemy = _spawn(world, "condemned_soldier", Vector2(1090, 319))
	enemy.stats.patrol_distance = 0.0
	_hits.clear()
	await _wait(180)
	_ok(_received().is_empty() and enemy.global_position.x > 1050.0, "un muro impide el ataque")
	_fast(false)
	await _done(world)


## Varias distancias y momentos de inicio, con el soldado actuando libremente.
func _test_combo_reliability() -> void:
	for delay: int in [0, 8, 16]:
		var enemy: EnemyBase = await _lone_chaser(1.0 if delay != 8 else -1.0)
		await _until(enemy, "TELEGRAPH")
		await _wait(delay)
		await _chain(3)
		await _until_idle()
		_ok(_view.light_slash.impact_count == 3, "el combo de J conecta tres veces iniciado %d cuadros dentro del aviso (%d)" % [delay, _view.light_slash.impact_count])
		await _close()
	for distance: float in [20.0, 28.0, 36.0, 42.0]:
		var world: Node2D = await _arena_world()
		var target: EnemyBase = _enemy(world, 1.0)
		target.global_position.x = 1000.0 + distance
		await _tick(3)
		await _tap()
		await _until_idle()
		_ok(target.health.current_health < 300, "J alcanza a un soldado a %.0f px" % distance)
		await _done(world)


# C -------------------------------------------------------------------

func _test_saves() -> void:
	SaveManager.end_isolation()
	_ok(SaveManager.save_dir != SaveManager.SAVE_DIR and SaveManager.slot_path(0).begins_with(SaveManager.save_dir), "la suite escribe en una carpeta aparte")
	var save: SaveGameData = SaveManager.read_save(0)
	save.collected_souls = 77
	SaveManager.write_save(save)
	var before: String = FileAccess.get_file_as_string(SaveManager.slot_path(0))
	var lab: Node = (load("res://scenes/technical/enemy_lab.tscn") as PackedScene).instantiate()
	runner.add_child(lab)
	await _tick(3)
	var isolated: bool = SaveManager.isolated
	var inner: SaveGameData = SaveManager.read_save(0)
	inner.herald_defeated = true
	SaveManager.write_save(inner)
	lab.queue_free()
	await _tick(3)
	_ok(isolated and not SaveManager.isolated and FileAccess.get_file_as_string(SaveManager.slot_path(0)) == before, "los laboratorios no tocan el guardado")
	var world: Node2D = _world()
	var stray: EnemyBase = _spawn(world, "abyss_herald", Vector2(1000, 319))
	await _tick(2)
	stray.receive_execute(9999)
	await _tick(2)
	_ok(not SaveManager.read_save(0).herald_defeated, "un Heraldo fuera de su arena no persiste la derrota")
	await _free(world)
	SaveManager.delete_save(0)


func _test_herald_cycles() -> void:
	await _open()
	var arena: HeraldArena = _room.herald_arena
	_ok(arena.debug_status().contains("esperando entrada"), "la depuración explica por qué no hay Heraldo")
	_fast(true)
	var good: int = 0
	for i in 12:
		_put(1775.0 + float(i % 4) * 50.0)
		await _wait_arena(arena)
		var herald: EnemyBase = arena.herald
		var ok: bool = arena.active and arena.has_herald() and arena.herald_count() == 1
		if ok:
			ok = herald.health.current_health == herald.health.max_health and herald.get_ai_state_name() == "INTRO" and herald.is_visible_in_tree()
			herald.health.apply_damage(20)
			await _wait(10 + i * 12)
			if i % 3 == 0:
				_alia_ref.health.apply_damage(9999)
			else:
				_alia_ref.clear_reaction()
				_alia_ref.hurtbox.set_invulnerable(false)
				_strike(_alia_ref, i % 3 == 1, -1.0, 9999)
		await _wait(4)
		ok = ok and not arena.active and arena.herald_count() == 0
		await _wait(60)
		ok = ok and _alia_ref.get_move_state_name() != "DEAD" and _alia_ref.global_position.x < arena.arena_left
		if ok:
			good += 1
	_ok(good == 12 and arena.attempts == 12, "12 ciclos de entrada, muerte y reintento con una sola instancia (%d)" % good)
	_put(1790.0)
	await _wait_arena(arena)
	arena.activate()
	_ok(arena.herald_count() == 1, "activar dos veces no duplica al Heraldo")
	_room.director._clear_runtime_enemies()
	await _wait(3)
	_ok(arena.herald_count() == 1, "el director de encuentros no borra al Heraldo")
	_put(1200.0)
	await _wait(30)
	_ok(arena.has_herald() and arena.herald.visible, "alejarse no elimina al Heraldo")
	_put(1790.0)
	arena.herald.free()
	await _wait(4)
	_ok(arena.has_herald() and arena.herald_count() == 1, "la arena repone un Heraldo perdido")
	var boss: EnemyBase = arena.herald
	boss.brain.timer = 0.0
	await _wait(5)
	boss.apply_stun(1.0)
	_ok(not boss.is_executable(), "aturdir al Heraldo con vida alta no permite ejecutarlo")
	await _close()


func _reopen() -> void:
	await _done(_room)
	_room = (load(CostaApocalipsisSala01.SCENE_PATH) as PackedScene).instantiate() as CostaApocalipsisSala01
	runner.add_child(_room)
	_alia_ref = _room.get_node("World/AliaMarker") as AliaMarker
	_view = _alia_ref.get_node("AliaPresentation") as AliaPresentation
	await _tick(5)


func _test_herald_defeat() -> void:
	SaveManager.end_isolation()
	SaveManager.delete_save(0)
	JudgmentSystem.load_from_save()
	_room = (load(CostaApocalipsisSala01.SCENE_PATH) as PackedScene).instantiate() as CostaApocalipsisSala01
	runner.add_child(_room)
	_alia_ref = _room.get_node("World/AliaMarker") as AliaMarker
	await _tick(5)
	_put(1790.0)
	await _wait_arena(_room.herald_arena)
	_room.herald_arena.herald.receive_execute(9999)
	await _wait(5)
	_ok(SaveManager.read_save(0).herald_defeated, "la derrota legítima se guarda en disco")
	await _reopen()
	_put(1790.0)
	await _wait(10)
	var arena: HeraldArena = _room.herald_arena
	_ok(not arena.active and arena.herald_count() == 0 and arena.debug_status().contains("derrotado") and arena._notice != null and arena._notice.visible, "tras recargar no reaparece y la arena lo explica")
	var save: SaveGameData = SaveManager.read_save(0)
	save.collected_souls = 33
	SaveManager.write_save(save)
	_put(300.0)
	await _tick(3)
	await _tap(KEY_F10)
	await _tick(3)
	_ok(arena.has_herald() and arena.herald_count() == 1 and not SaveManager.read_save(0).herald_defeated and SaveManager.read_save(0).collected_souls == 33, "F10 repite el combate y conserva el resto del guardado")
	var menu: PauseMenu = (_room.get_node("UI/GameHud") as GameHud).pause_menu as PauseMenu
	arena.herald.receive_execute(9999)
	await _tick(3)
	menu.visible = true
	menu.replay_button.pressed.emit()
	await _tick(3)
	_ok(arena.has_herald() and not menu.visible, "el menú de pausa también repite el combate")
	menu.visible = true
	menu.new_game_button.pressed.emit()
	_ok(SaveManager.read_save(0).collected_souls == 33, "la primera pulsación de partida nueva no borra nada")
	menu.new_game_button.pressed.emit()
	var backups: int = 0
	for file: String in DirAccess.get_files_at(SaveManager.save_dir):
		if file.contains("backup"):
			backups += 1
	_ok(backups == 1 and SaveManager.read_save(0).collected_souls == 0, "la segunda empieza de cero y guarda una copia")
	await _reopen()
	_put(1790.0)
	await _wait_arena(_room.herald_arena)
	_ok(_room.herald_arena.has_herald(), "en una partida nueva el Heraldo aparece")
	await _close()
	SaveManager.delete_save(0)


# D -------------------------------------------------------------------

func _test_boss_attacks() -> void:
	var herald: EnemyBase = await _enter_arena()
	var profile: BossFightProfile = BossFightProfile.for_id("abyss_herald")
	for phase: int in [1, 2]:
		if phase == 2:
			herald.health.apply_damage(int(herald.health.max_health * 0.6))
			await _wait(3)
			_ok(herald.brain.phase == 2, "el Heraldo entra en fase 2")
		for pattern: String in BOSS_PATTERNS:
			await _settle()
			var far: bool = pattern in ["fire", "tentacles", "shockwave"]
			var dist: float = 115.0 if pattern == "fire" else (95.0 if far else 50.0)
			var left: bool = phase == 1
			_force(herald, pattern, 1960.0 if left else 1815.0, 1960.0 - dist if left else 1815.0 + dist)
			var warned: bool = await _until(herald, "TELEGRAPH", 150)
			var warn_sec: float = herald.brain.state_duration
			await _wait(3)
			warned = warned and herald.brain.announced_pattern == pattern and herald.combat.telegraph_view.showing and _received().is_empty()
			var prep_pose: String = herald.animation.herald_pose
			var spots: Array[Vector2] = []
			for t: BossTentacle in herald.combat.live_tentacles():
				spots.append(t.global_position)
				warned = warned and not t.hitbox.active and t.phase == BossTentacle.Phase.WARN
			await _until(herald, "ATTACK", 150)
			await _wait(2)
			var attack_pose: String = herald.animation.herald_pose
			var breath: Variant = herald.combat.fire_breath
			for _i in 120:
				if herald.get_ai_state_name() == "RECOVERY":
					break
				await runner.get_tree().physics_frame
			herald.combat.cooldown = 99.0
			var hits: Array[Dictionary] = _received()
			var expected: int = profile.fire_damage if pattern == "fire" else (profile.tentacle_damage if pattern == "tentacles" else herald.stats.damage)
			_ok(warned and warn_sec >= 0.5 and hits.size() >= 1 and int(hits[0]["amount"]) == expected, "Heraldo fase %d: %s avisa (%.2f s) y causa %d de daño" % [phase, pattern, warn_sec, expected])
			if pattern == "fire":
				_ok(warn_sec >= 0.8 and warn_sec <= 1.2 and prep_pose == "fire_prep" and attack_pose == "offensive" and hits.size() <= 2 and is_equal_approx(herald.brain.state_duration, profile.fire_recovery_sec), "fase %d: fuego con poses, pulsos limitados y recuperación" % phase)
				_ok(breath == null or not is_instance_valid(breath) or not (breath as BossFireBreath).hitbox.active, "fase %d: el fuego se apaga" % phase)
			else:
				_ok(hits.size() == 1, "fase %d: %s golpea una sola vez" % [phase, pattern])
			if pattern == "tentacles":
				await _wait(4)
				var placed: bool = spots.size() >= 2 and spots.size() <= profile.tentacles_for_phase(phase)
				for i in spots.size():
					placed = placed and absf(spots[i].y - 320.0) < 3.0 and spots[i].x > 1760.0 and spots[i].x < 2016.0
					for j in i:
						placed = placed and absf(spots[i].x - spots[j].x) - profile.tentacle_width >= 40.0
				_ok(warn_sec >= 1.5 and warn_sec <= 2.0 and placed and herald.combat.live_tentacles().is_empty(), "fase %d: tentáculos sobre suelo, con huecos, y se retiran %s" % [phase, str(spots)])
	await _close()


func _walk(code: Key, frames: int) -> void:
	_key(code, true)
	await _wait(frames)
	_key(code, false)


func _test_boss_escape() -> void:
	var herald: EnemyBase = await _enter_arena()
	# Fuego: acercarse al jefe deja a ALIA bajo el chorro.
	_force(herald, "fire", 1960.0, 1840.0)
	await _until(herald, "TELEGRAPH")
	await _wait(15)
	await _walk(KEY_D, 40)
	await _until(herald, "ATTACK")
	var breath: BossFireBreath = herald.combat.fire_breath as BossFireBreath
	var dir: float = breath.direction if breath != null else 0.0
	await _until(herald, "RECOVERY")
	_ok(_received().is_empty() and dir == -1.0, "se escapa del fuego caminando hacia la zona segura")
	_force(herald, "fire", 1900.0, 1785.0)
	await _until(herald, "TELEGRAPH")
	_put(2000.0)
	await _until(herald, "ATTACK")
	breath = herald.combat.fire_breath as BossFireBreath
	_ok(breath != null and breath.direction == -1.0 and herald.get_facing_sign() == -1.0, "el chorro no gira para seguir a ALIA")
	await _until(herald, "RECOVERY")
	_ok(_received().is_empty(), "detrás del fuego no hay daño")
	# Tentáculos.
	_force(herald, "tentacles", 1960.0, 1830.0)
	await _until(herald, "TELEGRAPH")
	var first: BossTentacle = herald.combat.live_tentacles()[0]
	var fixed: Vector2 = first.global_position
	await _wait(20)
	_key(KEY_D, true)
	for _i in 60:
		await runner.get_tree().physics_frame
		if _alia_ref.global_position.x >= fixed.x + 34.0:
			break
	_key(KEY_D, false)
	await _until(herald, "ATTACK")
	_ok(first.global_position == fixed and first.hitbox.active, "los tentáculos no persiguen tras el aviso")
	await _until(herald, "RECOVERY")
	_ok(_received().is_empty(), "se escapa de los tentáculos caminando durante el aviso")
	# Posiciones válidas en toda la arena y sobre la plataforma.
	var profile: BossFightProfile = BossFightProfile.for_id("abyss_herald")
	var space: PhysicsDirectSpaceState2D = _alia_ref.get_world_2d().direct_space_state
	var valid: bool = true
	for x in range(1772, 2008, 12):
		for y: float in [320.0, 256.0]:
			var spots: Array[Vector2] = BossTentacle.choose_positions(space, Vector2(x, y), 3, profile, Vector2(1760, 2016))
			valid = valid and not spots.is_empty()
			for spot: Vector2 in spots:
				valid = valid and spot.x > 1770.0 and spot.x < 2006.0 and (absf(spot.y - 320.0) < 3.0 or absf(spot.y - 256.0) < 3.0)
	_ok(valid, "en toda la arena los tentáculos nacen sobre suelo jugable")
	# Interrumpir el aviso lo cancela.
	_force(herald, "tentacles", 1960.0, 1830.0)
	await _until(herald, "TELEGRAPH")
	herald.apply_stun(0.5)
	await _wait(3)
	_ok(runner.get_tree().get_nodes_in_group("boss_tentacles").is_empty(), "interrumpir al Heraldo retira los avisos")
	await _close()


func _test_boss_rotation() -> void:
	var herald: EnemyBase = await _enter_arena()
	var seen: Dictionary = {}
	var overlap: bool = false
	herald.combat.attack_started.connect(func(p: String) -> void: seen[p] = true)
	herald.combat.cooldown = 0.0
	_put(1800.0)
	for f in 60 * 40:
		if f % 400 == 200:
			_put(1800.0 if herald.global_position.x > 1890.0 else 1980.0)
		await runner.get_tree().physics_frame
		var breath: Variant = herald.combat.fire_breath
		if breath != null and is_instance_valid(breath) and not herald.combat.live_tentacles().is_empty():
			overlap = true
		if seen.size() == BOSS_PATTERNS.size():
			break
	_ok(seen.size() == BOSS_PATTERNS.size() and not overlap, "en combate libre alterna los cinco ataques sin superponerlos (%s)" % ", ".join(seen.keys()))
	await _close()


# E -------------------------------------------------------------------

func _test_reactions() -> void:
	var world: Node2D = await _arena_world()
	_fast(true)
	_strike(_alia_ref)
	var light: bool = _alia_ref.reaction.phase == "light"
	_alia_ref.combat.reset_combat()
	var kept: bool = _alia_ref.hurtbox.invulnerable
	_strike(_alia_ref)
	_ok(light and kept and _received().size() == 1, "golpe ligero: reacción breve e invulnerabilidad conservada")
	await _wait(40)
	var moved: float = 1000.0 - _alia_ref.global_position.x
	_ok(moved > 3.0 and moved < 25.0 and not _alia_ref.reaction.is_active() and _alia_ref.get_move_state_name() == "GROUND", "el empuje ligero es corto y no se acumula (%.1f px)" % moved)
	_put(1000.0, 319.0)
	await _wait(5)
	_phases.clear()
	_strike(_alia_ref, true)
	var clips: Dictionary = {}
	var grounded: bool = true
	var frames: int = 0
	var top: float = 320.0
	_key(KEY_D, true)
	var down_x: float = INF
	var still: bool = true
	while _alia_ref.reaction.is_active() and frames < 200:
		await _tick()
		frames += 1
		clips[_view.current_clip()] = true
		top = minf(top, _alia_ref.global_position.y)
		if _alia_ref.reaction.phase == "getup":
			grounded = grounded and _alia_ref.is_on_floor()
			if is_inf(down_x):
				down_x = _alia_ref.global_position.x
			still = still and absf(_alia_ref.global_position.x - down_x) < 1.0
	_ok(",".join(_phases) == "impact,air,fall,down,getup,", "golpe pesado: impacto, aire, caída, suelo y levantarse (%s)" % ",".join(_phases))
	_ok(clips.has("knockback") and clips.has("knockdown_fall") and clips.has("knockdown") and clips.has("getup"), "cada fase tiene su clip provisional")
	_ok(grounded and still and top < 310.0 and frames < 120 and 1000.0 - down_x < 90.0, "cae sobre suelo real y el bloqueo dura %.2f s" % (frames / 60.0))
	await _wait(15)
	_key(KEY_D, false)
	_ok(_alia_ref.global_position.x > down_x + 5.0, "el control vuelve al levantarse")
	await _wait(40)
	_strike(_alia_ref, true)
	_ok(_alia_ref.reaction.phase == "light", "no encadena dos derribos seguidos")
	await _wait(120)
	# En el aire.
	_put(1000.0, 250.0)
	await _wait(3)
	_strike(_alia_ref, true, 1.0)
	await _wait(150)
	_ok(not _alia_ref.reaction.is_active() and _alia_ref.is_on_floor() and _alia_ref.global_position.x > 1000.0, "un derribo en el aire termina en el suelo")
	await _settle()
	_put(1000.0, -900.0)
	await _wait(3)
	_strike(_alia_ref, true)
	await _wait(80)
	_ok(not _alia_ref.reaction.is_active(), "sin suelo cercano devuelve el control en el aire")
	_fast(false)
	await _done(world)


func _test_defenses() -> void:
	var world: Node2D = await _arena_world()
	CombatVfx.reset_impact_log()
	_key(KEY_U, true)
	await _tick(2)
	_strike(_alia_ref, true)
	_ok(_received().is_empty() and not _alia_ref.reaction.is_active() and CombatVfx.impact_count("parry") == 1 and CombatVfx.numbers_shown.is_empty(), "el parry anula el derribo y no muestra daño")
	await _tick(30)
	_strike(_alia_ref, true)
	_ok(_alia_ref.reaction.phase == "block" and _alia_ref.combat.is_blocking() and CombatVfx.impact_count("block") >= 1 and CombatVfx.impact_count("hurt") == 0, "bloquear un golpe pesado mantiene la guardia con feedback propio")
	_key(KEY_U, false)
	await _tick(30)
	await _settle()
	_hits.clear()
	var enemy: EnemyBase = _spawn(world, "condemned_soldier", Vector2(1040, 319))
	await _until(enemy, "TELEGRAPH")
	while enemy.brain.timer > 0.05 and enemy.get_ai_state_name() == "TELEGRAPH":
		await runner.get_tree().physics_frame
	_key(KEY_L, true)
	await _wait(2)
	_key(KEY_L, false)
	await _wait(25)
	_ok(_received().is_empty() and not _alia_ref.reaction.is_active(), "el dash evita el golpe")
	await _done(world)


func _test_lethal() -> void:
	var world: Node2D = await _arena_world()
	_alia_ref.health.max_health = 100
	_alia_ref.health.current_health = 5
	_strike(_alia_ref, true, -1.0, 50)
	await _wait(5)
	_ok(_alia_ref.get_move_state_name() == "DEAD" and not _alia_ref.reaction.is_active(), "un golpe letal lleva a la muerte sin reacción")
	await _wait(60)
	_ok(_alia_ref.get_move_state_name() != "DEAD" and _alia_ref.health.current_health == 100 and not _alia_ref.hurtbox.invulnerable and not _alia_ref.reaction.is_active(), "reaparece con vida y control")
	_strike(_alia_ref, true)
	await _wait(20)
	_alia_ref.health.apply_damage(999)
	await _wait(70)
	_ok(_alia_ref.get_move_state_name() != "DEAD" and not _alia_ref.reaction.is_active() and absf(_view.body_sprite.rotation) < 0.2, "morir durante un derribo no deja la reacción activa")
	await _done(world)


# F -------------------------------------------------------------------

func _test_feedback() -> void:
	var world: Node2D = await _arena_world()
	CombatVfx.reset_impact_log()
	var sounds: int = CombatFeedback.sfx_count("hit_light")
	await _tap()
	await _until_idle()
	await _tap(KEY_K)
	await _until_idle()
	_ok(CombatVfx.impact_counts.is_empty() and CombatVfx.numbers_shown.is_empty() and CombatFeedback.sfx_count("hit_light") == sounds, "fallar J o K no produce impacto, sonido ni número")
	await _tick(30)
	var enemy: EnemyBase = _enemy(world, 1.0)
	await _tick(5)
	var losses: Array[int] = []
	var before: int = 300
	for i in 4:
		_pin(enemy, 1.0)
		_alia_ref.energy.current_energy = 100.0
		if i < 3:
			await _next(i + 1)
		else:
			await _until_idle()
			await _tick(40)
			_pin(enemy, 1.0)
			await _tap(KEY_K)
		var early: bool = CombatVfx.impact_count("hit") > i
		var flashed: bool = false
		var frozen: bool = false
		for _k in 90:
			_pin(enemy, 1.0)
			await runner.get_tree().physics_frame
			flashed = flashed or enemy.animation.hit_flash > 0.0
			frozen = frozen or CombatFeedback.is_hitstop_active()
			if _alia_ref.combat.get_phase_name() == "RECOVERY":
				break
		var after: int = enemy.health.current_health
		losses.append(before - after)
		var name_: String = "J%d" % (i + 1) if i < 3 else "K"
		_ok(not early and after < before and flashed and frozen and CombatVfx.impact_count("hit") == i + 1 and absf(CombatVfx.last_impact_at.x - enemy.global_position.x) < 20.0, "%s: vida %d -> %d con destello, impacto y hitstop al contacto" % [name_, before, after])
		before = after
		await _tick(1)
	_ok(CombatVfx.numbers_shown == losses and CombatFeedback.sfx_count("hit_light") == sounds + 3 and CombatFeedback.sfx_count("hit_heavy") > 0, "los números muestran el daño real %s" % str(losses))
	await _until_idle()
	CombatFeedback.hitstop_scale = 0.0
	CombatVfx.reset_impact_log()
	SettingsManager.show_damage_numbers = false
	_strike(enemy, false, 1.0, 10, &"player")
	_ok(CombatVfx.impact_count("hit") == 1 and CombatVfx.numbers_shown.is_empty(), "los números se pueden desactivar")
	SettingsManager.show_damage_numbers = true
	CombatVfx.reset_impact_log()
	enemy.facing_controller.reset(-1.0)
	enemy.combat.blocking = true
	enemy.block_timer = 1.0
	var hp: int = enemy.health.current_health
	_strike(enemy, false, 1.0, 10, &"player")
	_ok(enemy.health.current_health == hp and CombatVfx.impact_count("block") == 1 and CombatVfx.impact_count("hit") == 0 and CombatVfx.numbers_shown.is_empty(), "un golpe bloqueado por el enemigo tiene feedback distinto y sin daño")
	await _done(world)


# G -------------------------------------------------------------------

func _test_expression_logic() -> void:
	var c: AliaExpressionController = AliaExpressionController.new(load(AliaPortrait.CONFIG_PATH) as AliaExpressionConfig)
	var order: Array[String] = ["surprised", "attack_rage", "victory_smile", "hurt_angry"]
	var ok: bool = c.current == "neutral"
	for expression: String in order:
		c.trigger(expression)
		ok = ok and c.current == expression
		for lower: String in order:
			if int(AliaExpressionController.PRIORITY[lower]) < int(AliaExpressionController.PRIORITY[expression]):
				c.trigger(lower)
				ok = ok and c.current == expression
	_ok(ok, "prioridad: daño > victoria > ataque > amenaza > neutral")
	c.tick(c.config.hurt_sec + 0.05)
	_ok(c.current == "victory_smile", "la victoria espera a que termine el daño")
	c.tick(5.0)
	_ok(c.current == "neutral", "vuelve a neutral")
	c.config = c.config.duplicate() as AliaExpressionConfig
	c.config.attack_sec = 0.05
	c.trigger("attack_rage")
	c.tick(0.1)
	var held: bool = c.current == "attack_rage"
	c.tick(0.4)
	_ok(held and c.current == "neutral", "cada expresión respeta el tiempo mínimo")
	c.set_dead(true)
	c.trigger("victory_smile")
	c.tick(5.0)
	_ok(c.current == "hurt_angry", "la muerte prevalece sobre todo")
	c.set_dead(false)
	_ok(c.current == "neutral", "reaparecer restablece el retrato")


func _test_hud() -> void:
	await _open()
	_keep_only(null)
	_put(700.0)
	_alia_ref.set("_facing", 1.0)
	await _tick(5)
	var hud: GameHud = _room.get_node("UI/GameHud") as GameHud
	var portrait: AliaPortrait = hud.portrait
	var c: AliaExpressionController = portrait.controller
	_ok(c.current == "neutral" and portrait.front.texture == CombatAssetCatalog.portrait("neutral"), "HUD: neutral en reposo")
	var enemy: EnemyBase = _enemy(_room.world_root, 1.0)
	enemy.global_position = Vector2(730, 319)
	await _tick(10)
	_ok(c.current == "neutral", "HUD: la cercanía sin amenaza no sorprende")
	enemy.combat.begin_telegraph()
	await _tick(1)
	_ok(c.current == "surprised" and portrait.front.texture == CombatAssetCatalog.portrait("surprised") and portrait.back.texture == CombatAssetCatalog.portrait("neutral"), "HUD: asombro ante un aviso, con transición")
	enemy.combat.hide_telegraph()
	await _tap()
	_ok(c.current == "attack_rage", "HUD: determinación al atacar")
	await _until_idle()
	_strike(_alia_ref)
	_ok(c.current == "hurt_angry", "HUD: enojo al recibir daño")
	c.set_dead(false)
	enemy.health.apply_damage(9999)
	_ok(c.current == "neutral", "HUD: una muerte ajena a ALIA no da victoria")
	enemy = _enemy(_room.world_root, 1.0)
	enemy.global_position = Vector2(760, 319)
	enemy.free()
	_ok(c.current == "neutral", "HUD: retirar un enemigo no da victoria")
	enemy = _enemy(_room.world_root, 1.0)
	enemy.global_position = Vector2(760, 319)
	_strike(enemy, false, 1.0, 9999, &"player")
	_ok(c.current == "victory_smile" and portrait.front.texture == CombatAssetCatalog.portrait("victory_smile"), "HUD: sonrisa al eliminar un enemigo")
	var area: Rect2 = hud.occupied_rect()
	var overlay: FpsOverlay = _room.get_node("UI/FpsOverlay") as FpsOverlay
	overlay._refresh_label()
	await _tick(2)
	var title: Label = _room.get_node("UI/TitleLabel") as Label
	var hint: Label = _room.get_node("UI/HintLabel") as Label
	_ok(area.size.x < 240.0 and area.size.y < 90.0 and area.encloses(portrait.get_global_rect()), "HUD compacto (%s)" % str(area.size))
	_ok(not area.intersects(overlay.fps_label.get_global_rect()) and not area.intersects(title.get_global_rect()) and not area.intersects(hint.get_global_rect()), "la depuración y los títulos no tapan el HUD")
	_ok(overlay.fps_label.text.contains("Heraldo"), "F3 muestra el estado del Heraldo")
	await _close()


# H -------------------------------------------------------------------

func _test_lighting() -> void:
	await _open()
	_keep_only(null)
	_put(300.0)
	var storm: Color = _room.weather.config.lighting_tint
	var lit: Color = EnemyLighting.effective_ambient(storm)
	_ok(lit.get_luminance() > storm.get_luminance() + 0.15 and lit.get_luminance() < 0.97, "ambiente mínimo de enemigos %.2f frente a %.2f de la escena" % [lit.get_luminance(), storm.get_luminance()])
	for id: String in ENEMIES + ["abyss_herald"]:
		var enemy: EnemyBase = _spawn(_room.world_root, id, Vector2(560, 300))
		await _tick(2)
		var mat: ShaderMaterial = enemy.sprite.material as ShaderMaterial
		var ambient: Vector3 = mat.get_shader_parameter("scene_ambient") if mat != null else Vector3.ONE
		_ok(mat != null and ambient.x < 0.95 and float(mat.get_shader_parameter("light_gain")) < 0.5 and enemy.sprite.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "%s: luz propia moderada y filtrado suave" % id)
		enemy.free()
	_ok(ResourceLoader.exists("res://assets/visual_recovery_v014/references/alia/ALIA.png"), "la referencia original de ALIA está disponible")
	_ok(is_equal_approx(VisualRecoveryCatalog.alia_scale(), 0.23188) and _view.secondary != null and _view.body_renderer != null and not _view.legacy_mode, "ALIA conserva escala y física secundaria")
	await _close()
