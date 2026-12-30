class_name AnimationLabPanel
extends PanelContainer

## Panel de ajuste del movimiento secundario de ALIA dentro de AnimationLab.

## id: [etiqueta, mínimo, máximo, paso, valor inicial]
const SLIDERS: Dictionary = {
	"intensity": ["Intensidad", 0.0, 1.5, 0.05, 1.0],
	"elasticity": ["Elasticidad", 0.4, 2.0, 0.05, 1.0],
	"damping": ["Amortiguación", 0.4, 2.5, 0.05, 1.0],
	"wind": ["Viento", -1.5, 1.5, 0.05, 0.0],
	"hair": ["Cabello", 0.0, 1.5, 0.05, 1.0],
	"torso": ["Torso", 0.0, 1.5, 0.05, 1.0],
	"chest": ["Pecho: intens.", 0.0, 1.5, 0.05, 1.0],
	"chest_damping": ["Pecho: amort.", 0.5, 2.5, 0.05, 1.0],
	"wings": ["Alas", 0.0, 1.5, 0.05, 1.0],
	"cloth": ["Vestimenta", 0.0, 1.5, 0.05, 1.0],
	"breath": ["Respiración", 0.0, 2.0, 0.05, 1.0],
	"speed": ["Velocidad", 0.1, 2.0, 0.05, 1.0],
}
const BREATHS: Array[String] = ["", "normal", "combat", "tired"]
const LEVELS: Array[String] = ["full", "reduced", "off"]

var lab: AnimationLab
var sliders: Dictionary = {}
var enabled_toggle: CheckBox
var compare_toggle: CheckBox
var zoom_toggle: CheckBox
var breath_option: OptionButton
var level_option: OptionButton
var _values: Dictionary = {}
var _syncing: bool = false


func setup(host: AnimationLab) -> void:
	lab = host
	name = "MotionPanel"
	position = Vector2(438, 4)
	custom_minimum_size = Vector2(192, 0)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.06, 0.1, 0.94)
	style.border_color = Color(0.45, 0.7, 0.95, 0.6)
	style.set_border_width_all(1)
	style.set_content_margin_all(5)
	add_theme_stylebox_override("panel", style)
	var theme_small: Theme = Theme.new()
	theme_small.default_font_size = 8
	for kind: String in ["Button", "OptionButton", "CheckBox"]:
		for st: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			var sb: StyleBoxFlat = StyleBoxFlat.new()
			sb.bg_color = Color(0.2, 0.2, 0.28) if st == "normal" else Color(0.3, 0.32, 0.42)
			if kind == "CheckBox":
				sb.bg_color = Color(0, 0, 0, 0)
			sb.content_margin_left = 3
			sb.content_margin_right = 3
			sb.content_margin_top = 1
			sb.content_margin_bottom = 1
			theme_small.set_stylebox(st, kind, sb)
	theme = theme_small
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	add_child(box)
	var title: Label = _label("Física secundaria de ALIA (Y)")
	title.add_theme_color_override("font_color", Color(1, 0.86, 0.55))
	box.add_child(title)
	var toggles: HBoxContainer = HBoxContainer.new()
	toggles.add_theme_constant_override("separation", 0)
	box.add_child(toggles)
	enabled_toggle = _check(toggles, "Efectos", true, func(on: bool) -> void:
		lab.presentation.secondary.enabled = on)
	compare_toggle = _check(toggles, "Antes/después", false, func(on: bool) -> void: lab.set_before_after(on))
	zoom_toggle = _check(toggles, "Zoom", false, func(on: bool) -> void: lab.set_zoomed(on))
	for id: String in SLIDERS.keys():
		_slider(box, id)
	breath_option = _option(box, "Ritmo", ["Automático", "Normal", "Tras combatir", "Cansancio"], func(i: int) -> void:
		lab.presentation.secondary.breathing.forced = BREATHS[i])
	level_option = _option(box, "Preferencia", ["Completo", "Reducido", "Apagado"], func(i: int) -> void:
		SettingsManager.set_secondary_motion_level(LEVELS[i]))
	level_option.select(maxi(LEVELS.find(SettingsManager.secondary_motion_level), 0))
	var row: HBoxContainer = HBoxContainer.new()
	box.add_child(row)
	_button(row, "Reposo", func() -> void: lab.select_clip_id("idle"))
	_button(row, "Correr", func() -> void: lab.select_clip_id("run"))
	_button(row, "Caer", func() -> void: lab.select_clip_id("fall"))
	_button(row, "Impulso", func() -> void: lab.presentation.secondary.notify("land", 1.2))
	var row2: HBoxContainer = HBoxContainer.new()
	box.add_child(row2)
	row2.add_child(_label("Inactividad"))
	for i in 3:
		var id: String = AliaIdleController.VARIATIONS[i]
		_button(row2, ["A", "B", "C"][i], func() -> void: lab.play_idle(id))
	_button(row2, "Restablecer", reset_values)
	var row3: HBoxContainer = HBoxContainer.new()
	box.add_child(row3)
	_button(row3, "Girar", func() -> void: lab.flip_facing())
	_button(row3, "Gesto", func() -> void: lab.presentation.turn.play_gesture())
	_button(row3, "Anclajes", func() -> void: lab.toggle_hands())


