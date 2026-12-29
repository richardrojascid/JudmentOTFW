extends Node

## Runner de V0.0.2. Se ejecuta como escena para disponer de autoloads.

var _failures: PackedStringArray = PackedStringArray()
var _passed: int = 0


func _ready() -> void:
	print("[tests] Inicio V0.0.2")
	_test_required_files()
	_test_project_settings()
	_test_save_roundtrip()
	_test_save_position_fields()
	_test_localization_csv()
	_test_graphics_profiles()
	await _test_costa_scene()
	await _test_sandbox_scene()
	_finish()


func _test_required_files() -> void:
	var required: PackedStringArray = PackedStringArray([
		"res://project.godot",
		"res://README.md",
		"res://docs/GRAPHICS_PROFILE_REVIEW.md",
		"res://scenes/world/costa_apocalipsis_sala01.tscn",
		"res://scenes/interactables/relic_pickup_provisional.tscn",
		"res://data/relics/test_relic_provisional.tres",
		"res://assets/provisional/sprites/relic_test_provisional.png",
		"res://scenes/technical/technical_sandbox.tscn",
		"res://tools/run_playable_scene.sh",
	])
	for path in required:
		_assert(FileAccess.file_exists(path) or ResourceLoader.exists(path), "archivo requerido presente: %s" % path)


func _test_project_settings() -> void:
	_assert(int(ProjectSettings.get_setting("display/window/size/viewport_width")) == 640, "viewport_width es 640")
	_assert(str(ProjectSettings.get_setting("application/run/main_scene")) == "res://scenes/world/costa_apocalipsis_sala01.tscn", "main_scene es Costa Sala 01")
	_assert(str(App.GAME_VERSION) == "0.0.2", "App.GAME_VERSION es 0.0.2")
	_assert(InputMap.has_action("interact"), "existe acción interact")


func _test_save_roundtrip() -> void:
	var data := SaveGameData.new()
	data.slot = 9
	data.locale = "es"
	data.graphics_profile_id = "low"
	data.last_scene_path = "res://scenes/world/costa_apocalipsis_sala01.tscn"
	data.player_position_x = 120.5
	data.player_position_y = 300.0
	var err: Error = SaveManager.write_save(data)
	_assert(err == OK, "write_save devuelve OK")
	var loaded: SaveGameData = SaveManager.read_save(9)
	_assert(loaded.version == SaveGameData.CURRENT_VERSION, "el guardado conserva la versión actual")
	_assert(loaded.graphics_profile_id == "low", "el guardado conserva el perfil gráfico")
	_assert(absf(loaded.player_position_x - 120.5) < 0.01, "conserva player_position_x")
	SaveManager.delete_save(9)


func _test_save_position_fields() -> void:
	var legacy := SaveGameData.from_dictionary({"version": 1, "slot": 0})
	var migrated := SaveManager.migrate(legacy)
	_assert(migrated.version >= 2, "migra guardados v1 a v2")


func _test_localization_csv() -> void:
	_assert(LocalizationService.t("costa.room01.title").contains("Costa"), "costa.room01.title se resuelve")
	_assert(LocalizationService.t("interact.relic_hint").contains("E") or LocalizationService.t("interact.relic_hint").contains("Pulsa"), "interact.relic_hint se resuelve")


func _test_graphics_profiles() -> void:
	for profile_id in ["low", "medium", "high"]:
		SettingsManager.apply_profile(profile_id)
		_assert(SettingsManager.current_profile_id == profile_id, "aplica el perfil %s" % profile_id)
	SettingsManager.apply_profile("medium")


func _test_costa_scene() -> void:
	var packed: PackedScene = load("res://scenes/world/costa_apocalipsis_sala01.tscn")
	_assert(packed != null, "Costa Sala 01 se carga")
	if packed == null:
		return
	var scene: Node = packed.instantiate()
	add_child(scene)
	await get_tree().process_frame
	await get_tree().process_frame
	_assert(scene.get_node_or_null("World/AliaMarker") is CharacterBody2D, "existe ALIA en la sala")
	_assert(scene.get_node_or_null("World/FollowCamera") is Camera2D, "existe cámara en la sala")
	_assert(scene.get_node_or_null("World/TestRelic") != null, "existe reliquia de prueba")
	_assert(scene.get_node_or_null("RoomSaveController") != null, "existe RoomSaveController")
	var floor_layer := scene.get_node("World/FloorLayer") as TileMapLayer
	_assert(floor_layer.get_used_cells().size() > 0, "el suelo de la sala tiene tiles")
	var camera := scene.get_node("World/FollowCamera") as FollowCamera
	_assert(camera.look_ahead_distance > 0.0, "la cámara tiene look-ahead")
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