extends Node

## Runner de V0.0.1. Se ejecuta como escena para disponer de autoloads.
## No inventa resultados: cada aserción se evalúa en ejecución.

var _failures: PackedStringArray = PackedStringArray()
var _passed: int = 0


func _ready() -> void:
	print("[tests] Inicio V0.0.1")
	_test_required_files()
	_test_project_settings()
	_test_save_roundtrip()
	_test_localization_csv()
	_test_graphics_profiles()
	await _test_sandbox_scene()
	_finish()


func _test_required_files() -> void:
	var required: PackedStringArray = PackedStringArray([
		"res://project.godot",
		"res://README.md",
		"res://GDD.md",
		"res://TDD.md",
		"res://ART_BIBLE.md",
		"res://STORY_BIBLE.md",
		"res://ROADMAP.md",
		"res://ASSET_LICENSES.md",
		"res://CHANGELOG.md",
		"res://TEST_PLAN.md",
		"res://PROJECT_STATUS.md",
		"res://scenes/technical/technical_sandbox.tscn",
		"res://scenes/player/alia_marker.tscn",
		"res://scenes/ui/fps_overlay.tscn",
		"res://assets/provisional/sprites/alia_marker_provisional.png",
		"res://assets/provisional/tiles/costa_tileset_provisional.png",
		"res://assets/provisional/tiles/costa_tileset_provisional.tres",
		"res://assets/provisional/backgrounds/sky_provisional.png",
		"res://assets/provisional/backgrounds/ruins_provisional.png",
		"res://assets/provisional/backgrounds/mist_provisional.png",
		"res://assets/provisional/backgrounds/foreground_provisional.png",
		"res://.cursor/rules/read-docs-first.mdc",
		"res://tools/qa_all.sh",
	])
	for path in required:
		_assert(FileAccess.file_exists(path) or ResourceLoader.exists(path), "archivo requerido presente: %s" % path)


func _test_project_settings() -> void:
	_assert(int(ProjectSettings.get_setting("display/window/size/viewport_width")) == 640, "viewport_width es 640")
	_assert(int(ProjectSettings.get_setting("display/window/size/viewport_height")) == 360, "viewport_height es 360")
	_assert(int(ProjectSettings.get_setting("display/window/size/window_width_override")) == 1920, "window_width_override es 1920")
	_assert(int(ProjectSettings.get_setting("display/window/size/window_height_override")) == 1080, "window_height_override es 1080")
	_assert(str(ProjectSettings.get_setting("display/window/stretch/scale_mode")) == "integer", "scale_mode es integer")
	_assert(int(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter")) == 0, "filtro nearest")
	_assert(int(ProjectSettings.get_setting("application/run/max_fps")) == 60, "max_fps es 60")
	_assert(str(ProjectSettings.get_setting("application/run/main_scene")) == "res://scenes/technical/technical_sandbox.tscn", "main_scene es TechnicalSandbox")


func _test_save_roundtrip() -> void:
	var data := SaveGameData.new()
	data.slot = 9
	data.locale = "es"
	data.graphics_profile_id = "low"
	var err: Error = SaveManager.write_save(data)
	_assert(err == OK, "write_save devuelve OK")
	var loaded: SaveGameData = SaveManager.read_save(9)
	_assert(loaded.version == SaveGameData.CURRENT_VERSION, "el guardado conserva la versión actual")
	_assert(loaded.graphics_profile_id == "low", "el guardado conserva el perfil gráfico")
	SaveManager.delete_save(9)


func _test_localization_csv() -> void:
	_assert(LocalizationService.t("sandbox.title") != "sandbox.title", "sandbox.title se resuelve")
	_assert(LocalizationService.t("alia.marker").contains("ALIA"), "alia.marker menciona ALIA")


func _test_graphics_profiles() -> void:
	for profile_id in ["low", "medium", "high"]:
		SettingsManager.apply_profile(profile_id)
		_assert(SettingsManager.current_profile_id == profile_id, "aplica el perfil %s" % profile_id)
	SettingsManager.apply_profile("medium")


func _test_sandbox_scene() -> void:
	var packed: PackedScene = load("res://scenes/technical/technical_sandbox.tscn")
	_assert(packed != null, "TechnicalSandbox se carga")
	if packed == null:
		return
	var scene: Node = packed.instantiate()
	_assert(scene != null, "TechnicalSandbox se instancia")
	if scene == null:
		return
	add_child(scene)
	await get_tree().process_frame
	await get_tree().process_frame
	_assert(scene.get_node_or_null("World/FloorLayer") is TileMapLayer, "existe FloorLayer")
	_assert(scene.get_node_or_null("World/PlatformLayer") is TileMapLayer, "existe PlatformLayer")
	_assert(scene.get_node_or_null("World/AliaMarker") is CharacterBody2D, "existe el marcador ALIA")
	_assert(scene.get_node_or_null("World/FollowCamera") is Camera2D, "existe la cámara")
	_assert(scene.get_node_or_null("World/KeyLight") is PointLight2D, "existe iluminación puntual")
	_assert(scene.get_node_or_null("World/CanvasModulate") is CanvasModulate, "existe CanvasModulate")
	_assert(scene.get_node_or_null("World/Backgrounds/SkyLayer") is Parallax2D, "existe parallax de cielo")
	_assert(scene.get_node_or_null("World/Backgrounds/RuinsLayer") is Parallax2D, "existe parallax de ruinas")
	_assert(scene.get_node_or_null("World/Backgrounds/MistLayer") is Parallax2D, "existe parallax de niebla")
	_assert(scene.get_node_or_null("UI/FpsOverlay") != null, "existe el indicador de FPS")
	var floor_layer := scene.get_node("World/FloorLayer") as TileMapLayer
	var platform_layer := scene.get_node("World/PlatformLayer") as TileMapLayer
	_assert(floor_layer.get_used_cells().size() > 0, "el suelo tiene tiles")
	_assert(platform_layer.get_used_cells().size() > 0, "las plataformas tienen tiles")
	var camera := scene.get_node("World/FollowCamera") as Camera2D
	_assert(camera.enabled, "la cámara está activa")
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
