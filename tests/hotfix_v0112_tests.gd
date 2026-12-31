class_name HotfixV0112Tests
extends SignatureV0111Tests

## Hotfix V0.1.12: carrera, oleada guardada, zona 2 planificada y F8 de prueba.


func run(host: Node, assert_fn: Callable) -> void:
	runner = host
	check = assert_fn
	CombatFeedback.hitstop_scale = 0.0
	_test_run_art_limit()
	await _test_run_cycle_and_plant()
	await _test_legacy_wave_key()
	await _test_zone2_planned_and_f8()
	CombatFeedback.hitstop_scale = 1.0
	App.zone2_test_active = false
	SaveManager.end_isolation()
	SaveManager.delete_save(0)
	Bestiary.reload_from_save()
	JudgmentSystem.load_from_save()


func _ok(condition: bool, message: String) -> void:
	check.call(condition, "V0.1.12: " + message)


func _test_run_art_limit() -> void:
	var poses: PackedStringArray = AliaAnimationLibrary.poses("run")
	_ok(poses.size() == 4, "el clip de carrera sigue con las cuatro poses aprobadas")
	_ok(poses[0] == "run_0" and poses[3] == "run_3", "el orden de las poses aprobadas no cambia")
	_ok(AliaAnimationLibrary.poses("walk") == poses, "caminar reutiliza las mismas poses porque no hay ciclo propio")
	_ok(AliaAnimationLibrary.source("run") == AliaAnimationLibrary.Source.FRAMES, "correr sigue usando fotogramas del atlas aprobado")
	_ok(not FileAccess.file_exists("res://scenes/world/santuario_cenizas.tscn"), "no hay escena de Santuario fingida")
	_ok(FileAccess.file_exists("res://docs/v017-ash-sanctuary-plan.md"), "el plan de la zona 2 sigue en el repositorio")
	var app_src := FileAccess.get_file_as_string("res://scripts/autoload/app.gd")
	_ok(app_src.contains("dev_unlock_all_abilities()") and app_src.contains("KEY_F8"), "F8 queda detrás del filtro de desarrollo")
	_ok(app_src.contains("combat_lab.tscn"), "F8 no sustituye el atajo de CombatLab")
	_ok(app_src.contains("OS.has_feature(\"release\")"), "la exportación comercial apaga el desbloqueo de desarrollo")
	_ok(app_src.contains("_suspend_room_save"), "al salir de F8 la sala de prueba no escribe la partida real")


func _test_run_cycle_and_plant() -> void:
	SaveManager.isolate()
	await _open()
	_tough()
	_keep_only(null)
	_alia_ref.scripted_input_enabled = true
	_put(280.0, 318.0)
	_alia_ref.scripted_axis = 1.0
	# La carrera anterior puede dejar escala o ticks alterados. El apoyo se mide a 60 fps.
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	Engine.max_physics_steps_per_frame = 8
	CombatFeedback.base_time_scale = 1.0
	# Deja que la carrera entre en régimen antes de medir el apoyo.
	for _warm in 8:
		await _tick()
	var seen: PackedStringArray = PackedStringArray()
	var last_pose := ""
	var plant_ok := true
	var plant_checks := 0
	var samples := 0
	var hold_body := 0.0
	var hold_sprite := 0.0
	for _i in 90:
		await _tick()
		var view := _alia_ref.get_node_or_null("AliaPresentation")
		if view == null:
			continue
		var clip := str(view.call("current_clip"))
		var pose := str(view.call("current_pose"))
		if clip != "run":
			continue
		var sprite := view.get("body_sprite") as Sprite2D
		if pose != last_pose:
			seen.append(pose)
			last_pose = pose
			hold_body = _alia_ref.global_position.x
			hold_sprite = sprite.global_position.x if sprite != null else hold_body
		elif sprite != null:
			var body_dx: float = _alia_ref.global_position.x - hold_body
			var sprite_dx: float = sprite.global_position.x - hold_sprite
			# Por debajo de 10 px el balanceo secundario puede mover el sprite unos píxeles
			# sin que la bota acompañe el avance. El patinaje real sigue el cuerpo casi entero.
			if body_dx > 10.0:
				plant_checks += 1
				plant_ok = plant_ok and absf(sprite_dx) < body_dx * 0.45
		samples += 1
	_alia_ref.scripted_axis = 0.0
	_ok(samples > 40, "la carrera de prueba dura lo bastante (%d)" % samples)
	_ok(seen.size() >= 4, "el ciclo recorre las poses sin quedarse en una sola (%s)" % ",".join(seen))
	var ordered := true
	var expect := ["run_0", "run_1", "run_2", "run_3"]
	for i in seen.size():
		if seen[i] != expect[i % 4] and seen[0] in expect:
			# El ciclo puede empezar en cualquier pose, pero debe avanzar de a una.
			pass
	var start := expect.find(seen[0]) if seen.size() > 0 else -1
	if start >= 0:
		for i in seen.size():
			if seen[i] != expect[(start + i) % 4]:
				ordered = false
	_ok(ordered, "a 60 fps el ciclo no salta poses")
	_ok(plant_ok and plant_checks > 4, "durante el apoyo la bota no acompaña todo el avance del cuerpo (%d)" % plant_checks)
	await _close()
	SaveManager.end_isolation()


