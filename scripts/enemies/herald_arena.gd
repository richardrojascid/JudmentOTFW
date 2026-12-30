class_name HeraldArena
extends Node2D

## Arena del Heraldo: se activa al entrar, muestra barra, se desactiva al morir y se reinicia.

signal arena_activated
signal arena_deactivated

@export var herald_position: Vector2 = Vector2(1888, 304)
@export var arena_left: float = 1760.0
@export var arena_right: float = 2016.0

var herald: EnemyBase
var active: bool = false
var _left_wall: StaticBody2D
var _right_wall: StaticBody2D
var _health_bar: ProgressBar
var _name_label: Label
var _banner: Label
var _layer: CanvasLayer
var _herald_defeated_cached: bool = false
var _herald_flag_loaded: bool = false
var _profile: BossFightProfile
var _banner_left: float = 0.0
var _defeat_showing: bool = false


func _ready() -> void:
	add_to_group("herald_arena")
	_profile = BossFightProfile.for_id("abyss_herald")
	_build_walls()
	_build_hud()
	call_deferred("_restore_unclaimed_reward")
	if EventBus != null:
		EventBus.player_died.connect(_on_player_died)
		EventBus.herald_defeated.connect(_on_herald_defeated)
		EventBus.herald_phase_changed.connect(_on_phase_changed)
		if not EventBus.save_written.is_connected(_on_save_written):
			EventBus.save_written.connect(_on_save_written)


func _physics_process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("alia_marker") as Node2D
	if player == null:
		return
	var inside := player.global_position.x >= arena_left and player.global_position.x <= arena_right
	if _banner_left > 0.0:
		_banner_left = maxf(_banner_left - _delta, 0.0)
		if _banner_left <= 0.0 and _banner != null and not _defeat_showing:
			_banner.visible = false
	if _herald_already_defeated():
		if _defeat_showing and _layer != null:
			_layer.visible = true
		return
	if inside and not active:
		activate()
	_sync_bar_visibility(inside)
	_refresh_bar()


func activate() -> void:
	if _herald_already_defeated():
		return
	if active:
		return
	active = true
	_set_walls(true)
	_spawn_herald()
	if _layer != null:
		_layer.visible = _player_inside_arena()
	_show_banner(LocalizationService.t(_profile.entrance_title_key), _profile.entrance_sec)
	arena_activated.emit()
	EventBus.herald_arena_changed.emit(true)


func deactivate() -> void:
	active = false
	_set_walls(false)
	if _layer != null and not _defeat_showing:
		_layer.visible = false
	arena_deactivated.emit()
	EventBus.herald_arena_changed.emit(false)


func reset_arena() -> void:
	_defeat_showing = false
	if _banner != null:
		_banner.visible = false
	if herald != null and is_instance_valid(herald):
		herald.queue_free()
	herald = null
	var pool := get_tree().get_first_node_in_group("enemy_projectile_pool") as EnemyProjectilePool
	if pool != null:
		pool.reset_all()
	if active:
		_spawn_herald()
		_refresh_bar()
	else:
		deactivate()


func _spawn_herald() -> void:
	if herald != null and is_instance_valid(herald):
		return
	var parent := get_parent()
	if parent == null:
		parent = self
	herald = EnemyFactory.spawn("abyss_herald", parent, herald_position, "herald_arena")
	if herald != null and herald.health != null:
		herald.health.health_changed.connect(_on_herald_health)


func _build_walls() -> void:
	_left_wall = _make_wall(Vector2(arena_left, 260))
	_right_wall = _make_wall(Vector2(arena_right, 260))
	_set_walls(false)


