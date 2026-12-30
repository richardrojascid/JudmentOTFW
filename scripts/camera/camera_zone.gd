class_name CameraZone
extends Area2D

## Ajusta límites y sensibilidad de la cámara cuando ALIA entra en la zona.

@export var camera_path: NodePath
@export var limit_left: int = 0
@export var limit_top: int = 0
@export var limit_right: int = 1280
@export var limit_bottom: int = 360
@export var look_ahead_scale: float = 1.0
@export var follow_smoothing: float = -1.0
@export var zone_zoom: float = -1.0
@export var framing: StringName = &""

var _camera: FollowCamera
var _alia_inside: bool = false


func is_player_inside() -> bool:
	return _alia_inside


func _ready() -> void:
	add_to_group("camera_zone")
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if camera_path != NodePath():
		_camera = get_node_or_null(camera_path) as FollowCamera
	if _camera == null:
		_camera = get_tree().get_first_node_in_group("follow_camera") as FollowCamera


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("alia_marker"):
		return
	_alia_inside = true
	_apply_zone()


func _on_body_exited(body: Node2D) -> void:
	if not body.is_in_group("alia_marker"):
		return
	_alia_inside = false
	call_deferred("_reset_camera_if_no_zones")


func _reset_camera_if_no_zones() -> void:
	if not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group("camera_zone"):
		if node is CameraZone and (node as CameraZone).is_player_inside():
			return
	if _camera != null:
		_camera.reset_zone_tuning()


func _apply_zone() -> void:
	if _camera == null or not _alia_inside:
		return
	_camera.apply_zone_limits(limit_left, limit_top, limit_right, limit_bottom)
	_camera.apply_zone_tuning(look_ahead_scale, follow_smoothing, zone_zoom)
	if framing == &"boss" and _camera.has_method("play_boss_framing"):
		_camera.play_boss_framing()
	elif framing == &"entrance" and _camera.has_method("play_entrance_framing"):
		_camera.play_entrance_framing()