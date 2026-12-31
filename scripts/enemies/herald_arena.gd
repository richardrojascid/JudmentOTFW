class_name HeraldArena
extends Node2D

## Arena del Heraldo: se activa al entrar, muestra barra, se desactiva al morir y se reinicia.

signal arena_activated
signal arena_deactivated

@export var herald_position: Vector2 = Vector2(1888, 304)
@export var arena_left: float = 1760.0
@export var arena_right: float = 2016.0
## Inicio del alejamiento, antes del umbral. Permite retroceder.
@export var approach_left: float = 1648.0
@export var checkpoint_position: Vector2 = Vector2(1672, 312)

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
## Motivo del estado actual, para depuración.
var status_reason: String = "esperando entrada"
var attempts: int = 0
var _waiting_respawn: float = 0.0
var _notice_shown: bool = false
var _notice: Label
## Enemigos normales apartados mientras el combate del Heraldo está bloqueado.
var _held_enemies: Array[EnemyBase] = []
## Margen hacia dentro para que el muro no nazca encima de ALIA.
const ENTRY_MARGIN: float = 12.0
const SPAWN_KEY: String = "herald_arena"
## Tramo quieto antes de la arena: los soldados no cruzan este límite.
const QUIET_STRETCH_X: float = 1600.0


func _ready() -> void:
	add_to_group("herald_arena")
	_profile = BossFightProfile.for_id("abyss_herald")
	_build_walls()
	_build_hud()
	call_deferred("_restore_unclaimed_reward")
	if EventBus != null:
		EventBus.player_died.connect(_on_player_died)
		EventBus.player_respawned.connect(_on_player_respawned)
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
		_release_normal_enemies()
		status_reason = "derrotado en este guardado"
		if _defeat_showing and _layer != null:
			_layer.visible = true
		elif inside and not _notice_shown:
			_show_defeated_notice()
		if not inside:
			_notice_shown = false
			if _notice != null:
				_notice.visible = false
		return
	if _notice != null:
		_notice.visible = false
	if _waiting_respawn > 0.0:
		_waiting_respawn -= _delta
		status_reason = "esperando reaparición de ALIA"
		return
	if active and not has_herald():
		# Red de seguridad: una arena activa nunca se queda sin jefe.
		print("[HeraldArena] jefe ausente con la arena activa; se restablece")
		herald = null
		if inside:
			_spawn_herald()
			status_reason = "recreado por ausencia"
		else:
			deactivate()
	if not active:
		_update_approach(player)
		status_reason = "esperando entrada"
		if player.global_position.x >= arena_left + ENTRY_MARGIN and player.global_position.x <= arena_right:
			# El Heraldo aparece al entrar; los muros esperan a que el encuadre sea correcto.
			if not has_herald():
				_spawn_herald()
			if _framing_ready():
				activate()
		elif player.global_position.x >= approach_left and player.global_position.x < arena_left + ENTRY_MARGIN:
			status_reason = "aproximación"
			# Antes del bloqueo se puede retroceder: el Heraldo aún no debe quedarse en la arena.
			if has_herald():
				_free_heralds()
		elif has_herald() and player.global_position.x < arena_left:
			_free_heralds()
	_sync_bar_visibility(inside)
	_refresh_bar()
	# El tramo de aproximación y el recinto bloqueado quedan sin enemigos normales.
	# El encuentro anterior sigue en la sala y reaparece al retroceder.
	if (active and inside) or player.global_position.x >= approach_left:
		_hold_normal_enemies()
	else:
		_release_normal_enemies()
		_keep_quiet_stretch()


func activate() -> void:
	if _herald_already_defeated():
		return
	if active:
		return
	active = true
	attempts += 1
	status_reason = "combate en curso"
	var player: Node2D = get_tree().get_first_node_in_group("alia_marker") as Node2D
	if player != null and _player_inside_arena():
		player.global_position.x = clampf(player.global_position.x, arena_left + ENTRY_MARGIN, arena_right - ENTRY_MARGIN)
	_set_walls(true)
	_spawn_herald()
	if _name_label != null:
		_name_label.text = LocalizationService.t("bestiary.herald.name")
	_refresh_bar()
	CombatFeedback.request_camera_shake(2.0, 0.4)
	CombatFeedback.play_sfx("boss_entrance", 0.0)
	if _layer != null:
		_layer.visible = _player_inside_arena()
	_show_banner(LocalizationService.t(_profile.entrance_title_key), _profile.entrance_sec)
	var camera := get_tree().get_first_node_in_group("follow_camera") as FollowCamera
	if camera != null:
		camera.set_arena_frame(Rect2(arena_left, 132.0, arena_right - arena_left, 208.0))
		camera.begin_combat()
	arena_activated.emit()
	EventBus.herald_arena_changed.emit(true)


