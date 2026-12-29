extends Node

## Catálogo de habilidades de ALIA. V0.1.2: desbloqueo progresivo con flag de desarrollo.

const CONFIG_PATH := "res://data/player/alia_abilities_default.tres"

var _unlocked: PackedStringArray = PackedStringArray()
var _config: AbilityUnlockConfig


func _ready() -> void:
	_config = load(CONFIG_PATH) as AbilityUnlockConfig
	reset_to_starting()
	print("[AbilityUnlock] desarrollo=%s  abiertas=%s" % [str(App.dev_unlock_all_abilities()), ",".join(list_unlocked())])


func reset_to_starting() -> void:
	_unlocked = PackedStringArray()
	if _config != null:
		for ability_id in _config.starting_abilities:
			unlock(str(ability_id))
	else:
		for ability_id in ["move", "jump", "light_attack", "heavy_attack", "block"]:
			unlock(ability_id)


func unlock(ability_id: String) -> void:
	if ability_id == "" or _unlocked.has(ability_id):
		return
	_unlocked.append(ability_id)


func is_unlocked(ability_id: String) -> bool:
	if ability_id == "":
		return true
	if App.dev_unlock_all_abilities():
		return true
	return _unlocked.has(ability_id)


func list_unlocked() -> PackedStringArray:
	if App.dev_unlock_all_abilities():
		var all_ids := PackedStringArray()
		if _config != null:
			all_ids.append_array(_config.starting_abilities)
			all_ids.append_array(_config.unlockable_abilities)
		return all_ids
	return _unlocked.duplicate()


func persist_to_save(save: SaveGameData) -> void:
	if save == null:
		return
	save.unlocked_abilities = _unlocked.duplicate()


func apply_from_save(save: SaveGameData) -> void:
	if save == null:
		return
	reset_to_starting()
	for ability_id in save.unlocked_abilities:
		unlock(str(ability_id))
