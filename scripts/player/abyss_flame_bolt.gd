class_name AbyssFlameBolt
extends Area2D

## Proyectil horizontal de la Llama del Abismo. Avanza en suelo y en aire.

var direction: float = 1.0
var speed: float = 220.0
var damage: int = 10
var life: float = 0.85
var hitbox: HitboxComponent


func setup(facing: float) -> void:
	direction = -1.0 if facing < 0.0 else 1.0


func _ready() -> void:
	add_to_group("abyss_flame")
	collision_layer = 16
	collision_mask = 8
	monitoring = true
	hitbox = HitboxComponent.new()
	hitbox.name = "FlameHitbox"
	hitbox.team = &"player"
	hitbox.damage = damage
	hitbox.knockback_x = 70.0 * direction
	hitbox.attack_kind = &"abyss_flame"
	hitbox.collision_layer = 16
	hitbox.collision_mask = 8
	# HitboxComponent aplaza `monitoring` según `active` en su _ready.
	# Hay que dejarlo activo antes de entrar al árbol.
	hitbox.active = true
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(18, 10)
	shape.shape = rect
	hitbox.add_child(shape)
	add_child(hitbox)
	hitbox.set_active(true)
	hitbox.hit_hurtbox.connect(_on_hit)
	z_index = 12
	z_as_relative = false
	var sprite := Sprite2D.new()
	sprite.name = "FlameSprite"
	sprite.texture = _flame_texture()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = true
	sprite.flip_h = direction < 0.0
	sprite.z_index = 12
	add_child(sprite)
	queue_redraw()


func _physics_process(delta: float) -> void:
	queue_redraw()
	global_position.x += direction * speed * delta
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	var space := get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(direction * 8.0, 0), 1)
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty():
		return
	var collider: Object = hit.get("collider")
	# El sello es sólido, pero la Llama tiene que alcanzarlo para abrirlo.
	if collider != null and collider.is_in_group("fire_seal"):
		return
	queue_free()


func _flame_texture() -> ImageTexture:
	# Llama horizontal propia, con alpha. No es un bloque ni un cuadrado.
	var image := Image.create(28, 14, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for y in 14:
		for x in 28:
			var nx: float = (float(x) - 8.0) / 18.0
			var ny: float = (float(y) - 6.5) / 6.0
			var body: float = 1.0 - (nx * nx * 0.85 + ny * ny * 1.35)
			if body <= 0.0:
				continue
			var core: float = clampf(body * 1.4 - absf(ny) * 0.4, 0.0, 1.0)
			var color := Color(1.0, 0.38 + core * 0.45, 0.08 + core * 0.28, clampf(body * 1.6, 0.0, 1.0))
			if x < 6 and absf(ny) < 0.45:
				color.a *= 0.55
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)


func _draw() -> void:
	var tip := Vector2(12.0 * direction, 0)
	draw_circle(Vector2.ZERO, 6.0, Color(1.0, 0.42, 0.12, 0.55))
	draw_circle(tip, 3.5, Color(1.0, 0.86, 0.4, 0.7))


func _on_hit(_hurtbox: HurtboxComponent) -> void:
	queue_free()
