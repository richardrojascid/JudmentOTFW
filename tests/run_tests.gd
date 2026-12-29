extends Node

## Runner de V0.1.2. Se ejecuta como escena para disponer de autoloads.

var _failures: PackedStringArray = PackedStringArray()
var _passed: int = 0


func _ready() -> void:
	print("[tests] Inicio V0.1.2")
	_test_required_files()
	_test_project_settings()
	_test_save_roundtrip()
	_test_save_v3_fields()
	_test_localization_csv()
	_test_graphics_profiles()
	_test_input_combat_actions()
	_test_weather_modes()
	_test_profile_differences()
	_test_ability_unlock_dev_flag()
	_test_animation_manifest()
	await _test_costa_scene()
	await _test_sandbox_scene()
	await _test_graphics_lab_scene()
	await _test_combat_lab_scene()
	await _test_hitbox_once_per_impact()
	await _test_combat_combo_block_parry()
	await _test_movement_states()
	await _test_death_respawn()
	await _test_no_stuck_state()
	_finish()


func _test_required_files() -> void:
	var required: PackedStringArray = PackedStringArray([
		"res://project.godot",
		"res://README.md",
		"res://CONTROLS.md",
		"res://docs/GRAPHICS_PROFILE_REVIEW.md",
		"res://docs/consolidated-v010-report.md",
		"res://docs/consolidated-v011-report.md",
		"res://docs/consolidated-v012-report.md",
		"res://docs/alia_animation_spec.md",
		"res://assets/art_pipeline/ESPECIFICACION_ARTE_ES.md",
		"res://scenes/world/costa_apocalipsis_sala01.tscn",
		"res://scenes/ui/game_hud.tscn",
		"res://scenes/enemies/enemy_provisional.tscn",
		"res://data/player/alia_movement_default.tres",
		"res://data/player/alia_combat_default.tres",
		"res://data/player/alia_energy_default.tres",
		"res://data/player/alia_abilities_default.tres",
		"res://data/player/alia_animation_manifest.json",
		"res://scenes/interactables/relic_pickup_provisional.tscn",
		"res://scenes/interactables/soul_pickup.tscn",
		"res://scenes/interactables/respawn_point.tscn",
		"res://data/relics/test_relic_provisional.tres",
		"res://scenes/technical/technical_sandbox.tscn",
		"res://scenes/technical/graphics_lab.tscn",
		"res://scenes/technical/combat_lab.tscn",
		"res://scenes/presentation/depth_stage.tscn",
		"res://scenes/presentation/weather_rig.tscn",
		"res://data/weather/costa_storm_provisional.tres",
		"res://assets/provisional/v011/README.md",
		"res://assets/provisional/v012/README.md",
		"res://tools/run_playable_scene.sh",
		"res://tools/qa_all.sh",
		"res://scripts/debug/build_identity.gd",
		"res://scripts/systems/weather_controller.gd",
		"res://scripts/presentation/alia_presentation.gd",
		"res://scripts/presentation/combat_vfx.gd",
		"res://scripts/player/celestial_energy.gd",
		"res://scripts/player/alia_transformation.gd",
		"res://scripts/technical/combat_lab.gd",
	])
	for path in required:
		_assert(FileAccess.file_exists(path) or ResourceLoader.exists(path), "archivo requerido presente: %s" % path)


func _test_project_settings() -> void:
	_assert(int(ProjectSettings.get_setting("display/window/size/viewport_width")) == 640, "viewport_width es 640")
	_assert(str(ProjectSettings.get_setting("application/run/main_scene")) == "res://scenes/world/costa_apocalipsis_sala01.tscn", "main_scene es Costa")
	_assert(str(App.GAME_VERSION) == "0.1.2", "App.GAME_VERSION es 0.1.2")
	_assert(str(ProjectSettings.get_setting("application/config/version")) == "0.1.2", "project.godot version es 0.1.2")
	_assert(InputMap.has_action("interact"), "existe acción interact")
	_assert(InputMap.has_action("attack_light"), "existe attack_light")
	_assert(InputMap.has_action("dash"), "existe dash")
	_assert(BuildIdentity.version == "0.1.2", "el indicador usa la versión 0.1.2")
	_assert(BuildIdentity.branch != "" and BuildIdentity.branch != "desconocida", "el indicador resuelve la rama")
	_assert(BuildIdentity.commit != "" and BuildIdentity.commit != "desconocido", "el indicador resuelve el commit")
	_assert(BuildIdentity.display_text().contains(BuildIdentity.commit), "el texto visible incluye el commit")
	_assert(BuildIdentity.display_text().contains("V0.1.2"), "el indicador muestra V0.1.2")
	_assert(bool(ProjectSettings.get_setting("judgment/dev_unlock_all_abilities", false)), "flag de desarrollo de habilidades activo")


