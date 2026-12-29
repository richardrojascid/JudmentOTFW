class_name BestiaryOverlay
extends CanvasLayer

## Overlay de bestiario. Tecla B. Las descripciones son propuestas pendientes.

var _root: Control
var _label: Label
var _visible_bestiary: bool = false
var _index: int = 0


func _ready() -> void:
	layer = 14
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var panel := ColorRect.new()
	panel.color = Color(0.06, 0.04, 0.07, 0.88)
	panel.position = Vector2(48, 36)
	panel.size = Vector2(544, 280)
	_root.add_child(panel)
	_label = Label.new()
	_label.position = Vector2(60, 48)
	_label.size = Vector2(520, 256)
	_label.add_theme_font_size_override("font_size", 8)
	_label.add_theme_color_override("font_color", Color(0.92, 0.86, 0.74, 1))
	_root.add_child(_label)
	visible = false
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("bestiary_toggle"):
		_visible_bestiary = not _visible_bestiary
		visible = _visible_bestiary
		_refresh()
	elif _visible_bestiary and event.is_action_pressed("move_right"):
		_index += 1
		_refresh()
	elif _visible_bestiary and event.is_action_pressed("move_left"):
		_index -= 1
		_refresh()


func _refresh() -> void:
	if _label == null or Bestiary == null:
		return
	var ids := Bestiary.catalog_ids()
	if ids.is_empty():
		_label.text = LocalizationService.t("bestiary.empty")
		return
	_index = posmod(_index, ids.size())
	var entry := Bestiary.get_entry(ids[_index])
	var discovered := bool(entry.get("discovered", false))
	var name_text := LocalizationService.t(str(entry.get("name_key", ""))) if discovered else LocalizationService.t("bestiary.unknown")
	var desc := LocalizationService.t(str(entry.get("description_key", ""))) if discovered else "—"
	var behavior := LocalizationService.t(str(entry.get("behavior_key", ""))) if discovered else "—"
	_label.text = "%s\n%s\n%s: %s\n%s: %s\n%s: %d\n%s\n%s" % [
		LocalizationService.t("bestiary.title"),
		name_text,
		LocalizationService.t("bestiary.zone"),
		str(entry.get("zone", "")),
		LocalizationService.t("bestiary.behavior"),
		behavior,
		LocalizationService.t("bestiary.defeats"),
		int(entry.get("defeats", 0)),
		desc,
		LocalizationService.t("bestiary.pending"),
	]
