class_name FollowCamera
extends Camera2D

## Cámara V0.1.1: seguimiento, anticipación, zoom moderado, límites y encuadres.

@export var target_path: NodePath
@export var follow_smoothing: float = 8.0
@export var world_limit_left: int = 0
@export var world_limit_top: int = 0
@export var world_limit_right: int = 2048
@export var world_limit_bottom: int = 360
@export var look_ahead_distance: float = 48.0
@export var look_ahead_smoothing: float = 6.0
@export var default_zoom: float = 1.0
@export var cinematic_zoom: float = 0.94
@export var zoom_smoothing: float = 3.2
@export var shake_scale: float = 1.0
@export var dynamic_zoom_enabled: bool = true

var _target_zoom: float = 1.0
var _target: Node2D
var _look_ahead_offset: float = 0.0
var _zone_look_ahead_scale: float = 1.0
var _zone_follow_smoothing: float = -1.0
var _default_limits: Vector4i = Vector4i.ZERO
var _framing: StringName = &"follow"
var _framing_timer: float = 0.0


func _ready() -> void:
	add_to_group("follow_camera")
	_default_limits = Vector4i(world_limit_left, world_limit_top, world_limit_right, world_limit_bottom)
	enabled = true
	make_current()
	_apply_world_limits()
	position_smoothing_enabled = true
	position_smoothing_speed = follow_smoothing
	if target_path != NodePath():
		_target = get_node_or_null(target_path) as Node2D
	if _target == null:
		_target = get_tree().get_first_node_in_group("alia_marker") as Node2D
	_target_zoom = default_zoom
	zoom = Vector2(default_zoom, default_zoom)
	if _target != null:
		global_position = _compute_desired_position(0.0)
	EventBus.camera_shake_requested.connect(_on_shake_requested)
	call_deferred("play_entrance_framing")


func _physics_process(delta: float) -> void:
	if _target == null:
		_target = get_tree().get_first_node_in_group("alia_marker") as Node2D
		return
	_framing_timer = maxf(_framing_timer - delta, 0.0)
	if _framing_timer <= 0.0 and _framing != &"follow":
		_framing = &"follow"
		_target_zoom = default_zoom

	var desired_lookahead := _compute_look_ahead_target()
	var smooth := look_ahead_smoothing if look_ahead_smoothing > 0.0 else follow_smoothing
	_look_ahead_offset = lerpf(_look_ahead_offset, desired_lookahead, clampf(delta * smooth, 0.0, 1.0))
	global_position = _compute_desired_position(_look_ahead_offset)
	_update_dynamic_zoom()
	zoom = zoom.lerp(Vector2(_target_zoom, _target_zoom), clampf(delta * zoom_smoothing, 0.0, 1.0))
	if _zone_follow_smoothing > 0.0:
		position_smoothing_speed = _zone_follow_smoothing
	else:
		position_smoothing_speed = follow_smoothing


func apply_zone_limits(left: int, top: int, right: int, bottom: int) -> void:
	world_limit_left = left
	world_limit_top = top
	world_limit_right = right
	world_limit_bottom = bottom
	_apply_world_limits()


func apply_zone_tuning(lookahead_scale: float, smoothing: float, zone_zoom: float = -1.0) -> void:
	_zone_look_ahead_scale = lookahead_scale
	_zone_follow_smoothing = smoothing
	if zone_zoom > 0.0:
		_target_zoom = zone_zoom
	else:
		_target_zoom = default_zoom


func set_cinematic_zoom(enabled_zoom: bool) -> void:
	_target_zoom = cinematic_zoom if enabled_zoom else default_zoom


func play_entrance_framing() -> void:
	_framing = &"entrance"
	_framing_timer = 1.15
	_target_zoom = 0.96


func play_boss_framing() -> void:
	_framing = &"boss"
	_framing_timer = 1.4
	_target_zoom = 0.93


func current_framing() -> StringName:
	return _framing


func reset_zone_tuning() -> void:
	_zone_look_ahead_scale = 1.0
	_zone_follow_smoothing = -1.0
	position_smoothing_speed = follow_smoothing
	apply_zone_limits(_default_limits.x, _default_limits.y, _default_limits.z, _default_limits.w)


func _apply_world_limits() -> void:
	limit_left = world_limit_left
	limit_top = world_limit_top
	limit_right = world_limit_right
	limit_bottom = world_limit_bottom


func _compute_look_ahead_target() -> float:
	if _target == null:
		return 0.0
	var facing := 1.0
	if _target.has_method("get_facing_sign"):
		facing = float(_target.call("get_facing_sign"))
	var speed := 0.0
	if _target is CharacterBody2D:
		speed = absf((_target as CharacterBody2D).velocity.x)
	elif _target.has_method("get_horizontal_speed"):
		speed = absf(float(_target.call("get_horizontal_speed")))
	var speed_factor := clampf(speed / 90.0, 0.25, 1.0)
	var framing_scale := 0.35 if _framing != &"follow" else 1.0
	return facing * look_ahead_distance * speed_factor * _zone_look_ahead_scale * framing_scale


func _compute_desired_position(lookahead: float) -> Vector2:
	if _target == null:
		return global_position
	var y_bias := 0.0
	if _framing == &"boss":
		y_bias = -8.0
	elif _framing == &"entrance":
		y_bias = -4.0
	return _target.global_position + Vector2(lookahead, y_bias)


func _update_dynamic_zoom() -> void:
	if not dynamic_zoom_enabled or _framing != &"follow":
		return
	if _target == null or not (_target is CharacterBody2D):
		return
	var speed := absf((_target as CharacterBody2D).velocity.x)
	# Zoom leve: no marear ni recortar el combate.
	if speed > 80.0:
		_target_zoom = 0.97
	else:
		_target_zoom = default_zoom


func _on_shake_requested(strength: float, duration_sec: float) -> void:
	if CombatFeedback != null:
		CombatFeedback.request_camera_shake(strength * shake_scale, duration_sec)
