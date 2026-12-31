class_name FollowCamera
extends Camera2D

## Cámara continua V0.1.11. Una sola cámara persistente con estado separado:
## objetivo, posición mostrada, anticipación, zona muerta, límites y sacudida.
## La sacudida vive solo en `offset` (CombatFeedback) y nunca altera el seguimiento.

signal sector_changed(sector: StringName)

@export var target_path: NodePath
@export var follow_smoothing: float = 8.0
@export var world_limit_left: int = 0
@export var world_limit_top: int = 0
@export var world_limit_right: int = 2048
@export var world_limit_bottom: int = 360
@export var look_ahead_distance: float = 32.0
@export var look_ahead_smoothing: float = 3.0
@export var default_zoom: float = 1.0
@export var cinematic_zoom: float = 0.95
@export var zoom_smoothing: float = 2.5
@export var shake_scale: float = 1.0
## Permite los encuadres narrativos y de jefe. El zoom de juego es fijo.
@export var dynamic_zoom_enabled: bool = true
@export var max_speed: float = 420.0
@export var max_acceleration: float = 1400.0
@export var max_zoom_speed: float = 0.06
@export var look_ahead_max_speed: float = 70.0
## Tiempo mínimo mirando al otro lado antes de invertir la anticipación.
@export var turn_delay: float = 0.22
@export var deadzone_x: float = 6.0
@export var deadzone_up: float = 64.0
@export var deadzone_down: float = 28.0

const SUBSTEP: float = 1.0 / 240.0
## Un desplazamiento mayor en un solo paso solo puede ser un teletransporte.
const TELEPORT_DISTANCE: float = 320.0
const SECTOR_HYSTERESIS: float = 24.0
const BOSS_ZOOM: float = 0.95
## Estados de la cámara continua. El seguimiento no se reinicia al cambiar.
const MODE_EXPLORE: StringName = &"exploration"
const MODE_APPROACH: StringName = &"approach"
const MODE_COMBAT: StringName = &"combat"
const MODE_VICTORY: StringName = &"victory"
const MODE_RETURN: StringName = &"return"
const APPROACH_SEC: float = 1.25
const RETURN_SEC: float = 1.05

## Estado separado.
var target_position: Vector2 = Vector2.ZERO
var shown_position: Vector2 = Vector2.ZERO
var shown_velocity: Vector2 = Vector2.ZERO
## Límites mezclados del sector (izquierda, arriba, derecha, abajo).
var active_limits: Vector4 = Vector4.ZERO
var sector: StringName = &""
var snap_count: int = 0

var _target_zoom: float = 1.0
var _target: Node2D
var _look_ahead_offset: float = 0.0
var _look_ahead_velocity: float = 0.0
var _look_dir: float = 1.0
var _turn_timer: float = 0.0
var _focus: Vector2 = Vector2.ZERO
var _last_target: Vector2 = Vector2.ZERO
var _world_limits: Vector4 = Vector4.ZERO
var _manual_limits: bool = false
var _manual: Vector4 = Vector4.ZERO
var _zone_look_ahead_scale: float = 1.0
var _zone_follow_smoothing: float = -1.0
var _zone_zoom: float = -1.0
var _focus_pull: Vector2 = Vector2.ZERO
var _focus_weight: float = 0.0
var _sectors: Array[CameraZone] = []
var _framed: Dictionary = {}
var _framing: StringName = &"follow"
var _framing_timer: float = 0.0
var _framing_held: bool = false
var _framing_zoom: float = 1.0
var _zoom_value: float = 1.0
## Compensa el retraso propio del resorte al avanzar.
var _lead: float = 0.0
var camera_mode: StringName = MODE_EXPLORE
var arena_frame: Rect2 = Rect2(1760, 132, 256, 208)
var _mode_weight: float = 0.0
var _mode_goal: float = 0.0
var _mode_rate: float = 1.0 / APPROACH_SEC


