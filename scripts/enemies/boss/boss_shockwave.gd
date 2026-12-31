class_name BossShockwave
extends Node2D

## Onda de choque provisional: viaja por el suelo y golpea una vez a ALIA.

var direction: float = 1.0
var speed: float = 150.0
var damage: int = 12
var life: float = 0.85
var hitbox: HitboxComponent
## Compartido por el par de ondas: solo una de las dos puede acertar.
var shared: Dictionary = {}
var _travelled: float = 0.0


func setup(travel_dir: float, travel_speed: float, hit_damage: int, travel_range: float = 0.0) -> void:
	direction = 1.0 if travel_dir >= 0.0 else -1.0
	speed = travel_speed
	damage = hit_damage
	if travel_range > 0.0:
		life = travel_range / maxf(speed, 1.0)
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
	hitbox.hit_hurtbox.connect(_on_hit)
	hitbox.set_active(true)


func _on_hit(_hurtbox: HurtboxComponent) -> void:
	shared["hit"] = true


func _physics_process(delta: float) -> void:
	life -= delta
	if bool(shared.get("hit", false)) and hitbox.active:
		hitbox.set_active(false)
	global_position.x += direction * speed * delta
	_travelled += speed * delta
	queue_redraw()
	if life <= 0.0:
		if hitbox != null:
			hitbox.set_active(false)
		queue_free()


func _draw() -> void:
	var fade: float = clampf(life / 0.15, 0.0, 1.0)
	var color := Color(0.35, 0.95, 1.0, 0.9 * fade)
	var crest: PackedVector2Array = PackedVector2Array([
		Vector2(-22 * direction, 0), Vector2(-6 * direction, -10), Vector2(2 * direction, -24),
		Vector2(9 * direction, -12), Vector2(9 * direction, 0)])
	draw_colored_polygon(crest, Color(color, 0.45 * fade))
	draw_polyline(crest, color, 2.0)
	for i in 4:
		var k: float = fmod(_travelled * 0.05 + float(i) * 0.25, 1.0)
		draw_circle(Vector2(-k * 26.0 * direction, -4.0 - sin(k * PI) * 16.0), 2.0 * (1.0 - k) + 0.5, Color(0.7, 1.0, 1.0, (1.0 - k) * fade))
