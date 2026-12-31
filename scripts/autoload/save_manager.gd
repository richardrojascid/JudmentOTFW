extends Node

## Guardado local versionado en user://. V0.0.1 no cifra ni sincroniza en la nube.

const SAVE_DIR: String = "user://saves"
const CURRENT_VERSION: int = SaveGameData.CURRENT_VERSION


const BENCHMARK_SCENE: String = "benchmark_v017.tscn"

## Con el guardado aislado todo queda en memoria: no se lee ni se escribe el disco.
var isolated: bool = false
var _memory: Dictionary = {}
const TEST_SCENE: String = "test_runner.tscn"
const LAB_DIR: String = "res://scenes/technical/"
## Carpeta activa. La suite la desvía a una carpeta temporal en cualquier sistema.
var save_dir: String = SAVE_DIR
var _lab: Node


func _ready() -> void:
	for arg: String in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if arg == "--isolated-save" or arg.ends_with(BENCHMARK_SCENE):
			isolate()
		elif arg.ends_with(TEST_SCENE):
			use_test_sandbox()
	if not isolated:
		DirAccess.make_dir_recursive_absolute(save_dir)
	get_tree().node_added.connect(_on_node_added)


## Guardado en disco aparte para pruebas: conserva la fusión de datos sin tocar la partida.
func use_test_sandbox() -> void:
	if save_dir != SAVE_DIR:
		return
	save_dir = "user://test_saves_%d" % OS.get_process_id()
	_clear_dir(save_dir)
	DirAccess.make_dir_recursive_absolute(save_dir)


func drop_test_sandbox() -> void:
	if save_dir != SAVE_DIR:
		_clear_dir(save_dir)


func _clear_dir(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for file: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)


## Los laboratorios trabajan en memoria. node_added llega antes que los hijos de la escena.
func _on_node_added(node: Node) -> void:
	if isolated or not node.scene_file_path.begins_with(LAB_DIR):
		return
	_lab = node
	isolate()
	_reload_services()
	node.tree_exited.connect(_on_lab_exited.bind(node.get_instance_id()), CONNECT_ONE_SHOT)


func _on_lab_exited(id: int) -> void:
	if _lab == null or not is_instance_valid(_lab) or _lab.get_instance_id() == id:
		_lab = null
		end_isolation()
		_reload_services()


func _reload_services() -> void:
	var bestiary: Node = get_node_or_null("/root/Bestiary")
	if bestiary != null and bestiary.is_node_ready():
		bestiary.call("reload_from_save")
	var judgment: Node = get_node_or_null("/root/JudgmentSystem")
	if judgment != null and judgment.is_node_ready():
		judgment.call("load_from_save")


## Partida nueva pedida por el jugador. Conserva una copia del guardado anterior.
func start_new_game(slot: int = 0) -> String:
	var backup: String = ""
	var path: String = slot_path(slot)
	if not isolated and FileAccess.file_exists(path):
		backup = "%s/slot_%d.backup_%d.json" % [save_dir, slot, int(Time.get_unix_time_from_system())]
		if DirAccess.copy_absolute(path, backup) != OK:
			push_error("No se pudo respaldar el guardado; se conserva intacto.")
			return "error"
	delete_save(slot)
	_reload_services()
	var loadout: Node = get_node_or_null("/root/AliaLoadout")
	if loadout != null and loadout.has_method("reload_from_save"):
		loadout.call("reload_from_save")
	EventBus.save_written.emit(slot, CURRENT_VERSION)
	return backup


func isolate() -> void:
	isolated = true
	_memory.clear()


func end_isolation() -> void:
	isolated = false
	_memory.clear()


func slot_path(slot: int) -> String:
	return "%s/slot_%d.json" % [save_dir, slot]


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
	if data.version < 7:
		# Partidas anteriores a V0.1.11: si el Heraldo ya cayó y el cristal no se recogió,
		# el cristal queda pendiente para no perder la recompensa.
		if data.herald_defeated:
			data.boss_defeated = true
			if not data.crystal_collected:
				data.crystal_pending = true
		data.version = 7
	if data.version < 8:
		if data.equipped_weapon == "":
			data.equipped_weapon = "blade"
		data.version = 8
	if data.version < 9:
		if data.equipped_outfit == "":
			data.equipped_outfit = "default"
		data.version = 9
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
