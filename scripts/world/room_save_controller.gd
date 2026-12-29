class_name RoomSaveController
extends Node

## Persiste la posición del jugador en la sala activa (V0.0.2).

@export var save_slot: int = 0
@export var player_path: NodePath
@export var autosave_interval_sec: float = 8.0

var _player: Node2D
var _scene_path: String = ""
var _timer: float = 0.0


func _ready() -> void:
	_scene_path = get_tree().current_scene.scene_file_path if get_tree().current_scene != null else ""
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
	if _player == null or _scene_path.is_empty():
		return
	var save := SaveManager.read_save(save_slot)
	save.last_scene_path = _scene_path
	save.player_position_x = _player.global_position.x
	save.player_position_y = _player.global_position.y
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
	_player.global_position = Vector2(save.player_position_x, save.player_position_y)