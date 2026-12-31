extends Node

## Demostración V0.1.14. No forma parte del juego. Aísla el guardado.

const COAST := "res://scenes/world/costa_apocalipsis_sala01.tscn"

var mode: String = "loco"
var _room: Node
var _alia: AliaMarker


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("mode="):
			mode = arg.substr(5)
	SaveManager.isolate()
	await _open_coast()
	await _wait(20)
	match mode:
		"run_right":
			await _run_dir(1.0, 4.2, 1.0)
		"run_left":
			await _run_dir(-1.0, 4.2, 1.0)
		"run_right_slow":
			await _run_dir(1.0, 7.5, 0.28)
		"run_left_slow":
			await _run_dir(-1.0, 7.5, 0.28)
		"loco":
			await _loco()
		"weapons":
			await _weapons()
		"outfit":
			await _outfit()
		"flame":
			await _flame()
		"herald":
			await _herald()
		"f8":
			await _f8()
		"enemies":
			await _enemies()
		_:
			push_error("modo desconocido: %s" % mode)
	_dump_audio()
	get_tree().quit()


func _open_coast() -> void:
	var packed := load(COAST) as PackedScene
	_room = packed.instantiate()
	get_tree().root.add_child.call_deferred(_room)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().current_scene = _room
	_alia = _room.get_node_or_null("World/AliaMarker") as AliaMarker
	if _alia != null:
		_alia.scripted_input_enabled = true
		_alia.scripted_axis = 0.0
		_tough()


func _tough() -> void:
	if _alia == null:
		return
	var health := _alia.get_node_or_null("HealthComponent") as HealthComponent
	if health != null:
		health.max_health = 999
		health.current_health = 999


func _wait(frames: int) -> void:
	for _i in frames:
		await get_tree().process_frame


func _seconds(sec: float) -> void:
	var left := sec
	while left > 0.0:
		await get_tree().process_frame
		left -= get_process_delta_time()


func _tap_key(keycode: Key) -> void:
	var down := InputEventKey.new()
	down.physical_keycode = keycode
	down.pressed = true
	Input.parse_input_event(down)
	await get_tree().process_frame
	await get_tree().process_frame
	var up := InputEventKey.new()
	up.physical_keycode = keycode
	up.pressed = false
	Input.parse_input_event(up)
	await get_tree().process_frame


func _run_dir(axis: float, seconds: float, scale: float) -> void:
	_clear_enemies()
	if _alia != null:
		_alia.global_position = Vector2(420.0 if axis > 0.0 else 900.0, 318.0)
		_alia.scripted_axis = axis
	Engine.time_scale = scale
	await _seconds(seconds)
	if _alia != null:
		_alia.scripted_axis = 0.0
	Engine.time_scale = 1.0
	await _seconds(0.4)


func _loco() -> void:
	_clear_enemies()
	if _alia == null:
		return
	_alia.global_position = Vector2(360.0, 318.0)
	# Caminar: eje corto y pausa.
	_alia.scripted_axis = 0.45
	await _seconds(1.4)
	_alia.scripted_axis = 0.0
	await _seconds(0.35)
	# Correr.
	_alia.scripted_axis = 1.0
	await _seconds(1.6)
	# Girar en plena carrera.
	_alia.scripted_axis = -1.0
	await _seconds(1.4)
	_alia.scripted_axis = 0.0
	await _seconds(0.3)
	await _tap_key(KEY_SPACE)
	await _seconds(0.9)
	await _tap_key(KEY_J)
	await _seconds(0.6)


func _weapons() -> void:
	_clear_enemies()
	if _alia != null:
		_alia.global_position = Vector2(420.0, 318.0)
		_alia.scripted_axis = 0.0
	AliaLoadout.set_outfit("default", true)
	AliaLoadout.set_weapon("blade", true)
	await _seconds(0.8)
	for _i in 4:
		await _tap_key(KEY_TAB)
		# Quieta, para que se vea el arma dibujada y no solo el nombre del HUD.
		await _seconds(0.7)
		await _tap_key(KEY_J)
		await _seconds(0.55)
	await _open_pause()
	await _seconds(1.6)
	await _tap_key(KEY_ESCAPE)
	await _seconds(0.3)