func deactivate() -> void:
	active = false
	_release_normal_enemies()
	_set_walls(false)
	if _layer != null and not _defeat_showing:
		_layer.visible = false
	arena_deactivated.emit()
	EventBus.herald_arena_changed.emit(false)
	var camera := get_tree().get_first_node_in_group("follow_camera") as FollowCamera
	if camera != null:
		if camera.current_framing() == &"boss":
			camera.exit_framing()
		if not _herald_already_defeated():
			camera.begin_return()


func reset_arena() -> void:
	_defeat_showing = false
	if _banner != null:
		_banner.visible = false
	_free_heralds()
	var pool := get_tree().get_first_node_in_group("enemy_projectile_pool") as EnemyProjectilePool
	if pool != null:
		pool.reset_all()
	if active:
		_spawn_herald()
		_refresh_bar()
	else:
		deactivate()


func has_herald() -> bool:
	return herald != null and is_instance_valid(herald) and not herald.is_queued_for_deletion() and not herald.is_dead()


func herald_count() -> int:
	var count: int = 0
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var enemy: EnemyBase = node as EnemyBase
		if enemy != null and enemy.spawn_key == SPAWN_KEY and not enemy.is_queued_for_deletion() and not enemy.is_dead():
			count += 1
	return count


func debug_status() -> String:
	var state: String = herald.get_ai_state_name() if has_herald() else "-"
	return "Heraldo: %d inst. %s | %s | intento %d" % [herald_count(), state, status_reason, attempts]


func _free_heralds() -> void:
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var enemy: EnemyBase = node as EnemyBase
		if enemy != null and enemy.spawn_key == SPAWN_KEY:
			enemy.combat.interrupt()
			enemy.queue_free()
	if herald != null and is_instance_valid(herald):
		herald.queue_free()
	herald = null
	for node: Node in get_tree().get_nodes_in_group("boss_hazards"):
		node.queue_free()


func _spawn_herald() -> void:
	if has_herald():
		return
	_free_heralds()
	var parent := get_parent()
	if parent == null:
		parent = self
	herald = EnemyFactory.spawn("abyss_herald", parent, herald_position, SPAWN_KEY)
	if herald != null and herald.health != null:
		herald.health.health_changed.connect(_on_herald_health)
		herald.combat.arena_bounds = Vector2(arena_left, arena_right)
		# La barra superior ya muestra el nombre.
		var label: CanvasItem = herald.get_node_or_null("NameLabel") as CanvasItem
		if label != null:
			label.visible = false


func _build_walls() -> void:
	_left_wall = _make_wall(Vector2(arena_left, 60))
	_right_wall = _make_wall(Vector2(arena_right, 60))
	_set_walls(false)


func _make_wall(pos: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.global_position = pos
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(12, 560)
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
	_name_label.position = Vector2(260, 36)
	_name_label.size = Vector2(240, 12)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.add_theme_constant_override("outline_size", 4)
	_name_label.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.05))
	_name_label.add_theme_font_size_override("font_size", 10)
	_name_label.add_theme_color_override("font_color", Color(0.95, 0.78, 0.55, 1))
	_name_label.text = LocalizationService.t("bestiary.herald.name")
	_layer.add_child(_name_label)
	_health_bar = ProgressBar.new()
	_health_bar.add_theme_font_size_override("font_size", 1)
	_health_bar.position = Vector2(260, 52)
	_health_bar.custom_minimum_size = Vector2(240, 8)
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = Color(0.72, 0.14, 0.2)
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = Color(0.08, 0.04, 0.08, 0.85)
	back.border_color = Color(0.75, 0.6, 0.4)
	back.set_border_width_all(1)
	_health_bar.add_theme_stylebox_override("fill", fill)
	_health_bar.add_theme_stylebox_override("background", back)
	_health_bar.max_value = 140
	_health_bar.value = 140
	_health_bar.show_percentage = false
	_layer.add_child(_health_bar)
	_health_bar.set_deferred("size", Vector2(240, 8))
	_banner = Label.new()
	_banner.position = Vector2(170, 96)
	_banner.size = Vector2(300, 20)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_constant_override("outline_size", 5)
	_banner.add_theme_color_override("font_outline_color", Color(0.1, 0.02, 0.05))
	_banner.add_theme_font_size_override("font_size", 14)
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
	# Solo cuenta la muerte del Heraldo de esta arena.
	if herald == null or not is_instance_valid(herald) or not herald.is_dead():
		return
	status_reason = "derrotado en este guardado"
	var save := SaveManager.read_save(0)
	save.herald_defeated = true
	SaveManager.write_save(save)
	_herald_defeated_cached = true
	_herald_flag_loaded = true
	_defeat_showing = true
	active = false
	_release_normal_enemies()
	_set_walls(false)
	if _layer != null:
		_layer.visible = true
	if _health_bar != null:
		_health_bar.value = 0
	_show_banner(LocalizationService.t(_profile.defeat_title_key), _profile.defeat_sec)
	arena_deactivated.emit()
	EventBus.herald_arena_changed.emit(false)
	var camera := get_tree().get_first_node_in_group("follow_camera") as FollowCamera
	if camera != null:
		camera.begin_victory()
	_mark_crystal_pending()
	call_deferred("_spawn_crystal_if_needed")
	get_tree().create_timer(_profile.defeat_sec).timeout.connect(_finish_defeat_presentation, CONNECT_ONE_SHOT)