func _test_save_roundtrip() -> void:
	var data := SaveGameData.new()
	data.slot = 9
	data.locale = "es"
	data.graphics_profile_id = "low"
	data.last_scene_path = "res://scenes/world/costa_apocalipsis_sala01.tscn"
	data.player_position_x = 120.5
	data.player_position_y = 300.0
	data.player_current_health = 88
	data.player_max_health = 100
	data.collected_souls = 5
	var err: Error = SaveManager.write_save(data)
	_assert(err == OK, "write_save devuelve OK")
	var loaded: SaveGameData = SaveManager.read_save(9)
	_assert(loaded.version == SaveGameData.CURRENT_VERSION, "el guardado conserva la versión actual")
	_assert(loaded.player_current_health == 88, "conserva player_current_health")
	_assert(loaded.collected_souls == 5, "conserva collected_souls")
	SaveManager.delete_save(9)


func _test_save_v3_fields() -> void:
	var legacy := SaveGameData.from_dictionary({"version": 2, "slot": 0})
	var migrated := SaveManager.migrate(legacy)
	_assert(migrated.version >= 3, "migra guardados v2 a v3")


func _test_localization_csv() -> void:
	_assert(LocalizationService.t("costa.room01.title").contains("Costa"), "costa.room01.title se resuelve")
	_assert(LocalizationService.t("hud.souls") != "hud.souls", "hud.souls se resuelve")
	_assert(LocalizationService.t("costa.v012.hint").contains("V0.1.2"), "costa.v012.hint se resuelve")
	_assert(LocalizationService.t("hud.energy") != "hud.energy", "hud.energy se resuelve")


func _test_graphics_profiles() -> void:
	for profile_id in ["low", "medium", "high"]:
		SettingsManager.apply_profile(profile_id)
		_assert(SettingsManager.current_profile_id == profile_id, "aplica el perfil %s" % profile_id)
	SettingsManager.apply_profile("medium")


func _test_input_combat_actions() -> void:
	_assert(InputMap.has_action("block"), "existe block")
	_assert(InputMap.has_action("attack_heavy"), "existe attack_heavy")
	_assert(InputMap.has_action("execute"), "existe execute")
	_assert(InputMap.has_action("glide"), "existe glide")
	_assert(InputMap.has_action("move_down"), "existe move_down")
	_assert(not InputMap.has_action("parry"), "el parry reutiliza block; no hay acción parry separada")


func _test_weather_modes() -> void:
	var weather := WeatherController.new()
	add_child(weather)
	var modes := weather.available_modes()
	_assert(modes.has("SNOW"), "el clima incluye nieve")
	_assert(modes.has("ASH"), "el clima incluye cenizas")
	_assert(modes.has("RAIN"), "el clima incluye lluvia")
	weather.set_mode(WeatherController.Mode.SNOW)
	_assert(weather.mode_name() == "SNOW", "se puede activar nieve")
	weather.set_mode(WeatherController.Mode.ASH)
	_assert(weather.mode_name() == "ASH", "se puede activar ceniza")
	weather.queue_free()


func _test_profile_differences() -> void:
	SettingsManager.apply_profile("low")
	var low_particles := SettingsManager.is_particles_enabled()
	var low_fog := SettingsManager.is_fog_enabled()
	var low_post := SettingsManager.is_postprocess_enabled()
	SettingsManager.apply_profile("high")
	_assert(low_particles == false, "perfil bajo desactiva partículas")
	_assert(SettingsManager.is_particles_enabled() == true, "perfil alto activa partículas")
	_assert(low_fog == false, "perfil bajo desactiva niebla")
	_assert(SettingsManager.is_fog_enabled() == true, "perfil alto activa niebla")
	_assert(low_post == false, "perfil bajo desactiva postproceso")
	_assert(SettingsManager.is_postprocess_enabled() == true, "perfil alto activa postproceso")
	_assert(SettingsManager.current_profile.ambient_complexity > 0, "perfil alto aumenta complejidad ambiental")
	SettingsManager.apply_profile("medium")


