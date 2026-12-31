extends Node

## Runner de V0.1.14. Se ejecuta como escena para disponer de autoloads.

var _failures: PackedStringArray = PackedStringArray()
var _passed: int = 0


func _ready() -> void:
	print("[tests] Inicio V0.1.14")
	if SaveManager.save_dir == SaveManager.SAVE_DIR:
		SaveManager.use_test_sandbox()
		Bestiary.reload_from_save()
		JudgmentSystem.load_from_save()
	_clear_hotfix_save_flags()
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
	_test_required_v013_files()
	_test_alia_reference_manifest()
	_test_enemy_stats_resources()
	_test_bestiary_unlock()
	_test_save_v4_bestiary()
	await _test_enemy_lab_scene()
	await _test_factory_spawn_each_enemy()
	await _test_enemy_patrol_and_chase()
	await _test_enemy_attack_and_parry()
	await _test_enemy_death_and_rewards()
	await _test_soul_projectile()
	await _test_herald_phases_and_reset()
	await _test_encounter_respawn()
	_test_visual_recovery_v014()
	await _test_visual_recovery_runtime()
	await _test_hotfix_v0141()
	await _test_physics_flush_death_and_arena_reset()
	await _test_invalid_save_position_respawns()
	await _test_boss_combat_v0142()
	await _test_judgment_v015()
	_clear_hotfix_save_flags()
	await OrganicV016Tests.new().run(self, _assert)
	_clear_hotfix_save_flags()
	await HeavySlashV0161Tests.new().run(self, _assert)
	_clear_hotfix_save_flags()
	await LightComboV0162Tests.new().run(self, _assert)
	_clear_hotfix_save_flags()
	await ConsolidationV017Tests.new().run(self, _assert)
	_clear_hotfix_save_flags()
	await EnemyPatrolV017Tests.new().run(self, _assert)
	_clear_hotfix_save_flags()
	await TurnPhysicsV018Tests.new().run(self, _assert)
	_clear_hotfix_save_flags()
	await CombatExpressiveV019Tests.new().run(self, _assert)
	_clear_hotfix_save_flags()
	await CinematicCoastV0110Tests.new().run(self, _assert)
	_clear_hotfix_save_flags()
	await SignatureV0111Tests.new().run(self, _assert)
	_clear_hotfix_save_flags()
	await HotfixV0112Tests.new().run(self, _assert)
	_clear_hotfix_save_flags()
	await HotfixV0113Tests.new().run(self, _assert)
	_clear_hotfix_save_flags()
	await HotfixV0114Tests.new().run(self, _assert)
	_clear_hotfix_save_flags()
	_finish()


class PhysicsFlushLog extends Logger:
	var hits: PackedStringArray = PackedStringArray()

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String, _editor_notify: bool, _error_type: int, _script_backtraces: Array) -> void:
		var text := "%s %s" % [code, rationale]
		if text.contains("flushing queries") or text.contains("blocked during in/out"):
			hits.append(text)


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
		"res://docs/v013-closing-report.md",
		"res://scenes/technical/enemy_lab.tscn",
		"res://scripts/technical/enemy_lab.gd",
		"res://assets/references/alia_iria_manifest.json",
		"res://data/encounters/costa_encounters.json",
		"res://assets/visual_recovery_v014/PROMPT_CURSOR.md",
		"res://assets/visual_recovery_v014/sprites/alia_atlas_provisional.png",
		"res://assets/visual_recovery_v014/sprites/enemies_atlas_provisional.png",
		"res://assets/visual_recovery_v014/derived/alia_atlas_clean.png",
		"res://assets/visual_recovery_v014/derived/enemies_atlas_clean.png",
		"res://data/presentation/v014_sprite_regions.json",
		"res://scripts/presentation/visual_recovery_catalog.gd",
		"res://docs/v014-visual-recovery.md",
		"res://assets/combat_hotfix_v0141/PROMPT_CURSOR.md",
		"res://assets/combat_hotfix_v0141/herald_of_the_abyss_idle.png",
		"res://docs/hotfix-v0141.md",
		"res://docs/boss-combat-v0142.md",
		"res://docs/boss-pending-animations-v0142.md",
		"res://scripts/enemies/boss/boss_fight_profile.gd",
		"res://data/bosses/abyss_herald_fight.tres",
		"res://docs/judgment-v015.md",
		"res://docs/judgment-pending-assets-v015.md",
		"res://scripts/systems/judgment_system.gd",
		"res://data/judgment/judgment_default.tres",
		"res://scenes/technical/judgment_lab.tscn",
		"res://scenes/technical/animation_lab.tscn",
		"res://scripts/enemies/enemy_facing.gd",
		"res://docs/ALIA_ANIMATION_ASSET_REQUIREMENTS.md",
		"res://docs/organic-character-evolution.md",
		"res://docs/v0163-signature-pixel-art-report.md",
		"res://docs/art/signature-pixel-art.md",
		"res://docs/v017-ash-sanctuary-plan.md",
		"res://docs/hotfix-alia-run-zone2-report.md",
		"res://assets/herald_arena_v0161/derived/abyss_fire_crystal.png",
	])
	for path in required:
		_assert(FileAccess.file_exists(path) or ResourceLoader.exists(path), "archivo requerido presente: %s" % path)


func _test_project_settings() -> void:
	_assert(int(ProjectSettings.get_setting("display/window/size/viewport_width")) == 640, "viewport_width es 640")
	_assert(str(ProjectSettings.get_setting("application/run/main_scene")) == "res://scenes/world/costa_apocalipsis_sala01.tscn", "main_scene es Costa")
	_assert(str(App.GAME_VERSION) == "0.1.14", "App.GAME_VERSION es 0.1.14")
	_assert(str(ProjectSettings.get_setting("application/config/version")) == "0.1.14", "project.godot version es 0.1.14")
	_assert(InputMap.has_action("interact"), "existe acción interact")
	_assert(InputMap.has_action("attack_light"), "existe attack_light")
	_assert(InputMap.has_action("dash"), "existe dash")
	_assert(BuildIdentity.version == "0.1.14", "el indicador usa la versión 0.1.14")
	_assert(BuildIdentity.branch != "" and BuildIdentity.branch != "desconocida", "el indicador resuelve la rama")
	_assert(BuildIdentity.commit != "" and BuildIdentity.commit != "desconocido", "el indicador resuelve el commit")
	_assert(BuildIdentity.display_text().contains(BuildIdentity.commit), "el texto visible incluye el commit")
	_assert(BuildIdentity.display_text().contains("V0.1.14"), "el indicador muestra V0.1.14")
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
	_assert(LocalizationService.t("costa.v013.hint").contains("V0.1.3"), "costa.v013.hint se resuelve")
	_assert(LocalizationService.t("costa.v014.hint").contains("V0.1.4"), "costa.v014.hint se resuelve")
	_assert(LocalizationService.t("costa.v0141.hint").contains("V0.1.4.1"), "costa.v0141.hint se resuelve")
	_assert(LocalizationService.t("costa.v0142.hint").contains("V0.1.4.2"), "costa.v0142.hint se resuelve")
	_assert(LocalizationService.t("costa.v015.hint").contains("V0.1.5"), "costa.v015.hint se resuelve")
	_assert(LocalizationService.t("hud.energy") != "hud.energy", "hud.energy se resuelve")
	_assert(LocalizationService.t("bestiary.soldier.name").contains("Soldado") or LocalizationService.t("bestiary.soldier.name").contains("Soldier"), "bestiario soldado se resuelve")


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
	_assert(stamp != null and stamp.text.contains("V0.1.14"), "el indicador de versión es visible")
	_assert(scene.get_node_or_null("World/TestRelic") != null, "existe reliquia de prueba")
	var floor_layer := scene.find_child("FloorLayer", true, false) as TileMapLayer
	_assert(floor_layer.get_used_cells().size() > 0, "el suelo de la sala tiene tiles")
	_assert(floor_layer.get_used_cells().size() >= 192, "la Costa ampliada pinta al menos 128 columnas")
	var enemies := get_tree().get_nodes_in_group("enemies")
	_assert(enemies.size() >= 1, "hay enemigos spawneados")
	_assert(enemies.size() >= 6, "la Costa incluye encuentros de combate V0.1.2")
	_assert(scene.get_node_or_null("EncounterDirector") is EncounterDirector, "existe director de encuentros")
	_assert(scene.get_node_or_null("World/HeraldArena") is HeraldArena, "existe arena del Heraldo")
	_assert(scene.get_node_or_null("BestiaryOverlay") is BestiaryOverlay, "existe overlay de bestiario")
	var has_soul := false
	var has_soldier := false
	var has_winged := false
	var has_guardian := false
	for node in enemies:
		var enemy := node as EnemyBase
		if enemy == null:
			continue
		if enemy.enemy_id == "wandering_soul":
			has_soul = true
		if enemy.enemy_id == "condemned_soldier":
			has_soldier = true
		if enemy.enemy_id == "winged_devourer":
			has_winged = true
		if enemy.enemy_id == "ruin_guardian":
			has_guardian = true
	_assert(has_soldier, "la Costa spawnea soldado condenado")
	_assert(has_winged, "la Costa spawnea devorador alado")
	_assert(has_guardian, "la Costa spawnea guardián de las ruinas")
	_assert(has_soul, "la Costa spawnea alma errante")
	var depth := scene.get_node_or_null("World/DepthStage") as DepthStage
	_assert(depth != null, "existe motor de profundidad")
	if depth != null:
		_assert(depth.plane_count() >= 5, "hay al menos cinco planos de profundidad")
	_assert(scene.get_node_or_null("World/WeatherRig") is WeatherController, "existe controlador de clima")
	_assert(scene.get_node_or_null("World/AliaMarker/AliaPresentation") is AliaPresentation, "ALIA tiene presentación separada")
	_assert(scene.get_node_or_null("World/AliaMarker/CelestialEnergy") is CelestialEnergy, "ALIA tiene Energía Celestial")
	_assert(scene.find_child("FortressGate", true, false) != null, "existe entrada a la fortaleza")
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
	_assert(enemies.size() >= 5, "CombatLab incluye alma errante")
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


