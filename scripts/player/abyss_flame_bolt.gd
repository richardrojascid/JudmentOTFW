class_name AbyssFlameBolt
extends Area2D

## Proyectil horizontal de la Llama del Abismo. Avanza en suelo y en aire.
## El dibujo es una llama de píxeles con punta, núcleo y cola. No es un bloque.

const TEX_W: int = 28
const TEX_H: int = 13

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
	sprite.texture = flame_texture()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = true
	sprite.flip_h = direction < 0.0
	sprite.z_index = 12
	add_child(sprite)


func _physics_process(delta: float) -> void:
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


## Textura propia. Las esquinas quedan transparentes y la silueta se estrecha hacia la punta.
static func flame_texture() -> ImageTexture:
	var image := Image.create(TEX_W, TEX_H, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	# Filas de la llama mirando a la derecha. '.' vacío, borde, cuerpo, núcleo.
	var rows: PackedStringArray = PackedStringArray([
		"............rr..............",
		"..........rrooorr...........",
		"........rrooyyyoorr.........",
		"......rrooyyyyyyyoorr.......",
		"....rrooyyyywwyyyyyoorr.....",
		"..rrooyyyywwwwwwyyyyoorr....",
		"rroooyyyywwwwwwwwyyyyooorr..",
		"..rrooyyyywwwwwwyyyyoorr....",
		"....rrooyyyywwyyyyyoorr.....",
		"......rrooyyyyyyyoorr.......",
		"........rrooyyyoorr.........",
		"..........rrooorr...........",
		"............rr..............",
	])
	var palette := {
		"r": Color(0.55, 0.08, 0.04, 1),
		"o": Color(0.95, 0.32, 0.06, 1),
		"y": Color(1.0, 0.72, 0.18, 1),
		"w": Color(1.0, 0.94, 0.62, 1),
	}
	for y in TEX_H:
		var row: String = rows[y]
		for x in TEX_W:
			var key: String = row.substr(x, 1)
			if palette.has(key):
				image.set_pixel(x, y, palette[key])
	return ImageTexture.create_from_image(image)


func _on_hit(_hurtbox: HurtboxComponent) -> void:
	queue_free()
