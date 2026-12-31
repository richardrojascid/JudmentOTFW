class_name EncounterDirector
extends Node

## Director de encuentros: zonas, grupos, oleadas limitadas, sueño por distancia y reaparición.

signal encounter_started(encounter_id: String)
signal encounter_cleared(encounter_id: String)

const CATALOG_PATH: String = "res://data/encounters/costa_encounters.json"
const WAKE_DISTANCE: float = 500.0

var world_root: Node2D
var _encounters: Array[Dictionary] = []
var _alive: Dictionary = {}
var _cleared: Dictionary = {}
var _wave_index: Dictionary = {}
var _defeated_keys: Dictionary = {}


func setup(root: Node2D) -> void:
	world_root = root
	add_to_group("encounter_director")
	_load_defeated_keys()
	_load_catalog()
	if EventBus != null and not EventBus.player_respawned.is_connected(_on_player_respawned):
		EventBus.player_respawned.connect(_on_player_respawned)


func start_all() -> void:
	for encounter in _encounters:
		_spawn_encounter(encounter, 0)


func spawn_manual(encounter_id: String) -> void:
	for encounter in _encounters:
		if str(encounter.get("id", "")) == encounter_id:
			_spawn_encounter(encounter, int(_wave_index.get(encounter_id, 0)))
			return


func restore_after_respawn() -> void:
	_clear_runtime_enemies()
	_cleared.clear()
	_wave_index.clear()
	_clear_regular_defeats()
	call_deferred("_start_all_after_clear")


func _start_all_after_clear() -> void:
	await get_tree().process_frame
	start_all()


func record_defeat(spawn_key: String) -> void:
	if spawn_key == "" or spawn_key.begins_with("herald"):
		return
	_defeated_keys[spawn_key] = true
	var save := SaveManager.read_save(0)
	if not save.defeated_spawn_keys.has(spawn_key):
		save.defeated_spawn_keys.append(spawn_key)
	SaveManager.write_save(save)


## Claves antiguas de la oleada final. El soldado pasó de x=1540 a x=1460 y el
## alma de x=1620 a x=1540; una partida guardada conserva la clave anterior.
const LEGACY_SPAWN_KEYS: Dictionary = {
	"limited_wave_condemned_soldier_1460": "limited_wave_condemned_soldier_1540",
	"limited_wave_condemned_soldier_1500": "limited_wave_condemned_soldier_1580",
	"limited_wave_wandering_soul_1540": "limited_wave_wandering_soul_1620",
}


func is_defeated(spawn_key: String) -> bool:
	if spawn_key == "":
		return false
	if _key_marked_defeated(spawn_key):
		return true
	var legacy: String = str(LEGACY_SPAWN_KEYS.get(spawn_key, ""))
	if legacy != "" and _key_marked_defeated(legacy):
		_defeated_keys[spawn_key] = true
		return true
	return false


func _key_marked_defeated(spawn_key: String) -> bool:
	if _defeated_keys.has(spawn_key):
		return true
	if SaveManager.read_save(0).defeated_spawn_keys.has(spawn_key):
		_defeated_keys[spawn_key] = true
		return true
	return false


func living_count() -> int:
	_prune()
	var count := 0
	for key in _alive.keys():
		count += (_alive[key] as Array).size()
	return count


func _process(_delta: float) -> void:
	_prune()
	_update_sleep()
	_advance_waves()


