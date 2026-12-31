class_name AliaPortrait
extends Control

## Retrato del HUD. Reutiliza los recortes de la referencia original sin alterarlos.

const CONFIG_PATH: String = "res://data/presentation/alia_expression_config.tres"
const SIZE: float = 52.0
const FRAMES: Dictionary = {
	"neutral": Color(0.78, 0.66, 0.45),
	"surprised": Color(0.6, 0.82, 1.0),
	"hurt_angry": Color(0.95, 0.3, 0.3),
	"attack_rage": Color(1.0, 0.62, 0.25),
	"victory_smile": Color(1.0, 0.9, 0.55),
}

var controller: AliaExpressionController
var front: TextureRect
var back: TextureRect
var _tween: Tween
var _player: AliaMarker
var _frame: StyleBoxFlat


func _init() -> void:
	name = "AliaPortrait"
	custom_minimum_size = Vector2(SIZE, SIZE)
	size = Vector2(SIZE, SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	controller = AliaExpressionController.new(load(CONFIG_PATH) as AliaExpressionConfig)
	controller.changed.connect(_on_changed)
	_frame = StyleBoxFlat.new()
	_frame.bg_color = Color(0.06, 0.04, 0.08, 0.95)
	_frame.set_border_width_all(2)
	_frame.set_corner_radius_all(3)
	_frame.border_color = FRAMES["neutral"]
	back = _layer("Back")
	front = _layer("Front")
	front.texture = CombatAssetCatalog.portrait("neutral")


func _layer(id: String) -> TextureRect:
	var rect: TextureRect = TextureRect.new()
	rect.name = id
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.position = Vector2(2, 2)
	rect.size = Vector2(SIZE - 4, SIZE - 4)
	add_child(rect)
	return rect


func bind(player: AliaMarker) -> void:
	_player = player
	EventBus.combat_impact.connect(_on_impact)
	EventBus.player_damaged.connect(_on_damaged)
	EventBus.player_died.connect(_on_died)
	EventBus.player_respawned.connect(_on_respawned)
	EventBus.enemy_killed_by_player.connect(_on_kill)
	EventBus.enemy_telegraphed.connect(_on_threat)
	if player.combat != null:
		player.combat.attack_started.connect(_on_attack)
	if player.health != null:
		player.health.health_changed.connect(_on_health)
		_on_health(player.health.current_health, player.health.max_health)


func _process(delta: float) -> void:
	controller.tick(delta)


func _on_impact(_target: Node2D, hitbox: HitboxComponent, outcome: StringName, _amount: int, _at: Vector2) -> void:
	if hitbox.team == &"player" and outcome == &"hit":
		controller.trigger("attack_rage")


func _on_damaged(amount: int, _health: int) -> void:
	if amount > 0:
		controller.trigger("hurt_angry")


func _on_died() -> void:
	controller.set_dead(true)
	_refresh_tint()


func _on_respawned() -> void:
	controller.set_dead(false)
	_refresh_tint()


func _on_kill(_pos: Vector2, _id: String) -> void:
	controller.trigger("victory_smile")


func _on_attack(kind: StringName) -> void:
	if kind != &"dodge":
		controller.trigger("attack_rage")


func _on_threat(pos: Vector2, boss: bool) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	var radius: float = controller.config.boss_threat_radius if boss else controller.config.threat_radius
	if pos.distance_to(_player.global_position) <= radius:
		controller.trigger("surprised")


func _on_health(current: int, maximum: int) -> void:
	controller.set_health(float(current) / float(maxi(maximum, 1)))
	_refresh_tint()


func _refresh_tint() -> void:
	modulate = Color(0.55, 0.5, 0.55) if controller.dead else Color.WHITE
	_frame.border_color = Color(0.9, 0.15, 0.2) if controller.critical else FRAMES[controller.current]
	queue_redraw()


func _on_changed(expression: String) -> void:
	var tex: Texture2D = CombatAssetCatalog.portrait(expression)
	if tex == null:
		return
	back.texture = front.texture
	front.texture = tex
	if _tween != null:
		_tween.kill()
	if is_inside_tree() and controller.config.crossfade_sec > 0.0:
		front.modulate.a = 0.0
		_tween = create_tween()
		_tween.tween_property(front, "modulate:a", 1.0, controller.config.crossfade_sec)
	else:
		front.modulate.a = 1.0
	_refresh_tint()


func _draw() -> void:
	draw_style_box(_frame, Rect2(Vector2.ZERO, size))
