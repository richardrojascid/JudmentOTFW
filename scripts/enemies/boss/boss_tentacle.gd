class_name BossTentacle
extends Node2D

## Tentáculo espinoso. Su posición queda fija al aparecer el aviso.

enum Phase { WARN, ACTIVE, RETRACT, DONE }

var phase: Phase = Phase.WARN
var warn_sec: float = 1.6
var active_sec: float = 0.45
var retract_sec: float = 0.4
var damage: int = 14
var width: float = 22.0
var height: float = 52.0
var audible: bool = false
var auto_erupt: bool = false
var hitbox: HitboxComponent
var _age: float = 0.0
var _sprite: Sprite2D
var _region: Rect2
var _pivot: Vector2
var _scale: float = 1.0
var _tex: AtlasTexture
var _halo: Node2D
const RISE_SEC: float = 0.12


func setup(profile: BossFightProfile, warning: float) -> void:
	warn_sec = warning
	active_sec = profile.tentacle_active_sec
	retract_sec = profile.tentacle_retract_sec
	damage = profile.tentacle_damage
	width = profile.tentacle_width
	height = profile.tentacle_height


## Elige puntos sobre suelo real. El primero cae bajo ALIA; el resto respeta la separación.
static func choose_positions(space: PhysicsDirectSpaceState2D, target: Vector2, count: int, profile: BossFightProfile, bounds: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var margin: float = profile.tentacle_width * 0.5 + 10.0
	var first_x: float = clampf(target.x, bounds.x + margin, bounds.y - margin)
	var first: Vector2 = _ground(space, Vector2(first_x, target.y - 8.0), profile.tentacle_width)
	# En el borde de una plataforma se desplaza un poco hacia dentro.
	for nudge: float in [6.0, -6.0, 12.0, -12.0]:
		if first != Vector2.INF:
			break
		first = _ground(space, Vector2(clampf(first_x + nudge, bounds.x + margin, bounds.y - margin), target.y - 8.0), profile.tentacle_width)
	if first == Vector2.INF:
		return out
	out.append(first)
	var inward: float = 1.0 if first.x < (bounds.x + bounds.y) * 0.5 else -1.0
	for step: float in [1.0, -1.0, 2.0, -2.0, 3.0, -3.0]:
		if out.size() >= count:
			break
		var x: float = first.x + step * inward * profile.tentacle_spacing
		if x < bounds.x + margin or x > bounds.y - margin:
			continue
		var spot: Vector2 = _ground(space, Vector2(x, first.y - 8.0), profile.tentacle_width)
		if spot != Vector2.INF and absf(spot.y - first.y) < 6.0:
			out.append(spot)
	return out


static func _ground(space: PhysicsDirectSpaceState2D, from: Vector2, w: float) -> Vector2:
	var center: Vector2 = _ray(space, from)
	if center == Vector2.INF:
		return center
	for side: float in [-1.0, 1.0]:
		var edge: Vector2 = _ray(space, Vector2(from.x + side * w * 0.5, center.y - 8.0))
		if edge == Vector2.INF or absf(edge.y - center.y) > 4.0:
			return Vector2.INF
	return center


static func _ray(space: PhysicsDirectSpaceState2D, from: Vector2) -> Vector2:
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 260), 1)
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty() or (hit["normal"] as Vector2).y > -0.7:
		return Vector2.INF
	return hit["position"]


func _ready() -> void:
	add_to_group("boss_hazards")
	add_to_group("boss_tentacles")
	z_index = 9
	var glow_node: Node2D = Node2D.new()
	glow_node.show_behind_parent = true
	glow_node.draw.connect(_draw_halo.bind(glow_node))
	_halo = glow_node
	add_child(glow_node)
	hitbox = HitboxComponent.new()
	hitbox.name = "TentacleHitbox"
	hitbox.team = &"enemy"
	hitbox.damage = damage
	hitbox.knockback_x = 90.0
	hitbox.knockback_y = -160.0
	hitbox.attack_kind = &"tentacles"
	hitbox.knockdown = true
	hitbox.collision_layer = 16
	hitbox.collision_mask = 8
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(width, height)
	shape.shape = rect
	shape.position = Vector2(0, -height * 0.5)
	hitbox.add_child(shape)
	add_child(hitbox)
	var base: AtlasTexture = CombatAssetCatalog.herald_texture("tentacle")
	if base != null:
		_region = base.region
		_pivot = CombatAssetCatalog.point(CombatAssetCatalog.herald_entry("tentacle")["pivot"])
		_scale = (height + 26.0) / _region.size.y
		_tex = base.duplicate() as AtlasTexture
		_sprite = Sprite2D.new()
		_sprite.texture = _tex
		_sprite.centered = false
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_sprite.scale = Vector2(_scale, _scale)
		_sprite.visible = false
		_sprite.modulate = Color(1.35, 1.1, 1.2)
		add_child(_sprite)
	if audible:
		CombatFeedback.play_sfx("tentacle_warn", 0.0)


