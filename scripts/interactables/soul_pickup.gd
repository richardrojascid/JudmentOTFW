class_name SoulPickup
extends Area2D

@export var soul_amount: int = 1
@export var save_slot: int = 0

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	if sprite != null:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("alia_marker"):
		return
	var save := SaveManager.read_save(save_slot)
	save.collected_souls += soul_amount
	save.soul_count_runtime = save.collected_souls
	SaveManager.write_save(save)
	EventBus.soul_collected.emit(soul_amount)
	EventBus.souls_changed.emit(save.collected_souls)
	queue_free()