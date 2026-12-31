class_name AbyssFlameBolt
extends Area2D

## Proyectil de la Llama del Abismo. Avanza en suelo y en aire.
## El dibujo es una llama: lenguas, núcleo claro y cola ondulada.

const TEX_W: int = 19
const TEX_H: int = 30

var direction: float = 1.0
var speed: float = 220.0
var damage: int = 10
## Alcance: desde el suelo izquierdo de la arena (x≈1760) hasta el sello (x=2016), con margen.
var life: float = 1.25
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
	rect.size = Vector2(12, 20)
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
	sprite.z_index = 12
	# Escala entera para que lenguas, núcleo y cola se lean en la vista normal.
	sprite.scale = Vector2(2.0, 2.0)
	sprite.position = Vector2(0, -20)
	add_child(sprite)
	_face_travel()


func _face_travel() -> void:
	var sprite := get_node_or_null("FlameSprite") as Sprite2D
	if sprite != null:
		# La lengua lateral mira al avance. Al ir a la izquierda se espeja.
		sprite.flip_h = direction < 0.0


func _physics_process(delta: float) -> void:
	_face_travel()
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
	# Los acentos de DecorLayer no son un muro. El de x=1984 corta un disparo a la altura del pecho.
	if collider is TileMapLayer and (collider as TileMapLayer).name == "DecorLayer":
		return
	queue_free()


## Textura propia. Lenguas separadas, núcleo claro, base ancha y cola ondulada.
static func flame_texture() -> ImageTexture:
	var image := Image.create(TEX_W, TEX_H, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	# '.' vacío. k borde, r/o fuego, y/w núcleo. Cada fila tiene TEX_W caracteres.
	# Tres lenguas separadas, núcleo vertical, base ancha y cola fina. No es un rombo ni un corazón.
	var rows: PackedStringArray = PackedStringArray([
		"...................",
		"..........k........",
		".........kok.......",
		".........krok......",
		"........krook......",
		"...k....krook......",
		"..kok...krook...k..",
		"..krok..kroook.kok.",
		"..krook.kroook.krok",
		"...kook.krooookkook",
		"...krookroooookook.",
		"...kroooooooooork..",
		"...kroooooyyyoork..",
		"...krooooywwwyork..",
		"...krooooywwwyork..",
		"....krooooywyork...",
		"....krooooyyyork...",
		"....kroooooooork...",
		".....kroooooork....",
		".......krook.......",
		"........krok.......",
		".........krok......",
		"..........krk......",
		".........kok.......",
		"........krk........",
		"........kok........",
		".........krk.......",
		"..........kok......",
		"...........kk......",
		"...........k.......",
	])
	var palette := {
		"k": Color(0.07, 0.02, 0.01, 1),
		"r": Color(0.66, 0.11, 0.03, 1),
		"o": Color(0.90, 0.31, 0.04, 1),
		"y": Color(1.0, 0.66, 0.11, 1),
		"w": Color(1.0, 0.98, 0.90, 1),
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