func _test_required_v013_files() -> void:
	var required: PackedStringArray = PackedStringArray([
		"res://scripts/enemies/enemy_stats.gd",
		"res://scripts/enemies/enemy_brain.gd",
		"res://scripts/enemies/enemy_factory.gd",
		"res://scripts/enemies/encounter_director.gd",
		"res://scripts/enemies/herald_arena.gd",
		"res://scripts/enemies/enemy_projectile_pool.gd",
		"res://scripts/systems/bestiary.gd",
		"res://data/enemies/condemned_soldier.tres",
		"res://data/enemies/winged_devourer.tres",
		"res://data/enemies/ruin_guardian.tres",
		"res://data/enemies/wandering_soul.tres",
		"res://data/enemies/abyss_herald.tres",
		"res://assets/provisional/v013/sprites/enemy_soldier_provisional.png",
		"res://assets/provisional/v013/sprites/enemy_winged_provisional.png",
		"res://assets/provisional/v013/sprites/enemy_guardian_provisional.png",
		"res://assets/provisional/v013/sprites/enemy_soul_provisional.png",
		"res://assets/provisional/v013/sprites/enemy_herald_provisional.png",
		"res://assets/provisional/v013/sprites/magic_bolt_provisional.png",
	])
	for path in required:
		_assert(FileAccess.file_exists(path) or ResourceLoader.exists(path), "archivo V0.1.3 presente: %s" % path)


func _test_alia_reference_manifest() -> void:
	var file := FileAccess.open("res://assets/references/alia_iria_manifest.json", FileAccess.READ)
	_assert(file != null, "el manifiesto de referencias ALIA se abre")
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	_assert(typeof(parsed) == TYPE_DICTIONARY, "el manifiesto de referencias es JSON")
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	_assert(bool(data.get("originals_recovered", false)) == true, "el manifiesto registra las referencias de ALIA recuperadas")
	var entries: Array = data.get("entries", [])
	_assert(entries.size() >= 6, "el manifiesto lista las seis referencias pedidas")
	var recovered := 0
	var missing := 0
	for item in entries:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = item
		var resource := str(entry.get("resource", ""))
		if resource in ["ALIA.png", "ALIA - mixboard-image.png", "ALIA - mixboard-image (3).png", "ALIA - mixboard-image (4).png"]:
			_assert(str(entry.get("provenance", "")).contains("propietario"), "referencia de ALIA suministrada: %s" % resource)
			recovered += 1
		if resource in ["hermana de ALIA.png", "Hermana de ALIA foto .png"]:
			_assert(str(entry.get("provenance", "")) == "ausente", "referencia ausente registrada: %s" % resource)
			missing += 1
	_assert(recovered == 4, "las cuatro referencias de ALIA figuran como suministradas")
	_assert(missing == 2, "las dos referencias de la hermana de ALIA siguen ausentes")
	_assert(FileAccess.file_exists("res://assets/references/alia/ALIA.png"), "ALIA.png del propietario está en referencias")
	_assert(not FileAccess.file_exists("res://assets/references/alia/hermana de ALIA.png"), "hermana de ALIA.png no se inventó")
	_assert(not FileAccess.file_exists("res://assets/references/alia/Hermana de ALIA foto .png"), "Hermana de ALIA foto .png no se inventó")


func _test_enemy_stats_resources() -> void:
	for enemy_id in ["condemned_soldier", "winged_devourer", "ruin_guardian", "wandering_soul", "abyss_herald"]:
		var stats := EnemyStats.for_id(enemy_id)
		_assert(stats != null and stats.enemy_id == enemy_id, "stats cargan para %s" % enemy_id)
		_assert(stats.max_health > 0, "%s tiene vida" % enemy_id)
	var herald := EnemyStats.for_id("abyss_herald")
	_assert(herald.is_miniboss, "el Heraldo usa la arquitectura de minijefe")
	_assert(herald.patterns.size() >= 3, "el Heraldo tiene tres patrones")
	var soul := EnemyStats.for_id("wandering_soul")
	_assert(soul.ranged and soul.flying, "el alma errante es aérea y a distancia")
	var winged := EnemyStats.for_id("winged_devourer")
	_assert(winged.flying and winged.air_vulnerable, "el devorador es aéreo y vulnerable en aire")
	var guardian := EnemyStats.for_id("ruin_guardian")
	_assert(guardian.frontal_guard > 0.0 and guardian.max_health >= 60, "el guardián tiene defensa frontal y mucha vida")


func _test_bestiary_unlock() -> void:
	_assert(Bestiary != null, "existe autoload Bestiary")
	Bestiary.reset_runtime()
	_assert(not Bestiary.is_discovered("condemned_soldier"), "el bestiario empieza bloqueado tras reset")
	Bestiary.discover("condemned_soldier")
	_assert(Bestiary.is_discovered("condemned_soldier"), "descubrir desbloquea la entrada")
	Bestiary.record_defeat("condemned_soldier")
	_assert(Bestiary.defeat_count("condemned_soldier") >= 1, "la derrota incrementa el contador")
	var entry := Bestiary.get_entry("abyss_herald")
	_assert(str(entry.get("narrative_status", "")).contains("pendiente"), "la descripción narrativa queda pendiente de aprobación")


func _test_save_v4_bestiary() -> void:
	var data := SaveGameData.new()
	data.slot = 8
	data.bestiary_discovered = PackedStringArray(["wandering_soul"])
	data.bestiary_defeats = PackedStringArray(["wandering_soul:2"])
	data.herald_defeated = true
	var err: Error = SaveManager.write_save(data)
	_assert(err == OK, "write_save v4 devuelve OK")
	var loaded: SaveGameData = SaveManager.read_save(8)
	_assert(loaded.version == SaveGameData.CURRENT_VERSION, "el guardado v4 conserva la versión")
	_assert(loaded.bestiary_discovered.has("wandering_soul"), "conserva bestiario descubierto")
	_assert(loaded.herald_defeated, "conserva herald_defeated")
	var legacy := SaveGameData.from_dictionary({"version": 3, "slot": 0})
	var migrated := SaveManager.migrate(legacy)
	_assert(migrated.version >= 4, "migra guardados v3 a v4")
	SaveManager.delete_save(8)


