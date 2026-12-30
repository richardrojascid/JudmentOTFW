extends Node

## Guardado local versionado en user://. V0.0.1 no cifra ni sincroniza en la nube.

const SAVE_DIR: String = "user://saves"
const CURRENT_VERSION: int = SaveGameData.CURRENT_VERSION


const BENCHMARK_SCENE: String = "benchmark_v017.tscn"

## Con el guardado aislado todo queda en memoria: no se lee ni se escribe el disco.
var isolated: bool = false
var _memory: Dictionary = {}


func _ready() -> void:
	for arg: String in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if arg == "--isolated-save" or arg.ends_with(BENCHMARK_SCENE):
			isolate()
	if not isolated:
		DirAccess.make_dir_recursive_absolute(SAVE_DIR)


func isolate() -> void:
	isolated = true
	_memory.clear()


func end_isolation() -> void:
	isolated = false
	_memory.clear()


func slot_path(slot: int) -> String:
	return "%s/slot_%d.json" % [SAVE_DIR, slot]


func write_save(data: SaveGameData, replace_defeated_spawn_keys: bool = false) -> Error:
	data.version = CURRENT_VERSION
	if isolated:
		_memory[data.slot] = data.to_dictionary()
		EventBus.save_written.emit(data.slot, data.version)
		return OK
	if not replace_defeated_spawn_keys:
		_merge_defeated_spawn_keys(data)
		_merge_judgment(data)
	var file := FileAccess.open(slot_path(data.slot), FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data.to_dictionary(), "\t"))
	EventBus.save_written.emit(data.slot, data.version)
	return OK


func _merge_defeated_spawn_keys(data: SaveGameData) -> void:
	# Una escritura de vida, posición o checkpoint no debe borrar derrotas ya guardadas.
	var path := slot_path(data.slot)
	if not FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var disk_keys := PackedStringArray((parsed as Dictionary).get("defeated_spawn_keys", []))
	for key in disk_keys:
		if key != "" and not data.defeated_spawn_keys.has(key):
			data.defeated_spawn_keys.append(key)


func _merge_judgment(data: SaveGameData) -> void:
	var path := slot_path(data.slot)
	if not FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var disk: Dictionary = parsed
	var disk_used := PackedStringArray(disk.get("judgment_used_souls", []))
	if data.judgment_used_souls.is_empty() and not disk_used.is_empty() and data.judgment_decisions.is_empty():
		data.judgment_value = int(disk.get("judgment_value", data.judgment_value))
		data.judgment_state = str(disk.get("judgment_state", data.judgment_state))
		data.judgment_used_souls = disk_used
		data.judgment_decisions = PackedStringArray(disk.get("judgment_decisions", []))
		data.judgment_released_souls = PackedStringArray(disk.get("judgment_released_souls", []))
		data.judgment_condemned_souls = PackedStringArray(disk.get("judgment_condemned_souls", []))
		data.judgment_absorbed_souls = PackedStringArray(disk.get("judgment_absorbed_souls", []))
		data.judgment_abilities = PackedStringArray(disk.get("judgment_abilities", []))


func read_save(slot: int) -> SaveGameData:
	if isolated:
		if _memory.has(slot):
			return migrate(SaveGameData.from_dictionary(_memory[slot]))
		var fresh: SaveGameData = SaveGameData.new()
		fresh.slot = slot
		return fresh
	var path := slot_path(slot)
	if not FileAccess.file_exists(path):
		var empty := SaveGameData.new()
		empty.slot = slot
		return empty
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		var fallback := SaveGameData.new()
		fallback.slot = slot
		return fallback
	var raw := file.get_as_text()
	if raw.strip_edges() == "":
		var blank := SaveGameData.new()
		blank.slot = slot
		return blank
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		var invalid := SaveGameData.new()
		invalid.slot = slot
		return invalid
	var data := SaveGameData.from_dictionary(parsed)
	data = migrate(data)
	EventBus.save_loaded.emit(data.slot, data.version)
	return data


func migrate(data: SaveGameData) -> SaveGameData:
	if data.version < 2:
		if data.last_scene_path.is_empty():
			data.last_scene_path = ""
		data.version = 2
	if data.version < 3:
		if data.player_max_health <= 0:
			data.player_max_health = 100
		if data.player_current_health <= 0:
			data.player_current_health = data.player_max_health
		data.version = 3
	if data.version < 4:
		data.version = 4
	if data.version < 5:
		data.version = 5
	if data.version < 6:
		data.version = 6
	if data.version < CURRENT_VERSION:
		data.version = CURRENT_VERSION
	return data


func delete_save(slot: int) -> void:
	if isolated:
		_memory.erase(slot)
		return
	var path := slot_path(slot)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
