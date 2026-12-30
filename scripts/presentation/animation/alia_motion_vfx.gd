class_name AliaMotionVfx
extends Node2D

## Efectos provisionales de locomoción dibujados con píxeles enteros en espacio de mundo:
## polvo, anillo de doble salto y estelas de dash.

const MAX_PARTICLES: int = 48
const DUST: Color = Color(0.78, 0.7, 0.66, 0.8)
const LIGHT: Color = Color(0.6, 0.9, 1.0, 0.9)

var enabled: bool = true
var _particles: Array[Dictionary] = []
var _ring_pos: Vector2 = Vector2.ZERO
var _ring_life: float = 0.0
var _ghosts: Array[Sprite2D] = []
var _ghost_life: Array[float] = []
var _feathers: Array[Dictionary] = []
var _feather_layer: Node2D


func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO
	z_index = 1
	_feather_layer = Node2D.new()
	_feather_layer.name = "FeatherLayer"
	_feather_layer.z_index = 3
	var glow: CanvasItemMaterial = CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_feather_layer.material = glow
	add_child(_feather_layer)
	_feather_layer.draw.connect(_draw_feathers)


func active_count() -> int:
	return _particles.size() + (1 if _ring_life > 0.0 else 0)


func clear() -> void:
	_particles.clear()
	clear_feathers()
	_ring_life = 0.0
	for i in _ghosts.size():
		_ghost_life[i] = 0.0
		_ghosts[i].visible = false
	queue_redraw()


## Plumas luminosas que se desprenden de las alas y caen meciéndose.
func release_feathers(origin: Vector2, facing: float, count: int) -> void:
	if not _allowed():
		return
	for i in count:
		var u: float = float(i) / float(maxi(count - 1, 1))
		var at: Vector2 = origin + Vector2(-facing * (8.0 + 12.0 * u), -56.0 + 20.0 * fmod(u * 2.3, 1.0))
		var life: float = 1.8 + 0.25 * float(i % 3)
		_feathers.append({"p": at, "v": Vector2(-facing * (6.0 + 26.0 * u), -18.0 + 14.0 * fmod(u * 1.7, 1.0)), "life": life, "max": life, "ph": float(i) * 1.7})


func feather_count() -> int:
	return _feathers.size()


func clear_feathers() -> void:
	_feathers.clear()
	if _feather_layer != null:
		_feather_layer.queue_redraw()


func _step_feathers(delta: float) -> void:
	if _feathers.is_empty():
		return
	for i in range(_feathers.size() - 1, -1, -1):
		var f: Dictionary = _feathers[i]
		var life: float = float(f["life"]) - delta
		if life <= 0.0:
			_feathers.remove_at(i)
			continue
		var vel: Vector2 = f["v"]
		vel.x *= exp(-delta * 1.8)
		vel.y = move_toward(vel.y, 13.0, 30.0 * delta)
		var pos: Vector2 = f["p"]
		f["life"] = life
		f["v"] = vel
		f["p"] = pos + (vel + Vector2(sin(life * 3.5 + float(f["ph"])) * 9.0, 0.0)) * delta
	_feather_layer.queue_redraw()


func _draw_feathers() -> void:
	for f: Dictionary in _feathers:
		var life: float = f["life"]
		var age: float = float(f["max"]) - life
		var a: float = minf(age * 5.0, 1.0) * minf(life / 0.7, 1.0)
		var p: Vector2 = f["p"]
		var dir: Vector2 = Vector2.from_angle(0.9 + sin(life * 3.5 + float(f["ph"])) * 0.7)
		var side: Vector2 = dir.orthogonal()
		_feather_layer.draw_circle(p, 2.4, Color(0.4, 0.8, 1.0, 0.14 * a))
		var shape: PackedVector2Array = PackedVector2Array([p + dir * 2.4, p + side * 0.7, p - dir * 2.0, p - side * 0.7])
		_feather_layer.draw_colored_polygon(shape, Color(0.75, 0.93, 1.0, 0.9 * a))
		_feather_layer.draw_line(p - dir * 2.6, p + dir * 2.0, Color(1, 1, 1, a), 0.4)