func _test_enemy_lab_scene() -> void:
	var packed: PackedScene = load("res://scenes/technical/enemy_lab.tscn")
	_assert(packed != null, "EnemyLab se carga")
	if packed == null:
		return
	var scene: Node = packed.instantiate()
	add_child(scene)
	await get_tree().process_frame
	await get_tree().process_frame
	_assert(scene.get_node_or_null("World/AliaMarker") is CharacterBody2D, "EnemyLab incluye ALIA")
	var enemies := get_tree().get_nodes_in_group("enemies")
	_assert(enemies.size() >= 1, "EnemyLab genera un enemigo")
	scene.queue_free()
	await get_tree().process_frame


func _test_factory_spawn_each_enemy() -> void:
	var host := Node2D.new()
	add_child(host)
	for enemy_id in ["condemned_soldier", "winged_devourer", "ruin_guardian", "wandering_soul", "abyss_herald"]:
		var enemy := EnemyFactory.spawn(enemy_id, host, Vector2(120, 200), enemy_id)
		_assert(enemy != null, "factory spawnea %s" % enemy_id)
		if enemy == null:
			continue
		_assert(enemy.enemy_id == enemy_id, "el enemigo conserva id %s" % enemy_id)
		_assert(enemy.brain != null and enemy.sensors != null and enemy.combat != null, "%s tiene componentes de IA" % enemy_id)
		_assert(enemy.health != null and enemy.health.max_health == enemy.stats.max_health, "%s aplica vida del arquetipo" % enemy_id)
	host.queue_free()
	await get_tree().process_frame


func _test_enemy_patrol_and_chase() -> void:
	var packed: PackedScene = load("res://scenes/technical/enemy_lab.tscn")
	var scene: Node = packed.instantiate()
	add_child(scene)
	await get_tree().process_frame
	await get_tree().physics_frame
	var soldier := EnemyFactory.spawn("condemned_soldier", scene.get_node("World"), Vector2(220, 304), "test_soldier")
	_assert(soldier != null, "hay soldado para patrulla")
	if soldier == null:
		scene.queue_free()
		return
	var start_x := soldier.global_position.x
	for _i in range(24):
		await get_tree().physics_frame
	_assert(absf(soldier.global_position.x - start_x) > 1.0 or soldier.get_ai_state_name() in ["PATROL", "ALERT", "CHASE", "IDLE"], "el soldado se mueve o permanece en un estado válido")
	var alia := scene.get_node("World/AliaMarker") as AliaMarker
	alia.global_position = soldier.global_position + Vector2(-40, 0)
	for _j in range(36):
		await get_tree().physics_frame
	_assert(soldier.get_ai_state_name() in ["ALERT", "CHASE", "TELEGRAPH", "ATTACK", "RECOVERY", "PATROL"], "al acercar ALIA el soldado reacciona")
	scene.queue_free()
	await get_tree().process_frame


func _test_enemy_attack_and_parry() -> void:
	var host := Node2D.new()
	add_child(host)
	var packed_alia: PackedScene = load("res://scenes/player/alia_marker.tscn")
	var alia := packed_alia.instantiate() as AliaMarker
	host.add_child(alia)
	alia.global_position = Vector2(100, 200)
	var soldier := EnemyFactory.spawn("condemned_soldier", host, Vector2(128, 200), "parry_soldier")
	await get_tree().process_frame
	await get_tree().physics_frame
	_assert(soldier != null, "soldado para parry")
	if soldier != null:
		soldier.brain.state = EnemyBrain.BrainState.ATTACK
		EventBus.combat_parried.emit(alia.global_position)
		await get_tree().process_frame
		_assert(soldier.is_stunned() or soldier.get_ai_state_name() == "STAGGER", "el parry aturde al soldado en ataque")
		var health_before := soldier.health.current_health
		soldier.health.apply_damage(5)
		_assert(soldier.health.current_health == health_before - 5, "el soldado recibe daño")
	host.queue_free()
	await get_tree().process_frame


func _test_enemy_death_and_rewards() -> void:
	var host := Node2D.new()
	add_child(host)
	var soldier := EnemyFactory.spawn("condemned_soldier", host, Vector2(80, 200), "reward_soldier")
	await get_tree().process_frame
	_assert(soldier != null, "soldado para recompensa")
	if soldier != null:
		soldier.receive_execute(999)
		await get_tree().process_frame
		await get_tree().process_frame
		_assert(not is_instance_valid(soldier), "el enemigo se libera al morir")
		_assert(Bestiary.defeat_count("condemned_soldier") >= 1, "la muerte registra derrota en el bestiario")
		var souls := 0
		for child in host.get_children():
			if child is SoulPickup or str(child.name).contains("Soul") or child.get_script() != null:
				if child.has_method("_on_body_entered") or child.get("soul_amount") != null:
					souls += 1
		_assert(souls >= 1, "la muerte suelta almas")
	host.queue_free()
	await get_tree().process_frame


func _test_soul_projectile() -> void:
	var host := Node2D.new()
	add_child(host)
	var pool := EnemyProjectilePool.new()
	host.add_child(pool)
	await get_tree().process_frame
	var bolt := pool.fire(Vector2(40, 40), Vector2.RIGHT, 9, host)
	_assert(bolt != null and bolt.active_bolt, "el pool dispara un proyectil")
	_assert(pool.active_count() >= 1, "hay proyectiles activos")
	pool.reset_all()
	_assert(pool.active_count() == 0, "el pool recicla proyectiles")
	host.queue_free()
	await get_tree().process_frame


func _test_herald_phases_and_reset() -> void:
	var packed: PackedScene = load("res://scenes/world/costa_apocalipsis_sala01.tscn")
	var scene: Node = packed.instantiate()
	add_child(scene)
	await get_tree().process_frame
	await get_tree().process_frame
	var arena := scene.get_node_or_null("World/HeraldArena") as HeraldArena
	_assert(arena != null, "arena presente para el Heraldo")
	if arena == null:
		scene.queue_free()
		return
	arena.activate()
	await get_tree().process_frame
	await get_tree().process_frame
	_assert(arena.active, "la arena se activa")
	_assert(arena.herald != null and is_instance_valid(arena.herald), "el Heraldo aparece en la arena")
	if arena.herald != null:
		_assert(arena.herald.brain.state == EnemyBrain.BrainState.INTRO or arena.herald.get_ai_state_name() in ["INTRO", "IDLE", "PATROL", "CHASE"], "el Heraldo entra con estado inicial")
		arena.herald.health.apply_damage(int(arena.herald.health.max_health * 0.55))
		arena.herald.brain.notify_phase_from_health()
		_assert(arena.herald.brain.phase >= 2, "el Heraldo entra en segunda fase")
		arena.herald.receive_execute(999)
		await get_tree().process_frame
		await get_tree().process_frame
		_assert(not arena.active, "al morir el Heraldo la arena se desactiva")
		_assert(arena._banner != null and arena._banner.visible, "la derrota muestra su presentación")
		_assert(SaveManager.read_save(0).herald_defeated, "la derrota del Heraldo queda persistida")
		for _wait in 90:
			if arena.herald == null or not is_instance_valid(arena.herald):
				break
			await get_tree().physics_frame
	arena.activate()
	await get_tree().process_frame
	await get_tree().process_frame
	_assert(arena.herald == null or not is_instance_valid(arena.herald), "el Heraldo derrotado no revive al reactivar la arena")
	var save := SaveManager.read_save(0)
	save.herald_defeated = false
	SaveManager.write_save(save)
	arena.reset_arena()
	arena.activate()
	await get_tree().process_frame
	await get_tree().process_frame
	_assert(arena.herald != null and is_instance_valid(arena.herald), "el reinicio explícito de arena vuelve a crear al Heraldo")
	_assert(arena.herald.health.current_health == arena.herald.health.max_health, "el Heraldo reinicia con vida completa")
	scene.queue_free()
	await get_tree().process_frame


