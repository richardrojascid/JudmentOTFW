class_name HotfixV0113Tests
extends HotfixV0112Tests

## V0.1.13: armas, Llama detallada, audio, música y texto del cristal.
## La carrera sigue con el atlas aprobado. La zona 2 sigue planificada.


func run(host: Node, assert_fn: Callable) -> void:
	runner = host
	check = assert_fn
	_test_weapons_and_flame()
	_test_audio_assets()
	_test_crystal_notice_source()
	_test_zone2_still_planned()
	await _test_weapon_switch_runtime()
	await _test_herald_hurt_on_hit_and_execute()
	AliaLoadout.set_weapon(AliaLoadout.WEAPON_BLADE, false)
	SaveManager.delete_save(0)


func _ok13(condition: bool, message: String) -> void:
	check.call(condition, "V0.1.13: " + message)


func _test_weapons_and_flame() -> void:
	_ok13(AliaLoadout.WEAPONS.size() == 4, "hay cuatro armas jugables")
	AliaLoadout.set_weapon(AliaLoadout.WEAPON_BLADE, false)
	_ok13(is_equal_approx(AliaLoadout.damage_scale(), 1.0) and is_equal_approx(AliaLoadout.reach_scale(), 1.0), "la espada actual conserva daño y alcance")
	AliaLoadout.set_weapon(AliaLoadout.WEAPON_DAGGER, false)
	_ok13(AliaLoadout.damage_scale() < 1.0 and AliaLoadout.reach_scale() < 1.0, "la daga pega menos y llega menos")
	AliaLoadout.set_weapon(AliaLoadout.WEAPON_CHAIN, false)
	_ok13(AliaLoadout.reach_scale() > 1.0 and AliaLoadout.damage_scale() > 1.0, "la espada cadena llega más y pega más")
	AliaLoadout.set_weapon(AliaLoadout.WEAPON_WING, false)
	_ok13(AliaLoadout.weapon_id == AliaLoadout.WEAPON_WING, "el aletazo cortante se puede equipar")
	for id: String in AliaLoadout.WEAPONS:
		_ok13(FileAccess.file_exists("res://assets/v0113/weapons/%s.png" % id), "icono propio de %s" % id)
	var flame := AbyssFlameBolt.flame_texture()
	_ok13(flame != null and flame.get_width() == 48 and flame.get_height() == 72, "la Llama mide 48x72")
	_ok13(is_equal_approx(AbyssFlameBolt.new().life, 1.25), "el alcance temporal de la Llama no baja")
	AliaLoadout.set_weapon(AliaLoadout.WEAPON_BLADE, false)


func _test_audio_assets() -> void:
	for id: String in ["alia_step", "alia_swing", "alia_effort", "alia_hurt", "soldier_attack", "guardian_attack", "devourer_attack", "herald_attack", "herald_hurt"]:
		var stream := CombatFeedback.sfx_stream(id)
		_ok13(stream != null and stream.get_length() > 0.04, "el efecto %s carga" % id)
	_ok13(ResourceLoader.exists(MusicDirector.COAST_PATH) and ResourceLoader.exists(MusicDirector.HERALD_PATH), "existen las dos piezas de música")
	var coast := load(MusicDirector.COAST_PATH) as AudioStreamWAV
	MusicDirector.play_coast()
	_ok13(coast != null and coast.loop_mode == AudioStreamWAV.LOOP_FORWARD and coast.loop_end > coast.loop_begin, "la música de la Costa avanza en bucle")
	_ok13(not FileAccess.file_exists("res://scenes/world/ash_sanctuary.tscn"), "no se finge una zona 2 terminada")


