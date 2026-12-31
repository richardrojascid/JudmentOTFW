class_name RoomSaveController
extends Node

## Persiste la posición del jugador en la sala activa (V0.0.2).

@export var save_slot: int = 0
@export var player_path: NodePath
@export var autosave_interval_sec: float = 8.0

var _player: Node2D
var _scene_path: String = ""
var _timer: float = 0.0
## Desactivado al empezar una partida nueva para no reescribir la posición anterior.
var saving_enabled: bool = true


func _ready() -> void:
	add_to_group("room_save_controller")
	var room := get_parent()
	if room != null and room.scene_file_path != "":
		_scene_path = room.scene_file_path
	elif get_tree().current_scene != null:
		_scene_path = get_tree().current_scene.scene_file_path
	if player_path != NodePath():
		_player = get_node_or_null(player_path) as Node2D
	if _player == null:
		_player = get_tree().get_first_node_in_group("alia_marker") as Node2D
	call_deferred("_load_position_if_matching")


func _process(delta: float) -> void:
	_timer += delta
	if _timer >= autosave_interval_sec:
		_timer = 0.0
		save_position()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_position()


func _exit_tree() -> void:
	save_position()


func save_position() -> void:
	if not saving_enabled or _player == null or _scene_path.is_empty():
		return
	var save := SaveManager.read_save(save_slot)
	save.last_scene_path = _scene_path
	var pos := _player.global_position
	if not SaveGameData.is_playable_position(pos, _scene_path):
		var previous := Vector2(save.player_position_x, save.player_position_y)
		if SaveGameData.is_playable_position(previous, _scene_path):
			pos = previous
		else:
			pos = SaveGameData.fallback_position(save, _scene_path)
	save.player_position_x = pos.x
	save.player_position_y = pos.y
	save.locale = LocalizationService.current_locale
	if SettingsManager.current_profile_id != "":
		save.graphics_profile_id = SettingsManager.current_profile_id
	var err := SaveManager.write_save(save)
	if err == OK:
		EventBus.room_position_saved.emit(save_slot, _scene_path)


func _load_position_if_matching() -> void:
	if _player == null or _scene_path.is_empty():
		return
	var save := SaveManager.read_save(save_slot)
	if save.last_scene_path != _scene_path:
		return
	if save.player_position_x == 0.0 and save.player_position_y == 0.0:
		return
	var loaded := Vector2(save.player_position_x, save.player_position_y)
	if SaveGameData.is_playable_position(loaded, _scene_path):
		if _scene_path == SaveGameData.COSTA_SCENE:
			# Un guardado anterior podía quedar tras el cierre de la puerta derecha.
			loaded.x = clampf(loaded.x, 8.0, 2000.0)
		_player.global_position = loaded
		_snap_camera()
		return
	var fallback := SaveGameData.fallback_position(save, _scene_path)
	_player.global_position = fallback
	save.player_position_x = fallback.x
	save.player_position_y = fallback.y
	SaveManager.write_save(save)
	_snap_camera()


func _snap_camera() -> void:
	get_tree().call_group("follow_camera", "snap_to_target")