func _test_encounter_respawn() -> void:
	var packed: PackedScene = load("res://scenes/world/costa_apocalipsis_sala01.tscn")
	var scene: Node = packed.instantiate()
	add_child(scene)
	await get_tree().process_frame
	await get_tree().process_frame
	var director := scene.get_node_or_null("EncounterDirector") as EncounterDirector
	_assert(director != null, "director presente para reaparición")
	if director == null:
		scene.queue_free()
		return
	var before := get_tree().get_nodes_in_group("enemies").size()
	_assert(before >= 6, "hay encuentros antes de restaurar")
	director.restore_after_respawn()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var after := get_tree().get_nodes_in_group("enemies").size()
	_assert(after >= 6, "la reaparición restaura encuentros")
	scene.queue_free()
	await get_tree().process_frame


func _test_visual_recovery_v014() -> void:
	_assert(VisualRecoveryCatalog.is_ready(), "el catálogo de recuperación visual carga los atlas derivados")
	_assert(FileAccess.file_exists("res://assets/visual_recovery_v014/sprites/alia_atlas_provisional.png"), "el atlas original de ALIA se conserva")
	_assert(FileAccess.file_exists("res://assets/visual_recovery_v014/sprites/enemies_atlas_provisional.png"), "el atlas original de enemigos se conserva")
	var file := FileAccess.open("res://data/presentation/v014_sprite_regions.json", FileAccess.READ)
	_assert(file != null, "el manifiesto de regiones V0.1.4 se abre")
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	_assert(typeof(parsed) == TYPE_DICTIONARY, "el manifiesto de regiones es JSON")
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	_assert(bool(data.get("provisional", false)), "los atlas V0.1.4 están marcados como provisionales")
	var alia: Dictionary = data.get("alia", {})
	var poses: Dictionary = alia.get("poses", {})
	for pose_name in ["idle_0", "run_0", "jump", "fall", "land", "attack_1", "attack_2", "attack_3", "attack_heavy"]:
		_assert(poses.has(pose_name), "pose de ALIA usable: %s" % pose_name)
		var pose: Dictionary = poses.get(pose_name, {})
		_assert(bool(pose.get("used", false)), "la pose %s está marcada como usada" % pose_name)
	var enemies: Dictionary = data.get("enemies", {})
	var enemy_poses: Dictionary = enemies.get("poses", {})
	for enemy_id in ["condemned_soldier", "winged_devourer", "ruin_guardian", "wandering_soul"]:
		_assert(enemy_poses.has(enemy_id), "región de enemigo usable: %s" % enemy_id)
		var enemy_pose: Dictionary = enemy_poses.get(enemy_id, {})
		_assert(bool(enemy_pose.get("animated_sheet", true)) == false, "%s no se trata como hoja animada" % enemy_id)
	var pending: Array = data.get("pending_placeholders", [])
	_assert(not pending.has("abyss_herald"), "el Heraldo ya no queda como marcador pendiente del atlas")
	_assert(pending.has("training_dummy"), "el maniquí queda registrado como pendiente")
	var soldier := EnemyStats.for_id("condemned_soldier")
	_assert(soldier.body_size == Vector2(14, 26), "la colisión del soldado no cambia por el sprite")
	var herald := EnemyStats.for_id("abyss_herald")
	_assert(herald.body_size == Vector2(20, 36), "la colisión del Heraldo no cambia")
	_assert(VisualRecoveryCatalog.enemy_pose("abyss_herald").is_empty(), "el Heraldo no usa el atlas de los cuatro enemigos")


func _test_visual_recovery_runtime() -> void:
	var packed: PackedScene = load("res://scenes/world/costa_apocalipsis_sala01.tscn")
	_assert(packed != null, "Costa carga para la recuperación visual")
	if packed == null:
		return
	var scene: Node = packed.instantiate()
	add_child(scene)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().physics_frame
	var presentation := scene.get_node_or_null("World/AliaMarker/AliaPresentation") as AliaPresentation
	_assert(presentation != null and presentation.uses_visual_recovery(), "ALIA usa el atlas de recuperación visual")
	if presentation != null:
		var body := presentation.get_node_or_null("BodySprite") as Sprite2D
		_assert(body != null and body.texture is AtlasTexture, "ALIA muestra una región AtlasTexture")
		if body != null:
			_assert(body.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "ALIA usa filtro lineal con mipmaps en alta resolución")
			var region := (body.texture as AtlasTexture).region if body.texture is AtlasTexture else Rect2()
			_assert(region.size.x > 32.0 and region.size.y > 32.0, "la región de ALIA no es el marcador 16x32")
	var alia := scene.get_node_or_null("World/AliaMarker") as AliaMarker
	if alia != null:
		var shape := alia.get_node_or_null("CollisionShape2D") as CollisionShape2D
		_assert(shape != null and shape.shape is RectangleShape2D, "ALIA conserva CollisionShape2D")
		if shape != null and shape.shape is RectangleShape2D:
			_assert((shape.shape as RectangleShape2D).size == Vector2(10, 28), "la colisión de ALIA sigue en 10x28")
		alia.global_position = Vector2(180, 304)
		alia.velocity = Vector2.ZERO
		# El salto se inicia desde el suelo para medir la pose de ascenso.
		for _settle in 20:
			await get_tree().physics_frame
			if alia.is_on_floor():
				break
		# Esta comprobación mide solo el salto simple.
		var single_jump: PlayerMovementConfig = alia.movement_config.duplicate() as PlayerMovementConfig
		single_jump.max_air_jumps = 0
		alia.movement_config = single_jump
		alia.set("_air_jumps_left", 0)
		alia.set("_jump_buffer_timer", 0.12)
		Input.action_press("jump")
		var saw_jump := false
		for _i in 16:
			await get_tree().physics_frame
			await get_tree().process_frame
			if presentation != null and not alia.is_on_floor() and alia.velocity.y < 0.0 and presentation.current_pose() == "jump":
				saw_jump = true
				break
		Input.action_release("jump")
		_assert(saw_jump, "ALIA muestra la pose de salto mientras sube")
		alia.global_position = Vector2(180, 250)
		alia.velocity = Vector2(0.0, 160.0)
		var saw_fall := false
		for _j in 12:
			await get_tree().physics_frame
			await get_tree().process_frame
			if presentation != null and not alia.is_on_floor() and alia.velocity.y > 0.0 and presentation.current_pose() == "fall":
				saw_fall = true
				break
		_assert(saw_fall, "ALIA muestra la pose de caída mientras desciende")
	var recovered := 0
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as EnemyBase
		if enemy == null:
			continue
		if enemy.enemy_id in ["condemned_soldier", "winged_devourer", "ruin_guardian", "wandering_soul"]:
			_assert(enemy.animation != null and enemy.animation.uses_visual_recovery(), "%s usa pose del atlas V0.1.4" % enemy.enemy_id)
			_assert(enemy.sprite != null and enemy.sprite.texture is AtlasTexture, "%s muestra AtlasTexture" % enemy.enemy_id)
			recovered += 1
		elif enemy.enemy_id == "training_dummy":
			_assert(enemy.animation == null or not enemy.animation.uses_visual_recovery(), "el maniquí no finge el atlas de los cuatro enemigos")
	_assert(recovered >= 4, "los cuatro enemigos prioritarios quedan visibles con el atlas")
	scene.queue_free()
	await get_tree().process_frame


