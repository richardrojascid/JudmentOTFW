class_name BossRewardPickup
extends Area2D

## Recompensa especial de jefe. Se recoge al tocar y queda en collected_relics.

@export var reward_id: String = "herald_abyss_seal"
@export var name_key: String = "boss.herald.reward"

var _collected: bool = false
var _label: Label


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false
	add_to_group("boss_reward")
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(24, 28)
	shape.shape = rect
	shape.position = Vector2(0, -12)
	add_child(shape)
	body_entered.connect(_on_body_entered)
	_label = Label.new()
	_label.position = Vector2(-36, -28)
	_label.add_theme_font_size_override("font_size", 8)
	_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45, 1))
	_label.text = LocalizationService.t(name_key)
	add_child(_label)
	if has_meta("spawn_pos"):
		global_position = get_meta("spawn_pos")
	_sync_from_save()


func _draw() -> void:
	draw_circle(Vector2(0, -8), 7.0, Color(0.95, 0.72, 0.28, 0.95))
	draw_arc(Vector2(0, -8), 11.0, 0.0, TAU, 20, Color(1.0, 0.9, 0.55, 0.9), 1.5)


func _physics_process(_delta: float) -> void:
	queue_redraw()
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
