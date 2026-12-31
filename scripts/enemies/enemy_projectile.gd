class_name EnemyProjectile
extends Area2D

## Proyectil mágico reutilizable. Se recicla en EnemyProjectilePool.

var direction: Vector2 = Vector2.RIGHT
var speed: float = 140.0
var damage: int = 10
var lifetime: float = 1.8
var active_bolt: bool = false
var _hitbox: HitboxComponent


func _ready() -> void:
	collision_layer = 16
	collision_mask = 8
	z_index = 7
	monitoring = false
	monitorable = false
	_hitbox = HitboxComponent.new()
	_hitbox.name = "Hitbox"
	_hitbox.team = &"enemy"
	_hitbox.damage = damage
	_hitbox.attack_kind = &"bolt"
	_hitbox.knockback_x = 70.0 * (-1.0 if direction.x < 0.0 else 1.0)
	_hitbox.collision_layer = 16
	_hitbox.collision_mask = 8
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 4.0
	shape.shape = circle
	_hitbox.add_child(shape)
	add_child(_hitbox)
	var sprite := Sprite2D.new()
	sprite.name = "Sprite2D"
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://assets/provisional/v013/sprites/magic_bolt_provisional.png"):
		sprite.texture = load("res://assets/provisional/v013/sprites/magic_bolt_provisional.png")
	add_child(sprite)
	_hitbox.hit_hurtbox.connect(_on_hit)


func launch(origin: Vector2, dir: Vector2, dmg: int) -> void:
	global_position = origin
	direction = dir.normalized() if dir.length_squared() > 0.01 else Vector2.RIGHT
	damage = dmg
	lifetime = 1.8
	active_bolt = true
	visible = true
	monitoring = true
	_hitbox.damage = damage
	_hitbox.set_active(true)


func deactivate() -> void:
	active_bolt = false
	visible = false
	set_deferred("monitoring", false)
	if _hitbox != null:
		_hitbox.set_deferred("monitoring", false)
		_hitbox.active = false
	global_position = Vector2(-9999, -9999)


func _physics_process(delta: float) -> void:
	if not active_bolt:
		return
	lifetime -= delta
	var next: Vector2 = global_position + direction * speed * delta
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position, next, 1)
	if not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
		deactivate()
		return
	global_position = next
	queue_redraw()
	if lifetime <= 0.0:
		deactivate()


func _on_hit(_hurtbox: HurtboxComponent) -> void:
	deactivate()


func _draw() -> void:
	if not active_bolt:
		return
	draw_circle(Vector2.ZERO, 7.0, Color(0.45, 0.7, 1.0, 0.25))
	draw_circle(Vector2.ZERO, 4.0, Color(0.6, 0.85, 1.0, 0.6))
	draw_line(Vector2.ZERO, -direction * 12.0, Color(0.5, 0.75, 1.0, 0.5), 3.0)
