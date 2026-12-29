class_name AliaTransformation
extends Node

## Arquitectura de apariencia ALIA: neutral, Expiación y Condena.
## Sin consecuencias narrativas ni balance definitivo.

signal appearance_changed(appearance_id: StringName)

enum Form { NEUTRAL, EXPIACION, CONDENA }

@export var current_form: Form = Form.NEUTRAL

var _presentation: AliaPresentation


func _ready() -> void:
	_presentation = get_parent().get_node_or_null("AliaPresentation") as AliaPresentation
	apply_form(current_form)


func form_name() -> String:
	return Form.keys()[current_form]


func apply_form(next: Form) -> void:
	current_form = next
	if _presentation == null:
		_presentation = get_parent().get_node_or_null("AliaPresentation") as AliaPresentation
	if _presentation != null:
		match next:
			Form.EXPIACION:
				_presentation.set_appearance(AliaPresentation.Appearance.EXPIACION)
			Form.CONDENA:
				_presentation.set_appearance(AliaPresentation.Appearance.CONDENA)
			_:
				_presentation.set_appearance(AliaPresentation.Appearance.BASE)
	appearance_changed.emit(StringName(form_name().to_lower()))
	EventBus.alia_form_changed.emit(StringName(form_name().to_lower()))


func cycle_form() -> void:
	var next := ((int(current_form) + 1) % 3) as Form
	apply_form(next)


func set_form_by_name(form_id: String) -> void:
	match form_id.to_upper():
		"EXPIACION":
			apply_form(Form.EXPIACION)
		"CONDENA":
			apply_form(Form.CONDENA)
		_:
			apply_form(Form.NEUTRAL)