func _outfit() -> void:
	_clear_enemies()
	AliaLoadout.set_weapon("blade", true)
	AliaLoadout.set_outfit("default", true)
	if _alia != null:
		_alia.global_position = Vector2(420.0, 318.0)
	await _open_pause()
	await _seconds(1.2)
	var option := _room.find_child("OutfitOption", true, false) as OptionButton if _room != null else null
	if option != null:
		option.select(1)
		option.item_selected.emit(1)
	else:
		AliaLoadout.set_outfit("ritual", true)
	await _seconds(1.4)
	await _tap_key(KEY_ESCAPE)
	await _seconds(0.4)
	if _alia != null:
		_alia.scripted_axis = 1.0
	await _seconds(1.8)
	if _alia != null:
		_alia.scripted_axis = 0.0
	await _seconds(0.6)
	print("[Capture] traje=", AliaLoadout.outfit_id)


func _flame() -> void:
	_clear_enemies()
	var save := SaveManager.read_save(0)
	save.herald_defeated = true
	save.boss_defeated = true
	save.crystal_collected = true
	save.ability_unlocked = true
	save.crystal_pending = false
	SaveManager.write_save(save)
	AbilityUnlock.unlock("abyss_flame")
	if JudgmentSystem != null:
		JudgmentSystem.state = JudgmentSystem.STATE_NEUTRAL
	if _alia != null:
		_alia.global_position = Vector2(1680.0, 318.0)
		_alia.set("_facing", 1.0)
	await _seconds(0.6)
	var flame := _alia.get_node_or_null("AbyssFlame") as AbyssFlame if _alia != null else null
	for _i in 3:
		if flame != null:
			flame.cooldown_left = 0.0
			if _alia.energy != null:
				_alia.energy.current_energy = _alia.energy.max_energy
			flame.try_fire(_alia)
		await _seconds(0.7)
	await _seconds(0.5)


func _herald() -> void:
	_clear_enemies()
	if _alia != null:
		_alia.global_position = Vector2(1790.0, 318.0)
	var arena := _room.get_node_or_null("World/HeraldArena") as HeraldArena
	if arena == null:
		arena = get_tree().get_first_node_in_group("herald_arena") as HeraldArena
	var waited := 0
	while arena != null and (not arena.active or arena.herald == null) and waited < 180:
		await get_tree().process_frame
		waited += 1
	await _seconds(1.2)
	# Deja que el Heraldo ataque y que ALIA responda, para que se disparen sus efectos.
	if _alia != null:
		_alia.scripted_axis = 0.0
	await _seconds(2.4)
	var hits := 0
	while arena != null and arena.herald != null and arena.herald.health != null and arena.herald.health.current_health > 40 and hits < 8:
		if _alia != null:
			_alia.global_position = arena.herald.global_position + Vector2(-24.0, 0.0)
			_alia.set("_facing", 1.0)
			var combat := _alia.get_node_or_null("AliaCombat") as AliaCombat
			if combat != null:
				combat.try_light_attack()
		await _seconds(0.4)
		hits += 1
	print("[Capture] herald_hurt=", CombatFeedback.sfx_count("herald_hurt"), " golpes=", hits)
	await _seconds(0.4)
	if arena != null and arena.herald != null and arena.herald.health != null and arena.herald.health.current_health > 0:
		arena.herald.receive_execute(9999)
	await _seconds(1.6)
	var crystal := _room.get_node_or_null("World/AbyssFireCrystal") as Node2D
	if crystal != null and _alia != null:
		_alia.global_position = Vector2(crystal.global_position.x, 318.0)
		_alia.scripted_axis = 0.0
	await _seconds(0.8)
	await _tap_key(KEY_E)
	await _seconds(2.2)
	var after := SaveManager.read_save(0)
	print("[Capture] cristal=", after.crystal_collected, " llama=", after.ability_unlocked)
	if JudgmentSystem != null:
		JudgmentSystem.state = JudgmentSystem.STATE_NEUTRAL
	var seal := get_tree().get_first_node_in_group("fire_seal") as Node2D
	if seal != null and _alia != null:
		_alia.global_position = Vector2(seal.global_position.x - 70.0, 318.0)
		_alia.set("_facing", 1.0)
		await _seconds(0.5)
		var flame := _alia.get_node_or_null("AbyssFlame") as AbyssFlame
		if flame != null:
			flame.cooldown_left = 0.0
			if _alia.energy != null:
				_alia.energy.current_energy = _alia.energy.max_energy
			flame.try_fire(_alia)
		await _seconds(1.1)
		_alia.scripted_axis = 1.0
		await _seconds(1.2)
		_alia.scripted_axis = 0.0
	var opened := false
	if seal != null:
		opened = bool(seal.get("opened"))
	var guard := _room.get_node_or_null("World/Zone2Guard") if _room != null else null
	print("[Capture] sello=", opened, " cierre=", guard != null, " zona2=", ResourceLoader.exists("res://scenes/world/ash_sanctuary.tscn"))