func _finish_defeat_presentation() -> void:
	if not _defeat_showing:
		return
	_defeat_showing = false
	_notice_shown = true
	herald = null
	if _banner != null:
		_banner.visible = false
	if _layer != null:
		_layer.visible = false


func _on_player_died() -> void:
	_waiting_respawn = 2.0
	# La muerte llega desde la señal de impacto; reiniciar aquí cambia shapes en el flush.
	call_deferred("_reset_after_player_death")


func _reset_after_player_death() -> void:
	if _herald_already_defeated():
		deactivate()
		return
	# El intento termina aquí. La próxima entrada repite la presentación con la vida llena.
	active = false
	reset_arena()


func _on_player_respawned() -> void:
	_waiting_respawn = 0.0


## Desarrollo: borra solo la derrota del Heraldo y lleva a ALIA a la entrada de la arena.
func dev_replay() -> void:
	var save: SaveGameData = SaveManager.read_save(0)
	save.herald_defeated = false
	save.boss_defeated = save.crystal_collected
	if not save.crystal_collected:
		save.crystal_pending = false
	var kept: PackedStringArray = PackedStringArray()
	for key: String in save.defeated_spawn_keys:
		if key != SPAWN_KEY:
			kept.append(key)
	save.defeated_spawn_keys = kept
	SaveManager.write_save(save, true)
	_herald_flag_loaded = false
	_waiting_respawn = 0.0
	active = false
	reset_arena()
	for node: Node in get_tree().get_nodes_in_group("boss_reward"):
		node.get_parent().remove_child(node)
		node.queue_free()
	var crystal: Node = get_parent().get_node_or_null("AbyssFireCrystal")
	if crystal != null and not SaveManager.read_save(0).crystal_collected:
		crystal.queue_free()
	var soul: Node = get_parent().get_node_or_null("JudgmentSoulEncounter")
	if soul != null:
		get_parent().remove_child(soul)
		soul.queue_free()
	var player: AliaMarker = get_tree().get_first_node_in_group("alia_marker") as AliaMarker
	if player != null:
		player.global_position = Vector2(arena_left + 24.0, 316.0)
		player.velocity = Vector2.ZERO
		player.health.reset_health()
		player.clear_reaction()
		player.combat.reset_combat()
		player.set("_facing", 1.0)
		get_tree().call_group("follow_camera", "snap_to_target")
	activate()


func _show_defeated_notice() -> void:
	_notice_shown = true
	if _notice == null:
		var layer: CanvasLayer = CanvasLayer.new()
		layer.layer = 12
		add_child(layer)
		_notice = Label.new()
		_notice.name = "DefeatedNotice"
		_notice.position = Vector2(230, 60)
		_notice.size = Vector2(300, 30)
		_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_notice.add_theme_font_size_override("font_size", 9)
		_notice.add_theme_color_override("font_color", Color(1.0, 0.86, 0.6))
		_notice.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.05))
		_notice.add_theme_constant_override("outline_size", 4)
		layer.add_child(_notice)
	_notice.text = LocalizationService.t("boss.herald.already_defeated")
	if App.dev_unlock_all_abilities():
		_notice.text += "\n" + LocalizationService.t("boss.herald.replay_hint")
	_notice.visible = true


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_F10 and App.dev_unlock_all_abilities():
		var player: AliaMarker = get_tree().get_first_node_in_group("alia_marker") as AliaMarker
		if player != null and player.get_move_state_name() != "DEAD":
			dev_replay()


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


func _camera() -> FollowCamera:
	return get_tree().get_first_node_in_group("follow_camera") as FollowCamera