func _ready() -> void:
	add_to_group("follow_camera")
	_world_limits = Vector4(world_limit_left, world_limit_top, world_limit_right, world_limit_bottom)
	active_limits = _world_limits
	enabled = true
	make_current()
	# Un único suavizado, propio y en el mismo paso de física que ALIA.
	position_smoothing_enabled = false
	limit_smoothed = false
	drag_horizontal_enabled = false
	drag_vertical_enabled = false
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	process_physics_priority = 100
	limit_left = -10000000
	limit_top = -10000000
	limit_right = 10000000
	limit_bottom = 10000000
	if target_path != NodePath():
		_target = get_node_or_null(target_path) as Node2D
	if _target == null:
		_target = get_tree().get_first_node_in_group("alia_marker") as Node2D
	_bind_target()
	_target_zoom = default_zoom
	_zoom_value = default_zoom
	shown_position = global_position
	snap_to_target()
	snap_count = 0
	EventBus.camera_shake_requested.connect(_on_shake_requested)


func _bind_target() -> void:
	if _target != null and _target.has_signal("locomotion_reset") and not _target.is_connected("locomotion_reset", snap_to_target):
		_target.connect("locomotion_reset", snap_to_target)


func set_world_limits(left: int, top: int, right: int, bottom: int) -> void:
	world_limit_left = left
	world_limit_top = top
	world_limit_right = right
	world_limit_bottom = bottom
	_world_limits = Vector4(left, top, right, bottom)
	active_limits = _world_limits


func register_sector(zone: CameraZone) -> void:
	if not _sectors.has(zone):
		_sectors.append(zone)
		_sectors.sort_custom(func(a: CameraZone, b: CameraZone) -> bool: return a.span().x < b.span().x)


func unregister_sector(zone: CameraZone) -> void:
	_sectors.erase(zone)


func motion_scale() -> float:
	return 0.0 if SettingsManager != null and SettingsManager.reduce_camera_motion else 1.0


## Solo para aparición o teletransporte intencional.
func snap_to_target() -> void:
	if _target == null or not is_instance_valid(_target):
		_publish()
		return
	snap_count += 1
	_mode_weight = 0.0
	camera_mode = MODE_EXPLORE
	var pos: Vector2 = _target.global_position
	_last_target = pos
	_focus = pos
	_look_dir = _facing()
	_turn_timer = 0.0
	_look_ahead_offset = 0.0
	_look_ahead_velocity = 0.0
	shown_velocity = Vector2.ZERO
	_lead = 0.0
	_evaluate_sectors(pos.x, true)
	_target_zoom = _desired_zoom()
	_zoom_value = _target_zoom
	target_position = _desired_position()
	shown_position = target_position
	_publish()


func _physics_process(delta: float) -> void:
	if _target == null or not is_instance_valid(_target):
		_target = get_tree().get_first_node_in_group("alia_marker") as Node2D
		_bind_target()
		if _target != null:
			snap_to_target()
		return
	step(delta)


## Avanza la cámara `delta` segundos en subpasos fijos, independiente de los FPS.
func step(delta: float) -> void:
	if _target == null or delta <= 0.0:
		return
	var pos: Vector2 = _target.global_position
	if pos.distance_to(_last_target) > TELEPORT_DISTANCE:
		snap_to_target()
		return
	_last_target = pos
	if _framing != &"follow" and not _framing_held:
		_framing_timer -= delta
		if _framing_timer <= 0.0:
			exit_framing()
	_evaluate_sectors(pos.x, false)
	_step_mode(delta)
	_update_focus(pos)
	_update_turn(delta)
	_target_zoom = _desired_zoom()
	var count: int = maxi(1, ceili(delta / SUBSTEP - 0.001))
	var h: float = delta / float(count)
	var ahead: float = _compute_look_ahead_target()
	var omega: float = _zone_follow_smoothing if _zone_follow_smoothing > 0.0 else follow_smoothing
	var lead_goal: float = clampf(_speed_x(), -160.0, 160.0) * 1.6 / maxf(omega, 1.0)
	for _i in count:
		_step_look_ahead(ahead, h)
		_lead = lerpf(_lead, lead_goal, 1.0 - exp(-5.0 * h))
		var zoom_rate: float = clampf((_target_zoom - _zoom_value) * zoom_smoothing, -max_zoom_speed, max_zoom_speed)
		_zoom_value += zoom_rate * h
		target_position = _desired_position()
		shown_position.x = _spring_axis(0, omega, h)
		shown_position.y = _spring_axis(1, omega * 0.8, h)
	if absf(_target_zoom - _zoom_value) < 0.0002:
		_zoom_value = _target_zoom
	_publish()


