extends Node

## Hitstop breve y sacudida de cámara configurable. V0.1.2 respeta reducción de sacudida.

@export var shake_enabled: bool = true
@export var shake_scale: float = 1.0

## Escala base fuera del hitstop. Solo los laboratorios la cambian.
var base_time_scale: float = 1.0
var _hitstop_remaining: float = 0.0
var _shake_remaining: float = 0.0
var _shake_duration: float = 0.12
var _shake_strength: float = 0.0
var _camera_base: Vector2 = Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if _hitstop_remaining > 0.0:
		# El delta de _process ya viene escalado. El hitstop se mide en tiempo real para no alargar el ataque.
		var real_delta := delta / maxf(Engine.time_scale, 0.001)
		_hitstop_remaining = maxf(_hitstop_remaining - real_delta, 0.0)
		Engine.time_scale = 0.05 if _hitstop_remaining > 0.0 else base_time_scale
	elif Engine.time_scale != base_time_scale:
		Engine.time_scale = base_time_scale
	_apply_camera_shake(delta)


func request_hitstop(duration_sec: float) -> void:
	if duration_sec <= 0.0:
		return
	_hitstop_remaining = maxf(_hitstop_remaining, duration_sec)


func request_camera_shake(strength: float, duration_sec: float = 0.12) -> void:
	if not shake_enabled:
		return
	if SettingsManager != null and SettingsManager.reduce_camera_shake:
		return
	_shake_strength = maxf(_shake_strength, strength * shake_scale)
	_shake_remaining = maxf(_shake_remaining, duration_sec)
	_shake_duration = maxf(duration_sec, 0.04)
	var cam := _find_camera()
	if cam != null:
		_camera_base = cam.offset


func is_hitstop_active() -> bool:
	return _hitstop_remaining > 0.0


func _apply_camera_shake(delta: float) -> void:
	var cam := _find_camera()
	if cam == null:
		return
	if _shake_remaining > 0.0:
		_shake_remaining = maxf(_shake_remaining - delta, 0.0)
		var t := _shake_remaining
		var amp := _shake_strength * (t / _shake_duration)
		cam.offset = _camera_base + Vector2(randf_range(-amp, amp), randf_range(-amp * 0.45, amp * 0.45))
	else:
		cam.offset = _camera_base
		_shake_strength = 0.0


func _find_camera() -> Camera2D:
	return get_tree().get_first_node_in_group("follow_camera") as Camera2D
