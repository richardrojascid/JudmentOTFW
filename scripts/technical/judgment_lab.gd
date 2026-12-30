class_name JudgmentLab
extends Node2D

## Laboratorio de Juicio. Prueba estados, habilidades y transiciones.

@onready var alia: AliaMarker = $World/AliaMarker
@onready var status_label: Label = $UI/StatusLabel


func _ready() -> void:
	_ensure_floor()
	_refresh()
	if JudgmentSystem != null:
		JudgmentSystem.judgment_changed.connect(_on_judgment_changed)
		JudgmentSystem.judgment_message.connect(_on_message)
	print("[JudgmentLab] 1 Neutral  2 Expiación  3 Condena  Q habilidad  4 decisión")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		match key.physical_keycode:
			KEY_1:
				JudgmentSystem.set_meter_for_lab(0)
			KEY_2:
				JudgmentSystem.set_meter_for_lab(40)
			KEY_3:
				JudgmentSystem.set_meter_for_lab(-40)
			KEY_Q:
				JudgmentSystem.try_route_ability(alia)
			KEY_4:
				var panel := get_tree().get_first_node_in_group("judgment_decision_panel") as JudgmentDecisionPanel
				if panel != null:
					panel.open_for("lab_soul")
			KEY_R:
				get_tree().reload_current_scene()
	_refresh()


func _on_judgment_changed(_value: int, _state: String) -> void:
	_refresh()


func _on_message(_text: String) -> void:
	_refresh()


func _ensure_floor() -> void:
	if get_node_or_null("World/Floor") != null:
		return
	var body := StaticBody2D.new()
	body.name = "Floor"
	body.position = Vector2(320, 320)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(640, 24)
	shape.shape = rect
	body.add_child(shape)
	var world := get_node_or_null("World")
	if world != null:
		world.add_child(body)


func _refresh() -> void:
	if status_label == null or JudgmentSystem == null:
		return
	status_label.text = "JudgmentLab  valor:%d  estado:%s  %s" % [
		JudgmentSystem.meter,
		JudgmentSystem.state,
		JudgmentSystem.last_message,
	]