func _spring_axis(axis: int, omega: float, h: float) -> float:
	var x: float = shown_position[axis]
	var v: float = shown_velocity[axis]
	var error: float = target_position[axis] - x
	var accel: float = clampf(omega * omega * error - 2.0 * omega * v, -max_acceleration, max_acceleration)
	v = clampf(v + accel * h, -max_speed, max_speed)
	x += v * h
	# Los límites del mundo son fijos; los del sector solo mueven el objetivo.
	var bounds: Vector2 = _center_bounds(_world_limits, axis)
	if x < bounds.x or x > bounds.y:
		x = clampf(x, bounds.x, bounds.y)
		v = 0.0
	shown_velocity[axis] = v
	return x


func _step_look_ahead(goal: float, h: float) -> void:
	var omega: float = maxf(look_ahead_smoothing, 0.5)
	var accel: float = omega * omega * (goal - _look_ahead_offset) - 2.0 * omega * _look_ahead_velocity
	_look_ahead_velocity = clampf(_look_ahead_velocity + accel * h, -look_ahead_max_speed, look_ahead_max_speed)
	_look_ahead_offset += _look_ahead_velocity * h


func _publish() -> void:
	zoom = Vector2(_zoom_value, _zoom_value)
	global_position = shown_position
	if is_inside_tree():
		force_update_scroll()


func _facing() -> float:
	if _target != null and _target.has_method("get_facing_sign"):
		return float(_target.call("get_facing_sign"))
	return 1.0


func _speed_x() -> float:
	if _target is CharacterBody2D:
		return (_target as CharacterBody2D).velocity.x
	if _target != null and _target.has_method("get_horizontal_speed"):
		return float(_target.call("get_horizontal_speed"))
	return 0.0


func _update_turn(delta: float) -> void:
	var facing: float = _facing()
	if facing == _look_dir or facing == 0.0:
		_turn_timer = 0.0
		return
	_turn_timer += delta
	if _turn_timer >= turn_delay:
		_look_dir = facing
		_turn_timer = 0.0


func _update_focus(pos: Vector2) -> void:
	_focus.x = clampf(_focus.x, pos.x - deadzone_x, pos.x + deadzone_x)
	var grounded: bool = _target is CharacterBody2D and (_target as CharacterBody2D).is_on_floor()
	if grounded and absf(pos.y - _focus.y) > 4.0:
		_focus.y = pos.y
	else:
		_focus.y = clampf(_focus.y, pos.y - deadzone_down, pos.y + deadzone_up)


func _compute_look_ahead_target() -> float:
	var speed: float = _speed_x()
	var along: float = maxf(speed * _look_dir, 0.0)
	var factor: float = lerpf(0.35, 1.0, clampf(along / 140.0, 0.0, 1.0))
	var framing_scale: float = 0.5 if _framing != &"follow" else 1.0
	return _look_dir * look_ahead_distance * factor * _zone_look_ahead_scale * framing_scale * motion_scale()


func _desired_position() -> Vector2:
	var goal: Vector2 = Vector2(_focus.x + _look_ahead_offset + _lead, _focus.y - 40.0)
	var weight: float = _focus_weight * (0.5 if motion_scale() == 0.0 else 1.0)
	if weight > 0.0:
		goal.x = lerpf(goal.x, _focus_pull.x, weight)
	if _mode_weight > 0.0:
		var framed: Vector2 = arena_frame.get_center()
		goal.x = lerpf(goal.x, framed.x, _mode_weight)
		goal.y = lerpf(goal.y, framed.y, _mode_weight * 0.65)
	var bx: Vector2 = _center_bounds(active_limits, 0)
	var by: Vector2 = _center_bounds(active_limits, 1)
	goal = Vector2(clampf(goal.x, bx.x, bx.y), clampf(goal.y, by.x, by.y))
	# ALIA nunca sale del encuadre por un límite de sector.
	var half: Vector2 = _view_size() * 0.5 / maxf(_zoom_value, 0.1)
	var pos: Vector2 = _target.global_position
	goal.x = clampf(goal.x, pos.x - half.x * 0.75, pos.x + half.x * 0.75)
	goal.y = clampf(goal.y, pos.y - half.y * 0.85, pos.y + half.y * 0.75)
	bx = _center_bounds(_world_limits, 0)
	by = _center_bounds(_world_limits, 1)
	return Vector2(clampf(goal.x, bx.x, bx.y), clampf(goal.y, by.x, by.y))