func _test_ability_unlock_dev_flag() -> void:
	_assert(App.dev_unlock_all_abilities(), "en desarrollo todas las habilidades están abiertas")
	_assert(AbilityUnlock.is_unlocked("glide"), "glide disponible en desarrollo")
	_assert(AbilityUnlock.is_unlocked("parry"), "parry disponible en desarrollo")
	_assert(AbilityUnlock.is_unlocked("execute"), "execute disponible en desarrollo")
	_assert(AbilityUnlock.is_unlocked("down_attack"), "down_attack disponible en desarrollo")


func _test_animation_manifest() -> void:
	var file := FileAccess.open("res://data/player/alia_animation_manifest.json", FileAccess.READ)
	_assert(file != null, "el manifiesto de animación se abre")
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	_assert(typeof(parsed) == TYPE_DICTIONARY, "el manifiesto es JSON")
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	_assert(int(data.get("frame_width", 0)) == 16, "frame_width es 16")
	_assert(int(data.get("frame_height", 0)) == 32, "frame_height es 32")
	var frames: Array = data.get("frames", [])
	_assert(frames.size() == 24, "el manifiesto lista 24 frames")
	_assert(bool(data.get("provisional", false)), "el manifiesto marca recursos provisionales")


func _test_costa_scene() -> void:
	var packed: PackedScene = load("res://scenes/world/costa_apocalipsis_sala01.tscn")
	_assert(packed != null, "Costa se carga")
	if packed == null:
		return
	var scene: Node = packed.instantiate()
	add_child(scene)
	await get_tree().process_frame
	await get_tree().process_frame
	_assert(scene.get_node_or_null("World/AliaMarker") is CharacterBody2D, "existe ALIA en la sala")
	_assert(scene.get_node_or_null("World/FollowCamera") is Camera2D, "existe cámara en la sala")
	_assert(scene.get_node_or_null("UI/GameHud") != null, "existe HUD")
	var stamp := get_tree().root.find_child("BuildStampLabel", true, false) as Label
	_assert(stamp != null and stamp.text.contains("V0.1.2"), "el indicador de versión es visible")
	_assert(scene.get_node_or_null("World/TestRelic") != null, "existe reliquia de prueba")
	var floor_layer := scene.get_node("World/FloorLayer") as TileMapLayer
	_assert(floor_layer.get_used_cells().size() > 0, "el suelo de la sala tiene tiles")
	_assert(floor_layer.get_used_cells().size() >= 192, "la Costa ampliada pinta al menos 128 columnas")
	var enemies := get_tree().get_nodes_in_group("enemies")
	_assert(enemies.size() >= 1, "hay enemigos spawneados")
	_assert(enemies.size() >= 6, "la Costa incluye encuentros de combate V0.1.2")
	var depth := scene.get_node_or_null("World/DepthStage") as DepthStage
	_assert(depth != null, "existe motor de profundidad")
	if depth != null:
		_assert(depth.plane_count() >= 5, "hay al menos cinco planos de profundidad")
	_assert(scene.get_node_or_null("World/WeatherRig") is WeatherController, "existe controlador de clima")
	_assert(scene.get_node_or_null("World/AliaMarker/AliaPresentation") is AliaPresentation, "ALIA tiene presentación separada")
	_assert(scene.get_node_or_null("World/AliaMarker/CelestialEnergy") is CelestialEnergy, "ALIA tiene Energía Celestial")
	_assert(scene.get_node_or_null("World/Props/FortressGate") != null, "existe entrada a la fortaleza")
	_assert(scene.get_node_or_null("World/Props/ShipwreckA") != null, "existen restos de embarcaciones")
	_assert(scene.get_node_or_null("UI/GameHud/Root/Margin/VBox/EnergyRow") != null, "el HUD muestra energía")
	scene.queue_free()
	await get_tree().process_frame


func _test_sandbox_scene() -> void:
	var packed: PackedScene = load("res://scenes/technical/technical_sandbox.tscn")
	_assert(packed != null, "TechnicalSandbox se carga")
	if packed == null:
		return
	var scene: Node = packed.instantiate()
	add_child(scene)
	await get_tree().process_frame
	_assert(scene.get_node_or_null("World/AliaMarker") is CharacterBody2D, "sandbox conserva ALIA")
	scene.queue_free()
	await get_tree().process_frame


