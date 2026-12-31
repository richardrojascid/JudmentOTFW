class_name BossFireBreath
extends Node2D

## Aliento de fuego del Heraldo. La dirección y el punto de impacto se fijan al crearlo.
## El origen del nodo está en los pies del jefe.

var direction: float = 1.0
var mouth: Vector2 = Vector2(64, -100)
var reach: float = 100.0
var spread: float = 22.0
var duration: float = 0.9
var tick_sec: float = 0.5
var damage: int = 8
var hitbox: HitboxComponent
var ticks: int = 0
var _age: float = 0.0
var _next_tick: float = 0.0
var _flame: Sprite2D
var _embers: CPUParticles2D
const GROW_SEC: float = 0.1
const FADE_SEC: float = 0.2


static func aim_point(target_reach: float) -> Vector2:
	return Vector2(target_reach, -12.0)


## Zona de daño mirando a la derecha: chorro que se ensancha y charco en el suelo.
static func shape_points(from: Vector2, target_reach: float, half_spread: float) -> PackedVector2Array:
	var to: Vector2 = aim_point(target_reach)
	var normal: Vector2 = (to - from).normalized().orthogonal()
	if normal.y > 0.0:
		normal = -normal
	return PackedVector2Array([
		from + normal * 5.0,
		Vector2(to.x + half_spread, -22.0),
		Vector2(to.x + half_spread, 0.0),
		Vector2(to.x - half_spread * 0.7, 0.0),
		from - normal * 5.0,
	])


func _ready() -> void:
	add_to_group("boss_hazards")
	z_index = 9
	hitbox = HitboxComponent.new()
	hitbox.name = "FireHitbox"
	hitbox.team = &"enemy"
	hitbox.damage = damage
	hitbox.knockback_x = 70.0 * direction
	hitbox.hitstop_sec = 0.02
	hitbox.attack_kind = &"fire"
	hitbox.collision_layer = 16
	hitbox.collision_mask = 8
	var poly: CollisionPolygon2D = CollisionPolygon2D.new()
	var pts: PackedVector2Array = shape_points(mouth, reach, spread)
	for i in pts.size():
		pts[i].x *= direction
	poly.polygon = pts
	hitbox.add_child(poly)
	add_child(hitbox)
	var tex: AtlasTexture = CombatAssetCatalog.herald_texture("flame")
	if tex != null:
		_flame = Sprite2D.new()
		_flame.texture = tex
		_flame.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_flame.offset = CombatAssetCatalog.herald_offset("flame")
		_flame.position = Vector2(mouth.x * direction, mouth.y)
		var dir: Vector2 = _stream().normalized()
		# La punta estrecha del arte está a la derecha.
		_flame.rotation = dir.angle() + PI
		if direction > 0.0:
			_flame.scale.y = -1.0
		add_child(_flame)
	if SettingsManager.is_particles_enabled():
		_embers = CPUParticles2D.new()
		_embers.position = Vector2(mouth.x * direction, mouth.y)
		_embers.amount = maxi(8, int(36 * SettingsManager.particle_scale()))
		_embers.lifetime = 0.45
		_embers.direction = _stream().normalized()
		_embers.spread = 14.0
		_embers.gravity = Vector2(0, -40)
		_embers.initial_velocity_min = _stream().length() * 1.6
		_embers.initial_velocity_max = _stream().length() * 2.6
		_embers.scale_amount_min = 1.5
		_embers.scale_amount_max = 3.0
		var ramp: Gradient = Gradient.new()
		ramp.set_color(0, Color(1.0, 0.85, 0.4, 0.9))
		ramp.set_color(1, Color(1.0, 0.25, 0.05, 0.0))
		_embers.color_ramp = ramp
		add_child(_embers)
		_embers.emitting = true
	CombatFeedback.play_sfx("fire_breath", 0.03)
	_update_visual()
	_pulse()


func _stream() -> Vector2:
	var to: Vector2 = aim_point(reach)
	return Vector2((to.x - mouth.x) * direction, to.y - mouth.y)


func _pulse() -> void:
	ticks += 1
	_next_tick += tick_sec
	hitbox.set_active(true)


func stop() -> void:
	if _age < duration:
		_age = duration
	_end()


func _end() -> void:
	if hitbox != null and hitbox.active:
		hitbox.set_active(false)
	if _embers != null:
		_embers.emitting = false


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= duration:
		_end()
		if _age >= duration + FADE_SEC:
			queue_free()
	elif _age >= _next_tick:
		_pulse()
	_update_visual()
	queue_redraw()


func _alpha() -> float:
	return clampf(1.0 - (_age - duration) / FADE_SEC, 0.0, 1.0)


func _update_visual() -> void:
	if _flame == null:
		return
	var size: Vector2 = _flame.texture.get_size()
	var grow: float = clampf(_age / GROW_SEC, 0.15, 1.0)
	var length: float = (_stream().length() + spread * 0.8) * grow
	var flicker: float = 1.0 + sin(_age * 47.0) * 0.06
	var flip: float = -1.0 if direction > 0.0 else 1.0
	_flame.scale = Vector2(length / size.x, (spread * 2.6 / size.y) * flicker * flip)
	_flame.modulate.a = 0.92 * _alpha()


func _draw() -> void:
	var a: float = _alpha() * clampf(_age / GROW_SEC, 0.0, 1.0)
	var glow: float = maxf(SettingsManager.flash_scale(), 0.4)
	var left: float = (reach - spread * 0.7) * direction
	var right: float = (reach + spread) * direction
	draw_line(Vector2(left, -2), Vector2(right, -2), Color(1.0, 0.45, 0.1, 0.7 * a), 4.0)
	for i in 7:
		var k: float = fmod(_age * 2.2 + float(i) * 0.37, 1.0)
		var x: float = lerpf(left, right, float(i) / 6.0)
		draw_circle(Vector2(x, -3.0 - k * 20.0), (5.0 - 3.5 * k), Color(1.0, 0.5 + 0.3 * (1.0 - k), 0.12, 0.5 * (1.0 - k) * a * glow))
	draw_circle(Vector2(mouth.x * direction, mouth.y), 8.0, Color(1.0, 0.6, 0.2, 0.35 * a * glow))