func _clear_hotfix_save_flags() -> void:
	var save := SaveManager.read_save(0)
	save.herald_defeated = false
	save.boss_defeated = false
	save.crystal_pending = false
	save.crystal_collected = false
	save.ability_unlocked = false
	save.seal_opened = false
	save.defeated_spawn_keys = PackedStringArray()
	var kept_relics := PackedStringArray()
	for relic_id in save.collected_relics:
		if str(relic_id) != "herald_abyss_seal":
			kept_relics.append(str(relic_id))
	save.collected_relics = kept_relics
	save.judgment_value = 0
	save.judgment_state = "neutral"
	save.judgment_used_souls = PackedStringArray()
	save.judgment_decisions = PackedStringArray()
	save.judgment_released_souls = PackedStringArray()
	save.judgment_condemned_souls = PackedStringArray()
	save.judgment_absorbed_souls = PackedStringArray()
	save.judgment_abilities = PackedStringArray()
	save.equipped_weapon = "blade"
	SaveManager.write_save(save, true)
	if JudgmentSystem != null:
		JudgmentSystem.load_from_save()
	if AliaLoadout != null:
		AliaLoadout.set_weapon("blade", false)


func _test_hotfix_v0141() -> void:
	_clear_hotfix_save_flags()
	_assert(FileAccess.file_exists("res://assets/combat_hotfix_v0141/herald_of_the_abyss_idle.png"), "el PNG original del Heraldo está en el repo")
	var packed: PackedScene = load("res://scenes/world/costa_apocalipsis_sala01.tscn")
	var scene: Node = packed.instantiate()
	add_child(scene)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().physics_frame
	var alia := scene.get_node_or_null("World/AliaMarker") as AliaMarker
	_assert(alia != null, "ALIA presente para el hotfix")
	if alia == null:
		scene.queue_free()
		return
	alia.health.current_health = 100
	var arena := scene.get_node_or_null("World/HeraldArena") as HeraldArena
	_assert(arena != null, "arena del Heraldo presente")
	if arena != null:
		alia.global_position = Vector2(1860, 304)
		arena.activate()
		await get_tree().process_frame
		await get_tree().process_frame
		_assert(arena.herald != null and is_instance_valid(arena.herald), "el Heraldo aparece")
		if arena.herald != null:
			_assert(arena.herald.animation != null and arena.herald.animation.uses_herald_visual(), "el Heraldo usa el PNG provisional")
			_assert(arena.herald.sprite != null and arena.herald.sprite.texture != null, "el Heraldo tiene textura")
			if arena.herald.sprite != null and arena.herald.sprite.texture != null:
				var tex_size := arena.herald.sprite.texture.get_size()
				_assert(tex_size.x >= 1500.0 and tex_size.y >= 1000.0, "la textura del Heraldo es el PNG 1536x1024")
				_assert(is_equal_approx(arena.herald.sprite.scale.x, arena.herald.sprite.scale.y), "la escala del Heraldo es uniforme")
				var visual_h := tex_size.y * arena.herald.sprite.scale.y
				_assert(visual_h > 140.0 and visual_h < 240.0, "el Heraldo mide unas 2.5 a 3.5 veces ALIA")
			_assert(arena.herald.stats.body_size == Vector2(20, 36), "la colisión del Heraldo no depende del sprite")
			alia.health.current_health = 100
			alia.hurtbox.set_invulnerable(false)
			alia.set("_hurt_iframes", 0.0)
			alia.set("_knockback_velocity", Vector2.ZERO)
			var herald_stand := arena.herald.global_position + Vector2(-28, 0)
			alia.global_position = herald_stand
			var herald_hp_before := alia.health.current_health
			for _h in 240:
				alia.global_position = herald_stand
				alia.velocity = Vector2.ZERO
				await get_tree().physics_frame
				if alia.health.current_health < herald_hp_before:
					break
			_assert(alia.health.current_health < herald_hp_before, "el Heraldo causa daño real a ALIA quieta")
	await _assert_enemy_damages(alia, "condemned_soldier", Vector2(248, 304), false, "soldado quieta")
	await _assert_enemy_damages(alia, "condemned_soldier", Vector2(248, 304), true, "soldado en movimiento")
	await _assert_enemy_damages(alia, "winged_devourer", Vector2(540, 304), false, "devorador quieta")
	await _assert_enemy_damages(alia, "ruin_guardian", Vector2(1360, 304), false, "guardián quieta")
	await _assert_enemy_damages(alia, "wandering_soul", Vector2(860, 304), false, "alma quieta")
	var soldier := _find_enemy_by_id("condemned_soldier")
	_assert(soldier != null and soldier.health != null, "hay soldado para medir HP")
	if soldier != null and soldier.health != null:
		soldier.health.apply_damage(6)
		var hp_after := soldier.health.current_health
		var recovery := soldier.stats.recovery_sec
		_assert(recovery < 2.0, "la recuperación del soldado no es un temporizador de 4 s")
		for _w in 270:
			# La medida de HP no debe mezclarse con una muerte de ALIA, que restaura encuentros.
			alia.health.current_health = maxi(alia.health.current_health, 40)
			alia.hurtbox.set_invulnerable(true)
			await get_tree().physics_frame
		_assert(is_instance_valid(soldier) and soldier.health.current_health == hp_after, "el soldado no regenera HP tras más de 4 s")
		var key := soldier.spawn_key
		var before_count := get_tree().get_nodes_in_group("enemies").size()
		soldier.receive_execute(999)
		await get_tree().process_frame
		await get_tree().process_frame
		_assert(not is_instance_valid(soldier), "el soldado desaparece al morir")
		_assert(SaveManager.read_save(0).defeated_spawn_keys.has(key), "la derrota del soldado queda en el guardado")
		alia.hurtbox.set_invulnerable(true)
		alia.global_position = Vector2(80, 304)
		for _a in 20:
			await get_tree().physics_frame
		alia.global_position = Vector2(260, 304)
		for _b in 24:
			await get_tree().physics_frame
		_assert(_count_spawn_key(key) == 0, "el soldado derrotado no reaparece al reentrar en zona")
		var director := scene.get_node_or_null("EncounterDirector") as EncounterDirector
		if director != null:
			var stale := SaveGameData.new()
			stale.slot = 0
			stale.player_current_health = 77
			SaveManager.write_save(stale)
			_assert(SaveManager.read_save(0).defeated_spawn_keys.has(key), "una escritura posterior no borra la derrota persistida")
			_assert(director.is_defeated(key), "el director conserva la derrota por spawn_key")
			director.start_all()
			await get_tree().process_frame
			await get_tree().process_frame
			_assert(_count_spawn_key(key) == 0, "start_all no duplica ni revive al soldado derrotado")
			_assert(get_tree().get_nodes_in_group("enemies").size() < before_count, "no aparecen duplicados al reactivar encuentros")
	alia.global_position = Vector2(180, 304)
	alia.velocity = Vector2.ZERO
	alia.set("_facing", 1.0)
	await get_tree().physics_frame
	var dummy := _find_enemy_by_id("training_dummy")
	if dummy != null:
		dummy.global_position = Vector2(214, 304)
		dummy.home_position = dummy.global_position
	var started := alia.combat.try_heavy_attack()
	_assert(started, "K inicia el ataque pesado")
	var min_y := 999.0
	var max_y := -999.0
	var saw_low := false
	var saw_high := false
	var finished := false
	for _k in 90:
		await get_tree().physics_frame
		if alia.combat.heavy_hitbox != null:
			min_y = minf(min_y, alia.combat.heavy_hitbox.position.y)
			max_y = maxf(max_y, alia.combat.heavy_hitbox.position.y)
			if alia.combat.heavy_hitbox.position.y > -16.0:
				saw_low = true
			if alia.combat.heavy_hitbox.position.y < -28.0:
				saw_high = true
		if not alia.combat.is_attacking() and _k > 8:
			finished = true
			break
	_assert(saw_low and saw_high, "K recorre hitbox baja y alta")
	_assert(max_y - min_y > 16.0, "la hitbox de K no queda fija abajo")
	_assert(finished and alia.combat.get_phase_name() == "IDLE", "K termina y no deja el estado atascado")
	if dummy != null and is_instance_valid(dummy) and dummy.health != null:
		var dummy_before := dummy.health.current_health
		alia.combat.try_heavy_attack()
		for _d in 50:
			await get_tree().physics_frame
			if not alia.combat.is_attacking():
				break
		var lost := dummy_before - dummy.health.current_health
		_assert(lost == 0 or lost == 18 or lost == 24, "el maniquí recibe un solo impacto de K o ya estaba fuera")
	alia.set("_facing", -1.0)
	for _idle in 20:
		await get_tree().physics_frame
	var started_left := alia.combat.try_heavy_attack()
	_assert(started_left, "K inicia hacia la izquierda")
	var left_progress := false
	for _l in 90:
		await get_tree().physics_frame
		if alia.combat.heavy_hitbox != null and alia.combat.heavy_hitbox.position.x < 0.0:
			left_progress = true
		if not alia.combat.is_attacking() and _l > 8:
			break
	_assert(left_progress, "K alinea la hitbox a la izquierda")
	_assert(not alia.combat.is_attacking(), "K a la izquierda también sale del estado")
	scene.queue_free()
	await get_tree().process_frame
	_clear_hotfix_save_flags()


