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
## Recorrido fijo de la onda en ambas fases, igual a su marca.
@export var shockwave_range: float = 130.0
@export var min_telegraph_sec: float = 0.5
@export var area_telegraph_sec: float = 0.85
@export var melee_height: float = 44.0
@export var area_height: float = 40.0

@export_group("Aliento de fuego")
@export var fire_telegraph_sec: float = 1.0
@export var fire_active_sec: float = 0.9
@export var fire_recovery_sec: float = 1.0
@export var fire_damage: int = 8
## Intervalo entre pulsos de daño del chorro sostenido.
@export var fire_tick_sec: float = 0.5
## Distancia del punto de impacto respecto al jefe. Más cerca que esto queda zona segura.
@export var fire_min_reach: float = 96.0
@export var fire_max_reach: float = 165.0
@export var fire_spread: float = 26.0
@export var fire_preferred_distance: float = 118.0
@export var fire_phase2_active_scale: float = 1.1

@export_group("Tentáculos")
@export var tentacle_telegraph_sec: float = 1.6
@export var tentacle_active_sec: float = 0.45
@export var tentacle_retract_sec: float = 0.4
@export var tentacle_recovery_sec: float = 0.9
@export var tentacle_damage: int = 14
@export var tentacle_count: int = 2
@export var tentacle_count_phase2: int = 3
@export var tentacle_width: float = 22.0
@export var tentacle_height: float = 52.0
## Separación entre centros. Deja siempre un hueco por el que escapar.
@export var tentacle_spacing: float = 84.0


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


func telegraph_for(pattern: String, phase: int) -> float:
	var base: float = telegraph_for_phase(phase)
	match pattern:
		BossPatternCatalog.FIRE:
			return maxf(fire_telegraph_sec * (0.85 if phase >= 2 else 1.0), 0.8)
		BossPatternCatalog.TENTACLES:
			return maxf(tentacle_telegraph_sec * (0.94 if phase >= 2 else 1.0), 1.5)
		BossPatternCatalog.AREA:
			return maxf(area_telegraph_sec * (0.9 if phase >= 2 else 1.0), min_telegraph_sec)
	return maxf(base, min_telegraph_sec)


func recovery_for(pattern: String) -> float:
	match pattern:
		BossPatternCatalog.FIRE:
			return fire_recovery_sec
		BossPatternCatalog.TENTACLES:
			return tentacle_recovery_sec
	return vulnerability_sec


func fire_duration(phase: int) -> float:
	return fire_active_sec * (fire_phase2_active_scale if phase >= 2 else 1.0)


func tentacles_for_phase(phase: int) -> int:
	return tentacle_count_phase2 if phase >= 2 else tentacle_count


## Distancia horizontal máxima a la que conviene iniciar cada patrón.
func engage_for(pattern: String, fallback: float) -> float:
	match pattern:
		BossPatternCatalog.FIRE:
			return fire_max_reach
		BossPatternCatalog.TENTACLES:
			return 260.0
		BossPatternCatalog.SHOCKWAVE:
			return shockwave_range - 20.0
		BossPatternCatalog.AREA:
			return area_radius - 14.0
	return fallback
