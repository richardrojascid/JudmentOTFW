class_name BossFightProfile
extends Resource

## Datos de un combate de jefe. El siguiente jefe reutiliza el mismo recurso y cambia valores.

@export var boss_id: String = "abyss_herald"
@export var phase1_patterns: PackedStringArray = PackedStringArray(["melee", "area", "shockwave"])
@export var phase2_patterns: PackedStringArray = PackedStringArray(["melee", "shockwave", "area", "shockwave"])
@export var telegraph_sec: float = 0.55
@export var phase2_telegraph_scale: float = 0.78
@export var vulnerability_sec: float = 0.72
@export var vulnerability_multiplier: float = 1.45
@export var special_reward_id: String = "herald_abyss_seal"
@export var entrance_title_key: String = "boss.herald.entrance"
@export var defeat_title_key: String = "boss.herald.defeat"
@export var phase2_title_key: String = "boss.herald.phase2"
@export var reward_name_key: String = "boss.herald.reward"
@export var entrance_sec: float = 1.35
@export var defeat_sec: float = 1.1
@export var melee_reach: float = 72.0
@export var area_radius: float = 86.0
@export var shockwave_speed: float = 150.0
@export var shockwave_speed_phase2: float = 210.0


static func for_id(boss_id: String) -> BossFightProfile:
	var path := "res://data/bosses/%s_fight.tres" % boss_id
	if ResourceLoader.exists(path):
		var loaded := load(path) as BossFightProfile
		if loaded != null:
			return loaded
	var fallback := BossFightProfile.new()
	fallback.boss_id = boss_id
	return fallback


func patterns_for_phase(phase: int) -> PackedStringArray:
	if phase >= 2 and not phase2_patterns.is_empty():
		return phase2_patterns
	return phase1_patterns


func telegraph_for_phase(phase: int) -> float:
	if phase >= 2:
		return telegraph_sec * phase2_telegraph_scale
	return telegraph_sec


func shockwave_speed_for_phase(phase: int) -> float:
	if phase >= 2:
		return shockwave_speed_phase2
	return shockwave_speed
