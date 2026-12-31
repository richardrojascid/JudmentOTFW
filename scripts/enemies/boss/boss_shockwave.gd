class_name BossShockwave
extends Node2D

## Onda de choque provisional: viaja por el suelo y golpea una vez a ALIA.

var direction: float = 1.0
var speed: float = 150.0
var damage: int = 12
var life: float = 0.85
var hitbox: HitboxComponent


func setup(travel_dir: float, travel_speed: float, hit_damage: int) -> void:
	direction = 1.0 if travel_dir >= 0.0 else -1.0
	speed = travel_speed
	damage = hit_damage
	z_index = 7


func _ready() -> void:
	add_to_group("boss_hazards")
	hitbox = HitboxComponent.new()
	hitbox.name = "ShockHitbox"
	hitbox.team = &"enemy"
	hitbox.damage = damage
	hitbox.knockback_x = 110.0 * direction
	hitbox.attack_kind = &"shockwave"
	hitbox.collision_layer = 16
	hitbox.collision_mask = 8
	hitbox.active = true
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(18, 22)
	shape.shape = rect
	shape.position = Vector2(0, -10)
	hitbox.add_child(shape)
	add_child(hitbox)
	hitbox.set_active(true)


func _physics_process(delta: float) -> void:
	life -= delta
	global_position.x += direction * speed * delta
	queue_redraw()
	if life <= 0.0:
		if hitbox != null:
			hitbox.set_active(false)
		queue_free()


func _draw() -> void:
	var color := Color(0.35, 0.95, 1.0, 0.95)
	draw_line(Vector2(0, 2), Vector2(0, -36), color, 4.0)
	draw_line(Vector2(-12, -6), Vector2(12, -6), color, 3.0)
	draw_circle(Vector2(0, -18), 5.0, color)