func dust(origin: Vector2, direction: float, count: int, power: float = 1.0) -> void:
	if not _allowed():
		return
	for i in count:
		var side: float = direction if direction != 0.0 else (-1.0 if i % 2 == 0 else 1.0)
		var spread: float = float(i % 4) / 3.0
		_spawn(origin + Vector2(side * 3.0, -1.0), Vector2(side * (18.0 + 34.0 * spread) * power, -8.0 - 16.0 * (1.0 - spread)), 0.28 + 0.12 * spread, DUST, 2.0 if i % 2 == 0 else 1.0)


func ring(origin: Vector2) -> void:
	if not _allowed():
		return
	_ring_pos = origin
	_ring_life = 0.3
	for i in 6:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		_spawn(origin + Vector2(side * 4.0, -6.0), Vector2(side * (20.0 + i * 8.0), 30.0 + i * 6.0), 0.3, LIGHT, 1.0)


func streak(origin: Vector2, direction: float, source: Sprite2D) -> void:
	if not _allowed():
		return
	for i in 3:
		_spawn(origin + Vector2(-direction * 8.0, -12.0 - i * 14.0), Vector2(-direction * 60.0, 0.0), 0.16, LIGHT, 1.0)
	if source == null or source.texture == null:
		return
	var slot: int = -1
	for i in _ghosts.size():
		if _ghost_life[i] <= 0.0:
			slot = i
			break
	if slot < 0:
		if _ghosts.size() >= 4:
			return
		var ghost: Sprite2D = Sprite2D.new()
		ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(ghost)
		_ghosts.append(ghost)
		_ghost_life.append(0.0)
		slot = _ghosts.size() - 1
	var target: Sprite2D = _ghosts[slot]
	target.texture = source.texture
	target.texture_filter = source.texture_filter
	target.flip_h = source.flip_h
	target.offset = source.offset
	target.scale = source.scale
	target.global_position = source.global_position
	target.visible = true
	_ghost_life[slot] = 0.16


func _allowed() -> bool:
	return enabled and SettingsManager.is_particles_enabled()


func _spawn(pos: Vector2, vel: Vector2, life: float, color: Color, size: float) -> void:
	if _particles.size() >= MAX_PARTICLES:
		_particles.pop_front()
	_particles.append({"p": pos, "v": vel, "life": life, "max": life, "c": color, "s": size})


func _process(delta: float) -> void:
	_step_feathers(delta)
	if _particles.is_empty() and _ring_life <= 0.0 and _ghosts.is_empty():
		return
	_ring_life = maxf(_ring_life - delta, 0.0)
	for i in range(_particles.size() - 1, -1, -1):
		var part: Dictionary = _particles[i]
		var life: float = float(part["life"]) - delta
		if life <= 0.0:
			_particles.remove_at(i)
			continue
		var vel: Vector2 = part["v"]
		var pos: Vector2 = part["p"]
		part["life"] = life
		part["p"] = pos + vel * delta
		part["v"] = vel * maxf(1.0 - delta * 4.0, 0.0)
	for i in _ghosts.size():
		_ghost_life[i] = maxf(_ghost_life[i] - delta, 0.0)
		_ghosts[i].visible = _ghost_life[i] > 0.0
		_ghosts[i].modulate = Color(0.6, 0.85, 1.0, 0.4 * _ghost_life[i] / 0.16)
	queue_redraw()


func _draw() -> void:
	for part: Dictionary in _particles:
		var color: Color = part["c"]
		color.a *= float(part["life"]) / float(part["max"])
		var pos: Vector2 = part["p"]
		var size: float = part["s"]
		draw_rect(Rect2(pos.round(), Vector2(size, size)), color)
	if _ring_life > 0.0:
		var t: float = 1.0 - _ring_life / 0.3
		var radius: float = lerpf(6.0, 20.0, t)
		var tint: Color = Color(LIGHT.r, LIGHT.g, LIGHT.b, 1.0 - t)
		for i in 20:
			var angle: float = TAU * float(i) / 20.0
			var point: Vector2 = _ring_pos + Vector2(cos(angle) * radius, sin(angle) * radius * 0.3)
			draw_rect(Rect2(point.round(), Vector2(2, 1)), tint)
