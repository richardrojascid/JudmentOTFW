extends Node

## Punto de arranque de servicios. No contiene reglas de combate ni narrativa jugable.

const GAME_VERSION: String = "0.0.2"
const GAME_TITLE: String = "Judgment of the Fallen Wings"
const STUDIO_NAME: String = "Nexora Games"


func _ready() -> void:
	Engine.max_fps = 60
	DisplayServer.window_set_title("%s — V%s" % [GAME_TITLE, GAME_VERSION])
	_ensure_input_map()
	print("[App] %s V%s (%s)" % [GAME_TITLE, GAME_VERSION, STUDIO_NAME])


func _ensure_input_map() -> void:
	_bind_keys("move_left", [KEY_A, KEY_LEFT])
	_bind_keys("move_right", [KEY_D, KEY_RIGHT])
	_bind_keys("jump", [KEY_SPACE, KEY_W, KEY_UP])
	_bind_keys("pause", [KEY_ESCAPE])
	_bind_keys("interact", [KEY_E, KEY_ENTER])
	_bind_keys("debug_toggle", [KEY_F3])


func _bind_keys(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		if not InputMap.action_has_event(action, event):
			InputMap.action_add_event(action, event)