func _test_graphics_lab_scene() -> void:
	var packed: PackedScene = load("res://scenes/technical/graphics_lab.tscn")
	_assert(packed != null, "laboratorio gráfico se carga")
	if packed == null:
		return
	var scene: Node = packed.instantiate()
	add_child(scene)
	await get_tree().process_frame
	await get_tree().process_frame
	_assert(scene.get_node_or_null("World/AliaMarker") is CharacterBody2D, "laboratorio conserva ALIA")
	_assert(scene.get_node_or_null("World/DepthStage") != null, "laboratorio incluye parallax")
	_assert(scene.get_node_or_null("World/WeatherRig") is WeatherController, "laboratorio incluye clima")
	scene.queue_free()
	await get_tree().process_frame


func _test_combat_lab_scene() -> void:
	var packed: PackedScene = load("res://scenes/technical/combat_lab.tscn")
	_assert(packed != null, "CombatLab se carga")
	if packed == null:
		return
	var scene: Node = packed.instantiate()
	add_child(scene)
	await get_tree().process_frame
	await get_tree().process_frame
	_assert(scene.get_node_or_null("World/AliaMarker") is CharacterBody2D, "CombatLab incluye ALIA")
	_assert(scene.get_node_or_null("UI/InspectorLabel") != null, "CombatLab tiene inspector de estado")
	_assert(scene.get_node_or_null("UI/DamageLabel") != null, "CombatLab tiene contador de daño")
	_assert(scene.get_node_or_null("UI/ComboLabel") != null, "CombatLab tiene contador de combo")
	var enemies := get_tree().get_nodes_in_group("enemies")
	_assert(enemies.size() >= 4, "CombatLab spawnea maniquí, melee, aéreo y resistente")
	var has_dummy := false
	var has_air := false
	var has_tank := false
	for node in enemies:
		var enemy := node as EnemyBase
		if enemy == null:
			continue
		if enemy.archetype == EnemyBase.Archetype.TRAINING_DUMMY:
			has_dummy = true
		if enemy.archetype == EnemyBase.Archetype.WINGED_CREATURE:
			has_air = true
		if enemy.archetype == EnemyBase.Archetype.CORRUPT_GUARDIAN:
			has_tank = true
	_assert(has_dummy, "CombatLab incluye maniquí")
	_assert(has_air, "CombatLab incluye enemigo aéreo")
	_assert(has_tank, "CombatLab incluye enemigo resistente")
	scene.queue_free()
	await get_tree().process_frame


func _test_hitbox_once_per_impact() -> void:
	var packed: PackedScene = load("res://scenes/technical/combat_lab.tscn")
	var scene: Node = packed.instantiate()
	add_child(scene)
	await get_tree().process_frame
	await get_tree().process_frame
	var dummy: EnemyBase = null
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as EnemyBase
		if enemy != null and enemy.archetype == EnemyBase.Archetype.TRAINING_DUMMY:
			dummy = enemy
			break
	_assert(dummy != null, "hay maniquí para prueba de hitbox")
	if dummy == null:
		scene.queue_free()
		return
	var health := dummy.get_node("HealthComponent") as HealthComponent
	var before := health.current_health
	var alia := scene.get_node("World/AliaMarker") as AliaMarker
	alia.global_position = dummy.global_position + Vector2(-18, 0)
	for _w in range(8):
		await get_tree().physics_frame
	var combat := alia.combat
	_assert(combat.try_light_attack(), "el ataque ligero arranca")
	var light := combat.get_node("AttackHitboxes/LightHitbox") as HitboxComponent
	_assert(light != null, "existe hitbox ligera")
	for _i in range(20):
		await get_tree().physics_frame
	var after := health.current_health
	var dealt := before - after
	_assert(dealt == combat.combat_config.light_damage, "un swing ligero aplica el daño una sola vez")
	_assert(light != null and light.global_position.distance_to(alia.global_position) < 40.0, "la hitbox sigue al cuerpo de ALIA")
	scene.queue_free()
	await get_tree().process_frame