func _label(text_value: String) -> Label:
	var l: Label = Label.new()
	l.text = text_value
	return l


func _check(parent: Control, text_value: String, on: bool, cb: Callable) -> CheckBox:
	var c: CheckBox = CheckBox.new()
	c.text = text_value
	c.button_pressed = on
	c.focus_mode = Control.FOCUS_NONE
	c.toggled.connect(func(v: bool) -> void:
		if not _syncing:
			cb.call(v))
	parent.add_child(c)
	return c


func _slider(parent: Control, id: String) -> void:
	var spec: Array = SLIDERS[id]
	var row: HBoxContainer = HBoxContainer.new()
	parent.add_child(row)
	var l: Label = _label(str(spec[0]))
	l.custom_minimum_size.x = 58
	row.add_child(l)
	var s: HSlider = HSlider.new()
	s.min_value = spec[1]
	s.max_value = spec[2]
	s.step = spec[3]
	s.value = spec[4]
	s.focus_mode = Control.FOCUS_NONE
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(s)
	var v: Label = _label("%.2f" % s.value)
	v.custom_minimum_size.x = 22
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(v)
	sliders[id] = s
	_values[id] = v
	s.value_changed.connect(func(value: float) -> void:
		v.text = "%.2f" % value
		if not _syncing:
			apply_value(id, value))


func _option(parent: Control, text_value: String, items: Array, cb: Callable) -> OptionButton:
	var row: HBoxContainer = HBoxContainer.new()
	parent.add_child(row)
	var l: Label = _label(text_value)
	l.custom_minimum_size.x = 58
	row.add_child(l)
	var o: OptionButton = OptionButton.new()
	for item: String in items:
		o.add_item(item)
	o.focus_mode = Control.FOCUS_NONE
	o.fit_to_longest_item = false
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.get_popup().add_theme_font_size_override("font_size", 8)
	o.item_selected.connect(cb)
	row.add_child(o)
	return o


func _button(parent: Control, text_value: String, cb: Callable) -> void:
	var b: Button = Button.new()
	b.text = text_value
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	parent.add_child(b)


func set_value(id: String, value: float) -> void:
	var s: HSlider = sliders[id]
	s.value = value


func apply_value(id: String, value: float) -> void:
	var m: AliaSecondaryMotion = lab.presentation.secondary
	match id:
		"intensity":
			m.intensity = value
		"elasticity":
			m.elasticity = value
		"damping":
			m.damping = value
		"chest_damping":
			m.chest_damping = value
		"wind":
			m.wind = Vector2(value, 0.0)
			lab.compare_presentation.secondary.wind = m.wind
		"breath":
			m.breathing.intensity = value
		"speed":
			lab.set_custom_speed(value)
		_:
			m.group_gain[id] = value


func reset_values() -> void:
	for id: String in SLIDERS.keys():
		set_value(id, float(SLIDERS[id][4]))
	enabled_toggle.button_pressed = true
	breath_option.select(0)
	lab.presentation.secondary.breathing.forced = ""


## Refleja cambios hechos con el teclado.
func sync() -> void:
	_syncing = true
	compare_toggle.button_pressed = lab.before_after
	zoom_toggle.button_pressed = lab.zoomed
	enabled_toggle.button_pressed = lab.presentation.secondary.enabled
	(sliders["wind"] as HSlider).value = lab.presentation.secondary.wind.x
	(sliders["speed"] as HSlider).value = lab.speed()
	_syncing = false
