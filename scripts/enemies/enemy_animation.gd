class_name EnemyAnimation
extends Node

## Presentación provisional: volteo, tinte de estado y lectura de vulnerabilidad.

var sprite: Sprite2D
var host: CharacterBody2D


func setup(owner_sprite: Sprite2D, owner_body: CharacterBody2D) -> void:
	sprite = owner_sprite
	host = owner_body
	if sprite != null:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func apply_texture(path: String) -> void:
	if sprite == null or path.is_empty():
		return
	if ResourceLoader.exists(path):
		sprite.texture = load(path)


func tick(facing: float, state_name: String, executable: bool, blocking: bool, vulnerable: bool) -> void:
	if sprite == null:
		return
	if facing != 0.0:
		sprite.flip_h = facing < 0.0
	match state_name:
		"STAGGER":
			sprite.modulate = Color(1.2, 1.1, 0.55, 1)
		"TELEGRAPH":
			sprite.modulate = Color(1.15, 0.7, 0.45, 1)
		"RECOVERY":
			sprite.modulate = Color(0.75, 0.95, 1.15, 1) if vulnerable else Color(0.85, 0.85, 0.9, 1)
		"DEATH":
			sprite.modulate = Color(0.4, 0.4, 0.45, 0.7)
		_:
			sprite.modulate = Color(1, 1, 1, 1)
	if blocking:
		sprite.modulate = Color(0.75, 0.85, 1.05, 1)
	if executable:
		sprite.modulate = Color(1.15, 0.85, 0.55, 1)
