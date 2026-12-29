class_name FpsOverlay
extends CanvasLayer

## Indicador de FPS para depuración. F3 lo muestra u oculta.

@onready var fps_label: Label = $Margin/FpsLabel

var _visible_debug: bool = true


func _ready() -> void:
	layer = 100
	_refresh_label()


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("debug_toggle"):
		_visible_debug = not _visible_debug
		visible = _visible_debug
		EventBus.debug_overlay_toggled.emit(_visible_debug)
	if _visible_debug:
		_refresh_label()


func _refresh_label() -> void:
	if fps_label == null:
		return
	fps_label.text = "%s: %d" % [LocalizationService.t("debug.fps"), Engine.get_frames_per_second()]