func erupt() -> void:
	if phase != Phase.WARN:
		return
	phase = Phase.ACTIVE
	_age = 0.0
	var target: Node2D = get_tree().get_first_node_in_group("alia_marker") as Node2D
	if target != null and target.global_position.x < global_position.x:
		hitbox.knockback_x = -absf(hitbox.knockback_x)
	hitbox.set_active(true)
	if audible:
		CombatFeedback.play_sfx("tentacle_burst")
		CombatFeedback.request_camera_shake(2.5, 0.2)


func cancel() -> void:
	if phase == Phase.WARN:
		phase = Phase.DONE
		queue_free()
	elif phase == Phase.ACTIVE:
		_retract()


func _retract() -> void:
	phase = Phase.RETRACT
	_age = 0.0
	hitbox.set_active(false)


func _physics_process(delta: float) -> void:
	_age += delta
	match phase:
		Phase.WARN:
			if auto_erupt and _age >= warn_sec:
				erupt()
			# Red de seguridad por si el jefe no da la orden.
			elif _age > warn_sec + 0.5:
				cancel()
		Phase.ACTIVE:
			if _age >= active_sec:
				_retract()
		Phase.RETRACT:
			if _age >= retract_sec:
				phase = Phase.DONE
				queue_free()
	_update_sprite()
	queue_redraw()
	_halo.queue_redraw()


## Halo detrás del tentáculo para separarlo del cuerpo del jefe.
func _draw_halo(node: Node2D) -> void:
	var r: float = rise()
	if r <= 0.02:
		return
	var glow: float = maxf(SettingsManager.flash_scale(), 0.5)
	var h: float = (height + 26.0) * r
	for i in 6:
		var k: float = float(i) / 5.0
		node.draw_circle(Vector2(0, -8.0 - k * (h - 16.0)), lerpf(22.0, 12.0, k), Color(1.0, 0.25, 0.4, 0.16 * glow))


func rise() -> float:
	match phase:
		Phase.ACTIVE:
			return clampf(_age / RISE_SEC, 0.1, 1.0)
		Phase.RETRACT:
			return clampf(1.0 - _age / retract_sec, 0.0, 1.0)
	return 0.0


## La punta sale primero del suelo recortando la parte inferior del sprite.
func _update_sprite() -> void:
	if _sprite == null:
		return
	var r: float = rise()
	_sprite.visible = r > 0.02
	if not _sprite.visible:
		return
	var shown: float = maxf(_region.size.y * r, 1.0)
	_tex.region = Rect2(_region.position, Vector2(_region.size.x, shown))
	_sprite.position = Vector2((_region.position.x - _pivot.x) * _scale + sin(_age * 30.0) * 0.8, -shown * _scale)


func _draw() -> void:
	var half: float = width * 0.5 + 4.0
	var glow: float = maxf(SettingsManager.flash_scale(), 0.4)
	if phase == Phase.WARN:
		var t: float = clampf(_age / maxf(warn_sec, 0.01), 0.0, 1.0)
		var pulse: float = 0.5 + 0.5 * sin(_age * lerpf(8.0, 22.0, t))
		var red: Color = Color(1.0, 0.2, 0.28, 0.55 + 0.4 * t)
		draw_rect(Rect2(-width * 0.5, -height, width, height), Color(1.0, 0.15, 0.25, (0.08 + 0.14 * t) * glow))
		draw_line(Vector2(-width * 0.5, 0), Vector2(-width * 0.5, -height * t), Color(red, 0.5), 1.0)
		draw_line(Vector2(width * 0.5, 0), Vector2(width * 0.5, -height * t), Color(red, 0.5), 1.0)
		draw_line(Vector2(-half, -1), Vector2(half, -1), Color(red, 0.5 + 0.4 * pulse), 3.0)
		var crack: PackedVector2Array = PackedVector2Array()
		for i in 9:
			var x: float = lerpf(-half, half, float(i) / 8.0) * lerpf(0.4, 1.0, t)
			crack.append(Vector2(x, 1.0 + (3.0 if i % 2 == 0 else -1.0) + float(i % 3)))
		draw_polyline(crack, Color(1.0, 0.55, 0.4, 0.9), 1.5)
		for i in 4:
			var k: float = fmod(_age * 1.5 + float(i) * 0.25, 1.0)
			draw_circle(Vector2((float(i) - 1.5) * 6.0, -k * 18.0 * (0.5 + t)), 1.5, Color(1.0, 0.4, 0.35, 1.0 - k))
	elif phase == Phase.ACTIVE:
		var k2: float = clampf(_age / 0.3, 0.0, 1.0)
		draw_line(Vector2(-half - 6.0 * k2, -1), Vector2(half + 6.0 * k2, -1), Color(1.0, 0.3, 0.3, 1.0 - k2), 3.0)
		for i in 6:
			var dir: Vector2 = Vector2((float(i) - 2.5) / 2.0, -1.4)
			draw_circle(dir * (6.0 + 18.0 * k2), 2.0, Color(0.6, 0.45, 0.45, 1.0 - k2))
