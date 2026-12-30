class_name RespawnPoint
extends Area2D

@export var point_id: String = "costa_spawn_main"
@export var save_slot: int = 0

@onready var marker: Label = $MarkerLabel


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	add_to_group("respawn_point")
	if marker != null:
		marker.text = LocalizationService.t("respawn.marker")


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("alia_marker"):
		return
	_activate()


func activate_from_interact() -> void:
	_activate()


func _activate() -> void:
	var save := SaveManager.read_save(save_slot)
	save.last_respawn_x = global_position.x
	save.last_respawn_y = global_position.y
	SaveManager.write_save(save)
	# El checkpoint guarda el punto de reaparición. No reinicia encuentros ni trata el contacto como muerte.
	if marker != null:
		marker.modulate = Color(0.6, 1.0, 0.85, 1.0)