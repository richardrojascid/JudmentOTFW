class_name GameHud
extends CanvasLayer

@onready var health_bar: ProgressBar = $Root/Margin/VBox/HealthRow/HealthBar
@onready var health_label: Label = $Root/Margin/VBox/HealthRow/HealthLabel
@onready var souls_label: Label = $Root/Margin/VBox/SoulsLabel
@onready var relic_label: Label = $Root/Margin/VBox/RelicLabel
@onready var energy_bar: ProgressBar = $Root/Margin/VBox/EnergyRow/EnergyBar
@onready var energy_label: Label = $Root/Margin/VBox/EnergyRow/EnergyLabel
@onready var pause_menu: Control = $PauseMenu

var judgment_label: Label
var judgment_bar: ProgressBar
var judgment_message: Label
var portrait: AliaPortrait
var backdrop: Panel
var weapon_label: Label
var weapon_icon: TextureRect


func _ready() -> void:
	layer = 10
	_build_judgment_hud()
	_build_portrait_layout()
	_build_weapon_hud()
	if AliaLoadout != null and not AliaLoadout.weapon_changed.is_connected(_on_weapon_changed):
		AliaLoadout.weapon_changed.connect(_on_weapon_changed)
		_on_weapon_changed(AliaLoadout.weapon_id)
	EventBus.player_damaged.connect(_on_player_damaged)
	EventBus.souls_changed.connect(_on_souls_changed)
	EventBus.relic_collected.connect(_on_relic_collected)
	EventBus.celestial_energy_changed.connect(_on_energy_changed)
	_refresh_all()
	var player := get_tree().get_first_node_in_group("alia_marker")
	if player != null:
		var health: HealthComponent = player.get_node_or_null("HealthComponent")
		if health != null:
			health.health_changed.connect(_on_health_changed)
		var energy: CelestialEnergy = player.get_node_or_null("CelestialEnergy")
		if energy != null:
			_on_energy_changed(energy.current_energy, energy.max_energy)
	if JudgmentSystem != null:
		if not JudgmentSystem.judgment_changed.is_connected(_on_judgment_changed):
			JudgmentSystem.judgment_changed.connect(_on_judgment_changed)
		if not JudgmentSystem.judgment_message.is_connected(_on_judgment_message):
			JudgmentSystem.judgment_message.connect(_on_judgment_message)
		_on_judgment_changed(JudgmentSystem.meter, JudgmentSystem.state)


## Retrato a la izquierda y barras compactas a su derecha. Conserva las rutas de los nodos.
func _build_portrait_layout() -> void:
	var root: Control = $Root
	var margin: MarginContainer = $Root/Margin
	var box: VBoxContainer = $Root/Margin/VBox
	add_to_group("game_hud")
	backdrop = Panel.new()
	backdrop.name = "Backdrop"
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.03, 0.07, 0.55)
	style.set_corner_radius_all(4)
	backdrop.add_theme_stylebox_override("panel", style)
	backdrop.position = Vector2(4, 4)
	root.add_child(backdrop)
	root.move_child(backdrop, 0)
	portrait = AliaPortrait.new()
	portrait.position = Vector2(8, 8)
	root.add_child(portrait)
	var player: AliaMarker = get_tree().get_first_node_in_group("alia_marker") as AliaMarker
	if player != null:
		portrait.bind(player)
	margin.offset_left = 66.0
	margin.offset_top = 7.0
	margin.offset_right = 212.0
	margin.offset_bottom = 7.0
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", -1)
	box.move_child(energy_bar.get_parent(), 1)
	box.move_child(judgment_label, 2)
	box.move_child(judgment_bar, 3)
	_style_bar(health_bar, Color(0.82, 0.2, 0.28), 7.0)
	_style_bar(energy_bar, Color(0.35, 0.62, 0.95), 5.0)
	_style_bar(judgment_bar, Color(0.8, 0.68, 0.42), 3.0)
	for label: Label in [health_label, energy_label]:
		label.custom_minimum_size.x = 50.0
	for node: Node in box.find_children("*", "Label", true, false):
		var label: Label = node as Label
		label.add_theme_constant_override("outline_size", 3)
		label.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05, 0.95))
	margin.resized.connect(_fit_backdrop)
	_fit_backdrop.call_deferred()


func _style_bar(bar: ProgressBar, color: Color, height: float) -> void:
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(1)
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = Color(0.12, 0.1, 0.15, 0.9)
	back.border_color = Color(0.55, 0.47, 0.38, 0.8)
	back.set_border_width_all(1)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", back)
	bar.add_theme_font_size_override("font_size", 1)
	bar.custom_minimum_size = Vector2(90, height)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _fit_backdrop() -> void:
	var margin: Control = $Root/Margin
	margin.size.y = 0.0
	backdrop.size = Vector2(margin.position.x + margin.size.x, maxf(margin.position.y + margin.size.y, 60.0)) - Vector2(0, 1)