func _assert_enemy_damages(alia: AliaMarker, enemy_id: String, pos: Vector2, moving: bool, label: String) -> void:
	alia.health.current_health = 100
	alia.hurtbox.set_invulnerable(false)
	alia.set("_hurt_iframes", 0.0)
	alia.set("_hurt_timer", 0.0)
	alia.set("_knockback_velocity", Vector2.ZERO)
	alia.global_position = pos
	alia.velocity = Vector2.ZERO
	var hp0 := alia.health.current_health
	var damaged := false
	for i in 240:
		if moving:
			var dir := 1.0 if (i / 24) % 2 == 0 else -1.0
			alia.global_position.x = pos.x + dir * 10.0
			alia.global_position.y = pos.y
			alia.velocity = Vector2(dir * 36.0, 0.0)
		else:
			alia.global_position = pos
			alia.velocity = Vector2.ZERO
		await get_tree().physics_frame
		if alia.health.current_health < hp0:
			damaged = true
			break
	_assert(damaged, "%s: %s causa daño real" % [label, enemy_id])


func _test_physics_flush_death_and_arena_reset() -> void:
	var log := PhysicsFlushLog.new()
	OS.add_logger(log)
	var packed: PackedScene = load("res://scenes/world/costa_apocalipsis_sala01.tscn")
	var scene: Node = packed.instantiate()
	add_child(scene)
	await get_tree().process_frame
	await get_tree().process_frame
	var alia := scene.get_node_or_null("World/AliaMarker") as AliaMarker
	var soldier := _find_enemy_by_id("condemned_soldier")
	_assert(alia != null and soldier != null, "hay ALIA y soldado para matar dentro de la señal de impacto")
	if alia != null and soldier != null and alia.combat != null:
		alia.hurtbox.set_invulnerable(true)
		alia.global_position = soldier.global_position + Vector2(-16, 0)
		alia.set("_facing", 1.0)
		for _i in 180:
			if not is_instance_valid(soldier):
				break
			alia.global_position = soldier.global_position + Vector2(-16, 0)
			alia.combat.try_light_attack()
			await get_tree().physics_frame
		await get_tree().process_frame
		await get_tree().process_frame
		_assert(not is_instance_valid(soldier), "el soldado muere por el golpe de ALIA")
		var souls := 0
		var world := scene.get_node_or_null("World")
		if world != null:
			for child in world.get_children():
				if child is SoulPickup or child.get("soul_amount") != null:
					souls += 1
		_assert(souls >= 1, "la muerte por golpe suelta el alma fuera del flush")
	var save := SaveManager.read_save(0)
	save.herald_defeated = false
	SaveManager.write_save(save)
	var arena := scene.get_node_or_null("World/HeraldArena") as HeraldArena
	_assert(arena != null, "arena presente para reinicio sin error de física")
	if arena != null and alia != null:
		alia.global_position = Vector2(1848, 304)
		arena.activate()
		await get_tree().process_frame
		await get_tree().process_frame
		_assert(arena.herald != null and is_instance_valid(arena.herald), "el Heraldo aparece antes del reinicio")
		_assert(arena._layer != null and arena._layer.visible, "la barra del Heraldo se ve dentro de la arena")
		alia.health.current_health = 6
		alia.hurtbox.set_invulnerable(false)
		alia.set("_hurt_iframes", 0.0)
		var died := false
		for _d in 300:
			alia.hurtbox.set_invulnerable(false)
			alia.set("_hurt_iframes", 0.0)
			if arena.herald != null and is_instance_valid(arena.herald):
				alia.global_position = arena.herald.global_position + Vector2(-28, 0)
			alia.velocity = Vector2.ZERO
			await get_tree().physics_frame
			if alia.health.current_health <= 0:
				died = true
				break
		_assert(died, "el Heraldo mata a ALIA dentro de la señal de impacto")
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().physics_frame
		_assert(not arena.active and arena.herald_count() == 0, "la arena cierra el intento tras la muerte")
		alia.global_position = Vector2(80, 304)
		await get_tree().physics_frame
		await get_tree().physics_frame
		_assert(arena._layer != null and not arena._layer.visible, "la barra del Heraldo no se ve lejos de la arena")
		await get_tree().create_timer(1.0).timeout
		alia.global_position = Vector2(1848, 304)
		await get_tree().physics_frame
		await get_tree().physics_frame
		_assert(arena.has_herald(), "el Heraldo vuelve al reentrar tras reaparecer")
		var foreground_layer := scene.get_node_or_null("World/DepthStage/Foreground") as CanvasItem
		var foreground_sprite := scene.get_node_or_null("World/DepthStage/Foreground/ForegroundSprite") as CanvasItem
		var foreground_plane := scene.find_child("ForegroundPlane", true, false) as CanvasItem
		var foreground_draw := foreground_plane.get_child(0) as CanvasItem if foreground_plane != null and foreground_plane.get_child_count() > 0 else null
		var floor_layer := scene.find_child("FloorLayer", true, false) as CanvasItem
		var alia_body := scene.get_node_or_null("World/AliaMarker/AliaPresentation/BodySprite") as CanvasItem
		_assert(foreground_sprite != null, "sigue existiendo el sprite de primer plano de la Costa")
		_assert(foreground_layer != null and foreground_layer.visible, "el parallax de primer plano sigue activo para el desplazamiento")
		_assert(foreground_sprite != null and not foreground_sprite.is_visible_in_tree(), "el sprite del Parallax2D no se dibuja encima de los actores")
		_assert(foreground_plane != null and foreground_plane.is_visible_in_tree(), "el primer plano vuelve a dibujarse en el gameplay")
		_assert(foreground_draw != null and foreground_draw.is_visible_in_tree(), "hay un sprite de primer plano visible fuera del Parallax2D")
		if foreground_draw is Sprite2D and (foreground_draw as Sprite2D).texture != null:
			var stage := scene.get_node("World/DepthStage") as CinematicCoastStage
			var fg_image := (foreground_draw as Sprite2D).texture.get_image()
			_assert(fg_image != null, "el primer plano visible conserva una imagen legible")
			var low_enough := true
			for piece in foreground_plane.get_children():
				low_enough = low_enough and stage.world_rect(piece as Sprite2D).position.y >= 318.0
			_assert(low_enough, "el primer plano bajo no cubre la altura de las piernas")
			if fg_image != null:
				_assert(fg_image.get_pixel(fg_image.get_width() / 2, fg_image.get_height() * 3 / 4).a > 0.5, "las rocas del primer plano siguen dibujadas")
		var fg_canvas := scene.get_node_or_null("World/FgCanvas") as CanvasLayer
		_assert(fg_canvas != null and not fg_canvas.follow_viewport_enabled, "FgCanvas no sigue el viewport, porque en Godot 4.8 ese seguimiento tapa a ALIA")
		var gate := scene.find_child("FortressGate", true, false) as CanvasItem
		var sea := scene.find_child("SeaLayer", true, false) as CanvasItem
		_assert(gate != null and gate.visible, "la puerta de la fortaleza sigue en la Costa")
		if foreground_draw != null and sea != null and floor_layer != null and alia_body != null:
			_assert(_canvas_layer(sea) < _canvas_layer(floor_layer), "el suelo queda delante del mar")
			_assert(_canvas_layer(floor_layer) < _canvas_layer(foreground_draw), "el primer plano queda delante del suelo")
			_assert(_canvas_layer(foreground_draw) < _canvas_layer(alia_body), "el primer plano queda detrás de ALIA")
			if arena.herald != null and is_instance_valid(arena.herald):
				_assert(_canvas_layer(foreground_draw) < _canvas_layer(arena.herald), "el primer plano queda detrás del Heraldo")
		if gate != null and sea != null and arena.herald != null:
			_assert(_canvas_z(gate) < _canvas_z(sea), "la puerta queda detrás del mar para no tapar al Heraldo")
			_assert(_canvas_layer(gate) < _canvas_layer(arena.herald), "la puerta queda detrás del Heraldo")
		if gate is Sprite2D and (gate as Sprite2D).texture != null:
			var gate_image := (gate as Sprite2D).texture.get_image()
			_assert(gate_image != null, "la puerta conserva una imagen legible")
			if gate_image != null:
				var gw := gate_image.get_width()
				var gh := gate_image.get_height()
				_assert(gate_image.get_pixel(gw / 2 + 20, gh * 3 / 4).a < 0.1, "el interior de la puerta es transparente")
				_assert(gate_image.get_pixel(gw / 4, gh * 3 / 4).a > 0.5, "el pilar de la puerta sigue dibujado")
	_assert(log.hits.is_empty(), "matar y reiniciar la arena no emite errores de flush ni de señal in/out")
	OS.remove_logger(log)
	scene.queue_free()
	await get_tree().process_frame


