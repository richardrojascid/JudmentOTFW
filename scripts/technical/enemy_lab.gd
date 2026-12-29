class_name EnemyLab
extends CombatLab

## Laboratorio de enemigos V0.1.3. Amplía CombatLab. Debug de desarrollo; apagado en comercial.

const ENEMY_IDS: PackedStringArray = [
	"condemned_soldier",
	"winged_devourer",
	"ruin_guardian",
	"wandering_soul",
	"abyss_herald",
	"training_dummy",
]

var _selected: int = 0
var _lab_enemy: EnemyBase
var _ai_label: Label


func _ready() -> void:
	super._ready()
	_ai_label = Label.new()
	_ai_label.name = "AiLabel"
	_ai_label.position = Vector2(8, 300)
	_ai_label.add_theme_font_size_override("font_size", 8)
	var ui := get_node_or_null("UI")
	if ui != null:
		ui.add_child(_ai_label)
	print("[EnemyLab] ,/. enemigo  G encuentro  R reinicio  H hitboxes")


func _unhandled_input(event: InputEvent) -> void:
	super._unhandled_input(event)
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		match key.physical_keycode:
			KEY_COMMA:
				_selected = posmod(_selected - 1, ENEMY_IDS.size())
				_spawn_selected()
			KEY_PERIOD:
				_selected = posmod(_selected + 1, ENEMY_IDS.size())
				_spawn_selected()
			KEY_G:
				_spawn_group()


func _process(delta: float) -> void:
	super._process(delta)
	_refresh_ai()


func _spawn_targets() -> void:
	if _spawned:
		return
	_spawned = true
	_spawn_selected()


func _spawn_selected() -> void:
	_clear_lab_enemies()
	var enemy_id := ENEMY_IDS[_selected]
	var pos := Vector2(280, 304)
	if enemy_id == "winged_devourer" or enemy_id == "wandering_soul":
		pos = Vector2(300, 180)
	_lab_enemy = EnemyFactory.spawn(enemy_id, world_root, pos, "enemy_lab")
	if _lab_enemy != null:
		var damageable := _lab_enemy.get_node_or_null("Damageable") as Damageable
		if damageable != null and not damageable.damaged.is_connected(_on_enemy_damaged):
			damageable.damaged.connect(_on_enemy_damaged)


func _spawn_group() -> void:
	_clear_lab_enemies()
	EnemyFactory.spawn("condemned_soldier", world_root, Vector2(240, 304), "lab_group_a")
	EnemyFactory.spawn("winged_devourer", world_root, Vector2(340, 170), "lab_group_b")
	EnemyFactory.spawn("wandering_soul", world_root, Vector2(420, 180), "lab_group_c")


func _clear_lab_enemies() -> void:
	for node in get_tree().get_nodes_in_group("enemies"):
		if node != null and is_instance_valid(node):
			node.queue_free()
	_lab_enemy = null


func _refresh_ai() -> void:
	if _ai_label == null:
		return
	var enemy_id := ENEMY_IDS[_selected]
	var state := "?"
	var hp := "?"
	var pattern := "?"
	if _lab_enemy != null and is_instance_valid(_lab_enemy):
		state = _lab_enemy.get_ai_state_name()
		if _lab_enemy.health != null:
			hp = "%d/%d" % [_lab_enemy.health.current_health, _lab_enemy.health.max_health]
		if _lab_enemy.stats != null:
			pattern = ",".join(_lab_enemy.stats.patterns)
	_ai_label.text = "EnemyLab %s  IA:%s  HP:%s  patrones:%s  hitboxes:%s" % [
		enemy_id, state, hp, pattern, "on" if _show_hitboxes else "off"
	]