## Zona de pantalla ocupada por el HUD.
func occupied_rect() -> Rect2:
	return Rect2(backdrop.position, backdrop.size)


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("pause"):
		_toggle_pause()


func _toggle_pause() -> void:
	if pause_menu == null:
		return
	pause_menu.visible = not pause_menu.visible
	get_tree().paused = pause_menu.visible


func _on_health_changed(current: int, maximum: int) -> void:
	_update_health(current, maximum)


func _on_player_damaged(_amount: int, current: int) -> void:
	var player := get_tree().get_first_node_in_group("alia_marker")
	var max_hp := 100
	if player != null:
		var health: HealthComponent = player.get_node_or_null("HealthComponent")
		if health != null:
			max_hp = health.max_health
	_update_health(current, max_hp)


func _on_souls_changed(total: int) -> void:
	if souls_label != null:
		souls_label.text = LocalizationService.t("hud.souls") % total


func _on_relic_collected(_id: String) -> void:
	_update_relics()


func _on_energy_changed(current: float, maximum: float) -> void:
	if energy_bar != null:
		energy_bar.max_value = maximum
		energy_bar.value = current
	if energy_label != null:
		energy_label.text = LocalizationService.t("hud.energy") % int(current)


func _refresh_all() -> void:
	var player := get_tree().get_first_node_in_group("alia_marker")
	if player != null:
		var health: HealthComponent = player.get_node_or_null("HealthComponent")
		if health != null:
			_update_health(health.current_health, health.max_health)
	var save := SaveManager.read_save(0)
	_on_souls_changed(save.collected_souls)
	_update_relics()


func _update_health(current: int, maximum: int) -> void:
	if health_bar != null:
		health_bar.max_value = maximum
		health_bar.value = current
	if health_label != null:
		health_label.text = "%d / %d" % [current, maximum]


func _build_weapon_hud() -> void:
	var root: Control = $Root
	weapon_icon = TextureRect.new()
	weapon_icon.name = "WeaponIcon"
	weapon_icon.position = Vector2(8, 112)
	weapon_icon.size = Vector2(24, 24)
	weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	weapon_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(weapon_icon)
	weapon_label = Label.new()
	weapon_label.name = "WeaponLabel"
	weapon_label.position = Vector2(36, 118)
	weapon_label.add_theme_font_size_override("font_size", 8)
	weapon_label.add_theme_color_override("font_color", Color(0.86, 0.9, 0.95, 1))
	weapon_label.add_theme_constant_override("outline_size", 3)
	root.add_child(weapon_label)


func _on_weapon_changed(_weapon_id: String) -> void:
	if AliaLoadout == null:
		return
	if weapon_label != null:
		weapon_label.text = AliaLoadout.display_name()
	if weapon_icon != null and ResourceLoader.exists(AliaLoadout.icon_path()):
		weapon_icon.texture = load(AliaLoadout.icon_path()) as Texture2D


func _build_judgment_hud() -> void:
	var box := get_node_or_null("Root/Margin/VBox") as VBoxContainer
	var margin := get_node_or_null("Root/Margin") as MarginContainer
	if margin != null:
		margin.offset_bottom = 128.0
	if box == null:
		return
	judgment_label = Label.new()
	judgment_label.name = "JudgmentLabel"
	judgment_label.add_theme_font_size_override("font_size", 8)
	judgment_label.add_theme_color_override("font_color", Color(0.92, 0.86, 0.7, 1))
	box.add_child(judgment_label)
	judgment_bar = ProgressBar.new()
	judgment_bar.name = "JudgmentBar"
	judgment_bar.custom_minimum_size = Vector2(100, 8)
	judgment_bar.min_value = 0
	judgment_bar.max_value = 200
	judgment_bar.show_percentage = false
	box.add_child(judgment_bar)
	judgment_message = Label.new()
	judgment_message.name = "JudgmentMessage"
	judgment_message.add_theme_font_size_override("font_size", 8)
	judgment_message.add_theme_color_override("font_color", Color(1.0, 0.9, 0.65, 1))
	judgment_message.visible = false
	box.add_child(judgment_message)


func _on_judgment_changed(value: int, state: String) -> void:
	if judgment_label != null:
		judgment_label.text = "%s %d" % [_judgment_state_text(state), value]
	if judgment_bar != null and JudgmentSystem != null:
		judgment_bar.value = value - JudgmentSystem.config.meter_min


func _on_judgment_message(text: String) -> void:
	if judgment_message == null:
		return
	judgment_message.text = text
	judgment_message.visible = text != ""


func _judgment_state_text(state: String) -> String:
	match state:
		"expiacion":
			return LocalizationService.t("judgment.expiacion")
		"condena":
			return LocalizationService.t("judgment.condena")
		_:
			return LocalizationService.t("judgment.neutral")


func _update_relics() -> void:
	if relic_label == null:
		return
	var save := SaveManager.read_save(0)
	var count := save.collected_relics.size()
	relic_label.text = LocalizationService.t("hud.relics") % count
