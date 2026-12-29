class_name RelicPickupProvisional
extends Area2D

## Reliquia de prueba V0.0.2. Ciclo interactuar → recoger → persistir en guardado.
## No forma parte de un catálogo definitivo.

@export var relic: RelicDefinition
@export var save_slot: int = 0

@onready var prompt_label: Label = $PromptLabel
@onready var sprite: Sprite2D = $Sprite2D

var _player_near: bool = false
var _collected: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	add_to_group("relic_pickup")
	if sprite != null:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_refresh_prompt()
	_sync_from_save()


func _physics_process(_delta: float) -> void:
	if _collected or not _player_near:
		return
	if Input.is_action_just_pressed("interact"):
		_collect()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("alia_marker"):
		_player_near = true
		_refresh_prompt()


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("alia_marker"):
		_player_near = false
		_refresh_prompt()


func _collect() -> void:
	if relic == null or relic.relic_id.is_empty():
		push_warning("RelicPickupProvisional sin relic_id")
		return
	var save := SaveManager.read_save(save_slot)
	if relic.relic_id in save.collected_relics:
		_mark_collected()
		return
	save.collected_relics.append(relic.relic_id)
	SaveManager.write_save(save)
	EventBus.relic_collected.emit(relic.relic_id)
	_mark_collected()


func _mark_collected() -> void:
	_collected = true
	visible = false
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)


func _sync_from_save() -> void:
	if relic == null or relic.relic_id.is_empty():
		return
	var save := SaveManager.read_save(save_slot)
	if relic.relic_id in save.collected_relics:
		_mark_collected()


func _refresh_prompt() -> void:
	if prompt_label == null:
		return
	if _collected:
		prompt_label.visible = false
	elif _player_near:
		prompt_label.text = LocalizationService.t("interact.relic_hint")
		prompt_label.visible = true
	else:
		prompt_label.visible = false