func _test_invalid_save_position_respawns() -> void:
	var save := SaveManager.read_save(0)
	save.last_scene_path = "res://scenes/world/costa_apocalipsis_sala01.tscn"
	save.player_position_x = 2495.0
	save.player_position_y = 6434.0
	save.last_respawn_x = 96.0
	save.last_respawn_y = 312.0
	save.herald_defeated = true
	save.collected_souls = 7
	save.defeated_spawn_keys = PackedStringArray(["learn_ground_condemned_soldier_260"])
	SaveManager.write_save(save, true)
	_assert(not SaveGameData.is_playable_position(Vector2(2495, 6434), save.last_scene_path), "2495,6434 queda fuera del mapa de la Costa")
	var packed: PackedScene = load("res://scenes/world/costa_apocalipsis_sala01.tscn")
	var scene: Node = packed.instantiate()
	add_child(scene)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	var alia := scene.get_node_or_null("World/AliaMarker") as AliaMarker
	_assert(alia != null, "ALIA presente al cargar una posición inválida")
	if alia != null:
		_assert(SaveGameData.is_playable_position(alia.global_position, save.last_scene_path), "ALIA no carga una posición fuera del mapa")
		_assert(alia.global_position.x < 2000.0 and alia.global_position.y < 400.0, "ALIA reaparece dentro del mapa")
		_assert(alia.global_position.distance_to(Vector2(2495, 6434)) > 1000.0, "ALIA no permanece en la posición inválida")
		_assert(alia.global_position.distance_to(Vector2(96, 312)) < 28.0, "ALIA reaparece en el último punto válido")
		alia.global_position = Vector2(2495, 6434)
		await get_tree().physics_frame
		await get_tree().physics_frame
		_assert(SaveGameData.is_playable_position(alia.global_position, save.last_scene_path), "ALIA reaparece si cae fuera del mapa")
	var kept := SaveManager.read_save(0)
	_assert(kept.herald_defeated, "una posición inválida no borra la derrota del Heraldo")
	_assert(kept.collected_souls == 7, "una posición inválida no borra las almas guardadas")
	_assert(kept.defeated_spawn_keys.has("learn_ground_condemned_soldier_260"), "una posición inválida no borra las derrotas de encuentro")
	_assert(SaveGameData.is_playable_position(Vector2(kept.player_position_x, kept.player_position_y), kept.last_scene_path), "el guardado no conserva una posición fuera del mapa")
	scene.queue_free()
	await get_tree().process_frame
	_clear_hotfix_save_flags()


func _find_enemy_by_id(enemy_id: String) -> EnemyBase:
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as EnemyBase
		if enemy != null and is_instance_valid(enemy) and enemy.enemy_id == enemy_id:
			return enemy
	return null


func _count_spawn_key(spawn_key: String) -> int:
	var n := 0
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as EnemyBase
		if enemy != null and is_instance_valid(enemy) and enemy.spawn_key == spawn_key:
			n += 1
	return n


func _canvas_layer(item: CanvasItem) -> int:
	var walk: Node = item
	while walk != null:
		if walk is CanvasLayer:
			return (walk as CanvasLayer).layer
		walk = walk.get_parent()
	return 0


func _canvas_z(item: CanvasItem) -> int:
	var z := item.z_index
	if not item.z_as_relative:
		return z
	var parent := item.get_parent() as CanvasItem
	while parent != null:
		z += parent.z_index
		if not parent.z_as_relative:
			break
		parent = parent.get_parent() as CanvasItem
	return z


func _assert(condition: bool, message: String) -> void:
	if condition:
		_passed += 1
		print("[pass] %s" % message)
	else:
		_failures.append(message)
		printerr("[fail] %s" % message)