func _make_wall(pos: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.global_position = pos
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(12, 120)
	shape.shape = rect
	body.add_child(shape)
	add_child(body)
	return body


func _set_walls(enabled: bool) -> void:
	for wall in [_left_wall, _right_wall]:
		if wall == null:
			continue
		wall.visible = enabled
		for child in wall.get_children():
			if child is CollisionShape2D:
				(child as CollisionShape2D).set_deferred("disabled", not enabled)


func _build_hud() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 12
	_layer.visible = false
	add_child(_layer)
	_name_label = Label.new()
	_name_label.position = Vector2(180, 18)
	_name_label.add_theme_font_size_override("font_size", 8)
	_name_label.add_theme_color_override("font_color", Color(0.95, 0.78, 0.55, 1))
	_name_label.text = LocalizationService.t("bestiary.herald.name")
	_layer.add_child(_name_label)
	_health_bar = ProgressBar.new()
	_health_bar.position = Vector2(180, 32)
	_health_bar.size = Vector2(280, 10)
	_health_bar.max_value = 140
	_health_bar.value = 140
	_health_bar.show_percentage = false
	_layer.add_child(_health_bar)
	_banner = Label.new()
	_banner.position = Vector2(150, 48)
	_banner.add_theme_font_size_override("font_size", 10)
	_banner.add_theme_color_override("font_color", Color(1.0, 0.82, 0.55, 1))
	_banner.visible = false
	_layer.add_child(_banner)


func _refresh_bar() -> void:
	if _health_bar == null:
		return
	if herald == null or not is_instance_valid(herald) or herald.health == null:
		return
	_health_bar.max_value = herald.health.max_health
	_health_bar.value = herald.health.current_health


func _on_herald_health(_current: int, _maximum: int) -> void:
	_refresh_bar()


func _on_herald_defeated(_pos: Vector2) -> void:
	var save := SaveManager.read_save(0)
	save.herald_defeated = true
	SaveManager.write_save(save)
	_herald_defeated_cached = true
	_herald_flag_loaded = true
	_defeat_showing = true
	active = false
	_set_walls(false)
	if _layer != null:
		_layer.visible = true
	if _health_bar != null:
		_health_bar.value = 0
	_show_banner(LocalizationService.t(_profile.defeat_title_key), _profile.defeat_sec)
	arena_deactivated.emit()
	EventBus.herald_arena_changed.emit(false)
	get_tree().create_timer(_profile.defeat_sec).timeout.connect(_finish_defeat_presentation, CONNECT_ONE_SHOT)


func _finish_defeat_presentation() -> void:
	_defeat_showing = false
	herald = null
	if _banner != null:
		_banner.visible = false
	if _layer != null:
		_layer.visible = false


func _on_player_died() -> void:
	# La muerte llega desde la señal de impacto; reiniciar aquí cambia shapes en el flush.
	call_deferred("_reset_after_player_death")


func _reset_after_player_death() -> void:
	if _herald_already_defeated():
		deactivate()
		return
	reset_arena()


func _player_inside_arena() -> bool:
	var player := get_tree().get_first_node_in_group("alia_marker") as Node2D
	if player == null:
		return false
	return player.global_position.x >= arena_left and player.global_position.x <= arena_right


func _sync_bar_visibility(inside: bool) -> void:
	if _layer == null:
		return
	_layer.visible = active and inside and not _herald_already_defeated()


func _on_save_written(_slot: int, _version: int) -> void:
	_herald_flag_loaded = false


func _herald_already_defeated() -> bool:
	if not _herald_flag_loaded:
		_herald_defeated_cached = SaveManager.read_save(0).herald_defeated
		_herald_flag_loaded = true
	return _herald_defeated_cached


func _on_phase_changed(phase: int) -> void:
	if _name_label != null and phase >= 2:
		_name_label.text = "%s — II" % LocalizationService.t("bestiary.herald.name")
	if phase >= 2:
		_show_banner(LocalizationService.t(_profile.phase2_title_key), 1.0)


func _show_banner(text: String, duration: float) -> void:
	if _banner == null:
		return
	_banner.text = text
	_banner.visible = true
	_banner_left = duration
	if _layer != null:
		_layer.visible = true


func _restore_unclaimed_reward() -> void:
	if not _herald_already_defeated():
		return
	var save := SaveManager.read_save(0)
	if _profile.special_reward_id in save.collected_relics:
		return
	var parent := get_parent()
	if parent == null:
		return
	if parent.get_node_or_null("BossRewardPickup") != null:
		return
	var pickup := BossRewardPickup.new()
	pickup.name = "BossRewardPickup"
	pickup.reward_id = _profile.special_reward_id
	pickup.name_key = _profile.reward_name_key
	pickup.set_meta("spawn_pos", herald_position + Vector2(18, 0))
	parent.add_child(pickup)