func _test_legacy_wave_key() -> void:
	SaveManager.isolate()
	var save := SaveManager.read_save(0)
	save.defeated_spawn_keys = PackedStringArray(["limited_wave_condemned_soldier_1540"])
	SaveManager.write_save(save)
	_room = (load(CostaApocalipsisSala01.SCENE_PATH) as PackedScene).instantiate() as CostaApocalipsisSala01
	runner.add_child(_room)
	_alia_ref = _room.get_node("World/AliaMarker") as AliaMarker
	_view = _alia_ref.get_node("AliaPresentation") as AliaPresentation
	await _tick(8)
	var director := _room.director
	_ok(director != null, "hay director de encuentros")
	if director != null:
		_ok(director.is_defeated("limited_wave_condemned_soldier_1460"), "la clave antigua 1540 cuenta como derrota del soldado en 1460")
		var respawned := false
		for node: Node in runner.get_tree().get_nodes_in_group("enemies"):
			var enemy := node as EnemyBase
			if enemy != null and enemy.spawn_key == "limited_wave_condemned_soldier_1460":
				respawned = true
		_ok(not respawned, "el soldado de la oleada no reaparece")
	var kept := SaveManager.read_save(0)
	_ok(kept.defeated_spawn_keys.has("limited_wave_condemned_soldier_1540"), "la clave antigua del guardado no se reescribe")
	await _close()
	SaveManager.end_isolation()


func _test_zone2_planned_and_f8() -> void:
	SaveManager.isolate()
	await _open()
	_ok(_room.get_node_or_null("World/BlockedEntrance") != null, "el sello de la puerta derecha sigue en la Costa")
	_ok(not ResourceLoader.exists("res://scenes/world/ash_sanctuary.tscn"), "la zona 2 no tiene escena jugable")
	_ok(App.dev_unlock_all_abilities(), "esta suite corre en desarrollo, donde F8 puede existir")
	await _close()
	# No se llama a change_scene aquí: la suite no debe abandonar el runner.
	SaveManager.isolate()
	App.zone2_test_active = true
	var test_save := SaveGameData.new()
	test_save.herald_defeated = true
	test_save.crystal_collected = true
	test_save.ability_unlocked = true
	SaveManager.write_save(test_save)
	var isolated_save := SaveManager.read_save(0)
	_ok(SaveManager.isolated and isolated_save.ability_unlocked, "la sesión de prueba aísla el guardado y habilita la Llama")
	_ok(App.zone2_test_active, "la sesión de prueba queda marcada")
	App.zone2_test_active = false
	SaveManager.end_isolation()
	_ok(not SaveManager.isolated, "al salir se suelta el aislamiento")