func _load_catalog() -> void:
	_encounters.clear()
	if not FileAccess.file_exists(CATALOG_PATH):
		return
	var file := FileAccess.open(CATALOG_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	var list: Array = data.get("encounters", [])
	for item in list:
		if typeof(item) == TYPE_DICTIONARY:
			_encounters.append(item)


func _spawn_encounter(encounter: Dictionary, wave: int) -> void:
	if world_root == null:
		return
	var encounter_id := str(encounter.get("id", "encounter"))
	if bool(_cleared.get(encounter_id, false)) and bool(encounter.get("persist_clear", false)):
		return
	var waves: Array = encounter.get("waves", [])
	if waves.is_empty():
		return
	var clamped := clampi(wave, 0, waves.size() - 1)
	var members: Array = waves[clamped]
	var spawned: Array = []
	for member in members:
		if typeof(member) != TYPE_DICTIONARY:
			continue
		var enemy_id := str(member.get("id", "condemned_soldier"))
		var pos := Vector2(float(member.get("x", 0.0)), float(member.get("y", 304.0)))
		var key := "%s_%s_%.0f" % [encounter_id, enemy_id, pos.x]
		var living := _enemy_with_key(key)
		if living != null:
			spawned.append(living)
			continue
		if is_defeated(key):
			continue
		var enemy := EnemyFactory.spawn(enemy_id, world_root, pos, key)
		if enemy != null:
			# Límites opcionales para mantener seguro un punto de aparición cercano.
			if member.has("patrol_min_x"):
				enemy.movement.patrol_min_x = float(member["patrol_min_x"])
			if member.has("zone_min_x"):
				enemy.sensors.zone_min_x = float(member["zone_min_x"])
			if member.has("zone_max_x"):
				enemy.sensors.zone_max_x = float(member["zone_max_x"])
			spawned.append(enemy)
	_alive[encounter_id] = spawned
	_wave_index[encounter_id] = clamped
	encounter_started.emit(encounter_id)


func _advance_waves() -> void:
	for encounter in _encounters:
		var encounter_id := str(encounter.get("id", ""))
		if not _alive.has(encounter_id):
			continue
		var living: Array = _alive[encounter_id]
		if not living.is_empty():
			continue
		var waves: Array = encounter.get("waves", [])
		var current := int(_wave_index.get(encounter_id, 0))
		if current + 1 < waves.size() and current + 1 < 3:
			_spawn_encounter(encounter, current + 1)
		elif not bool(_cleared.get(encounter_id, false)):
			_cleared[encounter_id] = true
			encounter_cleared.emit(encounter_id)


func _update_sleep() -> void:
	var player := get_tree().get_first_node_in_group("alia_marker") as Node2D
	if player == null:
		return
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as EnemyBase
		if enemy == null or enemy.stats == null or enemy.stats.is_miniboss:
			continue
		var far := enemy.global_position.distance_to(player.global_position) > WAKE_DISTANCE
		enemy.set_physics_process(not far)


func _prune() -> void:
	for encounter_id in _alive.keys():
		var kept: Array = []
		for item in _alive[encounter_id]:
			if item != null and is_instance_valid(item) and not item.is_queued_for_deletion():
				kept.append(item)
		_alive[encounter_id] = kept


func _clear_runtime_enemies() -> void:
	for node in get_tree().get_nodes_in_group("enemies"):
		if node != null and is_instance_valid(node):
			var enemy: EnemyBase = node as EnemyBase
			# El jefe pertenece a su arena.
			if enemy != null and enemy.stats != null and enemy.stats.is_miniboss:
				continue
			node.queue_free()
	_alive.clear()
	var pool := get_tree().get_first_node_in_group("enemy_projectile_pool") as EnemyProjectilePool
	if pool != null:
		pool.reset_all()


func _on_player_respawned() -> void:
	call_deferred("restore_after_respawn")


func _enemy_with_key(spawn_key: String) -> EnemyBase:
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as EnemyBase
		if enemy != null and is_instance_valid(enemy) and not enemy.is_queued_for_deletion() and enemy.spawn_key == spawn_key:
			return enemy
	return null


func _load_defeated_keys() -> void:
	_defeated_keys.clear()
	for key in SaveManager.read_save(0).defeated_spawn_keys:
		if str(key) != "":
			_defeated_keys[str(key)] = true


func _clear_regular_defeats() -> void:
	_defeated_keys.clear()
	var save := SaveManager.read_save(0)
	save.defeated_spawn_keys = PackedStringArray()
	SaveManager.write_save(save, true)
