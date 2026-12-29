extends Node

## Runner de V0.1.0. Se ejecuta como escena para disponer de autoloads.

var _failures: PackedStringArray = PackedStringArray()
var _passed: int = 0


func _ready() -> void:
	print("[tests] Inicio V0.1.0")
	_test_required_files()
	_test_project_settings()
	_test_save_roundtrip()
	_test_save_v3_fields()
	_test_localization_csv()
	_test_graphics_profiles()
	_test_input_combat_actions()
	await _test_costa_scene()
	await _test_sandbox_scene()
	_finish()


func _test_required_files() -> void:
	var required: PackedStringArray = PackedStringArray([
		"res://project.godot",
		"res://README.md",
		"res://docs/GRAPHICS_PROFILE_REVIEW.md",
		"res://docs/consolidated-v010-report.md",
		"res://assets/art_pipeline/ESPECIFICACION_ARTE_ES.md",
		"res://scenes/world/costa_apocalipsis_sala01.tscn",
		"res://scenes/ui/game_hud.tscn",
		"res://scenes/enemies/enemy_provisional.tscn",
		"res://data/player/alia_movement_default.tres",
		"res://data/player/alia_combat_default.tres",
		"res://scenes/interactables/relic_pickup_provisional.tscn",
		"res://scenes/interactables/soul_pickup.tscn",
		"res://scenes/interactables/respawn_point.tscn",
		"res://data/relics/test_relic_provisional.tres",
		"res://scenes/technical/technical_sandbox.tscn",
		"res://tools/run_playable_scene.sh",
		"res://tools/qa_all.sh",
		"res://scripts/debug/build_identity.gd",
	])
	for path in required:
		_assert(FileAccess.file_exists(path) or ResourceLoader.exists(path), "archivo requerido presente: %s" % path)


func _test_project_settings() -> void:
	_assert(int(ProjectSettings.get_setting("display/window/size/viewport_width")) == 640, "viewport_width es 640")
	_assert(str(ProjectSettings.get_setting("application/run/main_scene")) == "res://scenes/world/costa_apocalipsis_sala01.tscn", "main_scene es Costa")
	_assert(str(App.GAME_VERSION) == "0.1.0", "App.GAME_VERSION es 0.1.0")
	_assert(InputMap.has_action("interact"), "existe acción interact")
	_assert(InputMap.has_action("attack_light"), "existe attack_light")
	_assert(InputMap.has_action("dash"), "existe dash")
	_assert(BuildIdentity.version == "0.1.0", "el indicador usa la versión 0.1.0")
	_assert(BuildIdentity.branch != "" and BuildIdentity.branch != "desconocida", "el indicador resuelve la rama")
	_assert(BuildIdentity.commit != "" and BuildIdentity.commit != "desconocido", "el indicador resuelve el commit")
	_assert(BuildIdentity.display_text().contains(BuildIdentity.commit), "el texto visible incluye el commit")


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


func _test_graphics_profiles() -> void:
	for profile_id in ["low", "medium", "high"]:
		SettingsManager.apply_profile(profile_id)
		_assert(SettingsManager.current_profile_id == profile_id, "aplica el perfil %s" % profile_id)
	SettingsManager.apply_profile("medium")


func _test_input_combat_actions() -> void:
	_assert(InputMap.has_action("block"), "existe block")
	_assert(InputMap.has_action("attack_heavy"), "existe attack_heavy")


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
	_assert(stamp != null and stamp.text.contains("V0.1.0"), "el indicador de versión es visible")
	_assert(scene.get_node_or_null("World/TestRelic") != null, "existe reliquia de prueba")
	var floor_layer := scene.get_node("World/FloorLayer") as TileMapLayer
	_assert(floor_layer.get_used_cells().size() > 0, "el suelo de la sala tiene tiles")
	var enemies := get_tree().get_nodes_in_group("enemies")
	_assert(enemies.size() >= 1, "hay enemigos spawneados")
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