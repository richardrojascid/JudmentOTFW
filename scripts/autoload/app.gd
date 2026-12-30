extends Node

## Punto de arranque de servicios. V0.1.2 registra combate evolucionado y habilidades.

const GAME_VERSION: String = "0.1.6.1"
const GAME_TITLE: String = "Judgment of the Fallen Wings"
const STUDIO_NAME: String = "Nexora Games"

## Flag de desarrollo: en builds de depuración todas las habilidades están disponibles.
## En exportación comercial, poner a false para respetar el desbloqueo progresivo.
const DEV_UNLOCK_ALL_ABILITIES: bool = true


func _ready() -> void:
	Engine.max_fps = 60
	DisplayServer.window_set_title("%s — V%s" % [GAME_TITLE, GAME_VERSION])
	_ensure_input_map()
	print("[App] %s V%s (%s)" % [GAME_TITLE, GAME_VERSION, STUDIO_NAME])
	print("[App] DEV_UNLOCK_ALL_ABILITIES=%s" % str(dev_unlock_all_abilities()))


## F9 abre AnimationLab y F4 muestra las hitboxes de ALIA, solo en builds de desarrollo.
func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_F4:
		if dev_unlock_all_abilities():
			HitboxDebugView.set_global(not HitboxDebugView.enabled_globally, get_tree())
		return
	if key == null or not key.pressed or key.echo or key.physical_keycode != KEY_F9:
		return
	if not dev_unlock_all_abilities():
		return
	var current: Node = get_tree().current_scene
	if current != null and current.scene_file_path == AnimationLab.SCENE_PATH:
		return
	SceneRouter.change_scene(AnimationLab.SCENE_PATH)


func dev_unlock_all_abilities() -> bool:
	if OS.has_feature("release") and not OS.is_debug_build():
		return false
	var flagged: Variant = ProjectSettings.get_setting("judgment/dev_unlock_all_abilities", DEV_UNLOCK_ALL_ABILITIES)
	return bool(flagged)


func _ensure_input_map() -> void:
	_bind_keys("move_left", [KEY_A, KEY_LEFT])
	_bind_keys("move_right", [KEY_D, KEY_RIGHT])
	_bind_keys("move_down", [KEY_S, KEY_DOWN])
	_bind_keys("jump", [KEY_SPACE, KEY_W, KEY_UP])
	_bind_keys("glide", [KEY_SPACE, KEY_W, KEY_UP])
	_bind_keys("pause", [KEY_ESCAPE])
	_bind_keys("interact", [KEY_E, KEY_ENTER])
	_bind_keys("debug_toggle", [KEY_F3])
	_bind_keys("attack_light", [KEY_J, KEY_KP_1])
	_bind_keys("attack_heavy", [KEY_K, KEY_KP_2])
	_bind_keys("dash", [KEY_L, KEY_SHIFT, KEY_KP_3])
	_bind_keys("block", [KEY_U, KEY_KP_4])
	_bind_keys("execute", [KEY_F, KEY_KP_5])
	_bind_keys("lab_restart", [KEY_R])
	_bind_keys("lab_hitboxes", [KEY_H])
	_bind_keys("lab_transform", [KEY_F7])
	_bind_keys("bestiary_toggle", [KEY_B])
	_bind_keys("lab_enemy_prev", [KEY_COMMA])
	_bind_keys("lab_enemy_next", [KEY_PERIOD])
	_bind_keys("lab_spawn_encounter", [KEY_G])
	_bind_keys("judgment_ability", [KEY_Q])
	_bind_joypad_button("jump", JOY_BUTTON_A)
	_bind_joypad_button("glide", JOY_BUTTON_A)
	_bind_joypad_button("attack_light", JOY_BUTTON_X)
	_bind_joypad_button("attack_heavy", JOY_BUTTON_Y)
	_bind_joypad_button("dash", JOY_BUTTON_B)
	_bind_joypad_button("block", JOY_BUTTON_LEFT_SHOULDER)
	_bind_joypad_button("execute", JOY_BUTTON_RIGHT_SHOULDER)
	_bind_joy_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_bind_joy_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_bind_joy_axis("move_down", JOY_AXIS_LEFT_Y, 1.0)


func _bind_keys(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		if not InputMap.action_has_event(action, event):
			InputMap.action_add_event(action, event)


func _bind_joypad_button(action: String, button: JoyButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventJoypadButton.new()
	event.button_index = button
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)


func _bind_joy_axis(action: String, axis: JoyAxis, sign: float) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = sign
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)
