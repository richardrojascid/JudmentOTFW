extends Node

## Guardado local versionado en user://. V0.0.1 no cifra ni sincroniza en la nube.

const SAVE_DIR: String = "user://saves"
const CURRENT_VERSION: int = SaveGameData.CURRENT_VERSION


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)


func slot_path(slot: int) -> String:
	return "%s/slot_%d.json" % [SAVE_DIR, slot]


func write_save(data: SaveGameData) -> Error:
	data.version = CURRENT_VERSION
	var file := FileAccess.open(slot_path(data.slot), FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data.to_dictionary(), "\t"))
	EventBus.save_written.emit(data.slot, data.version)
	return OK


func read_save(slot: int) -> SaveGameData:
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
	if data.version < CURRENT_VERSION:
		data.version = CURRENT_VERSION
	return data


func delete_save(slot: int) -> void:
	var path := slot_path(slot)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
