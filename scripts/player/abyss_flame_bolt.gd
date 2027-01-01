class_name AbyssFlameBolt
extends Area2D

## Proyectil de la Llama del Abismo. Avanza en suelo y en aire.
## El atlas 4×3 anima el vuelo y la explosión. El daño y el alcance se mantienen.

const TEX_W: int = 48
const TEX_H: int = 72
const TEXTURE_PATH: String = "res://assets/v0113/vfx/abyss_flame.png"
const IMPACT_ATLAS_PATH: String = "res://assets/characters/alia/combat_v019/alia_abyss_fireball_impact.png"
const ATLAS_COLS: int = 4
const CELL_PX: int = 362
const FLIGHT_FIRST: int = 0
const FLIGHT_LAST: int = 3
const IMPACT_FIRST: int = 4
const IMPACT_LAST: int = 11
const FLIGHT_FPS: float = 18.0
const IMPACT_FPS: float = 24.0
## La celda de 362 px se reduce para leerse en la Costa sin perder el filtro nearest.
const SPRITE_SCALE: float = 0.16

var direction: float = 1.0
var speed: float = 220.0
var damage: int = 10
## Alcance: desde el suelo izquierdo de la arena (x≈1760) hasta el sello (x=2016), con margen.
var life: float = 1.25
var hitbox: HitboxComponent

var _frames: Array[AtlasTexture] = []
var _sprite: Sprite2D
var _light: PointLight2D
var _embers: CPUParticles2D
var _flight_time: float = 0.0
var _impact_time: float = 0.0
var _exploding: bool = false
var _damage_applied: bool = false
var _atlas_ready: bool = false


func setup(facing: float) -> void:
	direction = -1.0 if facing < 0.0 else 1.0


func _ready() -> void:
	add_to_group("abyss_flame")
	collision_layer = 16
	collision_mask = 1 | 4
	monitoring = true
	monitorable = false
	var body_shape := CollisionShape2D.new()
	body_shape.name = "BoltShape"
	var body_rect := RectangleShape2D.new()
	body_rect.size = Vector2(28, 16)
	body_shape.shape = body_rect
	add_child(body_shape)
	body_entered.connect(_on_body_entered)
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
	rect.size = Vector2(28, 16)
	shape.shape = rect
	hitbox.add_child(shape)
	add_child(hitbox)
	hitbox.set_active(true)
	hitbox.hit_hurtbox.connect(_on_hit)
	z_index = 12
	z_as_relative = false
	_atlas_ready = _load_atlas()
	if not _atlas_ready:
		push_error("Falta el atlas de impacto de la Llama del Abismo: %s" % IMPACT_ATLAS_PATH)
		queue_free()
		return
	_sprite = Sprite2D.new()
	_sprite.name = "FlameSprite"
	_sprite.texture = _frames[FLIGHT_FIRST]
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.centered = true
	_sprite.z_index = 12
	_sprite.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)
	_sprite.position = Vector2(0, -8)
	add_child(_sprite)
	_setup_light()
	_setup_embers()
	_face_travel()


func _load_atlas() -> bool:
	if not ResourceLoader.exists(IMPACT_ATLAS_PATH):
		return false
	var atlas_tex := load(IMPACT_ATLAS_PATH) as Texture2D
	if atlas_tex == null:
		return false
	if atlas_tex.get_width() < ATLAS_COLS * CELL_PX or atlas_tex.get_height() < 3 * CELL_PX:
		return false
	_frames.clear()
	for index in IMPACT_LAST + 1:
		var frame := AtlasTexture.new()
		frame.atlas = atlas_tex
		frame.filter_clip = true
		var col: int = index % ATLAS_COLS
		var row: int = int(index / ATLAS_COLS)
		frame.region = Rect2(col * CELL_PX, row * CELL_PX, CELL_PX, CELL_PX)
		_frames.append(frame)
	return _frames.size() == IMPACT_LAST + 1


func _setup_light() -> void:
	if SettingsManager != null and not SettingsManager.is_lights_enabled():
		return
	_light = PointLight2D.new()
	_light.name = "FlameLight"
	_light.texture = _glow_texture()
	_light.color = Color(1.0, 0.48, 0.16, 1.0)
	_light.energy = 0.85
	_light.texture_scale = 1.15
	_light.position = Vector2(0, -8)
	add_child(_light)


func _setup_embers() -> void:
	if SettingsManager != null and not SettingsManager.is_particles_enabled():
		return
	_embers = CPUParticles2D.new()
	_embers.name = "FlameEmbers"
	_embers.amount = 14
	if SettingsManager != null:
		_embers.amount = maxi(8, int(14.0 * SettingsManager.particle_scale()))
	_embers.lifetime = 0.38
	_embers.preprocess = 0.08
	_embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_embers.emission_sphere_radius = 4.0
	_embers.direction = Vector2(-direction, -0.15)
	_embers.spread = 28.0
	_embers.gravity = Vector2(0, -28)
	_embers.initial_velocity_min = 18.0
	_embers.initial_velocity_max = 46.0
	_embers.scale_amount_min = 1.4
	_embers.scale_amount_max = 2.6
	_embers.texture = _ember_texture()
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.86, 0.38, 0.95))
	ramp.set_color(1, Color(1.0, 0.22, 0.04, 0.0))
	_embers.color_ramp = ramp
	_embers.position = Vector2(0, -8)
	add_child(_embers)
	_embers.emitting = true