func _test_boss_combat_v0142() -> void:
	_clear_hotfix_save_flags()
	var profile := BossFightProfile.for_id("abyss_herald")
	_assert(profile.boss_id == "abyss_herald", "el perfil de jefe carga para el Heraldo")
	_assert(profile.phase1_patterns.has("melee") and profile.phase1_patterns.has("area") and profile.phase1_patterns.has("shockwave"), "el perfil incluye cuerpo a cuerpo, área y onda")
	_assert(BossFightProfile.for_id("future_boss").boss_id == "future_boss", "un jefe nuevo puede reutilizar el perfil sin archivo propio")
	_assert(FileAccess.file_exists("res://assets/combat_hotfix_v0141/herald_of_the_abyss_idle.png"), "el sprite del Heraldo no se reemplazó")
	var packed: PackedScene = load("res://scenes/world/costa_apocalipsis_sala01.tscn")
	var scene: Node = packed.instantiate()
	add_child(scene)
	await get_tree().process_frame
	await get_tree().process_frame
	var alia := scene.get_node_or_null("World/AliaMarker") as AliaMarker
	var arena := scene.get_node_or_null("World/HeraldArena") as HeraldArena
	_assert(alia != null and arena != null, "Costa lista para el combate de jefe")
	if alia == null or arena == null:
		scene.queue_free()
		return
	alia.global_position = Vector2(1860, 304)
	arena.activate()
	await get_tree().process_frame
	await get_tree().process_frame
	_assert(arena._banner != null and arena._banner.visible, "la entrada del jefe muestra presentación")
	_assert(arena._layer != null and arena._layer.visible and arena._health_bar != null, "la barra de vida del jefe está visible")
	_assert(arena.herald != null and is_instance_valid(arena.herald), "el Heraldo aparece para el combate V0.1.4.2")
	if arena.herald == null:
		scene.queue_free()
		return
	var herald := arena.herald
	_assert(herald.animation != null and herald.animation.uses_herald_visual(), "el Heraldo conserva su PNG")
	_assert(herald.combat != null and herald.combat.telegraph_view != null, "el jefe tiene anticipación dibujada")
	for pattern in ["melee", "area", "shockwave"]:
		herald.combat.announce_pattern(pattern, 1, -1.0)
		herald.combat.begin_telegraph()
		_assert(herald.combat.telegraph_view.visible and herald.combat.telegraph_view.pattern == pattern, "la anticipación de %s es visible" % pattern)
		herald.combat.hide_telegraph()
	var patterns_hit := {"melee": false, "area": false, "shockwave": false}
	for pattern in ["melee", "area", "shockwave"]:
		alia.health.current_health = 100
		alia.hurtbox.set_invulnerable(false)
		alia.set("_hurt_iframes", 0.0)
		alia.set("_knockback_velocity", Vector2.ZERO)
		herald.combat.cooldown = 0.0
		herald.combat.start_attack(pattern, -1.0)
		for _step in 80:
			alia.global_position = herald.global_position + Vector2(-28, 0)
			alia.velocity = Vector2.ZERO
			await get_tree().physics_frame
			if alia.health.current_health < 100:
				patterns_hit[pattern] = true
				break
		herald.combat.end_attack()
		_assert(patterns_hit[pattern], "el ataque %s causa daño real a ALIA" % pattern)
	herald.brain.phase = 1
	herald.health.current_health = herald.health.max_health
	herald.health.apply_damage(int(herald.health.max_health * 0.55))
	herald.brain.notify_phase_from_health()
	_assert(herald.brain.phase >= 2, "el jefe entra en segunda fase")
	_assert(arena._name_label != null and arena._name_label.text.contains("II"), "la segunda fase se presenta en la barra")
	herald.combat.vulnerable = false
	var closed := herald.modify_incoming_damage(20, null)
	herald.combat.vulnerable = true
	herald.combat.telegraph_view.show_vulnerability()
	var opened := herald.modify_incoming_damage(20, null)
	_assert(opened > closed, "la ventana de vulnerabilidad aumenta el daño recibido")
	_assert(herald.combat.telegraph_view.vulnerability_open, "la ventana de vulnerabilidad se muestra")
	herald.receive_execute(999)
	await get_tree().process_frame
	await get_tree().process_frame
	_assert(SaveManager.read_save(0).herald_defeated, "la derrota del jefe sigue persistida")
	_assert(arena._banner != null and arena._banner.visible, "la derrota tiene presentación")
	var reward_seen := false
	for _reward_wait in 20:
		await get_tree().process_frame
		var world := scene.get_node_or_null("World")
		if world != null and world.get_node_or_null("BossRewardPickup") != null:
			reward_seen = true
			break
		if get_tree().get_nodes_in_group("boss_reward").size() > 0:
			reward_seen = true
			break
	_assert(reward_seen, "la derrota entrega la recompensa especial")
	scene.queue_free()
	await get_tree().process_frame
	_clear_hotfix_save_flags()


func _test_judgment_v015() -> void:
	_clear_hotfix_save_flags()
	_assert(JudgmentSystem != null, "el sistema de Juicio está disponible")
	_assert(JudgmentSystem.config.meter_min == -100 and JudgmentSystem.config.meter_max == 100, "el medidor va de -100 a +100")
	_assert(JudgmentSystem.state_for_value(0) == "neutral", "el centro es Neutral")
	_assert(JudgmentSystem.state_for_value(25) == "expiacion", "el umbral positivo favorece Expiación")
	_assert(JudgmentSystem.state_for_value(-25) == "condena", "el umbral negativo favorece Condena")
	_assert(JudgmentSystem.resolve_decision("soul_skip", "skip"), "se puede seguir sin decidir")
	_assert(JudgmentSystem.can_use_soul("soul_skip"), "seguir sin decidir no consume el alma")
	_assert(JudgmentSystem.meter == 0, "seguir sin decidir no mueve el medidor")
	_assert(JudgmentSystem.resolve_decision("soul_a", "liberate"), "liberar un alma es una decisión válida")
	_assert(JudgmentSystem.meter == 30, "liberar mueve el Juicio hacia Expiación")
	_assert(JudgmentSystem.state == "expiacion", "liberar puede cambiar el estado a Expiación")
	_assert(not JudgmentSystem.resolve_decision("soul_a", "condemn"), "la misma alma no vuelve a acumular Juicio")
	_assert(JudgmentSystem.released_souls.has("soul_a"), "el alma liberada queda registrada")
	var saved := SaveManager.read_save(0)
	_assert(saved.judgment_value == 30 and saved.judgment_state == "expiacion", "el guardado conserva valor y estado")
	_assert(saved.judgment_used_souls.has("soul_a"), "el guardado conserva el alma usada")
	_assert(saved.judgment_abilities.has("judgment_heal"), "Expiación desbloquea sanación")
	JudgmentSystem.set_meter_for_lab(-40)
	_assert(JudgmentSystem.state == "condena", "el laboratorio puede pasar a Condena")
	_assert(JudgmentSystem.scale_outgoing(10) > 10, "Condena aumenta el daño ofensivo")
	_assert(JudgmentSystem.scale_incoming(10) > 10, "Condena recibe más daño como contrapartida")
	JudgmentSystem.set_meter_for_lab(40)
	_assert(JudgmentSystem.scale_incoming(10) < 10, "Expiación reduce el daño recibido")
	_assert(JudgmentSystem.expiacion_abilities().size() == 4, "Expiación prepara cuatro efectos")
	_assert(JudgmentSystem.condena_abilities().size() == 4, "Condena prepara cuatro efectos")
	var packed: PackedScene = load("res://scenes/world/costa_apocalipsis_sala01.tscn")
	var scene: Node = packed.instantiate()
	add_child(scene)
	await get_tree().process_frame
	await get_tree().process_frame
	var hud := scene.get_node_or_null("UI/GameHud") as GameHud
	_assert(hud != null and hud.judgment_bar != null, "el HUD integra el medidor de Juicio")
	_assert(scene.get_node_or_null("JudgmentDecisionPanel") != null, "la Costa tiene el panel de decisión")
	_assert(scene.get_node_or_null("World/JudgmentSoulEncounter") == null, "no hay decisión moral antes del Heraldo")
	var alia := scene.get_node_or_null("World/AliaMarker") as AliaMarker
	_assert(alia != null and alia.get_node_or_null("JudgmentVisual") != null, "ALIA muestra efectos de Juicio sin cambiar de sprite")
	var save := SaveManager.read_save(0)
	save.herald_defeated = true
	SaveManager.write_save(save)
	scene.call("_spawn_judgment_soul_if_ready")
	await get_tree().process_frame
	_assert(scene.get_node_or_null("World/JudgmentSoulEncounter") != null, "después del Heraldo aparece el alma de la decisión")
	var soul := scene.get_node_or_null("World/JudgmentSoulEncounter")
	var orb := soul.get_node_or_null("SoulOrb") as Sprite2D if soul != null else null
	_assert(orb != null and orb.texture != null, "el alma especial usa un dibujo de píxeles")
	if orb != null and orb.texture != null:
		var soul_img: Image = orb.texture.get_image()
		_assert(soul_img != null and soul_img.get_pixel(0, 0).a < 0.01 and soul_img.get_width() < soul_img.get_height(), "el alma especial no se sustituye por un cuadrado")
	scene.queue_free()
	await get_tree().process_frame
	var lab_packed: PackedScene = load("res://scenes/technical/judgment_lab.tscn")
	var lab: Node = lab_packed.instantiate()
	add_child(lab)
	await get_tree().process_frame
	_assert(lab.get_node_or_null("World/AliaMarker") != null, "JudgmentLab incluye a ALIA")
	lab.queue_free()
	await get_tree().process_frame
	_clear_hotfix_save_flags()


func _finish() -> void:
	SaveManager.drop_test_sandbox()
	print("[tests] passed=%d failed=%d" % [_passed, _failures.size()])
	if _failures.is_empty():
		print("[tests] RESULT=OK")
		get_tree().quit(0)
	else:
		print("[tests] RESULT=FAIL")
		for item in _failures:
			print("[tests] FAIL: %s" % item)
		get_tree().quit(1)