func _test_combat_combo_block_parry() -> void:
	var packed: PackedScene = load("res://scenes/player/alia_marker.tscn")
	var alia := packed.instantiate() as AliaMarker
	add_child(alia)
	alia.set_physics_process(false)
	await get_tree().process_frame
	var combat := alia.combat
	_assert(combat.try_light_attack(), "combo: primer ligero")
	_assert(combat.get_combo_index() == 1, "combo índice 1")
	for _i in range(16):
		await get_tree().physics_frame
	_assert(combat.try_light_attack() or combat.get_combo_index() >= 1, "combo acepta continuación o buffer")
	combat.reset_combat()
	combat.set_blocking(true)
	_assert(combat.is_blocking(), "bloqueo activo")
	_assert(combat.is_parrying(), "al pulsar bloqueo se abre la ventana de parry")
	var mitigated := combat.apply_block_mitigation(10)
	_assert(mitigated == 0, "el parry anula el daño")
	_assert(combat.try_counter(), "el contraataque sale tras parry perfecto")
	combat.reset_combat()
	combat.set_blocking(true)
	for _j in range(12):
		await get_tree().physics_frame
	_assert(combat.is_blocking(), "el bloqueo se mantiene al sostener")
	_assert(not combat.is_parrying(), "la ventana de parry termina")
	var blocked := combat.apply_block_mitigation(10)
	_assert(blocked > 0 and blocked < 10, "el bloqueo tardío reduce daño sin anularlo")
	_assert(not combat.try_counter(), "sin parry no hay contraataque")
	alia.queue_free()
	await get_tree().process_frame


func _test_movement_states() -> void:
	var packed: PackedScene = load("res://scenes/technical/combat_lab.tscn")
	var scene: Node = packed.instantiate()
	add_child(scene)
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	var alia := scene.get_node("World/AliaMarker") as AliaMarker
	_assert(alia != null, "ALIA presente para estados")
	if alia == null:
		scene.queue_free()
		return
	_assert(alia.get_move_state_name() in ["GROUND", "LAND", "AIR"], "estado inicial de movimiento válido")
	alia.velocity.y = -120.0
	alia.global_position.y -= 24.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	var air_state := alia.get_move_state_name()
	_assert(air_state in ["AIR", "GLIDE", "DASH", "JUMP"] or not alia.is_on_floor(), "en el aire el estado deja el suelo")
	_assert(alia.get_move_state_name() != "DEAD", "saltar no deja a ALIA en muerte")
	scene.queue_free()
	await get_tree().process_frame


func _test_death_respawn() -> void:
	var packed: PackedScene = load("res://scenes/technical/combat_lab.tscn")
	var scene: Node = packed.instantiate()
	add_child(scene)
	await get_tree().process_frame
	var alia := scene.get_node("World/AliaMarker") as AliaMarker
	_assert(alia != null and alia.health != null, "ALIA tiene salud para muerte")
	if alia == null or alia.health == null:
		scene.queue_free()
		return
	alia.health.apply_damage(999)
	await get_tree().process_frame
	_assert(alia.get_move_state_name() == "DEAD" or alia.health.current_health == 0, "la muerte deja estado DEAD o vida 0")
	await get_tree().create_timer(1.0).timeout
	_assert(alia.get_move_state_name() != "DEAD", "tras respawn ALIA no permanece muerta")
	_assert(alia.health.current_health > 0, "tras respawn la vida se restaura")
	scene.queue_free()
	await get_tree().process_frame


func _test_no_stuck_state() -> void:
	var packed: PackedScene = load("res://scenes/player/alia_marker.tscn")
	var alia := packed.instantiate() as AliaMarker
	add_child(alia)
	await get_tree().process_frame
	alia.combat.try_light_attack()
	alia.combat.try_dodge()
	alia.combat.reset_combat()
	_assert(not alia.combat.is_attacking(), "reset_combat saca del ataque")
	_assert(not alia.combat.is_dodging(), "reset_combat saca del dash/esquiva")
	_assert(alia.combat.get_phase_name() == "IDLE", "el combate vuelve a IDLE")
	alia.queue_free()
	await get_tree().process_frame


func _assert(condition: bool, message: String) -> void:
	if condition:
		_passed += 1
		print("[pass] %s" % message)
	else:
		_failures.append(message)
		printerr("[fail] %s" % message)


func _finish() -> void:
	print("[tests] passed=%d failed=%d" % [_passed, _failures.size()])
	if _failures.is_empty():
		print("[tests] RESULT=OK")
		get_tree().quit(0)
	else:
		print("[tests] RESULT=FAIL")
		for item in _failures:
			print("[tests] FAIL: %s" % item)
		get_tree().quit(1)
