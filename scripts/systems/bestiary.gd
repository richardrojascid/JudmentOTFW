extends Node

## Bestiario desbloqueable. Las descripciones narrativas son propuestas pendientes.

signal entry_discovered(enemy_id: String)
signal entry_updated(enemy_id: String)

const SAVE_SLOT: int = 0

var _entries: Dictionary = {}


func _ready() -> void:
	_seed_catalog()
	_load_from_save()


func catalog_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for key in _entries.keys():
		ids.append(str(key))
	ids.sort()
	return ids


func get_entry(enemy_id: String) -> Dictionary:
	if not _entries.has(enemy_id):
		return {}
	return (_entries[enemy_id] as Dictionary).duplicate(true)


func discover(enemy_id: String) -> void:
	_ensure(enemy_id)
	var entry: Dictionary = _entries[enemy_id]
	if bool(entry.get("discovered", false)):
		return
	entry["discovered"] = true
	_entries[enemy_id] = entry
	_persist()
	entry_discovered.emit(enemy_id)
	entry_updated.emit(enemy_id)


func record_defeat(enemy_id: String) -> void:
	_ensure(enemy_id)
	var entry: Dictionary = _entries[enemy_id]
	entry["discovered"] = true
	entry["defeats"] = int(entry.get("defeats", 0)) + 1
	_entries[enemy_id] = entry
	_persist()
	entry_updated.emit(enemy_id)


func is_discovered(enemy_id: String) -> bool:
	if not _entries.has(enemy_id):
		return false
	return bool((_entries[enemy_id] as Dictionary).get("discovered", false))


func defeat_count(enemy_id: String) -> int:
	if not _entries.has(enemy_id):
		return 0
	return int((_entries[enemy_id] as Dictionary).get("defeats", 0))


func reload_from_save() -> void:
	_seed_catalog()
	_load_from_save()


func reset_runtime() -> void:
	_seed_catalog()
	_persist()


func _ensure(enemy_id: String) -> void:
	if _entries.has(enemy_id):
		return
	var stats := EnemyStats.for_id(enemy_id)
	_entries[enemy_id] = _entry_from_stats(stats)


func _seed_catalog() -> void:
	_entries.clear()
	for enemy_id in ["condemned_soldier", "winged_devourer", "ruin_guardian", "wandering_soul", "abyss_herald"]:
		_entries[enemy_id] = _entry_from_stats(EnemyStats.for_id(enemy_id))


func _entry_from_stats(stats: EnemyStats) -> Dictionary:
	return {
		"id": stats.enemy_id,
		"name_key": stats.display_name_key,
		"description_key": stats.description_key,
		"behavior_key": stats.behavior_key,
		"zone": stats.zone_id,
		"portrait": stats.portrait_path,
		"discovered": false,
		"defeats": 0,
		"narrative_status": "propuesta pendiente de aprobación",
	}


func _load_from_save() -> void:
	var save := SaveManager.read_save(SAVE_SLOT)
	for enemy_id in save.bestiary_discovered:
		_ensure(enemy_id)
		var entry: Dictionary = _entries[enemy_id]
		entry["discovered"] = true
		_entries[enemy_id] = entry
	for pair in save.bestiary_defeats:
		var parts := str(pair).split(":")
		if parts.size() != 2:
			continue
		_ensure(parts[0])
		var entry: Dictionary = _entries[parts[0]]
		entry["defeats"] = int(parts[1])
		entry["discovered"] = true
		_entries[parts[0]] = entry


func _persist() -> void:
	var save := SaveManager.read_save(SAVE_SLOT)
	var discovered := PackedStringArray()
	var defeats := PackedStringArray()
	for enemy_id in _entries.keys():
		var entry: Dictionary = _entries[enemy_id]
		if bool(entry.get("discovered", false)):
			discovered.append(str(enemy_id))
		var count := int(entry.get("defeats", 0))
		if count > 0:
			defeats.append("%s:%d" % [str(enemy_id), count])
	save.bestiary_discovered = discovered
	save.bestiary_defeats = defeats
	SaveManager.write_save(save)