func _view_size() -> Vector2:
	if is_inside_tree():
		var size: Vector2 = get_viewport_rect().size
		if size.x > 1.0 and size.y > 1.0:
			return size
	return Vector2(640, 360)


## Rango válido del centro. Un rango más estrecho que la vista se centra.
func _center_bounds(limits: Vector4, axis: int) -> Vector2:
	var low: float = limits[axis]
	var high: float = limits[axis + 2]
	var half: float = _view_size()[axis] * 0.5 / maxf(_zoom_value, 0.1)
	if high - low <= half * 2.0:
		var mid: float = (low + high) * 0.5
		return Vector2(mid, mid)
	return Vector2(low + half, high - half)


func _desired_zoom() -> float:
	if not dynamic_zoom_enabled or motion_scale() == 0.0:
		return default_zoom
	var base: float = _zone_zoom if _zone_zoom > 0.0 else default_zoom
	if _framing != &"follow":
		base = _framing_zoom
	if _mode_weight > 0.0:
		return lerpf(base, arena_fit_zoom(), _mode_weight)
	return base


## Zoom que encuadra la arena según el aspecto real de la vista.
func arena_fit_zoom() -> float:
	var view: Vector2 = _view_size()
	var need_w: float = arena_frame.size.x + 88.0
	var need_h: float = arena_frame.size.y + 56.0
	var fit: float = minf(view.x / maxf(need_w, 1.0), view.y / maxf(need_h, 1.0))
	# Un alejamiento leve aunque la arena ya quepa, para leer suelo y plataformas.
	return clampf(minf(fit, 0.92), 0.78, 1.0)


func _step_mode(delta: float) -> void:
	if camera_mode == MODE_APPROACH or camera_mode == MODE_COMBAT:
		_mode_goal = 1.0
		_mode_rate = 1.0 / APPROACH_SEC
	elif camera_mode == MODE_VICTORY or camera_mode == MODE_RETURN:
		_mode_goal = 0.0
		_mode_rate = 1.0 / RETURN_SEC
	else:
		_mode_goal = 0.0
		_mode_rate = 1.0 / RETURN_SEC
	_mode_weight = move_toward(_mode_weight, _mode_goal, delta * _mode_rate)
	if camera_mode == MODE_RETURN and _mode_weight <= 0.001:
		camera_mode = MODE_EXPLORE
	if camera_mode == MODE_VICTORY and _mode_weight <= 0.35:
		camera_mode = MODE_RETURN


func set_arena_frame(rect: Rect2) -> void:
	arena_frame = rect


func begin_approach() -> void:
	if camera_mode == MODE_COMBAT:
		return
	camera_mode = MODE_APPROACH


func begin_combat() -> void:
	camera_mode = MODE_COMBAT
	play_boss_framing()


func begin_victory() -> void:
	camera_mode = MODE_VICTORY
	exit_framing()


func begin_return() -> void:
	if camera_mode == MODE_COMBAT:
		return
	camera_mode = MODE_RETURN
	if current_framing() == &"boss":
		exit_framing()


func arena_framing_ready() -> bool:
	if motion_scale() == 0.0:
		return true
	var target_zoom: float = arena_fit_zoom()
	return _mode_weight >= 0.9 and absf(_zoom_value - target_zoom) <= 0.03


func camera_mode_name() -> String:
	return String(camera_mode)


