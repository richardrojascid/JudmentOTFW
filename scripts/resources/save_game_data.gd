class_name SaveGameData
extends Resource

## Contenedor versionado del guardado local. Los campos de Juicio son stubs.

const CURRENT_VERSION: int = 1

@export var version: int = CURRENT_VERSION
@export var slot: int = 0
@export var locale: String = "es"
@export var graphics_profile_id: String = "medium"
@export var expiacion: int = 0
@export var condena: int = 0
@export var unlocked_abilities: PackedStringArray = PackedStringArray()
@export var collected_relics: PackedStringArray = PackedStringArray()
@export var collected_souls: int = 0


func to_dictionary() -> Dictionary:
	return {
		"version": version,
		"slot": slot,
		"locale": locale,
		"graphics_profile_id": graphics_profile_id,
		"expiacion": expiacion,
		"condena": condena,
		"unlocked_abilities": Array(unlocked_abilities),
		"collected_relics": Array(collected_relics),
		"collected_souls": collected_souls,
	}


static func from_dictionary(data: Dictionary) -> SaveGameData:
	var save := SaveGameData.new()
	save.version = int(data.get("version", 0))
	save.slot = int(data.get("slot", 0))
	save.locale = str(data.get("locale", "es"))
	save.graphics_profile_id = str(data.get("graphics_profile_id", "medium"))
	save.expiacion = int(data.get("expiacion", 0))
	save.condena = int(data.get("condena", 0))
	save.unlocked_abilities = PackedStringArray(data.get("unlocked_abilities", []))
	save.collected_relics = PackedStringArray(data.get("collected_relics", []))
	save.collected_souls = int(data.get("collected_souls", 0))
	return save
