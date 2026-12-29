class_name GameHud
extends CanvasLayer

@onready var health_bar: ProgressBar = $Root/Margin/VBox/HealthRow/HealthBar
@onready var health_label: Label = $Root/Margin/VBox/HealthRow/HealthLabel
@onready var souls_label: Label = $Root/Margin/VBox/SoulsLabel
@onready var relic_label: Label = $Root/Margin/VBox/RelicLabel
@onready var energy_bar: ProgressBar = $Root/Margin/VBox/EnergyRow/EnergyBar
@onready var energy_label: Label = $Root/Margin/VBox/EnergyRow/EnergyLabel
@onready var pause_menu: Control = $PauseMenu


func _ready() -> void:
	layer = 10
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


func _update_relics() -> void:
	if relic_label == null:
		return
	var save := SaveManager.read_save(0)
	var count := save.collected_relics.size()
	relic_label.text = LocalizationService.t("hud.relics") % count
