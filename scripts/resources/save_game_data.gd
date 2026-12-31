class_name SaveGameData
extends Resource

## Contenedor versionado del guardado local. V0.0.2 añade posición de sala/sandbox.

const CURRENT_VERSION: int = 9

@export var version: int = CURRENT_VERSION
@export var slot: int = 0
@export var locale: String = "es"
@export var graphics_profile_id: String = "medium"
@export var expiacion: int = 0
@export var condena: int = 0
@export var unlocked_abilities: PackedStringArray = PackedStringArray()
@export var collected_relics: PackedStringArray = PackedStringArray()
@export var collected_souls: int = 0
@export var last_scene_path: String = ""
@export var player_position_x: float = 0.0
@export var player_position_y: float = 0.0
@export var player_current_health: int = 100
@export var player_max_health: int = 100
@export var last_respawn_x: float = 0.0
@export var last_respawn_y: float = 0.0
@export var soul_count_runtime: int = 0
@export var bestiary_discovered: PackedStringArray = PackedStringArray()
@export var bestiary_defeats: PackedStringArray = PackedStringArray()
@export var herald_defeated: bool = false
@export var boss_defeated: bool = false
@export var crystal_pending: bool = false
@export var crystal_collected: bool = false
@export var ability_unlocked: bool = false
@export var seal_opened: bool = false
@export var defeated_spawn_keys: PackedStringArray = PackedStringArray()
@export var judgment_value: int = 0
@export var judgment_state: String = "neutral"
@export var judgment_used_souls: PackedStringArray = PackedStringArray()
@export var judgment_decisions: PackedStringArray = PackedStringArray()
@export var judgment_released_souls: PackedStringArray = PackedStringArray()
@export var judgment_condemned_souls: PackedStringArray = PackedStringArray()
@export var judgment_absorbed_souls: PackedStringArray = PackedStringArray()
@export var judgment_abilities: PackedStringArray = PackedStringArray()
@export var equipped_weapon: String = "blade"
@export var equipped_outfit: String = "default"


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
		"last_scene_path": last_scene_path,
		"player_position_x": player_position_x,
		"player_position_y": player_position_y,
		"player_current_health": player_current_health,
		"player_max_health": player_max_health,
		"last_respawn_x": last_respawn_x,
		"last_respawn_y": last_respawn_y,
		"soul_count_runtime": soul_count_runtime,
		"bestiary_discovered": Array(bestiary_discovered),
		"bestiary_defeats": Array(bestiary_defeats),
		"herald_defeated": herald_defeated,
		"boss_defeated": boss_defeated or herald_defeated,
		"crystal_pending": crystal_pending,
		"crystal_collected": crystal_collected,
		"ability_unlocked": ability_unlocked,
		"seal_opened": seal_opened,
		"defeated_spawn_keys": Array(defeated_spawn_keys),
		"judgment_value": judgment_value,
		"judgment_state": judgment_state,
		"judgment_used_souls": Array(judgment_used_souls),
		"judgment_decisions": Array(judgment_decisions),
		"judgment_released_souls": Array(judgment_released_souls),
		"judgment_condemned_souls": Array(judgment_condemned_souls),
		"judgment_absorbed_souls": Array(judgment_absorbed_souls),
		"judgment_abilities": Array(judgment_abilities),
		"equipped_weapon": equipped_weapon,
		"equipped_outfit": equipped_outfit,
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
	save.last_scene_path = str(data.get("last_scene_path", ""))
	save.player_position_x = float(data.get("player_position_x", 0.0))
	save.player_position_y = float(data.get("player_position_y", 0.0))
	save.player_current_health = int(data.get("player_current_health", 100))
	save.player_max_health = int(data.get("player_max_health", 100))
	save.last_respawn_x = float(data.get("last_respawn_x", 0.0))
	save.last_respawn_y = float(data.get("last_respawn_y", 0.0))
	save.soul_count_runtime = int(data.get("soul_count_runtime", 0))
	save.bestiary_discovered = PackedStringArray(data.get("bestiary_discovered", []))
	save.bestiary_defeats = PackedStringArray(data.get("bestiary_defeats", []))
	save.herald_defeated = bool(data.get("herald_defeated", false))
	save.boss_defeated = bool(data.get("boss_defeated", save.herald_defeated))
	save.crystal_pending = bool(data.get("crystal_pending", false))
	save.crystal_collected = bool(data.get("crystal_collected", false))
	save.ability_unlocked = bool(data.get("ability_unlocked", false))
	save.seal_opened = bool(data.get("seal_opened", false))
	save.defeated_spawn_keys = PackedStringArray(data.get("defeated_spawn_keys", []))
	save.judgment_value = int(data.get("judgment_value", 0))
	save.judgment_state = str(data.get("judgment_state", "neutral"))
	save.judgment_used_souls = PackedStringArray(data.get("judgment_used_souls", []))
	save.judgment_decisions = PackedStringArray(data.get("judgment_decisions", []))
	save.judgment_released_souls = PackedStringArray(data.get("judgment_released_souls", []))
	save.judgment_condemned_souls = PackedStringArray(data.get("judgment_condemned_souls", []))
	save.judgment_absorbed_souls = PackedStringArray(data.get("judgment_absorbed_souls", []))
	save.judgment_abilities = PackedStringArray(data.get("judgment_abilities", []))
	save.equipped_weapon = str(data.get("equipped_weapon", "blade"))
	save.equipped_outfit = str(data.get("equipped_outfit", "default"))
	return save


const COSTA_SCENE: String = "res://scenes/world/costa_apocalipsis_sala01.tscn"
const COSTA_SPAWN: Vector2 = Vector2(80, 304)
const COSTA_RESPAWN: Vector2 = Vector2(96, 312)


static func is_playable_position(pos: Vector2, scene_path: String) -> bool:
	if not is_finite(pos.x) or not is_finite(pos.y):
		return false
	if scene_path == COSTA_SCENE or scene_path.ends_with("costa_apocalipsis_sala01.tscn"):
		return pos.x >= -16.0 and pos.x <= 2064.0 and pos.y >= -160.0 and pos.y <= 400.0
	return absf(pos.x) <= 100000.0 and pos.y >= -2000.0 and pos.y <= 2000.0


static func fallback_position(save: SaveGameData, scene_path: String) -> Vector2:
	var respawn := Vector2(save.last_respawn_x, save.last_respawn_y)
	if is_playable_position(respawn, scene_path) and not (respawn.x == 0.0 and respawn.y == 0.0):
		return respawn
	if scene_path == COSTA_SCENE or scene_path.ends_with("costa_apocalipsis_sala01.tscn"):
		return COSTA_RESPAWN
	return COSTA_SPAWN