class_name JudgmentDecisionPanel
extends CanvasLayer

## Decisión moral. No aparece al derrotar a cada enemigo.

signal closed

var soul_id: String = ""
var _label: Label
var _open: bool = false


func _ready() -> void:
	layer = 20
	visible = false
	add_to_group("judgment_decision_panel")
	_label = Label.new()
	_label.position = Vector2(70, 120)
	_label.add_theme_font_size_override("font_size", 8)
	_label.add_theme_color_override("font_color", Color(0.95, 0.9, 0.8, 1))
	add_child(_label)


func open_for(next_soul_id: String) -> void:
	soul_id = next_soul_id
	_open = true
	visible = true
	_label.text = LocalizationService.t("judgment.prompt")


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		match key.physical_keycode:
			KEY_1:
				_choose("liberate")
			KEY_2:
				_choose("condemn")
			KEY_3:
				_choose("absorb")
			KEY_4:
				_choose("skip")


func _choose(choice: String) -> void:
	if JudgmentSystem != null:
		JudgmentSystem.resolve_decision(soul_id, choice)
	_open = false
	visible = false
	closed.emit()