## Mezcla los sectores según la posición global. No depende del sentido ni del historial.
func _evaluate_sectors(x: float, instant: bool) -> void:
	if _manual_limits:
		active_limits = _manual
		return
	if _sectors.is_empty():
		active_limits = _world_limits
		return
	var total: float = 0.0
	var limits: Vector4 = Vector4.ZERO
	var ahead: float = 0.0
	var smooth: float = 0.0
	var zoom_sum: float = 0.0
	var pull: float = 0.0
	var pull_x: float = 0.0
	var best: CameraZone = null
	var best_w: float = 0.0
	var current: CameraZone = null
	for zone: CameraZone in _sectors:
		if StringName(zone.name) == sector:
			current = zone
		var w: float = zone.weight_at(x)
		if w <= 0.0:
			continue
		if w > best_w:
			best_w = w
			best = zone
		total += w
		limits += zone.limits_or(_world_limits) * w
		ahead += zone.look_ahead_scale * w
		smooth += (zone.follow_smoothing if zone.follow_smoothing > 0.0 else follow_smoothing) * w
		zoom_sum += (zone.zone_zoom if zone.zone_zoom > 0.0 else default_zoom) * w
		pull += zone.focus_weight * w
		pull_x += zone.focus_x * zone.focus_weight * w
	if total < 1.0:
		var rest: float = 1.0 - total
		limits += _world_limits * rest
		ahead += rest
		smooth += follow_smoothing * rest
		zoom_sum += default_zoom * rest
		total = 1.0
	active_limits = limits / total
	_zone_look_ahead_scale = ahead / total
	_zone_follow_smoothing = smooth / total
	_zone_zoom = zoom_sum / total
	_focus_weight = pull / total
	if pull > 0.0:
		_focus_pull.x = pull_x / pull
	if best == null or best == current:
		return
	if not instant and current != null and current.contains_x(x, SECTOR_HYSTERESIS):
		return
	sector = StringName(best.name)
	sector_changed.emit(sector)
	# Un encuadre de sector se reproduce una sola vez por visita a la sala.
	if best.framing == &"entrance" and not _framed.has(sector):
		_framed[sector] = true
		if not instant:
			play_entrance_framing()


func apply_zone_limits(left: int, top: int, right: int, bottom: int) -> void:
	_manual_limits = true
	_manual = Vector4(left, top, right, bottom)


func apply_zone_tuning(lookahead_scale: float, smoothing: float, zone_zoom: float = -1.0) -> void:
	_zone_look_ahead_scale = lookahead_scale
	_zone_follow_smoothing = smoothing
	_zone_zoom = zone_zoom


func reset_zone_tuning() -> void:
	_manual_limits = false
	_zone_look_ahead_scale = 1.0
	_zone_follow_smoothing = -1.0
	_zone_zoom = -1.0
	active_limits = _world_limits


func set_cinematic_zoom(enabled_zoom: bool) -> void:
	if enabled_zoom:
		enter_framing(&"cinematic", cinematic_zoom)
	else:
		exit_framing()


## Entrada explícita de un encuadre. Con duration <= 0 dura hasta exit_framing().
func enter_framing(id: StringName, framing_zoom: float, duration: float = -1.0) -> void:
	_framing = id
	_framing_zoom = framing_zoom
	_framing_held = duration <= 0.0
	_framing_timer = maxf(duration, 0.0)


func exit_framing() -> void:
	_framing = &"follow"
	_framing_held = false
	_framing_timer = 0.0
	if camera_mode == MODE_COMBAT:
		camera_mode = MODE_VICTORY


func play_entrance_framing() -> void:
	enter_framing(&"entrance", 0.98, 1.2)


func play_boss_framing() -> void:
	camera_mode = MODE_COMBAT
	enter_framing(&"boss", arena_fit_zoom())


func current_framing() -> StringName:
	return _framing


func debug_snapshot() -> Dictionary:
	return {
		"target": target_position,
		"shown": shown_position,
		"velocity": shown_velocity,
		"look_ahead": _look_ahead_offset,
		"zoom": _zoom_value,
		"limit_left": active_limits.x,
		"limit_right": active_limits.z,
		"sector": String(sector) if sector != &"" else "-",
		"framing": String(_framing),
		"mode": String(camera_mode),
		"mode_weight": _mode_weight,
		"shake": offset,
	}


func _on_shake_requested(strength: float, duration_sec: float) -> void:
	if CombatFeedback != null:
		CombatFeedback.request_camera_shake(strength * shake_scale, duration_sec)