func _test_crystal_notice_source() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/world/abyss_fire_crystal.gd")
	_ok13(src.contains("CrystalUnlockLayer") and src.contains("arena_world_labels"), "el aviso del cristal usa una capa propia y aparta el rótulo de la arena")
	_ok13(src.contains("CrystalPromptLayer") and src.contains("respawn_point"), "el aviso de recoger el cristal usa una capa propia y aparta el punto de respawn")
	_ok13(src.contains("Vector2(70, 64)"), "el aviso queda bajo el HUD y fuera de la etiqueta de la arena")


func _test_zone2_still_planned() -> void:
	_ok13(FileAccess.file_exists("res://docs/v017-ash-sanctuary-plan.md"), "el plan del Santuario sigue documentado")
	var app_src := FileAccess.get_file_as_string("res://scripts/autoload/app.gd")
	_ok13(app_src.contains("dev_unlock_all_abilities()") and app_src.contains("KEY_F8"), "F8 sigue detrás del filtro de desarrollo")
	_ok13(app_src.contains("combat_lab.tscn"), "CombatLab conserva su F8")
	_ok13(app_src.contains("_suspend_room_save()"), "F8 suspende el guardado de la sala antes de cambiar de escena")


func _test_weapon_switch_runtime() -> void:
	SaveManager.isolate()
	await _open()
	_ok13(_room.get_node_or_null("World/AliaMarker/GameHud") != null or get_tree_hud(), "el HUD está en la Costa")
	AliaLoadout.set_weapon(AliaLoadout.WEAPON_DAGGER, true)
	_ok13(SaveManager.read_save(0).equipped_weapon == "dagger", "el cambio de arma queda guardado")
	var combat := _alia_ref.get_node_or_null("AliaCombat") as AliaCombat
	_ok13(combat != null, "ALIA conserva el combate")
	if combat != null:
		combat.call("_apply_weapon_reach")
		var box := combat.get_node_or_null("AttackHitboxes/LightHitbox") as HitboxComponent
		_ok13(box != null and absf(box.position.x) < 23.0, "la daga acorta el alcance del golpe ligero")
	AliaLoadout.set_weapon(AliaLoadout.WEAPON_BLADE, true)
	await _close()
	SaveManager.end_isolation()


func _test_herald_hurt_on_hit_and_execute() -> void:
	SaveManager.isolate()
	await _open()
	_tough()
	_ok13(_alia_ref != null, "ALIA está en la Costa para el combate del Heraldo")
	if _alia_ref == null:
		await _close()
		SaveManager.end_isolation()
		return
	_alia_ref.global_position = Vector2(1790.0, 318.0)
	var arena := _room.get_node_or_null("World/HeraldArena") as HeraldArena
	var waited := 0
	while arena != null and (not arena.active or arena.herald == null) and waited < 240:
		await _tick(1)
		waited += 1
	_ok13(arena != null and arena.herald != null, "el Heraldo aparece en la arena")
	if arena == null or arena.herald == null:
		await _close()
		SaveManager.end_isolation()
		return
	var before := CombatFeedback.sfx_count("herald_hurt")
	var combat := _alia_ref.get_node_or_null("AliaCombat") as AliaCombat
	var landed := false
	for _i in 8:
		_alia_ref.global_position = arena.herald.global_position + Vector2(-24.0, 0.0)
		_alia_ref.set("_facing", 1.0)
		if combat != null:
			combat.try_light_attack()
		await _tick(24)
		if CombatFeedback.sfx_count("herald_hurt") > before:
			landed = true
			break
	_ok13(landed, "un golpe ligero al Heraldo dispara herald_hurt")
	var after_hit := CombatFeedback.sfx_count("herald_hurt")
	if arena.herald.health != null and arena.herald.health.current_health > 0:
		arena.herald.receive_execute(9999)
	await _tick(2)
	_ok13(CombatFeedback.sfx_count("herald_hurt") > after_hit, "la ejecución del Heraldo también dispara herald_hurt")
	await _close()
	SaveManager.end_isolation()


func get_tree_hud() -> bool:
	return runner.get_tree().get_first_node_in_group("game_hud") != null