func _enemies() -> void:
	# No se limpian los enemigos: la Costa tiene que disparar sus sonidos de ataque y de daño.
	if _alia == null:
		return
	_alia.global_position = Vector2(400.0, 318.0)
	await _seconds(2.2)
	await _tap_key(KEY_J)
	await _seconds(0.35)
	await _tap_key(KEY_J)
	await _seconds(0.8)
	_alia.global_position = Vector2(520.0, 318.0)
	await _seconds(1.6)
	# El devorador vuela alto. Se le baja al alcance del golpe para oír su daño; el efecto es el mismo de la partida.
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var flyer := node as Node2D
		if flyer != null and str(flyer.get("enemy_id")) == "winged_devourer":
			flyer.global_position = Vector2(_alia.global_position.x + 26.0, 304.0)
	await _seconds(0.2)
	await _tap_key(KEY_J)
	await _seconds(0.4)
	await _tap_key(KEY_J)
	await _seconds(1.0)
	_alia.global_position = Vector2(960.0, 318.0)
	await _seconds(2.2)
	await _tap_key(KEY_J)
	await _seconds(0.8)
	_alia.global_position = Vector2(1340.0, 318.0)
	await _seconds(2.6)
	for _i in 4:
		await _tap_key(KEY_J)
		await _seconds(0.4)
	await _seconds(1.2)


func _f8() -> void:
	await _tap_key(KEY_F8)
	await _seconds(1.2)
	await _open_coast_again()
	await _seconds(1.4)
	await _tap_key(KEY_F8)
	await _seconds(0.8)
	await _open_coast_again()
	await _seconds(1.0)
	await _tap_key(KEY_F6)
	await _seconds(0.6)
	await _open_coast_again()
	await _seconds(1.0)


func _open_coast_again() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_room = get_tree().current_scene
	if _room == null:
		_room = get_tree().root.get_node_or_null("CostaApocalipsisSala01")
	if _room != null:
		_alia = _room.get_node_or_null("World/AliaMarker") as AliaMarker
		if _alia != null:
			_alia.scripted_input_enabled = true
			_tough()


func _open_pause() -> void:
	await _tap_key(KEY_ESCAPE)
	await _seconds(0.2)


func _clear_enemies() -> void:
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Node2D
		if enemy != null:
			enemy.queue_free()


func _dump_audio() -> void:
	print("[Audio] resumen musica=", MusicDirector.current_track, " costa=", MusicDirector.coast_starts, " heraldo=", MusicDirector.herald_starts, " cortes=", MusicDirector.herald_stops)
	var keys: Array = CombatFeedback.sfx_counts.keys()
	keys.sort()
	for key: Variant in keys:
		print("[Audio] resumen ", key, "=", CombatFeedback.sfx_counts[key])
	print("[Audio] ultimo=", CombatFeedback.last_sfx)
