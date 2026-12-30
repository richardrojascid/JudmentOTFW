class_name PauseMenu
extends Control

@onready var profile_option: OptionButton = $Panel/VBox/ProfileOption
@onready var locale_option: OptionButton = $Panel/VBox/LocaleOption
@onready var flash_toggle: CheckButton = $Panel/VBox/FlashToggle
@onready var shake_toggle: CheckButton = $Panel/VBox/ShakeToggle
var secondary_option: OptionButton
const SECONDARY_IDS: Array[String] = ["full", "reduced", "off"]


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	$Panel/VBox/ResumeButton.pressed.connect(_on_resume)
	$Panel/VBox/RestartButton.pressed.connect(_on_restart)
	$Panel/VBox/QuitButton.pressed.connect(_on_quit)
	_populate_options()


func _populate_options() -> void:
	if profile_option != null:
		profile_option.clear()
		for id in ["low", "medium", "high"]:
			profile_option.add_item(LocalizationService.t("graphics.%s" % id), profile_option.item_count)
		var idx := ["low", "medium", "high"].find(SettingsManager.current_profile_id)
		if idx >= 0:
			profile_option.select(idx)
		profile_option.item_selected.connect(_on_profile_selected)
	if locale_option != null:
		locale_option.clear()
		locale_option.add_item("Español", 0)
		locale_option.add_item("English", 1)
		locale_option.select(0 if LocalizationService.current_locale == "es" else 1)
		locale_option.item_selected.connect(_on_locale_selected)
	if flash_toggle != null:
		flash_toggle.text = LocalizationService.t("settings.reduce_flashes")
		flash_toggle.button_pressed = SettingsManager.reduce_flashes
		flash_toggle.toggled.connect(_on_flash_toggled)
	if shake_toggle != null:
		shake_toggle.text = LocalizationService.t("settings.reduce_shake")
		shake_toggle.button_pressed = SettingsManager.reduce_camera_shake
		shake_toggle.toggled.connect(_on_shake_toggled)
		secondary_option = OptionButton.new()
		secondary_option.name = "SecondaryOption"
		for id: String in SECONDARY_IDS:
			secondary_option.add_item(LocalizationService.t("settings.secondary_%s" % id))
		secondary_option.select(maxi(SECONDARY_IDS.find(SettingsManager.secondary_motion_level), 0))
		secondary_option.item_selected.connect(func(index: int) -> void: SettingsManager.set_secondary_motion_level(SECONDARY_IDS[index]))
		shake_toggle.get_parent().add_child(secondary_option)
		shake_toggle.get_parent().move_child(secondary_option, shake_toggle.get_index() + 1)


func _on_resume() -> void:
	visible = false
	get_tree().paused = false


func _on_restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_quit() -> void:
	get_tree().quit()


func _on_profile_selected(index: int) -> void:
	var ids := ["low", "medium", "high"]
	if index >= 0 and index < ids.size():
		SettingsManager.apply_profile(ids[index])


func _on_locale_selected(index: int) -> void:
	LocalizationService.set_locale("es" if index == 0 else "en")


func _on_flash_toggled(pressed: bool) -> void:
	SettingsManager.set_reduce_flashes(pressed)


func _on_shake_toggled(pressed: bool) -> void:
	SettingsManager.set_reduce_camera_shake(pressed)
