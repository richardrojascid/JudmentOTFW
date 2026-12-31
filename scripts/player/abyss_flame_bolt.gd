class_name AbyssFlameBolt
extends Area2D

## Proyectil de la Llama del Abismo. Avanza en suelo y en aire.
## El dibujo es una llama: lenguas, núcleo claro y cola ondulada.

const TEX_W: int = 48
const TEX_H: int = 72
const TEXTURE_PATH: String = "res://assets/v0113/vfx/abyss_flame.png"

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
	# La textura nueva es más alta. La escala deja un proyectil legible sin cambiar alcance ni daño.
	sprite.scale = Vector2(1.0, 1.0)
	sprite.position = Vector2(0, -8)
	add_child(sprite)
	_face_travel()


func _face_travel() -> void:
	var sprite := get_node_or_null("FlameSprite") as Sprite2D
	if sprite != null:
		# La textura nace vertical. Se gira para que las lenguas miren al avance
		# y la cola quede atrás. Así no se lee como una barra vertical.
		sprite.flip_h = false
		sprite.rotation = PI * 0.5 if direction >= 0.0 else -PI * 0.5
		sprite.position = Vector2(direction * 4.0, -8.0)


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


## Textura propia: núcleo, lenguas, brasas y estela. El combate no cambia.
static func flame_texture() -> ImageTexture:
	if ResourceLoader.exists(TEXTURE_PATH):
		var loaded := load(TEXTURE_PATH) as Texture2D
		if loaded != null:
			var image := loaded.get_image()
			if image != null:
				return ImageTexture.create_from_image(image)
	var fallback := Image.create(TEX_W, TEX_H, false, Image.FORMAT_RGBA8)
	fallback.fill(Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(fallback)


func _on_hit(_hurtbox: HurtboxComponent) -> void:
	queue_free()