func _face_travel() -> void:
	var sprite := get_node_or_null("FlameSprite") as Sprite2D
	if sprite != null:
		# El atlas nace mirando a la derecha. Se voltea al disparar a la izquierda.
		# El giro mínimo conserva el signo del avance sin tumbar el dibujo horizontal.
		sprite.flip_h = direction < 0.0
		sprite.rotation = 0.001 * direction
		sprite.position = Vector2(direction * 4.0, -8.0)
	if _embers != null:
		_embers.direction = Vector2(-direction, -0.15)


func _physics_process(delta: float) -> void:
	if not _atlas_ready:
		return
	if _exploding:
		_step_impact(delta)
		return
	_face_travel()
	global_position.x += direction * speed * delta
	_flight_time += delta
	_show_flight_frame()
	_flicker_light(delta)
	life -= delta
	if life <= 0.0:
		_begin_impact()
		return
	_probe_surface()


func _show_flight_frame() -> void:
	if _sprite == null or _frames.is_empty():
		return
	var span: int = FLIGHT_LAST - FLIGHT_FIRST + 1
	var frame: int = FLIGHT_FIRST + (int(_flight_time * FLIGHT_FPS) % span)
	_sprite.texture = _frames[frame]


func _step_impact(delta: float) -> void:
	_impact_time += delta
	var frame: int = IMPACT_FIRST + int(_impact_time * IMPACT_FPS)
	if frame > IMPACT_LAST:
		_finish_impact()
		return
	if _sprite != null:
		_sprite.texture = _frames[frame]
		_sprite.flip_h = false
	if _light != null:
		var fade: float = 1.0 - clampf(_impact_time / (float(IMPACT_LAST - IMPACT_FIRST + 1) / IMPACT_FPS), 0.0, 1.0)
		_light.energy = 1.35 * fade + 0.15
		_light.texture_scale = 1.15 + (1.0 - fade) * 0.7


func _flicker_light(_delta: float) -> void:
	if _light == null:
		return
	_light.energy = 0.78 + sin(_flight_time * 22.0) * 0.16
	_light.texture_scale = 1.1 + sin(_flight_time * 13.0) * 0.08


func _probe_surface() -> void:
	var space := get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(direction * 10.0, 0), 1)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty():
		return
	var collider: Object = hit.get("collider")
	if _ignore_surface(collider):
		return
	_begin_impact()


func _on_body_entered(body: Node2D) -> void:
	if _exploding or body == null:
		return
	if _ignore_surface(body):
		return
	if body.is_in_group("enemies"):
		_apply_contact_damage(body)
		_begin_impact()
		return
	if body is PhysicsBody2D:
		_begin_impact()


func _ignore_surface(collider: Object) -> bool:
	if collider == null:
		return true
	# El sello es sólido, pero la Llama tiene que alcanzarlo para abrirlo.
	if collider is Node and (collider as Node).is_in_group("fire_seal"):
		return true
	# Los acentos de DecorLayer no son un muro. El de x=1984 corta un disparo a la altura del pecho.
	if collider is TileMapLayer and (collider as TileMapLayer).name == "DecorLayer":
		return true
	return false


func _on_hit(hurtbox: HurtboxComponent) -> void:
	if hurtbox == null:
		return
	_damage_applied = true
	_begin_impact()


func _apply_contact_damage(body: Node) -> void:
	if _damage_applied or hitbox == null or body == null:
		return
	var hurt := body.get_node_or_null("HurtboxComponent") as HurtboxComponent
	if hurt == null:
		return
	if hurt.team == hitbox.team or hurt.invulnerable:
		return
	if hitbox.already_hit(hurt):
		_damage_applied = true
		return
	_damage_applied = true
	hurt.receive_hit(hitbox)
	hitbox.hit_hurtbox.emit(hurt)


func _begin_impact() -> void:
	if _exploding:
		return
	_exploding = true
	_impact_time = 0.0
	speed = 0.0
	set_deferred("monitoring", false)
	if hitbox != null:
		hitbox.active = false
		hitbox.set_deferred("monitoring", false)
	var body_shape := get_node_or_null("BoltShape") as CollisionShape2D
	if body_shape != null:
		body_shape.set_deferred("disabled", true)
	if _sprite != null and _frames.size() > IMPACT_FIRST:
		_sprite.texture = _frames[IMPACT_FIRST]
		_sprite.flip_h = false
	if _light != null:
		_light.energy = 1.45
		_light.texture_scale = 1.7
	if _embers != null:
		_embers.direction = Vector2(0, -1)
		_embers.spread = 180.0
		_embers.initial_velocity_min = 36.0
		_embers.initial_velocity_max = 88.0
		_embers.lifetime = 0.42
		_embers.restart()
		_embers.emitting = true


func _finish_impact() -> void:
	if _embers != null:
		_embers.emitting = false
	queue_free()


## Textura de 48×72 que las pruebas de silueta siguen leyendo. El proyectil en juego usa el atlas.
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


func _glow_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 64
	texture.height = 64
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	return texture


func _ember_texture() -> ImageTexture:
	var image := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	image.fill(Color(1.0, 0.72, 0.28, 1.0))
	return ImageTexture.create_from_image(image)
