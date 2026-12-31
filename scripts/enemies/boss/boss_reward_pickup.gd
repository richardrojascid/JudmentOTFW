class_name BossRewardPickup
extends Area2D

## Recompensa especial de jefe. Se recoge al tocar y queda en collected_relics.
## El dibujo es un pergamino sellado. El id y la persistencia no cambian.

@export var reward_id: String = "herald_abyss_seal"
@export var name_key: String = "boss.herald.reward"

const TEX_W: int = 24
const TEX_H: int = 28

var _collected: bool = false
var _label: Label
var _sprite: Sprite2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false
	add_to_group("boss_reward")
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(28, 32)
	shape.shape = rect
	shape.position = Vector2(0, -12)
	add_child(shape)
	body_entered.connect(_on_body_entered)
	_sprite = Sprite2D.new()
	_sprite.name = "SealSprite"
	_sprite.texture = seal_texture()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.position = Vector2(0, -24)
	_sprite.scale = Vector2(2.0, 2.0)
	add_child(_sprite)
	_label = Label.new()
	_label.position = Vector2(-36, -64)
	_label.add_theme_font_size_override("font_size", 8)
	_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45, 1))
	_label.text = LocalizationService.t(name_key)
	add_child(_label)
	if has_meta("spawn_pos"):
		global_position = get_meta("spawn_pos")
	_sync_from_save()


## Pergamino enrollado: rollos con canto redondeado, hoja, cera y cinta. No es un círculo ni un cartel.
static func seal_texture() -> ImageTexture:
	var image := Image.create(TEX_W, TEX_H, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var rows: PackedStringArray = PackedStringArray([
		"........................",
		"........................",
		"...kkkkkkkkkkkkkkkkkk...",
		"..knqqhhhhhhhhhhhhqqnk..",
		".knqpssssssssssssssqpnk.",
		"..knsshhhhhhhhhhhhssnk..",
		"...kkkkkkkkkkkkkkkkkk...",
		"......kssssssssssk......",
		"......ksssddsssssk......",
		"......kssdaaadsssk......",
		"......ksdaaaaadssk......",
		"......kssdaaadsssk......",
		"......ksssddsssssk......",
		"......kssssssssssk......",
		"...kkkkkkkkkkkkkkkkkk...",
		"..knsshhhhhhhhhhhhssnk..",
		".knqpssssssssssssssqpnk.",
		"..knqqhhhhhhhhhhhhqqnk..",
		"...kkkkkkkkkkkkkkkkkk...",
		"........................",
		"..........rr..tt........",
		".........rr....tt.......",
		"..........rr...t........",
		"...........r...tt.......",
		"...........rr...t.......",
		"............r...........",
		"........................",
		"........................",
	])
	var palette := {
		"k": Color(0.13, 0.07, 0.04, 1),
		"n": Color(0.25, 0.15, 0.07, 1),
		"p": Color(0.42, 0.27, 0.13, 1),
		"q": Color(0.62, 0.45, 0.24, 1),
		"s": Color(0.86, 0.71, 0.44, 1),
		"h": Color(0.95, 0.84, 0.59, 1),
		"d": Color(0.35, 0.08, 0.05, 1),
		"a": Color(0.72, 0.16, 0.09, 1),
		"r": Color(0.55, 0.10, 0.14, 1),
		"t": Color(0.66, 0.16, 0.19, 1),
	}
	for y in TEX_H:
		var row: String = rows[y]
		for x in TEX_W:
			var key: String = row.substr(x, 1)
			if palette.has(key):
				image.set_pixel(x, y, palette[key])
	return ImageTexture.create_from_image(image)


func _physics_process(_delta: float) -> void:
	if _collected:
		return
	for body in get_overlapping_bodies():
		_try_collect(body)


func _on_body_entered(body: Node2D) -> void:
	_try_collect(body)


func _try_collect(body: Node) -> void:
	if _collected or body == null or not body.is_in_group("alia_marker"):
		return
	var save := SaveManager.read_save(0)
	if reward_id not in save.collected_relics:
		save.collected_relics.append(reward_id)
		SaveManager.write_save(save)
	_collected = true
	visible = false
	set_deferred("monitoring", false)
	queue_free()


func _sync_from_save() -> void:
	var save := SaveManager.read_save(0)
	if reward_id in save.collected_relics:
		_collected = true
		queue_free()