func _framing_ready() -> bool:
	var camera := _camera()
	if camera == null:
		return true
	return camera.arena_framing_ready()


func _update_approach(player: Node2D) -> void:
	var camera := _camera()
	if camera == null or player == null:
		return
	camera.set_arena_frame(Rect2(arena_left, 132.0, arena_right - arena_left, 208.0))
	if player.global_position.x >= approach_left and player.global_position.x <= arena_right:
		camera.begin_approach()
	elif player.global_position.x < approach_left - 24.0:
		camera.begin_return()


func arena_frame_rect() -> Rect2:
	return Rect2(arena_left, 132.0, arena_right - arena_left, 208.0)


## El combate bloqueado no mezcla soldados de la Costa. El encuentro anterior sigue en la sala.
func _hold_normal_enemies() -> void:
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as EnemyBase
		if enemy == null or enemy == herald or enemy.is_queued_for_deletion():
			continue
		if enemy.stats != null and enemy.stats.is_miniboss:
			continue
		if enemy.global_position.x > QUIET_STRETCH_X:
			enemy.global_position.x = QUIET_STRETCH_X
			enemy.velocity = Vector2.ZERO
		if enemy not in _held_enemies:
			_held_enemies.append(enemy)
			enemy.set_meta("arena_hold_layer", enemy.collision_layer)
			enemy.set_meta("arena_hold_mask", enemy.collision_mask)
			enemy.set_meta("arena_hold_physics", enemy.is_physics_processing())
			if enemy.attack_hitbox != null:
				enemy.set_meta("arena_hold_hit", enemy.attack_hitbox.monitoring)
		enemy.visible = false
		enemy.velocity = Vector2.ZERO
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy.collision_mask = 0
		if enemy.hurtbox != null:
			enemy.hurtbox.set_deferred("monitorable", false)
		if enemy.attack_hitbox != null:
			enemy.attack_hitbox.set_deferred("monitoring", false)


func _release_normal_enemies() -> void:
	if _held_enemies.is_empty():
		return
	for enemy: EnemyBase in _held_enemies:
		if enemy == null or not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			continue
		enemy.visible = true
		if enemy.has_meta("arena_hold_layer"):
			enemy.collision_layer = int(enemy.get_meta("arena_hold_layer"))
			enemy.collision_mask = int(enemy.get_meta("arena_hold_mask"))
			enemy.set_physics_process(bool(enemy.get_meta("arena_hold_physics")))
			enemy.remove_meta("arena_hold_layer")
			enemy.remove_meta("arena_hold_mask")
			enemy.remove_meta("arena_hold_physics")
		if enemy.hurtbox != null:
			enemy.hurtbox.set_deferred("monitorable", true)
		if enemy.attack_hitbox != null and enemy.has_meta("arena_hold_hit"):
			enemy.attack_hitbox.set_deferred("monitoring", bool(enemy.get_meta("arena_hold_hit")))
			enemy.remove_meta("arena_hold_hit")
	_held_enemies.clear()


## Antes de la arena, el último encuentro no entra en el tramo de aproximación.
func _keep_quiet_stretch() -> void:
	if _herald_already_defeated():
		return
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as EnemyBase
		if enemy == null or enemy == herald or enemy.is_queued_for_deletion():
			continue
		if enemy.stats != null and enemy.stats.is_miniboss:
			continue
		if enemy.global_position.x > QUIET_STRETCH_X:
			enemy.global_position.x = QUIET_STRETCH_X
			enemy.velocity.x = minf(enemy.velocity.x, 0.0)


func held_normal_enemy_count() -> int:
	var count: int = 0
	for enemy: EnemyBase in _held_enemies:
		if enemy != null and is_instance_valid(enemy) and not enemy.visible:
			count += 1
	return count


func _mark_crystal_pending() -> void:
	var save := SaveManager.read_save(0)
	save.herald_defeated = true
	save.boss_defeated = true
	if not save.crystal_collected:
		save.crystal_pending = true
	SaveManager.write_save(save)


func _spawn_crystal_if_needed() -> void:
	var save := SaveManager.read_save(0)
	if save.crystal_collected or not save.herald_defeated:
		return
	var parent := get_parent()
	if parent == null or parent.get_node_or_null("AbyssFireCrystal") != null:
		return
	var crystal := AbyssFireCrystal.new()
	crystal.name = "AbyssFireCrystal"
	crystal.global_position = herald_position + Vector2(-36, 0)
	parent.add_child(crystal)


func _restore_unclaimed_reward() -> void:
	_spawn_crystal_if_needed()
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
	pickup.set_meta("spawn_pos", herald_position + Vector2(40, 0))
	parent.add_child(pickup)
