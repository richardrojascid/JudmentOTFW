class_name CameraZone
extends Area2D

## Sector de cámara. La cámara mezcla sus valores según la posición global de ALIA,
## con una franja de solapamiento a cada lado de la frontera.

@export var camera_path: NodePath
## Si es falso, el sector usa los límites del mundo.
@export var use_limits: bool = false
@export var limit_left: int = 0
@export var limit_top: int = 0
@export var limit_right: int = 1280
@export var limit_bottom: int = 360
@export var look_ahead_scale: float = 1.0
@export var follow_smoothing: float = -1.0
@export var zone_zoom: float = -1.0
@export var framing: StringName = &""
## Ancho total de la mezcla en cada frontera.
@export var blend_width: float = 200.0
## Atracción suave del encuadre hacia un punto fijo.
@export var focus_x: float = 0.0
@export_range(0.0, 1.0) var focus_weight: float = 0.0

var _camera: FollowCamera
var _span: Vector2 = Vector2.ZERO


func _ready() -> void:
	add_to_group("camera_zone")
	collision_layer = 0
	collision_mask = 0
	monitoring = false
	monitorable = false
	for child: Node in get_children():
		var shape: CollisionShape2D = child as CollisionShape2D
		if shape != null and shape.shape is RectangleShape2D:
			var half: float = (shape.shape as RectangleShape2D).size.x * 0.5
			_span = Vector2(shape.global_position.x - half, shape.global_position.x + half)
	if camera_path != NodePath():
		_camera = get_node_or_null(camera_path) as FollowCamera
	if _camera == null:
		_camera = get_tree().get_first_node_in_group("follow_camera") as FollowCamera
	if _camera != null:
		_camera.register_sector(self)


func _exit_tree() -> void:
	if _camera != null and is_instance_valid(_camera):
		_camera.unregister_sector(self)


func span() -> Vector2:
	return _span


func contains_x(x: float, margin: float = 0.0) -> bool:
	return x >= _span.x - margin and x <= _span.y + margin


func weight_at(x: float) -> float:
	var half: float = maxf(blend_width * 0.5, 0.5)
	return smoothstep(_span.x - half, _span.x + half, x) * (1.0 - smoothstep(_span.y - half, _span.y + half, x))


func limits_or(fallback: Vector4) -> Vector4:
	return Vector4(limit_left, limit_top, limit_right, limit_bottom) if use_limits else fallback


func is_player_inside() -> bool:
	return _camera != null and _camera.sector == StringName(name)
