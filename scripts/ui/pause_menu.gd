class_name PauseMenu
extends Control

@onready var profile_option: OptionButton = $Panel/VBox/ProfileOption
@onready var locale_option: OptionButton = $Panel/VBox/LocaleOption
@onready var flash_toggle: CheckButton = $Panel/VBox/FlashToggle
@onready var shake_toggle: CheckButton = $Panel/VBox/ShakeToggle
var secondary_option: OptionButton
var numbers_toggle: CheckButton
var motion_toggle: CheckButton
var parallax_toggle: CheckButton
var weapon_option: OptionButton
var outfit_option: OptionButton
var dev_panel: PanelContainer
var replay_button: Button
var new_game_button: Button
var _confirm_new_game: bool = false
const SECONDARY_IDS: Array[String] = ["full", "reduced", "off"]


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	$Panel/VBox/ResumeButton.pressed.connect(_on_resume)
	$Panel/VBox/RestartButton.pressed.connect(_on_restart)
	$Panel/VBox/QuitButton.pressed.connect(_on_quit)
	_populate_options()
	if App.dev_unlock_all_abilities():
		_build_dev_panel.call_deferred()
	visibility_changed.connect(_reset_confirm)
	visibility_changed.connect(_refresh_loadout_options)


## Opciones de desarrollo en una columna aparte, para no desbordar el menú.
func _build_dev_panel() -> void:
	if not is_inside_tree():
		return
	var arena: HeraldArena = get_tree().get_first_node_in_group("herald_arena") as HeraldArena
	if arena == null:
		return
	dev_panel = PanelContainer.new()
	dev_panel.name = "DevPanel"
	var main: Control = get_node_or_null("Panel") as Control
	if main != null:
		main.anchor_left = 0.2
		main.anchor_right = 0.64
	dev_panel.anchor_left = 0.73
	dev_panel.anchor_right = 0.99
	dev_panel.anchor_top = 0.3
	add_child(dev_panel)
	var box: VBoxContainer = VBoxContainer.new()
	dev_panel.add_child(box)
	replay_button = _dev_button(box, "ReplayHeraldButton", "dev.replay_herald", _on_replay_herald)
	new_game_button = _dev_button(box, "NewGameButton", "dev.new_game", _on_new_game)


func _dev_button(box: Control, id: String, key: String, handler: Callable) -> Button:
	var button: Button = Button.new()
	button.name = id
	button.text = LocalizationService.t(key)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.add_theme_font_size_override("font_size", 10)
	button.pressed.connect(handler)
	box.add_child(button)
	return button


func _reset_confirm() -> void:
	_confirm_new_game = false
	if new_game_button != null:
		new_game_button.text = LocalizationService.t("dev.new_game")


func _refresh_loadout_options() -> void:
	if AliaLoadout == null or not visible:
		return
	if weapon_option != null:
		weapon_option.select(maxi(AliaLoadout.WEAPONS.find(AliaLoadout.weapon_id), 0))
	if outfit_option != null:
		outfit_option.select(maxi(AliaLoadout.OUTFITS.find(AliaLoadout.outfit_id), 0))


func _on_replay_herald() -> void:
	var arena: HeraldArena = get_tree().get_first_node_in_group("herald_arena") as HeraldArena
	_on_resume()
	if arena != null:
		arena.dev_replay()


## Primera pulsación pide confirmación; la segunda respalda el guardado y empieza de cero.
func _on_new_game() -> void:
	if not _confirm_new_game:
		_confirm_new_game = true
		new_game_button.text = LocalizationService.t("dev.new_game_confirm")
		return
	_reset_confirm()
	if SaveManager.start_new_game() == "error":
		return
	for node: Node in get_tree().get_nodes_in_group("room_save_controller"):
		node.set("saving_enabled", false)
	_on_resume()
	if get_tree().current_scene != null and get_tree().current_scene.scene_file_path == CostaApocalipsisSala01.SCENE_PATH:
		get_tree().reload_current_scene()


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
		numbers_toggle = CheckButton.new()
		numbers_toggle.name = "DamageNumbersToggle"
		numbers_toggle.text = LocalizationService.t("settings.damage_numbers")
		numbers_toggle.button_pressed = SettingsManager.show_damage_numbers
		numbers_toggle.toggled.connect(SettingsManager.set_show_damage_numbers)
		shake_toggle.get_parent().add_child(numbers_toggle)
		shake_toggle.get_parent().move_child(numbers_toggle, shake_toggle.get_index() + 1)
		motion_toggle = CheckButton.new()
		motion_toggle.name = "CameraMotionToggle"
		motion_toggle.text = LocalizationService.t("settings.reduce_camera_motion")
		motion_toggle.button_pressed = SettingsManager.reduce_camera_motion
		motion_toggle.toggled.connect(SettingsManager.set_reduce_camera_motion)
		shake_toggle.get_parent().add_child(motion_toggle)
		shake_toggle.get_parent().move_child(motion_toggle, shake_toggle.get_index() + 1)
		parallax_toggle = CheckButton.new()
		parallax_toggle.name = "ParallaxToggle"
		parallax_toggle.text = LocalizationService.t("settings.reduce_parallax")
		parallax_toggle.button_pressed = SettingsManager.reduce_parallax
		parallax_toggle.toggled.connect(SettingsManager.set_reduce_parallax)
		shake_toggle.get_parent().add_child(parallax_toggle)
		shake_toggle.get_parent().move_child(parallax_toggle, motion_toggle.get_index() + 1)
		weapon_option = OptionButton.new()
		weapon_option.name = "WeaponOption"
		for id: String in AliaLoadout.WEAPONS:
			weapon_option.add_item(LocalizationService.t("weapon.%s" % id))
		weapon_option.select(maxi(AliaLoadout.WEAPONS.find(AliaLoadout.weapon_id), 0))
		weapon_option.item_selected.connect(func(index: int) -> void: AliaLoadout.set_weapon(AliaLoadout.WEAPONS[index]))
		outfit_option = OptionButton.new()
		outfit_option.name = "OutfitOption"
		for id: String in AliaLoadout.OUTFITS:
			outfit_option.add_item(LocalizationService.t("outfit.%s" % id))
		outfit_option.select(maxi(AliaLoadout.OUTFITS.find(AliaLoadout.outfit_id), 0))
		outfit_option.item_selected.connect(func(index: int) -> void: AliaLoadout.set_outfit(AliaLoadout.OUTFITS[index]))
		var box: Control = locale_option.get_parent() as Control if locale_option != null else shake_toggle.get_parent() as Control
		box.add_child(weapon_option)
		box.add_child(outfit_option)
		if locale_option != null:
			box.move_child(weapon_option, locale_option.get_index() + 1)
			box.move_child(outfit_option, weapon_option.get_index() + 1)
		var panel: Control = $Panel
		panel.anchor_top = 0.02
		panel.anchor_bottom = 0.98
		panel.anchor_left = 0.22
		panel.anchor_right = 0.78
		($Panel/VBox as Control).add_theme_constant_override("separation", 2)
		for child: Node in $Panel/VBox.get_children():
			if child is Button:
				(child as Button).add_theme_font_size_override("font_size", 12)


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
