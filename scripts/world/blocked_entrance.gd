class_name BlockedEntrance
extends StaticBody2D

## Sello de la puerta derecha. La Llama del Abismo lo abre y el progreso queda guardado.
## La zona 2 sigue planificada: al abrir no hay un nivel nuevo detrás, solo un cierre seguro.

@onready var label: Label = $HintLabel

var opened: bool = false
var _hurt: HurtboxComponent


func _ready() -> void:
	add_to_group("fire_seal")
	_hurt = HurtboxComponent.new()
	_hurt.name = "SealHurtbox"
	_hurt.team = &"enemy"
	_hurt.invulnerable = false
	_hurt.collision_layer = 8
	_hurt.collision_mask = 16
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	# Cubre la altura del proyectil de la Llama, que sale a la altura del pecho.
	rect.size = Vector2(36, 96)
	shape.shape = rect
	shape.position = Vector2(0, -28)
	_hurt.add_child(shape)
	add_child(_hurt)
	_hurt.hit_received.connect(_on_hit)
	var save := SaveManager.read_save(0)
	if save.seal_opened:
		_open(false)
	_refresh_label()


func _refresh_label() -> void:
	if label == null:
		return
	if opened:
		label.text = LocalizationService.t("world.seal_open_planned")
	elif SaveManager.read_save(0).ability_unlocked:
		label.text = LocalizationService.t("world.seal_needs_flame")
	else:
		label.text = LocalizationService.t("world.blocked_entrance")


func _on_hit(hitbox: HitboxComponent) -> void:
	if hitbox == null or hitbox.attack_kind != &"abyss_flame":
		return
	_open(true)


func _open(persist: bool) -> void:
	if opened:
		return
	opened = true
	for child in get_children():
		if child is CollisionShape2D:
			(child as CollisionShape2D).set_deferred("disabled", true)
	set_deferred("collision_layer", 0)
	if persist:
		var save := SaveManager.read_save(0)
		save.seal_opened = true
		SaveManager.write_save(save)
		if EventBus != null:
			EventBus.seal_opened.emit()
	_refresh_label()
	# El alta del muro no puede ocurrir mientras la física está resolviendo el impacto.
	call_deferred("_ensure_zone2_guard")


func _ensure_zone2_guard() -> void:
	# Cierre de seguridad: la zona 2 no está construida. Un muro invisible más allá evita caer.
	if get_parent() == null:
		return
	var guard := get_parent().get_node_or_null("Zone2Guard") as StaticBody2D
	if guard != null:
		return
	guard = StaticBody2D.new()
	guard.name = "Zone2Guard"
	guard.collision_layer = 1
	guard.global_position = global_position + Vector2(28, 0)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16, 120)
	shape.shape = rect
	shape.position = Vector2(0, -40)
	guard.add_child(shape)
	get_parent().add_child(guard)
