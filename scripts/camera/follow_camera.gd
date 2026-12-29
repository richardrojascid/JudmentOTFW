class_name FollowCamera
extends Camera2D

## Cámara de validación. Sigue al marcador ALIA con límites de mundo.

@export var target_path: NodePath
@export var follow_smoothing: float = 8.0
@export var world_limit_left: int = 0
@export var world_limit_top: int = 0
@export var world_limit_right: int = 1280
@export var world_limit_bottom: int = 360

var _target: Node2D


func _ready() -> void:
	enabled = true
	make_current()
	limit_left = world_limit_left
	limit_top = world_limit_top
	limit_right = world_limit_right
	limit_bottom = world_limit_bottom
	position_smoothing_enabled = true
	position_smoothing_speed = follow_smoothing
	if target_path != NodePath():
		_target = get_node_or_null(target_path) as Node2D
	if _target == null:
		_target = get_tree().get_first_node_in_group("alia_marker") as Node2D
	if _target != null:
		global_position = _target.global_position


func _physics_process(_delta: float) -> void:
	if _target == null:
		_target = get_tree().get_first_node_in_group("alia_marker") as Node2D
		return
	global_position = _target.global_position
